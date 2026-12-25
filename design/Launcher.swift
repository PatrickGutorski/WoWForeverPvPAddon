// Run from the repository root with swift design/Launcher.swift.
// Small, original emblems for the launcher shortcut bar, exported as straight-alpha TGA.
import CoreGraphics
import Foundation

let side = 128
let canvas = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8,
    bytesPerRow: 4 * side, space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
canvas.translateBy(x: 0, y: 128)
canvas.scaleBy(x: 1, y: -1)

func color(_ n: Int) -> CGColor {
    func component(_ shift: Int) -> CGFloat { CGFloat((n >> shift) & 255) / 255 }
    return CGColor(red: component(16), green: component(8), blue: component(0), alpha: 1)
}
func shape(_ ink: Int, _ points: CGFloat...) {
    canvas.beginPath()
    for i in stride(from: 0, to: points.count, by: 2) {
        let p = CGPoint(x: points[i], y: points[i + 1])
        if i == 0 { canvas.move(to: p) } else { canvas.addLine(to: p) }
    }
    canvas.closePath()
    canvas.setFillColor(color(ink))
    canvas.fillPath()
}
func circle(_ ink: Int, _ radius: CGFloat) {
    canvas.setFillColor(color(ink))
    canvas.fillEllipse(in: CGRect(x: 64 - radius, y: 64 - radius, width: 2 * radius, height: 2 * radius))
}
func mirror(_ draw: () -> Void) {
    draw()
    canvas.saveGState()
    canvas.translateBy(x: 128, y: 0)
    canvas.scaleBy(x: -1, y: 1)
    draw()
    canvas.restoreGState()
}
func save(_ name: String) throws {
    let count = side * side * 4
    let bytes = canvas.data!.bindMemory(to: UInt8.self, capacity: count)
    var data = Data([0,0,2,0,0,0,0,0,0,0,0,0,128,0,128,0,32,40])
    for i in stride(from: 0, to: count, by: 4) {
        let a = Int(bytes[i+3])
        for offset in [2,1,0] {
            data.append(UInt8(min(255, Int(bytes[i+offset]) * 255 / max(a, 1))))
        }
        data.append(UInt8(a))
    }
    try data.write(to: URL(fileURLWithPath: "ForeverPvP_Launcher/\(name).tga"))
    canvas.clear(CGRect(x: 0, y: 0, width: side, height: side))
}

// Winged spear
mirror {
    shape(0x009bff, 1,24, 50,46, 50,65, 14,48)
    shape(0x56deff, 1,24, 50,46, 50,54, 7,35)
    shape(0x0075ef, 13,58, 50,74, 50,96, 27,81)
}
shape(0x18b6ff, 64,3, 83,39, 73,34, 73,106, 64,125, 55,106, 55,34, 45,39)
shape(0x76edff, 64,3, 64,122, 55,106, 55,34, 45,39)
try save("Wings")

// Icebound keep
circle(0x0d325f, 53)
circle(0x63cfff, 49)
circle(0x165bb9, 44)
shape(0x0c244e, 3,99, 34,28, 44,44, 64,2, 87,46, 100,27, 126,99, 64,126)
shape(0x87e9ff, 8,97, 34,38, 45,55, 64,10, 87,55, 99,37, 120,96, 64,121)
shape(0xe5ffff, 8,97, 34,38, 44,55, 30,72, 32,62)
shape(0x188ad5, 64,10, 87,55, 99,37, 120,96, 64,121)
shape(0xf6ffff, 64,10, 85,60, 67,44, 63,56, 49,49)
shape(0x183967, 16,94, 37,72, 40,84, 55,67, 55,52, 72,52, 72,68, 96,87, 100,73, 113,94, 64,117)
shape(0x51c4ff, 53,111, 64,69, 75,111, 64,117)
try save("FrostBadge")

// Harvest windmill
circle(0x803612, 49)
circle(0xff9b14, 45)
circle(0x9b4013, 38)
circle(0x49232a, 33)
for _ in 0..<4 {
    canvas.translateBy(x: 64, y: 64)
    canvas.rotate(by: .pi / 2)
    canvas.translateBy(x: -64, y: -64)
    shape(0x431d21, 60,68, 13,18, 38,0, 67,56)
    shape(0xffca36, 61,66, 18,18, 38,5, 62,52)
    shape(0xfffcca, 61,66, 18,18, 25,13)
    shape(0xf28218, 35,23, 39,20, 54,46)
}
circle(0x5e251a, 17)
circle(0xffd966, 12)
circle(0xfff8cc, 6)
try save("BasinBadge")

// Standard on a moonlit ridge
circle(0x231743, 52)
circle(0xb491ff, 48)
circle(0x50218d, 44)
shape(0xf8bd62, 16,114, 39,16, 49,15, 28,121)
shape(0xfff5ac, 32,19, 51,0, 56,19, 42,31)
shape(0x430d29, 42,26, 78,15, 105,30, 128,24, 108,57, 118,80, 83,89, 61,74, 28,83)
shape(0xf22c4e, 46,29, 76,19, 105,34, 123,29, 102,54, 111,75, 85,84, 62,69, 34,77)
shape(0xad163a, 76,19, 105,34, 91,53, 111,75, 85,84, 68,72)
shape(0xff9d65, 46,29, 76,19, 105,34, 74,28, 43,42)
shape(0xffedb5, 55,48, 73,35, 83,48, 67,64)
try save("PinesBadge")

// Island sentinel
circle(0x007f85, 51)
circle(0x00e1d3, 47)
circle(0x074650, 41)
mirror {
    shape(0xff7722, 65,13, 30,1, 34,23, 0,13, 21,53, 31,107, 65,124)
    shape(0xffc442, 65,22, 38,9, 46,31, 8,22, 34,53, 65,63)
    shape(0x692432, 64,55, 16,31, 28,63, 41,102, 64,116)
    shape(0x32fcdc, 59,59, 27,43, 42,64, 56,66)
    shape(0x129aa2, 64,75, 40,83, 50,100, 64,107)
}
shape(0x0c4555, 64,2, 80,27, 64,51, 48,27)
shape(0x36ffec, 64,10, 73,26, 64,39, 55,26)
shape(0xffde76, 64,51, 72,77, 64,85, 56,77)
try save("IslesBadge")
