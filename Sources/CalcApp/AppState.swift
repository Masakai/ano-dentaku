import AppKit
import CalcCore
import Observation
import UniformTypeIdentifiers

enum Panel: String, CaseIterable {
    case cards = "カード", module = "モジュール", printer = "プリンター"
}

/// 計算機本体と画面をつなぐ。本体は監視対象ではないので、操作のたびに refresh で表示用の値を写す。
@MainActor @Observable
final class AppState {
    @ObservationIgnored private(set) var calc: Calculator
    @ObservationIgnored private var runner: Task<Void, Never>?

    private(set) var display = ""
    private(set) var flashing = false
    private(set) var isOn = true
    private(set) var second = false
    private(set) var inverse = false
    private(set) var model = Model.m59
    private(set) var moduleID: Int?
    private(set) var program = 0
    private(set) var waitingForCard = false
    private(set) var waitingToWrite = false
    private(set) var tape: [String] = []
    private(set) var printerAttached = true
    private(set) var tracing = false

    var cards: [Card]
    var selection: Card.ID?
    /// 選んだカードで、読み取り側（左）に向けている面
    var side = 0
    /// ラベル窓に置いたカード
    private(set) var windowCard: Card.ID?
    /// スロットを通過中のカードと、その進み具合（0〜1）
    private(set) var passing: Card?
    var progress = 0.0

    var panel = Panel.cards
    var slow = false
    /// 実機の気まぐれをまねて、たまにカードを読み損なう
    var misreads = false
    /// 保存や復元がうまくいかなかったことを利用者に知らせる文
    var notice: String?
    @ObservationIgnored private(set) var saveFailed = false

    /// 保存する内容。カード、差しているモジュール、機種、58C のメモリ
    private struct Saved: Codable {
        /// 形式の版。内容の意味を変えたら上げる。1.1.1 までのファイルにはなく、1 とみなす。
        static let currentVersion = 1
        var version: Int? = currentVersion
        var model: Model
        var module: Int?
        var memory: ConstantMemory
        var cards: [Card]
        /// 1.1.1 までのファイルにはない
        var misreads: Bool?
        /// 1.1.1 までのファイルにはない。なければつないだ状態とする
        var printerAttached: Bool?
    }

    private let file: URL
    /// カードがスロットを通り抜けるまでの時間
    private let travelTime: Duration
    /// 読み損なう割合
    private let misreadRate: Double

    /// 引数はテストで差し替えるためのもの
    init(file: URL = .applicationSupportDirectory.appending(path: "AnoDentaku/state.json"), travelTime: Duration = .milliseconds(1300),
         misreadRate: Double = 1.0 / 30) {
        self.file = file
        self.travelTime = travelTime
        self.misreadRate = misreadRate
        if let data = try? Data(contentsOf: file), let saved = try? JSONDecoder().decode(Saved.self, from: data),
           saved.version ?? 1 <= Saved.currentVersion, saved.cards.allSatisfy({ $0.isValid }),
           saved.module == nil || LibraryModule.all.contains(where: { $0.id == saved.module }),
           saved.model == .m59 || saved.memory.isValid(for: saved.model) {
            calc = Calculator(model: saved.model, module: LibraryModule.all.first { $0.id == saved.module })
            if saved.model == .m58C { calc.restore(saved.memory) }
            cards = saved.cards
            misreads = saved.misreads ?? false
            calc.printerAttached = saved.printerAttached ?? true
        } else {
            // 読めない保存ファイルは上書きせず、別名で残す。
            let broken = file.deletingLastPathComponent().appending(path: "state-broken-\(Int(Date.now.timeIntervalSince1970)).json")
            if (try? FileManager.default.moveItem(at: file, to: broken)) != nil {
                notice = "保存ファイルを読めなかったため、初期状態で始めました。元のファイルは \(broken.path(percentEncoded: false)) に残しています。"
            }
            calc = Calculator(module: .master)
            cards = Card.samples + (1...3).map { _ in Card() }
        }
        selection = cards.first?.id
        refresh()
    }

    func save() {
        let saved = Saved(model: calc.model, module: calc.module?.id, memory: calc.constantMemory, cards: cards, misreads: misreads,
                          printerAttached: calc.printerAttached)
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(saved).write(to: file, options: .atomic)
            saveFailed = false
        } catch {
            // ほかのアプリに移るたびに保存するので、続けて失敗しても知らせるのは最初の1回だけにする。
            if !saveFailed { notice = "カードと設定を保存できませんでした。\(error.localizedDescription)" }
            saveFailed = true
        }
    }

    private func refresh() {
        display = calc.display
        flashing = calc.flashing
        isOn = calc.isOn
        second = calc.second
        inverse = calc.inverse
        model = calc.model
        moduleID = calc.module?.id
        program = calc.program
        waitingForCard = calc.waitingForCard
        waitingToWrite = calc.waitingToWrite
        // 上限の2000行に達すると行数は変わらないので、中身で比べる。
        if tape != calc.tape { tape = calc.tape }
        printerAttached = calc.printerAttached
        tracing = calc.tracing
    }

    // MARK: 本体の操作

    func press(_ key: Key) {
        calc.press(key)
        update()
    }

    /// 表示を写し、プログラムが動き出していれば止まるまで進める。
    private func update() {
        refresh()
        guard calc.running, runner == nil else { return }
        runner = Task {
            while calc.running {
                // 遅い方は 1/50 秒に1命令。実機の平均的な速さに近づけた目安の値
                calc.run(limit: slow ? 1 : 5_000)
                refresh()
                try? await Task.sleep(for: calc.pauseRequested ? .milliseconds(500) : .milliseconds(slow ? 20 : 8))
                calc.pauseRequested = false
            }
            runner = nil
            refresh()
        }
    }

    func togglePower() {
        if calc.isOn { calc.powerOff() } else { calc.powerOn() }
        windowCard = calc.isOn ? windowCard : nil
        refresh()
    }

    func change(model: Model) {
        guard model != calc.model else { return }
        calc.changeModel(model)
        windowCard = nil
        refresh()
    }

    func insert(module: LibraryModule?) {
        calc.insertModule(module)
        refresh()
    }

    func select(program n: Int) {
        // 2nd が先に押されていれば、もう一度押して取り消さない。
        for label in (calc.second ? [] : ["2nd"]) + ["LRN", "\(n / 10)", "\(n % 10)"] {
            calc.press(Key.rows.joined().first { $0.label == label }!)
        }
        refresh()
    }

    /// 表示中の数をクリップボードに入れる。指数表示は 1.5e-07 の形にする。
    func copyDisplay() {
        guard calc.isOn, !calc.learning, !calc.running else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(plainNumber(calc.display), forType: .string)
    }

    // MARK: プリンター

    func cutTape() {
        calc.clearTape()
        refresh()
    }

    func copyTape() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(tape.joined(separator: "\n"), forType: .string)
    }

    func attachPrinter(_ on: Bool) {
        calc.printerAttached = on
        refresh()
    }

    func trace(_ on: Bool) {
        calc.tracing = on
        refresh()
    }

    func advancePaper() {
        calc.advancePaper()
        refresh()
    }

    /// PRINT ボタン。手操作の 2nd Prt と同じ（PP VI-2）。
    func printDisplay() {
        guard calc.isOn, !calc.running, !calc.learning, !calc.waitingForCard else { return }
        let keys = Key.rows.joined()
        if !calc.second { calc.press(keys.first { $0.label == "2nd" }!) }
        press(keys.first { $0.label2 == "Prt" }!)
    }

    // MARK: カード

    var selected: Card? { cards.first { $0.id == selection } }

    /// ラベル窓の内容。ライブラリを選んでいる間はそのプログラムのラベルを見せる。
    var windowLabel: (title: String, labels: [String], labels2: [String])? {
        if program > 0, let p = calc.module?.programs[program - 1] {
            return (String(format: "%02d  ", program) + p.title, p.labels, p.labels2)
        }
        return cards.first { $0.id == windowCard }.map { ($0.title, $0.labels, $0.labels2) }
    }

    /// カードを読み書きできる状態か。通り終わったときにも調べ直す。
    private var acceptsCard: Bool { isOn && model.hasCardReader && !calc.running && !calc.learning }

    var canPassCard: Bool { acceptsCard && passing == nil }

    /// 差し込むと、記録済みの面を上書きするか。
    var willOverwrite: Bool { waitingToWrite && selected?.sides[side] != nil }

    /// 選んだカードをスロットに通す。通り終わったところで読み書きの結果が表示される。
    func passCard() async {
        guard canPassCard, let card = selected else { return }
        // 面と読み書きの別は、差し込んだときのものを使う。
        let side = side, writing = calc.waitingToWrite
        passing = card
        progress = 0
        try? await Task.sleep(for: .milliseconds(30))
        progress = 1
        try? await Task.sleep(for: travelTime)
        passing = nil
        // 通っている間に、カードが捨てられたり、本体の状態や読み書きの別が変わったりしたら、何もしない。
        guard let index = cards.firstIndex(where: { $0.id == card.id }), acceptsCard, calc.waitingToWrite == writing else { return }
        if misreads, !writing, Double.random(in: 0..<1) < misreadRate {
            // 未記録のカードを通したことにして点滅させる。手持ちのカードとメモリは変わらない。
            _ = calc.insert(Card(), side: side)
        } else {
            cards[index] = calc.insert(cards[index], side: side)
        }
        windowCard = card.id
        save()
        update()
    }

    /// 選んだカードをファイルに書き出す。
    func exportSelected() {
        guard let card = selected else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = card.title.isEmpty ? "カード" : card.title
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try JSONEncoder().encode(card).write(to: url, options: .atomic) } catch { NSAlert(error: error).runModal() }
    }

    /// 書き出したカードのファイルを取り込み、手持ちに加える。
    func importCard() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if !addCard(from: url) {
            let alert = NSAlert()
            alert.messageText = "カードとして読み込めないファイルです。"
            alert.informativeText = url.lastPathComponent
            alert.runModal()
        }
    }

    /// ファイルのカードを手持ちに加える。カードとして読めなければ false を返す。
    func addCard(from url: URL) -> Bool {
        // カードは数 KB なので、1 MB を超えるファイルは読まない。
        guard let data = try? FileHandle(forReadingFrom: url).read(upToCount: 1_000_001), data.count <= 1_000_000,
              var card = try? JSONDecoder().decode(Card.self, from: data), card.isValid else {
            return false
        }
        card.id = UUID()
        cards.append(card)
        selection = card.id
        save()
        return true
    }

    func addBlankCard() {
        let card = Card()
        cards.append(card)
        selection = card.id
    }

    func discardSelected() {
        cards.removeAll { $0.id == selection }
        selection = cards.first?.id
        save()
    }

    /// 付属カードのうち、手元からなくなったものを補う。
    func restoreSamples() {
        for sample in Card.samples where !cards.contains(where: { $0.title == sample.title }) { cards.append(sample) }
    }
}
