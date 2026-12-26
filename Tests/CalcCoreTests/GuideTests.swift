@testable import CalcCore
import Foundation
import Testing

/// レビューガイドに載せた「押すキーと正しい表示」が、実際の動きと合っていること
@Suite struct GuideTests {
    static let examples: [(String, String)] = {
        let page = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../docs/06-レビューガイド.html")
        let html = (try? String(contentsOf: page, encoding: .utf8)) ?? ""
        return html.matches(of: /data-keys="([^"]+)" data-shows="([^"]+)"/).map { (String($0.1), String($0.2)) }
    }()

    @Test func examplesExist() { #expect(Self.examples.count > 20) }

    @Test(arguments: examples) func example(_ keys: String, _ shows: String) {
        let calc = Calculator(module: .master)
        for name in keys.split(separator: " ") {
            // ページに書いたとおりに押す。2nd の後の名前は、キーの上側の文字を指す。
            let key = Key.rows.joined().first { (calc.second ? $0.label2 : $0.label) == name }
                ?? Key.rows.joined().first { $0.label == name }
            calc.press(key!)
            calc.run(limit: 10_000)
        }
        #expect(calc.shownText == shows)
    }
}
