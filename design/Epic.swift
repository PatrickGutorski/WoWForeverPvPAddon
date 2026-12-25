// From the repo root, run swift design/Epic.swift <portrait atlas.png> <wide banner.png>.
// The covers remain a single 2x2 texture. Lua selects each quadrant at its intended aspect ratio.
import AppKit

func export(_ name: String, _ w: Int, _ h: Int, draw: (CGContext, CGRect) -> Void) throws {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.interpolationQuality = .high
    draw(c, CGRect(x: 0, y: 0, width: w, height: h))
    let pixels = c.data!.bindMemory(to: UInt8.self, capacity: w*h*4)
    var data = Data([0,0,2,0,0,0,0,0,0,0,0,0,UInt8(w%256),UInt8(w/256),UInt8(h%256),UInt8(h/256),32,40])
    for i in stride(from: 0, to: w*h*4, by: 4) {
        let a = Int(pixels[i+3])
        for offset in [2,1,0] {
            data.append(UInt8(min(255, Int(pixels[i+offset]) * 255 / max(a, 1))))
        }
        data.append(UInt8(a))
    }
    try data.write(to: URL(fileURLWithPath: "ForeverPvP_Epic/\(name).tga"))
}
for (index,name,h) in [(1,"Covers",1024),(2,"Feature",512)] {
    let image = NSImage(contentsOfFile: CommandLine.arguments[index])!
        .cgImage(forProposedRect: nil, context: nil, hints: nil)!
    try export(name,1024,h) { c,rect in c.draw(image,in:rect) }
}
func glyph(_ name: String, _ draw: (CGContext) -> Void) throws {
    try export(name,64,64) { c,rect in
        c.translateBy(x: 0, y: 64)
        c.scaleBy(x: 1, y: -1)
        c.setFillColor(gray: 1, alpha: 1)
        c.setStrokeColor(gray: 1, alpha: 1)
        c.setLineWidth(5)
        c.setLineJoin(.round)
        c.setLineCap(.round)
        draw(c)
    }
}
try glyph("Search") { c in
    c.strokeEllipse(in: CGRect(x: 6, y: 6, width: 36, height: 36))
    c.move(to: CGPoint(x: 37, y: 37))
    c.addLine(to: CGPoint(x: 57, y: 57))
    c.strokePath()
}
try glyph("Bookmark") { c in
    c.addLines(between: [CGPoint(x:13,y:6),CGPoint(x:51,y:6),CGPoint(x:51,y:59),
        CGPoint(x:32,y:43),CGPoint(x:13,y:59)])
    c.closePath()
    c.strokePath()
}
try glyph("Corner") { c in
    c.addRect(CGRect(x:0,y:0,width:64,height:64))
    c.addEllipse(in: CGRect(x:0,y:0,width:128,height:128))
    c.fillPath(using:.evenOdd)
}
try glyph("Mark") { c in
    c.addLines(between:[CGPoint(x:5,y:2),CGPoint(x:59,y:2),CGPoint(x:59,y:50),
        CGPoint(x:32,y:63),CGPoint(x:5,y:50)])
    c.closePath()
    c.fillPath()
    c.setBlendMode(.clear)
    c.fill(CGRect(x:14,y:12,width:7,height:32))
    c.fill(CGRect(x:14,y:12,width:16,height:7))
    c.fill(CGRect(x:14,y:25,width:13,height:6))
    c.fill(CGRect(x:33,y:12,width:7,height:32))
    c.fill(CGRect(x:33,y:12,width:17,height:22))
    c.setBlendMode(.normal)
    c.fill(CGRect(x:40,y:18,width:4,height:10))
}
