import CalcCore
import SwiftUI

/// 本体。配置と刻印は実機と同じ9行5列で、形と色は独自のデザイン。
struct CalculatorView: View {
    @Environment(AppState.self) private var state
    static let width: CGFloat = 400
    private static let slotY: CGFloat = 140

    var body: some View {
        ZStack(alignment: .top) {
            passingCard
            VStack(spacing: 0) {
                display
                strip.padding(.top, 10)
                labelWindow.padding(.top, 8)
                keys.padding(.top, 10)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 20)
            .frame(width: Self.width)
            .background(shell)
            .overlay(alignment: .topTrailing) { slot }
        }
        // カードが左右に出入りする余白
        .padding(.horizontal, 60)
        .frame(maxHeight: .infinity)
        .clipped()
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(phases: .down) { typed($0) }
    }

    private var shell: some View {
        RoundedRectangle(cornerRadius: 30)
            .fill(LinearGradient(colors: [Ink.plate, Ink.body], startPoint: .top, endPoint: .bottom))
            .overlay(RoundedRectangle(cornerRadius: 30).stroke(Ink.mustard.opacity(0.35), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.5), radius: 14, y: 8)
    }

    private var display: some View {
        LEDView(text: state.display, flashing: state.flashing)
            .frame(height: 38)
            .padding(.horizontal, 12)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(LinearGradient(colors: [Color(red: 0.17, green: 0.01, blue: 0.01), Color(red: 0.09, green: 0, blue: 0)],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(.black, lineWidth: 3)))
    }

    private var strip: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("ANO DENTAKU").font(.system(size: 17, weight: .heavy, design: .rounded)).kerning(1.5)
            Text(state.model == .m59 ? "59" : "58C").font(.system(size: 17, weight: .light, design: .rounded))
            Spacer()
            Text(state.second ? "2nd" : "").foregroundStyle(Ink.mustard)
            Text(state.inverse ? "INV" : "").foregroundStyle(Ink.lightOrange)
            Button { state.togglePower() } label: {
                HStack(spacing: 5) {
                    Text("OFF").opacity(state.isOn ? 0.6 : 1)
                    Capsule().fill(.black).frame(width: 34, height: 14)
                        .overlay(alignment: state.isOn ? .trailing : .leading) {
                            Capsule().fill(Ink.orange).frame(width: 18, height: 12).padding(.horizontal, 1)
                        }
                    Text("ON").opacity(state.isOn ? 1 : 0.6)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(state.isOn ? "電源を切る" : "電源を入れる")
            .accessibilityIdentifier("power")
        }
        .font(.system(size: 10, weight: .bold))
        .foregroundStyle(Ink.cream)
    }

    /// カードを差しておく窓。A〜E の真上に来る。
    private var labelWindow: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6).fill(.black.opacity(0.55))
            if let label = state.windowLabel {
                LabelGrid(title: label.title, labels: label.labels, labels2: label.labels2)
                    .foregroundStyle(state.program > 0 ? Ink.cream : .black.opacity(0.8))
                    .padding(.vertical, 4)
                    .background(state.program > 0 ? Ink.olive : Ink.cream, in: .rect(cornerRadius: 4))
                    .padding(3)
            }
        }
        .frame(height: 66)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("labelWindow")
    }

    private var keys: some View {
        VStack(spacing: 5) {
            ForEach(Key.rows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { key in KeyButton(key: key) { state.press(key) } }
                }
            }
        }
    }

    // MARK: カードスロット

    private var slot: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(state.waitingForCard ? Ink.mustard : .black)
            .frame(width: 7, height: CardView.size.height + 6)
            .overlay(RoundedRectangle(cornerRadius: 2).stroke(Ink.cream.opacity(0.3)))
            .opacity(state.model.hasCardReader ? 1 : 0)
            .offset(x: 2, y: Self.slotY - 18)
            .accessibilityElement()
            .accessibilityLabel("カードスロット")
    }

    /// 本体の裏を右から左へ抜けていくカード
    @ViewBuilder private var passingCard: some View {
        if let card = state.passing {
            let travel = (Self.width + CardView.size.width) / 2 + 60
            CardView(card: card, side: state.side)
                .offset(x: travel - 2 * travel * state.progress, y: Self.slotY - 15)
                .animation(.linear(duration: 1.2), value: state.progress)
        }
    }

    // MARK: キーボード

    private static let typedKeys: [Character: String] = [
        "+": "+", "-": "−", "*": "×", "/": "÷", "=": "=", "\r": "=", ".": ".", "(": "(", ")": ")", "^": "yˣ",
        "\u{1B}": "CLR", "\u{7F}": "CE", "a": "A", "b": "B", "c": "C", "d": "D", "e": "E", "i": "INV", "s": "2nd", "r": "R/S", "n": "+/−",
    ]

    private func typed(_ press: KeyPress) -> KeyPress.Result {
        guard press.modifiers.isDisjoint(with: [.command, .control]), let c = press.characters.lowercased().first else { return .ignored }
        let label = c.isNumber ? String(c) : Self.typedKeys[c]
        guard let key = Key.rows.joined().first(where: { $0.label == label }) else { return .ignored }
        state.press(key)
        return .handled
    }
}

/// 第2機能の刻印とキーの組
struct KeyButton: View {
    let key: Key
    let action: () -> Void

    var body: some View {
        VStack(spacing: 1) {
            Text(key.label2.isEmpty ? " " : key.label2)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Ink.mustard)
                .frame(height: 13)
                .accessibilityHidden(true)
            Button(key.label, action: action)
                .buttonStyle(KeyStyle(color: color))
                .focusable(false)
                .accessibilityLabel(key.label)
                .accessibilityHint(key.label2.isEmpty ? "" : "2nd: \(key.label2)")
                .accessibilityIdentifier("key-\(key.row)\(key.col)")
        }
    }

    private var color: Color {
        if key.label == "2nd" { return Ink.mustard }
        if Int(key.label) != nil || [".", "+/−"].contains(key.label) { return Ink.cream }
        if key.col == 5, key.row >= 5 { return Ink.orange }
        return key.row == 1 ? Ink.olive : Ink.brown
    }
}

struct KeyStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        let light = [Ink.cream, Ink.mustard, Ink.orange].contains(color)
        let shape = UnevenRoundedRectangle(topLeadingRadius: 7, bottomLeadingRadius: 12, bottomTrailingRadius: 12, topTrailingRadius: 7)
        configuration.label
            .font(.system(size: 15, weight: .bold, design: .rounded))
            .foregroundStyle(light ? Color.black.opacity(0.85) : Ink.cream)
            .frame(maxWidth: .infinity)
            .frame(height: 33)
            .background {
                shape.fill(color)
                    .overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.28), .clear, .black.opacity(0.2)],
                                                       startPoint: .top, endPoint: .bottom)))
                    .shadow(color: .black.opacity(0.7), radius: 1, y: configuration.isPressed ? 0 : 3)
            }
            .contentShape(shape)
            .offset(y: configuration.isPressed ? 2 : 0)
    }
}
