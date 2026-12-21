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
let variant = CommandLine.arguments[1]
let a=variant=="A"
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
label("First to 2,000",762,33,13,white)
box(1226,15,36,36,card); icon("Close",1235,24,18,white)
box(0,66,1280,638,bg)
let width:CGFloat=a ? 618:544
if !a {
 box(570,80,140,569,0x111d30)
 label("Class split",601,106,16,white,true)
 for j in classes.indices {
 let y=CGFloat(164+j*51)
 label(classes[j],640-labelWidth(classes[j])/2,y-14,12,colors[j],true)
 for s in 0...1 {
 let n=ids[s].filter{$0==j}.count
 let w=CGFloat(n*10)
 let tint=s==0 ? blue:red
 label(String(n),s==0 ? 582:697,y+3,13,tint,true,s==1)
 box(s==0 ? 596:644,y,40,5,track)
 if n>0 {box(s==0 ? 636-w:644,y,w,5,tint)}
 }
 }
}
func labelWidth(_ s:String)->CGFloat { (s as NSString).size(withAttributes:[.font:NSFont.systemFont(ofSize:12,weight:.semibold)]).width }
for s in 0...1 {
 let x:CGFloat=s==0 ? 16:1264-width
 let tint=s==0 ? blue:red
 let base=s==0 ? 0x142a44:0x321f30
 box(x,80,width,a ? 88:50,base)
 box(x,80,3,50,tint)
 label(s==0 ? "Alliance":"Horde",x+14,105,19,tint,true)
 label("15",x+104,105,14,sub)
 for k in 0...3 {
 let j=[1,2,0,3][k]
 let xx=x+width-365+CGFloat(k*91)
 let n=roles[s].filter{$0==j}.count
 if j==3 {label("?",xx+3,105,15,sub,true)} else {icon(["Battle","Plus","WheelDisc"][j],xx,97,16,roleColors[j])}
 label("\(n) "+["DPS","Heal","Tank","Unknown"][j],xx+20,105,12,roleColors[j],true)
 }
 if a {
 var xx=x+14
 for j in classes.indices {
 let n=ids[s].filter{$0==j}.count
 if n==0 {continue}
 label(j==6 ? "Lock":String(classes[j].prefix(3)),xx,147,12,colors[j],true)
 label(String(n),xx+32,147,13,white,true)
 xx+=74
 }
 }
 let top:CGFloat=a ? 168:130
 let cols:[CGFloat]=[width-342,width-304,width-270,width-214,width-159,width-112,width-69,width-12]
 box(x,top,width,34,card)
 label("Player",x+35,top+17,12,sub,true)
 for (i,key) in ["KB","HK","D","Dmg","Heal","Asslt","Def","Honor"].enumerated(){label(key,x+cols[i],top+17,12,sub,true,true)}
 let sorted=a ? Array(0...14):Array(0...14).sorted{[2,0,1,3][roles[s][$0]] < [2,0,1,3][roles[s][$1]]}
 var y=top+34
 for (idx,i) in sorted.enumerated(){
 let role=roles[s][i]
 if !a && (idx==0 || roles[s][sorted[idx-1]] != role) {
 box(x,y,width,23,base);label(["DAMAGE","HEALERS","TANKS","UNKNOWN"][role],x+12,y+11,10,roleColors[role],true);y+=23
 }
 let height:CGFloat=a ? 30:26
 let cy=y+height/2
 let me=s==0 && i==3
 box(x,y,width,height,me ? 0x1b3c44:idx%2==0 ? 0x101c2d:0x0d1726)
 if me {box(x,y,3,height,mint)}
 if role==3 {label("?",x+14,cy,14,sub,true)} else {icon(["Battle","Plus","WheelDisc"][role],x+10,cy-7,14,roleColors[role])}
 label(teams[s][i],x+35,cy,13,colors[ids[s][i]],me)
 let heal=role==1 ? (264-i*7+s*12):((i*13+3*s)%26)
 let dmg=role==1 ? (28-i):175-i*9-s*6
 let stats=[String(18-i-s*2),String(85-i*3+s*4),String((i*3+s*5)%14),"\(dmg)k","\(heal)k",i%4==0 ? "1":"–",i%5==1 ? "2":"–",String(890-i*23-s*8)]
 for j in stats.indices {label(stats[j],x+cols[j],cy,13,stats[j]=="–" ? 0x50627b:j==4 && role==1 ? mint:j==7 ? gold:white,false,true)}
 y+=height
 }
}
label("KB   Killing blows      HK   Honorable kills      D   Deaths      Asslt   Bases assaulted      Def   Bases defended",22,679,12,sub)
label(a ? "Sorted by killing blows ↓":"Grouped by role",1250,679,13,mint,true,true)
try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"previews/Teams"+variant+".png"))
