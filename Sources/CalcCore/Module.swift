/// ライブラリのプログラム1本。steps は本体と同じキーコードの列。
public struct LibraryProgram: Sendable {
    public let title: String
    /// ラベルカードの記入欄（A〜E、A'〜E'）
    public let labels: [String]
    public let labels2: [String]
    /// 使い方の要約
    public let usage: String
    public let steps: [UInt8]

    init(_ title: String, _ labels: [String] = [], _ labels2: [String] = [], usage: String, _ source: String) {
        func five(_ l: [String]) -> [String] { l + Array(repeating: "", count: 5 - l.count) }
        self.title = title
        self.labels = five(labels)
        self.labels2 = five(labels2)
        self.usage = usage
        steps = assemble(source)
    }
}

/// 差し替え式のライブラリモジュール。programs の先頭がプログラム番号 1。
public struct LibraryModule: Identifiable, Sendable {
    /// 01 の SBR 2nd R/S で表示される識別番号
    public let id: Int
    public let name: String
    public let programs: [LibraryProgram]
}
