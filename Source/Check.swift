import AppKit
import QuartzCore

// Only runs with --self-test. No preferences, keyboard events or chat messages are written.
extension Companion {
    func checkLanguages() {
        precondition(AppLanguage.resolve(saved:nil, preferred:["zh-Hans-HK"]) == .chinese)
        precondition(AppLanguage.resolve(saved:nil, preferred:["zh_TW"]) == .chinese)
        precondition(AppLanguage.resolve(saved:nil, preferred:["yue-Hant-HK"]) == .chinese)
        precondition(AppLanguage.resolve(saved:nil, preferred:["en-US", "zh"]) == .english)
        precondition(AppLanguage.resolve(saved:"zh-Hans", preferred:["en"]) == .chinese)
        precondition(AppLanguage.resolve(saved:"en", preferred:["zh"]) == .english)
        precondition(AppLanguage.resolve(saved:"bad", preferred:["fr"]) == .english)
        let chinese = script.text
        enterIdle(.kitten)
        let start = hold.since, next = hold.next, outfit = art.atlas.outfit
        func select(_ language: AppLanguage) {
            let menu = actions().item(withTitle:"Language / 语言")!.submenu!
            precondition(menu.items.filter { $0.state == .on }.map { $0.title } == [AppLanguage.current.name])
            performChoice(menu.item(withTitle:language.name)!)
            precondition(AppLanguage.current == language && !speaker.busy && volume.percent == 0)
            precondition(art.atlas.outfit == outfit && hold.pose == .kitten && hold.since == start && hold.next == next)
        }
        select(.english)
        let menu = actions()
        func hasHan(_ s: String) -> Bool {
            s.unicodeScalars.contains { (0x3400...0x9fff).contains($0.value) }
        }
        func verify(_ m: NSMenu) {
            for item in m.items where item.title != "Language / 语言" {
                precondition(!hasHan(item.title), "Untranslated menu item \(item.title)")
                if let child = item.submenu { verify(child) }
            }
        }
        verify(menu)
        precondition(menu.item(withTitle:"Idle · Cuddle a Cat") != nil)
        precondition(menu.item(withTitle:"Wardrobe · " + outfit.title) != nil)
        let previews = menu.item(withTitle:"Preview Actions")!.submenu!
        precondition(previews.items.filter { !$0.isSeparatorItem }.map { $0.title } == Scene.demo.map { $0.title })
        precondition(Set(Scene.demo.map { $0.title }).count == 28)
        let sound = menu.item(withTitle:"Voice & Dialogue")!.submenu!
        let levels = sound.item(withTitle:"Voice Volume")!.submenu!
        precondition(levels.item(withTitle:"0% (Muted)")?.state == .on)
        let english = script.text
        let lines = english.values.flatMap { $0 }
        precondition(english.mapValues { $0.count } == chinese.mapValues { $0.count })
        precondition(Set(lines).count == 168 && lines.allSatisfy { !$0.isEmpty && !hasHan($0) })
        var wrapped = 0
        for (key, rows) in english {
            let round = rows.map { _ in script.draw(key) }
            precondition(Set(round) == Set(rows))
            for (i, line) in rows.enumerated() {
                let url = speaker.playback(line, level:0)?.url
                let expected = key == "longing" ? nil : key + String(format:"-%02d.wav", i + 1)
                precondition(url?.lastPathComponent == expected)
                let box = balloon.measure("Alexandria, " + line, available:320)
                precondition(box.width <= 320 && box.height >= 30 && box.height < 110)
                if box.height > 44 { wrapped += 1 }
            }
        }
        precondition(wrapped > 0)
        precondition(LocalLink.instructions(for:.english).1.contains("defaulting to English"))
        let sample = LocalLink.prompt("today", history:[("dropped","0"),("first","1"),("second","2"),("third","3")], language:.english)
        precondition(!sample.contains("dropped") && sample.contains("MoliYu: 3") && sample.hasSuffix("today"))
        precondition(LocalLink.prompt("plain",history:[],language:.english) == "plain")
        select(.chinese)
        precondition(script.text == chinese)
        cancelExtra()
        print("PASS language selection, live switching, menus, 168 English lines, 156 voice mappings, \(wrapped) wrapped bubbles, chat context")
    }
    func checkWork(){
        func task(_ id:String,_ start:Double,_ kind:String="",_ when:Double=0,_ state:String="inProgress",_ end:Double=0)->WorkItem {
            WorkItem(id:id,state:state,start:start,end:end,lastAction:kind,lastActionTime:when)
        }
        var w=WorkTracker()
        let old=task("old",58,"",0,"completed",99)
        precondition(w.update([old],now:100)==nil && w.mood==nil)
        let job=task("A",101), command=task("A",101,"commandExecution",102)
        _=w.update([job],now:101)
        precondition(w.mood == .reading)
        _=w.update([command],now:102)
        precondition(w.mood == .reading)
        _=w.update([command],now:105)
        precondition(w.mood == .coding)
        _=w.update([command],now:112)
        precondition(w.mood == .reading)
        _=w.update([command],now:126)
        precondition(w.mood == .casting)
        _=w.update([task("B",129),job],now:130)
        precondition(w.current=="A" && w.activeCount==2)
        let ended=task("A",101,"",0,"completed",131)
        _=w.update([task("B",129,"fileChange",131),ended],now:132)
        precondition(w.current=="B" && w.mood == .coding)
        let both=[ended,task("B",129,"",0,"completed",133)]
        precondition(w.update(both,now:134) != nil && w.mood == .success)
        precondition(w.update(both,now:135)==nil)
        _=w.update(both,now:141)
        precondition(w.mood==nil)
        _=w.update([task("C",142,"imageGeneration",142)],now:142)
        precondition(w.mood == .casting)
        precondition(w.update([task("C",142,"",0,"interrupted",143)],now:144)==nil && w.mood==nil)
        _=w.update([task("D",145,"",0,"failed",146)],now:147)
        precondition(w.mood == .stern)
        _=w.update(nil,now:156)
        precondition(w.mood == nil && w.problem)
        let rate=Allowance.parse(["rateLimitsByLimitId":["codex":["primary":["usedPercent":30,"resetsAt":1200],"secondary":["usedPercent":90,"resetsAt":2000]]]],at:180)
        precondition(rate?.weekly==10 && rate?.recent==70 && rate!.low && rate!.fresh(1000) && !rate!.fresh(1200))
        precondition(Allowance.parse([:],at:50)==nil)
        print("PASS task transitions, concurrency, failure/interruption, one-shot event, quota cutoff/reset")
    }
    func checkHabits(){
        var f=Friendship()
        precondition(f.respond(.head,at:0) == .smile && f.respond(.head,at:0.4) == .soften)
        precondition(f.respond(.head,at:1) == .soften && f.respond(.head,at:2) == .gift)
        precondition(f.score==3 && f.respond(.horn,at:3) == .listening)
        precondition(f.respond(.horn,at:4) == .stern && f.respond(.horn,at:11) == .listening)
        var h=Habit()
        h.focus(25,now:100);h.water=102;h.walk=120
        precondition(h.clock(101)=="24:59" && h.poll(1599)==nil)
        precondition(h.poll(1600)?.0 == .stretching && h.end==0 && h.poll(1601)==nil)
        h.focus(0,now:1700)
        print("PASS focus clock and repeat interactions")
    }
    func holdAndVoiceTests(){
        let all=script.text.values.flatMap{$0}
        precondition(Set(all).count==all.count && all.count==168)
        precondition(script.text["body"]!.count>=20 && script.text["pose"]!.count==Scene.fresh.count)
        for k in Spot.allCases {precondition(script.text[k.rawValue]!.count>=10)}
        for (k,group) in script.text{
            let round=group.map{_ in script.draw(k)}
            precondition(Set(round)==Set(group))
            precondition(script.draw(k) != round.last)
        }
        let a=Set((0..<4).map{_ in script.softLine(late:false)})
        let b=Set((0..<4).map{_ in script.softLine(late:true)})
        precondition(a.isDisjoint(with:b) && a.union(b)==Set(script.text["soft"]!))
        var total=0.0,voiced=0
        for (key,rows) in script.text {
            for w in rows {
                let player=speaker.playback(w,level:0)
                if key=="longing" {precondition(player==nil);continue}
                guard let player else{fatalError("Missing audio: "+key)}
                precondition(player.duration>0.8 && player.duration<8.0)
                total+=player.duration;voiced+=1
            }
        }
        precondition(voiced==156)
        print("PASS",all.count,"unique lines, no repeats per round;",voiced,"recordings",Int(total),"seconds")
        for category in ["body","head","intimate","wing","leg","chest","tail","horn","pose","calm","soft"] {
            _=speaker.speak(script.text[category]![0],as:.touch(.head),level:0.0)
            precondition(!speaker.busy)
        }
        let live=speaker.playback(script.text["body"]!.first!,level:0)!
        precondition(live.prepareToPlay() && live.play())
        RunLoop.current.run(until:Date(timeIntervalSinceNow:0.19))
        precondition(live.currentTime>0);live.stop()
        print("PASS muted AVAudioPlayer transport")
        var test=IdleHold()
        var unique=Set<Scene>()
        for i in Scene.restful.indices {
            test.enter(Double(i))
            let current=test.pose!
            unique.insert(current)
            test.enter(Double(i)+0.3,forced:.idle)
            precondition(test.pose==current && test.since==Double(i))
            test.leave()
        }
        precondition(unique.count==Scene.restful.count)
        let before=activeAt
        activeAt=100.0
        precondition(choose(129.99,0).0 == .idle)
        let pose=choose(130,0).0
        precondition(hold.pose==pose)
        let moments:[Double]=[0,54,55,128,299,300,899,900,1799,1800,2699,2700,3600,3601,4600,16500]
        let stages=[0,0,0,0,0,1,1,2,2,3,3,4,4,5,5,5]
        for (i,d) in moments.enumerated(){
            tracker.mood=[Scene.coding,.casting,.success,.stern,.reading][i%5]
            limits=Allowance(recent:1,weekly:10,captured:0,expiry:1400)
            habit.end=80000
            precondition(choose(130+d,1).0==pose)
            precondition(hold.feeling(130+d).rawValue==stages[i])
        }
        habit=Habit();tracker=WorkTracker();limits=nil
        var seen=[Feeling]()
        for t in 0...20000 {
            if let (k,i,mood)=hold.due(130+Double(t),pace:1,allowLong:true) {
                precondition(script.text[k] != nil && (i==nil || i!<8))
                if let last=seen.last {precondition(mood.rawValue>=last.rawValue)}
                seen.append(mood)
                precondition(hold.due(130+Double(t),pace:1,allowLong:true)==nil)
                precondition(choose(130+Double(t),1).0==pose)
            }
        }
        precondition(Set(seen)==Set(Feeling.allCases))
        test.enter(0,forced:.tea)
        precondition(test.due(3602,pace:1,allowLong:true)?.0 == "longing")
        precondition(test.due(4090,pace:1,allowLong:true)?.0 == "soft")
        test.leave();test.enter(0,forced:.tea)
        precondition(test.due(3605,pace:1,allowLong:false)?.2 == .soft)
        tap(.head);precondition(hold.pose==nil && timed?.scene == .smile)
        cancelExtra();friends=Friendship();activeAt=before
        print("PASS 20,001 simulated seconds, locked across work and reminders, 6 stages, manual reset")
    }
    func wardrobeTests(side: CGFloat) {
        precondition(Outfit(saved: nil) == .frost && Outfit(saved: "missing") == .frost)
        precondition(Outfit.collection.count == 4 && Set(Outfit.collection).isSubset(of: Set(Outfit.allCases)))
        precondition(Set(Outfit.allCases.map { $0.title }).count == Outfit.allCases.count)
        // Switch during a held idle animation, including the final return to the original.
        enterIdle(.kitten)
        let since = hold.since, next = hold.next
        for outfit in Array(Outfit.allCases.dropFirst()) + [.frost] {
            art.render(Motion(scene: .kitten, t: 50, elapsed: 28))
            let current = art.atlas.outfit
            let menu = actions().item(withTitle: "衣橱 · " + current.title)!.submenu!
            let rows = menu.items.filter { $0.image != nil }
            precondition(rows.count == Outfit.allCases.count)
            precondition(rows.filter { $0.state == .on }.map { $0.title } == [current.title])
            let before = art.body.picture
            performChoice(menu.item(withTitle: outfit.title)!)
            precondition(art.atlas.outfit == outfit && art.body.picture !== before)
            precondition(Outfit(saved: outfit.rawValue) == outfit)
            precondition(hold.since == since && hold.next == next && hold.pose == .kitten)
            precondition(choose(since + 7200, 0).0 == .kitten && art.pose == .kitten)
            precondition(art.body.picture === art.atlas.body[Pose.kitten.rawValue])
            precondition(volume.percent == 0 && !speaker.busy)
            precondition(art.atlas.body.count == Pose.allCases.count)
            var poses = Set<Pose>()
            for mode in Scene.allCases {
                art.render(Motion(scene: mode, t: 1.6, elapsed: 0.8))
                precondition(art.pose == mode.pose && art.atlas.outfit == outfit)
                precondition(art.curl.isHidden == (art.pose.sitting || outfit.shortHem))
                if art.pose.classic {
                    precondition(art.body.picture === art.atlas.body[Pose.stand.rawValue])
                }
                if outfit.shortHem && mode == .idle {
                    let shin = art.body.convert(at(308, 466), to: art.canvas)
                    let gap = art.body.convert(at(155, 584), to: art.canvas)
                    precondition(art.part(at: shin) == .leg)
                    precondition(art.part(at: gap) == nil)
                }
                poses.insert(art.pose)
                let layer = art.pose.classic ? art.head : art.body
                precondition(layer.picture === art.atlas.body[art.pose.rawValue])
                var seen = Set<Spot>()
                for i in 1..<74 {
                    for j in 1..<74 {
                        let p = P(x: CGFloat(i)*side/74, y: CGFloat(j)*side/74)
                        if let spot = art.part(at: p) { seen.insert(spot) }
                    }
                }
                let missing = Set(Spot.allCases).subtracting(seen)
                precondition(missing.isEmpty, "Missing \(outfit) \(mode) \(missing)")
                precondition(art.part(at: P(x: 2, y: 2)) == nil)
            }
            art.render(Motion(closed: true))
            precondition(art.pose == .blink && art.head.picture === art.atlas.body[Pose.blink.rawValue])
            poses.insert(.blink)
            precondition(poses == Set(Pose.allCases))
            print("PASS", outfit.title, Scene.allCases.count, "scenes,", poses.count, "poses,", Spot.allCases.count, "zones per scene")
        }
        cancelExtra()
        art.render(Motion())
    }

    func runTests(){
        guard let screen=window.screen else {fatalError("Window missing")}
        let area=screen.visibleFrame, first=window.frame
        let side=first.width
        precondition(area.contains(first) && first==anchored(sizes[index],in:area))
        precondition(!window.isKeyWindow && !window.canBecomeKey && !window.isOpaque)
        precondition(art.atlas.body.count==Pose.allCases.count)
        checkWork();checkHabits();holdAndVoiceTests()
        wardrobeTests(side: side)
        let points: [Spot: P] = [.body:P(x:side*0.586,y:side*0.39),.chest:P(x:side*0.47,y:side*0.738),.leg:P(x:side*0.46,y:side*0.309),.intimate:P(x:side*0.493,y:side*0.53),.head:P(x:side*0.5,y:side*0.85),
                .horn:P(x:side*0.46875,y:side*0.9583),.tail:P(x:side*0.84375,y:side*0.375),
                .wing:P(x:side*0.25,y:side*0.70)]
        let canProbe = !displayUnavailable()
        func testHit(_ local:P,_ expected: Bool,ghost:Bool=false) {
            let global=window.convertPoint(toScreen:local)
            hitPolicy(global,ghost:ghost)
            precondition(window.ignoresMouseEvents != expected)
            CATransaction.flush()
            RunLoop.main.run(until:Date(timeIntervalSinceNow:0.08))
            if !canProbe || displayUnavailable(){return}
            let front=NSWindow.windowNumber(at:global,belowWindowWithWindowNumber:0)
            precondition((front==window.windowNumber)==expected)
        }
        testHit(points[.body]!,true)
        testHit(P(x:2,y:1),false)
        testHit(points[.body]!,false,ghost:true)
        testHit(points[.tail]!,true)
        print(canProbe ? "PASS real WindowServer click routing, transparent gap and bypass":"PASS hit policy; OS foreground probe skipped while screen unavailable")
        func mouse(_ type:NSEvent.EventType,_ global:P,_ clicks:Int=1)->NSEvent{
            NSEvent.mouseEvent(with:type,location:window.convertPoint(fromScreen:global),modifierFlags:[],
                timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:window.windowNumber,context:nil,
                eventNumber:32,clickCount:clicks,pressure:1)!
        }
        for (spot,mode) in [(Spot.head,Scene.smile),(.horn,.listening),(.tail,.tail),(.wing,.flap),(.chest,.soften),(.leg,.sitting),(.intimate,.stern),(.body,.wink)] {
            cancelExtra()
            let p=points[spot]!
            if part(at:p) != spot { print("Hit error",spot,p,part(at:p) as Any) }
            precondition(part(at:p)==spot)
            let g=window.convertPoint(toScreen:p)
            view.mouseDown(with:mouse(.leftMouseDown,g))
            view.mouseUp(with:mouse(.leftMouseUp,g))
            precondition(timed?.scene==mode)
        }
        let grab=P(x:first.midX,y:first.midY),drop=P(x:first.midX-117,y:first.midY+104)
        view.mouseDown(with:mouse(.leftMouseDown,grab))
        view.mouseDragged(with:mouse(.leftMouseDragged,drop))
        precondition(view.dragging && choose(age,0).0 == .carry && window.frame.minX==first.minX-117)
        view.mouseUp(with:mouse(.leftMouseUp,drop))
        precondition(!docked && !view.pressed && timed?.scene == .wink)
        home();precondition(window.frame==first && docked)
        for i in [0,2,3,1] {
            resize(i)
            precondition(view.bounds.width==sizes[i] && window.frame==anchored(sizes[i],in:area))
        }
        let ledge=Ledge(id:20,frame:NSRect(x:area.minX+40,y:area.minY+40,width:450,height:250))
        precondition(ledge.seat(190,in:area) != nil && Ledge(id:21,frame:area).seat(side,in:area)==nil)
        sit();precondition(choose(age,0).0 == .sitting)
        sit();precondition(docked)
        toggleRest();precondition(choose(age,0).0 == .sleeping)
        toggleRest();precondition(!resting && timed?.scene == .stretching)
        let gown=window.convertPoint(toScreen:points[.body]!)
        view.mouseDown(with:mouse(.leftMouseDown,gown,2));view.mouseUp(with:mouse(.leftMouseUp,gown,2))
        precondition(timed?.scene == .wink)
        let m=actions()
        let idle=m.item(withTitle:"待机姿势")!.submenu!
        performChoice(idle.item(withTitle:"膝上抱猫")!);precondition(choose(age+8000,1).0 == .kitten)
        cancelExtra()
        let sound=m.item(withTitle:"语音与台词")!.submenu!
        precondition(sound.item(withTitle:"试听待机情绪")!.submenu!.items.count==6)
        precondition(sound.item(withTitle:"试听触摸台词")!.submenu!.items.count==8)
        let level=sound.item(withTitle:"语音音量")!.submenu!
        let zero=level.item(withTitle:"0%（静音）")!
        let toggle=sound.item(withTitle:"启用语音")!
        precondition(level.items.count==7 && zero.state == .on && toggle.state == .off)
        precondition(VoiceVolume(saved:70,enabled:false).percent==0)
        precondition(volume.level==0)
        performChoice(level.item(withTitle:"30%")!)
        precondition(volume.percent==30 && volume.level==0.3)
        // The queued player cannot start until we yield the main thread.
        let clip=script.text["head"]![0]
        _=speaker.speak(clip,as:.touch(.head),level:volume.level)
        precondition(speaker.busy)
        performChoice(zero)
        precondition(volume.level==0 && !speaker.busy && volume.previous==30)
        let restored=VoiceVolume(saved:volume.percent,enabled:false,previous:volume.previous)
        precondition(restored.level==0 && restored.previous==30)
        performChoice(toggle);precondition(volume.percent==30)
        performChoice(toggle);precondition(volume.percent==0)
        let refreshed=actions().item(withTitle:"语音与台词")!.submenu!
        precondition(refreshed.item(withTitle:"语音音量")!.submenu!.items.first!.state == .on)
        precondition(!speaker.busy && flag("lines"))
        print("PASS 0% default, mute cancels playback, restores 30%, bubbles remain enabled")
        let menu=m.item(withTitle:"动作预览")!.submenu!
        precondition(Set(Scene.demo) == Set(Scene.allCases))
        precondition(menu.items.filter { !$0.isSeparatorItem }.map { $0.title } == Scene.demo.map { $0.title })
        performChoice(menu.items.last!);precondition(timed?.scene == .gala)
        let expires = timed?.end
        changeOutfit(.rose)
        precondition(timed?.scene == .gala && timed?.end == expires)
        performChoice(m.item(withTitle:"演一遍所有动作")!)
        let t=reel!
        changeOutfit(.frost)
        precondition(reel == t)
        for (i,scene) in Scene.demo.enumerated() {precondition(choose(t+Double(i)*3.4+0.2,0).0==scene)}
        _=choose(t+100,0);precondition(reel==nil)
        print("PASS gestures, drag, edge, position, size, menus, reel, outfit and double-click routing")
        let sample:Packet=["id":"demo","ephemeral":true,"environments":[Any]()]
        var config:Packet=["thread":sample,"modelProvider":"openai","isolatedDynamicTools":true,"sandbox":["type":"readOnly"],"instructionSources":[Any]()]
        precondition(LocalLink.isolatedID(config)=="demo")
        config["isolatedDynamicTools"]=false
        precondition(LocalLink.isolatedID(config)==nil)
        showChat()
        precondition(chatting && choose(age,0).0 == .listening)
        precondition(area.contains(chat!.frame) && !chat!.frame.intersects(window.frame))
        changeLanguage(.english)
        precondition(chatting && chat!.contentView!.subviews.contains { ($0 as? NSTextField)?.placeholderString == "Say something to MoliYu…" })
        changeLanguage(.chinese)
        precondition(chatting && chat!.contentView!.subviews.contains { ($0 as? NSTextField)?.placeholderString == "跟茉莉雨说句话…" })
        chat?.shut();precondition(!chatting)
        print("PASS chat placement, dismissal and isolated thread gate")
        checkLanguages()
        NSApp.terminate(nil)
    }
}
