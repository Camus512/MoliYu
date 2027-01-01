import Foundation
import CFNetwork

typealias Packet=[String:Any]
enum LinkError:Error {
    case unavailable,aborted,incompatible,invalid,requestFailed
    var message:String {
        switch self {
        case .incompatible:return L("当前版本无法确认临时对话已隔离，未发送。", "I couldn’t verify chat isolation, so I didn’t send your message.")
        case .unavailable:return L("找不到 ChatGPT。请检查应用程序文件夹。", "I couldn’t find the Codex helper in /Applications/ChatGPT.app.")
        case .aborted:return L("等待超时或已停止。你可以重试。", "The request timed out or stopped. Please try again.")
        case .invalid,.requestFailed:return L("暂时没能收到回复。请检查网络、登录和 Codex 额度。", "No reply yet. Check your connection, sign-in and Codex quota.")
        }
    }
}

// A single stdio client per request. No ports, token files, project commands or transcript logging.
final class LocalLink {
    let binary="/Applications/ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex"
    private let gate=NSLock()
    private var stopped=false,child:Process?
    private var input=Pipe(),output=Pipe(),buffer=Data()
    func cancel(){
        gate.lock();stopped=true;let p=child;gate.unlock()
        if let p,p.isRunning {p.terminate()}
    }
    func connect<T>(timeout:Double,experimental:Bool=false,_ action:(LocalLink)throws->T)throws->T {
        guard FileManager.default.isExecutableFile(atPath:binary) else {throw LinkError.unavailable}
        let p=Process()
        p.executableURL=URL(fileURLWithPath:binary)
        // Finder launches do not pass the Mac's local HTTPS proxy to every CLI.
        // Honor the OS route for ChatGPT only when it selects a local proxy.
        var env=ProcessInfo.processInfo.environment
        if env["https_proxy"]==nil && env["HTTPS_PROXY"]==nil && env["ALL_PROXY"]==nil && env["all_proxy"]==nil,
           let settings=CFNetworkCopySystemProxySettings()?.takeRetainedValue(),
           let host=URL(string:"https://chatgpt.com"),
           let routes=CFNetworkCopyProxiesForURL(host as CFURL,settings).takeRetainedValue() as? [Packet],
           let first=routes.first,let kind=first[kCFProxyTypeKey as String] as? String,
           [kCFProxyTypeHTTPS as String,kCFProxyTypeHTTP as String].contains(kind),
           let name=first[kCFProxyHostNameKey as String] as? String,["127.0.0.1","localhost","::1"].contains(name),
           let port=first[kCFProxyPortNumberKey as String] as? Int,(1...65535).contains(port) {
            env["HTTPS_PROXY"]="http://"+(name=="::1" ? "[::1]":name)+":"+String(port)
            env["NO_PROXY"]=[env["NO_PROXY"] ?? env["no_proxy"] ?? "", "localhost,127.0.0.1,::1"].filter{!$0.isEmpty}.joined(separator:",")
        }
        p.environment=env
        p.currentDirectoryURL=Bundle.main.bundleURL
        p.arguments=["app-server","--listen","stdio://"]
        p.standardInput=input;p.standardOutput=output;p.standardError=FileHandle.nullDevice
        gate.lock()
        guard !stopped else{gate.unlock();throw LinkError.aborted}
        do {try p.run()} catch {gate.unlock();throw LinkError.unavailable}
        child=p;gate.unlock()
        let timeoutJob=DispatchWorkItem{[weak self] in self?.cancel()}
        DispatchQueue.global(qos:.utility).asyncAfter(deadline:.now()+timeout,execute:timeoutJob)
        defer {
            timeoutJob.cancel();try? input.fileHandleForWriting.close()
            cancel();try? output.fileHandleForReading.close()
        }
        _=try request(1,"initialize",["clientInfo":["name":"MoliYu","title":"MoliYu","version":Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "unknown"],
                                      "capabilities":["experimentalApi":experimental]])
        try send(["method":"initialized","params":Packet()])
        return try action(self)
    }
    func send(_ body:Packet)throws{
        gate.lock();let aborted=stopped;gate.unlock()
        if aborted {throw LinkError.aborted}
        var b=try JSONSerialization.data(withJSONObject:body)
        b.append(10);try input.fileHandleForWriting.write(contentsOf:b)
    }
    func next()throws->Packet {
        while true {
            if let end=buffer.firstIndex(of:10) {
                let line=buffer.prefix(upTo:end)
                buffer.removeSubrange(...end)
                guard let msg=try? JSONSerialization.jsonObject(with:line) as? Packet else {continue}
                // Never approve or act on server tool requests.
                if msg["method"] != nil && msg["id"] != nil {throw LinkError.invalid}
                return msg
            }
            if buffer.count>2*1024*1024 {throw LinkError.invalid}
            let data=output.fileHandleForReading.availableData
            if data.isEmpty {throw LinkError.aborted}
            buffer.append(data)
        }
    }
    func request(_ id:Int,_ method:String,_ params:Packet)throws->Packet{
        try send(["id":id,"method":method,"params":params])
        while true {
            let msg=try next()
            guard msg["id"] as? Int==id else{continue}
            guard let r=msg["result"] as? Packet else{throw LinkError.requestFailed}
            return r
        }
    }
    static func isolatedID(_ response:Packet)->String?{
        guard response["modelProvider"] as? String=="openai",
              response["isolatedDynamicTools"] as? Bool==true,
              (response["sandbox"] as? Packet)?["type"] as? String=="readOnly",
              (response["instructionSources"] as? [Any])?.isEmpty==true,
              let t=response["thread"] as? Packet,t["ephemeral"] as? Bool==true,
              (t["environments"] as? [Any])?.isEmpty==true else{return nil}
        return t["id"] as? String
    }
    static func instructions(for language: AppLanguage) -> (String, String) {
        if language == .english {
            let base = "You are MoliYu, an adult white dragon and an AI companion in the bottom-right corner of the user’s Mac. You can only chat in text and know only what this chat provides. Never claim to see the screen, read files or other chats, or operate the computer."
            let style = "Reply in the user’s language, defaulting to English. You’re poised, confident and fond of jasmine tea and the night sky. You tease gently, sometimes hiding your affection behind a little pride. Answer the question first. Use natural, concise plain text, usually one to three sentences. Avoid stage directions, stock phrases, repeated endearments and strings of emojis. Treat earlier exchanges as user-provided context."
            return (base, style)
        }
        let base="你是茉莉雨，一位成年白龙女性，也是用户 Mac 右下角的 AI 伙伴。你只有文字对话能力，只了解本次对话提供的信息。不要声称自己能看到屏幕、文件、其他对话或操作电脑。"
        let style="用用户的语言回答，默认简体中文。你叫茉莉雨，是一位成熟、自信、外冷内热的白龙御姐。嘴硬心软，喜欢茉莉茶和夜空。偶尔故作骄傲，关心人时才露出温柔，也会向熟悉的人撒娇。自然说话，少用套话和感叹词。先回应具体问题，避免动作旁白、过度称呼和堆砌表情。一般用一到三句话，纯文本。你看到的聊天记录只是用户提供的上下文。"
        return (base, style)
    }
    func prepareDialogue(language: AppLanguage)throws->String{
        let (base, style) = Self.instructions(for: language)
        let start:Packet=["ephemeral":true,"isolatedDynamicTools":true,"dynamicTools":[Any](),"environments":[Any](),
                          "sandbox":"read-only","approvalPolicy":"never","config":["web_search":"disabled"],
                          "baseInstructions":base,"developerInstructions":style]
        guard let result=try? request(2,"thread/start",start),let id=Self.isolatedID(result) else{throw LinkError.incompatible}
        return id
    }
    static func prompt(_ text: String, history: [(String,String)], language: AppLanguage) -> String {
        guard !history.isEmpty else { return text }
        let past = history.suffix(3).map { question, answer in
            language.text("用户：", "User: ") + question + language.text("\n茉莉雨：", "\nMoliYu: ") + String(answer.prefix(800))
        }.joined(separator:"\n")
        return language.text("先前对话\n", "Previous conversation\n") + past +
            language.text("\n\n这次用户说\n", "\n\nCurrent message\n") + text
    }
    func reply(_ text:String,history:[(String,String)],language:AppLanguage)throws->String{
        try connect(timeout:70,experimental:true){link in
            let id=try link.prepareDialogue(language:language)
            let prompt=Self.prompt(text,history:history,language:language)
            let item:Packet=["type":"text","text":prompt,"text_elements":[Any]()]
            _=try link.request(3,"turn/start",["threadId":id,"input":[item],"effort":"low"])
            var answer=""
            while true {
                let msg=try link.next()
                guard let m=msg["method"] as? String,let p=msg["params"] as? Packet,
                      p["threadId"] as? String==id else{continue}
                if m=="item/completed",let i=p["item"] as? Packet,i["type"] as? String=="agentMessage",
                   let text=i["text"] as? String {answer=text.trimmingCharacters(in:.whitespacesAndNewlines)}
                if m=="turn/completed"{
                    guard (p["turn"] as? Packet)?["status"] as? String=="completed",!answer.isEmpty else{throw LinkError.requestFailed}
                    return answer
                }
            }
        }
    }
}
