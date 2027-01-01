import AVFoundation
import AppKit

struct VoiceVolume {
    static let steps = [0, 15, 30, 50, 70, 90, 100]
    private(set) var percent:Int
    private(set) var previous:Int
    var level:Float { Float(percent) / 100 }

    init(saved:Int=0, enabled:Bool=true, previous:Int=50) {
        let value = Self.steps.contains(saved) ? saved : 0
        self.percent = enabled ? value : 0
        self.previous = value > 0 ? value : (Self.steps.dropFirst().contains(previous) ? previous : 50)
    }

    mutating func select(_ value:Int) {
        guard Self.steps.contains(value) else{return}
        percent=value
        if value>0 {previous=value}
    }
}

enum Delivery {
    case touch(Spot), idle(Feeling)
    var scale:Float {
        if case .idle = self {return 0.82}
        return 1
    }
}

/// Playback is strictly local. The later, text-only set is never sent for synthesis.
final class Speaker {
    private var current:AVAudioPlayer?,future:DispatchWorkItem?
    private var scale:Float=1
    private let clips:[String:URL]
    private(set) var latest=""
    init(_ lines:ScriptBook){
        var map=[String:URL]()
        if let base=Bundle.main.resourceURL?.appendingPathComponent("Voices"){
            for (key,rows) in lines.text where key != "longing" {
                for (index,line) in rows.enumerated() {
                    let filename=key+String(format:"-%02d.wav",index+1)
                    map[line]=base.appendingPathComponent(filename)
                }
            }
        }
        clips=map
    }
    var busy:Bool {future != nil || current?.isPlaying==true}
    func applyLevel(_ level:Float){
        if level<=0 {silence();return}
        current?.volume=min(1,level*scale)
    }
    func silence(){
        future?.cancel();future=nil
        current?.stop();current=nil
    }
    func playback(_ words:String,level:Float)->AVAudioPlayer? {
        guard let url=clips[words],let player=try? AVAudioPlayer(contentsOf:url) else{return nil}
        player.volume=min(1,max(0,level))
        return player
    }
    @discardableResult
    func speak(_ words:String,as style:Delivery,level:Float)->Double {
        silence()
        guard level>0,let p=playback(words,level:level*style.scale) else{return 0}
        latest=words;current=p;scale=style.scale
        p.prepareToPlay()
        let job=DispatchWorkItem{[weak self, weak p] in
            guard let self,let p,self.current === p else{return}
            self.future=nil
            p.play()
        }
        future=job
        DispatchQueue.main.asyncAfter(deadline:.now()+0.09,execute:job)
        return p.duration
    }
}

extension Companion {
    func setVolume(_ value:Int){
        volume.select(value)
        speaker.applyLevel(volume.level)
        remember(volume.percent,"volume")
        remember(volume.previous,"lastAudibleVolume")
        remember(volume.percent>0,"voice")
    }
    func voice(_ words:String,style:Delivery,preview:Bool=false){
        guard !check,!caughtUp,!suspended,!displayUnavailable() else{return}
        let duration=volume.percent>0 ? speaker.speak(words,as:style,level:volume.level):0
        say(words,seconds:max(3.5,Double(words.count)*(AppLanguage.current == .english ? 0.068 : 0.21)+0.65,duration+0.32),force:preview)
    }
    func leaveIdle(){
        hold.leave();activeAt=age;speaker.silence()
    }
    func enterIdle(_ pose:Scene?=nil){
        cancelExtra();hold.enter(age,forced:pose)
    }
    func idleLine(_ t:Double){
        guard hold.pose != nil, flag("whisper"), !check, !suspended, !view.pressed,
              !chatting,!menuUp,!caughtUp,!resting,habit.end==0, t>=voiceUntil,!speaker.busy,
              let (k,i,m)=hold.due(t,pace:prefs.double(forKey:"pace"),allowLong:flag("longing") && flag("lines")) else{return}
        let line=k=="soft" ? script.softLine(late:hold.waited(t)>=3601) : script.draw(k,index:i)
        if k=="longing" {say(line,seconds:5.6);return}
        voice(line,style:.idle(m))
    }
    @objc func pauseVoice(){
        suspended=true;speaker.silence();balloon.dismiss()
    }
    @objc func resumeVoice(){
        guard !displayUnavailable() else{return}
        suspended=false;voiceUntil=age+12
        if hold.pose==nil {activeAt=age}
    }
}

func displayUnavailable()->Bool {
    if CGDisplayIsAsleep(CGMainDisplayID()) != 0 {return true}
    guard let session=CGSessionCopyCurrentDictionary() as? [String:Any] else{return false}
    return (session["CGSSessionScreenIsLocked"] as? NSNumber)?.boolValue == true ||
        (session[kCGSessionOnConsoleKey as String] as? NSNumber)?.boolValue == false
}
