import Foundation
import SQLite3

// Read only turn and tool *metadata*. Never select the message, JSON payload,
// title, directory or output. All database work is kept off the UI thread.
struct WorkItem {
    let id:String
    let state:String
    let start:TimeInterval
    let end:TimeInterval
    let lastAction:String
    let lastActionTime:TimeInterval
}
enum WorkDB {
    static func locate(_ folder:URL) -> URL? {
        let files=(try? FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil)) ?? []
        return files.filter{$0.lastPathComponent.range(of:#"^thread_history_[0-9]+\.sqlite$"#,options:.regularExpression) != nil}.sorted{
            $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedDescending
        }.first
    }
    static func read(at path:URL?,only id:String,clock:Double=Date().timeIntervalSince1970) -> [WorkItem]? {
        guard let path else{return nil}
        var ptr:OpaquePointer?
        let rc=sqlite3_open_v2(path.path,&ptr,SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX,nil)
        defer {sqlite3_close(ptr)}
        guard rc==SQLITE_OK,let db=ptr else{return nil}
        sqlite3_busy_timeout(db,120)
        let sql="""
        SELECT t.turn_id,t.status,t.started_at,t.completed_at,i.item_type,i.started_at_ms,i.completed_at_ms
        FROM thread_turns t
        LEFT JOIN thread_items i ON i.thread_id=t.thread_id AND i.turn_id=t.turn_id
          AND i.rollout_ordinal=(
            SELECT max(rollout_ordinal) FROM thread_items
            WHERE thread_id=t.thread_id AND turn_id=t.turn_id AND
              item_type IN ('commandExecution','fileChange','imageGeneration','webSearch','mcpToolCall')
          )
        WHERE t.started_at > ?1 AND (?2='' OR t.thread_id=?2)
          AND (t.status='inProgress' OR t.completed_at>?3)
        ORDER BY t.started_at DESC LIMIT 24
        """
        var stmt:OpaquePointer?
        defer {sqlite3_finalize(stmt)}
        guard sqlite3_prepare_v2(db,sql,-1,&stmt,nil)==SQLITE_OK,let st=stmt else{return nil}
        sqlite3_bind_double(st,1,clock-86400)
        _ = id.withCString{sqlite3_bind_text(st,2,$0,-1,unsafeBitCast(-1,to:sqlite3_destructor_type.self))}
        sqlite3_bind_double(st,3,clock-32)
        func str(_ i:Int32)->String{sqlite3_column_text(st,i).map{String(cString:$0)} ?? ""}
        func date(_ i:Int32)->Double{sqlite3_column_double(st,i)}
        var rows=[WorkItem]()
        while true {
            let s=sqlite3_step(st)
            if s==SQLITE_DONE {return rows}
            if s != SQLITE_ROW {return nil}
            let active=str(1)=="inProgress"
            let last=max(date(5),date(6))/1000
            if active && clock-max(date(2),last)>7200 {continue}
            rows.append(WorkItem(id:str(0),state:str(1),start:date(2),end:date(3),lastAction:str(4),lastActionTime:last))
        }
    }
}

struct WorkTracker {
    var active:Set<String>=[]
    var current:String?
    var mood:Scene?
    private enum Status {
        case connecting, offline, running, done, failed, stopped, idle
    }
    private var status = Status.connecting
    var label: String {
        switch status {
        case .connecting: return L("连接中", "Connecting")
        case .offline: return L("暂时无法连接", "Unavailable")
        case .running:
            let action = mood == .coding ? L("执行工具", "Using tools") :
                mood == .casting ? L("持续工作", "Working") : L("处理中", "Thinking")
            return action + (activeCount > 1 ? " · \(activeCount)" : "")
        case .done: return L("已完成", "Done")
        case .failed: return L("未完成", "Failed")
        case .stopped: return L("已中断", "Interrupted")
        case .idle: return L("待机", "Idle")
        }
    }
    var problem=false
    var changingSince=0.0
    var goodTime=0.0
    var terminalUntil=0.0
    var firstTime=0.0
    var initialized=false
    var activeCount:Int {active.count}

    mutating func update(_ items:[WorkItem]?,now:Double)->String? {
        guard let items else {
            problem=true
            if now-goodTime>7 {
                status = .offline; mood=nil;active=[];current=nil;initialized=false
            }
            return nil
        }
        problem=false;goodTime=now
        let startedBefore = active
        let ongoing=items.filter{$0.state=="inProgress"}
        active=Set(ongoing.map{$0.id})
        let old=current
        let initial = !initialized
        if initial { firstTime=now;initialized=true }
        if let task=ongoing.first(where:{$0.id==old}) ?? ongoing.first {
            current=task.id;terminalUntil=0
            let recent = now-task.lastActionTime<7
            let scene:Scene
            if recent && ["commandExecution","fileChange"].contains(task.lastAction) {scene = .coding}
            else if task.lastAction == "imageGeneration" && recent || now-task.start>=25 {scene = .casting}
            else {scene = .reading}
            if old != current || mood==nil || (mood != scene && now-changingSince>3.6) {
                mood=scene;changingSince=now
            }
            status = .running
            return nil
        }
        current=nil
        if !initial, let latest=items.filter({ $0.end>0 && now-$0.end<12 &&
            (startedBefore.contains($0.id) || ($0.start>firstTime && $0.end>firstTime)) }).max(by:{$0.end<$1.end}) {
            firstTime=max(firstTime,latest.end)
            terminalUntil=now+5.4
            switch latest.state {
            case "completed":
                mood = .success;status = .done;return L("这回合完成了，来看看结果。", "Codex is done. Come see the result.")
            case "failed":
                mood = .stern;status = .failed;return L("这回合出了点问题，去看一下吧。", "Something went wrong. Take a look at Codex.")
            default:
                mood=nil;status = .stopped;return nil
            }
        }
        if now>=terminalUntil {mood=nil;status = .idle}
        return nil
    }
}

struct Allowance {
    let recent:Int
    let weekly:Int?
    let captured:TimeInterval
    let expiry:TimeInterval
    func fresh(_ t:TimeInterval)->Bool {t<expiry && t-captured<1800}
    var low:Bool {min(recent,weekly ?? 100)<=10}
    var text:String { L("短期剩余 \(recent)%", "Short-term quota left \(recent)%") + (weekly.map{L(" · 周剩余 \($0)%", " · Weekly quota left \($0)%")} ?? "") }
    static func parse(_ r:[String:Any],at now:Double)->Allowance? {
        let byID=r["rateLimitsByLimitId"] as? [String:Any]
        guard let rate=(byID?["codex"] ?? r["rateLimits"]) as? [String:Any], let one=rate["primary"] as? [String:Any] else{return nil}
        let two=rate["secondary"] as? [String:Any]
        func left(_ w:[String:Any]?) -> Int?{
            guard let p=w?["usedPercent"] as? NSNumber else{return nil}
            return min(100,max(0,100-p.intValue))
        }
        guard let a=left(one) else{return nil}
        let expires=[one,two].compactMap{($0?["resetsAt"] as? NSNumber)?.doubleValue}.min() ?? now+1800
        return Allowance(recent:a,weekly:left(two),captured:now,expiry:expires)
    }
    // One-shot documented request over stdio. No model request or reset.
    static func query()->Allowance?{
        try? LocalLink().connect(timeout:13){link in
            let r=try link.request(2,"account/rateLimits/read",[:])
            return parse(r,at:Date().timeIntervalSince1970)
        }
    }
}
