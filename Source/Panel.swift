import AppKit
import QuartzCore

final class FloatingPanel:NSPanel {
    init(_ frame:NSRect) {
        super.init(contentRect:frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        hasShadow = false;isOpaque = false;backgroundColor = .clear
        isReleasedWhenClosed = false;hidesOnDeactivate = false
        level = .floating;isFloatingPanel = true;animationBehavior = .none
        becomesKeyOnlyIfNeeded = true
        collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        isMovableByWindowBackground = false
        isRestorable = false
    }
    override var canBecomeKey:Bool { false }
    override var canBecomeMain:Bool { false }
}

func fit(_ rect:NSRect,_ area:NSRect) -> NSRect {
    let x = max(area.minX,min(area.maxX-rect.width,rect.minX))
    let y = max(area.minY,min(area.maxY-rect.height,rect.minY))
    return NSRect(x:x.rounded(),y:y.rounded(),width:rect.width,height:rect.height)
}
func anchored(_ side:CGFloat,in area:NSRect) -> NSRect {
    fit(NSRect(x:area.maxX-side-2,y:area.minY+1,width:side,height:side),area)
}

final class Portrait:NSView {
    weak var owner:Companion?
    private var down:NSPoint?
    private var origin:NSPoint = .zero
    private var touched:Spot = .body
    var pressed:Bool { down != nil }
    private(set) var dragging = false
    override func acceptsFirstMouse(for event:NSEvent?) -> Bool { true }
    override var acceptsFirstResponder:Bool { false }
    override func mouseDown(with event:NSEvent){
        if event.modifierFlags.contains(.control) { rightMouseDown(with:event);return }
        guard let win = window,let owner else { return }
        origin = win.frame.origin
        down = win.convertPoint(toScreen:event.locationInWindow)
        let p=convert(event.locationInWindow,from:nil)
        touched = owner.part(at:p) ?? .body
        owner.pressedAt=p
        dragging = false
    }
    override func mouseDragged(with event:NSEvent){
        guard let down,let win = window,let owner else { return }
        let cursor = win.convertPoint(toScreen:event.locationInWindow)
        let dx = cursor.x-down.x, dy = cursor.y-down.y
        if !dragging {
            guard dx*dx + dy*dy > 12 else { return }
            dragging = true
            owner.beginDrag()
        }
        let screen = NSScreen.screens.first{ $0.frame.contains(cursor) } ?? win.screen ?? NSScreen.main
        if let screen {
            let target = NSRect(origin:NSPoint(x:origin.x+dx,y:origin.y+dy),size:win.frame.size)
            win.setFrameOrigin(fit(target, screen.visibleFrame).origin)
        }
    }
    override func mouseUp(with event:NSEvent) {
        guard down != nil else { return }
        down = nil
        if dragging { owner?.stopDrag();dragging = false }
        else if event.clickCount == 2 && touched == .body { owner?.openChat() }
        else if event.clickCount >= 1 {
            owner?.lastSpot=touched
            owner?.contactUntil=(owner?.age ?? 0)+0.85
            owner?.tap(touched)
        }
    }
    override func rightMouseDown(with event:NSEvent) {
        down = nil
        if dragging { owner?.stopDrag();dragging = false }
        owner?.popup(event)
    }
}

// A click-through balloon. Nothing here takes the keyboard, reads text or writes history.
final class Balloon {
    let panel = FloatingPanel(NSRect(x:0,y:0,width:200,height:36))
    let label = NSTextField(labelWithString:"")
    private var revision = 0
    init(){
        panel.ignoresMouseEvents = true
        let holder = NSView(frame:panel.frame)
        holder.wantsLayer = true
        holder.layer?.backgroundColor = rgb(0x211f36,0.94).cgColor
        holder.layer?.borderColor = rgb(0xcfc2fa,0.57).cgColor
        holder.layer?.borderWidth = 1
        holder.layer?.cornerRadius = 16
        panel.contentView = holder
        label.textColor = rgb(0xfffaff)
        label.font = .systemFont(ofSize:13,weight:.medium)
        label.alignment = .center
        label.usesSingleLineMode = false
        label.maximumNumberOfLines = 0
        label.cell?.wraps = true
        label.lineBreakMode = .byWordWrapping
        holder.addSubview(label)
    }
    func dismiss(){
        revision += 1
        panel.orderOut(nil)
    }
    func measure(_ text: String, available: CGFloat) -> NSSize {
        label.stringValue = "✦  " + text
        let limit = max(1, min(330, available - 36))
        let width = min(limit, ceil(label.cell!.cellSize.width) + 4)
        let bounds = NSRect(x: 0, y: 0, width: width, height: .greatestFiniteMagnitude)
        let height = ceil(label.cell!.cellSize(forBounds: bounds).height)
        label.frame = NSRect(x: 12, y: 9, width: width, height: height)
        return NSSize(width: width + 24, height: height + 18)
    }
    func show(_ text:String,for host:NSWindow,seconds:Double = 2.8){
        guard let area = host.screen?.visibleFrame else { return }
        revision += 1
        let ticket = revision
        let size = measure(text, available: area.width)
        let w = size.width, h = size.height
        let x = host.frame.midX-host.frame.width*0.035-w/2
        let y = host.frame.maxY+h < area.maxY ? host.frame.maxY-1 : host.frame.minY-h
        let f = fit(NSRect(x:x,y:y,width:w,height:h),area)
        panel.setFrame(f,display:true)
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        DispatchQueue.main.asyncAfter(deadline:.now()+seconds) { [weak self] in
            guard let self,self.revision == ticket else { return }
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.22
                self.panel.animator().alphaValue = 0
            } completionHandler: {
                if self.revision == ticket { self.dismiss() }
            }
        }
    }
}

struct Ledge {
    let id:CGWindowID
    let frame:NSRect
    // Only use window identifiers and geometry. No titles or screen pixels.
    static func find(_ id:CGWindowID?=nil) -> Ledge? {
        guard let primary=NSScreen.screens.first else{return nil}
        let list=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] ?? []
        for info in list {
            guard (info[kCGWindowLayer as String] as? Int)==0,
                  (info[kCGWindowOwnerPID as String] as? pid_t) != getpid(),
                  let num=info[kCGWindowNumber as String] as? CGWindowID,id==nil || id==num,
                  let b=info[kCGWindowBounds as String] as? [String:CGFloat],
                  let x=b["X"],let y=b["Y"],let w=b["Width"],let h=b["Height"],w>205,h>100 else{continue}
            return Ledge(id:num,frame:NSRect(x:x,y:primary.frame.maxY-y-h,width:w,height:h))
        }
        return nil
    }
    func seat(_ side:CGFloat,in area:NSRect)->NSRect?{
        let y=frame.maxY-side*0.467
        guard y+side<=area.maxY+3,y>=area.minY else{return nil}
        return fit(NSRect(x:frame.maxX-0.86*side,y:y,width:side,height:side),area)
    }
}

final class StatusTag {
    let win=FloatingPanel(NSRect(x:0,y:0,width:100,height:24))
    let text=NSTextField(labelWithString:""), dot=NSView()
    var value="";var oldFrame=NSRect.zero
    init(){
        win.ignoresMouseEvents=true
        let v=NSView(frame:win.frame)
        v.wantsLayer=true;v.layer?.cornerRadius=12
        v.layer?.borderColor=rgb(0xccc3fa,0.42).cgColor;v.layer?.borderWidth=0.7
        v.layer?.backgroundColor=rgb(0x221f37,0.90).cgColor
        win.contentView=v;dot.wantsLayer=true;dot.layer?.cornerRadius=3
        dot.frame=NSRect(x:11,y:9,width:6,height:6)
        v.addSubview(dot)
        text.font = .monospacedDigitSystemFont(ofSize:11,weight:.medium)
        text.textColor=rgb(0xfcfaff);v.addSubview(text)
    }
    func update(_ title:String,for target:NSWindow,accent:Int){
        if title.isEmpty {if win.isVisible{win.orderOut(nil)};return}
        if win.isVisible && value==title && oldFrame==target.frame{return}
        guard let area=target.screen?.visibleFrame else{return}
        value=title;oldFrame=target.frame
        text.stringValue=title;text.sizeToFit()
        dot.layer?.backgroundColor=rgb(accent).cgColor
        let w=text.frame.width.rounded(.up)+35
        let y=target.frame.maxY+25<area.maxY ? target.frame.maxY:target.frame.minY-24
        let f=fit(NSRect(x:target.frame.midX-w/2,y:y,width:w,height:24),area)
        win.setFrame(f,display:true)
        text.setFrameOrigin(NSPoint(x:22,y:(24-text.frame.height)/2))
        win.orderFrontRegardless()
    }
}
