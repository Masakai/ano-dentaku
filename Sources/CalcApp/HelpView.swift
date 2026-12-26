import SwiftUI

/// ヘルプウインドウ。詳しい説明は docs/04-使い方.md にある。
struct HelpView: View {
    private static let sections: [(title: String, lines: [String])] = [
        ("計算する", [
            "キーをクリックするか、キーボードで入力します。優先順位は数式どおりで、2 + 3 × 4 = は 14. です。",
            "キーの上の黄色い文字は、2nd を押してから使う機能です。INV は逆の機能（sin なら sin⁻¹）になります。",
            "表示の点滅はエラーの印です。CLR で消えます。プログラムの途中で止まったときは RST も押します。",
            "実行中のプログラムとカード待ちは、R/S で止まります。",
            "CLR の後もカードが点滅して読めないときは、INV 2nd Fix を押します。ライブラリが小数の桁を指定したまま残すことがあります。",
        ]),
        ("キーボード", [
            "数字　.　(　)　+　-　*　/　=　Return：同じ意味のキー",
            "^：yˣ　　N：+/−　　Esc：CLR　　Delete：CE",
            "A〜E：A〜E　　S：2nd　　I：INV　　R：R/S",
        ]),
        ("記録済みのカードを使う", [
            "1.「カード」でカードを選び、CLR を押してから「差し込んで読み込む」を押します。",
            "ライブラリを選んでいたときは、先に 2nd Pgm 00 で本体のプログラムに戻します。戻さないと、A〜E でライブラリが動きます。",
            "2. 本体の窓に出た記入欄に従い、数を入れて A〜E を押します。",
            "例：二次方程式 x²−3x＋2＝0 は　1 A　3 +/− B　2 C　D　で 2.、続けて E で 1.",
            "メニュー「電卓」の「たまにカードを読み損なう」をオンにすると、まれに 0 が点滅して読めません。CLR を押して差し込み直してください。",
        ]),
        ("自分のプログラムをカードに残す", [
            "0. 前に読んだカードのプログラムと保護を、2nd CP で消します。",
            "1. LRN　2nd Lbl　A　x²　R/S　LRN　と押すと、A で2乗するプログラムになります。12 A で 144. です。",
            "2. ブランクカードを選び、CLR　1　2nd Write　と押してからカードを差し込みます。",
            "メニュー「ファイル」からカードを書き出せます。書き出したファイルは、別の Mac でも取り込めます。",
        ]),
        ("ライブラリモジュールを使う", [
            "「モジュール」で差し替え、一覧の「選ぶ」か 2nd Pgm と2桁の番号でプログラムを選びます。",
            "本体のプログラムに戻るには 2nd Pgm 00 と押します。",
        ]),
        ("59 と 58C の違い", [
            "メニュー「電卓」で切り替えます。切り替えるとメモリは消えます。",
            "59 はカードを使えますが、電源を切るかアプリを終了するとメモリが消えます。残すプログラムはカードに書いてください。58C はカードを使えませんが、メモリが残ります。",
        ]),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(Self.sections, id: \.title) { section in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(section.title).font(.headline)
                        ForEach(section.lines, id: \.self) { Text($0).fixedSize(horizontal: false, vertical: true) }
                    }
                }
            }
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .frame(minWidth: 480, idealWidth: 560, minHeight: 360, idealHeight: 640)
    }
}
