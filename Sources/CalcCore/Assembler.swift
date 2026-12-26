/// ライブラリ用の簡易アセンブラ。空白区切りの記号をキーコードに変換する。
///
/// - `r12 s12 a12 m12 x12 p12 d12`：RCL / STO / SUM / INV SUM / Exc / Prd / INV Prd。`r*12` のように `*` を付けると間接指定
/// - `l:A g:A c:A`：Lbl / GTO / SBR。`eq: ne: ge: lt:` は t レジスタとの比較分岐
/// - `dsz:0:A` `if:1:A` `ifn:1:A` `sf:1` `rf:1`：Dsz とフラグ
/// - `op:20` `pgm:05` `fix:2`：Op / Pgm / Fix
/// - `h:07 h:17 h:37`：保留演算レジスタ（HIR）への STO / RCL / SUM。`pgm*:00` は Pgm Ind
/// - 数字はそのまま桁ごとのキーになる
func assemble(_ source: String) -> [UInt8] {
    let tokens = source.split(whereSeparator: \.isWhitespace).map(String.init)
    assert(missingLabels(tokens).isEmpty, "飛び先のないラベル: \(missingLabels(tokens))")
    let labels = tokens.filter { $0.hasPrefix("l:") }
    assert(Set(labels).count == labels.count, "同じラベルが2つある: \(labels.sorted())")
    return tokens.flatMap(token)
}

/// 同じプログラム内に定義のない飛び先。書き間違いを開発中に見つけるために調べる。
private func missingLabels(_ tokens: [String]) -> [String] {
    let defined = Set(tokens.filter { $0.hasPrefix("l:") }.map { String($0.dropFirst(2)) })
    let branches: Set = ["g", "c", "eq", "ne", "ge", "lt", "dsz", "if", "ifn"]
    return zip([""] + tokens, tokens).compactMap { previous, token in
        if previous.hasPrefix("pgm") { return nil }
        let parts = token.split(separator: ":").map(String.init)
        let target = parts.count > 1 && branches.contains(parts[0]) ? parts.last! : token
        let isBranch = target != token || (token.first!.isUppercase)
        return isBranch && !defined.contains(target) ? token : nil
    }
}

private let plain: [String: [UInt8]] = [
    "+": [85], "-": [75], "*": [65], "/": [55], "=": [95], "(": [53], ")": [54], "^": [45], "root": [22, 45],
    "neg": [94], "sin": [38], "cos": [39], "tan": [30], "asin": [22, 38], "acos": [22, 39], "atan": [22, 30],
    "ln": [23], "exp": [22, 23], "log": [28], "p10": [22, 28], "sq": [33], "sqrt": [34], "1/x": [35],
    "int": [59], "frac": [22, 59], "abs": [50], "pi": [89], "xt": [32], "ee": [52], "iee": [22, 52],
    "clr": [25], "ce": [24], "cms": [47], "cp": [29], "dms": [88], "idms": [22, 88], "pr": [37], "rp": [22, 37],
    "deg": [60], "rad": [70], "grd": [80], "stat+": [78], "mean": [79], "sdev": [22, 79], "prt": [99],
    "adv": [98], "pause": [66], "rs": [91], "rtn": [92], "rst": [81], "ufix": [22, 58], "nop": [68], ".": [93],
    // 利用者定義キーの呼び出し
    "A": [11], "B": [12], "C": [13], "D": [14], "E": [15],
    "A'": [16], "B'": [17], "C'": [18], "D'": [19], "E'": [10],
]

/// ラベルに使うキーの名前
private let labelCodes: [String: UInt8] = {
    var t: [String: UInt8] = [:]
    for (name, codes) in plain where codes.count == 1 { t[name] = codes[0] }
    for (name, code) in ["STO": 42, "RCL": 43, "SUM": 44, "Exc": 48, "Prd": 49, "Fix": 58, "Eng": 57,
                         "GTO": 61, "SBR": 71, "Op": 69, "Pgm": 36, "Write": 96, "List": 90, "Dsz": 97,
                         "stflg": 86, "ifflg": 87, "x=t": 67, "x>=t": 77, "CLR": 25, "CE": 24] as [String: UInt8] {
        t[name] = code
    }
    return t
}()

private let memoryCodes: [Character: ([UInt8], [UInt8])] = [
    "r": ([43], [73]), "s": ([42], [72]), "a": ([44], [74]), "m": ([22, 44], [22, 74]),
    "x": ([48], [63]), "p": ([49], [64]), "d": ([22, 49], [22, 64]),
]

private func token(_ t: String) -> [UInt8] {
    if let codes = plain[t] { return codes }
    if t.allSatisfy({ $0.isNumber || $0 == "." }) {
        return t.map { $0 == "." ? 93 : UInt8(String($0))! }
    }
    let parts = t.split(separator: ":").map(String.init)
    if parts.count == 1, let (direct, indirect) = memoryCodes[t.first!] {
        let isIndirect = t.dropFirst().first == "*"
        if let reg = UInt8(t.dropFirst(isIndirect ? 2 : 1)) { return (isIndirect ? indirect : direct) + [reg] }
    }
    func label(_ i: Int) -> UInt8 {
        guard let c = labelCodes[parts[i]] else { fatalError("未定義のラベル: \(t)") }
        return c
    }
    func n(_ i: Int) -> UInt8 { UInt8(parts[i])! }
    guard parts.count > 1 else { fatalError("不明な記号: \(t)") }
    switch parts[0] {
    case "l": return [76, label(1)]
    case "g": return [61, label(1)]
    case "c": return [71, label(1)]
    case "eq": return [67, label(1)]
    case "ne": return [22, 67, label(1)]
    case "ge": return [77, label(1)]
    case "lt": return [22, 77, label(1)]
    case "dsz": return [97, n(1), label(2)]
    case "if": return [87, n(1), label(2)]
    case "ifn": return [22, 87, n(1), label(2)]
    case "sf": return [86, n(1)]
    case "rf": return [22, 86, n(1)]
    case "op": return [69, n(1)]
    case "h": return [82, n(1)]
    case "pgm*": return [62, n(1)]
    case "pgm": return [36, n(1)]
    case "fix": return [58, n(1)]
    default: fatalError("不明な記号: \(t)")
    }
}
