import CalcCore
import SwiftUI

@main
struct AnoDentakuApp: App {
    @State private var state = AppState()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        Window("Ano Dentaku", id: "main") {
            ContentView()
                .environment(state)
                .navigationTitle(state.model == .m59 ? "Ano Dentaku 59" : "Ano Dentaku 58C")
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    state.save()
                    guard state.saveFailed else { return }
                    state.notice = nil
                    let alert = NSAlert()
                    alert.messageText = "カードと設定を保存できませんでした。"
                    alert.informativeText = "前回保存した後の変更は残りません。"
                    alert.runModal()
                }
                // 強制終了に備え、ほかのアプリに移ったときにも保存する。
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                    state.save()
                }
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("Ano Dentaku について") { showAbout() }
            }
            CommandGroup(replacing: .newItem) {
                Button("カードを取り込む…") { state.importCard() }
                    .keyboardShortcut("o")
                Button("選んだカードを書き出す…") { state.exportSelected() }
                    .keyboardShortcut("s", modifiers: [.command, .shift])
                    .disabled(state.selected == nil)
            }
            CommandGroup(after: .pasteboard) {
                Button("表示の数をコピー") { state.copyDisplay() }
                    .keyboardShortcut("c", modifiers: [.command, .shift])
            }
            CommandMenu("電卓") {
                Picker("機種", selection: Binding(get: { state.calc.model }, set: { state.change(model: $0) })) {
                    Text("Ano Dentaku 59（カードリーダー付き）").tag(Model.m59)
                    Text("Ano Dentaku 58C（メモリ保持）").tag(Model.m58C)
                }
                .pickerStyle(.inline)
                Toggle("実機に近い速さで実行", isOn: $state.slow)
                Toggle("たまにカードを読み損なう", isOn: $state.misreads)
            }
            CommandGroup(replacing: .help) {
                Button("Ano Dentaku ヘルプ") { openWindow(id: "help") }
                    .keyboardShortcut("?")
            }
        }
        Window("Ano Dentaku ヘルプ", id: "help") { HelpView() }
            .defaultSize(width: 620, height: 680)
            .defaultLaunchBehavior(.suppressed)
            .commandsRemoved()
    }

    private func showAbout() {
        let text = """
            TI-58C / TI-59 と操作互換の電卓です。
            外観とプログラムはすべて独自に作りました。
            Texas Instruments とは関係ありません。
            """
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let credits = NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: 11), .paragraphStyle: style, .foregroundColor: NSColor.labelColor,
        ])
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        NSApp.activate()
    }
}
