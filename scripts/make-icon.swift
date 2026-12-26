// アプリのアイコンを描き、Resources/AppIcon.icns を作る。
// 使い方：swift scripts/make-icon.swift（リポジトリの直下で実行）
import AppKit

func color(_ r: Double, _ g: Double, _ b: Double) -> NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ radius: Double, _ fill: NSColor) {
    fill.setFill()
    NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: radius, yRadius: radius).fill()
}

/// 1024×1024 の座標で描く。原点は左下。
func draw() {
    box(100, 100, 824, 824, 185, color(0.72, 0.63, 0.48))
    box(262, 160, 500, 704, 60, color(0.20, 0.15, 0.13))
    box(302, 690, 420, 134, 26, color(0.13, 0.01, 0.01))

    // 7セグメントの「59.」
    let segments: [[Int]] = [[0, 2, 3, 5, 6], [0, 1, 2, 3, 5, 6]]
    color(1, 0.16, 0.1).setStroke()
    for (i, lit) in segments.enumerated() {
        let l = 545.0 + Double(i) * 78, r = l + 44, top = 802.0, mid = 757.0, bottom = 712.0
        let ends = [(l, top, r, top), (r, top, r, mid), (r, mid, r, bottom), (l, bottom, r, bottom),
                    (l, bottom, l, mid), (l, mid, l, top), (l, mid, r, mid)]
        for s in lit {
            let line = NSBezierPath()
            line.move(to: NSPoint(x: ends[s].0, y: ends[s].1))
            line.line(to: NSPoint(x: ends[s].2, y: ends[s].3))
            line.lineWidth = 13
            line.lineCapStyle = .round
            line.stroke()
        }
    }
    box(684, 704, 16, 16, 8, color(1, 0.16, 0.1))

    // 差しかけのカード
    box(700, 600, 150, 62, 8, color(0.95, 0.90, 0.79))
    box(700, 648, 150, 14, 4, color(0.85, 0.40, 0.16))
    box(302, 600, 420, 62, 12, color(0.95, 0.90, 0.79))

    let olive = color(0.42, 0.44, 0.27), cream = color(0.95, 0.90, 0.79), orange = color(0.85, 0.40, 0.16)
    for row in 0..<4 {
        for col in 0..<4 {
            let fill = row == 0 ? olive : col == 3 ? orange : cream
            box(302 + Double(col) * 109, 490 - Double(row) * 94, 93, 70, 16, fill)
        }
    }
}

let set = FileManager.default.temporaryDirectory.appending(path: "AppIcon-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let size = points * scale
        let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                                     samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                     bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
        NSGraphicsContext.current!.cgContext.scaleBy(x: Double(size) / 1024, y: Double(size) / 1024)
        draw()
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try image.representation(using: .png, properties: [:])!.write(to: set.appending(path: name))
    }
}
let tool = Process()
tool.executableURL = URL(filePath: "/usr/bin/iconutil")
tool.arguments = ["-c", "icns", set.path, "-o", "Resources/AppIcon.icns"]
try tool.run()
tool.waitUntilExit()
