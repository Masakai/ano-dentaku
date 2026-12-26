import Testing
@testable import CalcCore

/// 期待値は別に計算した値（Python の math と数値積分）。
struct ExtraModulesTests {
    private func check(_ module: LibraryModule, _ steps: [(String, String)], setup: String = "",
                       sourceLocation: SourceLocation = #_sourceLocation) {
        let c = Calculator(module: module)
        c.keys(setup)
        for (keys, expected) in steps {
            let shown = c.keys(keys)
            #expect(shown == expected, "\(keys)", sourceLocation: sourceLocation)
        }
    }

    @Test func statistics() {
        check(.statistics, [("Pgm 01 52 A 6 B 9 C 50 D", "1."), ("E", "8.")])
        check(.statistics, [("Pgm 02 Fx 5 1.96 A", "0.02500"), (".025 B", "1.95996"), (".975 B", "-1.95996"), (".5 B", "0.00000")])
        check(.statistics, [("Pgm 03 10 A 2.228 B", ".0500117718"), ("5 A 2 B", ".1019394788"), ("1 A 1 B", "0.5")])
        check(.statistics, [("Pgm 04 Fx 8 4 A 9.488 B", "0.04999441"), ("1 A 3.841 B", "0.05001368"), ("3 A 7.815 B", "0.04999390")])
        check(.statistics, [("Pgm 05 10 A .3 B 3 C", "0.266827932"), ("3 D", ".6496107184"), ("10 D", "1.")])
    }

    @Test func investment() {
        check(.investment, [("Pgm 01 10000 A 1000 B 5 C D", "1800.00"), ("2 E", "6400.00"), ("1 A'", "3000.00"), ("2 B'", "2400.00")])
        check(.investment, [("Pgm 02 E' 1000 A 400 B B B 8 C", "30.8387949"), ("Fx 6 D", "9.701026")])
        check(.investment, [("Pgm 03 30000000 A 5000000 B 3 C 30 D", "105401.01"), ("E", "12944363.04"), ("120 A'", "19004952.21")])
    }

    @Test func surveying() {
        check(.surveying, [("Pgm 01 E' Fx 4 0 A 0 A' 0 B 100 C", "100.0000"), ("90 B 50 C", "100.0000"), ("180 B 100 C", "0.0000"),
                           ("D", "50.0000"), ("270 B 50 C D", "0.0000"), ("E", "5000.0000")])
        check(.surveying, [("Pgm 02 Fx 6 120.5 A 12.3 B C", "117.643669"), ("D", "26.080973")])
        check(.surveying, [("Pgm 03 2 A 3 neg B 200 C 100 D 100 E", "100.75"), ("E'", "80.")])
        check(.surveying, [("Pgm 04 Fx 6 300 A 40.3 B C", "110.675843"), ("D", "212.057504"), ("E", "207.670234"),
                           ("C'", "19.764198"), ("D'", "18.542599")])
    }

    @Test func navigation() {
        check(.navigation, [("Pgm 01 35.3 A 139.45 B 45 C 100 D", "36.4043"), ("E", "141.1230")])
        check(.navigation, [("Pgm 02 35.3 A 139.45 A' 37.45 B 122.3 neg B' C Fx 6", "4464.744827"), ("INV Fx D Fx 6", "54.427779")])
        check(.navigation, [("Pgm 03 35.3 A 139.45 A' 37.45 B 122.3 neg B' D Fx 6", "88.356945"), ("INV Fx C Fx 4", "4708.2973")])
        check(.navigation, [("Pgm 03 0 A 0 A' 0 B 1 B' C", "60."), ("D", "90.")])
        check(.navigation, [("Pgm 04 9 A", "6.24"), ("64 B", "22.88")])
        check(.navigation, [("Pgm 05 12 A 2.3 B C'", "30."), ("45 C B'", "3.4500"), ("A'", "18.")])
    }

    @Test func aviation() {
        check(.aviation, [("Pgm 01 Fx 6 120 A 240 B 300 C 20 D E", "248.298921"), ("E'", "108.743421")])
        check(.aviation, [("Pgm 02 Fx 4 8000 A 20 B", "10362.1174"), ("150 C", "175.5482")])
        check(.aviation, [("Pgm 03 Fx 6 120 A 30 B C", "2215.056095"), ("D", "5.249076"), ("E", "1.154701")])
        check(.aviation, [("Pgm 04 120 A 300 B", "2.3000"), ("8 C", "20."), ("36 D", "4.3000")])
    }

    @Test func leisure() {
        check(.leisure, [("Pgm 01 21 A 1 B", "1."), ("C", "19."), ("3 B", "1.")])
        check(.leisure, [("Pgm 01 21 A 1 B 3 B", "1."), ("4 B", "9.9999999 99!"), ("CE 9 A 1 B C", "7."), ("3 B C", "3."), ("3 B", "-1."), ("C", "0.")])
        check(.leisure, [("Pgm 02 E'", "500."), ("0 A", "447.5"), ("B", "-55."), ("30 A B", "-30."), ("C", "90.")])
        check(.leisure, [("Pgm 03 101.195 A 701.1977 B C", "-82."), ("D", "-90."), ("E", "87.")])
        check(.leisure, [("Pgm 04 .5 A", "0."), ("B C", "1.")])

        // 出題された答えを入れると 4、位置だけ違う並びも数えられる。
        let c = Calculator(module: .leisure)
        c.keys("Pgm 05 .3 A B D")
        let answer = c.shownText.dropLast()
        #expect(answer.count == 4 && answer.allSatisfy { "123456".contains($0) })
        #expect(c.keys("\(answer) C") == "4.")
        for (i, d) in "1234".enumerated() { c.keys("\(d) STO \(11 + i)") }
        #expect(c.keys("1234 C") == "4.")
        #expect(c.keys("4321 C") == "0.4")
        #expect(c.keys("1356 C") == "1.1")
        #expect(c.keys("1122 C") == "1.1")
        #expect(c.keys("5566 C") == "0.")
        #expect(c.keys("E") == "6.")
    }

    @Test func securities() {
        check(.securities, [("Pgm 01 Fx 6 8 A 20 B 10 C", "87.537790"), ("INV Fx D Fx 6", "10.000000")])
        check(.securities, [("Pgm 02 Fx 4 100 A 95 B .5 C 5 D 20 E A'", "9.8727"), ("B'", "2.5272"), ("C'", "0.7291")])
        check(.securities, [("Pgm 03 5 A 3 B 8 C D", "100."), ("50 E", "13.")])
    }

    @Test func business() {
        check(.business, [("Pgm 01 1200 A 500 B 12 C D", "316.227766"), ("E", "3794.733192")])
        check(.business, [("Pgm 02 10000 A 25 B 5 C D", "500."), ("600 E", "2000.")])
        check(.business, [("Pgm 03 E' .2 A 100 B", "100."), ("110 B", "102."), ("90 B", "99.6")])
        check(.business, [("Pgm 04 8 A 10 B C", "0.8"), ("D", "4."), ("E", "0.4"), ("10 A D", "9.9999999 99!")])
    }

    @Test func mathematics() {
        check(.mathematics, [("Pgm 01 360 A", "2."), ("rs", "2."), ("rs", "2."), ("rs", "3."), ("rs", "3."), ("rs", "5."), ("rs", "1.")])
        check(.mathematics, [("Pgm 01 9409 A", "97."), ("rs", "97."), ("rs", "1."), ("4 A", "2."), ("rs", "2.")])
        check(.mathematics, [("Pgm 02 1 A", "1.175201194"), ("A'", "1."), ("1 B", "1.543080635"), ("B'", "1."), ("1 C", "0.761594156"), ("C'", "1.")])
        check(.mathematics, [("Pgm 03 Fx 6 4.5 A", "11.631728"), (".5 neg A", "-3.544908"), ("10 B", "12.801827"), ("5 A", "24.000000")])
        check(.mathematics, [("Pgm 04 0 A 1 B .1 C D", "1.110341667"), ("xt", "0.1"), ("D", "1.242805142")],
              setup: "LRN Lbl A' ( RCL 01 + RCL 02 ) INV SBR LRN RST")
        check(.mathematics, [("Pgm 05 84 A 36 B C", "12."), ("D", "252.")])
        check(.mathematics, [("Pgm 06 2 A 10 B", "1010."), ("1010 C", "10."), ("8 A 511 B", "777."), ("777 C", "511.")])
    }

    @Test func electrical() {
        check(.electrical, [("Pgm 01 1000 A .01 B 1 EE 6 neg INV EE C D Fx 6", "62.831853"), ("E", "159.154943"), ("E'", "1591.549431")])
        check(.electrical, [("Pgm 02 E' Fx 6 100 A 50 A' B", "100.000000"), ("0 A 200 neg A' C", "123.076923"), ("xt", "-15.384615"),
                            ("D", "124.034735"), ("E", "-7.125016")])
        check(.electrical, [("Pgm 03 Fx 6 10000 A 1 EE 8 neg INV EE B C", "1591.549431"), ("3000 D", "-6.583031"), ("3000 E", "-62.053313")])
        check(.electrical, [("Pgm 04 12 A 3 B C'", "4."), ("D'", "36."), ("2 B 8 C A'", "16.")])
        check(.electrical, [("Pgm 05 10 A", "20."), ("A'", "10."), ("100 B", "20."), ("30 C", "1."), ("C'", "30.")])
    }

    @Test func agriculture() {
        check(.agriculture, [("Pgm 01 44 A 8 B 17 C 100 D", "25."), ("E", "75."), ("50 C 100 D", "9.9999999 99!")])
        check(.agriculture, [("Pgm 02 1226.2026 A", "0."), ("B", "1005.2027"), ("C", "419.2027"), ("D", "525.2027"), ("E", "1201.2027"),
                             ("300 neg A'", "301.2026"), ("6 A'", "101.2027"), ("228.2024 A 1 A'", "229.2024")])
        check(.agriculture, [("Pgm 03 250 A 40 B 80 C D", "125."), ("2 E", "250.")])
        check(.agriculture, [("Pgm 04 1000 A 20 B 15 C D Fx 4", "941.1765")])
    }

    @Test func rpn() {
        check(.rpn, [("Pgm 01 D' 3 A 4 B", "7."), ("5 D", "35."), ("E'", "5."), ("A'", "35.")])
        // 3 4 5 + × ＝ 27、続けて 3 4 + 5 6 + × ＝ 77
        check(.rpn, [("Pgm 01 D' 3 A 4 A 5 B D", "27."), ("3 A 4 B 5 A 6 B D", "77.")])
        check(.rpn, [("Pgm 01 D' 1 A 2 A 3 A 4 B'", "3."), ("B'", "2."), ("B'", "1."), ("B'", "4.")])
        check(.rpn, [("Pgm 01 D' 2 A 10 C'", "1024."), ("4 E", "256."), ("56 C", "200.")])
    }

    // MARK: 例にない入力で見つかった誤り（1.1.2 で修正）

    @Test func statisticsWideRange() {
        // 確率が 0 と 1 の間にない
        for p in ["0", "1", "1.5", ".2 neg"] { check(.statistics, [("Pgm 02 \(p) B", "9.9999999 99!")]) }
        // 大きな χ²、大きな自由度、範囲外
        check(.statistics, [("Pgm 04 1 A 70 B", "5.9304459-17"), ("10 A 100 B", "5.449702-17"), ("120 A 146.57 B", ".0499845964"),
                            ("0 A", "9.9999999 99!")])
        check(.statistics, [("Pgm 05 100 A .9 B 95 C", ".0338658038"), ("100 A .95 B 95 C", ".1800178273"),
                            ("7 A 1 B 7 C", "1."), ("6 D", "0."), ("0 B 0 C", "1."), ("8 D", "1."), ("8 C", "0."),
                            ("10 A .3 B 2.5 D", "0.!"), ("CE 1 neg D", "0.!")])
    }

    @Test func surveyingKeepsMinutesUnderFix() {
        check(.surveying, [("Pgm 01 E' Fx 2 0 A 0 A' 45.3045 B 1000 C", "700.75")])
        check(.surveying, [("Pgm 02 Fx 2 1000 A 12.3045 B C", "976.25")])
        check(.surveying, [("Pgm 04 Fx 2 300 A 40.3045 B D", "212.12")])
    }

    @Test func navigationAcrossDateLine() {
        check(.navigation, [("Pgm 01 10 A 179.3 B 90 C 100 D E", "-178.4827")])
        check(.navigation, [("Pgm 01 10 neg A 179.3 neg B 270 C 100 D E", "178.4827")])
        check(.navigation, [("Pgm 01 89.3 A 0 B 45 C 60 D", "9.9999999 99!")])
    }

    @Test func unsolvableWind() {
        check(.aviation, [("Pgm 01 50 A 0 B 90 C 60 D E", "1.2!")])
        check(.aviation, [("Pgm 01 0 A 30 B 90 C 60 D E", "0.!")])
    }

    @Test func inverseSinhOfNegative() {
        check(.mathematics, [("Pgm 02 1000000 neg A'", "-14.50865774"), ("1000000 A'", "14.50865774"), ("0 A'", "0.")])
    }

    /// 全モジュールの全キーが、適当な入力でも止まることを確かめる。
    @Test func everyKeyStops() {
        for module in LibraryModule.all {
            for (n, program) in module.programs.enumerated() {
                for key in ["A", "B", "C", "D", "E", "A'", "B'", "C'", "D'", "E'"] {
                    let c = Calculator(module: module)
                    c.keys("Pgm \(n + 1 < 10 ? "0" : "")\(n + 1) 3 \(key)")
                    #expect(!c.running, "\(module.name) \(program.title) \(key)")
                }
            }
        }
        #expect(LibraryModule.all.map(\.id) == Array(1...13))
    }
}
