import Foundation

/// 表示形式。Fix・EE・Eng の組み合わせで決まる。
public struct DisplayFormat: Codable, Equatable, Sendable {
    /// 小数点以下の桁数。nil は浮動小数点表示。
    public var fix: Int?
    public var sci = false
    public var eng = false

    public init() {}

    /// 表示用の文字列。指数表示では末尾3文字が指数部（符号または空白と2桁）になる。
    public func string(_ x: Num) -> String {
        if sci || eng || needsExponent(x) { return exponentString(x) }
        // 整数部の桁数。1未満は小数10桁まで使える。
        let intDigits = max(x.e + 1, 0)
        let places = min(fix ?? 10, 10 - (x.isZero ? 1 : intDigits))
        let r = x.rounded(digits: x.e + 1 + places)
        if r.e >= 10 { return exponentString(x) }
        // 丸めで整数部の桁が増えたら、小数を減らして10桁に収める。
        return fixed(r, places: min(places, 10 - max(r.e + 1, 0)), keepZeros: fix != nil)
    }

    /// 表示されている値。EE や D.MS は、この丸めた値を使う。
    public func shown(_ x: Num) -> Num {
        if sci || eng || needsExponent(x) {
            let shift = eng ? ((x.e % 3) + 3) % 3 : 0
            return x.rounded(digits: min((fix ?? 7) + 1 + shift, 8))
        }
        let places = min(fix ?? 10, 10 - (x.isZero ? 1 : max(x.e + 1, 0)))
        return x.rounded(digits: x.e + 1 + places)
    }

    private func needsExponent(_ x: Num) -> Bool {
        if x.isZero { return false }
        return x.e >= 10 || x.magnitude < Num(5) * Num(1e-11)
    }

    private func exponentString(_ x: Num) -> String {
        var r = shown(x)
        var shift = eng ? ((r.e % 3) + 3) % 3 : 0
        // 丸めで桁が上がり、Eng の区切りが変わる場合に合わせる。
        if eng, !r.isZero {
            shift = ((r.e % 3) + 3) % 3
        }
        let exp = r.isZero ? 0 : r.e - shift
        if !r.isZero { r = r * Num(Int128(1), unit: -exp) }
        let mant = fixed(r, places: min(fix ?? 7, 7 - shift), keepZeros: fix != nil)
        return mant + exponentField(exp)
    }

    /// 数値を小数 places 桁の文字列にする。先頭の 0 は表示桁が余るときだけ付く。
    private func fixed(_ x: Num, places: Int, keepZeros: Bool) -> String {
        let digits = x.isZero ? "" : x.digitString
        var intPart = ""
        var frac = ""
        if x.e >= 0 {
            intPart = String(digits.prefix(x.e + 1))
            frac = String(digits.dropFirst(x.e + 1))
        } else {
            frac = String(repeating: "0", count: -x.e - 1) + digits
        }
        frac = String(frac.prefix(places))
        if keepZeros {
            frac += String(repeating: "0", count: places - frac.count)
        } else {
            while frac.last == "0" { frac.removeLast() }
        }
        if intPart.isEmpty, frac.count < 10 { intPart = "0" }
        return (x.isNegative ? "-" : "") + intPart + "." + frac
    }
}

/// LED の文字列を、ほかのアプリに貼り付けられる数の表記にする。例：「9.64 04」は 9.64e04
public func plainNumber(_ display: String) -> String {
    func trimmed(_ s: Substring) -> String { String(s.hasSuffix(".") ? s.dropLast() : s) }
    let tail = display.suffix(3)
    guard display.count > 3, let sign = tail.first, sign == " " || sign == "-" else { return trimmed(display[...]) }
    return trimmed(display.dropLast(3)) + "e" + (sign == "-" ? "-" : "") + tail.dropFirst()
}

/// 指数部3文字
func exponentField(_ e: Int) -> String {
    (e < 0 ? "-" : " ") + String(format: "%02d", abs(e))
}
