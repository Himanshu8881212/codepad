// Draws the CodePad icon: a controller whose D-pad is a prompt chevron and whose face buttons are a cursor.
// Usage: swift Tools/DrawIcon.swift <out.png>   (1024×1024, macOS icon grid)
import AppKit

let size: CGFloat = 1024
let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.displayP3)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let rgb = { (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) in CGColor(red: r / 255, green: g / 255, blue: b / 255, alpha: a) }
func gradient(_ c: [CGColor]) -> CGGradient { CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.displayP3), colors: c as CFArray, locations: nil)! }

// Tile: 824 pt squircle on the 1024 grid, soft drop shadow.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0, 0, 0, 0.35))
ctx.addPath(tilePath); ctx.setFillColor(rgb(20, 22, 40, 1)); ctx.fillPath()
ctx.restoreGState()

ctx.saveGState(); ctx.addPath(tilePath); ctx.clip()
ctx.drawLinearGradient(gradient([rgb(52, 58, 98, 1), rgb(24, 26, 48, 1), rgb(10, 11, 22, 1)]),
                       start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
// Accent glow behind the controller.
ctx.drawRadialGradient(gradient([rgb(56, 189, 248, 0.38), rgb(56, 189, 248, 0)]),
                       startCenter: CGPoint(x: 512, y: 470), startRadius: 0, endCenter: CGPoint(x: 512, y: 470), endRadius: 400, options: [])
// Glass sheen on the top half.
let sheen = CGMutablePath(); sheen.addRect(CGRect(x: 100, y: 560, width: 824, height: 364))
ctx.addPath(sheen); ctx.clip()
ctx.drawLinearGradient(gradient([rgb(255, 255, 255, 0.16), rgb(255, 255, 255, 0)]),
                       start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 560), options: [])
ctx.restoreGState()
// Hairline rim, like glass catching light.
ctx.addPath(CGPath(roundedRect: tile.insetBy(dx: 2, dy: 2), cornerWidth: 183, cornerHeight: 183, transform: nil))
ctx.setStrokeColor(rgb(255, 255, 255, 0.14)); ctx.setLineWidth(4); ctx.strokePath()

ctx.translateBy(x: 0, y: -20)
// Controller body: one smooth outline (right half mirrored), grips flaring down from the shoulders.
let half: [(CGPoint, CGPoint, CGPoint)] = [   // (control 1, control 2, end), starting at the top centre (512, 660)
    (CGPoint(x: 600, y: 660), CGPoint(x: 650, y: 660), CGPoint(x: 690, y: 660)),
    (CGPoint(x: 762, y: 660), CGPoint(x: 806, y: 624), CGPoint(x: 812, y: 556)),
    (CGPoint(x: 818, y: 490), CGPoint(x: 846, y: 420), CGPoint(x: 834, y: 352)),
    (CGPoint(x: 822, y: 290), CGPoint(x: 752, y: 262), CGPoint(x: 712, y: 302)),
    (CGPoint(x: 680, y: 334), CGPoint(x: 666, y: 400), CGPoint(x: 630, y: 418)),
    (CGPoint(x: 598, y: 434), CGPoint(x: 556, y: 436), CGPoint(x: 512, y: 436)),
]
let body = CGMutablePath(); body.move(to: CGPoint(x: 512, y: 660))
for (c1, c2, e) in half { body.addCurve(to: e, control1: c1, control2: c2) }
let m = { (p: CGPoint) in CGPoint(x: 1024 - p.x, y: p.y) }
var prev = [CGPoint(x: 512, y: 660)] + half.map(\.2)
for (i, (c1, c2, _)) in half.enumerated().reversed() { body.addCurve(to: m(prev[i]), control1: m(c2), control2: m(c1)) }
body.closeSubpath()
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 30, color: rgb(0, 0, 0, 0.45))
ctx.addPath(body); ctx.setFillColor(rgb(255, 255, 255, 1)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState(); ctx.addPath(body); ctx.clip()
ctx.drawLinearGradient(gradient([rgb(255, 255, 255, 1), rgb(226, 231, 243, 1), rgb(196, 203, 222, 1)]),
                       start: CGPoint(x: 512, y: 650), end: CGPoint(x: 512, y: 250), options: [])
ctx.restoreGState()

// The "code" part: › where the D-pad sits, _ where the face buttons sit.
let accent = gradient([rgb(94, 234, 212, 1), rgb(56, 189, 248, 1), rgb(99, 102, 241, 1)])
ctx.saveGState()
let chevron = CGMutablePath()
chevron.move(to: CGPoint(x: 318, y: 582)); chevron.addLine(to: CGPoint(x: 398, y: 515)); chevron.addLine(to: CGPoint(x: 318, y: 448))
let cursor = CGPath(roundedRect: CGRect(x: 600, y: 440, width: 130, height: 34), cornerWidth: 17, cornerHeight: 17, transform: nil)
ctx.addPath(chevron.copy(strokingWithWidth: 42, lineCap: .round, lineJoin: .round, miterLimit: 10))
ctx.addPath(cursor); ctx.clip()
ctx.drawLinearGradient(accent, start: CGPoint(x: 300, y: 600), end: CGPoint(x: 740, y: 430), options: [])
ctx.restoreGState()

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
