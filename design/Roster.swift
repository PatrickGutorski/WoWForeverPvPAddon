import AppKit
let white=0xf2f6ff,sub=0xb2c5dc,mint=0x60e8c1,gold=0xffd080,bg=0x0b1220,card=0x152238
func color(_ n:Int,_ a:CGFloat=1)->NSColor { NSColor(red:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:a) }
let h:CGFloat=704
let img=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:2560,pixelsHigh:1408,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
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
let variant = "Roster"
let a=variant=="Performance"
let teams=[["Vremya Vpustuyu","Marmaa Xx","Asaha Yomei","Igi Hop","Bob Lapicote","Drax One","Ballar Frostbeard","Nathuu","Conny Roleman","Otpshaco","Arielle","Arden Light","Mira","Rowan","Elwyn"],["Exyter Priest","Behike Maduro","Monia","Erragon Bromson","Gamidis Kinigòs","Tak Gak","Marlonbrando","Gimalay Dark","Dimkred","Ennemi Ducrif","Ral Dreadcurse","Gorak","Sera","Rill","Kora"]]
let classes=["Warrior","Hunter","Mage","Rogue","Priest","Druid","Warlock","Paladin","Shaman"]
let colors=[0xc79c6e,0xabd473,0x69ccf0,0xfff569,white,0xff9140,0xb39ddb,0xf58cba,0x479cff]
let ids=[[6,1,1,0,1,1,2,2,7,5,3,7,4,0,4],[4,1,0,0,1,3,3,6,0,1,6,8,2,5,8]]
let roles=[[0,0,0,0,0,0,0,0,1,1,0,2,1,3,1],[0,0,0,0,0,0,0,0,2,0,0,1,3,1,1]]
let roleColors=[sub,mint,gold,0x8296ae]
box(0,0,1280,h,bg)
ctx.draw(asset("Basin"),in:r(0,0,1280,90))
color(bg,0.64).setFill(); r(0,0,1280,90).fill()
icon("Battle",22,20,28,white)
label("Arathi Basin",62,33,23,white,true)
icon("Clock",238,25,16,mint); label("12:38",262,33,15,mint)
label("1,320",604,33,24,blue,true,true);label("/",634,33,19,sub);label("980",677,33,24,red,true)
box(941,14,268,38,bg,5)
box(a ? 944:1075,17,131,32,0x23504f,4)
label("Performance",965,33,13,a ? mint:sub,true)
label("Composition",1099,33,13,a ? sub:mint,true)
box(1226,15,36,36,card); icon("Close",1235,24,18,white)
box(0,66,1280,638,bg)
func center(_ s:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat,_ tint:Int) {
 let w=(s as NSString).size(withAttributes:[.font:NSFont.systemFont(ofSize:size,weight:.semibold)]).width
 label(s,x-w/2,y,size,tint,true)
}
let ranks=[[11,9,7,6,5,4,9,6,12,10,8,7,8,4,6],[9,8,7,6,5,10,8,6,9,5,4,11,5,8,7]]
let names=["DPS","Healers","Tanks","Unknown"]
box(16,80,1248,70,card)
for s in 0...1 {
 let tint=s==0 ? blue:red
 let x:CGFloat=s==0 ? 16:794
 let base=s==0 ? 0x142a44:0x321f30
 box(s==0 ? 16:1260,80,4,70,tint)
 center(s==0 ? "Alliance":"Horde",s==0 ? 115:1165,104,20,tint)
 center("15 players",s==0 ? 115:1165,129,13,sub)
 var y:CGFloat=162
 for (k,j) in [1,2,0,3].enumerated() {
 let row=CGFloat(328+k*208)
 let indices=roles[s].indices.filter{roles[s][$0]==j}.sorted{ranks[s][$0]>ranks[s][$1]}
 let n=indices.count
 let maxN=roles.map{$0.filter{$0==j}.count}.max()!
 if s==0 {center(names[j],row,115,15,roleColors[j]);box(row-101,95,1,40,track)}
 center(String(n),row+(s==0 ? -68:68),115,23,tint)
 box(x,y,470,27,base)
 label(names[j].uppercased(),x+14,y+13,11,roleColors[j],true)
 label(String(n),x+95,y+13,12,tint,true)
 label("CLASS",x+273,y+13,10,sub,true)
 label("RANK",x+451,y+13,10,sub,true,true)
 y+=27
 for z in 0..<maxN {
 let cy=y+12
 if z<n {
 let i=indices[z],cl=ids[s][i]
 let me=s==0 && i==3
 box(x,y,470,24,me ? 0x1b3c44:z%2==0 ? 0x101c2d:0x0d1726)
 box(x+14,y+7,3,10,colors[cl])
 label(teams[s][i],x+27,cy,14,white,me)
 if me {label("YOU",x+103,cy,10,mint,true)}
 label(classes[cl],x+273,cy,13,colors[cl])
 icon("Ranks",x+407,y+5,14,gold)
 label(String(ranks[s][i]),x+451,cy,13,gold,true,true)
 }else {label("—",x+27,cy,13,track)}
 y+=24
 }
 y+=6
 }
}
box(496,162,288,510,0x101b2b)
center("Class comparison",640,185,15,white)
for i in classes.indices {
 let y=CGFloat(222+i*52)
 center(classes[i],640,y,13,colors[i])
 for s in 0...1 {
 let count=ids[s].filter{$0==i}.count
 let w=CGFloat(count*25)
 let tint=s==0 ? blue:red
 center(String(count),s==0 ? 518:762,y+12,15,tint)
 box(s==0 ? 536:644,y+12,100,5,track)
 if count>0 {box(s==0 ? 636-w:644,y+12,w,5,tint)}
 }
}
try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"previews/TeamsRoster.png"))
