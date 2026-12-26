import CalcCore
import SwiftUI

@main
struct AnoDentakuApp: App {
    @State private var state = AppState()

    var body: some Scene {
        Window("Ano Dentaku", id: "main") {
            ContentView()
                .environment(state)
                .navigationTitle(state.model == .m59 ? "Ano Dentaku 59" : "Ano Dentaku 58C")
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    state.save()
                }
        }
        .windowResizability(.contentSize)
        .commands {
            CommandMenu("電卓") {
                Picker("機種", selection: Binding(get: { state.calc.model }, set: { state.change(model: $0) })) {
                    Text("Ano Dentaku 59（カードリーダー付き）").tag(Model.m59)
                    Text("Ano Dentaku 58C（メモリ保持）").tag(Model.m58C)
                }
                .pickerStyle(.inline)
                Toggle("実機に近い速さで実行", isOn: $state.slow)
            }
        }
    }
}
