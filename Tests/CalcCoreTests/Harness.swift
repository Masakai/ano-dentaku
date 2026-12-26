@testable import CalcCore

/// キーの名前の並びを押す。数字はまとめて書ける。2nd 側の機能は名前だけで 2nd も押す。
extension Calculator {
    @discardableResult
    func keys(_ s: String) -> String {
        for word in s.split(separator: " ").map(String.init) {
            if word.allSatisfy({ $0.isNumber || $0 == "." }) {
                word.forEach { tap(String($0)) }
            } else {
                tap(Self.alias[word] ?? word)
            }
            run(limit: 2_000_000)
            // Pause は無視して続ける。
            while pauseRequested { pauseRequested = false; run(limit: 2_000_000) }
        }
        return shownText
    }

    /// 点滅中は末尾に ! を付ける。
    var shownText: String { display + (flashing ? "!" : "") }

    static let alias = ["*": "×", "/": "÷", "-": "−", "neg": "+/−", "sq": "x²", "sqrt": "√x", "xt": "x⇄t",
                        "ln": "lnx", "^": "yˣ", "rs": "R/S", "pi": "π", "PR": "P→R", "mean": "x̄", "S+": "Σ+",
                        "x>=t": "x≥t", "stflg": "St flg", "ifflg": "If flg", "DMS": "D.MS", "abs": "|x|", "Fx": "Fix"]

    private func tap(_ name: String) {
        for key in Key.rows.joined() {
            if key.label == name { press(key); return }
            if key.label2 == name {
                press(Key.rows[1][0])
                press(key)
                return
            }
        }
        fatalError("キーがありません: \(name)")
    }
}
