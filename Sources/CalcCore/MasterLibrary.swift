/// 本体に付属するモジュール。キーの割り当て、入出力、レジスタの使い方は公開されている操作仕様に合わせ、
/// プログラムはこのエミュレータ用に書き下ろした（実機の ROM とは内容も長さも異なる）。
extension LibraryModule {
    public static let master = LibraryModule(id: 1, name: "Master Library", programs: [
        LibraryProgram("自己診断・印字補助", usage: "SBR = で自己診断（正常なら 1）。SBR 2nd Write で識別番号。SBR CLR で統計レジスタを初期化。mm STO 00 の後は A〜E' が mm 番の同じキーを呼び、入出力を印字する。", """
            l:A prt pgm*:00 A prt rtn l:B prt pgm*:00 B prt rtn l:C prt pgm*:00 C prt rtn
            l:D prt pgm*:00 D prt rtn l:E prt pgm*:00 E prt rtn l:A' prt pgm*:00 A' prt rtn
            l:B' prt pgm*:00 B' prt rtn l:C' prt pgm*:00 C' prt rtn l:D' prt pgm*:00 D' prt rtn
            l:E' prt pgm*:00 E' prt rtn
            l:CLR 0 s01 s02 s03 s04 s05 s06 xt 0 rtn
            l:Write op:0 3013363717 op:2 3500000000 op:3 op:5 1 prt rtn
            l:= cp deg ( 30 sin + 60 cos - 1 ) ne:x=t ( 5 sq - 25 sqrt * 5 ) ne:x=t
            3 xt 4 rp xt ( ce - 5 ) cp ne:x=t
            2 pgm:24 A ( ce - 5.08 ) cp ne:x=t 410 pgm:25 A ( ce - 210 ) cp ne:x=t g:Write
            l:x=t 0 1/x rtn
            """),
        LibraryProgram("行列式・逆行列・連立方程式", ["n", "列;要素", "|A|", "行;b", "→x"], ["行;x", "→逆行列", "列;要素", "", "|A|,逆行列"],
                       usage: "n A。1 B の後、要素を列ごとに R/S。C で行列式。1 D の後 b を R/S、CLR E で解き、1 A' R/S で x を順に表示。CLR B' で逆行列、1 C' R/S で要素を表示。", """
            l:A s07 prt rtn
            l:B s02 1 s01 c:GTO r02 l:adv rs s*04 prt op:24 g:adv
            l:D s01 ( r07 + 2 ) s02 c:GTO r01 g:adv
            l:A' s01 ( r07 + 2 ) s02 c:GTO r01 g:prt
            l:C' s02 1 s01 c:GTO r02 l:prt rs r*04 prt op:24 g:prt
            l:E' C cp eq:Write B' l:Write r06 rtn
            l:GTO ( 7 + r01 + ( r02 - 1 ) * r07 ) s04 rtn
            l:SBR ( 7 + r03 + ( r02 - 1 ) * r07 ) s05 rtn
            l:stat+ 0 h:07 l:- r03 xt h:18 lt:+
            ( 7 + r01 + ( r03 - 1 ) * r07 ) s04 c:SBR ( r*04 * r*05 ) h:37 op:23 g:-
            l:+ h:17 rtn
            l:C 1 s06 s03
            l:STO r03 s02 s01 h:06 0 h:05
            l:RCL c:GTO r*04 abs xt h:15 ge:SUM xt h:05 r01 h:06
            l:SUM op:21 r01 xt r07 ge:RCL
            ( 7 + r07 sq + r03 ) s04 h:16 s*04
            cp h:15 eq:CE h:16 xt r03 eq:Prd 1 neg p06 c:Exc
            l:Prd r03 s02 c:SBR r*05 p06 r03 s01
            l:Dsz op:21 r01 xt r07 lt:Op r03 s02 c:GTO c:SBR r*05 d*04 r*04 h:07
            l:x=t op:22 r02 xt r07 lt:Dsz c:GTO c:SBR ( r*05 * h:17 ) m*04 g:x=t
            l:Op op:23 r03 xt r07 ge:STO r06 prt rtn
            l:CE 0 s06 prt rtn
            l:Exc h:16 s01 0 s02 l:mean op:22 r02 xt r07 lt:nop c:GTO c:SBR r*04 x*05 s*04 g:mean l:nop rtn
            l:E 0 s03 l:CLR op:23 r03 xt r07 lt:sq
            ( 7 + r03 + r07 sq ) s04 r*04 s01 ( r07 + 2 ) s02 c:GTO c:SBR r*04 x*05 s*04 g:CLR
            l:sq ( r07 + 2 ) s02 0 s01 l:sqrt op:21 r01 xt r07 lt:1/x
            1 s03 ( r01 - 1 ) h:08 c:stat+ c:GTO h:17 m*04 g:sqrt
            l:1/x ( r07 + 1 ) s01 l:^ op:31 cp r01 eq:int
            ( r01 + 1 ) s03 r07 h:08 c:stat+ c:GTO h:17 m*04 r01 s03
            ( 7 + r01 + ( r01 - 1 ) * r07 ) s05 r*05 d*04 g:^
            l:int 1 rtn
            l:B' 0 s02 l:ln op:22 r02 xt r07 lt:log r02 s01 c:GTO r*04 1/x s*04 0 s01
            l:sin op:21 r02 xt r01 ge:ln r01 s03 ( r02 - 1 ) h:08 c:stat+ c:GTO
            ( 7 + r02 + ( r02 - 1 ) * r07 ) s05 ( h:17 neg * r*05 ) s*04 g:sin
            l:log 0 s02 l:cos op:22 r02 xt r07 lt:tan r02 s01
            l:deg op:21 r01 xt r07 lt:cos ( r02 + 1 ) s03 ( r01 - 1 ) h:08 c:stat+ c:GTO
            ( h:17 + r*04 ) neg s*04 g:deg
            l:tan 0 s01 l:rad op:21 r01 xt r07 lt:grd 0 s02
            l:pr op:22 r02 xt r07 lt:rad r01 xt r02 ge:pi
            r01 s03 r07 h:08 c:stat+ c:GTO h:17 s*04 g:pr
            l:pi ( r02 + 1 ) s03 r07 h:08 c:stat+ c:GTO h:17 a*04 g:pr
            l:grd r07 s03 l:dms ( 7 + r03 + r07 sq ) s04 r*04 h:06 0 s01
            l:abs op:21 r01 xt r07 lt:xt r03 s02 c:GTO ( 7 + r01 + ( h:16 - 1 ) * r07 ) s05 r*04 x*05 s*04 g:abs
            l:xt dsz:3:dms 1 rtn
            """),
        LibraryProgram("行列の加算と乗算", ["m,n", "列;a", "列;b", "λ1,λ2", "λ1A+λ2B"], ["列;c", "行;x", "→Ax", "行;y"],
                       usage: "m A n A。1 B の後 A の要素を R/S。加算は 1 C で B の要素、λ1 D λ2 D、CLR E、1 A' R/S。乗算は 1 B' で x の列、C'、1 D' R/S で積の列を表示。", """
            l:A x04 s03 r04 prt rtn
            l:D x06 s05 r06 prt rtn
            l:GTO s01 ( 8 + ( r01 - 1 ) * r03 ) s07 rtn
            l:B c:GTO r01 l:adv rs s*07 prt op:27 g:adv
            l:C c:GTO ( r03 * r04 ) a07 r01 g:adv
            l:E ( r03 * r04 ) s02 l:SUM ( 7 + r02 ) s07 ( r07 + r03 * r04 ) s01
            ( r*07 * r05 + r*01 * r06 ) s*07 dsz:2:SUM 1 rtn
            l:A' c:GTO r01 l:prt rs r*07 prt op:27 g:prt
            l:B' s01 ( 7 + r03 * r04 + r01 ) s07 r01 g:adv
            l:C' 1 rtn
            l:D' s01 l:List rs c:= prt op:21 g:List
            l:= 0 h:07 r04 s02
            l:Prd ( 7 + r01 + ( r02 - 1 ) * r03 ) s07 r*07 h:06 ( 7 + r03 * r04 + r02 ) s07
            ( h:16 * r*07 ) h:37 dsz:2:Prd h:17 rtn
            """),
        LibraryProgram("複素数の四則", ["X", "X+Y", "X×Y", "Yˣ", "ˣ√Y"], ["Y", "X−Y", "X÷Y", "log X", "X⇄Y"],
                       usage: "X は実部 A、虚部 A。Y は実部 A'、虚部 A'。結果は実部を表示し、x⇄t で虚部。結果が次の X になる。", """
            l:A x02 s01 r02 rtn l:A' x04 s03 r04 rtn
            l:xt r02 xt r01 rtn
            l:B r03 a01 r04 a02 g:xt l:B' r03 m01 r04 m02 g:xt
            l:= s01 xt s02 g:xt
            l:C ( r01 * r04 + r02 * r03 ) xt ( r01 * r03 - r02 * r04 ) g:=
            l:C' ( ( r02 * r03 - r01 * r04 ) / ( r03 sq + r04 sq ) ) xt
            ( ( r01 * r03 + r02 * r04 ) / ( r03 sq + r04 sq ) ) g:=
            l:ln rad r03 xt r04 rp h:08 xt ln h:07 rtn
            l:pr exp xt pr s02 xt s01 g:xt
            l:D c:ln ( r01 * h:18 + r02 * h:17 ) xt ( r01 * h:17 - r02 * h:18 ) g:pr
            l:E c:ln ( ( r01 * h:18 - r02 * h:17 ) / ( r01 sq + r02 sq ) ) xt
            ( ( r01 * h:17 + r02 * h:18 ) / ( r01 sq + r02 sq ) ) g:pr
            l:D' c:ln r01 xt r02 rp s02 xt ln s01
            ( ( r02 * h:17 - r01 * h:18 ) / ( h:17 sq + h:18 sq ) ) xt
            ( ( r01 * h:17 + r02 * h:18 ) / ( h:17 sq + h:18 sq ) ) g:=
            l:E' r01 x03 s01 r02 x04 s02 0 rtn
            """),
        LibraryProgram("複素関数", ["X", "→r,θ", "X²", "√X", "1/X"], ["ln X", "eˣ"],
                       usage: "X は実部 A、虚部 A。結果は実部を表示し、x⇄t で虚部。角度はラジアン。", """
            l:A x02 s01 r02 rtn
            l:xt r02 xt r01 rtn l:= s02 xt s01 g:xt
            l:RCL rad r01 xt r02 rp rtn
            l:B c:RCL xt rtn
            l:C ( r01 sq - r02 sq ) xt ( 2 * r01 * r02 ) g:=
            l:D c:RCL ( ce / 2 ) xt sqrt xt pr g:=
            l:E ( r01 / ( r01 sq + r02 sq ) ) xt ( r02 neg / ( r01 sq + r02 sq ) ) g:=
            l:A' c:RCL s02 xt ln s01 g:xt
            l:B' rad r01 exp xt r02 pr g:=
            """),
        LibraryProgram("複素三角関数", ["X", "sin", "cos", "tan"], ["", "sin⁻¹", "cos⁻¹", "tan⁻¹"],
                       usage: "X は実部 A、虚部 A（ラジアン）。結果は実部を表示し、x⇄t で虚部。", """
            l:A x02 s01 r02 rtn
            l:xt r02 xt r01 rtn l:= s02 xt s01 g:xt
            l:SUM ( ( r02 exp + r02 neg exp ) / 2 ) rtn
            l:Prd ( ( r02 exp - r02 neg exp ) / 2 ) rtn
            l:B rad ( r01 sin * c:SUM ) xt ( r01 cos * c:Prd ) g:=
            l:C rad ( r01 cos * c:SUM ) xt ( r01 sin * c:Prd ) neg g:=
            l:D rad ( r01 cos sq + c:Prd sq ) h:08 ( r01 sin * r01 cos / h:18 ) xt ( c:Prd * c:SUM / h:18 ) g:=
            l:ln rad ( ( r01 + 1 ) sq + r02 sq ) sqrt h:07 ( ( r01 - 1 ) sq + r02 sq ) sqrt h:08 rtn
            l:log ( ( h:17 + h:18 ) / 2 ) ( ce + ( ce sq - 1 ) abs sqrt ) ln h:06 cp r02 lt:neg h:16 rtn
            l:neg h:16 neg rtn
            l:B' c:ln c:log s02 ( ( h:17 - h:18 ) / 2 ) asin s01 g:xt
            l:C' c:ln c:log neg s02 ( ( h:17 - h:18 ) / 2 ) acos s01 g:xt
            l:D' rad ( 1 - r01 sq - r02 sq ) xt ( 2 * r01 ) rp ( ce / 2 ) h:06 xt ( pi / 2 ) ge:tan
            ( h:16 - pi ) h:06
            l:tan ( ( ( r01 sq + ( r02 + 1 ) sq ) / ( r01 sq + ( r02 - 1 ) sq ) ) ln / 4 ) s02 h:16 s01 g:xt
            """),
        LibraryProgram("多項式の値", ["次数 n", "i;係数", "x→P(x)"], usage: "n A。0 B の後、定数項から順に R/S。x C で値を求める。", """
            l:A s04 prt rtn
            l:B s02 ( ce + 5 ) s01 r02 l:nop rs s*01 prt op:21 g:nop
            l:C s03 prt ( r04 + 5 ) s01 ( r04 + 1 ) s02 0
            l:1/x ( ce * r03 + r*01 ) op:31 dsz:2:1/x prt rtn
            """),
        LibraryProgram("関数の零点", ["下限 a", "上限 b", "刻み Δx", "誤差 ε", "→根"],
                       usage: "先に f(x) を本体のプログラムメモリに A' のラベルで書き、INV SBR で終える（x は表示に入っている。= と CLR は使わない）。その後 2nd Pgm 08 で選ぶ。a A、b B、必要なら Δx C、ε D。E を押すたびに次の根。根が尽きると 9.9999999 99 が点滅する。", """
            l:A s01 rtn
            l:B s02 ( ce - r01 ) s03 .01 s04 r02 rtn
            l:C s03 rtn l:D s04 rtn
            l:SBR pgm:0 A' rtn
            l:E r02 xt r01 ge:CE s05 c:SBR s06 cp eq:Prd
            r03 a01 r02 xt r01 lt:SUM r02 s01
            l:SUM r01 s07 c:SBR h:08 cp ( h:18 * r06 ) ge:E
            l:Exc ( r07 - r05 ) xt r04 ge:Fix
            ( ( r05 + r07 ) / 2 ) s08 c:SBR h:08 cp ( h:18 * r06 ) ge:RCL r08 s07 g:Exc
            l:RCL r08 s05 g:Exc
            l:Fix ( ( r05 + r07 ) / 2 ) rtn
            l:Prd r03 a01 r05 rtn
            l:CE 0 1/x rtn
            """),
        LibraryProgram("シンプソン積分（関数）", ["下限", "上限", "分割 n", "→積分"],
                       usage: "先に f(x) を A' のラベルで本体に書き、INV SBR で終える（x は表示に入っている）。その後 2nd Pgm 09 で選ぶ。下限 A、上限 B、偶数の n C、D で積分値。f(x) ではレジスタ 1〜5 を使わないこと。", """
            l:A s01 rtn l:B s02 rtn
            l:C s05 cp ( ce / 2 ) frac ne:CE r05 lt:CE ( ( r02 - r01 ) / r05 ) s03 rtn
            l:CE 0 1/x rtn
            l:SBR pgm:0 A' rtn
            l:D r01 c:SBR s04 r02 c:SBR a04 cp r03 eq:nop
            l:SUM 1 m05 cp r05 eq:= ( r01 + r05 * r03 ) c:SBR h:08 2 h:48 h:18 a04
            ( r05 / 2 ) frac cp eq:SUM h:18 a04 g:SUM
            l:= ( ( r02 - r01 ) / r03 + .5 ) int s05 ( r04 * r03 / 3 ) s04 l:nop rtn
            """),
        LibraryProgram("シンプソン積分（数表）", ["分割 n", "間隔 h", "i;f(x)", "→積分"],
                       usage: "偶数の n A、h B、0 C の後、f0 から順に R/S。D で積分値。", """
            l:A s05 cp ( ce / 2 ) frac ne:CE r05 eq:CE lt:CE prt rtn
            l:CE 0 1/x rtn
            l:B s03 prt rtn
            l:C s02 ( ce + 6 ) s01 r02 l:nop rs s*01 prt op:21 g:nop
            l:D r05 s02 ( 6 + r05 ) s01 r06 s04 r*01 a04
            l:SUM op:31 dsz:2:STO g:=
            l:STO ( r*01 * 2 ) a04 h:08 ( r02 / 2 ) frac cp eq:SUM h:18 a04 g:SUM
            l:= ( r04 * r03 / 3 ) s04 prt rtn
            """),
        LibraryProgram("三角形の解法 (1)", ["a", "b", "c, 角", "SSA→c", "SAS→c"], ["角A", "角B", "角C, 角A", "", "初期化"],
                       usage: "E' で初期化。三辺は a A b B c C。二辺と角Aは a A b B 角A C D。二辺と挟角は a A b B 角C C E。続けて三辺は A' B' C'、二辺と角A は B' C' で残りの角。二辺と挟角は B' で角B、C' で角A。三角形にならないと点滅。", """
            l:A s06 rtn l:B s01 rtn l:C s02 0 s03 r02 rtn
            l:D ( r01 * r02 cos + ( r06 sq - ( r01 * r02 sin ) sq ) sqrt ) s02 cp eq:CE lt:CE rtn
            l:CE 0 1/x rtn
            l:E ( r06 sq + r01 sq - 2 * r06 * r01 * r02 cos ) sqrt s02 1 s03 r02 rtn
            l:A' ( ( r01 sq + r02 sq - r06 sq ) / ( 2 * r01 * r02 ) ) acos rtn
            l:B' ( ( r06 sq + r02 sq - r01 sq ) / ( 2 * r06 * r02 ) ) acos rtn
            l:C' cp r03 ne:A' ( ( r06 sq + r01 sq - r02 sq ) / ( 2 * r06 * r01 ) ) acos rtn
            l:E' 0 s01 s02 s03 s06 rtn
            """),
        LibraryProgram("三角形の解法 (2)", ["a", "角", "角C", "→b", "→c"], ["ASA→角A", "SAA→角B", "面積"],
                       usage: "ASA は a A 角B B 角C C A'。SAA は a A 角A B 角C C B'。続けて D で b、E で c、C' で面積。", """
            l:A s07 rtn l:B s03 rtn l:C s04 rtn
            l:SUM ( 1 neg acos - r03 - r04 ) rtn
            l:A' r03 s06 c:SUM s05 rtn
            l:B' r03 s05 c:SUM s06 rtn
            l:D ( r07 * r06 sin / r05 sin ) s01 rtn
            l:E ( r07 * r04 sin / r05 sin ) s02 rtn
            l:C' ( ( r01 + r02 + r07 ) / 2 ) h:08
            ( h:18 * ( h:18 - r01 ) * ( h:18 - r02 ) * ( h:18 - r07 ) ) sqrt rtn
            """),
        LibraryProgram("円弧の解法", ["θ", "半径 r", "弧長 s", "弦 c", "→扇形"], ["→θ", "→r", "→s", "→c", "→弓形"],
                       usage: "θ（ラジアン）、r、s、c のうち、解ける2つを入力し、A'〜D' で残り、E で扇形、E' で弓形の面積。s と c の組は解けないので点滅。", """
            l:A s01 1 c:SUM r01 rtn l:B s02 2 c:SUM r02 rtn l:C s03 4 c:SUM r03 rtn l:D s04 8 c:SUM r04 rtn
            l:SUM rad xt r06 eq:nop s05 xt s06 l:nop rtn
            l:SBR ( r05 + r06 ) xt 3 eq:nop 5 eq:Prd 6 eq:RCL 9 eq:GTO 10 eq:STO 0 1/x rtn
            l:Prd ( r03 / r01 ) s02 rtn
            l:GTO ( r04 / 2 / ( r01 / 2 ) sin ) s02 rtn
            l:RCL ( r03 / r02 ) s01 rtn
            l:STO ( 2 * ( r04 / 2 / r02 ) asin ) s01 rtn
            l:A' c:SBR r01 rtn l:B' c:SBR r02 rtn
            l:C' c:SBR ( r01 * r02 ) s03 rtn
            l:D' c:SBR ( 2 * r02 * ( r01 / 2 ) sin ) s04 rtn
            l:E c:SBR ( r02 sq * r01 / 2 ) rtn
            l:E' c:SBR ( r02 sq * ( r01 - r01 sin ) / 2 ) rtn
            """),
        LibraryProgram("正規分布", ["x→Z(x)", "→Q(x)"], usage: "x A で密度 Z(x)、続けて B で上側確率 Q(x)。x の大きさが 15.11 を超えると点滅。", """
            l:A s03 ( ( ce sq / 2 ) neg exp / ( 2 * pi ) sqrt ) s01 r03 abs xt 15.11 lt:CE r01 rtn
            l:CE 0 1/x r01 rtn
            l:B ( 1 + .2316419 * r03 abs ) 1/x s02
            ( 1.330274429 * r02 - 1.821255978 ) ( ce * r02 + 1.781477937 ) ( ce * r02 - .356563782 )
            ( ce * r02 + .31938153 ) ( ce * r02 * r01 ) h:08 cp r03 lt:neg h:18 rtn
            l:neg ( 1 - h:18 ) rtn
            """),
        LibraryProgram("乱数", ["下限, 平均", "上限, σ", "一様", "", "種"], ["", "", "正規", "", "初期化"],
                       usage: "E' で初期化、種 E。下限 A 上限 B の後 C で一様乱数。平均 A 標準偏差 B の後 C' で正規乱数。SBR 2nd D.MS で 0〜1 の乱数。", """
            l:E' 0 s01 s02 s03 s04 s05 s06 xt 0 rtn
            l:E s09 rtn l:A s10 rtn l:B s11 rtn
            l:dms ( 24298 * r09 + 99991 ) s09 ( r09 / 199017 ) int s07 ( r09 - r07 * 199017 ) s09
            ( ( r09 / 1.99017 ) int / 100000 ) rtn
            l:C c:dms ( ce * ( r11 - r10 ) + r10 ) l:stat+ s08 stat+ r08 rtn
            l:C' rad ( ( c:dms ln * 2 neg ) sqrt * ( c:dms * 2 * pi ) cos * r11 + r10 ) g:stat+
            """),
        LibraryProgram("階乗・順列・組合せ", ["n", "r", "n!", "nPr", "nCr"], usage: "n A、r B。C で階乗、D で順列、E で組合せ。", """
            l:int s03 int abs xt r03 eq:CE 0 1/x l:CE xt rtn
            l:A c:int s01 rtn l:B c:int s02 rtn
            l:C 1 s04 cp r01 s03 eq:= l:Prd r03 p04 dsz:3:Prd l:= r04 rtn
            l:1/x 0 1/x rtn
            l:D r02 xt r01 lt:1/x 1 s04 cp r02 s03 eq:= l:SUM ( r01 - r02 + r03 ) p04 dsz:3:SUM g:=
            l:E r02 xt r01 lt:1/x 1 s04 cp r02 s03 eq:=
            l:^ 90 p10 xt r04 ge:pi ( r04 * ( r01 - r03 + 1 ) / ( r02 - r03 + 1 ) ) g:STO
            l:pi ( r04 / ( r02 - r03 + 1 ) * ( r01 - r03 + 1 ) )
            l:STO s04 dsz:3:^ g:=
            """),
        LibraryProgram("移動平均", ["個数 n", "値→平均"], ["", "", "", "", "初期化"], usage: "E' で初期化、n A。値を B で入れるたびに直近 n 個の平均を表示。", """
            l:E' 0 s02 s03 s04 rtn
            l:A s02 cp int ( ce - r02 ) ne:CE r02 eq:CE lt:CE 0 s03 s04 6 s01 r02 rtn
            l:CE 0 1/x rtn
            l:B s05 a04 r02 xt r03 ge:- op:23 g:+
            l:- r*01 m04 l:+ r05 s*01 op:21 ( r02 + 6 ) xt r01 lt:= 6 s01
            l:= ( r04 / r03 ) rtn
            """),
        LibraryProgram("複利", ["期数 N", "利率 %", "現在価値", "将来価値"], ["Sn", "(1+i)Sn", "an", "(1+i)an", "初期化"],
                       usage: "E' で初期化。N A、期間利率% B、PV C、FV D のうち3つを入れ、残りは 0 を入れて押すと求まる。A'〜D' は年金の係数。", """
            l:E' fix:2 0 rtn
            l:A cp eq:CE s01 rtn l:CE ( ( r04 / r03 ) ln / r09 ln ) s01 rtn
            l:B cp eq:CLR s02 l:SUM ( r02 / 100 ) s08 ( r08 + 1 ) s09 r02 rtn
            l:CLR ( ( ( r04 / r03 ) ^ r01 1/x - 1 ) * 100 ) s02 g:SUM
            l:C cp eq:Prd s03 rtn l:Prd ( r04 / r09 ^ r01 ) s03 rtn
            l:D cp eq:Exc s04 rtn l:Exc ( r03 * r09 ^ r01 ) s04 rtn
            l:A' ( ( r09 ^ r01 - 1 ) / r08 ) rtn
            l:B' ( A' * r09 ) rtn
            l:C' ( ( 1 - r09 ^ r01 neg ) / r08 ) rtn
            l:D' ( C' * r09 ) rtn
            """),
        LibraryProgram("年金", ["期数 N", "利率 %", "支払額", "PV/FV", "最終払い"], ["積立(期末)", "積立(期首)", "償還(期末)", "償還(期首)", "初期化"],
                       usage: "E' で初期化し、A'〜D' で種類を選ぶ。分かっている値を A〜E に入れ、求める値は 0 を入れて押す。最終払いが無いときは E を押さない。", """
            l:E' rf:1 0 s01 s02 s03 s04 s05 s10 ufix rtn
            l:A' sf:1 0 s10 rtn l:B' sf:1 1 s10 0 rtn l:C' rf:1 0 s10 rtn l:D' rf:1 1 s10 0 rtn
            l:SBR ( r03 * ( 1 + r08 * r10 ) ) s11 ( r09 ^ r01 neg ) s12 if:1:GTO r04 s06 r05 s07 rtn
            l:GTO 0 s06 r04 neg s07 rtn
            l:A ufix cp eq:ln s01 rtn
            l:ln c:SBR ( ( ( r11 - r08 * r07 ) / ( r11 - r08 * r06 ) ) ln / r09 ln ) s01 rtn
            l:B fix:4 cp eq:sin s02 l:SUM ( r02 / 100 ) s08 ( r08 + 1 ) s09 r02 rtn
            l:C fix:2 cp eq:Prd s03 rtn
            l:Prd c:SBR ( ( r06 - r07 * r12 ) * r08 / ( 1 - r12 ) / ( 1 + r08 * r10 ) ) s03 rtn
            l:D fix:2 cp eq:Exc s04 rtn
            l:Exc c:SBR if:1:Fix ( r11 * ( 1 - r12 ) / r08 + r05 * r12 ) s04 rtn
            l:Fix ( r11 * ( 1 - r12 ) / r08 / r12 ) s04 rtn
            l:E fix:2 cp eq:CE s05 rtn
            l:CE c:SBR ( ( r06 - r11 * ( 1 - r12 ) / r08 ) / r12 ) s05 rtn
            l:cos s08 ( ce + 1 ) s09 c:SBR ( r11 * ( 1 - r12 ) / r08 + r07 * r12 - r06 ) rtn
            l:sin 60 h:06 .0001 s13 c:cos s14 .0002
            l:tan c:cos s06 1 h:56 cp h:16 eq:CLR r06 eq:log xt r14 eq:CLR ( r06 * ( r08 - r13 ) / ( r14 - r06 ) ) s07 r08 s13 r06 s14
            r07 abs xt 11 neg p10 ge:= ( r08 + r07 ) g:tan
            l:CLR r08 abs xt .00005 ge:log 0 1/x rtn
            l:log 0 s07 l:= ( ( r08 + r07 ) * 100 ) s02 g:SUM
            """),
        LibraryProgram("日数と曜日", ["日付1", "日付2", "→日数", "→曜日"], usage: "日付は MMDD.YYYY（1582年以降）。A と B に入れて C で日数。D は曜日（0 が土曜、6 が金曜）。", """
            l:A c:SBR s04 0 rtn l:B c:SBR s05 0 rtn
            l:C ( r05 - r04 ) rtn
            l:D c:SBR h:08 ( h:18 - ( h:18 / 7 ) int * 7 ) rtn
            """ + " " + dayNumber),
        LibraryProgram("数当て", ["種", "出題", "予想→答", "回数"], ["計算機の番", "小さい", "大きい", "当たり"],
                       usage: "0〜1 の数 A、B で 1〜1023 の数を出題。予想 C に -1（小さい）、1（大きい）、0 の点滅（正解）で答える。計算機に当てさせるときは A'、答えは B' C' D'。", """
            l:A s09 0 rtn
            l:B pgm:15 c:dms ( ce * 1023 + 1 ) int s03 0 s04 rtn
            l:C s05 op:24 cp ( r05 - r03 ) eq:CE op:10 rtn l:CE 0 1/x 0 rtn
            l:D r04 rtn
            l:A' 9 s02 1 s04 512 s01 rtn
            l:SUM op:24 op:32 ( 2 ^ r02 ) rtn
            l:B' c:SUM a01 r01 rtn l:C' c:SUM m01 r01 rtn l:D' r04 rtn
            """),
        LibraryProgram("当座・貯蓄口座", ["残高", "入金", "出金", "期数→利息", "残高の設定"], ["当座", "貯蓄", "年利 %", "年間期数"],
                       usage: "A' で当座、B' で貯蓄を選ぶ。残高 E、入金 B、出金 C。利息は年利 C'、年間の期数 D'、経過期数 D。", """
            l:A' fix:2 xt 5 s10 xt rtn l:B' fix:2 xt 6 s10 xt rtn
            l:E s*10 rtn l:A r*10 rtn l:B a*10 r*10 rtn l:C m*10 r*10 rtn
            l:C' s07 rtn l:D' s01 ( r07 / r01 ) s02 ( r02 / 100 ) s08 r02 rtn
            l:D s01 r*10 s03 ( r03 * ( 1 + r08 ) ^ r01 ) s04 s*10 rtn
            """),
        LibraryProgram("度分秒の計算", ["n", "±p", "×a", "÷a"], usage: "n A（dd.mmss）。加減は p B（引くときは +/- を付ける）、乗除は C と D。結果は dd.mmss。", """
            l:A ufix dms s01 rtn
            l:B ufix dms ( ce + r01 ) l:SUM s01 g:dms
            l:C ( ce * r01 ) g:SUM
            l:D xt ( r01 / xt ) g:SUM
            """ + " " + showDMS),
        conversion("単位換算（長さ）", [("in", "cm", "2.54"), ("ft", "m", ".3048"), ("yd", "m", ".9144"),
                                      ("mi", "km", "1.609344"), ("mi", "海里", ".86897624")]),
        LibraryProgram("単位換算（体積・重さ・温度）", ["°F→°C", "floz→L", "gal→L", "oz→g", "lb→kg"], ["°C→°F", "L→floz", "L→gal", "g→oz", "kg→lb"],
                       usage: "値を入れて押す。2nd 側は逆の換算。", """
            l:A ( ( ce - 32 ) * 5 / 9 ) rtn l:A' ( ce * 9 / 5 + 32 ) rtn
            """ + pairs([("B", ".0295735296"), ("C", "3.785411784"), ("D", "28.34952313"), ("E", ".45359237")])),
    ])

    /// SBR SBR で呼ぶ。MMDD.YYYY を通算日数に直す（R01 月、R02 日、R03 年）。
    static let dayNumber = """
        l:SBR s03 ( ce int / 100 ) s01 ( r01 frac * 100 ) s02 r01 int s01 ( r03 frac * 10000 ) s03
        1582 xt r03 lt:CE 32 xt r02 ge:CE 13 xt r01 ge:CE
        3 xt r01 ge:sq ( r03 - 1 ) h:08 0 h:07 g:sqrt
        l:sq r03 h:08 ( .4 * r01 + 2.3 ) int h:07
        l:sqrt ( 365 * r03 + r02 + 31 * ( r01 - 1 ) - h:17 + ( h:18 / 4 ) int
        - ( .75 * ( ( h:18 / 100 ) int + 1 ) ) int ) rtn
        l:CE 0 1/x rtn
        """

    /// SBR 2nd D.MS で呼ぶ。十進の度（時間）を秒まで四捨五入し、dd.mmss で表示する。
    /// 結果をそのまま次の計算に使えるよう、端数を残さず秒の整数から組み立てる（S 秒なら S÷10000＋総分×.004＋時×.4）。
    static let showDMS = """
        l:dms h:06 op:10 h:07 ufix ( h:16 * 3600 + .5001 * h:17 ) int h:06
        ( h:16 / 10000 + ( h:16 / 60 ) int * .004 + ( h:16 / 3600 ) int * .4 ) fix:4 rtn
        """

    static func pairs(_ list: [(String, String)]) -> String {
        list.map { " l:\($0) ( ce * \($1) ) rtn l:\($0)' ( ce / \($1) ) rtn" }.joined()
    }

    /// 係数を掛ける換算と、その逆の換算を A〜E と A'〜E' に割り当てる。
    static func conversion(_ title: String, _ list: [(String, String, String)]) -> LibraryProgram {
        LibraryProgram(title, list.map { "\($0.0)→\($0.1)" }, list.map { "\($0.1)→\($0.0)" },
                       usage: "値を入れて押す。2nd 側は逆の換算。",
                       pairs(zip(["A", "B", "C", "D", "E"], list).map { ($0, $1.2) }))
    }
}
