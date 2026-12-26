import CalcCore
import SwiftUI

enum Ink {
    static let body = Color(red: 0.20, green: 0.15, blue: 0.13)
    static let plate = Color(red: 0.27, green: 0.20, blue: 0.17)
    static let cream = Color(red: 0.95, green: 0.90, blue: 0.79)
    static let orange = Color(red: 0.85, green: 0.40, blue: 0.16)
    /// 暗い地と明るい地で読めるようにした、文字用の橙
    static let lightOrange = Color(red: 0.97, green: 0.60, blue: 0.38)
    static let darkOrange = Color(red: 0.64, green: 0.25, blue: 0.05)
    static let mustard = Color(red: 0.90, green: 0.68, blue: 0.27)
    static let olive = Color(red: 0.37, green: 0.39, blue: 0.23)
    static let brown = Color(red: 0.40, green: 0.29, blue: 0.23)
}

/// カード表面とラベル窓に共通の記入欄。上段が A'〜E'、下段が A〜E。
struct LabelGrid: View {
    let title: String
    let labels: [String]
    let labels2: [String]

    var body: some View {
        VStack(spacing: 1) {
            Text(title.isEmpty ? " " : title)
                .font(.system(size: 11, weight: .bold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 6)
            row(labels2)
            row(labels)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    private func row(_ texts: [String]) -> some View {
        HStack(spacing: 1) {
            ForEach(texts.indices, id: \.self) { i in
                Text(texts[i]).font(.system(size: 9.5))
                    .frame(maxWidth: .infinity, minHeight: 15)
                    .overlay(Rectangle().stroke(.black.opacity(0.25), lineWidth: 0.5))
            }
        }
        .padding(.horizontal, 4)
    }
}

/// 磁気カード。表は記入欄、裏は磁性面。side はスロットに読ませる面で、向きの矢印に出る。
struct CardView: View {
    static let size = CGSize(width: 322, height: 66)
    let card: Card
    let side: Int

    var body: some View {
        HStack(spacing: 4) {
            mark(0)
            LabelGrid(title: card.title.isEmpty && card.isBlank ? "ブランクカード" : card.title,
                      labels: card.labels, labels2: card.labels2)
            mark(1)
        }
        .padding(5)
        .foregroundStyle(.black.opacity(0.8))
        .frame(width: Self.size.width, height: Self.size.height)
        .background {
            VStack(spacing: 0) {
                (card.isBlank ? Ink.olive : Ink.orange).frame(height: 5)
                Ink.cream
                Color(red: 0.25, green: 0.17, blue: 0.12).frame(height: 4)
            }
        }
        .clipShape(.rect(cornerRadius: 4))
        .shadow(radius: 2, y: 1)
        .accessibilityElement()
        .accessibilityLabel(spokenLabel)
    }

    /// 読み上げる内容。題名を先に、面の状態と記入欄を後に置く。
    private var spokenLabel: String {
        let sides = card.sides.enumerated().map { i, side in
            "\(i + 1)面は" + (side.map { "バンク\($0.bank)" + ($0.protected ? "、保護付き" : "") } ?? "空")
        }
        let names = ["A", "B", "C", "D", "E"]
        let keys = zip(names, card.labels).map { ($0, $1) } + zip(names, card.labels2).map { ($0 + "ダッシュ", $1) }
        return ([card.title.isEmpty ? (card.isBlank ? "ブランクカード" : "題名のないカード") : card.title] + sides
            + keys.filter { !$0.1.isEmpty }.map { "\($0.0)は\($0.1)" }).joined(separator: "、")
    }

    private func mark(_ s: Int) -> some View {
        VStack(spacing: 2) {
            Image(systemName: s == 0 ? "arrow.left" : "arrow.right")
            Text("\(s + 1)面").font(.system(size: 8))
            Text(card.sides[s].map { "B\($0.bank)" + ($0.protected ? "🔒" : "") } ?? "空").font(.system(size: 8))
        }
        .font(.system(size: 10, weight: .bold))
        .frame(width: 24)
        .foregroundStyle(s == side ? Ink.darkOrange : .black.opacity(0.6))
    }
}
