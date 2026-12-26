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

/// 一覧とトレースで印字する命令の記号（PP VI-6）。コードの順に10個ずつ並べる。
private let symbols = """
    0 1 2 3 4 5 6 7 8 9
    E' A B C D E A' B' C' D'
    CLR 21 INV LNX CE CLR 26 INV LOG CP
    TAN LRN X≷T X² √X 1/X PGM P/R SIN COS
    IND SST STO RCL SUM Yˣ INS CMS EXC PRD
    IXI BST EE ( ) ÷ DEL ENG FIX INT
    DEG GTO PG* EX* PD* × PAU EQ NOP OP
    RAD SBR ST* RC* SM* - LBL GE Σ+ x̄
    GRD RST HIR GO* OP* + STF IFF DMS π
    LST R/S RTN . +/- = WRT DSZ ADV PRT
    """.split(whereSeparator: \.isWhitespace).map(String.init)

/// 命令の記号を3桁の欄に置く。1文字の記号は中央に、ほかは左に寄せる。
func symbolField(_ code: Int) -> String {
    let s = symbols[code]
    return (s.count == 1 ? " " + s : s).padding(toLength: 3, withPad: " ", startingAt: 0)
}
