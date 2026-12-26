import CalcCore
import SwiftUI

@main
struct AkariApp: App {
    @State private var state = AppState()

    var body: some Scene {
        Window("AKARI 59", id: "main") {
            ContentView()
                .environment(state)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    state.save()
                }
        }
        .windowResizability(.contentSize)
        .commands {
            CommandMenu("電卓") {
                Picker("機種", selection: Binding(get: { state.calc.model }, set: { state.change(model: $0) })) {
                    Text("AKARI 59（カードリーダー付き）").tag(Model.m59)
                    Text("AKARI 58C（メモリ保持）").tag(Model.m58C)
                }
                .pickerStyle(.inline)
                Toggle("実機に近い速さで実行", isOn: $state.slow)
            }
        }
    }
}
