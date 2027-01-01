import Foundation

struct Friendship {
    var score=0
    var last:Spot?
    var lastTap:Double = -50
    var count=0
    var label:String {score>=40 ? L("默契", "In sync"):score>=15 ? L("熟悉", "Friends"):score>=4 ? L("相识", "Acquainted"):L("初见", "Just met")}
    mutating func respond(_ spot:Spot,at t:Double)->Scene{
        count=(last==spot && t-lastTap<6) ? count+1:1
        if t-lastTap>0.5 {score=min(9999,score+1)}
        lastTap=t;last=spot
        if count==4 {count=0;return .gift}
        switch spot {
        case .head:return count==1 ? .smile:.soften
        case .horn:return count==1 ? .listening:.stern
        case .tail:return .tail
        case .wing:return .flap
        case .chest:return count==1 ? .soften:.stern
        case .leg:return count==1 ? .sitting:.wink
        case .intimate:return count==1 ? .stern:.soften
        case .body:return .wink
        }
    }
}
struct Habit {
    var end:Double=0
    var minutes:Int=0
    var water:Double=0
    var walk:Double=0
    mutating func focus(_ length:Int,now:Double){
        minutes=length
        end=length>0 ? now+Double(length)*60:0
    }
    func clock(_ now:Double)->String {
        let n=max(0,Int(ceil(end-now)))
        return String(format:"%02d:%02d",n/60,n%60)
    }
    mutating func poll(_ now:Double)->(Scene,String)? {
        if end>0 && now>=end {
            end=0
            if walk>0 && walk<=now+90 {walk=now+3000}
            if water>0 && water<=now+90 {water=now+2400}
            return (.stretching,L("这 \(minutes) 分钟结束了。起来走一走吧。", "Your \(minutes) minutes are up. Time for a walk."))
        }
        if end==0 && walk>0 && now>=walk {
            walk=now+3000
            if water>0 && water<now+90{water=now+2400}
            return (.stretching,L("肩膀放松。起来活动一下吧。", "Relax your shoulders. Let’s get up and stretch."))
        }
        if end==0 && water>0 && now>=water {
            water=now+2400
            return (.smile,L("别忘了喝口水。", "Don’t forget to drink some water."))
        }
        return nil
    }
}

struct TimedScene {
    let scene:Scene
    let start,end:Double
    init(_ mode:Scene,_ t:Double,_ seconds:Double){scene=mode;start=t;end=t+seconds}
}
