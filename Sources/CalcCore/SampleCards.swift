extension Card {
    /// 記録済みで付属するカード。内容はすべて書き下ろしで、59 の初期区分（479.59）で読み込む。
    public static var samples: [Card] {
        [
            recorded("二次方程式", ["a", "b", "c", "→解1", "→解2"],
                     note: "ax²＋bx＋c＝0 の a A、b B、c C を入れ、D と E で解。複素数のときは実部を表示し、x⇄t で虚部。", """
                l:A s01 rtn l:B s02 rtn l:C s03 rtn
                l:SUM ( r02 sq - 4 * r01 * r03 ) s04 ( r02 neg / 2 / r01 ) s05
                ( r04 abs sqrt / 2 / r01 ) s06 cp r04 rtn
                l:D c:SUM lt:Exc ( r05 + r06 ) rtn l:Exc r06 xt r05 rtn
                l:E c:SUM lt:Prd ( r05 - r06 ) rtn l:Prd r06 neg xt r05 rtn
                """),
            recorded("秒読み", ["n→開始"], note: "n A で n から 1 まで順に表示し、0 で止まる。", """
                l:A s00 l:B r00 pause dsz:0:B 0 rtn
                """),
            recorded("素数さがし", ["n→次の素数"], note: "n A で n より大きい最小の素数。R/S で次の素数。見つけた素数は印字する。保護付きのカードなので、読み込むと LRN で中身を見られない。",
                     protected: true, """
                l:A int s01 2 xt r01 ge:SUM 1 s01 r01 lt:CE
                l:SUM op:21 2 s02
                l:RCL r02 sq xt r01 lt:Exc ( r01 / r02 ) frac cp eq:SUM op:22 g:RCL
                l:Exc r01 prt rs g:SUM
                l:CE 1 s01 g:SUM
                """),
            recorded("九九の印字", ["n→印字"], note: "n A で n の段を印字する。プリンターを開いて使う。", """
                l:A s01 9 s00 0 s02 l:B op:22 ( r01 * r02 ) prt dsz:0:B adv rtn
                """),
            recorded("原子量", ["番号→原子量"], note: "1面がプログラム、2面がデータ。1面を読み込み、CLR を押して2面も読み込む。原子番号（1〜20）A で原子量。",
                     data: [0, 1.008, 4.0026, 6.94, 9.0122, 10.81, 12.011, 14.007, 15.999, 18.998, 20.18,
                            22.99, 24.305, 26.982, 28.085, 30.974, 32.06, 35.45, 39.95, 39.098, 40.078], """
                l:A s21 1 xt r21 lt:CE 21 xt r21 ge:CE r*21 rtn l:CE 0 1/x rtn
                """),
        ]
    }

    private static func recorded(_ title: String, _ labels: [String], note: String, protected: Bool = false,
                                 data: [Double] = [], _ source: String) -> Card {
        var card = Card(title: title, labels: labels + Array(repeating: "", count: 5 - labels.count), note: note)
        let program = assemble(source)
        let blank = [UInt8](repeating: 0, count: 240 - program.count)
        let partition = Model.m59.defaultPartition
        card.sides[0] = CardSide(bank: 1, partition: partition, protected: protected, steps: program + blank)
        if !data.isEmpty {
            // バンク4はデータレジスタ 00〜29。番号の大きいレジスタが先に並ぶ。
            let registers = data + Array(repeating: 0, count: 30 - data.count)
            card.sides[1] = CardSide(bank: 4, partition: partition, protected: false,
                                     steps: registers.reversed().flatMap { Num($0).steps })
        }
        return card
    }
}
