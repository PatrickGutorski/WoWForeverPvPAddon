import AppKit
let white=0xf2f6ff,sub=0xb2c5dc,mint=0x60e8c1,gold=0xffd080,bg=0x0b1220,card=0x152238
func color(_ n:Int,_ a:CGFloat=1)->NSColor { NSColor(red:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:a) }
let h:CGFloat=470
let img=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:736,pixelsHigh:940,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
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
box(0,0,368,h,bg)
ctx.draw(asset("Basin"),in:r(0,0,368,60))
color(bg,0.58).setFill()
r(0,0,368,60).fill()
label("Arathi Basin",12,29,18,white,true)
icon("Scoreboard",332,19,21,white)
box(0,60,368,24,card)
icon("Clock",12,65,14,mint)
label("13:32",32,72,13,mint,true)
label("+380 honor",356,72,12,gold,true,true)
for i in 0...1 {
    let x:CGFloat=i==0 ? 12:192
    let tint=i==0 ? blue:red
    label(i==0 ? "Alliance":"Horde",x,103,14,tint,true)
    label(i==0 ? "1240":"980",x+164,103,16,white,true,true)
    box(x,117,164,3,track)
    box(x,117,i==0 ? 127:100,3,tint)
}
for (i,name) in ["Stables","Blacksmith","Lumber Mill","Gold Mine","Farm"].enumerated() {
    let y=141+CGFloat(i)*29
    let enemy=i==2 || i==4
    let tint=enemy ? red:blue
    icon(["Stable","Smith","Mill","Mine","Farm"][i],12,y-8,16,tint)
    label(name,36,y,13,tint,true)
    box(36,y+11,290,2,track)
    box(36,y+11,i==2 ? 155:290,2,tint)
    if i==2 { label("00:28",326,y,12,gold,true,true) }
    box(334,y-10,22,22,card)
    icon(enemy ? "Battle":"Call",337,y-7,16,enemy ? gold:mint)
}
box(10,283,348,130,0x121f32)
icon("Call",18,291,15,sub)
label("TEAM ANNOUNCEMENTS",39,298,11,white,true)
label("4 active",348,298,11,sub,false,true)
let calls=[("Stables","3 incoming","Kira",10,gold),("Stables","On my way","Thorn",8,blue),("Farm","Attack","Luna",5,red),("Gold Mine","Clear","Rowan",2,mint)]
for (i,call) in calls.enumerated() {
    let (base,message,player,left,tint)=call
    let y=325+CGFloat(i)*24
    box(18,y-8,2,16,tint)
    label(base,27,y,12,white,true)
    label(message,115,y,12,tint,true)
    label(player,222,y,12,sub)
    label("\(left)s",348,y,11,sub,true,true)
    box(287,y-1,32,2,track)
    box(287,y-1,3.2*CGFloat(left),2,tint)
}
box(10,421,348,24,card)
label("Estimate",18,433,12,sub,true)
label("Win  07:36",348,433,13,mint,true,true)
label("Hold 3 bases to win at this score",12,457,12,sub)
try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"previews/Announcements.png"))
