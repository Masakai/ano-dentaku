import Foundation

/// 13桁の10進浮動小数点数。値は m × 10^(e - 12)。
/// 0 以外では |m| が 10^12 以上 10^13 未満になるよう正規化する。
public struct Num: Equatable, Sendable {
    public private(set) var m: Int64
    public private(set) var e: Int

    public static let zero = Num(rawM: 0, e: 0)
    public static let one = Num(1)
    public static let pi = Num(rawM: 3_141_592_653_590, e: 0)
    /// 上限を超えたときに点滅表示する値
    public static let overflow = Num(rawM: 9_999_999_900_000, e: 99)
    /// 下限を下回ったときに点滅表示する値
    public static let underflow = Num(rawM: 1_000_000_000_000, e: -99)

    static let low: Int128 = 1_000_000_000_000
    static let high: Int128 = 10_000_000_000_000

    private init(rawM: Int64, e: Int) {
        m = rawM
        self.e = e
    }

    /// 任意桁の整数 v × 10^unit を13桁に正規化する。はみ出した桁は切り捨てる。
    init(_ v: Int128, unit: Int) {
        guard v != 0 else { self = .zero; return }
        var a = v < 0 ? -v : v
        var u = unit
        while a >= Num.high { a /= 10; u += 1 }
        while a < Num.low { a *= 10; u -= 1 }
        m = Int64(v < 0 ? -a : a)
        e = u + 12
    }

    public init(_ i: Int) { self.init(Int128(i), unit: 0) }

    public init(_ d: Double) {
        guard d.isFinite, d != 0 else { self = .zero; return }
        let parts = String(format: "%.12e", d).split(separator: "e")
        self.init(Int128(parts[0].replacingOccurrences(of: ".", with: ""))!, unit: Int(parts[1])! - 12)
    }

    public var double: Double { m == 0 ? 0 : Double("\(m)e\(e - 12)")! }
    public var isZero: Bool { m == 0 }
    public var isNegative: Bool { m < 0 }
    /// 表示の8桁に丸めて 10^100 になる値も範囲外とする（上限は PP B-1）。
    public var inRange: Bool { m == 0 || (-99...98).contains(e) || e == 99 && abs(m) < 9_999_999_950_000 }
    public var magnitude: Num { m < 0 ? -self : self }

    public static prefix func - (a: Num) -> Num { Num(rawM: -a.m, e: a.e) }

    public static func + (a: Num, b: Num) -> Num {
        if a.isZero { return b }
        if b.isZero { return a }
        let (hi, lo) = a.e >= b.e ? (a, b) : (b, a)
        let shift = hi.e - lo.e
        if shift > 20 { return hi }
        var v = Int128(hi.m)
        for _ in 0..<shift { v *= 10 }
        return Num(v + Int128(lo.m), unit: lo.e - 12)
    }

    public static func - (a: Num, b: Num) -> Num { a + (-b) }

    public static func * (a: Num, b: Num) -> Num {
        Num(Int128(a.m) * Int128(b.m), unit: a.e + b.e - 24)
    }

    /// 除数が 0 でないことは呼び出し側で確かめる。
    public static func / (a: Num, b: Num) -> Num {
        Num(Int128(a.m) * 100_000_000_000_000 / Int128(b.m), unit: a.e - b.e - 14)
    }

    public static func < (a: Num, b: Num) -> Bool { (a - b).isNegative }

    /// 小数点以下を捨てた値
    public var integer: Num {
        if e < 0 { return .zero }
        if e >= 12 { return self }
        var p: Int64 = 1
        for _ in 0..<(12 - e) { p *= 10 }
        return Num(rawM: m / p * p, e: e).isZero ? .zero : Num(rawM: m / p * p, e: e)
    }

    public var fraction: Num { self - integer }

    /// 整数部。番地や個数として使う範囲だけを扱い、大きすぎる値は Int.max にする。
    public var int: Int {
        let i = integer
        if i.isZero { return 0 }
        if i.e > 15 { return i.isNegative ? -Int.max : Int.max }
        var v = Int(i.m)
        for _ in 0..<abs(i.e - 12) { v = i.e < 12 ? v / 10 : v * 10 }
        return v
    }

    /// 有効数字を digits 桁に四捨五入する。
    public func rounded(digits: Int) -> Num {
        guard digits < 13, !isZero else { return self }
        if digits < 0 { return .zero }
        var p: Int128 = 1
        for _ in 0..<(13 - digits) { p *= 10 }
        let a = Int128(m < 0 ? -m : m)
        let r = (a + p / 2) / p * p
        return Num(m < 0 ? -r : r, unit: e - 12)
    }

    /// 有効数字の並び（13文字）
    var digitString: String { String(m < 0 ? -m : m) }

    // MARK: メモリ上の表現（1ステップ＝10進2桁、1レジスタ＝8ステップ）

    /// 仮数13桁、指数2桁、符号1桁（2: 負の仮数、4: 負の指数）の順に並べる。
    var steps: [UInt8] {
        let sign = (m < 0 ? 2 : 0) + (e < 0 ? 4 : 0)
        var v = Int(abs(m)) * 1000 + abs(e) * 10 + sign
        var s = [UInt8](repeating: 0, count: 8)
        for i in s.indices.reversed() {
            s[i] = UInt8(v % 100)
            v /= 100
        }
        return s
    }

    init(steps: ArraySlice<UInt8>) {
        let v = steps.reduce(0) { $0 * 100 + Int($1) }
        let mant = Int128(v / 1000)
        let exp = v / 10 % 100
        let sign = v % 10
        self.init(sign & 2 != 0 ? -mant : mant, unit: (sign & 4 != 0 ? -exp : exp) - 12)
        // プログラムやカードの内容を数として読むと、表せない指数になりうる。
        if !inRange { self = e < 0 ? .zero : isNegative ? -.overflow : .overflow }
    }
}
