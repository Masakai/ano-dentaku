@testable import CalcApp
@testable import CalcCore
import Foundation
import Testing

/// 画面とエンジンをつなぐ AppState のテスト。保存先は毎回新しい一時フォルダにする。
@MainActor @Suite struct AppStateTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "AnoDentakuTests-\(UUID().uuidString)")
    private var file: URL { folder.appending(path: "state.json") }

    init() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    private func makeState(travelTime: Duration = .zero) -> AppState { AppState(file: file, travelTime: travelTime) }

    private func press(_ state: AppState, _ keys: String) {
        for label in keys.split(separator: " ") { state.press(Key.rows.joined().first { $0.label == label }!) }
    }

    /// 条件が満たされるまで最長5秒待つ。
    private func wait(until condition: () -> Bool) async {
        for _ in 0..<500 where !condition() { try? await Task.sleep(for: .milliseconds(10)) }
        #expect(condition())
    }

    // MARK: 保存

    @Test func firstLaunch() {
        let state = makeState()
        #expect(state.model == .m59)
        #expect(state.moduleID == 1)
        #expect(state.cards.count == Card.samples.count + 3)
    }

    @Test func constantMemorySurvivesRelaunch() {
        let first = makeState()
        first.change(model: .m58C)
        press(first, "4 2 STO 0 5")
        first.save()
        let second = makeState()
        #expect(second.model == .m58C)
        press(second, "RCL 0 5")
        #expect(second.display == "42.")
    }

    @Test func m59ForgetsMemoryButKeepsCards() {
        let first = makeState()
        press(first, "4 2 STO 0 5")
        first.cards[0].title = "書き換えた題名"
        first.save()
        let second = makeState()
        press(second, "RCL 0 5")
        #expect(second.display == "0.")
        #expect(second.cards == first.cards)
    }

    /// 読めない保存ファイルは別名で残り、初期状態で始まること
    @Test func brokenFileIsKept() throws {
        try Data("{broken".utf8).write(to: file)
        let state = makeState()
        #expect(state.cards.count == Card.samples.count + 3)
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        #expect(names.count == 1)
        #expect(names[0].hasPrefix("state-broken-"))
    }

    @Test func malformedCardInFileIsRejected() {
        let first = makeState()
        first.cards[0].labels = []
        first.save()
        #expect(makeState().cards.allSatisfy { $0.isValid })
    }

    // MARK: カード

    @Test func readingCard() async {
        let state = makeState()
        state.selection = state.cards.first { $0.title == "二次方程式" }!.id
        await state.passCard()
        #expect(state.display == "1.")
        #expect(state.windowLabel?.title == "二次方程式")
        #expect(state.passing == nil)
    }

    @Test func writingCardIsSaved() async {
        let state = makeState()
        state.selection = state.cards.last!.id
        press(state, "1 2nd R/S")
        #expect(state.waitingToWrite)
        await state.passCard()
        #expect(state.cards.last!.sides[0]?.bank == 1)
        #expect(makeState().cards.last!.sides[0]?.bank == 1)
    }

    /// 通過中に捨てたカードの代わりに、別のカードへ書き込まないこと
    @Test(arguments: [0, 7]) func discardingPassingCard(_ index: Int) async {
        let state = makeState(travelTime: .milliseconds(300))
        state.selection = state.cards[index].id
        press(state, "1 2nd R/S")
        let pass = Task { await state.passCard() }
        await wait { state.passing != nil }
        state.discardSelected()
        let rest = state.cards
        await pass.value
        #expect(state.passing == nil)
        #expect(state.cards == rest)
    }

    @Test func m58CRejectsCards() async {
        let state = makeState()
        state.change(model: .m58C)
        #expect(!state.canPassCard)
        await state.passCard()
        #expect(state.windowLabel == nil)
    }

    @Test func importingCard() throws {
        let state = makeState()
        let source = Card.samples[0]
        let url = folder.appending(path: "card.json")
        try JSONEncoder().encode(source).write(to: url)
        let count = state.cards.count
        #expect(state.addCard(from: url))
        #expect(state.cards.count == count + 1)
        #expect(state.cards.last!.sides == source.sides)
        #expect(state.cards.last!.id != source.id)
        #expect(state.selection == state.cards.last!.id)
    }

    @Test func importRejectsBadFiles() throws {
        let state = makeState()
        let count = state.cards.count
        let url = folder.appending(path: "card.json")
        #expect(!state.addCard(from: url))
        try Data("{}".utf8).write(to: url)
        #expect(!state.addCard(from: url))
        // 形は正しいが、1 MB を超えるもの
        try JSONEncoder().encode(Card(note: String(repeating: "a", count: 1_000_001))).write(to: url)
        #expect(!state.addCard(from: url))
        #expect(state.cards.count == count)
    }

    // MARK: 実行と印字

    /// 上限の2000行に達した後も、新しい印字が画面に届くこと
    @Test func tapeKeepsUpdatingAtLimit() async {
        let state = makeState()
        // + 1 = Prt RST をくり返すプログラム
        press(state, "LRN + 1 = 2nd +/− RST LRN RST R/S")
        await wait { state.tape.count == 2000 }
        let last = state.tape.last
        await wait { state.tape.last != last }
        press(state, "R/S")
        await wait { state.display != "[" }
        #expect(state.tape.count == 2000)
        state.cutTape()
        #expect(state.tape.isEmpty)
    }

    @Test func selectingLibraryProgram() {
        let state = makeState()
        state.select(program: 16)
        #expect(state.program == 16)
        #expect(state.windowLabel?.title.hasPrefix("16") == true)
    }
}
