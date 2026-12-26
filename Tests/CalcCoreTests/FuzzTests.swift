@testable import CalcCore
import Foundation
import Testing

/// 種を決めれば同じ並びになる乱数
private struct Seeded: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// でたらめな操作をしても異常終了せず、メモリの形が崩れないこと
@Suite struct FuzzTests {
    @Test func randomKeys() {
        let seeds = Int(ProcessInfo.processInfo.environment["FUZZ"] ?? "") ?? 100
        let keys = Key.rows.joined().map { $0 }
        for seed in 0..<seeds {
            var random = Seeded(state: UInt64(seed))
            let model = Model.allCases.randomElement(using: &random)!
            let calc = Calculator(model: model, module: LibraryModule.all.randomElement(using: &random))
            if ProcessInfo.processInfo.environment["FUZZ"] != nil { FileHandle.standardError.write(Data("seed \(seed)\n".utf8)) }
            for _ in 0..<600 {
                switch Int.random(in: 0..<100, using: &random) {
                case 0:
                    // でたらめな内容のカード
                    var card = Card()
                    card.sides[0] = CardSide(bank: .random(in: 1...4, using: &random), partition: calc.partition, protected: false,
                                             steps: (0..<240).map { _ in .random(in: 0..<100, using: &random) })
                    #expect(card.isValid)
                    calc.press(keys[9])
                    card = calc.insert(card, side: 0)
                    #expect(card.isValid)
                case 1:
                    // 区分の変更
                    for label in ["CLR", "\(Int.random(in: 0...9, using: &random))", "2nd", "9", "1", "7"] {
                        calc.press(keys.first { $0.label == label }!)
                    }
                case 2 where !calc.waitingForCard:
                    // 領域の終わりの近くに書き込む
                    calc.stop()
                    calc.pc = max(calc.programSteps - Int.random(in: 1...3, using: &random), 0)
                    calc.program = 0
                    if !calc.learning { calc.press(keys.first { $0.label == "LRN" }!) }
                case 3:
                    // 深いかっこの中に負の数を置く
                    for label in ["CLR"] + [[String]](repeating: ["(", "7", "+/−", "+"], count: 7).joined() {
                        calc.press(keys.first { $0.label == label }!)
                    }
                default: calc.press(keys.randomElement(using: &random)!)
                }
                calc.run(limit: 300)
                calc.pauseRequested = false
                _ = calc.display
                #expect(calc.memory.count == model.registers * 8)
            }
        }
    }

    /// トレースしても計算の結果が変わらないこと
    @Test func traceKeepsResults() {
        let keys = Key.rows.joined().map { $0 }
        for seed in 0..<40 {
            var random = Seeded(state: UInt64(seed))
            let model = Model.allCases.randomElement(using: &random)!
            let module = LibraryModule.all.randomElement(using: &random)
            let plain = Calculator(model: model, module: module), traced = Calculator(model: model, module: module)
            traced.tracing = true
            for i in 0..<400 {
                let key = keys.randomElement(using: &random)!
                for c in [plain, traced] {
                    c.press(key)
                    c.run(limit: 300)
                    c.pauseRequested = false
                }
                func state(_ c: Calculator) -> String {
                    "\(key.label) \(c.display) \(c.x) \(c.t) \(c.hir) \(c.operators) \(c.error) \(c.inverse) \(c.flags) \(c.program) \(c.pc) \(c.entry != nil)"
                }
                guard state(plain) == state(traced), plain.memory == traced.memory else {
                    Issue.record("種 \(seed) の \(i) 番目: \(state(plain)) / \(state(traced))")
                    return
                }
            }
        }
    }
}
