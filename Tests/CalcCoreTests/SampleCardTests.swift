import Testing
@testable import CalcCore

struct SampleCardTests {
    private func load(_ title: String) -> Calculator {
        let card = Card.samples.first { $0.title == title }!
        let c = Calculator()
        for (i, side) in card.sides.enumerated() where side != nil {
            c.keys("0")
            _ = c.insert(card, side: i)
            #expect(abs(c.value) == Double(side!.bank))
            c.keys("CLR")
        }
        return c
    }

    @Test func quadratic() {
        let c = load("二次方程式")
        #expect(c.keys("1 A 3 neg B 2 C D") == "2.")
        #expect(c.keys("E") == "1.")
        #expect(c.keys("1 A 2 B 5 C D") == "-1.")
        #expect(c.keys("xt") == "2.")
        #expect(c.keys("E xt") == "-2.")
    }

    @Test func countdown() { #expect(load("秒読み").keys("3 A") == "0.") }

    @Test func primes() {
        let c = load("素数さがし")
        #expect(c.keys("0 A") == "2.")
        #expect(c.keys("rs") == "3.")
        #expect(c.keys("100 A") == "101.")
        #expect(c.keys("rs") == "103.")
        #expect(c.keys("LRN") == "103.!")
    }

    @Test func printing() {
        let c = load("九九の印字")
        c.keys("7 A")
        #expect(c.tape.count == 10)
        #expect(c.tape[8] == "         63.   ")
    }

    @Test func dataCard() {
        let c = load("原子量")
        #expect(c.keys("8 A") == "15.999")
        #expect(c.keys("20 A") == "40.078")
        #expect(c.keys("21 A") == "9.9999999 99!")
    }
}
