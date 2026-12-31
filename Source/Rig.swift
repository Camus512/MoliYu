import AppKit
import QuartzCore

final class Rig {
    private(set) var atlas = Drawings()
    private var lastMotion = Motion()
    let canvas=CALayer(),root=CALayer(), plane=CALayer()
    let right=Joint(),left=Joint(),tail=Joint(), curl=Joint(),body=Joint(),head=Joint(),jewel=Joint()
    let locks=[Joint(),Joint()]
    private let eyelid = CALayer()
    let glances=[CALayer(),CALayer()]
    private var irisRects = Outfit.frost.eyes
    var pose:Pose = .stand, scene:Scene = .idle
    var fx:FX!
    var zoom:CGFloat=1
    var oldClassic:Bool?=nil

    init(){
        noImplicit {
            for l in [root,plane] {
                l.bounds=CGRect(x:0,y:0,width:field,height:field)
                l.anchorPoint = .zero;l.position = .zero
            }
            canvas.addSublayer(root)
            root.addSublayer(plane)
            for n in [left,right,tail,curl,locks[0],locks[1],body,head,jewel]{plane.addSublayer(n)}
            for n in [left,right] {n.select(atlas.parts[0])}
            tail.select(atlas.parts[1]);curl.select(atlas.parts[1])
            curl.contentsRect=CGRect(x:0,y:0,width:0.52,height:0.332)
            for n in locks {n.select(atlas.parts[2])}
            jewel.select(atlas.parts[3])
            for glance in glances { head.addSublayer(glance) }
            // Where the wink drawing has both eyes open, animate one eyelid
            // from the matching blink frame, registered to that costume.
            eyelid.bounds = CGRect(x: 0, y: 0, width: 27, height: 20)
            eyelid.cornerRadius = 9
            eyelid.masksToBounds = true
            head.addSublayer(eyelid)
            setEyes()
            fx=FX(plane)
            layout(288);render(Motion())
        }
    }
    private func setEyes() {
        irisRects = atlas.outfit.eyes
        let eye = irisRects[1]
        eyelid.contents = atlas.outfit.needsLid ? atlas.body[Pose.blink.rawValue].image : nil
        eyelid.position = at(eye.midX - 1, eye.midY)
        eyelid.contentsRect = CGRect(x: (eye.midX - 14 - atlas.outfit.closedShift)/field,
                                    y: 1 - (eye.midY + 10)/field, width: 27/field, height: 20/field)
        for (glance, r) in zip(glances, irisRects) {
            glance.bounds = CGRect(origin: .zero, size: r.size)
            glance.contents = atlas.body[0].image
            glance.contentsRect = CGRect(x: r.minX/field, y: 1-r.maxY/field,
                                         width: r.width/field, height: r.height/field)
            let cut = CAShapeLayer()
            cut.path = CGPath(ellipseIn: glance.bounds.insetBy(dx: 1.1, dy: 0.35), transform: nil)
            glance.mask = cut
        }
    }

    func wear(_ outfit: Outfit) {
        guard atlas.outfit != outfit else { return }
        // Decode just the next set. Repaint all layers in the same transaction.
        let next = Drawings(outfit)
        noImplicit {
            atlas = next
            head.select(next.body[0])
            setEyes()
            oldClassic = nil
            render(lastMotion)
        }
    }

    func layout(_ size:CGFloat) {
        noImplicit {
            canvas.frame=CGRect(x:0,y:0,width:size,height:size)
            zoom=(size-12)/field
            root.position=P(x:6,y:6)
            root.transform=CATransform3DMakeScale(zoom,zoom,1)
        }
    }
    // The face pivots at the nape. The duplicate costume under the collar covers
    // the overlap of two drawings when the head leans to look at the pointer.
    private func split(_ classic:Bool){
        if oldClassic==classic{return}
        oldClassic=classic
        head.isHidden = !classic
        jewel.isHidden = !classic || Outfit.collection.contains(atlas.outfit)
        for l in locks {l.isHidden = !classic}
        if !classic {body.mask=nil;return}
        head.position(316,116,field,field,pivot:P(x:316/field,y:116/field))
        func fade(_ upper:Bool)->CAGradientLayer{
            let mask=CAGradientLayer();mask.frame=CGRect(x:0,y:0,width:field,height:field)
            mask.startPoint=P(x:0.5,y:1);mask.endPoint=P(x:0.5,y:0)
            let a=NSColor.black.cgColor,b=NSColor.clear.cgColor
            mask.colors=upper ? [a,b]:[b,a]
            if atlas.outfit == .star || irisRects[0].midY > 94 {
                mask.locations = upper ? [0.203,0.234] : [0.176,0.20]
            } else {
                mask.locations = upper ? [0.183,0.221] : [0.155,0.179]
            }
            return mask
        }
        head.mask=fade(true);body.mask=fade(false)
    }
    func render(_ m:Motion){
        noImplicit {
            lastMotion=m;scene=m.scene;pose=m.pose
            let rest=pose == .sleep, sitting=pose.sitting
            let t=m.lowMotion ? 0:m.t
            let age=m.elapsed
            let breathe=m.beat
            let flight=m.lift
            let sharp:CGFloat = (scene == .flap || flight>0) && !m.lowMotion ? 1:0
            let rootY:CGFloat=flight*6+(sitting ? -3:2)
            let jump:CGFloat = m.lowMotion ? 0:scene == .success ? min(1,age*3)*exp(-age*1.7)*22*abs(sin(6*age)):0
            let air:CGFloat = m.lowMotion ? 0:flight*5*sin(8*t)
            plane.position=P(x:0,y:rootY+jump+air)
            let pic=atlas.body[pose.rawValue]
            split(pose.classic)
            if pose.classic {
                body.select(atlas.body[0])
                body.position(313.5,313.5,field,field)
                let tip:CGFloat = scene == .listening ? -0.087 : scene == .smile ? 0.064:0
                let x=m.x,y=m.y
                head.select(pic)
                eyelid.isHidden = !atlas.outfit.needsLid || pose != .wink
                let offset = (pose == .smile || pose == .blink) ? atlas.outfit.closedShift : 0
                head.position=at(316+x*3+offset,116-1.24*breathe-y*1.55)
                head.rotate(-0.037*x-0.016*sin(1.15*t)+tip-m.drag*0.038,0.13*x,-0.099*y)
                for (n,r) in zip(glances,irisRects) {
                    n.isHidden = pose != .stand
                    if !n.isHidden { n.position=at(r.midX+x*1.42,r.midY-y*0.72) }
                }
                for i in 0..<2 {
                    let side:CGFloat=i==0 ? -1:1
                    let l=locks[i]
                    l.position(315+side*40,87,192,202,pivot:P(x:0.628,y:0.06))
                    l.rotate(side*(0.173+0.072*sin(1.81*t+side))+m.drag*0.15+0.018*x,0,0,flip:i==1)
                }
                jewel.position(337,258,58,76,pivot:P(x:0.49,y:0.181))
                jewel.rotate(0.123+0.107*sin(2.15*t)+0.38*m.drag)
            } else {
                let hh:CGFloat=pose == .cushion ? 564:pose.sitting ? 523:pose == .cast ? 557:580
                let ww=hh*CGFloat(pic.image.width)/CGFloat(pic.image.height)
                let midX:CGFloat=pose == .read ? 290:pose == .type ? 310:pose == .wave ? 296:313.5
                let yShift:CGFloat=pose == .type ? 1.1*sin(t*10):0
                let lift:CGFloat=pose == .cast ? 4*sin(t*2.0):0
                body.position(midX,field-hh/2-10-1.4*breathe-yShift-lift,ww,hh)
                body.select(pic)
            }
            let tailJerk:CGFloat = scene == .tail && !m.lowMotion ? exp(-age*1.27)*sin(age*10.5)*0.385:0
            let breath:CGFloat=0.059*sin(t*1.56-0.68)+0.026*sin(t*2.4)
            let flick=breath+tailJerk-0.125*m.drag
            let retreat:CGFloat=scene == .tail ? min(1,age*5)*0.37:0
            let lounge=pose == .cushion || pose == .kitten
            let anchor: CGFloat = lounge ? 380 : atlas.outfit.shortHem ? (sitting ? 339 : 324) : 356
            tail.position(anchor,lounge ? 317:sitting ? 347:305,lounge ? 284:sitting ? 257:275,sitting ? 253:285,pivot:P(x:0.12,y:0.211))
            tail.rotate(-0.23+flick,0.29+m.drag*0.154+retreat)
            // Long skirts hide the join to the extra curl on the left.
            // With bare legs the full tail on the right already shows its tip.
            curl.isHidden = sitting || atlas.outfit.shortHem
            curl.position(228,520,216,118,pivot:P(x:0.965,y:0.48))
            curl.rotate(-0.17+0.122*sin(t*1.56-1.5)+0.13*m.drag-0.61*tailJerk)
            let phase = sin(t*1.85-0.55)
            let beat:CGFloat = (m.lowMotion ? 0:0.036*phase)+sharp*0.235*sin(10.9*age)
            for (n,s) in [(right,CGFloat(1)),(left,CGFloat(-1))] {
                let base:CGFloat=pose == .cushion ? 287:sitting ? 276:pose == .cast ? 241:205
                let spread:CGFloat=flight>0 ? 0.25:rest ? 1.04:lounge ? 0.51:sitting ? 0.78:scene == .casting || scene == .gift ? 0.18:0.55
                let roll:CGFloat=flight>0 ? 0.265:rest ? -0.64:lounge ? -0.17:sitting ? -0.39:scene == .casting || scene == .gift ? 0.214:-0.072
                n.position(313.5+s*51,base+1.7*phase,sitting ? 270:282,sitting ? 255:273,pivot:P(x:0.09,y:0.51))
                n.rotate(s*(roll+beat)+m.drag*0.043,s*(spread+0.063*phase+sharp*0.17*cos(10.9*age)),0.04*phase,flip:s<0)
            }
            fx.render(m)
        }
    }
    func part(at p:P) -> Spot?{
        guard canvas.bounds.contains(p) else{return nil}
        if pose.classic && head.hit(p,from:canvas) {
            let q=head.convert(p,from:canvas)
            let top=field-q.y
            if top<60 && (q.x<306 || q.x>329) {return .horn}
            if top<122 {return .head}
        }
        if body.hit(p,from:canvas){
            let q=body.convert(p,from:canvas), c=pose.face
            let x=q.x*field/body.bounds.width, y=field-q.y*field/body.bounds.height
            if pose.classic && y<100 {return nil}
            if abs(x-c.x)<62 && y<c.y-36 && (pose != .stretch || y>42){return .horn}
            if abs(x-c.x)<68 && abs(y-c.y)<52{return .head}
            return pose.zone(x,y,outfit:atlas.outfit)
        }
        if tail.hit(p,from:canvas){return .tail}
        if !curl.isHidden {
            let q=curl.convert(p,from:canvas)
            if curl.bounds.contains(q),atlas.parts[1].visible(q.x/curl.bounds.width*0.52,0.668+(1-q.y/curl.bounds.height)*0.332){return .tail}
        }
        if right.hit(p,from:canvas) || left.hit(p,from:canvas){return .wing}
        if locks.contains(where:{$0.hit(p,from:canvas)}) {return .body}
        return nil
    }
}
