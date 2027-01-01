import AppKit
import QuartzCore

let field: CGFloat = 627
typealias P = CGPoint
func clamp(_ v:CGFloat, _ a:CGFloat = 0,_ b:CGFloat = 1) -> CGFloat { max(a,min(v,b)) }
func rgb(_ hex:Int,_ a:CGFloat=1) -> NSColor {
    NSColor(srgbRed:CGFloat((hex>>16)&255)/255,green:CGFloat((hex>>8)&255)/255,blue:CGFloat(hex&255)/255,alpha:a)
}
func at(_ x:CGFloat,_ y:CGFloat) -> P {P(x:x,y:field-y)}
func noImplicit(_ block:()->Void){
    CATransaction.begin();CATransaction.setDisableActions(true);block();CATransaction.commit()
}

enum Pose:Int, CaseIterable {
    case stand, smile, wink, blink, read, type, cast, sleep, blush, aloof, perch, stretch, wave, yawn, air, gala, tea, flower, kitten, fan, letter, lyre, cushion, oracle
    var classic:Bool {rawValue < 4}
    var sitting:Bool { self == .perch || self == .read || self == .sleep || self == .type || self == .kitten || self == .cushion }
    var face:P {
        switch self {
        case .tea:return P(x:314,y:88)
        case .flower:return P(x:309,y:87)
        case .kitten:return P(x:319,y:139)
        case .fan:return P(x:300,y:80)
        case .letter:return P(x:311,y:88)
        case .lyre:return P(x:310,y:80)
        case .cushion:return P(x:309,y:187)
        case .oracle:return P(x:304,y:84)
        case .read: return P(x:350,y:118)
        case .type:return P(x:347,y:122)
        case .cast:return P(x:330,y:79)
        case .sleep:return P(x:310,y:132)
        case .blush:return P(x:324,y:90)
        case .aloof:return P(x:300,y:85)
        case .perch:return P(x:340,y:108)
        case .wave:return P(x:333,y:81)
        case .yawn:return P(x:312,y:82)
        case .air:return P(x:306,y:82)
        case .gala:return P(x:305,y:83)
        case .stretch:return P(x:282,y:137)
        default:return P(x:313,y:86)
        }
    }
}
enum Spot:String,CaseIterable {case horn,head,chest,wing,tail,leg,intimate,body}
enum Scene:String,CaseIterable {
    case idle="守候", reading="翻阅魔法书", coding="敲键盘", casting="星轨魔法", success="完成庆祝", sleeping="小憩", sitting="坐在边缘", stretching="伸懒腰", grooming="整理长发", stern="抱臂", smile="微笑", wink="眨眼", carry="飞行", soften="害羞", tail="收尾", flap="振翼", listening="侧耳", gift="星礼", yawning="打哈欠", gala="捧星许愿"
    case tea="浅尝茉莉茶",flower="闻茉莉花",kitten="膝上抱猫",fan="星扇掩笑"
    case letter="写信",lyre="怀抱里拉琴",cushion="倚着星枕",oracle="水晶占星"
    var title: String {
        switch self {
        case .idle: return L(rawValue, "Standing")
        case .reading: return L(rawValue, "Spellbook")
        case .coding: return L(rawValue, "Typing")
        case .casting: return L(rawValue, "Star Magic")
        case .success: return L(rawValue, "Celebrate")
        case .sleeping: return L(rawValue, "Nap")
        case .sitting: return L(rawValue, "Perch")
        case .stretching: return L(rawValue, "Stretch")
        case .grooming: return L(rawValue, "Fix Her Hair")
        case .stern: return L(rawValue, "Fold Arms")
        case .smile: return L(rawValue, "Smile")
        case .wink: return L(rawValue, "Wink")
        case .carry: return L(rawValue, "Flight")
        case .soften: return L(rawValue, "Blush")
        case .tail: return L(rawValue, "Tail Flick")
        case .flap: return L(rawValue, "Wing Flap")
        case .listening: return L(rawValue, "Listen")
        case .gift: return L(rawValue, "Star Gift")
        case .yawning: return L(rawValue, "Yawn")
        case .gala: return L(rawValue, "Make a Wish")
        case .tea: return L(rawValue, "Jasmine Tea")
        case .flower: return L(rawValue, "Jasmine Bloom")
        case .kitten: return L(rawValue, "Cuddle a Cat")
        case .fan: return L(rawValue, "Peek over a Fan")
        case .letter: return L(rawValue, "Write a Letter")
        case .lyre: return L(rawValue, "Play the Lyre")
        case .cushion: return L(rawValue, "Star Pillow")
        case .oracle: return L(rawValue, "Crystal Ball")
        }
    }
    var pose:Pose {
        switch self {
        case .tea:return .tea
        case .flower:return .flower
        case .kitten:return .kitten
        case .fan:return .fan
        case .letter:return .letter
        case .lyre:return .lyre
        case .cushion:return .cushion
        case .oracle:return .oracle
        case .reading:return .read
        case .coding:return .type
        case .casting,.gift:return .cast
        case .sleeping:return .sleep
        case .sitting:return .perch
        case .stretching:return .stretch
        case .grooming,.soften:return .blush
        case .stern,.tail:return .aloof
        case .smile:return .smile
        case .success:return .wave
        case .yawning:return .yawn
        case .carry:return .air
        case .gala:return .gala
        case .wink,.flap:return .wink
        default:return .stand
        }
    }
    static let fresh:[Scene] = [.tea,.flower,.kitten,.fan,.letter,.lyre,.cushion,.oracle]
    static let restful:[Scene] = fresh + [.reading,.sitting,.grooming,.stern,.sleeping,.idle,.gala]
    static let demo:[Scene] = fresh + [.idle,.reading,.coding,.casting,.success,.sitting,.stretching,.grooming,.stern,.flap,.carry,.yawning,.sleeping,.smile,.wink,.soften,.tail,.listening,.gift,.gala]
}

// Analytic critically damped spring. Speeds are in field units per second.
struct Spring {
    var x:CGFloat=0, speed:CGFloat=0
    mutating func step(_ goal:CGFloat,_ w:CGFloat,_ dt:CGFloat) -> CGFloat {
        let t=clamp(dt,0,0.16),r=x-goal,k=speed+w*r,e=exp(-w*t)
        x=goal+(r+k*t)*e;speed=(speed-w*k*t)*e;return x
    }
}

struct Motion {
    var scene:Scene = .idle
    var t:CGFloat=0,elapsed:CGFloat=0,x:CGFloat=0,y:CGFloat=0,drag:CGFloat=0
    var closed=false,lowMotion=false
    var pose:Pose { closed && scene.pose == .stand ? .blink : scene.pose }
    var lift:CGFloat { scene == .carry ? 1:0 }
    var beat:CGFloat { lowMotion ? 0:sin(t*1.85) }
}

final class Picture {
    let image:CGImage
    private let bitmap:NSBitmapImageRep
    init(_ image:CGImage){self.image=image;bitmap=NSBitmapImageRep(cgImage:image)}
    func visible(_ x:CGFloat, _ y:CGFloat) -> Bool {
        guard x>=0 && y>=0 && x<1 && y<1 else {return false}
        return (bitmap.colorAt(x:Int(x*CGFloat(image.width)),y:Int(y*CGFloat(image.height)))?.alphaComponent ?? 0)>0.16
    }
}

// A layer has one pivot, a fixed picture (or several face cels) and a rigid
// 3D transform. All hit tests are computed in that joint's local space.
final class Joint:CALayer {
    var picture:Picture?
    override init(){
        super.init();contentsGravity = .resize;minificationFilter = .trilinear
    }
    override init(layer:Any){super.init(layer:layer)}
    required init?(coder:NSCoder){fatalError()}
    func select(_ photo:Picture){
        if picture !== photo {picture=photo;contents=photo.image}
    }
    func position(_ x:CGFloat, _ y:CGFloat, _ w:CGFloat, _ h:CGFloat, pivot:P=P(x:0.5,y:0.5)) {
        bounds=CGRect(x:0,y:0,width:w,height:h)
        anchorPoint=P(x:pivot.x,y:1-pivot.y)
        position=at(x,y)
    }
    func rotate(_ roll:CGFloat,_ yaw:CGFloat=0,_ pitch:CGFloat=0,flip:Bool=false){
        var m=CATransform3DIdentity
        m=CATransform3DRotate(m,roll,0,0,1)
        m=CATransform3DRotate(m,yaw,0,1,0)
        m=CATransform3DRotate(m,pitch,1,0,0)
        if flip {m=CATransform3DScale(m,-1,1,-1)}
        setAffineTransform(CGAffineTransform(a:m.m11,b:m.m12,c:m.m21,d:m.m22,tx:0,ty:0))
    }
    func hit(_ p:P,from root:CALayer)->Bool {
        if isHidden || opacity<0.07 || bounds.width==0 || bounds.height==0{return false}
        let q=convert(p,from:root)
        return picture?.visible(q.x/bounds.width,1-q.y/bounds.height) ?? false
    }
}
