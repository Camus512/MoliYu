import AppKit
import QuartzCore

final class Companion:NSObject, NSApplicationDelegate {
    let sizes:[CGFloat]=[190,288,348,416]
    let check=CommandLine.arguments.contains("--self-test")
    let prefs = CommandLine.arguments.contains("--self-test") ? UserDefaults(suiteName:"local.moliyu.qa")! : UserDefaults.standard
    lazy var speaker=Speaker(script)
    var volume=VoiceVolume()
    var script=ScriptBook(),hold=IdleHold(),suspended=false
    private func migrate(){
        guard !flag("v5Imported") else{return}
        let prior=prefs.persistentDomain(forName:"local.xiaolong.aurora") ?? [:]
        for key in ["one","thread","followTasks","autoLimits","look","status","lines","size","avoid","name","water","walk","points","met"] {
            if let value=prior[key] {remember(value,key)}
        }
        remember(true,"v5Imported")
    }
    var index=1, only="",bound="",docked=true,menuUp=false,resting=false
    var front:CGWindowID?
    var seatFallback=false
    var window:FloatingPanel!
    var view:Portrait!
    let art=Rig(),balloon=Balloon(),tag=StatusTag()
    var timer:Timer?
    var chat:Dialogue?
    var chatting:Bool {chat?.isVisible==true}
    @objc func showChat(){
        if chat==nil {chat=Dialogue(self)}
        cancelExtra();chat?.reveal()
    }
    var age:Double { CACurrentMediaTime()-start }
    var start=CACurrentMediaTime(),last:Double=0,lastPaint:Double = -1,activeAt:Double=0
    var nextBlink=3.0,nextPoll=0.0,nextQuota=0.0,nextMinute=0.0,nextSeat=0.0
    var sceneSince=0.0, mood:Scene = .idle, lastEvent:Double = -4
    var cursor=P.zero,aimX=Spring(),aimY=Spring(),swing=Spring()
    var timed:TimedScene?,reel:Double?,voiceUntil=0.0
    var tracker=WorkTracker(),busy=false,asking=false,pollID=0
    var limits:Allowance?,quotaFailed=false
    var friends=Friendship(),habit=Habit()
    var db:URL?
    var motion=Motion()
    var caughtUp=false,quiet=false,passDrag=false,previousButtons=0
    var lastSpot:Spot?, pressedAt=P.zero, contactUntil=0.0
    var nextDisplayCheck=0.0
    var quotaTicket=0
    var penName:String {prefs.string(forKey:"name") ?? ""}
    var auto:Bool {prefs.bool(forKey:"followTasks")}
    func flag(_ key:String)->Bool {prefs.bool(forKey:key)}
    func applicationDidFinishLaunching(_ note:Notification){
        guard let screen=NSScreen.main ?? NSScreen.screens.first else {NSApp.terminate(nil);return}
        prefs.register(defaults:["followTasks":true,"autoLimits":true,"look":true,"idle":true,
            "lines":true,"status":true,"size":1,"avoid":true,"voice":true,"whisper":true,
            "pace":1.0,"volume":0,"lastAudibleVolume":50,"longing":true,"waitSeconds":30])
        if !check {
            migrate()
            volume=VoiceVolume(saved:prefs.integer(forKey:"volume"),enabled:flag("voice"),
                               previous:prefs.integer(forKey:"lastAudibleVolume"))
            index=min(3,max(0,prefs.integer(forKey:"size")))
            friends.score=prefs.integer(forKey:"points")
            if let i=CommandLine.arguments.firstIndex(of:"--bind"),i+1<CommandLine.arguments.count,
               let uuid=UUID(uuidString:CommandLine.arguments[i+1]) {
                prefs.set(uuid.uuidString.lowercased(),forKey:"thread")
            }
            bound=prefs.string(forKey:"thread") ?? ""
            if flag("one"){only=bound}
            let now=Date().timeIntervalSince1970
            if flag("water"){habit.water=now+2400}
            if flag("walk"){habit.walk=now+3000}
            let day=Calendar.current.startOfDay(for:Date())
            if prefs.object(forKey:"met")==nil {prefs.set(day,forKey:"met")}
            art.wear(Outfit(saved: prefs.string(forKey: "outfit")))
        }
        let f=anchored(sizes[index],in:screen.visibleFrame)
        window=FloatingPanel(f)
        view=Portrait(frame:NSRect(origin:.zero,size:f.size))
        view.owner=self;view.autoresizingMask=[.width,.height]
        view.wantsLayer=true;view.layer?.addSublayer(art.canvas)
        updateAccessibilityLabel()
        art.layout(f.width)
        window.contentView=view;window.ignoresMouseEvents=true;window.orderFrontRegardless()
        NotificationCenter.default.addObserver(self,selector:#selector(reposition),name:NSApplication.didChangeScreenParametersNotification,object:nil)
        NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(reposition),name:NSWorkspace.didWakeNotification,object:nil)
        let nc=NSWorkspace.shared.notificationCenter
        for event in [NSWorkspace.willSleepNotification,NSWorkspace.screensDidSleepNotification,NSWorkspace.sessionDidResignActiveNotification] {
            nc.addObserver(self,selector:#selector(pauseVoice),name:event,object:nil)
        }
        for event in [NSWorkspace.didWakeNotification,NSWorkspace.screensDidWakeNotification,NSWorkspace.sessionDidBecomeActiveNotification] {
            nc.addObserver(self,selector:#selector(resumeVoice),name:event,object:nil)
        }
        start=CACurrentMediaTime();cursor=NSEvent.mouseLocation
        if !check {
            tick()
            if !flag("welcomed") && !suspended {
                remember(true,"welcomed")
                say(L("叫我茉莉雨。想听我说话？碰一下试试。", "Call me MoliYu. Go on, give my wing a tap."),seconds:5)
            }
        }
        let timer=Timer(timeInterval:1.0/30,repeats:true){[weak self] _ in self?.tick()}
        timer.tolerance=0.004
        if check { DispatchQueue.main.asyncAfter(deadline:.now()+0.4){self.runTests()} }
        else {RunLoop.main.add(timer,forMode:.common);self.timer=timer}
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows:Bool)->Bool {
        home();act(.wink,for:1);return true
    }
    func applicationWillTerminate(_ notification:Notification){timer?.invalidate();chat?.stop();speaker.silence()}
    func remember(_ any:Any,_ key:String){if !check{prefs.set(any,forKey:key)}}
    func frame(_ f:NSRect){
        window.setFrame(f,display:true);art.layout(f.width);lastPaint = -1
    }
    @objc func reposition(){
        if let s=window.screen ?? NSScreen.main{
            let a=s.visibleFrame;frame(docked ? anchored(sizes[index],in:a):fit(window.frame,a))
        }
        balloon.dismiss();tracker=WorkTracker();nextPoll=0;nextMinute=0;pollID+=1;busy=false
    }
    @objc func home(){
        guard let s=NSScreen.main ?? NSScreen.screens.first else{return}
        cancelExtra();docked=true;frame(anchored(sizes[index],in:s.visibleFrame))
    }
    func resize(_ i:Int){
        guard sizes.indices.contains(i),let area=window.screen?.visibleFrame else{return}
        index=i;remember(i,"size")
        let h=sizes[i]
        frame(docked ? anchored(h,in:area):fit(NSRect(x:window.frame.midX-h/2,y:window.frame.minY,width:h,height:h),area))
        nextSeat=0;balloon.dismiss()
    }
    func detach(){front=nil;seatFallback=false}
    func sit(){
        if front != nil || seatFallback {home();return}
        cancelExtra()
        if let l=Ledge.find(),let screen=NSScreen.screens.first(where:{$0.frame.contains(P(x:l.frame.maxX-40,y:l.frame.maxY-10))}),
           let f=l.seat(sizes[index],in:screen.visibleFrame){
            front=l.id;docked=false;frame(f)
        } else {
            home();seatFallback=true
            say(L("窗口上方没留座位，我先坐在这里。", "No room above that window. I’ll sit here for now."))
        }
    }
    func followWindow(){
        guard let id=front else{return}
        if let l=Ledge.find(id),let screen=NSScreen.screens.first(where:{$0.frame.contains(P(x:l.frame.maxX-40,y:l.frame.maxY-10))}),
           let f=l.seat(sizes[index],in:screen.visibleFrame){
            if f != window.frame {window.setFrameOrigin(f.origin)}
        } else {home()}
    }
    func poll(_ t:Double){
        guard auto,!check,!busy,t>=nextPoll else{return}
        busy=true;nextPoll=t+(tracker.activeCount>0 ? 1.1:2.2)
        let token=pollID, filter=only, path=db
        DispatchQueue.global(qos:.utility).async {
            let dir=FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")
            let p=path ?? WorkDB.locate(dir)
            let rows=WorkDB.read(at:p,only:filter)
            DispatchQueue.main.async{
                guard self.pollID==token else{return}
                self.busy=false;self.db=rows==nil ? nil:p
                let msg=self.tracker.update(rows,now:Date().timeIntervalSince1970)
                if let msg,self.age>self.voiceUntil,self.hold.pose==nil,!self.chatting,self.front==nil,!self.seatFallback,!self.resting,self.reel==nil,self.timed==nil,!self.view.dragging,!self.menuUp {
                    self.say(msg)
                }
                if self.tracker.activeCount>0 && self.flag("autoLimits") && self.age>=self.nextQuota {self.getQuota()}
            }
        }
    }
    func getQuota(){
        guard !asking,!check else{return}
        asking=true;quotaFailed=false;nextQuota=age+900
        let token=quotaTicket
        DispatchQueue.global(qos:.utility).async {
            let response=Allowance.query()
            DispatchQueue.main.async{
                self.asking=false;guard token==self.quotaTicket else{return}
                self.limits=response;self.quotaFailed=response==nil
                if let a=response,a.low && !self.resting && self.hold.pose==nil {self.say(L("额度余量不多了，我会安静些。", "Your Codex quota is running low. I’ll keep quiet."))}
            }
        }
    }
    func quotaLow(_ wall:Double)->Bool{
        guard let a=limits,a.fresh(wall) else{return false}
        return a.low
    }
    func choose(_ t:Double,_ wall:Double)->(Scene,String){
        if view.dragging {return (.carry,"")}
        if let start=reel {
            let i=Int((t-start)/3.4)
            if Scene.demo.indices.contains(i) {
                let item=Scene.demo[i];return (item,L("演示 · ", "Preview · ")+item.title)
            }
            reel=nil;activeAt=t
        }
        if let x=timed {
            if x.end>t {return (x.scene,"")}
            timed=nil
        }
        if resting {return (.sleeping,"")}
        if chatting {return (chat?.waiting==true ? .reading:.listening,"")}
        let focus=habit.end>0 ? L("专注  ", "Focus  ")+habit.clock(wall):""
        let job=auto && flag("status") && tracker.mood != nil ? "Codex · "+tracker.label:""
        let label=[focus,job].filter{!$0.isEmpty}.joined(separator:"   /   ")
        if front != nil || seatFallback {return (.sitting,label)}
        // Once chosen, an idle illustration remains latched. Work can change its tag only.
        if let held=hold.pose {return (held,label)}
        if habit.end>0 {return (.reading,label)}
        if flag("idle") && !view.pressed && !menuUp && t-activeAt>=Double(prefs.integer(forKey:"waitSeconds")){
            hold.enter(t,forced:quotaLow(wall) ? .sleeping:nil)
            return (hold.pose ?? .idle,label)
        }
        if let x=tracker.mood,auto {return (x,label)}
        return (.idle,"")
    }
    func part(at p:NSPoint)->Spot?{
        // A second tap can arrive while the original hit target is recoiling.
        if age<contactUntil, let spot=lastSpot, !view.dragging,
           hypot(p.x-pressedAt.x,p.y-pressedAt.y) < 0.043*window.frame.width { return spot }
        return art.part(at:p)
    }
    func hitPolicy(_ point:NSPoint,ghost:Bool=false){
        guard !view.pressed,!menuUp else{return}
        let ignore=ghost || !window.frame.contains(point) || part(at:window.convertPoint(fromScreen:point))==nil
        if window.ignoresMouseEvents != ignore {window.ignoresMouseEvents=ignore}
    }
    func tick(){
        let now=age,dt=now-last,wall=Date().timeIntervalSince1970
        last=now
        let loc=NSEvent.mouseLocation,dx=loc.x-cursor.x
        cursor=loc
        if now>=nextDisplayCheck {
            nextDisplayCheck=now+3
            if displayUnavailable(){
                if !suspended {pauseVoice()}
            }else if suspended {resumeVoice()}
        }
        if suspended {return}
        if now>=nextMinute {
            nextMinute=now+40
            quiet=NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        }
        poll(now)
        if now>=nextSeat && !view.dragging && !menuUp {nextSeat=now+0.54;followWindow()}
        if !view.pressed && !menuUp && !resting && reel==nil && timed==nil,let action=habit.poll(wall){
            if hold.pose==nil {act(action.0,for:5)}
            if chatting {chat?.remind(action.1)}
            else {say(action.1,seconds:5,force:true)}
        }
        let within=window.frame.contains(loc)
        let buttons=NSEvent.pressedMouseButtons
        if buttons==0 {passDrag=false}
        else if previousButtons==0 {passDrag = !within || window.ignoresMouseEvents}
        previousButtons=buttons
        let ghost = !view.pressed && !menuUp && (NSEvent.modifierFlags.contains(.option) ||
            (flag("avoid") && within && passDrag))
        if ghost != caughtUp {
            caughtUp=ghost;window.alphaValue=ghost ? 0.11:1
            if ghost {balloon.dismiss()}
        }
        if within || !window.ignoresMouseEvents {hitPolicy(loc,ghost:ghost)}
        let chosen=choose(now,wall)
        let nearby=within && !window.ignoresMouseEvents
        if now>=hold.next {idleLine(now)}
        let move=flag("look") && !quiet
        let x=move ? tanh((loc.x-window.frame.midX)/260):0
        let y=move ? tanh((loc.y-window.frame.minY-window.frame.height*0.84)/205):0
        let tx=aimX.step(x,12,dt),ty=aimY.step(y,12,dt)
        let speed=swing.step(view.dragging ? clamp(dx/22,-1,1):0,13,dt)
        let blink=now>=nextBlink && now-nextBlink<0.155
        if now-nextBlink>=0.155 {nextBlink=now+Double.random(in:3.5...6.4)}
        let mode=chosen.0,changed=mode != mood
        if changed {mood=mode;sceneSince=now}
        let fast=now-sceneSince<1.6 || (mode.pose.classic && (blink || abs(tx-x)+abs(ty-y)>0.035)) || mode == .casting || view.dragging || mode == .success || mode == .flap
        let gap:Double=fast ? 0.018:mode == .sleeping ? 0.285:quiet ? 0.20:0.079
        if !changed && now-lastPaint<gap {return}
        lastPaint=now
        var current=Motion(scene:mode,t:now,elapsed:now-sceneSince,x:tx,y:ty,drag:speed,closed:blink,lowMotion:quiet)
        if mode == .idle && now-activeAt<2 && nearby {current.x *= 1.35}
        motion=current
        art.render(current)
        if chatting {chat?.place(over:window)}
        let hidden=chatting || ghost || (!flag("status") && habit.end==0 && reel==nil) || balloon.panel.isVisible || now<voiceUntil || view.dragging
        tag.update(hidden ? "":chosen.1,for:window,accent:mode == .success ? 0x8af3ce:mode == .coding ? 0x89d4ff:0xe4c0ff)
    }
}
