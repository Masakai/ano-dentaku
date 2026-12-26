import Testing
@testable import CalcCore

/// わざと誤りを入れてもほかのテストが成功してしまった箇所を確かめる。
struct DetailTests {
    private func make(_ keys: String, _ model: Model = .m59) -> Calculator {
        let c = Calculator(model: model)
        c.keys(keys)
        return c
    }

    /// A で1を足すプログラムを記録したカード。write は書き込みの操作
    private func recorded(_ write: String) -> Card {
        make("LRN Lbl A + 1 = rs LRN \(write)").insert(Card(), side: 0)
    }

    private func traced(_ keys: String) -> [String] {
        let c = make("CLR")
        c.tracing = true
        c.keys(keys)
        return c.tape
    }

    @Test(arguments: [
        // 計算結果への EE
        ("600 * 1 = EE 3", "6. 23"), ("600 * 1 = EE + 1 =", "6.01 02"),
        // 0 の累乗、負の数、範囲外
        ("0 ^ 2 =", "0."), ("0 ^ 0 =", "1."), ("5 neg / 0 =", "-9.9999999 99!"), ("2 neg lnx", ".6931471806!"),
        ("9999999999 + .9 =", "1. 10"), ("5 + STO 01 =", "5.!"), ("5 + 3 = . + 1 =", "1."),
        // 上限ちょうどのかっこと保留演算では点滅しない
        ("( ( ( ( ( ( ( ( (", "0."), ("1 + ( 1 + ( 1 + ( 1 + 47.0031 DMS", "47.00861111"),
        // 表示の形式
        ("1234567 Eng INV Eng", "1234567."), ("12346 Eng Fx 2", "12.35 03"), ("2 EE 11 neg = INV EE", "2.-11"),
        // 極座標の向き
        ("1 xt 2 neg INV PR", "-63.43494882"), ("1 neg xt 1 neg INV PR", "225."),
        // レジスタとメモリの消去
        ("5 STO 00 CMs RCL 00", "0."), ("5 STO 59 CMs RCL 59", "0."), ("5 xt CP xt", "0."),
        ("5 STO 59 LRN Del LRN RCL 59", "5."), ("2 STO 1 INV lnx", "7.389056099"),
        // 分岐と間接番地
        ("LRN Lbl A 1 rs Lbl A 2 rs LRN A", "1."), ("LRN Lbl A GTO E' Lbl E' 7 rs LRN A", "7."),
        ("LRN Lbl A Dsz 0 B 1 rs Lbl B 2 rs LRN 3 neg STO 00 A RCL 00", "-2."),
        ("99 STO 01 CLR LRN STO Ind 01 5 rs LRN RST rs", "0.!"),
    ])
    func shows(_ keys: String, _ expected: String) {
        #expect(make(keys).shownText == expected)
    }

    @Test func clearProgram() {
        #expect(make("LRN 7 LRN CP").step(at: 0) == 0)
    }

    /// エラーで点滅していても、LRN に入ると点滅が止まり番地が見えること
    @Test func learningStopsFlashing() {
        #expect(!make("5 / 0 = LRN").flashing)
    }

    @Test func storedCodes() {
        // INV SBR は1つの命令 92 になる
        #expect(make("LRN INV SBR LRN").step(at: 0) == 92)
        #expect(Num(5).steps == [50, 0, 0, 0, 0, 0, 0, 0])
    }

    @Test func pauseShowsValue() {
        let c = make("LRN 5 Pause 6 rs LRN RST")
        c.press(Key.rows[8][0])
        c.run()
        #expect(c.pauseRequested)
        #expect(c.display == "5.")
    }

    @Test func resetStopsRunningProgram() {
        let c = make("LRN Lbl A GTO A LRN")
        c.press(Key.rows[0][0])
        #expect(c.running)
        c.press(Key.rows[7][0])
        #expect(!c.running)
    }

    @Test func powerCycleClearsProtectionAndAngle() {
        let c = make("Rad")
        _ = c.insert(recorded("1 neg Write"), side: 0)
        #expect(c.protected)
        c.powerOff()
        c.powerOn()
        #expect(c.keys("90 sin") == "1.")
        c.keys("LRN")
        #expect(c.learning)
    }

    @Test func protectedProgramStaysHidden() {
        let c = make("LRN 1 2 3 LRN RST")
        c.protected = true
        #expect(c.keys("SST") == "0.")
        c.keys("List")
        #expect(c.tape.isEmpty)
        #expect(c.keys("3 Op 17") == "3.!")
    }

    @Test(arguments: ["1 neg sqrt", "Fx 2"])
    func cardIsRefused(_ keys: String) {
        let c = make(keys)
        _ = c.insert(recorded("1 Write"), side: 0)
        #expect(c.step(at: 0) == 0)
        #expect(c.flashing)
    }

    @Test func protectedCardBanks() {
        #expect(recorded("2 neg Write").sides[0]?.protected == true)
        let c = make("2 neg")
        _ = c.insert(recorded("1 neg Write"), side: 0)
        #expect(c.shownText == "1.!")
    }

    @Test func damagedContentsAreInvalid() {
        var steps = [UInt8](repeating: 0, count: 480)
        steps[0] = 100
        #expect(!ConstantMemory(steps: steps, partition: 3).isValid(for: .m58C))
        var card = recorded("1 Write")
        card.sides[0]!.steps[0] = 100
        #expect(!card.isValid)
        card.sides = [nil]
        #expect(!card.isValid)
    }

    @Test func specialOperations() {
        #expect(make("19 Op 07").tape == [String(repeating: " ", count: 19) + "*"])
        #expect(make("20 Op 07").error)
        #expect(make("Op 18").flags[7])
        #expect(!make("5 / 0 = Op 18").flags[7])
        #expect(make("Op 40", .m58C).flags[7])
    }

    @Test func printing() {
        #expect(make("5 / 0 = Prt").tape.last?.hasSuffix("?") == true)
        #expect(make("GTO 100 List").tape.first?.contains("100") == true)
        #expect(plainNumber("1 05") == "1e05")
        #expect(symbolField(48) == "EXC")
        #expect(traced("RST").contains { $0.contains("RST") })
        #expect(traced("2 log").contains { $0.contains("LOG") })
        #expect(traced("x=t Ind 05").contains { $0.contains("*05") })
        #expect(traced("stflg Ind 05").contains { $0.contains("*05") })
        #expect(traced("x=t 123").contains { $0.hasSuffix("123") })
        #expect(traced("SUM Ind 05").contains(String(repeating: " ", count: 17) + "05"))
    }

    @Test func selectingAndSwappingModules() {
        let c = Calculator(module: .master)
        c.keys("5 STO 01 GTO 100 Pgm 24")
        #expect(c.pc == 0)
        c.insertModule(.statistics)
        #expect(c.module?.id == 2)
        #expect(c.keys("RCL 01") == "0.")
    }
}
