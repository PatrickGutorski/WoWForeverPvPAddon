import AppKit
let white=0xf2f6ff,sub=0xb2c5dc,mint=0x60e8c1,gold=0xffd080,bg=0x0b1220,card=0x152238
func color(_ n:Int,_ a:CGFloat=1)->NSColor { NSColor(red:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:a) }
let h:CGFloat=714
let img=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:2352,pixelsHigh:1428,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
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
func rule(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat){box(x,y,w,1,0x243447)}
func art(_ file:String,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ z:CGFloat){
ctx.saveGState();ctx.clip(to:r(x,y,w,z))
ctx.draw(asset(file),in:r(x,y,w,z))
let gradient=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[color(bg,0.93).cgColor,color(bg,0.08).cgColor] as CFArray,locations:[0,1])!
ctx.drawLinearGradient(gradient,start:CGPoint(x:x,y:0),end:CGPoint(x:x+w,y:0),options:[])
ctx.restoreGState()
}
let a=variant=="A",b=variant=="B",orange=0xff9944,active=0x163e44
func field(_ text:String,_ y:CGFloat,_ arrow:Bool=true){
 box(198,y,204,34,track);box(199,y+1,202,32,card)
 label(text,210,y+17,13,arrow ? white:dim)
 if arrow {icon("Right",379,y+11,12,sub)}
}
box(0,0,1176,h,bg);box(0,0,184,h,nav);box(184,72,232,642,nav)
art("Dusk",184,0,992,72);color(bg,0.68).setFill();r(184,0,992,72).fill()
icon("Battle",21,23,26,mint);label("Forever PvP",57,36,17,white,true)
box(196,12,204,48,track);box(197,13,202,46,card)
icon("Characters",207,25,22,mint);label("Odra Ultrarare",239,26,13,orange,true)
label("Playing now",239,46,11,mint);label("⌄",380,34,15,sub)
label("Rank 8",428,23,16,white,true);label("64.0%",604,23,13,mint,true,true)
box(428,44,82,8,track);box(428,44,52,8,mint);label("3,200 / 5,000",604,48,11,white,false,true)
icon("Close",1143,15,18,sub);rule(184,71,992)
for x:CGFloat in [412,620,1128] {box(x,14,1,44,track)}
let names=["Honor","Rank points","AV","AB","WSG","DI"]
let icons=["Honor","Ranks","Tower","Mine","Camp","Maps"]
let amounts=["8,640","12,300","12","8","20","4"]
let colors=[gold,mint,blue,purple,red,mint]
for i in 0..<6 {
 if i<2 && (a || b) {
 let x=CGFloat(646+i*(a ? 114:99))
 icon(icons[i],x,14,14,colors[i]);label(names[i],x+19,21,11,sub);label(amounts[i],x,46,16,colors[i],true)
 } else {
 let k=i-2
 let x=CGFloat(a ? 884+k%2*122 : b ? 838+k*73 : 643+(i/2)*164)
 let y=CGFloat(b ? 36 : 21+i%2*30)
 let mid:CGFloat=a ? CGFloat(21+k/2*30):y
 icon(icons[i],x,mid-10,20,colors[i])
 label(amounts[i],x+27,mid,13,i<2 ? colors[i]:white,true)
 if !b {label(names[i],x+(a ? 75:80),mid,11,sub)}
 }
}
label("PvP",22,91,11,dim);rule(108,91,54)
for (i,t) in ["Overview","Maps","History","Scoreboard","Players","Field log","Gear","Settings"].enumerated(){
 let y=CGFloat(124+i*40+(i==7 ? 36:0))
 if i==6 {box(10,y-18,164,36,active);box(10,y-13,3,26,mint)}
 if i==7 {label("ACCOUNT",22,y-42,11,dim);rule(108,y-42,54)}
 icon(i==5 ? "Field":t,24,y-9,18,i==6 ? mint:sub);label(t,54,y,14,i==6 ? white:sub)
}
let sources=["All gear","Favorites","PvP ranks","Battlegrounds"]
func sourceGrid(_ top:CGFloat){
 for (i,t) in sources.enumerated(){
 let x=CGFloat(198+i%2*104),y=top+CGFloat(i/2*34)
 box(x,y,100,30,i==2 ? active:card);label(t,x+9,y+15,12,i==2 ? mint:sub)
 }}
func check(_ y:CGFloat){box(209,y-8,16,16,mint);icon("Check",209,y-8,16,bg);label("Only usable items",233,y,12,sub)}
let ranks=["Tabard","Trinket","Cloak","Necklace","Potions","Tabard","Standard","Wrists & belt","Boots","Gloves","Mounts","Legs & shoulders","Chest & helm","Weapons"]
if a || b {
 if a {
 box(198,86,204,44,track);box(199,87,202,42,card);label("Druid",210,98,13,orange);label("All specs",210,118,12,sub);icon("Right",379,102,12,sub)
 field("Gear name or ID",140,false);field("All slots",182);check(235);sourceGrid(256)
 } else {
 sourceGrid(86);field("Gear name or ID",164,false);field("Druid   ·   All specs",206);field("All slots",248);check(304)
 }
 for (i,t) in ranks.enumerated(){
 let y=CGFloat(342+i*23)
 if i==7 {box(198,y-11,204,23,active);box(198,y-8,3,16,mint)}
 label(String(i+1),212,y,12,i==7 ? mint:dim);label(t,238,y,13,i==7 ? white:sub)
 }
} else {
 label("SOURCE",198,99,11,dim,true);field("PvP ranks",118);field("Rank 8   ·   Wrists & belt",160)
 label("FILTERS",198,223,11,dim,true);field("Gear name or ID",241,false);field("Druid   ·   All specs",283);field("All slots",325);check(384)
 label("QUICK ACCESS",198,439,11,dim,true)
 for (i,t) in ["All gear","Favorites","Current rank"].enumerated(){let y=CGFloat(470+i*34);icon(["Gear","Honor","Ranks"][i],201,y-8,16,mint);label(t,227,y,13,sub)}
}
rule(198,665,204);label("6 / 24 items",198,689,12,sub);label("Reset",402,689,12,mint,false,true)
art("Frost",432,86,720,68);label("Rank 8    •    Wrists & belt",445,104,17,white,true)
label("Unlocked    •    Rank 8    •    Champions’ Hall, Stormwind",445,133,12,sub)
label("ITEM",438,174,11,dim);label("HONOR",1028,174,11,dim,false,true);label("MARKS",1102,174,11,dim,false,true)
for (i,t) in ["Dragonhide Bracers","Dragonhide Belt","Wyrmhide Bracers","Wyrmhide Belt","Kodohide Bracers","Kodohide Belt"].enumerated(){
 let y=CGFloat(187+i*62)
 box(432,y,720,62,i%2==0 ? 0x121f32:0x101a2b);rule(432,y,720)
 box(439,y+11,40,40,track);icon("Gear",446,y+18,26,purple)
 label("Knight-Lieutenant’s "+t,491,y+16,13,purple,true);label(["Feral","Balance","Restoration"][i/2]+"    •    Rank 8",491,y+36,11,mint)
 label("5,700",1028,y+24,13,gold,true,true);label("10",1102,y+24,13,sub,true,true);label(i==0 ? "★":"☆",1120,y+26,19,i==0 ? gold:dim)
}
try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"previews/GearDraft"+variant+".png"))
