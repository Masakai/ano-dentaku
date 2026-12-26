import Foundation

/// 命令の実行。手操作とプログラム実行で同じ処理を使う。
extension Calculator {
    /// 置数を確定させずに続けられる命令（数字、小数点、符号、EE、INV、Nop）
    private static let entryCodes: Set<Int> = Set(0...9).union([93, 94, 52, 22, 27, 24, 68])
    /// 新しい値を作らないので、直前の演算子が有効なまま残る命令
    private static let neutralCodes: Set<Int> = [22, 27, 42, 72, 44, 74, 49, 64, 58, 57, 60, 70, 80, 66, 68, 76, 86, 96, 98, 99, 47]

    func execute(_ op: Int) {
        let inv = inverse
        if op == 22 || op == 27 { inverse = !inv; return }
        inverse = false
        if !Self.entryCodes.contains(op) { finishEntry() }
        let dangling = afterOperator
        if !Self.neutralCodes.contains(op) { afterOperator = false }
        let opened = afterParen
        if op != 68 { afterParen = op == 53 }

        switch op {
        case 0...9: enterDigit(op)
        case 93: enterPoint()
        case 94: changeSign()
        case 52: enterExponent(inv)
        case 24:
            error = false
            if entry != nil { entry = nil; x = .zero }
        case 25, 20:
            entry = nil
            x = .zero
            operators = []
            parens = []
            error = false
            format.sci = false

        // 四則とかっこ
        case 85, 75, 65, 55, 45: 
            if opened { error = true }
            binary(op == 45 && inv ? -45 : op, dangling: dangling)
        case 95:
            dropDangling(dangling)
            parens = []
            collapse(0)
        case 53:
            if parens.count == 9 { error = true } else { parens.append(operators.count) }
        case 54:
            dropDangling(dangling)
            collapse(0)
            if !parens.isEmpty { parens.removeLast() }

        // 関数
        case 23: inv ? setX(exp(x.double)) : logarithm(log)
        case 28: inv ? setX(pow(10, x.double)) : logarithm(log10)
        case 33: x = check(x * x)
        case 34:
            if x.isNegative { error = true }
            x = Num(x.magnitude.double.squareRoot())
        case 35: x = x.isZero ? fail(.overflow) : check(.one / x)
        case 50: x = x.magnitude
        case 59: x = inv ? x.fraction : x.integer
        case 89: x = .pi
        case 38: inv ? arc(asin) : setX(sine(x), exact: true)
        case 39: inv ? arc(acos) : setX(cosine(x), exact: true)
        case 30: inv ? setX(fromRadians(atan(x.double)), exact: true) : tangent()
        case 60: angle = .deg
        case 70: angle = .rad
        case 80: angle = .grad
        case 88: needsFourLevels { x = check(inv ? toDMS(format.shown(x)) : fromDMS(format.shown(x))) }
        case 37: needsFourLevels { inv ? toPolar() : toRectangular() }

        // 表示形式
        case 57:
            format.eng = !inv
            if inv { format.sci = false }
        case 58:
            guard !inv, let n = next() else { format.fix = nil; return }
            guard let places = n == 40 ? indirect() : n else { return }
            format.fix = places >= 9 ? nil : places

        // メモリ
        case 32: swap(&x, &t)
        case 42, 72: withRegister(op == 72) { writeRegister($0, x) }
        case 43, 73: withRegister(op == 73) { x = readRegister($0) }
        case 48, 63:
            withRegister(op == 63) {
                let v = readRegister($0)
                writeRegister($0, x)
                x = v
            }
        case 44, 74: withRegister(op == 74) { writeRegister($0, check(readRegister($0) + (inv ? -x : x))) }
        case 49, 64:
            withRegister(op == 64) {
                let v = readRegister($0)
                writeRegister($0, inv ? divide(v, x) : check(v * x))
            }
        case 47: for i in 0..<registerCount { writeRegister(i, .zero) }
        case 29: t = .zero
        case 82: if let n = next() { hierarchy(n) }

        // 統計
        case 78: needsFourLevels { accumulate(inv) }
        case 79: needsFourLevels { inv ? deviation() : mean() }

        // 分岐と呼び出し
        case 11...15, 16...19, 10: call(.label(op))
        case 71:
            if inv { ret() } else if let a = readAddress() { call(a) }
        case 92: ret()
        case 61: if let a = readAddress() { jump(a) }
        case 83: if let n = indirect() { jump(.absolute(n)) }
        case 67: branch(inv != (x == t))
        case 77: branch(inv != !(x < t))
        case 87:
            guard let f = readDigit() else { return }
            branch(inv != flags[f % 10])
        case 86: if let f = readDigit() { flags[f % 10] = !inv }
        case 97: decrement(inv)
        case 76: _ = next()
        case 36: if let n = next() { select(n) }
        case 62: if let n = indirect() { select(n) }
        case 81: resetPointer()
        case 91:
            // Pgm の直後に止めたら、ライブラリの選択を後の操作に持ち越さない。
            pendingProgram = nil
            stop()
        case 66: pauseRequested = running && program == 0 && !protected

        // 特殊機能と周辺機器
        case 69: if let n = next() { special(n) }
        case 84: if let n = indirect() { special(n) }
        case 99: if !tracesNow { printLine(printed(x) + (error ? " ?" : "")) }
        case 98: printLine("")
        case 90: inv ? listRegisters() : listProgram()
        case 96:
            guard model.hasCardReader else { error = true; return }
            mode = .waitingForCard(writing: !inv, resumes: running)
        default: break
        }
    }

    // MARK: 値の範囲

    func check(_ v: Num) -> Num {
        if v.inRange { return v }
        error = true
        let limit = v.e > 0 ? Num.overflow : Num.underflow
        return v.isNegative ? -limit : limit
    }

    private func fail(_ v: Num) -> Num {
        error = true
        return v
    }

    private func divide(_ a: Num, _ b: Num) -> Num {
        if b.isZero { return fail(a.isNegative ? -.overflow : .overflow) }
        return check(a / b)
    }

    /// Double の計算結果を取り込む。exact は 0 が正しい結果でありうる関数に付ける。
    private func setX(_ d: Double, exact: Bool = false) {
        if d == 0, !exact { x = fail(.underflow) } else { x = d.isFinite ? check(Num(d)) : fail(.overflow) }
    }

    // MARK: 置数

    func finishEntry() {
        guard entry != nil else { return }
        entry = nil
        x = check(x)
    }

    private func enterDigit(_ d: Int) {
        var en = entry ?? Entry()
        if en.editingExponent {
            en.exponent = String((en.exponent + "\(d)").suffix(2))
        } else if en.mantissa == "0" {
            en.mantissa = "\(d)"
        } else if en.digitCount < (en.hasExponent ? 8 : 10) {
            en.mantissa += "\(d)"
        }
        entry = en
        x = en.value
    }

    private func enterPoint() {
        var en = entry ?? Entry()
        guard en.result == nil else { return }
        en.editingExponent = false
        if !en.mantissa.contains(".") { en.mantissa = (en.mantissa.isEmpty ? "0" : en.mantissa) + "." }
        entry = en
        x = en.value
    }

    private func changeSign() {
        guard var en = entry else { x = -x; return }
        if en.editingExponent { en.exponentNegative.toggle() } else { en.negative.toggle() }
        entry = en
        x = en.value
    }

    private func enterExponent(_ inv: Bool) {
        if inv {
            finishEntry()
            format.sci = false
            return
        }
        if var en = entry {
            format.sci = true
            // 9桁以上の置数には指数を付けられず、次の演算から指数表示になる（PP V-6）。
            guard en.digitCount <= 8 else { return }
            en.hasExponent = true
            en.editingExponent = true
            entry = en
        } else {
            // 計算結果には表示値だけを使い、ガード桁を捨てる。
            x = format.shown(x)
            format.sci = true
            var en = Entry()
            en.hasExponent = true
            en.editingExponent = true
            en.exponent = String(format: "%02d", abs(x.isZero ? 0 : x.e))
            en.exponentNegative = !x.isZero && x.e < 0
            en.result = x
            entry = en
        }
    }

    // MARK: 演算の優先順位

    private func priority(_ op: Int) -> Int {
        switch op {
        case 45, -45: 3
        case 65, 55: 2
        default: 1
        }
    }

    private func binary(_ op: Int, dangling: Bool) {
        dropDangling(dangling)
        collapse(priority(op))
        guard operators.count < 8 else { error = true; return }
        hir[operators.count] = x
        operators.append(op)
        afterOperator = true
    }

    /// 演算子が続いた場合は点滅させ、先に押した演算子を捨てる。
    private func dropDangling(_ dangling: Bool) {
        guard dangling, !operators.isEmpty else { return }
        error = true
        operators.removeLast()
    }

    /// 開きかっこより内側にある、優先順位が level 以上の演算を済ませる。
    private func collapse(_ level: Int) {
        while operators.count > (parens.last ?? 0), priority(operators.last!) >= level {
            let op = operators.removeLast()
            let a = hir[operators.count]
            switch op {
            case 85: x = check(a + x)
            case 75: x = check(a - x)
            case 65: x = check(a * x)
            case 55: x = divide(a, x)
            case 45: power(a, x.double)
            // 0 乗根は、0 と ±1 なら 1、ほかは上限の値を点滅させる（PP V-21）。
            case -45 where x.isZero: x = fail(a.isZero || a.magnitude == .one ? .one : .overflow)
            default: power(a, 1 / x.double)
            }
        }
    }

    private func power(_ base: Num, _ exponent: Double) {
        if base.isZero {
            x = exponent < 0 ? fail(.overflow) : exponent == 0 ? .one : .zero
            return
        }
        if base.isNegative { error = true }
        setX(pow(base.magnitude.double, exponent))
    }

    // MARK: 関数

    private func logarithm(_ f: (Double) -> Double) {
        if x.isZero { x = fail(-.overflow); return }
        if x.isNegative { error = true }
        setX(f(x.magnitude.double), exact: true)
    }

    private var fullCircle: Double {
        switch angle {
        case .deg: 360
        case .rad: 2 * .pi
        case .grad: 400
        }
    }

    private func toRadians(_ d: Double) -> Double { d * 2 * .pi / fullCircle }
    private func fromRadians(_ d: Double) -> Double { d * fullCircle / (2 * .pi) }

    /// 度とグラードでは直角の倍数で誤差が出ないように、象限に分けて計算する。
    private func sine(_ v: Num) -> Double {
        if angle == .rad { return sin(v.double) }
        let quarter = fullCircle / 4
        let r = v.double.truncatingRemainder(dividingBy: fullCircle)
        let q = (r / quarter).rounded()
        let rest = toRadians(r - q * quarter)
        switch (Int(q) % 4 + 4) % 4 {
        case 0: return sin(rest)
        case 1: return cos(rest)
        case 2: return -sin(rest)
        default: return -cos(rest)
        }
    }

    private func cosine(_ v: Num) -> Double {
        angle == .rad ? cos(v.double) : sine(v + Num(Int(fullCircle / 4)))
    }

    private func tangent() {
        let c = cosine(x)
        // 13桁の π/2 では余弦がちょうど 0 にならないので、桁の誤差の範囲を 0 とみなす。
        if abs(c) < 1e-12 { x = fail(.overflow) } else { setX(sine(x) / c, exact: true) }
    }

    private func arc(_ f: (Double) -> Double) {
        guard abs(x.double) <= 1 else { error = true; return }
        setX(fromRadians(f(x.double)), exact: true)
    }

    private func fromDMS(_ v: Num) -> Num {
        let minutes = v.fraction * Num(100)
        return v.integer + minutes.integer / Num(60) + minutes.fraction / Num(36)
    }

    private func toDMS(_ v: Num) -> Num {
        let minutes = v.fraction * Num(60)
        return v.integer + minutes.integer / Num(100) + minutes.fraction * Num(60) / Num(10000)
    }

    /// 変換と統計は保留中の演算を4段まで使うので、残りが足りなければエラーにする。
    private func needsFourLevels(_ body: () -> Void) {
        if operators.count > 4 { error = true } else { body() }
    }

    private func toRectangular() {
        let r = t
        t = check(r * Num(cosine(x)))
        x = check(r * Num(sine(x)))
    }

    /// 角度は第4象限だけ負の値になる（-90°〜270°）。
    private func toPolar() {
        let a = t.double, b = x.double
        let r = hypot(a, b)
        // 半径が 10^±50 の範囲を外れたら点滅させる（PP B-2）。
        if r != 0, !(1e-50...1e50).contains(r) { error = true }
        t = check(Num(r))
        var th = atan2(b, a)
        if th < -.pi / 2 { th += 2 * .pi }
        x = check(Num(fromRadians(th)))
    }

    // MARK: メモリ

    /// 直接または間接でレジスタ番号を読み、範囲内なら処理する。
    private func withRegister(_ isIndirect: Bool, _ body: (Int) -> Void) {
        guard let n = isIndirect ? indirect() : next() else { error = true; return }
        if n < registerCount { body(n); return }
        error = true
        if isIndirect { stop() }
    }

    /// 次のステップが示すレジスタの整数部。負なら 0 とする。
    private func indirect() -> Int? {
        guard let r = next() else { return nil }
        guard r < registerCount else { error = true; stop(); return nil }
        return max(readRegister(r).int, 0)
    }

    private func readDigit() -> Int? {
        guard let n = next() else { return nil }
        return n == 40 ? indirect() : n
    }

    private func hierarchy(_ n: Int) {
        guard (1...8).contains(n % 10) else { return }
        let i = n % 10 - 1
        switch n / 10 {
        case 0: hir[i] = x
        case 1: x = hir[i]
        case 3: hir[i] = check(hir[i] + x)
        case 4: hir[i] = check(hir[i] * x)
        case 5: hir[i] = check(hir[i] - x)
        default: hir[i] = divide(hir[i], x)
        }
    }

    // MARK: 分岐

    private func readAddress() -> Address? {
        guard let c = next() else { return nil }
        if c == 40 { return indirect().map { .absolute($0) } ?? Address.none }
        if c < 10 { return next().map { .absolute(c * 100 + $0) } }
        return .label(c)
    }

    private func branch(_ taken: Bool, marked: Bool = true) {
        guard let a = readAddress(), taken else { return }
        // 58C のトレースは、x=t、x≥t、If flg で飛んだことを印で示す。Dsz には付かない（PP VI-6）。
        if marked, model == .m58C, tracesNow { printLine(String(repeating: " ", count: 18) + "▲") }
        jump(a)
    }

    func codeList(_ p: Int) -> [UInt8] {
        p == 0 ? Array(memory[..<programSteps]) : module?.programs[p - 1].steps ?? []
    }

    /// 行き先を探す。無ければ点滅して止まる。
    private func resolve(_ a: Address, in p: Int) -> Position? {
        let list = codeList(p)
        switch a {
        case .absolute(let n) where n < list.count: return Position(program: p, step: n)
        case .label(let c):
            for i in list.indices.dropLast() where list[i] == 76 && list[i + 1] == c {
                return Position(program: p, step: i + 2)
            }
        default: break
        }
        error = true
        stop()
        return nil
    }

    private func jump(_ a: Address) {
        guard let to = resolve(a, in: program) else { return }
        pc = to.step
    }

    private func call(_ a: Address) {
        let target = pendingProgram ?? program
        pendingProgram = nil
        segmentDone = false
        guard let to = resolve(a, in: target) else { return }
        if running {
            // 戻り番地は6段まで。7段目からは覚えず、点滅もしない（PP D-2）。
            if calls.count < 6 { calls.append(Position(program: program, step: pc)) }
        } else {
            // 途中で止めたサブルーチンの戻り番地は、RST か CP を押すまで残る（PP IV-51）。
            mode = .running
        }
        program = to.program
        pc = to.step
    }

    private func ret() {
        guard let back = calls.popLast() else {
            segmentDone = program != 0
            stop()
            return
        }
        program = back.program
        pc = back.step
    }

    private func decrement(_ inv: Bool) {
        guard let d = next(), let n = d == 40 ? indirect() : d else { return }
        guard n < registerCount else {
            error = true
            _ = readAddress()
            // Ind の指す先が無ければ、ほかの命令と同じく止める（PP V-69）。
            if d == 40 { stop() }
            return
        }
        let v = readRegister(n)
        var r = v.isNegative ? v + .one : v - .one
        // 大きさを1減らす。0 をまたいだら 0 とみなす。
        if r.isZero || v.isZero || r.isNegative != v.isNegative { r = .zero }
        writeRegister(n, r)
        branch(inv == r.isZero, marked: false)
    }

    private func select(_ n: Int) {
        guard n <= module?.programs.count ?? 0 else { error = true; return }
        if running { pendingProgram = n; return }
        if program == 0 { suspended = (pc, calls) }
        program = n
        pc = 0
        calls = []
        segmentDone = false
    }

    // MARK: 統計

    private func accumulate(_ inv: Bool) {
        let y = x
        let sign = inv ? -Num.one : .one
        for (n, v) in [(1, y), (2, y * y), (3, .one), (4, t), (5, t * t), (6, t * y)] {
            guard n < registerCount else { error = true; return }
            writeRegister(n, check(readRegister(n) + sign * v))
        }
        x = readRegister(3)
        t = t + sign
    }

    private func mean() {
        t = divide(readRegister(4), readRegister(3))
        x = divide(readRegister(1), readRegister(3))
    }

    /// (y の分散, x の分散)。N で割る。
    private func variances() -> (Num, Num) {
        let n = readRegister(3)
        func variance(_ sum: Int, _ squares: Int) -> Num {
            if n.isZero { return fail(.overflow) }
            let m = readRegister(sum) / n
            return check(readRegister(squares) / n - m * m)
        }
        return (variance(1, 2), variance(4, 5))
    }

    /// 平均からの差の2乗の合計。丸めた平均を2乗すると桁落ちするので、合計から直接求める（PP V-34）。
    private func squaredDeviations(_ sum: Int, _ squares: Int) -> Num {
        let s = readRegister(sum)
        return readRegister(squares) - divide(s * s, readRegister(3))
    }

    private func deviation() {
        func deviate(_ d: Num) -> Num {
            let s = divide(d, readRegister(3) - .one)
            if s.isNegative { error = true }
            return Num(s.magnitude.double.squareRoot())
        }
        t = deviate(squaredDeviations(4, 5))
        x = deviate(squaredDeviations(1, 2))
    }

    private func line() -> (slope: Num, intercept: Num)? {
        let n = readRegister(3), sy = readRegister(1), sx = readRegister(4)
        let den = squaredDeviations(4, 5)
        guard !(n < Num(2)), !den.isZero else { error = true; return nil }
        let slope = check((readRegister(6) - sx * sy / n) / den)
        return (slope, check((sy - slope * sx) / n))
    }

    // MARK: 特殊機能（Op）

    private func special(_ n: Int) {
        // 印字の準備をする命令は、表示中の数の小数部を捨てる（PP VI-8）。
        if (model == .m59 ? 0...5 : 1...4).contains(n) { x = x.integer }
        switch n {
        case 0: for i in 4...7 { hir[i] = .zero }
        case 1...4: hir[3 + n] = Num(x.magnitude.int % 10_000_000_000)
        case 5: printLine((4...7).map { text(hir[$0]) }.joined())
        case 6: printLine(printed(x) + " " + text(hir[7]).suffix(4))
        case 7:
            guard (0..<20).contains(x.int) else { error = true; return }
            printLine(String(repeating: " ", count: x.int) + "*")
        case 8: listLabels()
        case 9: download()
        case 10: x = x.isZero ? .zero : x.isNegative ? -.one : .one
        case 11: needsFourLevels { (x, t) = variances() }
        case 12: needsFourLevels { if let l = line() { x = l.intercept; t = l.slope } }
        case 13:
            needsFourLevels {
                guard let l = line() else { return }
                let dy = squaredDeviations(1, 2)
                guard !dy.isZero, !l.slope.isZero else { error = true; return }
                x = Num(l.slope.double * (squaredDeviations(4, 5).double / dy.double).squareRoot())
            }
        case 14: needsFourLevels { if let l = line() { x = check(l.slope * x + l.intercept) } }
        case 15: needsFourLevels { if let l = line() { x = divide(x - l.intercept, l.slope) } }
        case 16: showPartition()
        case 17:
            guard !protected else { error = true; return }
            if x.int > model.maxPartition || x.int < 0 { error = true }
            partition = min(max(x.int, 0), model.maxPartition)
            showPartition()
        case 18: if !error { flags[7] = true }
        case 19: if error { flags[7] = true }
        case 20...39:
            let r = n % 10
            guard r < registerCount else { error = true; return }
            writeRegister(r, readRegister(r) + (n < 30 ? .one : -.one))
        case 40 where model == .m58C: if printerAttached { flags[7] = true }
        default: error = true
        }
    }

    private func showPartition() {
        x = Num(max(programSteps - 1, 0)) + Num(max(registerCount - 1, 0)) / Num(100)
    }

    /// 選んでいるライブラリプログラムを番地 000 から写す。
    private func download() {
        let n = pendingProgram ?? program
        pendingProgram = nil
        guard n > 0, let steps = module?.programs[n - 1].steps, steps.count <= programSteps else { error = true; return }
        memory.replaceSubrange(0..<steps.count, with: steps)
    }

    // MARK: 印字

    static let characters = Array(" 0123456789ABCDE-FGHIJKLMNOPQRST.UVWXYZ+×*√πe(),↑%≷/='ˣx̄²?÷!ⅡΔΠΣ")

    /// 2桁ずつの文字コード（各桁 0〜7）を5文字にする。保留中の演算と場所を共有するので、負の数もありうる。
    private func text(_ v: Num) -> String {
        let s = Array(String(format: "%010ld", v.magnitude.int))
        return stride(from: 0, to: 10, by: 2).map { i -> String in
            let a = Int(String(s[i]))!, b = Int(String(s[i + 1]))!
            return a < 8 && b < 8 ? String(Self.characters[a * 8 + b]) : " "
        }.joined()
    }

    /// 数値は左の15桁に印字する。仮数の右端を12桁目にそろえ、指数はその右の3桁に出す（PP VI-4）。
    private func printed(_ v: Num) -> String {
        let s = format.string(v)
        let hasExponent = !s.suffix(3).contains(".") && [" ", "-"].contains(s.suffix(3).first)
        let width = hasExponent ? 15 : 12
        return (String(repeating: " ", count: max(0, width - s.count)) + s).padding(toLength: 15, withPad: " ", startingAt: 0)
    }

    /// プログラムの1ステップ。番地は7桁目、コードは12桁目、記号は15桁目から印字する（PP VI-4）。
    private func printStep(_ i: Int) {
        printLine(String(format: "      %03d  %02d ", i, Int(memory[i])) + symbolField(Int(memory[i])))
    }

    func printLine(_ s: String) {
        guard printerAttached else { return }
        tape.append(s)
        if tape.count > 2000 { tape.removeFirst(tape.count - 2000) }
    }

    private func listProgram() {
        guard !protected, program == 0 else { return }
        for i in pc..<max(pc, programSteps) {
            printStep(i)
        }
        stop()
    }

    private func listRegisters() {
        for i in max(x.int, 0)..<max(registerCount, max(x.int, 0)) {
            printLine(printed(readRegister(i)) + String(format: "   %02d", i))
        }
        stop()
    }

    private func listLabels() {
        guard !protected, program == 0 else { return }
        for i in pc..<max(pc, programSteps - 1) where memory[i] == 76 {
            printStep(i + 1)
        }
    }

    // MARK: トレース

    /// 今の命令をトレースするか。フラグ 9 はプログラムの計算だけに効く（PP IV-65、D-1）。
    /// 保護したプログラム（PP VII-4）と、ライブラリの中の命令（ML 4ページ）は印字しない。
    var tracesNow: Bool {
        printerAttached && (tracing || flags[9] && running) && !(running && (protected || program != 0))
    }

    /// 表示中の数と一緒に記号を印字する命令
    private static let valueCodes = Set([23, 28, 30, 32, 33, 34, 35, 37, 38, 39, 42, 44, 45, 48, 49, 50, 54, 55, 59, 63, 64, 65, 67, 69,
                                         72, 74, 75, 77, 78, 84, 85, 88, 94, 95, 99])
    /// 同じ数になっても結果を印字する命令。ほかの命令は、表示が変わったときだけ印字する。
    private static let resultCodes = Set([23, 28, 30, 32, 33, 34, 35, 37, 38, 39, 43, 48, 50, 54, 59, 63, 73, 78, 79, 88, 89, 95])

    /// 命令を実行する。トレース中は、使う数と記号、続く番号、新しくできた数の順に印字する（PP VI-5）。
    func traceAndExecute(_ op: Int) {
        // 置数の途中は印字せず、続く命令と一緒に数を出す。Adv は空行だけを出す。
        let isEntry = op < 10 || [93, 52, 22, 27, 24, 98].contains(op) || op == 94 && entry != nil
        guard tracesNow, !isEntry else { execute(op); return }
        if !Self.entryCodes.contains(op) { finishEntry() }
        let before = x, hadError = error
        traceLine(op, value: Self.valueCodes.contains(op) ? x : nil)
        let operand = operandText(op)
        if !operand.isEmpty { printLine(String(repeating: " ", count: 17) + operand) }
        execute(op)
        if Self.resultCodes.contains(op) || x != before || error && !hadError { printLine(printed(x) + (error ? " ?" : "")) }
    }

    /// 記号は18桁目から、INV の付いた命令の I は17桁目に印字する。
    func traceLine(_ op: Int, value: Num?) {
        let blank = String(repeating: " ", count: 15)
        printLine((value.map(printed) ?? blank) + (value != nil && error ? "?" : " ") + (inverse ? "I" : " ") + symbolField(op))
    }

    /// 命令に続く番号や番地を、実行の前に読む。
    private func operandText(_ op: Int) -> String {
        let codes = (immediate ?? codeList(program).dropFirst(pc).prefix(4).map(Int.init))
        guard let first = codes.first else { return "" }
        func two(_ i: Int) -> String { codes.count > i ? String(format: "%02d", codes[i]) : "" }
        func address(_ i: Int) -> String {
            guard codes.count > i else { return "" }
            if codes[i] == 40 { return "*" + two(i + 1) }
            return codes[i] < 10 ? "\(codes[i])" + two(i + 1) : symbolField(codes[i])
        }
        switch op {
        case 42, 43, 44, 48, 49, 36, 69, 82, 72, 73, 74, 63, 64, 62, 84, 83: return two(0)
        case 86: return first == 40 ? "*" + two(1) : "\(first)"
        case 58: return inverse ? "" : first == 40 ? "*" + two(1) : "\(first)"
        case 71 where inverse: return ""
        case 61, 71, 67, 77, 76: return address(0)
        case 97, 87: return first == 40 ? "*" + two(1) : "\(first)"
        default: return ""
        }
    }
}
