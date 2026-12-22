// Run from the project root to export the two header textures for WoW.
import AppKit
for (name,top,depth,width,height) in [("Citadel",260,156,2048,128),("Watch",104,438,1024,256),("AllianceSky",96,512,2048,512),("HordeSky",96,512,2048,512)] {
    let source=NSImage(contentsOfFile:"design/"+name+".png")!
    let original=source.cgImage(forProposedRect:nil,context:nil,hints:nil)!
    print(name,original.width,original.height)
    let strip=original.cropping(to:CGRect(x:0,y:top,width:original.width,height:depth))!
    var pixels=[UInt8](repeating:0,count:width*height*4)
    let context=CGContext(data:&pixels,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.interpolationQuality = .high
    context.draw(strip,in:CGRect(x:0,y:0,width:width,height:height))
    var bytes:[UInt8]=[0,0,2,0,0,0,0,0,0,0,0,0,0,UInt8(width/256),UInt8(height%256),UInt8(height/256),32,8]
    for y in (0..<height).reversed() {
        for x in 0..<width {
            let at=(y*width+x)*4
            bytes.append(contentsOf:[pixels[at+2],pixels[at+1],pixels[at],255])
        }
    }
    try Data(bytes).write(to:URL(fileURLWithPath:"ForeverPvP/Media/"+name+".tga"))
}
