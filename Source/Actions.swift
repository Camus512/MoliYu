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
        let text=penName.isEmpty ? message:penName+L("，", ", ")+message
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
            ws.openApplication(at:u,configuration:cfg){_,e in if e != nil { DispatchQueue.main.async{self.say(L("请从应用程序打开 ChatGPT。", "Open ChatGPT from your Applications folder."))}}}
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
        say(minutes>0 ? L("陪你专注 \(minutes) 分钟。", "I’ll keep you company for \(minutes) minutes."):L("计时已停止。", "Timer stopped."))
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
        prompt.messageText=L("希望我怎么称呼你？", "What should I call you?")
        prompt.informativeText=L("最多 10 个字，仅保存在这台 Mac。留空可取消称呼。", "Use up to 10 characters. Your name stays on this Mac. Leave it blank to remove it.")
        let box=NSTextField(frame:NSRect(x:0,y:0,width:240,height:27))
        box.stringValue=penName;box.placeholderString=L("称呼", "Nickname")
        prompt.accessoryView=box;prompt.addButton(withTitle:L("保存", "Save"));prompt.addButton(withTitle:L("取消", "Cancel"))
        prompt.window.initialFirstResponder=box;prompt.window.level = .floating
        NSApp.activate(ignoringOtherApps:true)
        if prompt.runModal() == .alertFirstButtonReturn {
            let name=String(box.stringValue.components(separatedBy:.newlines).joined().trimmingCharacters(in:.whitespaces).prefix(10))
            remember(name,"name");say(L("记住了。", "I’ll remember that."),force:true)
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
    func updateAccessibilityLabel() {
        view.setAccessibilityLabel(L("茉莉雨，右键查看衣橱、动作和工作联动",
            "MoliYu. Right-click for outfits, actions and Codex settings."))
    }
    func changeLanguage(_ language: AppLanguage) {
        remember(language.rawValue, AppLanguage.preference)
        guard language != AppLanguage.current else { return }
        speaker.silence()
        balloon.dismiss()
        voiceUntil = 0
        AppLanguage.current = language
        script = ScriptBook()
        speaker = Speaker(script)
        updateAccessibilityLabel()
        chat?.refreshLanguage()
        tag.update("", for: window, accent: 0)
        lastPaint = -1
    }
    func starlight(){
        cancelExtra();act(.gala,for:20)
        let greeting=winterFestival ? L("把这颗星留给你。新年快乐。", "I saved this star for you. Happy New Year."):L("收好这颗星，下次再许愿。", "Keep this star for your next wish.")
        say(greeting,seconds:4)
    }
    @objc func performChoice(_ sender:NSMenuItem){(sender.representedObject as? Choice)?.call()}
    func actions()->NSMenu{
        let m=NSMenu(title:L("茉莉雨", "MoliYu"))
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
        let nick=penName.isEmpty ? L("茉莉雨", "MoliYu"):penName+L(" 和茉莉雨", " & MoliYu")
        note(m,L("\(nick)  ·  第 \(countDays) 天  ·  \(friends.label)", "\(nick)  ·  Day \(countDays)  ·  \(friends.label)"))
        row(m,chatting ? L("回到聊天小窗", "Return to Chat"):L("和茉莉雨聊天…", "Chat with MoliYu…")){self.showChat()}
        row(m,L("打开 ChatGPT", "Open ChatGPT")){self.openChat()}
        let wardrobe = sub(L("衣橱 · ", "Wardrobe · ") + art.atlas.outfit.title)
        for outfit in Outfit.allCases {
            row(wardrobe, outfit.title, art.atlas.outfit == outfit) { self.changeOutfit(outfit) }
            wardrobe.items.last?.image = Outfit.preview(outfit)
        }
        wardrobe.addItem(.separator())
        note(wardrobe, L("换装保留当前姿势和待机时间", "Keeps the current pose and idle timer"))
        let idleMenu=sub(hold.pose.map{L("待机 · ", "Idle · ")+$0.title} ?? L("待机姿势", "Idle Poses"))
        if let pose=hold.pose {
            let d=Int(hold.waited(age))
            let f=hold.feeling(age)
            let name=f == .longing && !flag("longing") ? Feeling.soft.title:f.title
            note(idleMenu,L("\(pose.title)  ·  \(d/60) 分 \(d%60) 秒  ·  \(name)", "\(pose.title)  ·  \(d/60)m \(d%60)s  ·  \(name)"))
            row(idleMenu,L("结束这次待机", "Leave Idle Pose")){self.cancelExtra()}
        } else {
            row(idleMenu,L("立即随机待机", "Pick a Random Pose Now")){self.enterIdle()}
        }
        option(idleMenu,L("自动进入待机", "Enter Idle Mode Automatically"),"idle")
        let delay=NSMenu(title:L("等待时长", "Idle Delay"))
        idleMenu.addItem(withTitle:L("等待时长", "Idle Delay"),action:nil,keyEquivalent:"").submenu=delay
        for t in [15,30,60,180] {row(delay,L("\(t) 秒", "\(t) seconds"),self.prefs.integer(forKey:"waitSeconds")==t){self.remember(t,"waitSeconds")}}
        idleMenu.addItem(.separator())
        note(idleMenu,L("选定后保持，直到你触摸她", "Holds the pose until you touch her"))
        for pose in Scene.restful {row(idleMenu,pose.title,hold.pose==pose){self.enterIdle(pose)}}
        let sound=sub(L("语音与台词", "Voice & Dialogue"))
        row(sound,L("启用语音", "Enable Mandarin Voice"),volume.percent>0){
            self.setVolume(self.volume.percent==0 ? self.volume.previous:0)
        }
        option(sound,L("互动气泡", "Speech Bubbles"),"lines")
        option(sound,L("待机主动说话", "Talk While Idle"),"whisper")
        option(sound,L("满一小时后更亲昵", "More Affectionate After an Hour"),"longing")
        row(sound,L("停止当前语音", "Stop Playback")){self.speaker.silence();self.balloon.dismiss()}
        func secondary(_ title:String)->NSMenu{
            let s=NSMenu(title:title);sound.addItem(withTitle:title,action:nil,keyEquivalent:"").submenu=s;return s
        }
        note(sound,L("茉莉雨  ·  定制中文配音", "MoliYu  ·  Mandarin audio"))
        let level=secondary(L("语音音量", "Voice Volume"))
        for pct in VoiceVolume.steps {
            let title = pct==0 ? L("0%（静音）", "0% (Muted)"):"\(pct)%"
            row(level,title,volume.percent==pct){self.setVolume(pct)}
        }
        let interval=secondary(L("待机说话频率", "Idle Dialogue Frequency"))
        for (word,p) in [(L("偶尔", "Occasionally"),2.0),(L("自然", "Normal"),1.0),(L("常聊", "Often"),0.55)]{
            row(interval,word,self.prefs.double(forKey:"pace")==p){self.remember(p,"pace");if self.hold.pose != nil {self.hold.nudge(self.age)}}
        }
        let samples=secondary(L("试听触摸台词", "Preview Touch Responses"))
        for spot in [Spot.body,.head,.chest,.wing,.tail,.leg,.intimate,.horn]{
            let n=script.text[spot.rawValue]?.count ?? 0
            row(samples,spot.title+"  ·  "+String(n)+L(" 条", " lines")){
                let line=self.script.draw(spot.rawValue)
                self.voice(line,style:.touch(spot),preview:true)
            }
        }
        let stages=secondary(L("试听待机情绪", "Preview Idle Moods"))
        let markers=[L("初入待机", "On entry"),L("5 分钟", "5 min"),L("15 分钟", "15 min"),L("30 分钟", "30 min"),L("45 分钟", "45 min"),L("1 小时后 · 气泡", "After 1 hr · Text only")]
        for f in Feeling.allCases {
            row(stages,markers[f.rawValue]+"  ·  "+f.title){
                let line=self.script.draw(f.key)
                if f == .longing {self.speaker.silence();self.say(line,seconds:5.6,force:true)}
                else {self.voice(line,style:.idle(f),preview:true)}
            }
        }
        if reel==nil {row(m,L("演一遍所有动作", "Play All Actions")){self.demo(nil)}}
        if reel != nil || timed != nil {row(m,L("回到自动模式", "Return to Auto Mode")){self.cancelExtra()}}
        let poses=sub(L("动作预览", "Preview Actions"))
        for scene in Scene.demo {
            if scene == .idle || scene == .smile { poses.addItem(.separator()) }
            row(poses, scene.title) {
                if scene == .gala { self.starlight() } else { self.demo(scene) }
            }
        }
        row(m,resting ? L("叫醒茉莉雨", "Wake MoliYu"):L("打个盹", "Take a Nap")){self.toggleRest()}
        row(m,front != nil || seatFallback ? L("从窗边下来", "Leave Window Edge"):L("坐到前台窗口上沿", "Perch on Front Window")){self.sit()}
        m.addItem(.separator())
        let work=sub(L("Codex 联动 · ", "Codex · ")+(auto ? tracker.label:L("已关闭", "Off")))
        note(work,L("只查询任务类型、状态和时间", "Shows task type, status and timing"))
        option(work,L("跟随本机 Codex 任务", "Follow Local Codex Tasks"),"followTasks")
        if !bound.isEmpty {option(work,L("仅跟随创建我的这条对话", "Follow Only the Linked Thread"),"one")}
        option(work,L("显示状态标签", "Show Status Label"),"status")
        work.addItem(.separator())
        var info=quotaFailed ? L("额度暂不可用", "Quota unavailable"):L("尚未查询额度", "Quota not checked yet")
        if let a=limits,a.fresh(Date().timeIntervalSince1970) {info=a.text}
        note(work,asking ? L("正在查询…", "Checking…"):info)
        row(work,L("刷新额度", "Refresh Quota")){self.getQuota()}
        option(work,L("工作时每 15 分钟查询额度", "Check Every 15 Minutes While Working"),"autoLimits")
        let wall=Date().timeIntervalSince1970
        let tasks=sub(L("专注与提醒", "Focus & Reminders")+(habit.end>0 ? " · "+habit.clock(wall):""))
        if habit.end>0 {row(tasks,L("停止计时", "Stop Timer")){self.focus(0)}}
        for t in [15,25,50] {row(tasks,L("专注 \(t) 分钟", "Focus for \(t) Minutes")){self.focus(t)}}
        tasks.addItem(.separator())
        option(tasks,L("每 40 分钟提醒喝水", "Drink Water Every 40 Minutes"),"water")
        option(tasks,L("每 50 分钟提醒活动", "Stretch Every 50 Minutes"),"walk")
        let language = sub("Language / 语言")
        for choice in AppLanguage.allCases {
            row(language, choice.name, choice == AppLanguage.current) { self.changeLanguage(choice) }
        }
        let prefs=sub(L("陪伴设置", "Preferences"))
        row(prefs,L("设置我的称呼…", "Set My Nickname…")){self.editName()}
        option(prefs,L("目光跟随鼠标", "Follow the Pointer"),"look")
        option(prefs,L("拖拽经过时让开", "Move Aside During Drags"),"avoid")
        note(prefs,L("按住 ⌥ 临时穿透，松开恢复", "Hold ⌥ Option to click through"))
        let size=sub(L("大小", "Size"))
        for (i,name) in [L("迷你", "Mini"),L("标准", "Standard"),L("大号", "Large"),L("特大", "Extra Large")].enumerated(){
            row(size,name,i==index){self.resize(i)}
        }
        row(m,L("回到右下角", "Return to Bottom Right")){self.home()}
        m.addItem(.separator())
        row(m,L("退出茉莉雨", "Quit MoliYu")){NSApp.terminate(nil)}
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
