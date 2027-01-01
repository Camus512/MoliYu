import Foundation

extension Spot {
    var title:String {
        switch self {
        case .head:return L("头部", "Head")
        case .horn:return L("龙角", "Horns")
        case .body:return L("普通点击", "General")
        case .chest:return L("胸部", "Chest")
        case .wing:return L("翅膀", "Wings")
        case .tail:return L("尾巴", "Tail")
        case .leg:return L("腿部", "Legs")
        case .intimate:return L("敏感部位", "Sensitive spots")
        }
    }
}

// Local landmarks, measured in each pose's normalized 627 by 627 cell.
// Test visible body pixels first. Knee and ankle move independently of the gown.
private struct Anatomy {
    let chest,hip,start,knee,ankle:P
    var other:P?
    init(_ cx:Int,_ cy:Int,_ x:Int,_ y:Int,_ lx:Int,_ ly:Int,_ kx:Int,_ ky:Int,_ ax:Int,_ ay:Int,_ foot:P? = nil){
        chest=P(x:cx,y:cy);hip=P(x:x,y:y);start=P(x:lx,y:ly)
        knee=P(x:kx,y:ky);ankle=P(x:ax,y:ay);other=foot
    }
    func region(_ p:P)->Spot {
        func near(_ a:P,_ w:CGFloat,_ h:CGFloat)->Bool{
            let x=(p.x-a.x)/w,y=(p.y-a.y)/h
            return x*x+y*y<=1
        }
        func along(_ a:P,_ b:P,_ r:CGFloat)->Bool{
            let dx=b.x-a.x,dy=b.y-a.y
            let u=clamp(((p.x-a.x)*dx+(p.y-a.y)*dy)/max(1,dx*dx+dy*dy))
            return hypot(p.x-a.x-u*dx,p.y-a.y-u*dy)<r
        }
        if near(chest,48,29){return .chest}
        if near(hip,34,26){return .intimate}
        if along(start,knee,26) || along(knee,ankle,21) {return .leg}
        if let b=other,along(knee,b,20){return .leg}
        return .body
    }
}
extension Pose {
    private static let marks:[Pose:Anatomy]=[
        .stand:Anatomy(299,163,309,290,276,333,290,432,298,565),
        .read:Anatomy(374,202,323,313,325,340,212,327,360,521),
        .type:Anatomy(355,201,326,313,301,316,222,302,120,522),
        .cast:Anatomy(347,153,345,286,321,328,333,440,349,560),
        .sleep:Anatomy(349,206,315,314,316,329,214,308,123,530),
        .blush:Anatomy(318,164,320,284,301,330,317,444,337,558),
        .aloof:Anatomy(334,150,318,280,353,330,340,423,317,569),
        .perch:Anatomy(337,192,330,309,314,307,279,294,240,560,P(x:291,y:495)),
        .stretch:Anatomy(260,174,292,300,267,346,277,427,302,559),
        .wave:Anatomy(315,161,328,278,312,320,321,428,332,568),
        .yawn:Anatomy(309,159,305,286,286,326,294,438,309,568),
        .air:Anatomy(350,153,333,275,327,302,380,344,290,436),
        .gala:Anatomy(310,161,305,288,285,330,291,445,305,555),
        .tea:Anatomy(303,164,304,285,276,322,295,427,304,555),
        .flower:Anatomy(306,163,304,285,278,324,291,427,292,555),
        .kitten:Anatomy(341,228,327,339,292,350,286,350,195,550,P(x:217,y:574)),
        .fan:Anatomy(319,156,307,285,288,334,309,429,365,570),
        .letter:Anatomy(303,155,323,280,296,327,309,422,317,553),
        .lyre:Anatomy(301,155,312,281,310,327,321,429,324,558),
        .cushion:Anatomy(341,265,338,361,332,356,302,338,161,532,P(x:289,y:544)),
        .oracle:Anatomy(328,161,318,279,303,317,319,422,322,555)
    ]
    // The short hems reveal a second ankle and a closer, crossed stance.
    private static let crossed = Anatomy(300,178,307,289,296,336,312,424,302,569,P(x:335,y:548))
    func zone(_ x:CGFloat,_ y:CGFloat, outfit: Outfit)->Spot {
        let base: Pose = classic ? .stand : self
        let map: Anatomy
        switch base {
        case .stand, .tea, .flower, .fan, .letter, .lyre, .gala, .oracle, .yawn, .wave:
            map = outfit.shortHem ? Self.crossed : Self.marks[base]!
        default: map = Self.marks[base]!
        }
        return map.region(P(x:x,y:y))
    }
}
