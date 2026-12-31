import AppKit

extension Companion {
    func cancelExtra(){
        leaveIdle()
        timed=nil;reel=nil;resting=false;detach();contactUntil=0
        balloon.dismiss();voiceUntil=0;activeAt=age;lastEvent=age
    }
    func act(_ scene:Scene,for duration:Double){
        timed=TimedScene(scene,age,duration);sceneSince=age;activeAt=age;lastEvent=age
        nextBlink=age+3.1;lastPaint = -1
    }
    func say(_ message:String,seconds:Double=3.2,force:Bool=false){
        guard (force || flag("lines")) && !check && !caughtUp && (!chatting || force) else{return}
        let text=penName.isEmpty ? message:penName+"，"+message
        voiceUntil=age+seconds+0.24
        tag.update("",for:window,accent:0)
        balloon.show(text,for:window,seconds:seconds)
    }
    func tap(_ spot:Spot){
        leaveIdle();reel=nil;resting=false
        let result=friends.respond(spot,at:age)
        remember(friends.score,"points")
        act(result,for:result == .gift ? 4.6:2.2)
        if spot == .body {
            let stamp=lastEvent
            DispatchQueue.main.asyncAfter(deadline:.now()+NSEvent.doubleClickInterval){[weak self] in
                guard let self,self.lastEvent==stamp,!self.view.pressed else{return}
                let line=self.script.draw(spot.rawValue)
                self.voice(line,style:.touch(spot))
            }
        } else {
            let line=script.draw(spot.rawValue)
            voice(line,style:.touch(spot))
        }
    }
    func beginDrag(){
        cancelExtra();docked=false
        tag.update("",for:window,accent:0)
    }
    func stopDrag(){act(.wink,for:0.64);hitPolicy(NSEvent.mouseLocation)}
    @objc func openChat(){
        leaveIdle();reel=nil;resting=false;balloon.dismiss();act(.wink,for:0.93)
        guard !check else{return}
        let ws=NSWorkspace.shared
        let path=URL(fileURLWithPath:"/Applications/ChatGPT.app")
        if let u=FileManager.default.fileExists(atPath:path.path) ? path:ws.urlForApplication(withBundleIdentifier:"com.openai.chat"){
            let cfg=NSWorkspace.OpenConfiguration();cfg.activates=true
            ws.openApplication(at:u,configuration:cfg){_,e in if e != nil { DispatchQueue.main.async{self.say("请从应用程序打开 ChatGPT。")}}}
        } else if let link=URL(string:"https://chatgpt.com/"){ws.open(link)}
    }
    @objc func toggleRest(){
        let wake=resting;cancelExtra();resting = !wake
        if wake {act(.stretching,for:2.4)}
    }
    func demo(_ item:Scene?){
        cancelExtra()
        if let item {act(item,for:8)}
        else {reel=age}
    }
    func focus(_ minutes:Int){
        cancelExtra();habit.focus(minutes,now:Date().timeIntervalSince1970)
        say(minutes>0 ? "陪你专注 \(minutes) 分钟。":"计时已停止。")
    }
    func flip(_ key:String){
        let on = !flag(key);remember(on,key)
        switch key {
        case "water":habit.water=on ? Date().timeIntervalSince1970+2400:0
        case "walk":habit.walk=on ? Date().timeIntervalSince1970+3000:0
        case "lines":if !on {balloon.dismiss()}
        case "whisper","longing":if !on && hold.pose != nil {speaker.silence();balloon.dismiss()}
        case "idle":leaveIdle()
        case "followTasks","one":
            only=flag("one") ? bound:""
            pollID+=1;tracker=WorkTracker();busy=false;nextPoll=0
            if !auto {limits=nil;quotaTicket+=1;nextQuota=0}
        case "autoLimits": if !on {limits=nil;quotaTicket+=1};nextQuota=0
        default:break
        }
    }
    func editName(){
        let prompt=NSAlert()
        prompt.messageText="希望我怎么称呼你？"
        prompt.informativeText="最多 10 个字，仅保存在这台 Mac。留空可取消称呼。"
        let box=NSTextField(frame:NSRect(x:0,y:0,width:240,height:27))
        box.stringValue=penName;box.placeholderString="称呼"
        prompt.accessoryView=box;prompt.addButton(withTitle:"保存");prompt.addButton(withTitle:"取消")
        prompt.window.initialFirstResponder=box;prompt.window.level = .floating
        NSApp.activate(ignoringOtherApps:true)
        if prompt.runModal() == .alertFirstButtonReturn {
            let name=String(box.stringValue.components(separatedBy:.newlines).joined().trimmingCharacters(in:.whitespaces).prefix(10))
            remember(name,"name");say("记住了。",force:true)
        }
    }
    var countDays:Int{
        guard let d=prefs.object(forKey:"met") as? Date else{return 1}
        let cal=Calendar.current
        return 1+max(0,cal.dateComponents([.day],from:d,to:cal.startOfDay(for:Date())).day ?? 0)
    }
    var winterFestival:Bool {
        let c=Calendar.current.dateComponents([.month,.day],from:Date())
        return (c.month==12 && c.day==31) || (c.month==1 && c.day==1)
    }
    func changeOutfit(_ outfit: Outfit) {
        guard art.atlas.outfit != outfit else { return }
        // Keep the current action, its clock and any latched idle pose intact.
        art.wear(outfit)
        remember(outfit.rawValue, "outfit")
        contactUntil = 0
        lastPaint = -1
    }
    func starlight(){
        cancelExtra();act(.gala,for:20)
        let greeting=winterFestival ? "把这颗星留给你。新年快乐。":"收好这颗星，下次再许愿。"
        say(greeting,seconds:4)
    }
    @objc func performChoice(_ sender:NSMenuItem){(sender.representedObject as? Choice)?.call()}
    func actions()->NSMenu{
        let m=NSMenu(title:"茉莉雨")
        func row(_ parent:NSMenu,_ title:String,_ enabled:Bool=false,_ handler:@escaping ()->Void) {
            let item=parent.addItem(withTitle:title,action:#selector(performChoice(_:)),keyEquivalent:"")
            item.target=self;item.state=enabled ? .on:.off;item.representedObject=Choice(handler)
        }
        func sub(_ title:String)->NSMenu{
            let s=NSMenu(title:title);m.addItem(withTitle:title,action:nil,keyEquivalent:"").submenu=s;return s
        }
        func note(_ parent:NSMenu,_ title:String){
            let i=parent.addItem(withTitle:title,action:nil,keyEquivalent:"");i.isEnabled=false
        }
        func option(_ p:NSMenu,_ text:String,_ key:String){row(p,text,flag(key)){self.flip(key)}}
        let nick=penName.isEmpty ? "茉莉雨":penName+" 和茉莉雨"
        note(m,"\(nick)  ·  第 \(countDays) 天  ·  \(friends.label)")
        row(m,chatting ? "回到聊天小窗":"和茉莉雨聊天…"){self.showChat()}
        row(m,"打开 ChatGPT"){self.openChat()}
        let wardrobe = sub("衣橱 · " + art.atlas.outfit.title)
        for outfit in Outfit.allCases {
            row(wardrobe, outfit.title, art.atlas.outfit == outfit) { self.changeOutfit(outfit) }
            wardrobe.items.last?.image = Outfit.preview(outfit)
        }
        wardrobe.addItem(.separator())
        note(wardrobe, "换装保留当前姿势和待机时间")
        let idleMenu=sub(hold.pose.map{"待机 · "+$0.rawValue} ?? "待机姿势")
        if let pose=hold.pose {
            let d=Int(hold.waited(age))
            let f=hold.feeling(age)
            let name=f == .longing && !flag("longing") ? Feeling.soft.title:f.title
            note(idleMenu,"\(pose.rawValue)  ·  \(d/60) 分 \(d%60) 秒  ·  \(name)")
            row(idleMenu,"结束这次待机"){self.cancelExtra()}
        } else {
            row(idleMenu,"立即随机待机"){self.enterIdle()}
        }
        option(idleMenu,"自动进入待机","idle")
        let delay=NSMenu(title:"等待时长")
        idleMenu.addItem(withTitle:"等待时长",action:nil,keyEquivalent:"").submenu=delay
        for t in [15,30,60,180] {row(delay,"\(t) 秒",self.prefs.integer(forKey:"waitSeconds")==t){self.remember(t,"waitSeconds")}}
        idleMenu.addItem(.separator())
        note(idleMenu,"选定后保持，直到你触摸她")
        for pose in Scene.restful {row(idleMenu,pose.rawValue,hold.pose==pose){self.enterIdle(pose)}}
        let sound=sub("语音与台词")
        row(sound,"启用语音",volume.percent>0){
            self.setVolume(self.volume.percent==0 ? self.volume.previous:0)
        }
        option(sound,"互动气泡","lines")
        option(sound,"待机主动说话","whisper")
        option(sound,"满一小时后更亲昵","longing")
        row(sound,"停止当前语音"){self.speaker.silence();self.balloon.dismiss()}
        func secondary(_ title:String)->NSMenu{
            let s=NSMenu(title:title);sound.addItem(withTitle:title,action:nil,keyEquivalent:"").submenu=s;return s
        }
        note(sound,"茉莉雨  ·  定制中文配音")
        let level=secondary("语音音量")
        for pct in VoiceVolume.steps {
            let title = pct==0 ? "0%（静音）":"\(pct)%"
            row(level,title,volume.percent==pct){self.setVolume(pct)}
        }
        let interval=secondary("待机说话频率")
        for (word,p) in [("偶尔",2.0),("自然",1.0),("常聊",0.55)]{
            row(interval,word,self.prefs.double(forKey:"pace")==p){self.remember(p,"pace");if self.hold.pose != nil {self.hold.nudge(self.age)}}
        }
        let samples=secondary("试听触摸台词")
        for spot in [Spot.body,.head,.chest,.wing,.tail,.leg,.intimate,.horn]{
            let n=script.text[spot.rawValue]?.count ?? 0
            row(samples,spot.title+"  ·  "+String(n)+" 条"){
                let line=self.script.draw(spot.rawValue)
                self.voice(line,style:.touch(spot),preview:true)
            }
        }
        let stages=secondary("试听待机情绪")
        let markers=["初入待机","5 分钟","15 分钟","30 分钟","45 分钟","1 小时后 · 气泡"]
        for f in Feeling.allCases {
            row(stages,markers[f.rawValue]+"  ·  "+f.title){
                let line=self.script.draw(f.key)
                if f == .longing {self.speaker.silence();self.say(line,seconds:5.6,force:true)}
                else {self.voice(line,style:.idle(f),preview:true)}
            }
        }
        if reel==nil {row(m,"演一遍所有动作"){self.demo(nil)}}
        if reel != nil || timed != nil {row(m,"回到自动模式"){self.cancelExtra()}}
        let poses=sub("动作预览")
        for scene in Scene.demo {
            if scene == .idle || scene == .smile { poses.addItem(.separator()) }
            row(poses, scene.rawValue) {
                if scene == .gala { self.starlight() } else { self.demo(scene) }
            }
        }
        row(m,resting ? "叫醒茉莉雨":"打个盹"){self.toggleRest()}
        row(m,front != nil || seatFallback ? "从窗边下来":"坐到前台窗口上沿"){self.sit()}
        m.addItem(.separator())
        let work=sub("Codex 联动 · "+(auto ? tracker.label:"已关闭"))
        note(work,"只查询任务类型、状态和时间")
        option(work,"跟随本机 Codex 任务","followTasks")
        if !bound.isEmpty {option(work,"仅跟随创建我的这条对话","one")}
        option(work,"显示状态标签","status")
        work.addItem(.separator())
        var info=quotaFailed ? "额度暂不可用":"尚未查询额度"
        if let a=limits,a.fresh(Date().timeIntervalSince1970) {info=a.text}
        note(work,asking ? "正在查询…":info)
        row(work,"刷新额度"){self.getQuota()}
        option(work,"工作时每 15 分钟查询额度","autoLimits")
        let wall=Date().timeIntervalSince1970
        let tasks=sub("专注与提醒"+(habit.end>0 ? " · "+habit.clock(wall):""))
        if habit.end>0 {row(tasks,"停止计时"){self.focus(0)}}
        for t in [15,25,50] {row(tasks,"专注 \(t) 分钟"){self.focus(t)}}
        tasks.addItem(.separator())
        option(tasks,"每 40 分钟提醒喝水","water")
        option(tasks,"每 50 分钟提醒活动","walk")
        let prefs=sub("陪伴设置")
        row(prefs,"设置我的称呼…"){self.editName()}
        option(prefs,"目光跟随鼠标","look")
        option(prefs,"拖拽经过时让开","avoid")
        note(prefs,"按住 ⌥ 临时穿透，松开恢复")
        let size=sub("大小")
        for (i,name) in ["迷你","标准","大号","特大"].enumerated(){
            row(size,name,i==index){self.resize(i)}
        }
        row(m,"回到右下角"){self.home()}
        m.addItem(.separator())
        row(m,"退出茉莉雨"){NSApp.terminate(nil)}
        return m
    }
    func popup(_ event:NSEvent){
        menuUp=true;balloon.dismiss();lastEvent=age
        NSMenu.popUpContextMenu(actions(),with:event,for:view)
        menuUp=false
    }
}
final class Choice:NSObject{
    let call:()->Void
    init(_ f:@escaping ()->Void){call=f}
}
