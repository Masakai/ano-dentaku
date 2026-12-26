import Testing
@testable import CalcCore

/// 期待値の出典は docs/01-仕様.md を参照。
struct EngineTests {
    @Test(arguments: [
        ("7.892 - pi + 2 neg =", "2.750407346"),
        ("1.6 EE 19 neg * 6.025 EE 23 =", "9.64 04"),
        ("1.84 + .39 = / 365 =", "0.006109589"),
        ("4 / 5 sq * 7 + 3 * .5 ^ 60 cos =", "3.241320344"),
        ("4 * ( 5 + 9 ) / ( 7 - 4 ) ^ ( 2 + 3 ) =", ".2304526749"),
        ("5 + ( 8 / ( 9 - ( 2 / 3 ) ) ) =", "5.96"),
        ("5 + ( 8 / ( 9 - ( 2 / 3 =", "5.96"),
        ("3.296214 + ( CE * 6 ) =", "23.073498"),
        ("3.2 1/x", "0.3125"),
        ("1 / 3 * 3 =", "1."),
        ("4 INV ^ 2 =", "2."),
        ("3.1452 sqrt - 7 + 3.2 sq = sqrt", "2.239078197"),
        ("120 * pi / 180 =", "2.094395102"),
        ("13 neg / 5 = Int abs", "2."),
        // 指数表示
        ("6025 EE 20 *", "6.025 23"),
        ("6025 EE", "6025 00"),
        ("6025 EE 20", "6025 20"),
        ("4.962 neg EE 12 neg", "-4.962-12"),
        ("4.962 neg EE 12 neg neg . neg 36", "4.96236 12"),
        ("1.816 EE 3 - 581.432191 =", "1.2345678 03"),
        ("1.816 EE 3 - 581.432191 = INV EE", "1234.567809"),
        ("7 EE 11 + 5 EE 10 = INV EE", "7.5 11"),
        ("7 EE 11 + 5 EE 10 = INV EE / 25 = / 25 =", "1200000000."),
        ("3 EE 3 neg / pi = Eng", "954.92966-06"),
        // Fix
        ("2 / 3 = Fx 5", "0.66667"),
        ("2 / 3 = Fx 0", "1."),
        ("2 / 3 = Fx 2 INV Fx", ".6666666667"),
        ("2 / 3 = Fx 2 Fx 9", ".6666666667"),
        ("5 EE 4 neg = INV EE Fx 2", "0.00"),
        ("5 EE 4 neg = Fx 2", "5.00-04"),
        ("5 EE 4 neg = INV EE Fx 5", "0.00050"),
        // メモリ
        ("3 * 2.9467281 STO 12 sq - RCL 12 - 7.1 =", "16.00289139"),
        (".258963 STO 13 sq + 1.255632 Exc 13 * RCL 13 + 2 * RCL 13 sq =", "3.545447504"),
        ("5 STO 7 + 1 = SUM 7 RCL 07", "11."),
        ("6 STO 03 2 INV Prd 3 RCL 03", "3."),
        ("7 STO 04 4 STO 09 RCL Ind 09", "7."),
        ("Op 20 Op 20 Op 30 RCL 00", "1."),
        // 角度と変換
        ("5 xt 30 PR", "2.5"),
        ("5 xt 30 PR xt", "4.330127019"),
        ("Rad 3 xt 4 INV PR", ".927295218"),
        ("Rad 3 xt 4 INV PR xt", "5."),
        ("47.0031 DMS", "47.00861111"),
        ("90 sin", "1."), ("90 cos", "0."), ("45 tan", "1."), ("Grad 100 sin", "1."),
        (".5 INV sin", "30."),
        ("2 log", ".3010299957"), ("2 INV log", "100."),
    ])
    func calculation(_ keys: String, _ expected: String) {
        let shown = Calculator().keys(keys)
        #expect(shown == expected || shown == "0" + expected, "\(keys)")
    }

    @Test(arguments: [
        ("5 / 0 =", "9.9999999 99!"),
        ("4 neg sqrt", "2.!"),
        ("2 INV sin", "2.!"),
        ("5 + * 3 =", "15.!"),
        ("5 + =", "5.!"),
        ("0 1/x CE + 1 =", "9.9999999 99"),
        ("9 EE 99 * 10 =", "9.9999999 99!"),
        ("1 EE 99 neg / 10 =", "1.-99!"),
        ("STO 60", "0.!"),
        ("Op 41", "0.!"),
        ("GTO SUM", "0.!"),
        ("90 tan", "9.9999999 99!"),
        ("( ( ( ( ( ( ( ( ( (", "0.!"),
    ])
    func errors(_ keys: String, _ expected: String) {
        #expect(Calculator().keys(keys) == expected, "\(keys)")
    }

    @Test func partition() {
        #expect(Calculator().keys("Op 16") == "479.59")
        #expect(Calculator().keys("2 Op 17") == "799.19")
        #expect(Calculator().keys("10 Op 17") == "159.99")
        #expect(Calculator().keys("11 Op 17") == "159.99!")
        #expect(Calculator(model: .m58C).keys("Op 16") == "239.29")
        #expect(Calculator(model: .m58C).keys("2 Op 17") == "319.19")
    }

    @Test func statistics() {
        let c = Calculator()
        c.keys("7 xt 99 S+")
        #expect(c.keys("12 xt") == "8.")
        c.keys("152 S+ 3 xt 81 S+ 5 xt 98 S+ 22 xt 151 S+ 22 xt 151 INV S+ 11 xt")
        #expect(c.keys("151 S+") == "5.")
        #expect(c.keys("8 xt 112 S+") == "6.")
        #expect(c.keys("200 Op 15") == "17.81578947")
        #expect(c.keys("15 Op 14") == "176.5561798")
        #expect(c.keys("Op 12") == "51.66853933")
        #expect(c.keys("xt") == "8.325842697")

        let s = Calculator()
        for v in [96, 81, 87, 70, 93, 77] { s.keys("\(v) S+") }
        #expect(s.keys("INV mean") == "9.879271228")
        #expect(s.keys("mean") == "84.")
        #expect(s.keys("Op 11") == "81.33333333")
    }

    @Test func learnMode() {
        let c = Calculator()
        #expect(c.keys("LRN") == "000 00")
        #expect(c.keys("STO") == "001 00")
        #expect(c.keys("1") == "001 00")
        #expect(c.keys("sq") == "003 00")
        c.keys("+ 3 * RCL 1 - 2 = rs RST LRN")
        #expect((0...12).map { c.step(at: $0) } == [42, 1, 33, 85, 3, 65, 43, 1, 75, 2, 95, 91, 81])
        // 番地 000 に2ステップを挿入してラベルを付ける。
        c.keys("GTO 0 LRN Ins Ins Lbl A LRN")
        #expect(c.keys("1 A") == "2.")
        #expect(c.keys("1 neg A") == "-4.")
        #expect(c.keys("6 A") == "52.")
        c.keys("RST LRN")
        #expect(c.keys("Del") == "000 11")
        #expect(c.keys("SST BST") == "000 11")
    }

    @Test func addressing() {
        let c = Calculator()
        // 短縮番地、間接指定、INV SBR のまとめ
        c.keys("LRN GTO 7 sq GTO Ind 5 STO Ind 12 INV SBR INV x=t Ind 04 LRN")
        #expect((0...14).map { c.step(at: $0) } == [61, 0, 7, 33, 83, 5, 72, 12, 92, 22, 67, 40, 4, 0, 0])
    }

    @Test func loopsAndSubroutines() {
        let c = Calculator()
        // 階乗。レジスタ 0 を Dsz で数える。
        c.keys("LRN Lbl E STO 0 CP x=t A Lbl B RCL 0 * Dsz 0 B Lbl A 1 = rs LRN")
        #expect(c.keys("5 E") == "120.")
        #expect(c.keys("0 E") == "1.")
        #expect(c.keys("69 E") == "1.7112245 98")
        // サブルーチンと比較分岐
        let d = Calculator()
        d.keys("LRN Lbl A SBR CE SBR CE rs Lbl CE x>=t B + 1 = INV SBR Lbl B 0 INV SBR LRN")
        #expect(d.keys("5 xt 3 A") == "5.")
        #expect(d.keys("5 xt 4 A") == "0.")
    }

    @Test func flagsAndErrorTests() {
        let c = Calculator()
        c.keys("LRN Lbl A 1/x Op 19 ifflg 7 B 1 rs Lbl B 2 rs LRN")
        #expect(c.keys("0 A") == "2.!")
        #expect(c.keys("CE RST 4 A") == "1.")
        // フラグ 8 を立てると、エラーで止まる。
        #expect(c.keys("RST stflg 8 0 A") == "9.9999999 99!")
    }

    @Test func runStopAndEnd() {
        let c = Calculator()
        c.keys("LRN sq * pi * rs = rs RST LRN RST 3 rs")
        #expect(c.shownText == "28.27433388")
        #expect(c.keys("9 rs") == "254.4690049")
        // プログラム領域の終わりを越えると点滅して止まる。
        let e = Calculator()
        #expect(e.keys("LRN 1 LRN GTO 479 rs").hasSuffix("!"))
        #expect(!e.running)
    }

    @Test func constantMemory() {
        let c = Calculator(model: .m58C)
        c.keys("5 STO 01 Fx 2 LRN + LRN 4 Op 17")
        c.powerOff()
        #expect(c.display == "")
        c.powerOn()
        #expect(c.keys("RCL 01") == "5.00")
        #expect(c.step(at: 0) == 85)
        #expect(c.partition == 4)
        let n = Calculator()
        n.keys("5 STO 01")
        n.powerOff()
        n.powerOn()
        #expect(n.keys("RCL 01") == "0.")
    }

    @Test func printer() {
        let c = Calculator()
        c.keys("Op 00 5370004236 Op 01 44610037 Op 02 1736373600 Op 03 463030300 Op 04 Op 05")
        #expect(c.tape == ["π² VS X% TESTS 3/22 "])
        // 文字の表に64字あり、記号も1文字が1桁になること
        #expect(Calculator.characters.count == 64)
    }

    private func tape(_ keys: String, model: Model = .m59) -> [String] {
        let c = Calculator(model: model)
        c.keys(keys)
        return c.tape
    }

    /// PP VI-4 のプログラム一覧とレジスタ一覧、VI-11 のラベル一覧、VI-9 の名札付きの印字
    @Test func listings() {
        #expect(tape("LRN + 4 = Prt Adv RST LRN RST List").prefix(8) == [
            "      000  85  + ", "      001  04  4 ", "      002  95  = ", "      003  99 PRT",
            "      004  98 ADV", "      005  81 RST", "      006  00  0 ", "      007  00  0 "])
        #expect(tape("14.10181818 STO 50 5.5488068 neg EE 12 neg STO 55 INV EE .085106383 STO 59 50 INV List") == [
            " 14.10181818      50", "          0.      51", "          0.      52", "          0.      53", "          0.      54",
            "  -5.5488068-12   55", "          0.      56", "          0.      57", "          0.      58", " 0.085106383      59"])
        #expect(tape("LRN Lbl A Lbl D' Lbl DMS Lbl Rad Lbl log LRN RST Op 08") == [
            "      001  11  A ", "      003  19 D' ", "      005  88 DMS", "      007  70 RAD", "      009  28 LOG"])
        #expect(tape("3324 Op 04 22 / 7 = Op 06") == [" 3.142857143      PI"])
    }

    /// PP VI-5 のトレースの例。4 ずつ足して印字するプログラム
    @Test func traceExample() {
        let c = Calculator()
        c.keys("LRN + 4 = Prt Adv RST LRN CLR RST")
        c.tracing = true
        c.press(Key.rows[8][0])
        c.run(limit: 12)
        #expect(Array(c.tape.dropFirst()) == [
            "          0.      + ", "          4.      = ", "          4.   ", "          4.     PRT", "", "                 RST",
            "          4.      + ", "          4.      = ", "          8.   ", "          8.     PRT", "", "                 RST"])
    }

    /// 値が同じでも結果を、エラーには「?」を印字し、ライブラリの中の命令は印字しないこと（PP VI-5、VI-6、ML 4ページ）
    @Test func traceDetails() {
        func trace(_ keys: String, setup: String = "CLR", model: Model = .m59, module: LibraryModule? = nil) -> [String] {
            let c = Calculator(model: model, module: module)
            c.keys(setup)
            c.tracing = true
            c.keys(keys)
            return c.tape
        }
        #expect(trace("1 sq") == ["          1.     X² ", "          1.   "])
        #expect(trace("2 INV sin") == ["          2.    ISIN", "          2.    ?"])
        #expect(trace("5 STO 60") == ["          5.     STO", "                 60", "          5.    ?"])
        #expect(trace("INV SBR") == ["                ISBR"])
        #expect(trace("Pgm 24 A", setup: "2", module: .master).last == "                  A ")
        // ▲ は x=t などの分岐だけに付き、Dsz には付かない
        #expect(trace("RST rs", setup: "LRN x=t 0 0 5 5 rs LRN 0 xt CLR", model: .m58C).filter { $0.contains("▲") }.count == 1)
        #expect(!trace("RST rs", setup: "LRN Dsz 0 0 0 6 5 rs LRN 2 STO 0 CLR", model: .m58C).contains { $0.contains("▲") })
    }

    /// フラグ 9 はプログラムの計算だけをトレースし、保護したプログラムは印字しないこと（PP IV-65、D-1、VII-4）
    @Test func traceByFlag() {

        let c = Calculator()
        c.keys("LRN lnx rs LRN RST stflg 9 1 rs")
        #expect(c.tape == ["          1.     LNX", "          0.   ", "                 R/S"])
        c.clearTape()
        c.protected = true
        c.keys("RST stflg 9 1 rs")
        #expect(c.tape.isEmpty)
        c.protected = false
        c.printerAttached = false
        c.tracing = true
        c.keys("2 + 3 = Prt List")
        #expect(c.tape.isEmpty)
    }

    @Test(arguments: [("42.", "42"), ("-0.5", "-0.5"), ("9.64 04", "9.64e04"), ("-4.962-12", "-4.962e-12"), ("1.-99", "1e-99"), ("-12", "-12")])
    func plainText(_ display: String, _ expected: String) { #expect(plainNumber(display) == expected) }

    /// 挿入でデータレジスタが動かず、全域をプログラムにしても使えること
    @Test func insertKeepsRegisters() {
        let calc = Calculator()
        calc.keys("6 Op 17")
        calc.writeRegister(calc.registerCount - 1, Num(1234567))
        calc.keys("LRN Ins LRN")
        #expect(calc.register(calc.registerCount - 1) == 1234567)
        calc.keys("0 Op 17 LRN Ins LRN")
        #expect(calc.memory.count == 960)
    }

    /// 番地を確定させたキーが、動き出したプログラムに割り込まないこと
    @Test func keyAfterShortAddress() {
        let calc = Calculator()
        calc.keys("LRN 1 2 3 4 R/S LRN RST")
        for label in ["SBR", "0", "LRN"] { calc.press(Key.rows.joined().first { $0.label == label }!) }
        #expect(calc.running)
        #expect(!calc.learning)
    }

    /// 7段目の呼び出しは戻り番地を覚えず、点滅もしないこと（PP D-2）
    @Test func seventhSubroutineLevel() {
        let calc = Calculator()
        // A が B を、B が C を、と順に呼び、最後の C' が7段目になる。
        // C' からは B' ではなく、最後に覚えた A' の続きに戻るので、B' の数え上げ（レジスタ 6）だけが飛ばされる。
        let labels = ["A", "B", "C", "D", "E", "A'", "B'", "C'"]
        var program = "LRN "
        for (i, label) in labels.enumerated() {
            program += "Lbl \(label) " + (i < 7 ? "\(labels[i + 1]) " : "") + "Op 2\(i) INV SBR "
        }
        calc.keys(program + "LRN CLR RST A")
        #expect(!calc.error)
        #expect((0..<8).map { calc.register($0) } == [1, 1, 1, 1, 1, 1, 0, 1])
    }

    /// 途中で止めたサブルーチンの戻り番地は、RST を押すまで残ること（PP IV-51）
    @Test func leftoverReturnAddress() {
        let calc = Calculator()
        calc.keys("LRN Lbl A B + 9 = INV SBR Lbl B 5 rs INV SBR Lbl C 7 INV SBR LRN A")
        #expect(calc.shownText == "5.")
        #expect(calc.keys("CLR C") == "16.")
        calc.keys("A RST")
        #expect(calc.keys("CLR C") == "7.")
    }

    /// メモリ上の表現が、負の数と負の指数でも元に戻ること
    @Test(arguments: ["0", "1", "-0.025", "9999999999999e86", "-1e-99"]) func registerFormat(_ text: String) {
        let n = Num(Double(text)!)
        #expect(Num(steps: n.steps[...]) == n)
    }

    @Test func restoreRejectsBrokenMemory() {
        let steps = [UInt8](repeating: 1, count: 480)
        for bad in [ConstantMemory(steps: steps, partition: 100), ConstantMemory(steps: steps, partition: -1),
                    ConstantMemory(steps: steps, partition: 3, fix: -5), ConstantMemory(steps: steps.map { _ in 255 }, partition: 3)] {
            let calc = Calculator(model: .m58C)
            calc.restore(bad)
            #expect(calc.step(at: 0) == 0)
            #expect(calc.partition == 3)
        }
    }

    // MARK: 第三者レビューの指摘（1.1.2）

    /// 押すキーと正しい表示。根拠のページは docs/01-仕様.md にある。
    @Test(arguments: [
        // 領域の最後で命令を打っても、異常終了せず、残りが手操作の命令として動かない
        ("5 STO 01 GTO 478 LRN GTO 047 RCL 01", "5."), ("GTO 478 LRN GTO 123", "0."), ("GTO 478 LRN SBR Ind", "0."),
        ("GTO 478 LRN x=t Ind", "0."), ("GTO 478 LRN Fx Ind", "0."), ("GTO 478 LRN Dsz Ind", "0."),
        ("7 GTO 478 LRN GTO 5 lnx", "7."), ("1 GTO 479 LRN INV lnx", "0."),
        // Nop は置数を切らない
        ("1 2 Nop 3 + 1 =", "124."), ("LRN 1 Nop 2 rs LRN RST rs", "12."),
        // 負の数が保留演算に残っていても印字できる
        ("1 + ( 1 + ( 1 + ( 1 + ( 5 neg + 1 = CLR Op 05", "0."), ("1 + ( 1 + ( 1 + ( 1 + ( 1 + ( 1 + ( 1 + ( 5 neg + 1 Op 06", "1."),
        // 範囲を超えた結果は点滅し、保存しても別の数にならない
        ("1 EE 99 neg INV DMS", "1.-99!"), ("1 EE 99 neg INV DMS STO 01 CLR RCL 01", "1.-99"),
        ("1 EE 60 xt 1 EE 50 neg INV PR", "1.-99!"), ("Op 11", "9.9999999 99!"), ("1 STO 03 1 EE 80 STO 01 CLR Op 11", "-9.9999999 99!"),
        ("9.9999999 EE 99 + 9.9 EE 91 =", "9.9999999 99!"), ("9.9999999 EE 99 + 4 EE 91 =", "9.9999999 99"),
        ("GTO 478 LRN D' neg 7 Op 17 CLR RCL 60", "0."),
        // 逆の働きを持たないキーの前の INV は残らない
        ("2 INV RST lnx", ".6931471806"), ("2 INV CP lnx", ".6931471806"), ("2 INV BST lnx", ".6931471806"),
        ("LRN lnx rs LRN RST 2 INV rs", ".6931471806"), ("LRN INV lnx rs LRN RST 1 SST rs", "2.718281828"),
        // 表示の桁数
        ("1 / 3 * 3 * 100 = Fx 8", "100.0000000"), ("99999999 + .996 = Fx 2", "100000000.0"), (".1234567891", ".1234567891"),
        (".12345678 neg EE 12", "-.12345678 12"), (".123456789", "0.123456789"),
        ("123456789 EE", "123456789"), ("123456789 EE =", "1.2345679 08"),
        // 0 乗根、「(」の直後の演算子、変換の半径と保留の段数、π/2 の正接
        ("1 INV ^ 0 =", "1.!"), ("0 INV ^ 0 =", "1.!"), ("1 neg INV ^ 0 =", "1.!"), ("5 INV ^ 0 =", "9.9999999 99!"),
        ("5 + ( * 3 ) =", "20.!"), ("5 + ( CE * 3 ) =", "20."), ("5 + ( INV ^ 3 ) =", "6.709975947!"),
        ("1 EE 50 xt 0 INV PR", "0. 00"), ("2 EE 50 xt 0 INV PR", "0. 00!"), ("0 INV PR", "0."),
        ("1 + ( 1 + ( 1 + ( 1 + ( 1 + 47.0031 DMS", "47.0031!"), ("Rad pi / 2 = tan", "9.9999999 99!"), ("Rad pi * 5 / 2 = tan", "9.9999999 99!"),
        ("Rad 1.5707963 tan", "37320539.63"),
        // Ind の指す先が無ければ止まる
        ("75 STO 09 LRN Lbl A 1 Dsz Ind 09 B 5 rs Lbl B 6 rs LRN CLR A", "1.!"),
        // 印字の準備は小数部を捨てる
        ("3.7 Op 01", "3."), ("3.7 Op 05", "3."), ("3.7 Op 06", "3.7"),
    ]) func reviewFindings(_ keys: String, _ expected: String) {
        #expect(Calculator().keys(keys) == expected)
    }

    /// 58C で小数部を捨てるのは Op 01〜04 だけ（PP VI-8）
    @Test func fractionKeptOn58C() {
        #expect(Calculator(model: .m58C).keys("3.7 Op 04") == "3.")
        #expect(Calculator(model: .m58C).keys("3.7 Op 05") == "3.7")
    }

    /// 平均に比べてばらつきが小さくても、標準偏差と相関係数の桁が落ちないこと（PP V-34、V-36）
    @Test func spreadKeepsDigits() {
        let calc = Calculator()
        calc.keys("101.3 xt 609 S+ 103.7 xt 626 S+ 98.6 xt 586 S+ 99.9 xt 594 S+ 97.2 xt 579 S+ 100.1 xt 605 S+ INV mean")
        #expect(calc.keys("xt") == "2.240238083")
        #expect(Calculator().keys("1 xt 1234.5 S+ 2 xt 1234.6 S+ 3 xt 1234.8 S+ Op 13 Fx 5") == "0.98198")
    }

    /// 停止中にライブラリを使っても、R/S を2回押すと本体の続きが動くこと（PP V-43）
    @Test func resumeAfterLibrary() {
        let calc = Calculator(module: .master)
        calc.keys("LRN Lbl A 1 rs 2 rs Lbl B C 9 rs Lbl C 4 rs INV SBR LRN A")
        #expect(calc.keys("2 Pgm 24 A rs") == "5.08")
        #expect(calc.program == 0)
        #expect(calc.keys("rs") == "2.")
        // サブルーチンの中で止まっていたら、呼び出し元へ戻る。
        #expect(calc.keys("B") == "4.")
        #expect(calc.keys("2 Pgm 24 A rs rs") == "9.")
    }

    /// Pgm の直後の R/S が、次に押したキーの行き先を変えないこと
    @Test func stopAfterPgm() {
        #expect(Calculator(module: .master).keys("LRN Lbl A 2 Pgm 24 rs Lbl B 7 rs LRN A B") == "7.")
    }

    /// 2nd CLR と 2nd INV は、書き込み中は 20 と 27 になる（PP V-49）
    @Test func secondClearAndInverseCodes() {
        let calc = Calculator()
        for label in ["LRN", "2nd", "CLR", "2nd", "INV", "lnx", "CLR", "INV", "LRN"] {
            calc.press(Key.rows.joined().first { $0.label == label }!)
        }
        #expect((0..<5).map { calc.step(at: $0) } == [20, 27, 23, 25, 22])
    }
}
