// Bundle the five rows of the source sheet as power-of-two BGRA game textures.
// Run from project root with swift design/Pack.swift.
import AppKit
let source=NSImage(contentsOfFile:"design/Banners.png")!
let original=source.cgImage(forProposedRect:nil,context:nil,hints:nil)!
let width=1024, height=256
for (index,name) in ["Dusk","Pines","Basin","Frost","Isles"].enumerated() {
    let banner=index==0
    // Allow a thin gutter on the sheet. Landscape cards show the focal side of the panorama.
    let top=Int((Double(index)*Double(original.height)/5).rounded())+3
    let cropWidth=banner ? original.width : Int(Double(original.width)*0.78)
    let rect=CGRect(x:original.width-cropWidth,y:top,width:cropWidth,height:original.height/5-6)
    let strip=original.cropping(to:rect)!
    var pixels=[UInt8](repeating:0,count:width*height*4)
    let context=CGContext(data:&pixels,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.interpolationQuality = .high
    context.draw(strip,in:CGRect(x:0,y:0,width:width,height:height))
    var bytes:[UInt8]=[0,0,2,0,0,0,0,0,0,0,0,0,0,4,0,1,32,8]
    // Give the type column a dark backing and round corners to match the stat cards.
    for y in (0..<height).reversed() {
        for x in 0..<width {
            let at=(y*width+x)*4
            let dx=max(0,abs(Double(x)+0.5-512)-(banner ? 499 : 489))
            let dy=max(0,abs(Double(y)+0.5-128)-(banner ? 109 : 110))
            let curve=hypot(dx/(banner ? 13:23),dy/(banner ? 19:18))
            let u=Double(x)/1024
            let z=min(1,max(0,(u-(banner ? 0.24:0.30))/(banner ? 0.36:0.49)))
            let opacity=0.16+0.84*z*z*(3-2*z)
            func channel(_ i:Int,_ base:Double)->UInt8 {
                UInt8(Double(pixels[at+i])*opacity+base*(1-opacity))
            }
            bytes.append(channel(2,44))
            bytes.append(channel(1,25))
            bytes.append(channel(0,16))
            bytes.append(UInt8(min(255,max(0,(1.03-curve)*4100))))
        }
    }
    try Data(bytes).write(to:URL(fileURLWithPath:"ForeverPvP/Media/"+name+".tga"))
}
