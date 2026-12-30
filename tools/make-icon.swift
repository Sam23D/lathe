// Draws the app icon, a wireframe vase, into assets/icon.icns (macOS),
// assets/icon.ico (Windows) and assets/icon.png.
//
//   swiftc -O tools/make-icon.swift -o /tmp/make-icon && /tmp/make-icon
//
// Small sizes get fewer, thicker lines, so the vase stays readable at 16 points.
import AppKit

/// Lines for one icon size: how many rings and uprights, and how thick (in 1024ths).
struct Detail {
    let rings: Int
    let uprights: Int
    let width: CGFloat
    /// Whether to draw the lines on the far side.
    let back: Bool
}

func detail(_ pixels: Int) -> Detail {
    if pixels <= 16 { return Detail(rings: 3, uprights: 0, width: 50, back: false) }
    if pixels <= 32 { return Detail(rings: 5, uprights: 4, width: 32, back: false) }
    if pixels <= 64 { return Detail(rings: 7, uprights: 10, width: 19, back: false) }
    if pixels <= 128 { return Detail(rings: 9, uprights: 14, width: 13, back: true) }
    return Detail(rings: 12, uprights: 20, width: 8, back: true)
}

func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

/// The vase's outline from foot to lip: Bézier segments of (radius, height).
let outline: [[(CGFloat, CGFloat)]] = [
    [(118, 0), (150, 40), (232, 96), (232, 212)],
    [(232, 330), (104, 352), (104, 470)],
    [(104, 528), (136, 560), (172, 590)],
]

/// Radius and height at `t` (0 foot, 1 lip), and the outline's direction there.
func profile(_ t: CGFloat) -> (r: CGFloat, y: CGFloat, dr: CGFloat, dy: CGFloat) {
    var points = outline[0]
    var starts = [points]
    for s in outline.dropFirst() {
        points = [starts.last!.last!] + s
        starts.append(points)
    }
    let scaled = min(max(t, 0), 1) * CGFloat(starts.count)
    let i = min(Int(scaled), starts.count - 1)
    let u = scaled - CGFloat(i), v = 1 - u
    let p = starts[i]
    func at(_ k: (Int) -> CGFloat) -> (CGFloat, CGFloat) {
        let a = k(0), b = k(1), c = k(2), d = k(3)
        return (v * v * v * a + 3 * v * v * u * b + 3 * v * u * u * c + u * u * u * d,
                3 * (v * v * (b - a) + 2 * v * u * (c - b) + u * u * (d - c)))
    }
    let (r, dr) = at { p[$0].0 }
    let (y, dy) = at { p[$0].1 }
    return (r, y, dr, dy)
}

/// `count` positions from foot to lip, evenly spaced along the outline.
func levels(_ count: Int) -> [CGFloat] {
    var length: [CGFloat] = [0]
    for k in 1...600 {
        let a = profile(CGFloat(k - 1) / 600), b = profile(CGFloat(k) / 600)
        length.append(length[k - 1] + hypot(b.r - a.r, b.y - a.y))
    }
    return (0..<count).map { i in
        let want = length[600] * CGFloat(i) / CGFloat(count - 1)
        return CGFloat(length.firstIndex { $0 >= want - 0.001 }!) / 600
    }
}

let tilt: CGFloat = 0.34
let height: CGFloat = 590

/// Where a point of the surface lands on the icon, and whether its outside faces us.
func project(_ t: CGFloat, _ angle: CGFloat) -> (CGPoint, Bool) {
    let p = profile(t)
    let x = p.r * cos(angle), depth = p.r * sin(angle)
    let point = CGPoint(x: 512 + x, y: 512 + (p.y - height / 2) * cos(tilt) - depth * sin(tilt))
    // The camera is towards +depth and above.
    let facing = p.dy * sin(angle) * cos(tilt) - p.dr * sin(tilt)
    return (point, facing > 0)
}

/// Adds a line through `count` surface points to `front` or `back`, switching where it turns away.
func trace(_ count: Int, _ front: CGMutablePath, _ back: CGMutablePath, _ at: (CGFloat) -> (CGPoint, Bool)) {
    var last = at(0)
    for k in 1...count {
        let next = at(CGFloat(k) / CGFloat(count))
        let path = last.1 && next.1 ? front : back
        if path.isEmpty || path.currentPoint != last.0 { path.move(to: last.0) }
        path.addLine(to: next.0)
        last = next
    }
}

/// `margin` is the empty border around the tile; macOS wants 100 of 1024.
func draw(_ pixels: Int, margin: CGFloat = 100) -> CGImage {
    let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    let grow = (1024 - 2 * margin) / 824
    c.translateBy(x: 512, y: 512)
    c.scaleBy(x: grow, y: grow)
    c.translateBy(x: -512, y: -512)
    let d = detail(pixels)

    // The tile: Apple's icon grid, 824 of 1024 with its shadow.
    let tile = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -10 * CGFloat(pixels) / 1024), blur: 24 * CGFloat(pixels) / 1024, color: CGColor(gray: 0, alpha: 0.35))
    c.addPath(tile)
    c.setFillColor(color(0x1a1512))
    c.fillPath()
    c.restoreGState()
    c.saveGState()
    c.addPath(tile)
    c.clip()
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [color(0x4a3e37), color(0x1a1512)] as CFArray, locations: [0, 1])!,
                         start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])

    let front = CGMutablePath(), back = CGMutablePath()
    for t in levels(d.rings) {
        trace(180, front, back) { project(t, 2 * .pi * $0) }
    }
    for j in 0..<d.uprights {
        let angle = 2 * .pi * (CGFloat(j) + 0.5) / CGFloat(d.uprights)
        trace(120, front, back) { project($0, angle) }
    }
    // The outer edge, where the surface turns away from us.
    for side: CGFloat in [-1, 1] {
        var drawing = false
        for k in 0...300 {
            let t = CGFloat(k) / 300
            let p = profile(t)
            let s = p.dr / p.dy * tan(tilt)
            guard abs(s) < 1 else { drawing = false; continue }
            let q = project(t, side > 0 ? asin(s) : .pi - asin(s)).0
            if drawing { front.addLine(to: q) } else { front.move(to: q) }
            drawing = true
        }
    }
    c.setLineJoin(.round)
    c.setLineCap(.round)
    if d.back {
        c.addPath(back)
        c.setStrokeColor(color(0x6d5a35))
        c.setLineWidth(d.width * 0.7)
        c.strokePath()
    }
    // Lit from above: gold, paler towards the lip.
    c.addPath(front)
    c.setLineWidth(d.width)
    c.replacePathWithStrokedPath()
    c.clip()
    c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [color(0xf9e2a6), color(0xecb939), color(0xc8932a)] as CFArray, locations: [0, 0.5, 1])!,
                         start: CGPoint(x: 512, y: 810), end: CGPoint(x: 512, y: 200), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    c.resetClip()
    c.restoreGState()

    // The rim, always whole and a little heavier: it is what makes the shape read as open.
    c.saveGState()
    let rim = CGMutablePath()
    trace(180, rim, rim) { project(1, 2 * .pi * $0) }
    c.addPath(rim)
    c.setStrokeColor(color(0xf9e2a6))
    c.setLineWidth(d.width * 1.25)
    c.strokePath()
    c.restoreGState()
    return c.makeImage()!
}

// Run from the project folder.
let assets = URL(fileURLWithPath: "assets")
let set = FileManager.default.temporaryDirectory.appendingPathComponent("lathe-\(ProcessInfo.processInfo.processIdentifier).iconset")
try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)

func save(_ pixels: Int, _ url: URL) throws {
    try NSBitmapImageRep(cgImage: draw(pixels)).representation(using: .png, properties: [:])!.write(to: url)
}
for points in [16, 32, 128, 256, 512] {
    try save(points, set.appendingPathComponent("icon_\(points)x\(points).png"))
    try save(2 * points, set.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
}
try save(512, assets.appendingPathComponent("icon.png"))

// Windows: PNG pictures behind a small directory, with the tile filling more of the square.
func little<T: FixedWidthInteger>(_ v: T) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0) } }
let sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256]
var directory = little(UInt16(0)) + little(UInt16(1)) + little(UInt16(sizes.count)), pictures = Data()
for s in sizes {
    let png = NSBitmapImageRep(cgImage: draw(s, margin: 24)).representation(using: .png, properties: [:])!
    directory += Data([UInt8(s % 256), UInt8(s % 256), 0, 0]) + little(UInt16(1)) + little(UInt16(32))
    directory += little(UInt32(png.count)) + little(UInt32(6 + 16 * sizes.count + pictures.count))
    pictures += png
}
try (directory + pictures).write(to: assets.appendingPathComponent("icon.ico"))

let tool = Process()
tool.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
tool.arguments = ["-c", "icns", set.path, "-o", assets.appendingPathComponent("icon.icns").path]
try tool.run()
tool.waitUntilExit()
print(tool.terminationStatus == 0 ? "assets/icon.icns, assets/icon.ico, assets/icon.png" : "iconutil failed", set.path)
exit(tool.terminationStatus)
