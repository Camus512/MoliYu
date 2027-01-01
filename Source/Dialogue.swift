import AppKit

/// State exists only while the user keeps this panel open.
final class Dialogue:NSPanel,NSTextFieldDelegate {
    weak var owner:Companion?
    private let log=NSTextView(),scroll=NSScrollView(),entry=NSTextField()
    private let send=NSButton(),closeButton=NSButton(),titleLabel=NSTextField(labelWithString:"")
    private let foot=NSTextField(labelWithString:"")
    private var onlyGreeting=false
    private var turns=[(String,String)](),pending=""
    private(set) var request:LocalLink?
    private let gold=0xfce4a8
    let w:CGFloat=352, h:CGFloat=265
    var waiting:Bool {request != nil}
    override var canBecomeKey:Bool {true}
    override var canBecomeMain:Bool {false}
    init(_ pet:Companion){
        super.init(contentRect:NSRect(x:0,y:0,width:352,height:265),styleMask:[.borderless],backing:.buffered,defer:false)
        owner=pet;isOpaque=false;backgroundColor = .clear;level = .floating;isFloatingPanel=true
        isReleasedWhenClosed=false;hidesOnDeactivate=false;hasShadow=true;animationBehavior = .none
        collectionBehavior=[.moveToActiveSpace,.fullScreenAuxiliary,.ignoresCycle]
        appearance=NSAppearance(named:.darkAqua)
        let box=NSView(frame:NSRect(x:0,y:0,width:w,height:h))
        contentView=box;box.wantsLayer=true
        box.layer?.backgroundColor=rgb(0x1c1a2c,0.985).cgColor
        box.layer?.cornerRadius=19;box.layer?.borderWidth=1;box.layer?.borderColor=rgb(0x716988,0.92).cgColor
        titleLabel.frame=NSRect(x:17,y:228,width:256,height:22)
        titleLabel.font = .systemFont(ofSize:15,weight:.semibold);titleLabel.textColor=rgb(0xf8f6ff)
        box.addSubview(titleLabel)
        closeButton.frame=NSRect(x:310,y:225,width:28,height:28)
        closeButton.title=""
        closeButton.isBordered=false;closeButton.contentTintColor=rgb(0xd3c9e9)
        closeButton.target=self;closeButton.action=#selector(shut)
        box.addSubview(closeButton)
        let rule=NSView(frame:NSRect(x:17,y:216,width:w-34,height:1))
        rule.wantsLayer=true;rule.layer?.backgroundColor=rgb(0x363247).cgColor;box.addSubview(rule)
        scroll.frame=NSRect(x:15,y:86,width:w-30,height:121)
        scroll.hasVerticalScroller=true;scroll.autohidesScrollers=true;scroll.drawsBackground=false;scroll.scrollerStyle = .overlay
        log.frame=NSRect(x:0,y:0,width:scroll.contentSize.width,height:scroll.contentSize.height)
        log.drawsBackground=false;log.isEditable=false;log.isSelectable=true;log.allowsUndo=false
        log.isHorizontallyResizable=false;log.isVerticallyResizable=true
        log.autoresizingMask=[.width];log.textContainer?.widthTracksTextView=true
        log.textContainer?.containerSize=NSSize(width:scroll.contentSize.width,height:CGFloat.greatestFiniteMagnitude)
        log.textContainer?.lineFragmentPadding=2
        log.maxSize=NSSize(width:scroll.contentSize.width,height:CGFloat.greatestFiniteMagnitude)
        scroll.documentView=log;box.addSubview(scroll)
        let round=NSView(frame:NSRect(x:16,y:36,width:254,height:35))
        round.wantsLayer=true;round.layer?.backgroundColor=rgb(0x302d45).cgColor;round.layer?.cornerRadius=10
        box.addSubview(round)
        entry.frame=NSRect(x:25,y:43,width:235,height:23);entry.focusRingType = .none
        entry.isBezeled=false;entry.drawsBackground=false;entry.textColor=rgb(0xfdfaff)
        entry.font = .systemFont(ofSize:14)
        entry.usesSingleLineMode=true;entry.cell?.isScrollable=true;entry.delegate=self
        entry.cell?.sendsActionOnEndEditing=false
        entry.target=self;entry.action=#selector(submit);box.addSubview(entry)
        send.frame=NSRect(x:279,y:36,width:57,height:35);send.isBordered=false;send.wantsLayer=true
        send.layer?.cornerRadius=10;send.layer?.backgroundColor=rgb(0xd8cbfa).cgColor
        send.target=self;send.action=#selector(submit);box.addSubview(send)
        foot.frame=NSRect(x:17,y:10,width:324,height:17);foot.font = .systemFont(ofSize:11)
        foot.textColor=rgb(0xbfb7d6)
        box.addSubview(foot);refreshLanguage()
    }
    func place(over host:NSWindow){
        guard let area=host.screen?.visibleFrame else{return}
        let p=host.frame
        var f=NSRect(x:p.midX-w/2,y:p.maxY+6,width:w,height:h)
        if f.maxY>area.maxY {
            f.origin.x=p.minX-w-6>area.minX ? p.minX-w-6:p.maxX+6
            f.origin.y=p.midY-h/2
        }
        let next=fit(f,area)
        if frame.origin != next.origin {setFrameOrigin(next.origin)}
    }
    func reveal(){
        guard let pet=owner else{return}
        pet.balloon.dismiss();pet.tag.update("",for:pet.window,accent:0)
        if !isVisible {
            turns.removeAll();log.string=""
            greet()
        }
        place(over:pet.window)
        if !pet.check {NSApp.activate(ignoringOtherApps:true)}
        makeKeyAndOrderFront(nil);makeFirstResponder(entry)
    }
    private func greet() {
        let name = owner?.penName ?? ""
        let prefix = name.isEmpty ? "" : name + L("，", ", ")
        let greeting = L("终于肯来找我了？说吧，我听着呢。", "So you finally came to see me. Go on, I’m listening.")
        line(L("茉莉雨", "MoliYu"), prefix + greeting, gold)
        onlyGreeting = true
    }
    func refreshLanguage() {
        closeButton.image = NSImage(systemSymbolName:"xmark.circle.fill", accessibilityDescription:L("关闭并清空对话", "Close and clear chat"))
        closeButton.toolTip = L("关闭并清空临时对话 (Esc)", "Close and clear this chat (Esc)")
        entry.placeholderString = L("跟茉莉雨说句话…", "Say something to MoliYu…")
        // Keep any draft, transcript and in-flight request intact.
        if isVisible && onlyGreeting {
            log.string = ""
            greet()
        }
        style()
    }
    func style(){
        titleLabel.stringValue=waiting ? L("✦   茉莉雨正在想…", "✦   MoliYu is thinking…") : L("✦   茉莉雨", "✦   MoliYu")
        foot.stringValue=L("临时对话  ·  发送会使用 Codex 额度  ·  关闭清空", "Uses Codex quota  ·  Close to clear this chat")
        send.attributedTitle=NSAttributedString(string:waiting ? L("停止", "Stop"):L("发送", "Send"),attributes:[.font:NSFont.systemFont(ofSize:13,weight:.semibold),.foregroundColor:rgb(0x241c37)])
        entry.isEditable = !waiting
    }
    private func line(_ who:String,_ text:String,_ color:Int){
        onlyGreeting=false
        guard let store=log.textStorage else{return}
        let para=NSMutableParagraphStyle();para.lineSpacing=3;para.paragraphSpacing=7
        let label=NSAttributedString(string:who+"   ",attributes:[.font:NSFont.systemFont(ofSize:13,weight:.semibold),.foregroundColor:rgb(color),.paragraphStyle:para])
        let body=NSAttributedString(string:text+"\n",attributes:[.font:NSFont.systemFont(ofSize:14),.foregroundColor:rgb(0xf0edfa),.paragraphStyle:para])
        store.beginEditing();store.append(label);store.append(body);store.endEditing()
        log.scrollToEndOfDocument(nil)
    }
    func remind(_ text:String){line(L("提醒", "Reminder"),text,0xaaefdf)}
    @objc func submit(_ sender:Any?){
        guard let pet=owner,!pet.check else{return}
        if waiting {stop();line(L("提示", "Notice"),L("已停止。", "Stopped."),0xd1c7ec);makeFirstResponder(entry);return}
        if let editor=entry.currentEditor() as? NSTextView,editor.hasMarkedText(){return}
        let q=entry.stringValue.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !q.isEmpty else{return}
        if q.count>800 {line(L("提示", "Notice"),L("小窗一次最多发送 800 字。", "Messages can be up to 800 characters."),0xd1c7ec);return}
        entry.stringValue="";pending=q;line(L("你", "You"),q,0xa6ddff)
        let job=LocalLink(),history=turns,language=AppLanguage.current
        request=job;style();pet.cancelExtra()
        DispatchQueue.global(qos:.userInitiated).async { [weak self] in
            let result=Result {try job.reply(q,history:history,language:language)}
            DispatchQueue.main.async {
                guard let self,self.request === job,let owner=self.owner else{return}
                self.request=nil;self.pending=""
                switch result {
                case .success(let text):
                    self.turns.append((q,text));self.turns=Array(self.turns.suffix(3))
                    self.line(L("茉莉雨", "MoliYu"),text,self.gold);owner.act(.smile,for:2.4)
                case .failure(let error):
                    let problem=(error as? LinkError) ?? .requestFailed
                    self.line(L("提示", "Notice"),problem.message,0xffaeac)
                    self.entry.stringValue=q;owner.act(.listening,for:1.4)
                }
                self.style()
                if self.isKeyWindow { self.makeFirstResponder(self.entry) }
            }
        }
    }
    func stop(){
        request?.cancel();request=nil
        if !pending.isEmpty {entry.stringValue=pending}
        pending="";style()
    }
    @objc func shut(){
        stop();orderOut(nil);endEditing(for:entry);entry.stringValue="";log.string="";turns.removeAll()
        undoManager?.removeAllActions()
        owner?.leaveIdle()
    }
    override func cancelOperation(_ sender:Any?){shut()}
    override func performKeyEquivalent(with event:NSEvent)->Bool{
        if event.modifierFlags.contains(.command),let key=event.charactersIgnoringModifiers {
            let shortcuts=["c":"copy:","x":"cut:","v":"paste:","a":"selectAll:"]
            if let code=shortcuts[key] {return NSApp.sendAction(NSSelectorFromString(code),to:nil,from:self)}
            if key=="w"{shut();return true}
        }
        return super.performKeyEquivalent(with:event)
    }
    func control(_ control:NSControl,textView:NSTextView,doCommandBy commandSelector:Selector)->Bool{
        if commandSelector == #selector(cancelOperation(_:)) {shut();return true}
        return false
    }
}
