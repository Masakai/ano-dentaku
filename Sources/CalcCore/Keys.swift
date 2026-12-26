/// 本体のキー1個。code は第1機能、code2 は 2nd を押した後の機能のキーコード。
public struct Key: Hashable, Sendable {
    public let row: Int
    public let col: Int
    public let label: String
    public let label2: String

    public var code: Int {
        if let d = Int(label) { return d }
        return row * 10 + col
    }

    /// 2nd 側は列番号に5を足す。右端の列は桁上がりせず 0 になる。
    public var code2: Int { row * 10 + (col + 5) % 10 }

    /// 9行5列のキー配列
    public static let rows: [[Key]] = {
        let labels: [[(String, String)]] = [
            [("A", "A'"), ("B", "B'"), ("C", "C'"), ("D", "D'"), ("E", "E'")],
            [("2nd", ""), ("INV", ""), ("lnx", "log"), ("CE", "CP"), ("CLR", "")],
            [("LRN", "Pgm"), ("x⇄t", "P→R"), ("x²", "sin"), ("√x", "cos"), ("1/x", "tan")],
            [("SST", "Ins"), ("STO", "CMs"), ("RCL", "Exc"), ("SUM", "Prd"), ("yˣ", "Ind")],
            [("BST", "Del"), ("EE", "Eng"), ("(", "Fix"), (")", "Int"), ("÷", "|x|")],
            [("GTO", "Pause"), ("7", "x=t"), ("8", "Nop"), ("9", "Op"), ("×", "Deg")],
            [("SBR", "Lbl"), ("4", "x≥t"), ("5", "Σ+"), ("6", "x̄"), ("−", "Rad")],
            [("RST", "St flg"), ("1", "If flg"), ("2", "D.MS"), ("3", "π"), ("+", "Grad")],
            [("R/S", "Write"), ("0", "Dsz"), (".", "Adv"), ("+/−", "Prt"), ("=", "List")],
        ]
        return labels.enumerated().map { r, row in
            row.enumerated().map { c, l in Key(row: r + 1, col: c + 1, label: l.0, label2: l.1) }
        }
    }()
}

/// プログラムリストに印字する略号
public func mnemonic(_ code: Int) -> String {
    if code < 10 { return "\(code)" }
    let merged = [27: "INV", 62: "PG*", 63: "EX*", 64: "PD*", 72: "ST*", 73: "RC*", 74: "SM*",
                  82: "HIR", 83: "GO*", 84: "OP*", 92: "RTN", 20: "CLR"]
    if let s = merged[code] { return s }
    for key in Key.rows.joined() {
        if key.code == code { return key.label }
        if key.code2 == code, !key.label2.isEmpty { return key.label2 }
    }
    return "\(code)"
}
