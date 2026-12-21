import AppKit
let white=0xf2f6ff,sub=0xb2c5dc,mint=0x60e8c1,gold=0xffd080,bg=0x0b1220,card=0x152238
func color(_ n:Int,_ a:CGFloat=1)->NSColor { NSColor(red:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:a) }
let h:CGFloat=470
let img=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1800,pixelsHigh:940,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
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
let purple=0xcf9afe,nav=0x101c2c,dim=0x839bb9
let b=variant=="Map",c=variant=="Plan"
func rule(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat){box(x,y,w,1,0x243447)}
func art(_ file:String,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ z:CGFloat){
ctx.saveGState();ctx.clip(to:r(x,y,w,z))
ctx.draw(asset(file),in:r(x,y,w,z))
let gradient=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[color(bg,0.93).cgColor,color(bg,0.08).cgColor] as CFArray,locations:[0,1])!
ctx.drawLinearGradient(gradient,start:CGPoint(x:x,y:0),end:CGPoint(x:x+w,y:0),options:[])
ctx.restoreGState()
}
func slot(_ x:CGFloat,_ y:CGFloat,_ name:String,_ tint:Int){
box(x,y-16,32,32,tint,4);box(x+1,y-15,30,30,card,3);icon(name,x+6,y-10,20,tint)
}
box(0,0,900,h,bg)
box(0,0,144,h,nav)
icon("Battle",14,18,23,mint);label("Forever PvP",43,29,15,white,true)
for (i,title) in ["Overview","Maps","History","Scoreboard","Players","Ledger","Field log","Ranks","Gear"].enumerated(){
let y=CGFloat(78+i*36+(i>4 ? 21:0))
let on=b ? i==1:i==8
if on {box(8,y-16,128,32,0x163e44,4)}
icon(["Overview","Maps","History","Scoreboard","Characters","Ledger","Field","Ranks","Gear"][i],17,y-8,16,on ? mint:sub)
label(title,43,y,13,on ? mint:sub,on)
}
label(b ? "Maps   /   Arathi Basin":"Gear",167,31,21,white,true)
if !b {
for (i,t) in ["Browse","My plan"].enumerated(){
let x=CGFloat(251+i*85),on=c ? i==1:i==0
label(t,x,32,14,on ? mint:sub,on)
if on {box(x,51,54,2,mint)}
}
}
icon("Honor",606,23,16,gold);label("8,640",628,31,14,gold,true)
box(693,15,130,32,card,4);label("Priest",706,31,13,white,true);label("⌄",801,29,15,sub)
icon("Close",855,22,18,sub)
let items=["Premier Mooncloth Cord","Premier Mooncloth Mantle","Premier Mooncloth Robes","Premier Sergeant’s Cloak","Premier Sergeant’s Cape"]
let costs=["6,000","6,350","9,350","4,500","4,500"]
let icons=["Gear","Ranks","Characters","Field","Battle"]
if b {
art("Basin",166,63,712,102)
label("Arathi Basin",184,93,24,white,true)
label("League of Arathor    •    Honored",184,124,13,white)
box(184,141,245,5,track);box(184,141,111,5,mint)
for (j,t) in ["Statistics","Match history","Rewards"].enumerated(){
let x=CGFloat(173+j*115); label(t,x,192,14,j==2 ? mint:sub,true)
}
rule(166,212,712);box(403,210,61,3,mint)
label("Reputation",170,239,14,white,true)
for (i,t) in ["Friendly","Honored","Revered","Exalted"].enumerated(){
let y=CGFloat(274+i*42)
if i==1 {box(166,y-17,156,34,0x163e44,4)}
icon(i<2 ? "Check":"Ranks",176,y-7,14,i<2 ? mint:dim)
label(t,199,y,13,i==1 ? mint:sub)
}
box(339,231,1,214,track)
label("Honored",361,239,16,white,true);label("Samuel Hawke   •   Arathi Highlands",874,239,12,sub,false,true)
for (i,t) in ["Cloth","Leather","Plate","Chain"].enumerated(){
let y=CGFloat(277+i*47)
slot(361,y,"Gear",blue);label("Highlander’s "+t+" Girdle",405,y,14,blue,true);label("Lvl 58",704,y,12,sub)
label("☆",857,y,20,gold)
rule(361,y+23,514)
}
} else if !c {
box(166,67,180,381,nav,5)
label("BATTLEGROUNDS",181,91,11,dim,true)
for (i,t) in ["Alterac Valley","Arathi Basin","Darkspear Islands","Warsong Gulch"].enumerated(){
let y=CGFloat(126+i*36)
if i==1 {box(173,y-16,166,32,0x163e44,4)}
label(t,186,y,14,i==1 ? mint:sub,i==1)
}
rule(181,262,150)
label("PVP RANKS",181,285,11,dim,true)
for (i,t) in ["Accessories","Armor upgrades","Weapons"].enumerated(){label(t,186,CGFloat(321+i*36),14,sub)}
label("Arathi Basin",366,86,20,white,true);label("8 marks in bags",874,86,13,gold,true,true)
label("Honor gear",366,124,14,mint,true);label("Reputation rewards",479,124,14,sub)
rule(366,144,510);box(366,142,77,3,mint)
label("ITEM",370,168,11,dim,true);label("HONOR",709,168,11,dim,true,true);label("MARKS",809,168,11,dim,true,true)
for i in items.indices {
let y=CGFloat(206+i*52)
slot(367,y,icons[i],blue)
label(items[i],411,y,14,blue,true)
label(costs[i],709,y,14,i==2 ? red:white,true,true)
label(i==2 ? "15":"10",809,y,14,red,true,true)
label(i==0 ? "★":"☆",850,y,20,gold)
rule(367,y+26,509)
}
} else {
art("Dusk",166,67,712,100)
label("Your next upgrade",185,98,21,white,true)
label("Rank 8    •    Priest    •    3 saved items",185,132,14,sub)
label("SAVED ITEMS",168,200,11,dim,true)
for (i,t) in ["Mooncloth Sash","Mooncloth Bracers","Mooncloth Mantle"].enumerated(){
let y=CGFloat(245+i*72)
if i==0 {box(166,y-30,254,60,0x163e44,4)}
slot(178,y,icons[i],i<2 ? purple:blue)
label(t,222,y-9,15,white,true);label(["2 AB marks needed","Ready to buy","Requires rank 12 to upgrade"][i],222,y+12,12,i==1 ? mint:sub)
}
box(438,186,440,263,nav,5)
label("Premier Knight-Captain’s Mooncloth Sash",455,213,17,purple,true)
label("Arathi Basin    •    Rank 8",455,241,13,sub)
rule(455,261,405)
for (i,t) in ["Mooncloth Cord","Emboldened Waist Seal"].enumerated(){
let y=CGFloat(288+i*33);label(t,455,y,13,white);label(i==0 ? "6,000 honor  +  10 AB marks":"1,500 honor",858,y,13,sub,false,true)
}
rule(455,345,405)
label("Honor",455,371,13,sub);label("8,640 / 7,500",858,371,13,mint,true,true)
box(455,385,402,5,mint)
label("Arathi Basin marks",455,410,13,sub);label("8 / 10",858,410,13,gold,true,true)
box(455,426,402,5,track);box(455,426,322,5,gold)
}
try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"previews/Idea"+variant+".png"))
