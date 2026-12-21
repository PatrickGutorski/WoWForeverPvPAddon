import AppKit
// Render four designs using the addon artwork and illustrative character data.
let data=[("Frost","Alterac Valley",246,139,36,927,"Stormpike Guard","Revered",50.7),("Basin","Arathi Basin",184,111,28,894,"The League of Arathor","Honored",72.4),("Pines","Warsong Gulch",98,44,15,959,"Silverwing Sentinels","Friendly",36.2),("Isles","Darkspear Islands",42,22,6,812,"Theramore Expeditionary Force","Honored",18.5)]
let white=0xf2f6ff,sub=0xb2c5dc,mint=0x60e8c1,gold=0xffd080,bg=0x0b1220,card=0x152238
func color(_ n:Int,_ a:CGFloat=1)->NSColor { NSColor(red:CGFloat(n>>16)/255,green:CGFloat((n>>8)&255)/255,blue:CGFloat(n&255)/255,alpha:a) }
for v in 0...3 where CommandLine.arguments.count == 1 || CommandLine.arguments.last == String(v) {
 let height:CGFloat=v==0 ? 119:(v==3 ? 174:156)
 let h=2*height+44
 let img=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1584,pixelsHigh:Int(h)*2,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
 NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:img)
 let ctx=NSGraphicsContext.current!.cgContext
 ctx.scaleBy(x:2,y:2)
 color(bg).setFill(); CGRect(x:0,y:0,width:792,height:h).fill()
 for (i,d) in data.enumerated(){
 let (asset,name,games,wins,logged,honor,faction,tier,rep)=d
 let rate=Int((Double(wins)*100/Double(games)).rounded())
 let pct=String(format:"%.1f%%",rep)
 let x=CGFloat(16+i%2*386),y=16+CGFloat(i/2)*(height+12)
 func r(_ a:CGFloat,_ b:CGFloat,_ w:CGFloat,_ z:CGFloat)->CGRect{CGRect(x:x+a,y:h-y-b-z,width:w,height:z)}
 func fill(_ a:CGFloat,_ b:CGFloat,_ w:CGFloat,_ z:CGFloat,_ tint:Int,_ alpha:CGFloat=1){
 color(tint,alpha).setFill();r(a,b,w,z).fill()
 }
 func label(_ text:String,_ a:CGFloat,_ b:CGFloat,_ size:CGFloat,_ tint:Int=white,_ right:Bool=false,_ bold:Bool=false){
 let str=NSAttributedString(string:text,attributes:[.foregroundColor:color(tint),.font:NSFont.systemFont(ofSize:size,weight:bold ? .semibold:.regular)])
 str.draw(at:CGPoint(x:x+a-(right ? str.size().width:0),y:h-y-b-str.size().height/2))
 }
 func bar(_ a:CGFloat,_ b:CGFloat,_ w:CGFloat,_ n:Double,_ tint:Int){
 fill(a,b,w,4,0x334963);fill(a,b,w*n/100,4,tint)
 }
 ctx.saveGState()
 NSBezierPath(roundedRect:r(0,0,374,height),xRadius:7,yRadius:7).addClip()
 fill(0,0,374,height,card)
 let cg=NSImage(contentsOfFile:"ForeverPvP/Media/"+asset+".tga")!.cgImage(forProposedRect:nil,context:nil,hints:nil)!
 ctx.draw(cg,in:r(0,0,374,119))
 let history="\(logged) logged   •   \(honor) honor/h"
 if v==0 {
 fill(0,0,374,119,bg,0.25)
 label(name,14,17,16,white,false,true)
 label("\(games) games  •  Lifetime",14,38,13)
 label("\(wins) wins    \(rate)%",14,56,13,mint)
 label(history,14,73,11,sub)
 fill(5,84,364,31,bg,0.89)
 label(faction,14,94,11,sub);label(tier+"   "+pct,360,94,11,gold,true);bar(14,105,346,rep,gold)
 } else if v==1 {
 fill(0,61,374,95,card)
 label(name,14,19,17,white,false,true);label(history,14,42,12,sub)
 for (j,pair) in [("Lifetime games",games),("Wins",wins),("Win rate",rate)].enumerated(){
 let a=CGFloat(14+j*121)
 if j>0 {fill(a-14,73,1,34,0x32465e)}
 label(String(pair.1)+(j==2 ? "%":""),a,81,20,j==2 ? mint:white,false,true)
 label(pair.0,a,101,11,sub)
 }
 label(faction,14,126,11,white);label(tier+"   "+pct,360,126,11,gold,true);bar(14,141,346,rep,gold)
 } else if v==3 {
 fill(0,0,374,74,bg,0.12)
 label(name,14,19,17,white,false,true)
 label("\(rate)%",13,49,29,mint,false,true)
 label("Win rate",89,51,12,white)
 fill(0,74,374,100,card)
 for (j,pair) in [("Lifetime games",games),("Wins",wins),("Logged",logged),("Honor/h",honor)].enumerated(){
 let a=CGFloat([14,130,207,294][j])
 if j>0 {fill(a-14,87,0.75,31,0x354961)}
 label(String(pair.1),a,94,19,j<2 ? white:0xa8d4ff,false,true)
 label(pair.0,a,113,11,sub)
 }
 fill(14,129,346,0.7,0x30435d)
 label(faction,14,143,11,white)
 label(tier+"   "+pct,360,143,11,gold,true)
 bar(14,158,346,rep,gold)
 } else {
 fill(0,0,374,119,bg,0.18);fill(0,94,374,62,card)
 label(name,14,19,16,white,false,true)
 label("\(rate)%",14,53,28,mint,false,true)
 label("Win rate",91,54,12,white)
 label("\(wins) wins in \(games) lifetime games",14,79,12)
 label(faction,14,110,11,white);label(tier+"   "+pct,360,110,11,gold,true)
 bar(14,122,346,rep,gold);label("\(logged) logged battles",14,141,11,sub);label("\(honor) honor/h",360,141,11,sub,true)
 }
 ctx.restoreGState()
 }
 try img.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"previews/MapCards-"+["A","B","C","D"][v]+".png"))
}
