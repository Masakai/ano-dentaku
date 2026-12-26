import SwiftUI

/// 赤い7セグメント表示。12桁の右詰めで、小数点は直前の桁に付く。
struct LEDView: View {
    let text: String
    let flashing: Bool

    /// 上、右上、右下、下、左下、左上、中央の順
    private static let segments: [Character: [Int]] = [
        "0": [0, 1, 2, 3, 4, 5], "1": [1, 2], "2": [0, 1, 3, 4, 6], "3": [0, 1, 2, 3, 6], "4": [1, 2, 5, 6],
        "5": [0, 2, 3, 5, 6], "6": [0, 2, 3, 4, 5, 6], "7": [0, 1, 2], "8": [0, 1, 2, 3, 4, 5, 6],
        "9": [0, 1, 2, 3, 5, 6], "-": [6], "[": [0, 3, 4, 5],
    ]

    private var cells: [(character: Character, dot: Bool)] {
        var cells: [(Character, Bool)] = []
        for c in text {
            if c == ".", !cells.isEmpty { cells[cells.count - 1].1 = true } else { cells.append((c, c == ".")) }
        }
        let padding = Array(repeating: (Character(" "), false), count: max(0, 12 - cells.count))
        // 実行中の印は左端に出る。
        return text == "[" ? cells + padding : padding + cells
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.25, paused: !flashing)) { context in
            let dark = flashing && Int(context.date.timeIntervalSinceReferenceDate * 4) % 2 == 0
            Canvas { g, size in
                guard !dark else { return }
                let w = size.width / 12
                g.addFilter(.shadow(color: .red.opacity(0.9), radius: 3))
                g.transform = CGAffineTransform(a: 1, b: 0, c: -0.1, d: 1, tx: size.height * 0.05, ty: 0)
                for (i, cell) in cells.enumerated() {
                    let r = CGRect(x: CGFloat(i) * w + w * 0.2, y: 4, width: w * 0.52, height: size.height - 8)
                    var path = Path()
                    for s in Self.segments[cell.character] ?? [] { Self.add(s, in: r, to: &path) }
                    let ink = Color(red: 1, green: 0.16, blue: 0.1).opacity(text == "[" ? 0.45 : 1)
                    g.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                    if cell.dot {
                        g.fill(Path(ellipseIn: CGRect(x: r.maxX + 2.5, y: r.maxY - 2.5, width: 3.6, height: 3.6)), with: .color(ink))
                    }
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("表示")
        .accessibilityValue(text + (flashing ? " 点滅" : ""))
        .accessibilityIdentifier("display")
    }

    private static func add(_ s: Int, in r: CGRect, to p: inout Path) {
        let gap = 1.8
        let y = [r.minY, r.midY, r.maxY]
        func horizontal(_ y: CGFloat) {
            p.move(to: CGPoint(x: r.minX + gap, y: y))
            p.addLine(to: CGPoint(x: r.maxX - gap, y: y))
        }
        func vertical(_ x: CGFloat, _ top: Int) {
            p.move(to: CGPoint(x: x, y: y[top] + gap))
            p.addLine(to: CGPoint(x: x, y: y[top + 1] - gap))
        }
        switch s {
        case 0: horizontal(y[0])
        case 1: vertical(r.maxX, 0)
        case 2: vertical(r.maxX, 1)
        case 3: horizontal(y[2])
        case 4: vertical(r.minX, 1)
        case 5: vertical(r.minX, 0)
        default: horizontal(y[1])
        }
    }
}
