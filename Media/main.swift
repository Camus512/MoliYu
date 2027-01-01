import AppKit
import AVFoundation
import CoreText
import QuartzCore

let app=NSApplication.shared
AppLanguage.current = CommandLine.arguments.contains("--en") ? .english : .chinese
let rig=Rig()
let space=CGColorSpace(name:CGColorSpace.sRGB)!
let output=URL(fileURLWithPath:CommandLine.arguments[1],isDirectory:true)
func context(_ w:Int,_ h:Int)->CGContext{
    CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:space,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
}
func star(_ g:CGContext,_ x:Double,_ y:Double,_ d:Double,_ a:Double){
    g.setFillColor(rgb(0xffedbe,a).cgColor)
    g.move(to:P(x:x,y:y+d))
    for i in 1..<8 {
        let theta = CGFloat(i) * .pi/4
        let r=i%2==0 ? d:0.285*d
        g.addLine(to:P(x:x+sin(theta)*r*0.77,y:y+r*cos(theta)))
    }
    g.closePath();g.fillPath()
}
func sky(_ width:Int,_ height:Int,_ cells:Int)->CGImage{
    let g=context(width,height), W=Double(width), H=Double(height),w=W/Double(cells)
    let colors=[rgb(0x0b0c22).cgColor,rgb(0x23213f).cgColor,rgb(0x0c0c21).cgColor] as CFArray
    g.drawLinearGradient(CGGradient(colorsSpace:space,colors:colors,locations:[0,0.62,1])!,start:P(x:0,y:H),end:.zero,options:[])
    for i in 0..<cells {
        let m=(Double(i)+0.5)*w, p=P(x:m,y:0.53*H)
        let grad=CGGradient(colorsSpace:space,colors:[rgb(i==cells-1 && cells>1 ? 0x906875:0x6456aa,0.62).cgColor,rgb(0x4c4c9b,0).cgColor] as CFArray,locations:[0,1])!
        g.drawRadialGradient(grad,startCenter:p,startRadius:0,endCenter:p,endRadius:w*0.59,options:[])
        g.saveGState()
        g.translateBy(x:m,y:H*0.549)
        for j in 0..<2 {
            g.setLineWidth(w*0.0016)
            g.setStrokeColor(rgb(0xffdda4,j==0 ? 0.35:0.19).cgColor)
            let r=w*(0.374+Double(j)*0.017)
            g.strokeEllipse(in:CGRect(x:-r,y:-r,width:r*2,height:r*2))
        }
        g.restoreGState()
        for j in 0..<8 {
            let a=Double(j)*Double.pi/4
            star(g,m+w*0.374*cos(a),H*0.549+w*0.374*sin(a),w*(j%2==0 ? 0.012:0.009),0.85)
        }
        g.saveGState()
        g.translateBy(x:m,y:H*0.192);g.scaleBy(x:1,y:0.103)
        g.drawRadialGradient(CGGradient(colorsSpace:space,colors:[rgb(0xb298fd,0.6).cgColor,rgb(0x938cd9,0).cgColor] as CFArray,locations:[0,1])!,startCenter:.zero,startRadius:0,endCenter:.zero,endRadius:w*0.49,options:[])
        g.restoreGState()
    }
    func fract(_ v:Double)->Double{ v-floor(v) }
    for k in 0..<cells*117{
        let i=Double(k)
        let x=W*fract(sin(i*7.81)*47367.51), y=H*(0.13+fract(cos(i*9.2)*12345)*0.87)
        let r=(0.8+0.66*cos(i*63.02))*w/415.0
        if k%18==0 {star(g,x,y,r*4,0.8)}
        else {g.setFillColor(rgb(0xcad4ff,0.51+0.29*sin(i)).cgColor);g.fillEllipse(in:CGRect(x:x,y:y,width:r*2,height:r*2))}
    }
    return g.makeImage()!
}
func caption(_ text:String,_ g:CGContext,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat){
    let english = AppLanguage.current == .english
    let font = english ? NSFont.systemFont(ofSize:size,weight:.medium) : NSFont(name:"PingFangSC-Medium",size:size)!
    let label=NSAttributedString(string:text,attributes:[.font:font,
                 .foregroundColor:rgb(0xfff5d9),.kern:size*(english ? 0.02 : 0.10)])
    let line=CTLineCreateWithAttributedString(label),b=CTLineGetBoundsWithOptions(line,.useGlyphPathBounds)
    let available: CGFloat = g.width == 720 ? 680 : 340
    if b.width + 5.1*size > available {
        caption(text,g,x,y,size*0.95)
        return
    }
    g.saveGState();g.textMatrix = .identity;g.textPosition=P(x:x-b.midX,y:y-b.midY);CTLineDraw(line,g);g.restoreGState()
    for d:CGFloat in [-1,1] {
        let edge=x+(b.width/2+size*0.83)*d
        star(g,edge,y,size*0.22,0.96)
        g.setLineWidth(size*0.034);g.setStrokeColor(rgb(0xe8d6aa,0.55).cgColor)
        g.move(to:P(x:edge+d*size*0.35,y:y));g.addLine(to:P(x:edge+size*d*1.72,y:y));g.strokePath()
    }
}
func draw(_ g:CGContext,_ m:Motion,_ s:String,x:Double,y:Double,side:Double,label:Double){
    g.saveGState()
    g.translateBy(x:x-side/2,y:y);rig.render(m);rig.canvas.render(in:g)
    g.restoreGState()
    caption(s,g,x,y*0.58,label)
}
func contact() throws {
    let w=1440,h=878
    let g=context(w,h),backs=sky(w,439,4)
    for y in [0,439] {g.draw(backs,in:CGRect(x:0,y:y,width:w,height:439))}
    rig.layout(367)
    for (i,item) in Scene.fresh.enumerated(){
        g.saveGState(); g.translateBy(x:0,y:i<4 ? 439:0)
        draw(g,Motion(scene:item,t:1.2,elapsed:2.3,x:-0.66,y:0.34),item.title,x:180+360*Double(i%4),y:55,side:367,label:23.5)
        g.restoreGState()
    }
    let img=NSBitmapImageRep(cgImage:g.makeImage()!)
    try img.representation(using:.png,properties:[:])!.write(to:output.appendingPathComponent(L("茉莉雨待机图鉴.png", "poses-en.png")))
}
func wardrobe() throws {
    let newPoses: [Outfit:Scene] = [.plum:.fan, .peach:.flower, .swan:.tea, .amber:.lyre]
    func render(_ outfits: [Outfit], columns: Int, actions: Bool, lead: [Outfit: Scene] = [:], filename: String) throws {
        let rows = actions ? 2 : (outfits.count + columns - 1) / columns
        let w = 360 * columns, h = 439
        let g = context(w, h*rows), skyImage = sky(w, h, columns)
        for y in 0..<rows { g.draw(skyImage, in: CGRect(x:0,y:y*h,width:w,height:h)) }
        rig.layout(367)
        for (i,outfit) in outfits.enumerated() {
            rig.wear(outfit)
            let scenes: [Scene] = actions ? [.idle, newPoses[outfit] ?? .gala] : [lead[outfit] ?? .idle]
            for (j,pose) in scenes.enumerated() {
                g.saveGState()
                g.translateBy(x:0, y:CGFloat((rows - 1 - i/columns - j)*h))
                draw(g,Motion(scene:pose,t:1.2,elapsed:2.3,x:-0.33,y:0.25),
                     j == 0 ? outfit.title : pose.title, x:180+360*Double(i%columns),y:55,side:367,label:23.5)
                g.restoreGState()
            }
        }
        let img = NSBitmapImageRep(cgImage:g.makeImage()!)
        try img.representation(using:.png,properties:[:])!.write(to:output.appendingPathComponent(filename))
    }
    if AppLanguage.current == .english {
        try render([.frost, .star, .rose, .amber], columns:4, actions:false,
                   lead:[.star:.kitten, .rose:.tea, .amber:.lyre], filename:"moliyu.png")
    }
    try render(Outfit.allCases, columns:3, actions:false, filename:L("茉莉雨衣橱.png", "wardrobe-en.png"))
    try render(Outfit.collection, columns:Outfit.collection.count, actions:true, filename:L("茉莉雨新装.png", "collection-en.png"))
}
func movie(closet: Bool) throws {
    let w=720,h=820,fps:Int32=24
    let backdrop=sky(w,h,1)
    var cues: [(Outfit,Scene,String,Int)] = []
    let featured = CommandLine.arguments.contains("--collection")
    if closet {
        for scene in [Scene.idle,.kitten,.casting] {
            for outfit in featured ? Outfit.collection : Outfit.allCases {
                cues.append((outfit,scene,outfit.title + " · " + scene.title,48))
            }
        }
    } else {
        cues = Scene.fresh.map{(.frost,$0,$0.title,120)}
    }
    let title = featured ? L("茉莉雨新装演示.mp4", "MoliYu-Collection.mp4") : L("茉莉雨换装演示.mp4", "MoliYu-Wardrobe.mp4")
    let url=output.appendingPathComponent(closet ? title : L("茉莉雨待机演示.mp4", "MoliYu-Idle.mp4"))
    let file=try AVAssetWriter(outputURL:url,fileType:.mp4)
    let input=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:w,AVVideoHeightKey:h,AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:4350000,AVVideoMaxKeyFrameIntervalKey:48]])
    let bridge=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:input,sourcePixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA,kCVPixelBufferWidthKey as String:w,kCVPixelBufferHeightKey as String:h,kCVPixelBufferCGImageCompatibilityKey as String:true,kCVPixelBufferCGBitmapContextCompatibilityKey as String:true])
    file.add(input);file.shouldOptimizeForNetworkUse=true
    precondition(file.startWriting());file.startSession(atSourceTime:.zero)
    rig.layout(682)
    var num=0
    for (outfit,mode,title,n) in cues{
        rig.wear(outfit)
        for j in 0..<n {
            autoreleasepool {
                while !input.isReadyForMoreMediaData {
                    precondition(file.status == .writing)
                    Thread.sleep(forTimeInterval:0.004)
                }
                var frame:CVPixelBuffer?
                CVPixelBufferPoolCreatePixelBuffer(nil,bridge.pixelBufferPool!,&frame)
                let b=frame!
                CVPixelBufferLockBaseAddress(b,[])
                let g=CGContext(data:CVPixelBufferGetBaseAddress(b),width:w,height:h,bitsPerComponent:8,bytesPerRow:CVPixelBufferGetBytesPerRow(b),space:space,bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
                g.draw(backdrop,in:CGRect(x:0,y:0,width:w,height:h))
                let t=Double(num)/Double(fps),dt=Double(j)/Double(fps)
                let drag=mode == .carry ? sin(4.3*dt)*0.79:0.0
                let m=Motion(scene:mode,t:t,elapsed:dt,x:-0.97*cos(t*2.2),y:0.57*sin(t*3),drag:drag,closed:mode == .idle && (31..<34).contains(j))
                draw(g,m,title,x:360+drag*18,y:106,side:682,label:34)
                CVPixelBufferUnlockBaseAddress(b,[])
                let stamp=CMTime(value:Int64(num),timescale:fps)
                precondition(bridge.append(b,withPresentationTime:stamp))
                num+=1
            }
        }
    }
    input.markAsFinished()
    let wait=DispatchSemaphore(value:0)
    file.finishWriting{ wait.signal() }; wait.wait()
    precondition(file.status == .completed)
    print("Encoded",num,"frames at",fps)
}
try contact()
try wardrobe()
if !CommandLine.arguments.contains("--still") {
    if !CommandLine.arguments.contains("--wardrobe") && !CommandLine.arguments.contains("--collection") { try movie(closet:false) }
    try movie(closet:true)
}
