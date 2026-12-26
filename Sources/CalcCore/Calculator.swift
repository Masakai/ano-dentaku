import Foundation

public enum Model: String, Codable, CaseIterable, Sendable {
    case m59, m58C

    var registers: Int { self == .m59 ? 120 : 60 }
    /// データレジスタの組数（10個単位）の初期値と上限
    var defaultPartition: Int { self == .m59 ? 6 : 3 }
    var maxPartition: Int { self == .m59 ? 10 : 6 }
    public var hasCardReader: Bool { self == .m59 }
}

public enum AngleMode: String, Codable, Sendable { case deg, rad, grad }

/// 電源を切っても残る内容（58C の定電圧メモリ）
public struct ConstantMemory: Codable, Sendable {
    var steps: [UInt8]
    var partition: Int
    var fix: Int?

    public func isValid(for model: Model) -> Bool {
        steps.count == model.registers * 8 && steps.allSatisfy { $0 < 100 }
            && (0...model.maxPartition).contains(partition) && (0...8).contains(fix ?? 0)
    }
}

/// 計算機本体。キー入力、表示、プログラム実行、カードの読み書きを扱う。
public final class Calculator {
    /// 数値の置数中の状態
    struct Entry {
        var mantissa = ""
        var negative = false
        var exponent = ""
        var exponentNegative = false
        var hasExponent = false
        var editingExponent = false
        /// 計算結果に EE を押して指数を打ち直すときの元の値
        var result: Num?

        var value: Num {
            let exp = (Int(exponent) ?? 0) * (exponentNegative ? -1 : 1)
            if let result {
                return result.isZero ? .zero : Num(Int128(result.m) * (negative ? -1 : 1), unit: exp - 12)
            }
            let places = mantissa.split(separator: ".", omittingEmptySubsequences: false).dropFirst().first?.count ?? 0
            let v = Int128(mantissa.replacingOccurrences(of: ".", with: "")) ?? 0
            return Num(negative ? -v : v, unit: exp - places)
        }

        var digitCount: Int {
            mantissa.filter(\.isNumber).count - (mantissa.hasPrefix("0.") ? 1 : 0)
        }
    }

    /// 命令に続けて入力するもの
    enum Operand { case register, registerOnly, digit, address, label }

    enum Address { case absolute(Int), label(Int), none }

    struct Position: Equatable { var program: Int; var step: Int }

    /// 計算機の状態。1つの値で持ち、実行中かつ書き込み中のような重なりが起きないようにする。
    enum Mode: Equatable {
        case off
        /// キー入力を待つ
        case ready
        /// LRN でプログラムを書き込む
        case learning
        case running
        /// カードが差し込まれるのを待つ。resumes なら、差し込んだ後にプログラムを続ける。
        case waitingForCard(writing: Bool, resumes: Bool)
    }

    public private(set) var model: Model
    public private(set) var module: LibraryModule?
    var mode = Mode.ready

    // 計算
    var x = Num.zero
    public internal(set) var t = Num.zero
    var entry: Entry?
    var hir = [Num](repeating: .zero, count: 8)
    var operators: [Int] = []
    var parens: [Int] = []
    /// 直前が演算子、または「(」だったか
    var afterOperator = false
    var afterParen = false
    public internal(set) var error = false
    public internal(set) var format = DisplayFormat()
    public internal(set) var angle = AngleMode.deg

    // キー入力
    public private(set) var second = false
    public internal(set) var inverse = false
    var operands: [Operand] = []
    var digits = ""
    var codes: [Int] = []
    var immediate: [Int]?

    // メモリとプログラム
    var memory: [UInt8]
    public internal(set) var partition: Int
    public internal(set) var flags = [Bool](repeating: false, count: 10)
    public internal(set) var protected = false
    public internal(set) var program = 0
    public internal(set) var pc = 0
    var calls: [Position] = []
    var pendingProgram: Int?
    /// 手操作でライブラリに移ったときの、本体の番地と戻り番地。R/S 2回で続きに戻る（PP V-43）。
    var suspended: (step: Int, calls: [Position])?
    /// 手操作で呼んだライブラリの処理が終わったか
    var segmentDone = false
    /// Pause 命令で表示を見せる要求。画面側が読んで false に戻す。
    public var pauseRequested = false

    // 周辺機器
    public var printerAttached = true
    /// プリンターの TRACE スイッチ
    public var tracing = false
    public internal(set) var tape: [String] = []

    public init(model: Model = .m59, module: LibraryModule? = nil) {
        self.model = model
        self.module = module
        partition = model.defaultPartition
        memory = [UInt8](repeating: 0, count: model.registers * 8)
    }

    // MARK: 状態の参照

    public var registerCount: Int { partition * 10 }
    public var programSteps: Int { memory.count - partition * 80 }
    public var isOn: Bool { mode != .off }
    public var learning: Bool { mode == .learning }
    public var running: Bool { mode == .running }
    public var waitingForCard: Bool { if case .waitingForCard = mode { true } else { false } }
    public var waitingToWrite: Bool { if case .waitingForCard(writing: true, _) = mode { true } else { false } }
    public var value: Double { x.double }

    /// LED に出す文字列。実行中とカード待ちは空白で、実行中だけ左端に "[" が薄く灯る。Pause の間は表示レジスタを見せる。
    public var display: String {
        guard isOn else { return "" }
        if learning { return String(format: "%03d %02d", pc, Int(memory[pc])) }
        if running && !pauseRequested { return "[" }
        if waitingForCard { return "" }
        if let entry, entry.result == nil {
            // 桁を使い切ったら、小数点の前の 0 は出さない（PP V-2）。
            let full = entry.digitCount == (entry.hasExponent ? 8 : 10) && entry.mantissa.hasPrefix("0.")
            let mant = (entry.negative ? "-" : "") + (entry.mantissa.isEmpty ? "0" : String(entry.mantissa.dropFirst(full ? 1 : 0)))
            guard entry.hasExponent else { return mant }
            return mant + (entry.exponentNegative ? "-" : " ") + String(format: "%02d", Int(entry.exponent) ?? 0)
        }
        return format.string(x)
    }

    public var flashing: Bool { isOn && error && !running && !learning && !waitingForCard }

    public func step(at i: Int) -> Int { Int(memory[i]) }

    /// データレジスタの内容。00 はメモリの末尾にある。
    public func register(_ n: Int) -> Double { readRegister(n).double }

    func readRegister(_ n: Int) -> Num {
        let start = memory.count - (n + 1) * 8
        return Num(steps: memory[start..<(start + 8)])
    }

    func writeRegister(_ n: Int, _ v: Num) {
        let start = memory.count - (n + 1) * 8
        memory.replaceSubrange(start..<(start + 8), with: v.steps)
    }

    // MARK: 電源と構成

    public func powerOff() {
        mode = .off
    }

    /// 電源を入れる。59 は全消去、58C はメモリ・区分・Fix を保つ。
    public func powerOn() {
        let kept = constantMemory
        reset()
        if model == .m58C { restore(kept) }
        mode = .ready
    }

    private func reset() {
        let fresh = Calculator(model: model, module: module)
        x = .zero; t = .zero; entry = nil
        hir = fresh.hir; operators = []; parens = []; afterOperator = false; afterParen = false
        error = false; format = fresh.format; angle = .deg
        second = false; inverse = false; operands = []; digits = ""; codes = []; immediate = nil
        memory = fresh.memory; partition = fresh.partition; flags = fresh.flags; protected = false
        program = 0; pc = 0; calls = []; pendingProgram = nil; suspended = nil; segmentDone = false
    }

    public var constantMemory: ConstantMemory {
        ConstantMemory(steps: memory, partition: partition, fix: format.fix)
    }

    public func restore(_ c: ConstantMemory) {
        // 保存ファイルが書き換えられていても、範囲外の値は受け取らない。
        guard c.isValid(for: model) else { return }
        memory = c.steps
        partition = c.partition
        format.fix = c.fix
    }

    public func changeModel(_ m: Model) {
        model = m
        reset()
        if isOn { mode = .ready }
    }

    /// モジュールは実機と同じく電源を切ってから差し替えるため、実行状態も初期化する。
    public func insertModule(_ m: LibraryModule?) {
        powerOff()
        module = m
        powerOn()
    }

    public func clearTape() { tape = [] }

    /// プリンターの ADV ボタン。本体の状態に関係なく紙を1行送る。
    public func advancePaper() { printLine("") }

    // MARK: キー入力

    public func press(_ key: Key) {
        guard isOn else { return }
        if running {
            if key.code == 91 || key.code == 81 { stop() }
            if key.code == 81 { resetPointer() }
            return
        }
        if waitingForCard {
            if key.code == 91 { mode = .ready }
            return
        }
        if key.label == "2nd" { second.toggle(); return }
        // INV は 2nd の前後どちらで押してもよい。
        if key.label == "INV" {
            if learning || !operands.isEmpty { handle(learning && second ? 27 : 22); second = false } else { inverse.toggle() }
            return
        }
        // 書き込み中の 2nd CLR は、CLR と別のコード 20 になる（PP V-49）。
        let code = second && (!key.label2.isEmpty || learning) ? key.code2 : key.code
        second = false
        handle(code)
    }

    /// 命令に続くオペランドの並び
    private func operandList(_ code: Int) -> [Operand] {
        switch code {
        case 42, 43, 44, 48, 49, 36, 69: [.register]
        case 82: [.registerOnly]
        case 61, 71, 67, 77: [.address]
        case 97, 87: [.digit, .address]
        case 86: [.digit]
        case 58: inverse ? [] : [.digit]
        case 76: [.label]
        default: []
        }
    }

    private static let merged = [42: 72, 43: 73, 44: 74, 48: 63, 49: 64, 36: 62, 69: 84, 61: 83]
    /// 編集用のキーと Ind はラベルにできない。
    private static let notLabel: Set<Int> = [31, 41, 46, 51, 56, 40]

    private func handle(_ code: Int) {
        if !operands.isEmpty { feed(code); return }
        if learning { learn(code) } else { keyboard(code) }
    }

    private func emit(_ code: Int) {
        guard learning else { codes.append(code); return }
        memory[pc] = UInt8(code)
        pc += 1
        // 最後の番地まで埋まると自動で計算モードに戻る。
        if pc >= programSteps { mode = .ready; pc = 0; operands = []; digits = "" }
    }

    private func replaceLast(_ code: Int) {
        if learning { memory[pc - 1] = UInt8(code) } else { codes[codes.count - 1] = code }
    }

    private func finishOperand() {
        digits = ""
        if !operands.isEmpty { operands.removeFirst() }
        if operands.isEmpty, !codes.isEmpty { perform() }
    }

    private func feed(_ code: Int) {
        let isDigit = code < 10
        let wasLearning = learning
        switch operands[0] {
        case .register, .registerOnly:
            if isDigit {
                digits += "\(code)"
                if digits.count == 2 { emit(Int(digits)!); finishOperand() }
                return
            }
            if code == 40, digits.isEmpty, operands[0] == .register {
                let last = learning ? Int(memory[pc - 1]) : codes[codes.count - 1]
                replaceLast(Self.merged[last]!)
                operands[0] = .registerOnly
                return
            }
        case .digit:
            if isDigit { emit(code); finishOperand(); return }
            if code == 40 {
                emit(40)
                if !operands.isEmpty { operands[0] = .registerOnly }
                return
            }
        case .address:
            if isDigit {
                digits += "\(code)"
                if digits.count == 3 { emitAddress() }
                return
            }
            if digits.isEmpty {
                if code == 40 {
                    let last = learning ? Int(memory[pc - 1]) : codes[codes.count - 1]
                    if last == 61 { replaceLast(83) } else { emit(40) }
                    if !operands.isEmpty { operands[0] = .registerOnly }
                    return
                }
                if !Self.notLabel.contains(code) { emit(code); finishOperand(); return }
            }
        case .label:
            if !isDigit, !Self.notLabel.contains(code) { emit(code); finishOperand(); return }
        }
        // 数字以外のキーで短縮アドレスが確定する。番地が無ければ入力を取り消して点滅させる。
        if digits.isEmpty {
            operands = []
            codes = []
            inverse = false
            if !learning { error = true }
        } else if operands[0] == .address {
            emitAddress()
        } else {
            emit(Int(digits)!)
            finishOperand()
        }
        // SBR の短縮アドレスでプログラムが動き出したら、確定に使ったキーは実行中の打鍵として捨てる。
        // 書き込みで領域が埋まって計算モードに戻ったときも、手操作の命令としては扱わない。
        if running || wasLearning && !learning { return }
        if code == 22, !learning, operands.isEmpty { inverse.toggle() } else { handle(code) }
    }

    private func emitAddress() {
        let n = Int(digits)!
        emit(n / 100)
        // 領域が埋まったら、入りきらない下2桁は捨てる。
        if operands.isEmpty { return }
        emit(n % 100)
        finishOperand()
    }

    // MARK: ラーンモード

    private func learn(_ code: Int) {
        switch code {
        case 31: mode = .ready
        case 41: pc = min(pc + 1, programSteps - 1)
        case 51: pc = max(pc - 1, 0)
        case 46:
            // プログラムの最後のステップを捨ててから挿入し、データレジスタを動かさない。
            memory.remove(at: programSteps - 1)
            memory.insert(0, at: pc)
        case 56:
            memory.insert(0, at: programSteps)
            memory.remove(at: pc)
        case 71 where pc > 0 && inverse:
            // INV SBR は1ステップにまとまる。
            replaceLast(92)
        default:
            operands = operandList(code)
            emit(code)
        }
        // 最後の番地に書いた INV は、計算モードには持ち越さない。
        inverse = learning && (code == 22 || code == 27)
    }

    // MARK: 計算モードのキー

    private func keyboard(_ code: Int) {
        if tracesNow, [29, 81, 91].contains(code) { traceLine(code, value: nil) }
        switch code {
        case 31:
            if program != 0 { resetPointer(clearFlags: false) }
            guard !protected, programSteps > 0 else { error = true; return }
            finishEntry()
            pc = min(pc, programSteps - 1)
            mode = .learning
            inverse = false
        case 41:
            // 実機と違い、オペランドを含めた1命令を1回で実行する。
            guard !protected, program == 0 else { return }
            mode = .running
            step()
            stop()
            pauseRequested = false
            // カード待ちに入っても、差し込んだ後に続きを実行しない。
            if waitingForCard { mode = .waitingForCard(writing: waitingToWrite, resumes: false) }
        // 逆の働きを持たないキーの前の INV は無視する（PP V-4）。
        case 51, 46, 56, 40, 66: inverse = false
        case 91:
            finishEntry()
            if segmentDone, let main = suspended {
                resetPointer(clearFlags: false)
                pc = main.step
                calls = main.calls
                inverse = false
                return
            }
            // プログラムが INV の直後で止まっていたときは、続きのために残す。
            if pc == 0 || codeList(program).dropFirst(pc - 1).first != 22 { inverse = false }
            mode = .running
        case 81:
            inverse = false
            resetPointer()
        case 29:
            inverse = false
            for i in 0..<programSteps { memory[i] = 0 }
            t = .zero
            protected = false
            resetPointer()
        case 71 where inverse:
            if tracesNow { traceLine(71, value: nil) }
            inverse = false
        default:
            codes = [code]
            operands = operandList(code)
            if operands.isEmpty { perform() }
        }
    }

    private func perform() {
        guard let op = codes.first else { return }
        immediate = Array(codes.dropFirst())
        codes = []
        traceAndExecute(op)
        immediate = nil
    }

    func resetPointer(clearFlags: Bool = true) {
        program = 0
        pc = 0
        calls = []
        pendingProgram = nil
        suspended = nil
        segmentDone = false
        if clearFlags { flags = [Bool](repeating: false, count: 10) }
    }

    // MARK: 実行

    /// プログラムを止める。カード待ちに移った後なら何もしない。
    func stop() {
        if running { mode = .ready }
    }

    /// 実行中のプログラムを最大 limit 命令進める。Pause で一度戻る。
    public func run(limit: Int = .max) {
        var n = 0
        while running, n < limit, !pauseRequested {
            step()
            n += 1
        }
    }

    var currentCode: Int? {
        if program == 0 { return pc < programSteps ? Int(memory[pc]) : nil }
        guard let steps = module?.programs[program - 1].steps, pc < steps.count else { return nil }
        return Int(steps[pc])
    }

    /// 次のコードを取り出す。手操作では打ち込んだ命令から、実行中はメモリから読む。
    func next() -> Int? {
        if immediate != nil { return immediate!.isEmpty ? nil : immediate!.removeFirst() }
        guard let c = currentCode else {
            error = true
            stop()
            return nil
        }
        pc += 1
        return c
    }

    private func step() {
        guard let op = next() else { return }
        traceAndExecute(op)
        if error, flags[8] { stop() }
    }
}
