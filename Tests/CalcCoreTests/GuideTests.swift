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

/// docs/03-ライブラリ.md の表が、ライブラリの内容と一致すること。違うときは正しい行が結果に出るので、それに直す。
@Test func libraryTableMatchesPrograms() throws {
    let page = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../docs/03-ライブラリ.md")
    let lines = Set(try String(contentsOf: page, encoding: .utf8).components(separatedBy: "\n"))
    for module in LibraryModule.all {
        for (i, program) in module.programs.enumerated() {
            func cell(_ labels: [String], _ suffix: String) -> String {
                zip(["A", "B", "C", "D", "E"], labels).filter { !$1.isEmpty }.map { "\($0)\(suffix): \($1)" }.joined(separator: "<br>")
            }
            let cells = [program.title, cell(program.labels, ""), cell(program.labels2, "'"), program.usage]
                .map { $0.replacingOccurrences(of: "|", with: "\\|") }
            let row = "| \(i < 9 ? "0" : "")\(i + 1) | \(cells.joined(separator: " | ")) | \(program.steps.count) |"
            #expect(lines.contains(row), "\(module.name)：\(row)")
        }
    }
}
