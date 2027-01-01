import Foundation

enum Feeling:Int, CaseIterable {
    case calm,curious,pout,cling,soft,longing
    static let boundaries:[Double]=[0,300,900,1800,2700,3601]
    var title:String { [L("矜持", "Reserved"),L("试探", "Curious"),L("闹别扭", "Pouting"),L("想黏人", "Clingy"),L("撒娇", "Affectionate"),L("春心萌动", "Lovestruck")][rawValue] }
    var key:String { ["calm","curious","pout","cling","soft","longing"][rawValue] }
    static func at(_ elapsed:Double)->Feeling{
        let i=boundaries.lastIndex{$0<=elapsed} ?? 0
        return Feeling(rawValue:i)!
    }
}

struct IdleHold {
    private(set) var pose:Scene?
    private(set) var since=0.0
    private(set) var next=Double.infinity
    private var last:Scene?
    private var order=[Scene]()
    private var first=true,longText=true
    func waited(_ now:Double)->Double {pose != nil ? max(0,now-since):0}
    func feeling(_ now:Double)->Feeling {Feeling.at(waited(now))}
    mutating func leave(){
        pose=nil;next = .infinity;first=true;longText=true
    }
    mutating func enter(_ t:Double,forced:Scene?=nil){
        guard pose==nil else{return}
        if let choice=forced { pose=choice }
        else {
            if order.isEmpty {
                order=Scene.restful.shuffled()
                // The first visit introduces a new illustration.
                if let i=order.firstIndex(where:{Scene.fresh.contains($0) && $0 != last}) {
                    order.swapAt(i,order.count-1)
                }
            }
            if order.last==last && order.count>1 {order.swapAt(0,order.count-1)}
            pose=order.removeLast()
        }
        last=pose;since=t;first=true;next=t+55
    }
    mutating func nudge(_ now:Double){next=min(next,now+55)}
    mutating func due(_ now:Double,pace:Double,allowLong:Bool)->(String,Int?,Feeling)?{
        guard let pose,now>=next else{return nil}
        let current=feeling(now)
        let mood=(!allowLong && current == .longing) ? Feeling.soft:current
        let delay:[Double]=[176,280,245,220,195,175]
        let until=Feeling.boundaries.dropFirst(current.rawValue+1).first.map{since+$0} ?? .infinity
        let gap=delay[current.rawValue]*Double.random(in:0.85...1.18)*pace
        // Skip a near-duplicate just before a new stage, and never replay a backlog.
        next=now+gap>until-70 ? until:now+gap
        if next-now<55 {next=now+max(90,gap)}
        defer {first=false}
        if first && mood == .calm,let i=Scene.fresh.firstIndex(of:pose){return ("pose",i,mood)}
        if mood == .longing {
            if longText && now-since<3615 {next=now+32}
            let key=longText ? "longing":"soft"
            longText.toggle();return (key,nil,mood)
        }
        return (mood.key,nil,mood)
    }
}

struct ScriptBook {
    let text:[String:[String]]
    private var order=[String:[Int]]()
    private var last=[String:Int]()
    init(){
        let path=Bundle.main.url(forResource:AppLanguage.current.script,withExtension:"json")!
        text=try! JSONDecoder().decode([String:[String]].self,from:Data(contentsOf:path))
    }
    // Keep the most affectionate existing takes for later in a long idle.
    mutating func softLine(late:Bool)->String {
        let allowed=late ? [0,3,4,7] : [1,2,5,6]
        return pick(late ? "late-soft":"early-soft",allowed.map{text["soft"]![$0]})
    }
    mutating func draw(_ key:String,index:Int?=nil)->String{
        guard let a=text[key],!a.isEmpty else{return L("嗯？我在。","Hmm? I’m here.")}
        if let i=index,a.indices.contains(i){return a[i]}
        return pick(key,a)
    }
    private mutating func pick(_ key:String,_ a:[String])->String{
        var bag=order[key] ?? []
        if bag.isEmpty {
            bag=Array(a.indices).shuffled()
            if bag.count>1 && bag.last==last[key] {bag.swapAt(0,bag.count-1)}
        }
        let n=bag.removeLast();order[key]=bag;last[key]=n
        return a[n]
    }
}
