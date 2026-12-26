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

    /// 保存先のフォルダがまだない初回でも保存できること
    @Test func savesWithoutFolder() throws {
        try FileManager.default.removeItem(at: folder)
        makeState().save()
        #expect(FileManager.default.fileExists(atPath: file.path))
    }

    /// 取り込んだカードと捨てたカードが、終了を待たずに保存されること
    @Test func cardChangesAreSavedAtOnce() throws {
        let state = makeState()
        state.discardSelected()
        #expect(makeState().cards.count == state.cards.count)
        let url = folder.appending(path: "card.json")
        try JSONEncoder().encode(Card.samples[0]).write(to: url)
        #expect(state.addCard(from: url))
        #expect(makeState().cards.count == state.cards.count)
    }

    /// 読めない保存ファイルは別名で残り、初期状態で始まること
    @Test func brokenFileIsKept() throws {
        try Data("{broken".utf8).write(to: file)
        let state = makeState()
        #expect(state.cards.count == Card.samples.count + 3)
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        #expect(names.count == 1)
        #expect(names[0].hasPrefix("state-broken-"))
        #expect(state.notice?.contains(names[0]) == true)
    }

    /// 版番号のない 1.1.1 までの保存ファイルを読めること
    @Test func fileWithoutVersionIsRead() throws {
        let steps = [String](repeating: "0", count: 480).joined(separator: ",")
        try Data(#"{"model":"m58C","module":2,"memory":{"steps":[\#(steps)],"partition":4,"fix":3},"cards":[]}"#.utf8).write(to: file)
        let state = makeState()
        #expect(state.model == .m58C)
        #expect(state.moduleID == 2)
        #expect(state.display == "0.000")
        #expect(state.notice == nil)
    }

    /// 新しい版のアプリが書いた、意味の分からない保存ファイルは読まずに残すこと
    @Test func fileFromNewerVersionIsKept() throws {
        let first = makeState()
        first.change(model: .m58C)
        first.save()
        let text = try String(contentsOf: file, encoding: .utf8)
        #expect(text.contains(#""version":1"#))
        try text.replacing(#""version":1"#, with: #""version":2"#).write(to: file, atomically: true, encoding: .utf8)
        let state = makeState()
        #expect(state.model == .m59)
        #expect(state.notice != nil)
    }

    /// 保存に失敗したことを1回だけ知らせ、直った後にまた失敗したら改めて知らせること
    @Test func saveFailureIsReported() throws {
        let state = makeState()
        #expect(state.notice == nil)
        // 保存先と同じ名前のフォルダを置いて、書けなくする。
        try FileManager.default.createDirectory(at: file.appending(path: "x"), withIntermediateDirectories: true)
        state.save()
        #expect(state.notice?.hasPrefix("カードと設定を保存できませんでした") == true)
        state.notice = nil
        state.save()
        #expect(state.notice == nil)
        try FileManager.default.removeItem(at: file)
        state.save()
        #expect(makeState().notice == nil)
        try FileManager.default.removeItem(at: file)
        try FileManager.default.createDirectory(at: file.appending(path: "x"), withIntermediateDirectories: true)
        state.save()
        #expect(state.notice != nil)
    }

    @Test func malformedCardInFileIsRejected() {
        let first = makeState()
        first.cards[0].labels = []
        first.save()
        let second = makeState()
        #expect(second.cards.count == Card.samples.count + 3)
        #expect(second.cards.allSatisfy { $0.isValid })
        #expect(second.notice?.contains("state-broken-") == true)
    }

    /// 58C のメモリやモジュールの番号がおかしい保存ファイルも、黙って捨てずに残すこと
    @Test(arguments: [(479, 4, 2), (480, 7, 2), (480, 4, 99)]) func brokenMemoryIsKept(_ count: Int, _ partition: Int, _ module: Int) throws {
        let steps = [String](repeating: "0", count: count).joined(separator: ",")
        try Data(#"{"model":"m58C","module":\#(module),"memory":{"steps":[\#(steps)],"partition":\#(partition)},"cards":[]}"#.utf8).write(to: file)
        #expect(makeState().notice?.contains("state-broken-") == true)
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

    /// 読み損なうと点滅するだけで、カードもメモリも変わらず、差し込み直せば読めること
    @Test func misreading() async {
        let state = AppState(file: file, travelTime: .zero, misreadRate: 1)
        state.selection = state.cards.first { $0.title == "二次方程式" }!.id
        let cards = state.cards
        let memory = state.calc.memory
        state.misreads = true
        await state.passCard()
        #expect(state.display == "0.")
        #expect(state.flashing)
        #expect(state.cards == cards)
        #expect(state.calc.memory == memory)
        state.misreads = false
        press(state, "CLR")
        await state.passCard()
        #expect(state.display == "1.")
        #expect(!state.flashing)
    }

    /// 読み損なう設定でも、書き込みは失敗しないこと。設定は次の起動に引き継ぐこと
    @Test func misreadingDoesNotAffectWriting() async {
        let state = AppState(file: file, travelTime: .zero, misreadRate: 1)
        #expect(!state.misreads)
        state.misreads = true
        state.selection = state.cards.last!.id
        press(state, "1 2nd R/S")
        await state.passCard()
        #expect(state.display == "1.")
        #expect(state.cards.last!.sides[0]?.bank == 1)
        #expect(makeState().misreads)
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

    /// カードの通過中に keys を押したり change を行ったりしてから、通り終わるまで待つ。
    private func pass(_ state: AppState, _ change: () -> Void) async {
        let pass = Task { await state.passCard() }
        await wait { state.passing != nil }
        change()
        await pass.value
    }

    /// 通過中に面を切り替えても、差し込んだときの面に書くこと
    @Test func switchingSideWhilePassing() async {
        let state = makeState(travelTime: .milliseconds(300))
        let index = state.cards.firstIndex { $0.title == "原子量" }!
        let before = state.cards[index]
        state.selection = before.id
        press(state, "3 2nd R/S")
        await pass(state) { state.side = 1 }
        #expect(state.cards[index].sides[0]?.bank == 3)
        #expect(state.cards[index].sides[1] == before.sides[1])
    }

    /// 通過中のキー操作で、読み込みが書き込みに、書き込みが読み込みに変わらないこと
    @Test func switchingModeWhilePassing() async {
        let state = makeState(travelTime: .milliseconds(300))
        state.selection = state.cards.first { $0.title == "二次方程式" }!.id
        let cards = state.cards
        let memory = state.calc.memory
        await pass(state) { press(state, "1 2nd R/S") }
        #expect(state.cards == cards)
        #expect(state.waitingToWrite)
        await pass(state) { press(state, "R/S") }
        #expect(state.cards == cards)
        #expect(state.calc.memory == memory)
        #expect(state.windowLabel == nil)
    }

    /// 通過中に受け付けない状態になったら、カードを窓に出さないこと
    @Test(arguments: ["off", "LRN"]) func unreadableWhilePassing(_ action: String) async {
        let state = makeState(travelTime: .milliseconds(300))
        await pass(state) { action == "off" ? state.togglePower() : press(state, "LRN") }
        #expect(state.windowLabel == nil)
    }

    /// 大きな数を表示したまま通すと、下2桁の 0 が点滅すること（PP VII-3）
    @Test func hugeNumberIsRejected() async {
        let state = makeState()
        press(state, "1 EE 2 0")
        await state.passCard()
        #expect(state.calc.value == 0)
        #expect(state.flashing)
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

    /// 2nd を押した後に「選ぶ」を押しても、プログラムを書き換えないこと
    @Test func selectingLibraryProgramAfterSecond() {
        let state = makeState()
        press(state, "LRN 5 5 5 LRN RST 2nd")
        state.select(program: 16)
        #expect(state.program == 16)
        #expect(state.calc.memory.prefix(3) == [5, 5, 5])
    }

    /// SST で Pause を実行した後の R/S が、待たずに動き出すこと
    @Test func pauseInSingleStep() {
        let state = makeState()
        press(state, "LRN 2nd GTO 1 LRN RST SST")
        #expect(!state.calc.pauseRequested)
    }

    /// 印字に使う文字のすべてに字形があること
    @Test func everyCharacterHasGlyph() {
        for c in Calculator.characters where c != " " { #expect(glyphs[c]?.count == 7, "\(c)") }
        for code in 0..<100 {
            for c in symbolField(code) where c != " " { #expect(glyphs[c] != nil, "\(code) \(c)") }
        }
    }

    /// PRINT は 2nd Prt、ADV は空行。つないでいなければ印字せず、次の起動に引き継ぐこと
    @Test func printerButtons() {
        let state = makeState()
        press(state, "5 2nd")
        state.printDisplay()
        state.advancePaper()
        #expect(state.tape == ["          5.   ", ""])
        state.attachPrinter(false)
        state.printDisplay()
        #expect(state.tape.count == 2)
        state.save()
        #expect(!makeState().printerAttached)
    }

    @Test func selectingLibraryProgram() {
        let state = makeState()
        state.select(program: 16)
        #expect(state.program == 16)
        #expect(state.windowLabel?.title.hasPrefix("16") == true)
    }

    // MARK: 実行

    /// 上書きの確認は、書き込み待ちで、選んだ面に記録があるときだけ出すこと
    @Test func overwriteIsNoticed() {
        let state = makeState()
        #expect(!state.willOverwrite)
        press(state, "1 2nd R/S")
        #expect(state.willOverwrite)
        state.selection = state.cards.last!.id
        #expect(!state.willOverwrite)
    }

    @Test func runsAgainAfterStop() async {
        let state = makeState()
        press(state, "LRN + 1 = R/S RST LRN RST R/S")
        await wait { state.display == "1." }
        // 1回目の実行の後始末が終わってから、もう一度動かす。
        try? await Task.sleep(for: .milliseconds(50))
        press(state, "R/S")
        await wait { state.display == "2." }
    }

    @Test func resumesAfterWritingCard() async {
        let state = makeState()
        state.selection = state.cards.last!.id
        press(state, "LRN 1 2nd R/S + 1 = R/S LRN RST R/S")
        await wait { state.waitingToWrite }
        await state.passCard()
        await wait { state.display == "2." }
    }

    @Test func slowModeIsSlow() async {
        let state = makeState()
        state.slow = true
        press(state, "LRN + 1 = RST LRN RST R/S")
        try? await Task.sleep(for: .milliseconds(300))
        press(state, "R/S")
        #expect(state.calc.value < 20)
    }

    @Test func powerOffRemovesCardFromWindow() async {
        let state = makeState()
        await state.passCard()
        #expect(state.windowLabel != nil)
        state.togglePower()
        state.togglePower()
        #expect(state.windowLabel == nil)
    }

    @Test func traceButtonShowsItsState() {
        let state = makeState()
        state.trace(true)
        #expect(state.tracing)
    }

    @Test func printButtonDoesNotEnterProgram() {
        let state = makeState()
        press(state, "LRN")
        let memory = state.calc.memory
        state.printDisplay()
        #expect(state.calc.memory == memory)
    }
}
