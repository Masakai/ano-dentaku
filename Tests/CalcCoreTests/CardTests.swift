import Testing
@testable import CalcCore

struct CardTests {
    private func recorded(_ keys: String = "LRN Lbl A + 1 = rs LRN 1 Write") -> Card {
        let c = Calculator()
        c.keys(keys)
        return c.insert(Card(), side: 0)
    }

    @Test func writeAndRead() {
        let w = Calculator()
        w.keys("LRN Lbl A + 1 = rs LRN 1 Write")
        #expect(w.display == "")
        let card = w.insert(Card(), side: 0)
        #expect(w.shownText == "1.")
        #expect(card.sides[0]?.bank == 1)
        let r = Calculator()
        _ = r.insert(card, side: 0)
        #expect(r.shownText == "1.")
        #expect(r.keys("4 A") == "5.")
    }

    @Test func dataBank() {
        let w = Calculator()
        w.keys("12.5 neg STO 00 3 EE 45 neg STO 29 4 INV EE Write")
        let card = w.insert(Card(), side: 1)
        let r = Calculator()
        _ = r.insert(card, side: 1)
        #expect(r.keys("RCL 00") == "-12.5")
        #expect(r.keys("RCL 29") == "3.-45")
    }

    @Test func rejects() {
        let card = recorded()
        // 未記録の面
        let c = Calculator()
        _ = c.insert(card, side: 1)
        #expect(c.shownText == "0.!")
        // バンク番号違い
        c.keys("CLR 2")
        _ = c.insert(card, side: 0)
        #expect(c.shownText == "1.!")
        // 区分違い
        c.keys("CLR 5 Op 17 CLR")
        _ = c.insert(card, side: 0)
        #expect(c.shownText == "1.!")
        // 負の番号を出しておくと、区分が違っても指定バンクに読み込む。
        c.keys("CLR 2 neg")
        _ = c.insert(card, side: 0)
        #expect(c.shownText == "1.")
        #expect(c.step(at: 240) == 76)
        // 対象外の数
        c.keys("CLR 17")
        _ = c.insert(card, side: 0)
        #expect(c.shownText == "17.!")
        // 58C にはカードリーダーがない。
        let m = Calculator(model: .m58C)
        _ = m.insert(card, side: 0)
        #expect(m.shownText == "0.")
    }

    @Test func protection() {
        let card = recorded("LRN Lbl A + 1 = rs LRN 1 neg Write")
        #expect(card.sides[0]?.protected == true)
        let c = Calculator()
        _ = c.insert(card, side: 0)
        #expect(c.shownText == "-1.")
        #expect(c.keys("4 A") == "5.")
        c.keys("LRN")
        #expect(!c.learning)
        #expect(c.keys("CLR 1 Write") == "")
        #expect(c.insert(Card(), side: 0).isBlank)
        c.keys("CLR CP LRN")
        #expect(c.learning)
    }

    @Test func readInsideProgram() {
        let w = Calculator()
        w.keys("42 STO 01 4 Write")
        let data = w.insert(Card(), side: 0)
        let c = Calculator()
        c.keys("LRN Lbl A 4 INV Write RCL 1 rs LRN A")
        #expect(c.waitingForCard)
        _ = c.insert(data, side: 0)
        c.run()
        #expect(c.shownText == "42.")
    }

    @Test func validity() {
        #expect(Card.samples.allSatisfy { $0.isValid })
        #expect(Card().isValid)
        var card = recorded()
        card.sides[0]?.steps.removeLast()
        #expect(!card.isValid)
        card = recorded()
        card.sides[0]?.bank = 5
        #expect(!card.isValid)
        card = Card(labels: ["A"])
        #expect(!card.isValid)
    }
}
