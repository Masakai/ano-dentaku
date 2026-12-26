import Testing
@testable import CalcCore

/// 期待値は Master Library の操作説明書の例題の数値。
struct MasterLibraryTests {
    /// 押すキーと表示の組を順に確かめる。
    private func check(_ steps: [(String, String)], setup: String = "", sourceLocation: SourceLocation = #_sourceLocation) {
        let c = Calculator(module: .master)
        c.keys(setup)
        for (keys, expected) in steps {
            let shown = c.keys(keys)
            #expect(shown == expected, "\(keys)", sourceLocation: sourceLocation)
        }
    }

    @Test func p01() {
        check([("Pgm 01 SBR =", "1."), ("SBR Write", "1."), ("SBR CLR", "0."), ("16 STO 00 5 A", "5."), ("C", "120.")])
    }

    @Test func p02() {
        check([("Pgm 02 3 A", "3."), ("1 B", "1."), ("4 rs 8 rs 2 rs 8 rs 8 rs 0 rs 0 rs 8 rs 1 rs", "1."), ("C", "96."),
               ("1 D 4 rs 4 rs 6 rs CLR E", "1."), ("1 A'", "1."), ("rs", "4."), ("rs", "-1.5"), ("rs", "-2."),
               ("1 D 12 rs 32 rs 4 rs CLR E 1 A' rs", "1."), ("rs", "1."), ("rs", "2."),
               ("CLR B'", "1."), ("1 C' rs", ".0833333333"), ("rs", ".0833333333"), ("rs", "-.1666666667"),
               ("rs", "-.0833333333"), ("rs", ".0416666667"), ("rs", ".1666666667"),
               ("rs", ".6666666667"), ("rs", "-.3333333333"), ("rs", "-.3333333333")])
    }

    @Test func p03() {
        check([("Pgm 03 2 A 3 A 1 B 2 rs 1 rs 3 rs 0 rs 0 rs 5 rs", "5."), ("1 C 4 rs 3 rs 0 rs 2 rs 1 neg rs 6 rs", "6."),
               ("1 D 2 neg D CLR E", "1."), ("1 A' rs", "-6."), ("rs", "-5."), ("rs", "3."), ("rs", "-4."), ("rs", "2."), ("rs", "-7."),
               ("1 B' 3 rs 0 rs 4 rs C'", "1."), ("1 D' rs", "-10."), ("rs", "-43.")])
    }

    @Test func p04to06() {
        check([("Pgm 04 2 A 3 A 1 A' 1 neg A'", "-1."), ("C", "5."), ("xt", "1."), ("E'", "0."),
               ("1 A' 1 neg A' E'", "0.")])
        check([("Pgm 05 2 A 3 A C", "-5."), ("xt", "12."), ("A'", "2.564949357"), ("xt", "1.965587446")])
        check([("Pgm 06 2 A 3 A B", "9.154499147"), ("xt", "-4.16890696"), ("B'", "1.141592654"), ("xt", "-3.")])
        // 逆関数と逆演算で元に戻ることを確かめる。
        check([("Pgm 04 3 A 2 A 2 A' 1 A' C C' ", "3."), ("xt", "2."), ("D E'", "0."), ("Pgm 05 5 A 2 A D C", "5."), ("xt", "2."),
               ("E E", "5."), ("A' B'", "5."), ("Pgm 06 .5 A .3 A C C'", "0.5"), ("xt", "0.3"), ("D D'", "0.5"), ("xt", "0.3")])
    }

    @Test func p07to10() {
        check([("Pgm 07 2 A 0 B 2 rs 3 neg rs 1 rs", "1."), ("2 C", "0."), ("1 neg C", "6.")])
        check([("Pgm 08 Rad 3 neg A", "-3."), ("3 B .5 C .01 D", "0.01"), ("E", "-2.20703125"), ("E", "-0.33984375"),
               ("E", "2.69921875"), ("E", "9.9999999 99!")], setup: "LRN Lbl A' ( 4 * sin + 1 - xt CE ) INV SBR LRN RST LRN Lbl A' STO 09 ( 4 * RCL 09 sin + 1 - RCL 09 ) INV SBR LRN RST")
        check([("Pgm 09 Rad 0 A ( pi / 2 ) B 2 C", ".7853981634"), ("D", "0.604998903")],
              setup: "LRN Lbl A' ( cos + 2 ) 1/x INV SBR LRN RST")
        check([("Pgm 10 4 A 1 B 0 C 1 rs 8 rs 27 rs 64 rs 125 rs D", "156."), ("3 A", "9.9999999 99!")])
    }

    @Test func p11to14() {
        check([("Pgm 11 E' 25 A 40 B 58 C A'", "20.75095402"), ("B'", "34.53367939"), ("C'", "124.7153666")])
        check([("Pgm 11 E' ( 2 * 3 sqrt ) A 5.6 B 15.5 C D", "8.520491749"), ("B'", "25.59534103"), ("C'", "138.904659")])
        check([("Pgm 11 E' 380 A 320 B 38 C E", "234.8526873"), ("B'", "57.02134388"), ("A'", "84.97865612")])
        check([("Pgm 12 18 A 110 B 52.2 C A'", "17.8"), ("D", "55.33113168"), ("E", "46.52603423")])
        check([("Pgm 12 2.25 A 17.8 B 85.4 C B'", "76.8"), ("D", "7.165803648"), ("E", "7.336561734"), ("C'", "8.035561939")])
        check([("Pgm 13 ( 62 * pi / 180 ) A 15 B C'", "16.23156204"), ("D'", "15.45114225"), ("E", "121.7367153"), ("E'", "22.40511113"),
               ("15 B 16.23156204 C A'", "1.082104136"), ("B'", "15.")])
        check([("Pgm 14 .9081081081 neg A", ".2641419314"), ("B", ".8180894772")])
    }

    @Test func p15() {
        // 説明書の例と合うのは最初の2個（正規は1個）まで。3個目から先は漸化式を誤差なしで計算した値で確かめる。
        check([("Pgm 15 E' .32 E 1 A 10 B C", "5.87341"), ("C", "7.34635"), ("C", "3.62026"), ("C", "7.29217"), ("C", "2.16811")])
        check([("Pgm 15 E' 1 E 5.84 A 2.12 B C'", "7.8171433"), ("RCL 03", "1."), ("SBR DMS", "0.5402"), ("SBR DMS", "0.28405")])
        check([("Pgm 15 E' .32 E 1 A 10 B C C", "7.34635"), ("mean", "6.60988"), ("INV mean", "1.041525862")])
    }

    @Test func p16to17() {
        check([("Pgm 16 4 A C", "24."), ("25 A 3 B D", "13800."), ("52 A 4 B E", "270725."), ("3 A 4 B E", "9.9999999 99!")])
        check([("Pgm 17 E' 3 A", "3."), ("45 B", "45."), ("50 B", "47.5"), ("57 B", "50.66666667"), ("65 B", "57.33333333"),
               ("73 B", "65."), ("81 B", "73."), ("84 B", "79.33333333"), ("84 B", "83."), ("78 B", "82."),
               ("68 B", "76.66666667"), ("56 B", "67.33333333"), ("48 B", "57.33333333")])
    }

    @Test func p18to19() {
        check([("Pgm 18 E'", "0.00"), ("24 A ( 5.75 / 12 ) B", "0.48"), ("500 C 0 D", "560.78")])
        check([("Pgm 18 E' 13 A 1234 C 1300 D 0 B", "0.40"), ("12 A 1 C 0 D", "1.05")])
        check([("Pgm 18 1 neg A 8 B INV Fx 10 A C'", "6.710081399")])
        check([("Pgm 19 E' A' ( 4.5 * 12 ) A", "54."), ("( 5.25 / 12 ) B", "0.4375"), ("25 C", "25.00"), ("0 D", "1519.08"),
               ("120 A 0 D", "3934.42")])
        check([("Pgm 19 E' B' 10000 D 50 C 120 A 0 B", "0.7869")])
        check([("Pgm 19 E' C' ( 8.75 / 12 ) B 32000 D 360 A 0 C", "251.74"), ("240 A 0 C", "282.79")])
        check([("Pgm 19 E' D' 45000 D 2000 C 10000 E 24 A 0 B", "1.9638"), ("* 12 =", "23.5651")])
        // 求めた値から元の値に戻ることを確かめる。
        check([("Pgm 19 E' D' 45000 D 2000 C 10000 E 24 A 0 B 0 A", "24."), ("0 D", "45000.00"), ("0 E", "10000.00")])
    }

    @Test func p20to25() {
        check([("Pgm 20 601.1960 A", "0."), ("1031.1976 B", "0."), ("C", "5996."), ("1001.1976 A C", "30."), ("1207.1941 D", "1."),
               ("1332.1980 A CE", "0.")])
        check([("Pgm 21 .12345 A", "0."), ("B", "0."), ("200 C", "-1."), ("600 C", "1."), ("530 C", "0.!"), ("CE D", "3."),
               ("A'", "512."), ("B'", "768."), ("B'", "896."), ("C'", "832."), ("B'", "864."), ("C'", "848."), ("D'", "6.")])
        check([("Pgm 22 0 A'", "0.00"), ("231.70 E 231.6 B", "463.30"), ("50 B 43.10 C 18.73 C 103.79 C 10.36 C", "337.32"),
               ("B' 1732.84 E 5 C'", "5.00"), ("365 D'", "0.01"), ("10 D", "1735.22"), ("304 B", "2039.22"), ("4 D", "2040.33"),
               ("428 B 6 D", "2470.36"), ("1000 C 10 D", "1472.38"), ("A' A", "337.32")])
        check([("Pgm 23 8 A 3.2 B", "11.2000"), ("47.0031 A", "47.00861111"), ("24.4335 neg B", "22.1656"),
               ("20.3045 A 2 C", "41.0130"), ("160.8977 A", "161.5047222"), ("2 D", "80.4509")])
        check([("Pgm 24 2 A", "5.08"), ("6 B", "1.8288"), ("20 C", "18.288"), ("1000 D'", "621.3711922"), ("100 B'", "328.0839895")])
        check([("Pgm 25 410 A", "210."), ("10 B", "0.295735296"), ("35 D", "992.2333096"), ("122 E", "55.33826914"), ("100 E'", "220.4622622")])
    }

    // MARK: 例にない入力で見つかった誤り（1.1.2 で修正）

    @Test func triangleAnswers() {
        // 二辺と挟角の後の C' は角A（説明書 35、38ページ）。三辺を入れ直すと角C に戻る。
        check([("Pgm 11 E' 380 A 320 B 38 C E B'", "57.02134388"), ("C'", "84.97865612"), ("25 A 40 B 58 C C'", "124.7153666")])
        // 三角形にならない組は点滅する。
        check([("Pgm 11 E' 4.9 A 5 B 120 C D", "9.9999999 99!"), ("CE 5 A 5 B 90 C D", "9.9999999 99!")])
    }

    @Test func calledThroughPrintRoutine() {
        check([("Pgm 01 21 STO 00 .12345 A B 200 C", "-1."), ("600 C", "1."), ("530 C", "0.!"), ("CE D", "3."), ("RCL 00", "21.")])
        check([("Pgm 01 9 STO 00 Rad 0 A ( pi / 2 ) B 2 C D", "0.604998903"), ("D", "0.604998903"), ("RCL 00", "9.")],
              setup: "LRN Lbl A' ( cos + 2 ) 1/x INV SBR LRN RST")
    }

    @Test func noAnswerFlashes() {
        for keys in ["Pgm 13 1 B 3 D A'", "Pgm 13 1 C 1 D A'", "Pgm 18 E' 100 C 5 A 100 neg D 0 B", "Pgm 18 E' 100 C 200 D 0 B",
                     "Pgm 06 0 A 1 A D'", "Pgm 15 E' 124961 E 0 A 1 B C'", "Pgm 10 0 A", "Pgm 14 15.12 A",
                     "Pgm 19 E' D' 1 A 1000 D 900 C 0 B", "Pgm 19 E' A' 1 A 100 D 100 C 0 B", "Pgm 19 E' C' 24 A 1000 neg D 50 C 0 B"] {
            let c = Calculator(module: .master)
            c.keys(keys)
            #expect(c.flashing && !c.running, "\(keys)")
        }
    }

    @Test func annuityAtZeroRate() {
        check([("Pgm 19 E' C' 10 A 1000 D 100 C 0 B", "0.0000"), ("E' D' 10 A 1000 D 100 C 0 B", "0.0000")])
    }

    @Test func curveAfterOtherPrograms() {
        // ほかのプログラムが立てたフラグに左右されず、最後に入れた2つで解く。
        check([("Pgm 19 E' A' Pgm 13 10 B 25 C A'", "2.5"), ("2 A 6 C B'", "3."), ("4 B 2 A C'", "8.")])
    }

    @Test func largeCombination() {
        check([("Pgm 16 336 A 141 B E", "7.8971682 97")])
    }

    @Test func accountEdges() {
        check([("Pgm 22 B' 1000 E 6 C' 12 D' 0 D", "1000.00"), ("12 D", "1061.68"), ("0 D", "1061.68"), ("0 C' 12 D' 5 D", "1061.68"),
               ("0 E 1 D", "0.00")])
    }

    @Test func degreesCarryOver() {
        check([("Pgm 23 1 A 2 C", "2.0000"), ("A", "2."), ("1000 C", "2000.0000")])
        check([("Pgm 23 0 A .00304 B .00304 B", "0.0101")])
    }

    @Test func tangentNearRightAngle() {
        check([("Pgm 06 1.5707 A 0 A D", "10381.32742")])
    }

    @Test func calledFromProgram() {
        // 本体のプログラムからライブラリを呼ぶと、続きに戻る。
        let c = Calculator(module: .master)
        c.keys("LRN Lbl A Pgm 24 A + 1 = rs LRN")
        #expect(c.keys("2 A") == "6.08")
        #expect(c.program == 0)
    }

    @Test func download() {
        let c = Calculator(module: .master)
        c.keys("Pgm 24 Op 09 RST")
        #expect(c.keys("2 A") == "5.08")
        #expect(c.program == 0)
        #expect(c.keys("Pgm 26").hasSuffix("!"))
    }
}
