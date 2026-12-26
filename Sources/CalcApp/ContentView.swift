import CalcCore
import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        @Bindable var state = state
        HStack(alignment: .top, spacing: 0) {
            CalculatorView()
            VStack(spacing: 12) {
                Picker("パネル", selection: $state.panel) {
                    ForEach(Panel.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                switch state.panel {
                case .cards: CardPanel()
                case .module: ModulePanel()
                case .printer: PrinterPanel()
                }
            }
            .padding(16)
            .frame(width: 400)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(.background)
        }
        .frame(height: 790)
        .background(Color(red: 0.72, green: 0.63, blue: 0.48))
        .alert("お知らせ", isPresented: Binding(get: { state.notice != nil }, set: { if !$0 { state.notice = nil } })) {
        } message: {
            Text(state.notice ?? "")
        }
    }
}

struct CardPanel: View {
    @Environment(AppState.self) private var state
    @State private var confirmingDiscard = false
    @State private var confirmingOverwrite = false

    var body: some View {
        @Bindable var state = state
        ScrollView {
            VStack(spacing: 8) {
                ForEach(state.cards) { card in
                    Button { state.selection = card.id } label: {
                        CardView(card: card, side: card.id == state.selection ? state.side : 0)
                            .padding(3)
                            .overlay(RoundedRectangle(cornerRadius: 6)
                                .stroke(card.id == state.selection ? Color.accentColor : .clear, lineWidth: 2))
                            .opacity(card.id == state.passing?.id ? 0.3 : 1)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(card.id == state.selection ? .isSelected : [])
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .frame(maxHeight: 330)

        HStack {
            Button("ブランクを足す") { state.addBlankCard() }
            Button("付属カードを補う") { state.restoreSamples() }
            Spacer()
            Button("捨てる", role: .destructive) { confirmingDiscard = true }
                .disabled(state.selected == nil)
                .confirmationDialog("このカードを捨てますか？", isPresented: $confirmingDiscard) {
                    Button("捨てる", role: .destructive) { state.discardSelected() }
                } message: {
                    Text("記録した内容は元に戻せません。")
                }
        }
        .controlSize(.small)

        Divider()
        HStack {
            Picker("読ませる面", selection: $state.side) {
                Text("1面").tag(0)
                Text("2面").tag(1)
            }
            .pickerStyle(.segmented)
            .fixedSize()
            .accessibilityLabel("読ませる面")
            .disabled(state.passing != nil)
            Button(state.waitingToWrite ? "差し込んで書き込む" : "差し込んで読み込む", systemImage: "arrow.left.to.line") {
                if state.willOverwrite { confirmingOverwrite = true } else { Task { await state.passCard() } }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!state.canPassCard || state.selected == nil)
            .accessibilityIdentifier("insertCard")
            .confirmationDialog("記録済みの面に上書きしますか？", isPresented: $confirmingOverwrite) {
                Button("上書きする", role: .destructive) { Task { await state.passCard() } }
            } message: {
                Text("前の記録は元に戻せません。")
            }
        }
        Text(state.model == .m59
             ? "読み込み：CLR を押して差し込む。書き込み：バンク番号（1〜4）2nd Write の後に差し込む。\n電源を切るかアプリを終了すると本体のメモリは消えるので、残すものはカードに書く。"
             : "Ano Dentaku 58C にはカードリーダーがありません。")
            .font(.caption).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)

        if let index = state.cards.firstIndex(where: { $0.id == state.selection }) {
            CardEditor(card: $state.cards[index])
        }
    }
}

/// カードの記入欄に書き込む。磁気の内容は変わらない。
struct CardEditor: View {
    @Binding var card: Card

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            TextField("題名", text: $card.title).accessibilityLabel("題名")
            Grid(horizontalSpacing: 4, verticalSpacing: 4) {
                fields($card.labels2, "'")
                fields($card.labels, "")
            }
            TextEditor(text: $card.note)
                .frame(height: 74)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(.separator))
                .accessibilityLabel("メモ")
        }
        .textFieldStyle(.roundedBorder)
        .font(.caption)
    }

    private func fields(_ texts: Binding<[String]>, _ mark: String) -> some View {
        GridRow {
            ForEach(0..<5, id: \.self) { i in
                let key = ["A", "B", "C", "D", "E"][i] + mark
                TextField(key, text: texts[i]).accessibilityLabel("\(key) の記入欄")
            }
        }
    }
}

struct ModulePanel: View {
    @Environment(AppState.self) private var state
    @State private var shown = 1

    var body: some View {
        let module = LibraryModule.all.first { $0.id == shown }!
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Picker("モジュール", selection: $shown) {
                    ForEach(LibraryModule.all) { Text("\($0.id). \($0.name)").tag($0.id) }
                }
                Button(state.moduleID == shown ? "装着中" : "差し替える") { state.insert(module: module) }
                    .disabled(state.moduleID == shown)
                    .accessibilityIdentifier("insertModule")
                Button("抜く") { state.insert(module: nil) }.disabled(state.moduleID == nil)
            }
            Text(shown == 1
                 ? "実物の Master Library と同じキー操作で使えます。プログラムは書き下ろしです。"
                 : "独自に作ったモジュールです。実物とはプログラムもキーの割り当ても異なります。")
                .font(.caption).foregroundStyle(.secondary)
            Text("差し替えると電源を入れ直します。59 はメモリが消えます。").font(.caption).foregroundStyle(.secondary)
            List(module.programs.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(String(format: "%02d", i + 1)).monospacedDigit().foregroundStyle(.secondary)
                        Text(module.programs[i].title).bold()
                        Spacer()
                        Button("選ぶ") { state.select(program: i + 1) }
                            .controlSize(.small)
                            .disabled(state.moduleID != shown || !state.isOn)
                            .accessibilityLabel("\(module.programs[i].title)を選ぶ")
                    }
                    Text(module.programs[i].usage).font(.caption).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 2)
            }
        }
        .onAppear { shown = state.moduleID ?? 1 }
    }
}

struct PrinterPanel: View {
    @Environment(AppState.self) private var state

    var body: some View {
        HStack {
            Toggle("つなぐ", isOn: Binding(get: { state.printerAttached }, set: { state.attachPrinter($0) }))
                .toggleStyle(.switch)
                .accessibilityLabel("プリンターをつなぐ")
            Spacer()
            Button("コピー") { state.copyTape() }.disabled(state.tape.isEmpty)
            Button("紙を切る") { state.cutTape() }.disabled(state.tape.isEmpty)
        }
        .controlSize(.small)
        HStack {
            Button("PRINT") { state.printDisplay() }
                .help("表示中の数を印字する（2nd Prt と同じ）")
            Button("ADV") { state.advancePaper() }
                .buttonRepeatBehavior(.enabled)
                .help("紙を1行送る。押している間は送り続ける")
            Toggle("TRACE", isOn: Binding(get: { state.tracing }, set: { state.trace($0) }))
                .toggleStyle(.button)
                .help("計算を1段階ずつ印字する")
        }
        .disabled(!state.printerAttached)
        ScrollView {
            TapeView(lines: state.tape)
                .padding(14)
                .accessibilityIdentifier("tape")
        }
        .defaultScrollAnchor(.bottom)
        .frame(width: 230)
        .background(Color(red: 0.98, green: 0.97, blue: 0.93))
    }
}
