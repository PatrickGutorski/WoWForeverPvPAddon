import AppKit
let white=0xf2f6ff,sub=0xb2c5dc,mint=0x60e8c1,gold=0xffd080,bg=0x0b1220,card=0x152238
func color(_ n:Int,_ a:CGFloat=1)->NSColor { NSColor(red:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:a) }
let h:CGFloat=512
let img=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:2048,pixelsHigh:1024,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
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
box(0,0,1024,h,0x202c3b)
for v in 0...2 {
 ctx.saveGState();ctx.translateBy(x:CGFloat(16+v*336),y:0)
 label(["A    Open center","B    Outer controls","C    Active timers first"][v],0,23,15,white,true)
 box(0,44,320,452,bg)
 ctx.draw(asset("Frost"),in:r(0,44,320,74))
 label("Alterac Valley",12,64,16,white,true)
 for i in 0...1 {let x=CGFloat(256+28*i);box(x,52,23,23,card);icon(i==0 ? "Scoreboard":"Overview",x+5,57,13,white)}
 color(bg,0.87).setFill();r(0,97,320,21).fill()
 icon("Clock",12,101,13,mint);label("04:05",32,108,13,mint)
 box(159,101,1,14,track);icon("Honor",171,101,13,gold);label("+60",191,108,13,gold);label("597/h",308,108,11,sub,false,true)
 let names=[["DB North","DB South","Icewing","Stonehearth","Aid Station","Stormpike","Stonehearth"],["Iceblood","Tower Point","East Frostwolf","West Frostwolf","Iceblood","Frostwolf","Relief Hut"]]
 if v==0 {box(159.5,179,1,262,track)}
 if v==2 {
 for i in 0...1 {
 let y=CGFloat(163+i*32)
 box(10,y,300,29,card,3);icon(i==0 ? "Tower":"Graveyard",18,y+7,14,blue)
 label(i==0 ? "West Frostwolf Tower":"Snowfall Graveyard",41,y+14,12)
 label(i==0 ? "04:48":"02:34",273,y+14,12,gold,true,true)
 icon("Gear",285,y+7,14,mint);box(11,y+27,298,2,track);box(11,y+27,i==0 ? 12:145,2,blue)
 }
 }
 for j in 0...1 {
 let left=j==0, mirror=v==1 && left
 let x:CGFloat=left ? 12:174, tint=left ? blue:red
 if v==1 {box(x-5,128,144,312,0x101c2e,5)}
 label(left ? "Alliance":"Horde",x+2,141,13,tint,true)
 label("0/4",x+132,141,14,white,true,true)
 if v != 2 {
 for k in 0...3 {icon("Tower",x+3+CGFloat(k*29),158,14,!left && k==3 ? gold:tint)}
 box(x,180,134,1,track)
 }
 for k in 0...6 {
 let y=CGFloat(v==2 ? 260:214)+CGFloat(k)*(v==2 ? 30:29)+(k>=4 ? 32:0)
 if k==0 || k==4 {
 icon(k==0 ? "Tower":"Graveyard",x+2,y-23,12,sub)
 label(k==4 ? "Graveyards":left ? "Bunkers":"Towers",x+20,y-17,11,sub,true)
 }
 let hot = !left && k==3
 let bx=x+(mirror ? 1:111)
 if v==0 {box(bx,y+1,22,22,card,3)}
 if v==2 && hot {box(x,y,134,24,card,3)}
 icon(left || hot ? "Gear":"Battle",bx+4,y+5,14,left || hot ? mint:gold)
 let nx=x+(mirror ? 31:3)
 label(names[j][k],nx,y+(hot && v != 2 ? 5:12),11.5,hot ? gold:white)
 if hot && v != 2 {label("04:48",nx,y+19,10.5,gold,true);box(x+2,y+26,130,2,track);box(x+2,y+26,6,2,blue)}
 if v==1 && k != 3 && k != 6 {box(x+3,y+26,128,0.5,track)}
 }
 }
 if v != 2 {
 box(12,451,296,34,card,4);icon("Graveyard",20,461,14,blue)
 label("Snowfall Graveyard",43,467,12);label("02:34",270,467,12,gold,true,true);icon("Gear",283,460,14,mint)
 box(13,483,294,2,track);box(13,483,143,2,blue)
 }
 ctx.restoreGState()
}
try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"previews/AV-Layouts.png"))
