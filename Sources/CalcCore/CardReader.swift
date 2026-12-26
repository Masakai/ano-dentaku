import Foundation

extension Calculator {
    /// カードの片面をスロットに通す。書き込んだ場合は内容の変わったカードを返す。
    /// 読み書きの可否は表示中の数で決まる（docs/01-仕様.md「磁気カード」）。
    public func insert(_ card: Card, side: Int) -> Card {
        guard mode == .ready || waitingForCard, model.hasCardReader else { return card }
        let writing = waitingToWrite
        finishEntry()
        var result = card
        if error || !(format.fix ?? 0 == 0) {
            reject(lowDigits)
        } else if writing {
            write(&result, side)
        } else {
            read(card.sides[side])
        }
        if case .waitingForCard(_, resumes: true) = mode { mode = .running } else { mode = .ready }
        return result
    }

    /// 整数部の下2桁。大きすぎて Int に収まらない値では 0 になる。
    private var lowDigits: Int { abs(x.int) == .max ? 0 : x.int % 100 }

    private func reject(_ n: Int) {
        x = Num(n)
        error = true
    }

    private func bankRange(_ bank: Int) -> Range<Int> { (bank - 1) * 240..<bank * 240 }

    private func write(_ card: inout Card, _ side: Int) {
        let n = x.int
        guard (1...4).contains(abs(n)) else { reject(lowDigits); return }
        let range = bankRange(abs(n))
        let programOnly = range.upperBound <= programSteps
        if protected && programOnly { reject(n); return }
        // データを含むバンクは保護できない。
        card.sides[side] = CardSide(bank: abs(n), partition: partition, protected: n < 0 && programOnly,
                                    steps: Array(memory[range]))
        x = Num(n)
    }

    private func read(_ side: CardSide?) {
        let n = x.int
        guard (0...4).contains(abs(n)) else { reject(lowDigits); return }
        // 何も記録されていない面は読み取りエラー（0 の点滅）になる。
        guard let side else { reject(0); return }
        let forced = n < 0 && !side.protected
        let matches = (n == 0 || abs(n) == side.bank) && side.partition == partition
        guard forced || matches else { reject(side.bank); return }
        memory.replaceSubrange(bankRange(forced ? abs(n) : side.bank), with: side.steps)
        if side.protected { protected = true }
        x = Num(side.protected ? -side.bank : side.bank)
    }
}
