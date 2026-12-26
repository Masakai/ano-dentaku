import Foundation

/// 磁気カードの片面。30レジスタ＝240ステップの1バンクを記録する。
public struct CardSide: Codable, Equatable, Sendable {
    public var bank: Int
    /// 記録時の区分（データレジスタの組数）
    public var partition: Int
    public var protected: Bool
    public var steps: [UInt8]

    public init(bank: Int, partition: Int, protected: Bool, steps: [UInt8]) {
        self.bank = bank
        self.partition = partition
        self.protected = protected
        self.steps = steps
    }
}

public struct Card: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var title: String
    /// A〜E と A'〜E' の記入欄
    public var labels: [String]
    public var labels2: [String]
    public var note: String
    public var sides: [CardSide?] = [nil, nil]

    public init(title: String = "", labels: [String] = Array(repeating: "", count: 5),
                labels2: [String] = Array(repeating: "", count: 5), note: String = "") {
        self.title = title
        self.labels = labels
        self.labels2 = labels2
        self.note = note
    }

    public var isBlank: Bool { sides[0] == nil && sides[1] == nil }
}
