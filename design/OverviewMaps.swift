import AppKit
// Render four designs using the addon artwork and illustrative character data.
let data=[("Frost","Alterac Valley",246,139,36,927,"Stormpike Guard","Revered",50.7),("Basin","Arathi Basin",184,111,28,894,"The League of Arathor","Honored",72.4),("Pines","Warsong Gulch",98,44,15,959,"Silverwing Sentinels","Friendly",36.2),("Isles","Darkspear Islands",42,22,6,812,"Theramore Expeditionary Force","Honored",18.5)]
let white=0xf2f6ff,sub=0xb2c5dc,mint=0x60e8c1,gold=0xffd080,bg=0x0b1220,card=0x152238
func color(_ n:Int,_ a:CGFloat=1)->NSColor { NSColor(red:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:a) }
for rows in [false,true] {
 let h:CGFloat=644
 let img=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1984,pixelsHigh:1288,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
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
 box(0,0,992,h,bg);box(0,0,184,h,0x101929)
 box(15,18,40,40,0x163e44,7);icon("Battle",23,26,24,mint)
 label("Forever",65,29,19,white,true);label("P V P",65,49,11,mint,true)
 for (i,title) in ["Overview","Maps","History","Scoreboard","Players","Ledger","Field log","Ranks","Gear","Season","Characters","Settings","PvP basics"].enumerated(){
 let y=CGFloat(91+i*38+(i>=5 ? 28:0)+(i>=10 ? 28:0))
 if let group=[0:"BATTLE",5:"PROGRESS",10:"ACCOUNT"][i]{label(group,22,y-13,10,0x8097b2,true)}
 if i==0 {box(10,y,164,34,0x163e44,5)}
 let tint=i==0 ? mint:sub
 icon(i==6 || i==12 ? "Field":title,22,y+8,18,tint);label(title,51,y+17,14,tint)
 }
 label("Overview",208,31,25,white,true);box(775,14,145,32,0x1c2d45,5);label("All time     ›",819,30,13);icon("Close",943,21,18,sub)
 ctx.saveGState();NSBezierPath(roundedRect:r(208,60,760,94),xRadius:9,yRadius:9).addClip()
 ctx.draw(asset("Dusk"),in:r(208,40,760,134));ctx.restoreGState()
 label("Kestrel   •   Alliance",226,78,12,gold,true);label("Rank 7",225,104,23,white,true);label("Next unlock   •   Epic wrists and belt",321,105,12,sub)
 box(226,130,190,6,0x334963);box(226,130,135,6,gold);label("2,840 / 4,000",430,133,12)
 for (i,t) in [("Honor","Honor balance","8,420",gold),("Battle","Logged battles","85",0x83bfff),("Ranks","Logged win rate","56%",mint),("Bolt","Honor / hour","915",0xb8a6ff)].enumerated(){
 let x=CGFloat(208+i*193)
 box(x,166,181,64,card,7);icon(t.0,x+13,176,16,t.3);label(t.1,x+36,184,12,sub)
 label(t.2,x+13,210,22,white,true)
 }
 label("Battlegrounds",208,254,17,white,true);label("Maps   ›",965,254,13,mint,false,true)
 if !rows {
 let grid=NSImage(contentsOfFile:"previews/MapCards-D.png")!.cgImage(forProposedRect:nil,context:nil,hints:nil)!
 ctx.draw(grid.cropping(to:CGRect(x:32,y:32,width:1520,height:720))!,in:r(208,271,760,360))
 } else {
 for (i,d) in data.enumerated(){
 let (assetName,name,games,wins,logged,honor,faction,tier,rep)=d
 let y=CGFloat(271+i*92)
 box(208,y,760,84,card,8)
 ctx.saveGState();NSBezierPath(roundedRect:r(208,y,760,84),xRadius:8,yRadius:8).addClip()
 ctx.draw(asset(assetName),in:r(208,y-3,282,90))
 let grad=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:[color(card,0).cgColor,color(card).cgColor] as CFArray,locations:[0,1])!
 ctx.drawLinearGradient(grad,start:CGPoint(x:426,y:0),end:CGPoint(x:490,y:0),options:[]);ctx.restoreGState()
 label(name,222,y+22,17,white,true);label("\(Int((Double(wins)*100/Double(games)).rounded()))%",221,y+55,28,mint,true);label("Win rate",296,y+57,12)
 for (j,pair) in [("Lifetime games",games),("Wins",wins),("Logged",logged),("Honor/h",honor)].enumerated(){
 let x=CGFloat([502,638,743,859][j])
 if j>0 {box(x-22,y+11,1,29,0x354961)}
 label(String(pair.1),x,y+17,18,j<2 ? white:0xa8d4ff,true);label(pair.0,x,y+36,11,sub)
 }
 label(faction,502,y+57,11);label(tier+"   "+String(format:"%.1f%%",rep),950,y+57,11,gold,false,true)
 box(502,y+70,448,4,0x334963);box(502,y+70,448*rep/100,4,gold)
 }
 }
 try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"previews/Overview-"+(rows ? "Banners":"Grid")+".png"))
}
