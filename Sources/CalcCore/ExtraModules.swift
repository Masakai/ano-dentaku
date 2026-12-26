/// 別売モジュールに相当する12種。分野と代表的な機能は当時のカタログを参考にしたが、
/// プログラムとキーの割り当てはこのエミュレータ独自で、実物の説明書どおりには操作できない。
extension LibraryModule {
    public static let all = [
        master, statistics, investment, surveying, navigation, aviation, leisure,
        securities, business, mathematics, electrical, agriculture, rpn,
    ]

    /// SBR SUM で呼ぶ。x の上側確率 Q(x) を返す（R01 に密度、R02、R03 を使う）。
    private static let normalUpper = """
        l:SUM s03 ( ( ce sq / 2 ) neg exp / ( 2 * pi ) sqrt ) s01 ( 1 + .2316419 * r03 abs ) 1/x s02
        ( 1.330274429 * r02 - 1.821255978 ) ( ce * r02 + 1.781477937 ) ( ce * r02 - .356563782 )
        ( ce * r02 + .31938153 ) ( ce * r02 * r01 ) h:08 cp r03 lt:- h:18 rtn
        l:- ( 1 - h:18 ) rtn
        """

    /// SBR 2nd Deg で呼ぶ。角度を 0 以上 360 未満にする。
    private static let compass = """
        l:deg h:08 ( h:18 / 360 + 1 ) h:07 ( ( h:17 - h:17 int ) * 360 ) h:08 359.9999999 xt h:18 ge:grd h:18 rtn
        l:grd 0 rtn
        """

    /// 緯度・経度の2点の入力（北緯と東経が正）と、経度差を ±180 度に収める SBR 2nd Rad
    private static let twoPoints = """
        l:A ufix dms s01 rtn l:A' ufix dms s02 rtn l:B ufix dms s03 rtn l:B' ufix dms s04 rtn
        l:rad ( r04 - r02 + 540 ) s05 ( r05 / 360 ) int s06 ( r05 - 360 * r06 - 180 ) s05 deg ufix rtn
        """

    static let statistics = LibraryModule(id: 2, name: "統計", programs: [
        LibraryProgram("平均の検定", ["平均", "標準偏差", "件数 n", "μ0→t", "→自由度"], usage: "標本の平均 A、標準偏差 B、件数 C。仮説の平均 D で t 値、E で自由度。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:D s04 ( ( r01 - r04 ) * r03 sqrt / r02 ) rtn
            l:E ( r03 - 1 ) rtn
            """),
        LibraryProgram("正規分布と逆関数", ["x→Q", "Q→x"], usage: "x A で上側確率、確率 B で上側点。確率が 0 と 1 の間にないときは点滅。", """
            l:A c:SUM rtn
            l:B s04 cp eq:CE lt:CE ( 1 - r04 ) eq:CE lt:CE .5 xt r04 ge:neg c:RCL rtn l:neg ( 1 - r04 ) s04 c:RCL neg rtn
            l:RCL ( r04 sq 1/x ln sqrt ) s05 ( ( .010328 * r05 + .802853 ) * r05 + 2.515517 ) s06
            ( ( ( .001308 * r05 + .189269 ) * r05 + 1.432788 ) * r05 + 1 ) s07 ( r05 - r06 / r07 ) s08
            c:SUM ( ( ce - r04 ) / r01 ) a08 r08 rtn
            l:CE 0 1/x rtn
            """ + " " + normalUpper),
        LibraryProgram("t 分布", ["自由度", "t→両側P"], usage: "自由度 A、t 値 B で両側確率。", """
            l:A s01 rtn
            l:B rad s02 ( r02 abs / r01 sqrt ) atan s03 cos sq s04 1 s05 2 s07
            ( r01 / 2 ) frac cp eq:SUM r03 cos s05 3 s07
            l:SUM r05 s06
            l:RCL ( r01 - 1 ) xt r07 ge:Exc ( r05 * ( r07 - 1 ) / r07 * r04 ) s05 a06 2 a07 g:RCL
            l:Exc ( r01 / 2 ) frac cp eq:Prd 2 xt r01 lt:STO ( 1 - 2 / pi * ( r03 + r03 sin * r06 ) ) rtn
            l:STO ( 1 - 2 * r03 / pi ) rtn
            l:Prd ( 1 - r03 sin * r06 ) rtn
            """),
        LibraryProgram("カイ二乗分布", ["自由度", "χ²→P"], usage: "自由度 A、χ² B で上側確率。", """
            l:A s01 cp eq:CE lt:CE rtn
            l:B s02 cp eq:pi lt:CE ( ce / 2 ) s04 ( r01 / 2 ) s03 s06 0 s05
            l:RCL 1 xt r06 lt:SUM ln a05 1 m06 g:RCL
            l:SUM cp r06 eq:Exc ( pi sqrt / 2 ) ln a05
            l:Exc 227 neg xt ( r03 * r04 ln - r04 - r05 ) lt:sq exp g:sqrt l:sq 0 l:sqrt s07
            ( r03 + 1 ) xt r04 ge:STO 1 s06 s08 r03 s09
            l:Prd op:29 ( r06 * r04 / r09 ) s06 a08 13 neg p10 xt r06 ge:Prd ( 1 - r07 * r08 ) rtn
            l:STO 99 s08 0 s06
            l:Dsz ( r08 * ( r08 - r03 ) / ( r04 + 2 * r08 + 1 - r03 - r06 ) ) s06 dsz:8:Dsz
            ( r07 * r03 / ( r04 + 1 - r03 - r06 ) ) rtn
            l:pi 1 rtn
            l:CE 0 1/x rtn
            """),
        LibraryProgram("二項分布", ["回数 n", "確率 p", "k→P(=k)", "k→P(≤k)"], usage: "n A、p B。k C でちょうど k 回、k D で k 回以下の確率。k が負か整数でないときは点滅。", """
            l:A s01 rtn l:B s02 rtn
            l:CE 0 1/x rtn
            l:SUM s03 cp lt:CE frac ne:CE r03 xt r01 lt:nop
            cp r02 eq:pi ( 1 - r02 ) eq:= r03 s07 ( ( r01 - r03 ) * ( 1 - r02 ) ln ) s05 r03 eq:Exc
            l:RCL ( ( r01 - r07 + 1 ) / r07 * r02 ) ln a05 dsz:7:RCL
            l:Exc 184 neg xt r05 lt:nop exp s05 rtn
            l:pi r03 eq:1/x l:nop 0 s05 rtn
            l:= r01 xt r03 ne:nop l:1/x 1 s05 rtn
            l:C c:SUM r05 rtn
            l:D c:SUM r05 s08 0 s06 r03 xt ( ( r01 + 1 ) * r02 ) xt lt:Prd
            ( r01 - r03 ) s07 ( r02 / ( 1 - r02 ) ) c:STO ( 1 - r06 ) rtn
            l:Prd r05 s06 r03 s07 ( ( 1 - r02 ) / r02 ) c:STO r06 rtn
            l:STO s09
            l:- cp r07 eq:+ ( r08 * 14 p10 ) xt r06 ge:+ ( r08 * r07 / ( r01 - r07 + 1 ) * r09 ) s08 a06 op:37 g:-
            l:+ rtn
            """),
    ])

    static let investment = LibraryModule(id: 3, name: "不動産・投資", programs: [
        LibraryProgram("減価償却", ["取得価額", "残存価額", "年数", "定額", "k→簿価"], ["k→級数法", "k→定率"],
                       usage: "取得価額 A、残存価額 B、年数 C。D で定額法の年額、k E で k 年末の簿価、k A' で級数法、k B' で200%定率法の k 年目の償却額。", """
            l:A fix:2 s01 rtn l:B s02 rtn l:C s03 rtn
            l:D ( ( r01 - r02 ) / r03 ) rtn
            l:E s04 ( r01 - r04 * ( r01 - r02 ) / r03 ) rtn
            l:A' s04 ( ( r01 - r02 ) * ( r03 - r04 + 1 ) * 2 / r03 / ( r03 + 1 ) ) rtn
            l:B' s04 ( r01 * ( 1 - 2 / r03 ) ^ ( r04 - 1 ) * 2 / r03 ) rtn
            """),
        LibraryProgram("正味現在価値と内部収益率", ["初期投資", "収入", "%→NPV", "→IRR %"], ["", "", "", "", "初期化"],
                       usage: "E' で初期化。初期投資 A、各期の収入を順に B。割引率% C で正味現在価値、D で内部収益率%。", """
            l:E' ufix 0 s01 rtn
            l:A neg s09 neg rtn
            l:B h:08 op:21 ( r01 + 9 ) s02 h:18 s*02 rtn
            l:SUM 0 s06 r01 s03
            l:RCL ( r03 + 9 ) s02 ( ( r06 + r*02 ) / ( 1 + r05 ) ) s06 dsz:3:RCL ( r06 + r09 ) rtn
            l:C ( ce / 100 ) s05 g:SUM
            l:D .9 neg s07 s05 10 s08 45 s04 c:SUM cp lt:CE
            l:Exc ( ( r07 + r08 ) / 2 ) s05 c:SUM cp lt:Prd r05 s07 g:STO
            l:Prd r05 s08 l:STO dsz:4:Exc ( r05 * 100 ) rtn
            l:CE 0 1/x rtn
            """),
        LibraryProgram("住宅ローン", ["価格", "頭金", "年利 %", "年数→月額", "利息総額"], ["k→残高"],
                       usage: "価格 A、頭金 B、年利% C、年数 D で毎月の返済額。E で利息総額、k A' で k 回払った後の残高。", """
            l:A s01 rtn l:B s02 rtn l:C ( ce / 1200 ) s03 rtn
            l:D ( ce * 12 ) s04 ( ( r01 - r02 ) * r03 / ( 1 - ( 1 + r03 ) ^ r04 neg ) ) s05 fix:2 rtn
            l:E ( r05 * r04 - r01 + r02 ) rtn
            l:A' s06 ( r05 * ( 1 - ( 1 + r03 ) ^ ( r06 - r04 ) ) / r03 ) rtn
            """),
    ])

    /// SBR 2nd D.MS で呼ぶ。dd.mmss を十進の度に直す。D.MS のキーは表示の桁に丸めた値を使うので、
    /// 利用者が Fix を指定したままでも分と秒を落とさないよう、桁を分けて計算する。
    private static let readDMS = "l:dms h:08 ( h:18 int + ( h:18 frac * 100 ) int / 60 + ( h:18 * 100 ) frac / 36 ) rtn"

    static let surveying = LibraryModule(id: 4, name: "測量", programs: [
        LibraryProgram("トラバース", ["北 N0", "方位角", "距離→N,E", "閉合差", "面積"], ["東 E0", "", "", "", "初期化"],
                       usage: "E' で初期化。出発点の北 A、東 A'。方位角（dd.mmss）B、距離 C で次の点（北を表示、x⇄t で東）。D で閉合差、E で面積。", """
            l:E' 0 s01 s02 s03 s04 s05 rtn
            l:A s01 s03 rtn l:A' s02 s04 rtn l:B c:dms s07 rtn
            l:C s08 deg ( r01 + r08 * r07 cos ) s09 ( r02 + r08 * r07 sin ) s10
            ( r01 * r10 - r09 * r02 ) a05 r09 s01 r10 s02 xt r01 rtn
            l:D ( ( r01 - r03 ) sq + ( r02 - r04 ) sq ) sqrt rtn
            l:E ( ( r05 + r01 * r04 - r03 * r02 ) / 2 ) abs rtn
            """ + " " + readDMS),
        LibraryProgram("斜距離の補正", ["斜距離", "鉛直角", "水平距離", "高低差"], usage: "斜距離 A、鉛直角（dd.mmss）B。C で水平距離、D で高低差。", """
            l:A s01 rtn l:B c:dms s02 rtn
            l:C deg ( r01 * r02 cos ) rtn l:D deg ( r01 * r02 sin ) rtn
            """ + " " + readDMS),
        LibraryProgram("縦断曲線", ["勾配1 %", "勾配2 %", "曲線長", "始点標高", "x→標高"], ["", "", "", "", "頂点 x"],
                       usage: "勾配 A と B、曲線長 C、始点の標高 D。始点からの距離 E で標高、E' で最高点（最低点）の位置。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn l:D s04 rtn
            l:E s05 ( r04 + r01 * r05 / 100 + ( r02 - r01 ) * r05 sq / 200 / r03 ) rtn
            l:E' ( r01 * r03 / ( r01 - r02 ) ) rtn
            """),
        LibraryProgram("単曲線", ["半径 R", "交角 Δ", "接線長", "曲線長", "弦長"], ["", "", "外線長", "中央縦距"],
                       usage: "半径 A、交角（dd.mmss）B。C〜E、C'、D' で各要素。", """
            l:A s01 rtn l:B c:dms ( ce / 2 ) s02 rtn
            l:C deg ( r01 * r02 tan ) rtn l:D ( r01 * r02 * pi / 90 ) rtn l:E deg ( 2 * r01 * r02 sin ) rtn
            l:C' deg ( r01 * ( r02 cos 1/x - 1 ) ) rtn l:D' deg ( r01 * ( 1 - r02 cos ) ) rtn
            """ + " " + readDMS),
    ])

    static let navigation = LibraryModule(id: 5, name: "航海", programs: [
        LibraryProgram("推測航法", ["緯度", "経度", "針路", "距離→緯度", "→経度"],
                       usage: "緯度 A、経度 B（dd.mmss、北と東が正）、針路（度）C、航程（海里）D で到着緯度、E で到着経度。中分緯度法。緯度が90度を越えると点滅。", """
            l:A ufix dms s01 rtn l:B ufix dms s02 rtn l:C s03 rtn
            l:D s04 deg ( r04 * r03 cos / 60 ) s05 ( r02 + r04 * r03 sin / 60 / ( r01 + r05 / 2 ) cos + 540 ) s02
            ( r02 / 360 ) int s06 ( r02 - 360 * r06 - 180 ) s02
            r05 a01 90 xt r01 abs ge:CE r01 g:dms
            l:E r02 g:dms
            l:CE 0 1/x rtn
            """ + " " + showDMS),
        LibraryProgram("大圏航法", ["緯度1", "緯度2", "距離", "初針路"], ["経度1", "経度2"],
                       usage: "出発の緯度 A と経度 A'、到着の緯度 B と経度 B'（dd.mmss）。C で距離（海里）、D で最初の針路（度）。", """
            l:C c:rad ( ( r01 sin * r03 sin + r01 cos * r03 cos * r05 cos ) acos * 60 ) rtn
            l:D c:rad ( r01 cos * r03 sin - r01 sin * r03 cos * r05 cos ) xt ( r05 sin * r03 cos ) rp g:deg
            """ + " " + twoPoints + " " + compass),
        LibraryProgram("航程線", ["緯度1", "緯度2", "距離", "針路"], ["経度1", "経度2"],
                       usage: "出発の緯度 A と経度 A'、到着の緯度 B と経度 B'（dd.mmss）。D で一定に保つ針路（度）、C で距離（海里）。", """
            l:D c:rad ( ( 45 + r03 / 2 ) tan ln - ( 45 + r01 / 2 ) tan ln ) xt ( r05 * pi / 180 ) rp g:deg
            l:C D s07 r01 xt r03 eq:SUM ( ( r03 - r01 ) * 60 / r07 cos ) rtn
            l:SUM ( r05 abs * 60 * r01 cos ) rtn
            """ + " " + twoPoints + " " + compass),
        LibraryProgram("視認距離", ["眼高→水平線", "物標高→距離"], usage: "眼高（m）A で水平線までの距離（海里）。続けて物標の高さ（m）B で視認できる距離。", """
            l:A ( ce sqrt * 2.08 ) s01 rtn l:B ( ce sqrt * 2.08 + r01 ) rtn
            """),
        speedTimeDistance,
    ])

    private static let speedTimeDistance = LibraryProgram(
        "速力・時間・距離", ["速力", "時間", "距離"], ["→速力", "→時間", "→距離"],
        usage: "速力 A、時間（hh.mmss）B、距離 C のうち2つを入れ、残りを 2nd 側のキーで求める。", """
            l:A s01 rtn l:B ufix dms s02 rtn l:C s03 rtn
            l:A' ufix ( r03 / r02 ) rtn l:B' ( r03 / r01 ) g:dms l:C' ufix ( r01 * r02 ) rtn
            """ + " " + showDMS)

    static let aviation = LibraryModule(id: 6, name: "航空", programs: [
        LibraryProgram("風力三角形", ["真対気速度", "航路", "風向", "風速", "→機首方位"], ["", "", "", "", "→対地速度"],
                       usage: "真対気速度 A、航路（度）B、風向（吹いてくる方位）C、風速 D。E で機首方位、E' で対地速度。横風が強すぎて飛べないときは点滅。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn l:D s04 rtn
            l:SUM deg ( r04 * ( r03 - r02 ) sin / r01 ) asin s05 rtn
            l:E c:SUM ( r05 + r02 ) g:deg
            l:E' c:SUM ( r01 * r05 cos - r04 * ( r03 - r02 ) cos ) rtn
            """ + " " + compass),
        LibraryProgram("密度高度と真対気速度", ["気圧高度 ft", "気温→DA", "CAS→TAS"], usage: "気圧高度（ft）A、外気温（℃）B で密度高度。較正対気速度 C で真対気速度。", """
            l:A s01 rtn
            l:B s03 ( ( ( 1 - .68755856 * r01 / 100000 ) ^ 5.2558797 ) * 288.15 / ( r03 + 273.15 ) ) s02
            ( 145442.16 * ( 1 - r02 ^ .234969 ) ) rtn
            l:C ( ce / r02 sqrt ) rtn
            """),
        LibraryProgram("旋回", ["速度 kt", "バンク角", "半径 ft", "旋回率", "荷重倍数"], usage: "真対気速度（kt）A、バンク角（度）B。C で半径（ft）、D で旋回率（度/秒）、E で荷重倍数。", """
            l:A s01 rtn l:B s02 rtn
            l:C deg ( r01 sq / 11.26 / r02 tan ) rtn l:D deg ( 1091 * r02 tan / r01 ) rtn l:E deg r02 cos 1/x rtn
            """),
        LibraryProgram("燃料計画", ["対地速度", "距離→時間", "消費/h→燃料", "搭載→航続"], usage: "対地速度 A、距離 B で時間（hh.mmss）。1時間あたりの消費 C で必要燃料、搭載量 D で飛べる時間。", """
            l:A ufix s01 rtn l:B ( ce / r01 ) s02 g:dms
            l:C ufix s03 ( ce * r02 ) rtn l:D ( ce / r03 ) g:dms
            """ + " " + showDMS),
    ])

    /// SBR lnx で呼ぶ。R09 の種から 0 以上 1 未満の乱数を作る。
    private static let random = "l:ln ( r09 * 9821 + .211327 ) frac s09 rtn"

    static let leisure = LibraryModule(id: 7, name: "遊び", programs: [
        LibraryProgram("石取り", ["石の数", "取る数", "残り"], usage: "石の数 A。交互に1〜3個ずつ取り、最後の1個を取った側が勝ち。自分の取る数 B を押すと計算機の取った数を表示。C で残り。自分が最後の1個を取ると -1（勝ち）。規則に合わない数は点滅。", """
            l:A int s01 rtn
            l:B s02 frac cp ne:CE 1 xt r02 lt:CE 4 xt r02 ge:CE xt r01 lt:CE
            r02 m01 cp r01 eq:= ( ( r01 / 4 ) frac * 4 ) ne:SUM 1 l:SUM m01 rtn
            l:= 1 neg rtn
            l:C r01 rtn
            l:CE 0 1/x rtn
            """),
        LibraryProgram("着陸船", ["噴射→高度", "速度", "燃料"], ["", "", "", "", "初期化"],
                       usage: "E' で高度500、速度-50、燃料120。噴射量（0〜30）A を1秒ごとに入れる。B で速度、C で燃料。接地すると速度を表示し、5 より速いと点滅。", """
            l:E' 50 neg s02 120 s03 500 s01 rtn
            l:A abs s04 30 xt r04 lt:SUM 30 s04 l:SUM r03 xt r04 lt:RCL r03 s04 l:RCL r04 m03
            r02 s05 ( r04 - 5 ) a02 ( ( r05 + r02 ) / 2 ) a01 cp r01 eq:Exc lt:Exc rtn
            l:Exc 0 s01 5 neg xt r02 lt:CE rtn
            l:CE 0 1/x r02 rtn
            l:B r02 rtn l:C r03 rtn
            """),
        LibraryProgram("リズム曲線", ["生年月日", "調べる日", "身体", "感情", "知性"], usage: "生年月日 A と調べる日 B を MMDD.YYYY で入れる。C、D、E で 23日、28日、33日周期の値（-100〜100）。", """
            l:A ufix c:SBR s04 0 rtn l:B ufix c:SBR s05 0 rtn
            l:SUM s06 deg fix:0 ( 100 * ( 360 * ( r05 - r04 ) / r06 ) sin ) rtn
            l:C 23 g:SUM l:D 28 g:SUM l:E 33 g:SUM
            """ + " " + dayNumber),
        LibraryProgram("サイコロ", ["種", "振る", "回数"], usage: "0〜1 の数 A。B で2個のサイコロの合計（x⇄t で「1個目.2個目」）。C で振った回数。", """
            l:A s09 0 s08 rtn
            l:SUM c:ln ( ce * 6 + 1 ) int rtn
            l:B op:28 c:SUM s01 c:SUM s02 ( r01 + r02 / 10 ) xt ( r01 + r02 ) rtn
            l:C r08 rtn
            """ + " " + random),
        LibraryProgram("暗号破り", ["種", "出題", "予想→判定", "答え", "回数"], usage: "0〜1 の数 A、B で 1〜6 の数字4個を出題。4桁の予想 C で「位置も合う数.数字だけ合う数」を表示。D で答え、E で回数。", """
            l:A s09 0 rtn
            l:B 4 s01 0 s08
            l:sin ( r01 + 10 ) s02 c:ln ( ce * 6 + 1 ) int s*02 dsz:1:sin 0 rtn
            l:C s03 op:28 4 s01
            l:SUM ( r01 + 14 ) s02 ( ( r03 / 10 ) frac * 10 ) s*02 ( r03 / 10 ) int s03 dsz:1:SUM
            0 s04 4 s01
            l:RCL ( r01 + 10 ) s02 r*02 xt ( r01 + 14 ) s02 r*02 ne:Exc op:24 l:Exc dsz:1:RCL
            0 s05 6 s06
            l:Prd 0 s07 s03 4 s01
            l:STO ( r01 + 10 ) s02 r*02 xt r06 ne:+ op:27 l:+ ( r01 + 14 ) s02 r*02 xt r06 ne:- op:23 l:- dsz:1:STO
            r03 xt r07 lt:* xt l:* a05 dsz:6:Prd
            ( r04 + ( r05 - r04 ) / 10 ) rtn
            l:D ( r11 * 1000 + r12 * 100 + r13 * 10 + r14 ) rtn
            l:E r08 rtn
            """ + " " + random),
    ])

    static let securities = LibraryModule(id: 8, name: "証券分析", programs: [
        LibraryProgram("債券", ["利率 %", "半年数 n", "利回り→価格", "価格→利回り"], usage: "表面利率（年%）A、残りの利払い回数（半年ごと）B。利回り（年%）C で額面100あたりの価格、価格 D で利回り。", """
            l:A ( ce / 2 ) s01 rtn l:B s02 rtn
            l:SUM s03 ( ( 1 + r03 ) ^ r02 neg ) s04 ( r01 * ( 1 - r04 ) / r03 + 100 * r04 ) rtn
            l:C ( ce / 200 ) g:SUM
            l:D s05 .0000001 s06 1 s07 42 s08
            l:RCL ( ( r06 + r07 ) / 2 ) c:SUM xt r05 ge:Exc r03 s06 g:Prd l:Exc r03 s07 l:Prd dsz:8:RCL ( r03 * 200 ) rtn
            """),
        LibraryProgram("オプション価格", ["株価", "行使価格", "期間(年)", "金利 %", "変動率 %"], ["買う権利", "売る権利", "デルタ"],
                       usage: "ブラック・ショールズ式。A〜E に値を入れ、A' でコール、B' でプット、C' でコールのデルタ。", """
            l:A s11 rtn l:B s12 rtn l:C s13 rtn l:D ( ce / 100 ) s14 rtn l:E ( ce / 100 ) s15 rtn
            l:RCL ( ( ( r11 / r12 ) ln + ( r14 + r15 sq / 2 ) * r13 ) / r15 / r13 sqrt ) s16
            ( r16 - r15 * r13 sqrt ) s17 ( r12 * ( r14 * r13 ) neg exp ) s18 rtn
            l:A' c:RCL r16 neg c:SUM s19 r17 neg c:SUM s10 ( r11 * r19 - r18 * r10 ) rtn
            l:B' A' ( ce - r11 + r18 ) rtn
            l:C' c:RCL r16 neg c:SUM rtn
            """ + " " + normalUpper),
        LibraryProgram("定率成長モデル", ["来期配当", "成長率 %", "要求率 %", "→理論株価", "株価→収益率"], usage: "来期の配当 A、成長率% B、要求収益率% C。D で理論株価、株価 E で期待収益率%。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:D ( r01 * 100 / ( r03 - r02 ) ) rtn l:E s04 ( r01 * 100 / r04 + r02 ) rtn
            """),
    ])

    static let business = LibraryModule(id: 9, name: "経営判断", programs: [
        LibraryProgram("経済的発注量", ["年間需要", "発注費", "保管費", "→発注量", "→年間費用"], usage: "年間需要 A、1回の発注費 B、1個の年間保管費 C。D で最適発注量、E で年間の発注費と保管費の合計。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:D ( 2 * r01 * r02 / r03 ) sqrt rtn l:E ( 2 * r01 * r02 * r03 ) sqrt rtn
            """),
        LibraryProgram("損益分岐点", ["固定費", "単価", "変動費", "→数量", "数量→利益"], usage: "固定費 A、販売単価 B、1個の変動費 C。D で損益分岐の数量、数量 E で利益。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:D ( r01 / ( r02 - r03 ) ) rtn l:E s04 ( r04 * ( r02 - r03 ) - r01 ) rtn
            """),
        LibraryProgram("指数平滑", ["平滑係数", "実績→予測"], ["", "", "", "", "初期化"], usage: "E' で初期化、平滑係数 A。実績 B を順に入れると次の期の予測を表示。最初の実績は初期値になる。", """
            l:E' rf:1 0 rtn l:A s01 rtn
            l:B s02 if:1:SUM sf:1 s03 rtn
            l:SUM ( r03 + r01 * ( r02 - r03 ) ) s03 rtn
            """),
        LibraryProgram("待ち行列", ["到着率 λ", "処理率 μ", "→利用率", "→系内人数", "→待ち時間"], usage: "窓口1つ（M/M/1）。到着率 A、処理率 B。C で利用率、D で系内の平均人数、E で平均待ち時間。λ が μ 以上だと点滅。", """
            l:A s01 rtn l:B s02 rtn
            l:C ( r01 / r02 ) rtn
            l:SUM r02 xt r01 ge:CE rtn l:CE 0 1/x rtn
            l:D c:SUM ( r01 / ( r02 - r01 ) ) rtn
            l:E c:SUM ( r01 / r02 / ( r02 - r01 ) ) rtn
            """),
    ])

    static let mathematics = LibraryModule(id: 10, name: "数学", programs: [
        LibraryProgram("素因数分解", ["n→素因数"], usage: "n A で最小の素因数、R/S で次の素因数。終わると 1。", """
            l:A s01 2 s02
            l:SUM 1 xt r01 eq:1/x r02 sq xt r01 lt:Exc ( r01 / r02 ) frac cp eq:Prd
            2 xt r02 eq:RCL 2 a02 g:SUM
            l:RCL 3 s02 g:SUM
            l:Prd r02 d01 rs g:SUM
            l:Exc r01 rs l:1/x 1 rtn
            """),
        LibraryProgram("双曲線関数", ["sinh", "cosh", "tanh"], ["sinh⁻¹", "cosh⁻¹", "tanh⁻¹"], usage: "値を入れて押す。2nd 側は逆関数。", """
            l:A s01 ( ( r01 exp - r01 neg exp ) / 2 ) rtn l:B s01 ( ( r01 exp + r01 neg exp ) / 2 ) rtn
            l:C s01 ( 1 - 2 / ( ( 2 * r01 ) exp + 1 ) ) rtn
            l:A' s01 ( ( r01 abs + ( r01 sq + 1 ) sqrt ) ln * r01 op:10 ) rtn l:B' s01 ( r01 + ( r01 sq - 1 ) sqrt ) ln rtn
            l:C' s01 ( ( 1 + r01 ) / ( 1 - r01 ) ) sqrt ln rtn
            """),
        LibraryProgram("ガンマ関数", ["Γ(x)", "ln Γ(x)"], usage: "x A で Γ(x)、x B で ln|Γ(x)|。", """
            l:SUM s01 1 s02
            l:RCL 15 xt r01 ge:Exc p02 op:21 g:RCL
            l:Exc ( ( r01 - .5 ) * r01 ln - r01 + ( 2 * pi ) sqrt ln
            + ( 1 - ( 1 - 1 / ( 3.5 * r01 sq ) ) / ( 30 * r01 sq ) ) / ( 12 * r01 ) ) s03 rtn
            l:A c:SUM ( r03 exp / r02 ) rtn l:B c:SUM ( r03 - r02 abs ln ) rtn
            """),
        LibraryProgram("微分方程式", ["x0", "y0", "刻み h", "→次の y"], usage: "先に y'=f(x,y) を本体に A' のラベルで書き、INV SBR で終える（x は RCL 01、y は RCL 02。レジスタ 3〜7 は使わない）。その後 2nd Pgm 04 で選ぶ。x0 A、y0 B、h C、D を押すたびに1刻み進めて y（x⇄t で x）。4次のルンゲ・クッタ法。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:SBR pgm:0 A' s07 rtn
            l:D r01 s06 r02 s04 c:SBR s05
            ( r06 + r03 / 2 ) s01 ( r04 + r07 * r03 / 2 ) s02 c:SBR a05 a05
            ( r04 + r07 * r03 / 2 ) s02 c:SBR a05 a05
            ( r06 + r03 ) s01 ( r04 + r07 * r03 ) s02 c:SBR a05
            ( r04 + r05 * r03 / 6 ) s02 r01 xt r02 rtn
            """),
        LibraryProgram("最大公約数・最小公倍数", ["a", "b", "→GCD", "→LCM"], usage: "a A、b B。C で最大公約数、D で最小公倍数。", """
            l:A s01 rtn l:B s02 rtn
            l:C r01 s03 r02 s04
            l:SUM ( r03 - ( r03 / r04 ) int * r04 ) x04 s03 cp r04 ne:SUM r03 rtn
            l:D C ( r01 * r02 / r03 ) rtn
            """),
        LibraryProgram("基数変換", ["基数", "10進→", "→10進"], usage: "基数（2〜10）A。10進の整数 B でその基数の表記、その基数の表記 C で10進。", """
            l:A s01 rtn
            l:B s02 r01 s06 10 s07 g:STO l:C s02 10 s06 r01 s07
            l:STO 2 xt r01 lt:CE 0 s03 1 s04
            l:SUM ( r02 / r06 ) int s05 ( ( r02 - r05 * r06 ) * r04 ) a03 r07 p04 cp r05 s02 ne:SUM r03 rtn
            l:CE 0 1/x rtn
            """),
    ])

    static let electrical = LibraryModule(id: 11, name: "電気", programs: [
        LibraryProgram("リアクタンスと共振", ["周波数", "L", "C", "→XL", "→XC"], ["", "", "", "", "→共振 f"], usage: "周波数（Hz）A、L（H）B、C（F）C。D と E でリアクタンス（Ω）、E' で共振周波数。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:D ( 2 * pi * r01 * r02 ) rtn l:E ( 2 * pi * r01 * r03 ) 1/x rtn
            l:E' ( 2 * pi * ( r02 * r03 ) sqrt ) 1/x rtn
            """),
        LibraryProgram("直列・並列インピーダンス", ["R", "直列に追加", "並列に追加", "→大きさ", "→位相"], ["X", "", "", "", "初期化"],
                       usage: "E' で初期化。素子の抵抗 A とリアクタンス A' を入れ、B で直列、C で並列につなぐ（最初の素子は B）。結果は抵抗分、x⇄t でリアクタンス分。D で大きさ、E で位相（度）。", """
            l:E' 0 s01 s02 s03 s04 rtn
            l:A s03 0 s04 r03 rtn l:A' s04 rtn
            l:SUM r02 xt r01 rtn
            l:B r03 a01 r04 a02 g:SUM
            l:C ( r01 * r03 - r02 * r04 ) s05 ( r01 * r04 + r02 * r03 ) s06 ( r01 + r03 ) s07 ( r02 + r04 ) s08
            ( r07 sq + r08 sq ) s09 ( ( r05 * r07 + r06 * r08 ) / r09 ) s01 ( ( r06 * r07 - r05 * r08 ) / r09 ) s02 g:SUM
            l:D ( r01 sq + r02 sq ) sqrt rtn l:E deg r01 xt r02 rp rtn
            """),
        LibraryProgram("RC 低域フィルタ", ["R", "C", "→遮断 f", "f→利得 dB", "f→位相"], usage: "R（Ω）A、C（F）B。C で遮断周波数、周波数 D で利得（dB）、周波数 E で位相（度）。", """
            l:A s01 rtn l:B s02 rtn
            l:C ( 2 * pi * r01 * r02 ) 1/x s03 rtn
            l:D s04 C ( ( 1 + ( r04 / r03 ) sq ) log * 10 neg ) rtn
            l:E s04 C deg ( r04 / r03 ) atan neg rtn
            """),
        LibraryProgram("オームの法則", ["電圧", "電流", "抵抗"], ["→電圧", "→電流", "→抵抗", "→電力"], usage: "電圧 A、電流 B、抵抗 C のうち2つを入れ、残りを 2nd 側のキーで求める。D' で電力（電圧と電流から）。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:A' ( r02 * r03 ) s01 rtn l:B' ( r01 / r03 ) s02 rtn l:C' ( r01 / r02 ) s03 rtn l:D' ( r01 * r02 ) rtn
            """),
        LibraryProgram("デシベル", ["電圧比→dB", "電力比→dB", "dBm→W"], ["dB→電圧比", "dB→電力比", "W→dBm"], usage: "値を入れて押す。2nd 側は逆の換算。", """
            l:A ( ce log * 20 ) rtn l:B ( ce log * 10 ) rtn l:C ( ce / 10 - 3 ) p10 rtn
            l:A' ( ce / 20 ) p10 rtn l:B' ( ce / 10 ) p10 rtn l:C' ( ce log * 10 + 30 ) rtn
            """),
    ])

    static let agriculture = LibraryModule(id: 12, name: "農業", programs: [
        LibraryProgram("飼料の配合", ["成分1 %", "成分2 %", "目標 %", "総量→量1", "→量2"], usage: "2種類の飼料の成分% A と B、目標% C、作る量 D で飼料1の量、E で飼料2の量。目標が範囲外だと点滅。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:D s04 ( ( r03 - r02 ) / ( r01 - r02 ) ) s05 cp lt:CE 1 xt ( r05 - .0000000001 ) ge:CE ( r04 * r05 ) rtn
            l:E ( r04 * ( 1 - r05 ) ) rtn
            l:CE 0 1/x rtn
            """),
        LibraryProgram("出産予定日", ["交配日", "牛 283日", "豚 114日", "羊 150日", "馬 340日"], ["n 日後"], usage: "交配日 A を MMDD.YYYY で入れ、B〜E で予定日。日数 A' で任意の日数後の日付。", """
            l:A ufix c:SBR s00 0 rtn
            l:B 283 g:SUM l:C 114 g:SUM l:D 150 g:SUM l:E 340 g:SUM l:A' g:SUM
            l:SUM ( ce + r00 - 60 ) s04 ( r04 / 146097 ) int s05 ( r04 - r05 * 146097 ) s04
            ( ( r04 - ( r04 / 1460 ) int + ( r04 / 36524 ) int - ( r04 / 146096 ) int ) / 365 ) int s06
            ( r04 - 365 * r06 - ( r06 / 4 ) int + ( r06 / 100 ) int ) s07
            ( ( 5 * r07 + 2 ) / 153 ) int s08 ( r07 - ( ( 153 * r08 + 2 ) / 5 ) int + 1 ) s02
            ( r06 + 400 * r05 ) s03 10 xt r08 ge:RCL ( r08 + 3 ) g:Exc
            l:RCL op:23 ( r08 - 9 ) l:Exc s01 ( r01 * 100 + r02 + r03 / 10000 ) fix:4 rtn
            """ + " " + dayNumber),
        LibraryProgram("播種量", ["株数/m²", "千粒重 g", "発芽率 %", "→kg/ha", "ha→kg"], usage: "目標株数 A、千粒重（g）B、発芽率% C。D で1ヘクタールの播種量、面積（ha）E で総量。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:D ( r01 * r02 / r03 ) rtn l:E s04 ( r01 * r02 / r03 * r04 ) rtn
            """),
        LibraryProgram("水分補正", ["重量", "水分 %", "基準 %", "→補正重量"], usage: "穀物の重量 A、測った水分% B、基準の水分% C。D で基準水分での重量。", """
            l:A s01 rtn l:B s02 rtn l:C s03 rtn
            l:D ( r01 * ( 100 - r02 ) / ( 100 - r03 ) ) rtn
            """),
    ])

    static let rpn = LibraryModule(id: 13, name: "RPN 電卓", programs: [
        LibraryProgram("RPN 4段スタック", ["ENTER", "+", "−", "×", "÷"], ["X⇄Y", "R↓", "yˣ", "全消去", "LAST X"],
                       usage: "3 A 4 B のように、数を入れて ENTER、次の数を入れて演算。結果と同じ数を続けて入れるときは、先に ENTER を押す。結果に +/- や √x などを直接使うと新しい数として積まれるので、符号は 1 +/- D、平方根は .5 C' のように演算で変える。", """
            l:SBR s04 ifn:1:SUM xt r05 rf:1 eq:SUM r02 s03 r01 s02 r05 s01 l:SUM r04 rtn
            l:STO s05 sf:1 rtn
            l:Exc r02 s03 r01 s02 r04 s01 rtn
            l:A c:SBR c:Exc rtn
            l:GTO s06 r02 s01 r03 s02 r04 s07 r06 g:STO
            l:B c:SBR ( r01 + r04 ) g:GTO l:C c:SBR ( r01 - r04 ) g:GTO
            l:D c:SBR ( r01 * r04 ) g:GTO l:E c:SBR ( r01 / r04 ) g:GTO
            l:C' c:SBR ( r01 ^ r04 ) g:GTO
            l:A' c:SBR x01 g:STO
            l:B' c:SBR r01 s06 r02 s01 r03 s02 r04 s03 r06 g:STO
            l:D' 0 s01 s02 s03 s04 s05 s07 rf:1 rtn
            l:E' c:SBR c:Exc r07 g:STO
            """),
    ])
}
