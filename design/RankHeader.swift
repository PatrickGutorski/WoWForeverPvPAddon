import AppKit
let white=0xf2f6ff,sub=0xb2c5dc,mint=0x60e8c1,gold=0xffd080,bg=0x0b1220,card=0x152238
func color(_ n:Int,_ a:CGFloat=1)->NSColor { NSColor(red:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:a) }
let h:CGFloat=74
let img=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:640,pixelsHigh:148,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
 NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:img)
 let ctx=NSGraphicsContext.current!.cgContext
 ctx.scaleBy(x:2,y:2)
 func r(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ z:CGFloat)->CGRect{CGRect(x:x,y:h-y-z,width:w,height:z)}
 func box(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ z:CGFloat,_ tint:Int,_ rad:CGFloat=0){
 color(tint).setFill();NSBezierPath(roundedRect:r(x,y,w,z),xRadius:rad,yRadius:rad).fill()
 }
 func label(_ text:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ tint:Int=white,_ bold:Bool=false,_ right:Bool=false){
 let str=NSAttributedString(string:text,attributes:[.foregroundColor:color(tint),.font:NSFont.systemFont(ofSize:size,weight:bold ? .semibold:.regular)])
 str.draw(at:CGPoint(x:x-(right ? str.size().width:0),y:h-y-str.size().height/2))
 }
 func asset(_ name:String)->CGImage {NSImage(contentsOfFile:"ForeverPvP/Media/"+name+".tga")!.cgImage(forProposedRect:nil,context:nil,hints:nil)!}
 func icon(_ name:String,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ tint:Int){
 ctx.saveGState();ctx.clip(to:r(x,y,w,w),mask:asset(name));box(x,y,w,w,tint);ctx.restoreGState()
 }
let blue=0x83bfff,red=0xff8995,track=0x2a405a
let variant = CommandLine.arguments[1]
do {
 box(0,0,320,h,bg)
 ctx.draw(asset("Dusk"),in:r(0,0,320,74))
 let grad=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[color(bg,0.78).cgColor,color(bg,0).cgColor] as CFArray,locations:[0,1])!
 ctx.drawLinearGradient(grad,start:CGPoint(x:120,y:0),end:CGPoint(x:242,y:0),options:[.drawsBeforeStartLocation])
 if variant != "Stack" {label("Rank 6",11,15,17,white,true)}
 for i in 0...1 {let x=CGFloat(258+i*28);box(x,4,23,23,card);icon(i==0 ? "Plus":"Overview",x+5,9,13,white)}
 if variant=="Marks" {
 for i in 0..<10 {box(77+CGFloat(i)*6,11,4,10,i<4 ? mint:track)}
 label("40%",143,16,12,mint,true)
 icon("Honor",11,32,14,gold);label("6,477",29,39,12,gold,true)
 box(68,32,1,14,0x435369)
 for (i,name) in ["Tower","Smith","Pines","Ship"].enumerated() {
 let x=CGFloat(76+i*32)
 if i==2 {icon("Battle",x,32,13,0x88daa2)} else {icon(name,x,32,13,[blue,gold,mint,0xc0adff][i])}
 label(["12","8","5","3"][i],x+15,39,11,white,true)
 }
 }else if variant=="Line" {
 label("40%",79,16,12,mint,true)
 box(11,27,125,2,track);box(11,27,50,2,mint)
 icon("Honor",11,34,13,gold);label("6,477 honor",29,40,11.5,gold,true)
 }else if variant=="Stack" {
 label("Rank 6",11,11,15,white,true)
 label("660 / 1,650   •   40%",11,28,11,mint,true)
 icon("Honor",11,37,12,gold);label("6,477 honor",28,43,11,gold,true)
 }else if variant=="Ticks" {
 for i in 0..<10 {box(11+CGFloat(i)*6,34,4,10,i<4 ? mint:track)}
 label("40%",78,39,11,mint,true)
 icon("Honor",82,9,13,gold);label("6,477",100,15,12,gold,true)
 }else if variant=="Text"{
 label("660 / 1,650",11,38,12,mint,true)
 label("40%",88,38,12,mint)
 box(122,32,1,13,0x435369)
 icon("Honor",132,31,14,gold);label("6,477 honor",151,38,12,gold,true)
 }else{
 color(0x26374c,0.93).setFill();r(11,30,175,17).fill()
 box(11,30,70,17,0x84622f)
 label("660 / 1,650",17,38,11,white,true);label("40%",180,38,11,white,true,true)
 color(bg,0.89).setFill();r(193,30,116,17).fill()
 icon("Honor",200,32,13,gold);label("6,477 honor",220,38,11.5,gold,true)
 }
 color(bg,0.9).setFill();r(0,54,320,20).fill()
 icon("Honor",10,57,14,gold);label("+81",31,64,13,gold);label("868/h",151,64,11,sub,false,true)
 box(159,57,1,14,0x334963);icon("Ranks",169,57,14,mint);label("+35",189,64,13,mint);label("375/h",310,64,11,sub,false,true)
 try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"previews/RankHeader"+variant+".png"))
}
