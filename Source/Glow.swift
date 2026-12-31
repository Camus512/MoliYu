import AppKit
import QuartzCore

enum Light {
    static func draw(_ side:Int,_ f:(CGContext,CGFloat)->Void)->CGImage{
        let g=CGContext(data:nil,width:side,height:side,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        let r=CGFloat(side)*0.5;g.translateBy(x:r,y:r);f(g,r)
        return g.makeImage()!
    }
    static let star=draw(72){ g,r in
        for i in 0..<8 {
            let d=CGFloat(i)*CGFloat.pi/4, l=(i%2==0 ? 0.76:0.215)*r
            let p=P(x:l*cos(d)*0.82,y:l*sin(d))
            if i==0 {g.move(to:p)}else{g.addLine(to:p)}
        }
        g.closePath();g.setStrokeColor(rgb(0x9865d6).cgColor);g.setLineWidth(2)
        g.setFillColor(rgb(0xffecb1).cgColor);g.drawPath(using:.fillStroke)
    }
    static let wheel=draw(490){g,r in
        g.setShadow(offset:.zero,blur:8,color:rgb(0x9045ff).cgColor)
        for a:CGFloat in [0.875,0.835,0.67,0.415] {
            let b=r*a;g.setStrokeColor(rgb(0xeaddff,0.97).cgColor);g.setLineWidth(3.8)
            g.strokeEllipse(in:CGRect(x:-b,y:-b,width:2*b,height:2*b))
        }
        for i in 0..<60 {
            g.setStrokeColor(rgb(i%5==0 ? 0xffdf96:0xc4adff).cgColor);g.setLineWidth(i%5==0 ? 4:2)
            g.move(to:P(x:0,y:r*0.73));g.addLine(to:P(x:0,y:r*(i%5==0 ? 0.91:0.78)));g.strokePath()
            if i%10==0 {
                g.move(to:P(x:0,y:r*0.65))
                g.addLine(to:P(x:r*0.565,y:-r*0.325))
                g.strokePath()
                g.setFillColor(rgb(0xffedbf).cgColor)
                g.fillEllipse(in:CGRect(x:-6,y:r*0.92,width:12,height:12))
            }
            g.rotate(by:.pi/30)
        }
    }
}
final class FX {
    let wheel=CALayer(),core=CALayer()
    let prop:IdleDetail
    var motes=[CALayer]()
    init(_ layer:CALayer){
        prop=IdleDetail(on:layer)
        wheel.bounds=CGRect(x:0,y:0,width:150,height:150);wheel.contents=Light.wheel
        layer.addSublayer(wheel)
        core.bounds=CGRect(x:0,y:0,width:68,height:68);core.contents=Light.star
        layer.addSublayer(core)
        for _ in 0..<15 {
            let l=CALayer();l.contents=Light.star;l.bounds=CGRect(x:0,y:0,width:33,height:33)
            layer.addSublayer(l);motes.append(l)
        }
    }
    func render(_ m:Motion){
        prop.render(m)
        let casting=m.scene == .casting || m.scene == .gift
        let celebrate=m.scene == .success || m.scene == .gift || m.scene == .gala
        let active = casting || celebrate || m.scene == .coding || m.scene == .reading || m.scene == .soften || m.scene == .flap
        let point:P
        if casting {point=at(165,85)}
        else if m.scene == .reading {point=at(260,235)}
        else if m.scene == .coding {point=at(222,257)}
        else if m.scene == .flap {point=at(500,186)}
        else{point=at(347,105)}
        wheel.isHidden = !casting;core.isHidden = !casting
        let time = m.lowMotion ? 0:m.elapsed
        if casting {
            wheel.position=point;core.position=point
            wheel.transform=CATransform3DMakeRotation(time*0.58,0,0,1)
            let light=0.8+0.12*sin(time*2.9)
            core.transform=CATransform3DMakeScale(light,light,1)
        }
        for (i,n) in motes.enumerated(){
            let k=CGFloat(i)
            let count=celebrate ? 15:casting ? 10:4
            n.isHidden = !active || i>=count || m.lowMotion
            if n.isHidden {continue}
            let p=(time*(celebrate ? 0.55:0.43)+k*0.763).truncatingRemainder(dividingBy:1.0)
            let scale=(0.33+0.32*sin(k*9.48)+0.42*sin(.pi*p))*(celebrate ? 1.14:0.9)
            if celebrate {n.position=at(81+465*(k*0.618).truncatingRemainder(dividingBy:1),430-412*p+27*sin(k*15))}
            else { n.position=P(x:point.x+(casting ? 90:54)*sin(21*k+p*2),y:point.y+68*p-21+14*cos(18*k)) }
            n.opacity=Float(sin(.pi*p));n.transform=CATransform3DMakeScale(scale,scale,1)
        }
    }
}

// Three tiny local effects, continuously keyed to the prop. They never advance the idle pose.
final class IdleDetail {
    private let items=[CALayer(),CALayer(),CALayer()]
    private var last:Scene?
    init(on plane:CALayer){
        for l in items {
            l.bounds=CGRect(x:0,y:0,width:30,height:30)
            l.contentsGravity = .resizeAspect;plane.addSublayer(l)
        }
    }
    private static let steam=Light.draw(144){g,r in
        g.setLineWidth(8);g.setLineCap(.round);g.setStrokeColor(rgb(0xfffcf5,0.9).cgColor)
        g.setShadow(offset:.zero,blur:5,color:rgb(0x695087,0.5).cgColor)
        g.move(to:P(x:8,y:-57))
        g.addCurve(to:P(x:-8,y:56),control1:P(x:-52,y:0),control2:P(x:35,y:7));g.strokePath()
    }
    private static let heart=Light.draw(96){g,r in
        g.move(to:P(x:0,y:-34))
        g.addCurve(to:P(x:-36,y:18),control1:P(x:-12,y:-19),control2:P(x:-38,y:-5))
        g.addCurve(to:P(x:0,y:23),control1:P(x:-32,y:37),control2:P(x:-11,y:41))
        g.addCurve(to:P(x:36,y:18),control1:P(x:11,y:41),control2:P(x:32,y:37))
        g.addCurve(to:P(x:0,y:-34),control1:P(x:38,y:-5),control2:P(x:12,y:-19))
        g.closePath()
        g.setFillColor(rgb(0xf998b9).cgColor);g.setStrokeColor(rgb(0xfff4ff).cgColor);g.setLineWidth(3)
        g.drawPath(using:.eoFillStroke)
    }
    private static let petal=Light.draw(96){g,r in
        for _ in 0..<5 {
            g.setFillColor(rgb(0xfffdf4).cgColor);g.setStrokeColor(rgb(0xb89cbe).cgColor);g.setLineWidth(2)
            let oval=CGRect(x:-11,y:3,width:22,height:34)
            g.addEllipse(in:oval);g.drawPath(using:.fillStroke)
            g.rotate(by:CGFloat.pi*0.4)
        }
        g.setFillColor(rgb(0xeeb469).cgColor);g.fillEllipse(in:CGRect(x:-8,y:-8,width:16,height:16))
    }
    private static let note=Light.draw(96){g,r in
        g.setShadow(offset:.zero,blur:5,color:rgb(0x623f91).cgColor)
        let gold=rgb(0xffdf88).cgColor
        g.setFillColor(gold);g.fillEllipse(in:CGRect(x:-29,y:-31,width:35,height:24))
        g.setStrokeColor(gold);g.setLineWidth(8);g.setLineCap(.round);g.move(to:P(x:3,y:-20));g.addLine(to:P(x:3,y:32))
        g.addCurve(to:P(x:24,y:9),control1:P(x:9,y:17),control2:P(x:25,y:24));g.strokePath()
    }
    func render(_ m:Motion){
        let enabled=Scene.fresh.contains(m.scene) && !m.lowMotion
        let sw=last != m.scene;last=enabled ? m.scene:nil
        for (i,l) in items.enumerated(){
            l.isHidden = !enabled
            if !enabled {continue}
            let k=CGFloat(i),t=m.elapsed,u=(t/4.8+k/3).truncatingRemainder(dividingBy:1)
            var alpha=sin(.pi*u),moment=CGFloat.zero,s:CGFloat=0.68
            let p:P
            switch m.scene {
            case .tea:
                if sw {l.contents=Self.steam}
                p=at(283+9*k-24*u+6*sin(t*2+k),134-58*u);alpha*=0.79;s=0.7+u*0.62
            case .flower:
                if sw {l.contents=Self.petal}
                p=at(245+13*k-114*u+16*sin(5*u),155+132*u);moment=3*u+0.5*k;s=0.52+k*0.072
            case .kitten:
                if sw {l.contents=Self.heart}
                p=at(363+34*u+8*sin(5*u+k),320-60*u);s=0.37+0.43*u;alpha=pow(alpha,2.2)
            case .lyre:
                if sw {l.contents=Self.note}
                p=at(411+71*u+11*sin(t+k),194-93*u);moment=0.14+sin(t+k)*0.28;s=0.81
            case .oracle:
                if sw {l.contents=Light.star}
                p=at(214+19*cos(2*t+2.09*k),126+19*sin(2*t+2.09*k));s=0.34+alpha*0.33;alpha=0.5+alpha*0.5
            default:
                if sw {l.contents=Light.star}
                if m.scene == .letter {p=at(302-18*k-7*u,194-16*k-14*u)}
                else if m.scene == .fan {p=at(211+36*k,149-12*sin(k*1.57))}
                else {p=at(229+23*k,231+26*cos(k*2.41))}
                s=0.7;alpha=pow(alpha,4.0)
            }
            l.position=p;l.opacity=Float(alpha)
            l.setAffineTransform(CGAffineTransform(rotationAngle:moment).scaledBy(x:s,y:s))
        }
    }
}
