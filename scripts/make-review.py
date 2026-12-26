#!/usr/bin/env python3
"""docs/06-レビューガイド.html を作る。

確認項目の文章はこのファイルに、コードと行番号は Sources/ から取り出す。
コードを変えたら実行し直す。古いままだと CI が失敗する。
"""
import os
import re
from html import escape

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
OUT = 'docs/06-レビューガイド.html'
REPO = 'https://github.com/Masakai/ano-dentaku'
VERSION = re.search(r'ShortVersionString</key><string>([^<]+)', open('scripts/build-app.sh').read())[1]


def tests(folder):
    return sum(open(f'Tests/{folder}/{f}').read().count('@Test') for f in os.listdir(f'Tests/{folder}') if f.endswith('.swift'))


T1, T2 = tests('CalcCoreTests'), tests('CalcAppTests')

# ---- 図 ----

def n(f):
    return sum(1 for l in open('Sources/'+f+'.swift') if l.strip() and not l.strip().startswith('//'))
def box(x,y,w,h,t,sub='',c='b'):
    ty=y+h/2+(5 if not sub else -4)
    s=f'<rect class="{c}" x="{x}" y="{y}" width="{w}" height="{h}" rx="8"/><text class="t {c}t" x="{x+w/2}" y="{ty}">{t}</text>'
    if sub: s+=f'<text class="s {c}t" x="{x+w/2}" y="{y+h/2+15}">{sub}</text>'
    return s
def arrow(p,label='',lx=0,ly=0,a='middle',c=''):
    s=f'<path class="l {c}" d="{p}" marker-end="url(#a)"/>'
    if label: s+=f'<text class="s" style="text-anchor:{a}" x="{lx}" y="{ly}">{label}</text>'
    return s
def txt(x,y,t,a='middle',c='s'): return f'<text class="{c}" style="text-anchor:{a}" x="{x}" y="{y}">{t}</text>'
def fig(w,h,body,cap,label):
    return f'<figure><div class="scroll"><svg viewBox="0 0 {w} {h}" style="min-width:{min(w,680)}px" role="img" aria-label="{label}">{body}</svg></div><figcaption>{cap}</figcaption></figure>'

# 1 全体
f1=fig(900,400,
 '<rect class="z" x="20" y="20" width="560" height="150" rx="12"/><rect class="z" x="20" y="220" width="560" height="160" rx="12"/>'
 +txt(36,44,'CalcApp（画面・SwiftUI）','start','h')+txt(36,244,'CalcCore（計算エンジン・画面に依存しない）','start','h')
 +box(40,70,220,76,'各 View','本体、LED、カード、一覧')+box(340,70,220,76,'AppState','橋渡し、実行の進行、保存','k')
 +box(340,270,220,86,'Calculator ＋ Execute','状態、キー処理、命令の実行','k')+box(40,270,100,86,'Module','74本')+box(160,270,100,86,'Card','読み書き')
 +arrow('M260 96 H336','操作',298,88)+arrow('M340 124 H264','表示用の値',300,142)
 +arrow('M420 146 V266','press・run・insert',412,200,'end')+arrow('M480 270 V150','display・tape など',488,200,'start')
 +arrow('M260 313 H336')
 +box(680,50,190,56,'state.json','保存ファイル','o')+box(680,130,190,56,'カードの JSON','書き出し・取り込み','o')
 +arrow('M560 90 H676','保存・復元',620,82)+arrow('M560 130 L676 152','',0,0)
 +box(680,262,190,100,f'テスト {T1+T2}件',f'エンジン{T1}、画面側{T2}','g')+arrow('M680 312 H584'),
 '画面は CalcCore を呼ぶだけで、計算の規則を持たない。外部から入るデータは橙の2つのファイルだけで、どちらも AppState を通る。',
 '画面側の CalcApp と計算エンジンの CalcCore の関係図')
# 2 キー
f2=fig(900,470,
 box(20,30,150,56,'press(key)','入口','k')
 +arrow('M170 58 H206')
 +box(210,20,210,76,'今の状態で受け付けるか','電源・実行中・カード待ち')
 +arrow('M420 58 H476','2nd・INV を処理',448,14)
 +box(480,30,180,56,'handle(code)','キーコードに変換済み')
 +arrow('M660 58 H716','',0,0)+box(720,30,160,56,'feed(code)','番地や番号の続き')
 +txt(690,50,'続き')
 +arrow('M530 86 V146','LRN 中',520,122,'end')+arrow('M610 86 V146','計算中',620,122,'start')
 +box(400,150,160,56,'learn(code)','メモリへ書く')+box(580,150,170,56,'keyboard(code)','手操作の命令')
 +arrow('M665 206 V256','命令がそろった',675,236,'start')+arrow('M800 86 V284 H754')
 +box(580,260,170,56,'perform()','1命令を手渡す')
 +arrow('M580 288 H476')+box(292,254,180,68,'execute(op)','Execute.swift','k')
 +box(20,254,190,68,'step() → next()','メモリから1命令')
 +arrow('M210 288 H288')
 +arrow('M382 322 V372')+box(262,376,240,68,'x・メモリ・表示形式を更新','エラーなら error = true')
 +arrow('M262 410 H214')+box(20,376,190,68,'AppState.refresh()','表示用の値を写す'),
 '命令の意味を確かめる場所は execute の1か所で済む。LRN、SST、R/S のように実行を制御するキーは、keyboard の中で処理が終わる。LRN 中は feed もメモリへ書く。',
 'キーを押してから表示が変わるまでの処理の流れ')
# 3 状態
f3=fig(900,400,
 box(360,160,180,72,'計算','.ready','k')
 +box(40,160,180,72,'書き込み','.learning')+box(680,160,180,72,'実行','.running')
 +box(360,310,180,66,'カード待ち','.waitingForCard')+box(360,24,180,60,'電源切','.off')
 +arrow('M360 182 H224','LRN',292,172)+arrow('M220 212 H356','LRN・満杯',290,236)
 +arrow('M540 182 H676','R/S・A〜E・SBR',608,172)+arrow('M680 212 H544','R/S・RST・停止',612,236)
 +arrow('M430 232 V306','2nd Write',420,274,'end')+arrow('M470 306 V236','差し込む・R/S',480,274,'start')
 +arrow('M770 232 V344 H544','プログラム中の Write',664,336)+arrow('M540 362 H810 V236','差し込むと再開',674,382)
 +arrow('M430 84 V156','入れる',420,124,'end')+arrow('M470 156 V88','切る',480,124,'start'),
 '状態は mode という1つの値（enum Mode）で持つので、2つの状態が重なることはない。電源はどの状態からも切れる。「満杯」は最後の番地まで書いたとき、「停止」は飛び先がないときなど。',
 '計算機の5つの状態と、状態を移すキー')
# 4 メモリ
def mem():
    x0,w=40,820; s=''
    for i in range(4):
        x=x0+i*w/4
        s+=f'<rect class="{"gz" if i<2 else "oz"}" x="{x}" y="60" width="{w/4}" height="64"/>'+txt(x+w/8,88,f'バンク{i+1}',c='t')+txt(x+w/8,108,f'{i*240:03d}〜{i*240+239}')
    s+=txt(x0+w/4,44,'プログラム 480ステップ（000〜479）',c='h')+txt(x0+w*3/4,44,'データ 60レジスタ（59 → 00）',c='h')
    s+=f'<path class="l red" d="M{x0+w/2} 50 V150"/>'+txt(x0+w/2,168,'区分の境界。n 2nd Op 17 で動く（n×10 レジスタ）')
    s+=txt(x0,212,'1レジスタ ＝ 8ステップ。例：−0.025 ＝ −2.500000000000 × 10⁻²','start','h')
    for i,b in enumerate(['25','00','00','00','00','00','00','26']):
        x=x0+i*76; s+=f'<rect class="b" x="{x}" y="230" width="76" height="46"/>'+txt(x+38,259,b,c='t')
    s+=f'<path class="l n" d="M{x0+2} 286 v8 H{x0+6.5*76-3} v-8"/>'+txt(x0+3.2*76,312,'仮数 13桁')
    s+=f'<path class="l n" d="M{x0+6.5*76+3} 286 v8 H{x0+7.5*76-3} v-8"/>'+txt(x0+7*76,312,'指数 02')
    s+=f'<path class="l n" d="M{x0+7.5*76+3} 286 v8 H{x0+8*76-2} v-8"/>'+txt(x0+7.6*76,312,'符号 6','start')
    s+=txt(x0+8*76+20,250,'符号は 2（仮数が負）と','start')+txt(x0+8*76+20,270,'4（指数が負）の和','start')
    return s
f4=fig(900,330,mem(),'59 の初期状態。プログラムとデータは同じ memory（960バイト）を分け合い、レジスタ 00 は末尾にある。1バイトには 0〜99 だけが入る。',
 'メモリの配置と1レジスタの中身')
# 6 実行ループ
f6=fig(900,230,
 box(20,70,170,70,'runner（Task）','calc.running の間','k')+arrow('M190 105 H236')
 +box(240,70,190,70,'run(limit: 5000)','低速では1命令')+arrow('M430 105 H476')
 +box(480,70,170,70,'refresh()','LED と印字を更新')+arrow('M650 105 H696')
 +box(700,70,180,70,'8ミリ秒休む','低速 20、Pause 500')
 +arrow('M790 140 V194 H105 V144','まだ実行中なら、くり返す',450,186)
 +txt(790,40,'この間に R/S を受け付ける')+'<path class="l d" d="M790 46 V68"/>',
 '計算は画面と同じメインスレッドで動く。5,000命令ごとに休むので、無限ループでも画面が止まらない。',
 'プログラム実行のくり返し')
# 7 カード
f7=fig(900,390,
 box(330,16,240,52,'insert(card, side)','','k')+arrow('M450 68 V96')
 +box(310,100,280,56,'エラー中、または Fix 指定中か')
 +arrow('M590 128 H676','はい',632,120)+box(680,100,190,56,'拒否','数を点滅','o')
 +arrow('M450 156 V188','いいえ',460,176,'start')+box(330,192,240,50,'2nd Write の後か')
 +arrow('M330 217 H215 V262','はい（書く）',270,209)+arrow('M570 217 H685 V262','いいえ（読む）',632,209)
 +''.join(f'<rect class="b" x="{x}" y="266" width="370" height="108" rx="8"/>' for x in (30,500))
 +''.join(txt(48,292+i*24,t,'start') for i,t in enumerate(['表示が ±1〜±4 でなければ拒否','保護中のプログラムは書き写せない','負の番号なら保護付き（データ面は不可）','カードにバンクの240ステップを写す']))
 +''.join(txt(518,292+i*24,t,'start') for i,t in enumerate(['未記録の面は拒否','番号と区分がカードと合わなければ拒否','負の番号なら無視して読む（保護面は除く）','240ステップを丸ごとメモリに写す'])),
 'カードの1面は「バンク番号、区分、保護、240ステップ」の組。読み書きの可否は表示中の数で決まる。',
 'カードを差し込んだときの判断')
# 8 ライブラリ
f8=fig(900,150,
 box(20,40,250,70,'l:A sq rtn','ソースの記号')+arrow('M270 75 H346','assemble',308,66)
 +box(350,40,220,70,'76 11 33 92','キーコードの列','k')+arrow('M570 75 H646','next()',608,66)
 +box(650,40,230,70,'execute(op)','本体のプログラムと共通','k'),
 'A を押すと2乗して戻るだけの例。アセンブラは起動後に1度だけ働き、結果は実機のキーコードと同じ番号の列になる。',
 'ライブラリの記号がキーコードになり実行されるまで')


# ---- 確認項目 ----
# (見出し, 確かめること, 根拠や手がかり, [(押すキー, 正しい表示)], [(ファイル, 取り出す宣言)])
# 押すキーと表示は GuideTests が実際に動かして確かめる。末尾の ! は点滅を表す。
STEPS = [
    ('数の扱い', '13桁の10進数で計算し、10桁で表示するところまでを見ます。', [
        ('13桁に切り捨てているか',
         '四捨五入ではなく切り捨てるのが実機の仕様です。1÷3×3 は表示では 1 ですが、中身は 0.9999999999999 なので、1 を引くと差が残ります。割り算は、分子を14桁ずらしてから整数で割っています。その桁数で13桁に足りるかも見てください。',
         [('1 ÷ 3 × 3 =', '1.'), ('1 ÷ 3 × 3 − 1 =', '-1.-13')],
         [('CalcCore/Num', 'init(_ v: Int128, unit: Int)'), ('CalcCore/Num', 'static func + '), ('CalcCore/Num', 'static func * '), ('CalcCore/Num', 'static func / ')]),
        ('レジスタに入れた数が、同じ値で戻るか',
         '1レジスタは8バイトで、仮数13桁、指数2桁、符号1桁を詰めます（<a href="#memory">メモリの図</a>）。プログラムを書いた場所をレジスタとして読むこともできるので、どんな並びの8バイトでも異常終了してはいけません。',
         [('. 0 2 5 +/− STO 0 1 CLR RCL 0 1', '-0.025')],
         [('CalcCore/Num', 'var steps: [UInt8]'), ('CalcCore/Num', 'init(steps: ArraySlice<UInt8>)')]),
        ('表示の桁数と丸めが正しいか',
         '計算の中身は切り捨て、表示は四捨五入です。丸めで桁が増える数（9.99… が 10 になる場合）と、指数表示に切り替わる境目を見てください。',
         [('2 ÷ 3 =', '.6666666667'), ('2 ÷ 3 = 2nd Fix 5', '0.66667'), ('9 . 9 9 9 2nd Fix 2', '10.00')],
         [('CalcCore/DisplayFormat', 'func string('), ('CalcCore/DisplayFormat', 'func shown('), ('CalcCore/DisplayFormat', 'func needsExponent(')]),
    ]),
    ('キー入力と状態', '押したキーが、今の状態に応じて正しく振り分けられるかを見ます。', [
        ('状態の移り変わりに抜けがないか',
         '<a href="#state">状態の図</a>と見比べてください。実行中に受け付けるのは R/S と RST だけ、カード待ちでは R/S だけです。1.1.1 までは状態を別々の変数で持っていて、実行中と書き込み中が重なる不具合がありました。',
         [('LRN 5 R/S LRN RST R/S', '5.')],
         [('CalcCore/Calculator', 'enum Mode: Equatable'), ('CalcCore/Calculator', 'func press('), ('CalcCore/Calculator', 'func stop()'), ('CalcCore/Calculator', 'func keyboard(')]),
        ('命令に続く番号や番地を、途中でやめても崩れないか',
         'STO 7 + のように1桁で別のキーを押すと、番号は 07 で確定し、続けて + が働きます。番号を1つも押さずに別のキーを押したときと、確定した瞬間にプログラムが動き出すとき（SBR 0 の後の打鍵）が間違えやすい箇所です。',
         [('5 STO 7 + 1 = SUM 7 RCL 0 7', '11.'), ('STO +', '0.!')],
         [('CalcCore/Calculator', 'func operandList('), ('CalcCore/Calculator', 'func feed('), ('CalcCore/Calculator', 'func emitAddress('), ('CalcCore/Calculator', 'func finishOperand(')]),
        ('数の打ち込みと打ち直しが正しいか',
         '数字は10桁まで、指数を付けるときは仮数8桁までです。指数は3桁目を打つと最後の2桁が残ります。EE の後の +/− は指数の符号を変え、小数点を押すと仮数に戻ります。',
         [('1 2 3 4 5 6 7 8 9 0 1', '1234567890'), ('4 . 9 6 2 +/− EE 1 2 +/−', '-4.962-12'), ('1 EE 2 3 4', '1 34')],
         [('CalcCore/Calculator', 'struct Entry'), ('CalcCore/Execute', 'func enterDigit('), ('CalcCore/Execute', 'func enterPoint('), ('CalcCore/Execute', 'func changeSign('), ('CalcCore/Execute', 'func enterExponent('), ('CalcCore/Execute', 'func finishEntry(')]),
        ('LRN の編集が、データの領域に踏み込まないか',
         'Ins と Del はプログラムの領域だけを動かします。以前は境界の隣のレジスタを壊していました。領域の最後の番地と、全域をプログラムにした場合を見てください。命令の途中で領域が埋まったら、残りは捨てて計算モードに戻ります。',
         [('4 2 STO 5 9 LRN 2nd Ins LRN RCL 5 9', '42.')],
         [('CalcCore/Calculator', 'func learn('), ('CalcCore/Calculator', 'func emit(')]),
    ]),
    ('命令の実行', '電卓としての正しさを決める部分です。手操作とプログラムの両方がここを通ります。', [
        ('キーコードと処理の対応が正しいか',
         '命令はすべてこの <code>execute</code> の <code>switch</code> に並んでいます。番号はキーの行と列で決まり、2nd 側は列に5を足します（<a href="#words">用語</a>）。INV を付けたときの逆の働きと、INV が次の命令まで残らないことも見てください。',
         [('2 INV 2nd log', '100.'), ('1 3 +/− ÷ 5 = 2nd Int 2nd |x|', '2.'), ('6 STO 0 3 2 INV 2nd Prd 0 3 RCL 0 3', '3.')],
         [('CalcCore/Keys', 'var code: Int'), ('CalcCore/Keys', 'var code2: Int'), ('CalcCore/Execute', 'func execute(')]),
        ('演算の優先順位とかっこが正しいか',
         'yˣ、×÷、+− の順に優先します。保留は8個、かっこは9段までです（<a href="#aos">積み方の例</a>）。演算子を続けて押したときと、「(」の直後に押したときは点滅します（PP V-10）。点滅した後の計算の続け方は、資料で確かめられていません。',
         [('2 + 3 × 4 =', '14.'), ('4 × ( 5 + 9 ) ÷ ( 7 − 4 ) yˣ ( 2 + 3 ) =', '.2304526749')],
         [('CalcCore/Execute', 'func priority('), ('CalcCore/Execute', 'func binary('), ('CalcCore/Execute', 'func dropDangling('), ('CalcCore/Execute', 'func collapse('), ('CalcCore/Execute', 'func power(')]),
        ('範囲を超えた結果で、点滅と上限の値が出るか',
         '指数が 99 を超えると 9.9999999 99、−99 を下回ると 1. −99 を出して点滅します。負の数で符号が保たれるかも見てください。',
         [('5 ÷ 0 =', '9.9999999 99!'), ('9 EE 9 9 × 1 0 =', '9.9999999 99!'), ('1 EE 9 9 +/− ÷ 1 0 =', '1.-99!')],
         [('CalcCore/Execute', 'func check('), ('CalcCore/Execute', 'func divide('), ('CalcCore/Execute', 'func setX(')]),
        ('三角関数の角度と象限が正しいか',
         '度とグラードでは、直角の倍数で誤差が出ないように象限に分けて計算します。負の角度と360度を超える角度で、4つの場合分けが合っているかを見てください。',
         [('9 0 2nd sin', '1.'), ('9 0 2nd cos', '0.'), ('4 5 2nd tan', '1.'), ('3 0 +/− 2nd sin', '-0.5')],
         [('CalcCore/Execute', 'func sine('), ('CalcCore/Execute', 'func cosine('), ('CalcCore/Execute', 'func tangent('), ('CalcCore/Execute', 'func arc(')]),
        ('間接指定と範囲外のレジスタ',
         'Ind を付けると、レジスタの中身を番号として使います。範囲外の番号、負の数、小数、とても大きな数で、メモリの外を読まないことを確かめてください。',
         [('7 STO 0 4 4 STO 0 9 RCL 2nd Ind 0 9', '7.'), ('STO 6 0', '0.!')],
         [('CalcCore/Execute', 'func withRegister('), ('CalcCore/Execute', 'func indirect('), ('CalcCore/Execute', 'func readDigit('), ('CalcCore/Num', 'var int: Int')]),
        ('分岐の行き先と、くり返しの回数が正しいか',
         '飛び先のラベルは番地 000 から探し、最初に見つけたものを使います（PP D-1）。Dsz はレジスタを1減らし、0 でなければ飛びます。命令に続く番号がたまたま 76 だとラベルの始まりとみなしますが、実機でも同じかは未確認です。',
         [('LRN 2nd Lbl A STO 0 0 0 2nd Lbl B + 1 = 2nd Dsz 0 B R/S LRN 5 A', '5.')],
         [('CalcCore/Execute', 'func readAddress('), ('CalcCore/Execute', 'func resolve('), ('CalcCore/Execute', 'func branch('), ('CalcCore/Execute', 'func decrement(')]),
        ('サブルーチンから正しい場所に戻るか',
         '戻り番地は6段まで覚えます。7段目は覚えず、点滅もしません（PP D-2）。途中で止めたときの戻り番地は、RST か CP を押すまで残ります（PP IV-51）。停止中にライブラリを使うときは本体の番地を控え、R/S 2回で続きに戻します（PP V-43）。1回目の R/S で何が起きるかは、資料で確かめられていません。',
         [('LRN 2nd Lbl A B + 9 = INV SBR 2nd Lbl B 5 INV SBR LRN A', '14.')],
         [('CalcCore/Execute', 'func call('), ('CalcCore/Execute', 'func ret('), ('CalcCore/Execute', 'func select(')]),
        ('統計の式が正しいか',
         'レジスタ 01〜06 に、Σy、Σy²、N、Σx、Σx²、Σxy の順に積みます。標準偏差は N−1 で割り、Op 11 の分散は N で割ります。標準偏差は、丸めた平均を2乗しないように合計から直接求めます。',
         [('9 6 2nd Σ+ 8 1 2nd Σ+ 8 7 2nd Σ+ 7 0 2nd Σ+ 9 3 2nd Σ+ 7 7 2nd Σ+ 2nd x̄', '84.'),
          ('9 6 2nd Σ+ 8 1 2nd Σ+ 8 7 2nd Σ+ 7 0 2nd Σ+ 9 3 2nd Σ+ 7 7 2nd Σ+ INV 2nd x̄', '9.879271228')],
         [('CalcCore/Execute', 'func accumulate('), ('CalcCore/Execute', 'func mean('), ('CalcCore/Execute', 'func variances('), ('CalcCore/Execute', 'func squaredDeviations('), ('CalcCore/Execute', 'func deviation('), ('CalcCore/Execute', 'func line(')]),
        ('特殊機能（Op）の番号と働きが合っているか',
         'Op 10 は符号、11〜15 は統計、17 は区分の変更、20〜39 はレジスタの1増減です。範囲外の数を渡したときに、メモリの外を触らないことも見てください。',
         [('6 2nd Op 1 7', '479.59'), ('2nd Op 2 0 2nd Op 2 0 2nd Op 3 0 RCL 0 0', '1.'), ('2nd Op 4 1', '0.!')],
         [('CalcCore/Execute', 'func special('), ('CalcCore/Execute', 'func showPartition('), ('CalcCore/Execute', 'func download(')]),
        ('印字が実機の用紙と合っているか',
         '用紙は20桁です。命令の記号、項目ごとの桁位置、指数のある数の並び、TRACE で印字する順を、マニュアルの印字例（PP VI-4〜11）と見比べてください。例そのものは <code>EngineTests</code> の <code>listings</code> と <code>traceExample</code> にあります。STO や GTO に続く番号をトレースでどう印字するかは、資料で確かめられていません。',
         [],
         [('CalcCore/Keys', 'func symbolField('), ('CalcCore/Execute', 'func text('), ('CalcCore/Execute', 'func printed('), ('CalcCore/Execute', 'func printStep('), ('CalcCore/Execute', 'func listProgram('), ('CalcCore/Execute', 'func listRegisters('), ('CalcCore/Execute', 'func listLabels('), ('CalcCore/Execute', 'var tracesNow'), ('CalcCore/Execute', 'func traceAndExecute('), ('CalcCore/Execute', 'func traceLine('), ('CalcCore/Execute', 'func operandText(')]),
    ]),
    ('保存とカード', '外から来るデータと、待ち時間をはさむ処理を見ます。', [
        ('カードの読み書きの条件が合っているか',
         '<a href="#card">判断の図</a>と見比べてください。メニューの「たまにカードを読み損なう」をオンにすると約30回に1回わざと失敗させますが、初めはオフです。保護付きの面が、書き写しや強制読み込みで漏れないことも確かめてください。',
         [],
         [('CalcCore/CardReader', 'func insert('), ('CalcCore/CardReader', 'func write('), ('CalcCore/CardReader', 'func read(')]),
        ('壊れたファイルや細工したファイルを受け取らないか',
         '外から入るのは、保存ファイルとカードのファイルの2つだけです。ここで見落とした値は、後で配列の範囲外を読む原因になります。検査していない項目がないかを見てください。',
         [],
         [('CalcCore/Card', 'var isValid: Bool'), ('CalcCore/Calculator', 'func restore('), ('CalcCore/Calculator', 'func isValid(for'), ('CalcApp/AppState', 'struct Saved'), ('CalcApp/AppState', 'init(file: URL'), ('CalcApp/AppState', 'func addCard(')]),
        ('保存に失敗したとき、利用者に伝わるか',
         '保存は、終了時、ほかのアプリに移ったとき、カードが変わったときに行います。失敗が続くときは最初の1回だけ知らせ、終了時には必ず知らせます。',
         [],
         [('CalcApp/AppState', 'func save()'), ('CalcApp/AnoDentakuApp', '.onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification))')]),
        ('待っている間に状況が変わっても、正しく動くか',
         'カードは通り抜けるまで1.3秒かかり、プログラムは5,000命令ごとに休みます。その間に利用者はカードを捨てたり、電源を切ったり、キーを押したりできます。<code>await</code> の後で、前に調べたことを信じ続けていないかを見てください。',
         [],
         [('CalcApp/AppState', 'func passCard('), ('CalcApp/AppState', 'func update()'), ('CalcCore/Calculator', 'func run(limit'), ('CalcCore/Calculator', 'func step() {'), ('CalcCore/Calculator', 'func next(')]),
    ]),
]

# ---- コードの取り出し ----


def cut(path, start):
    """宣言を含む行から、字下げの同じ閉じかっこまでを、直前の説明コメントと一緒に取り出す。"""
    lines = open(f'Sources/{path}.swift').read().split('\n')
    hits = [i for i, l in enumerate(lines) if start in l and not l.strip().startswith('//')]
    assert len(hits) == 1, (path, start, hits)
    first = last = hits[0]
    # 宣言が2行に分かれていると、最初の行には { がない。
    if '{' not in lines[first] or lines[first].count('{') != lines[first].count('}'):
        indent = re.match(' *', lines[first])[0]
        last = next(i for i in range(first + 1, len(lines)) if re.match(indent + r'\}', lines[i]))
    while lines[first - 1].strip().startswith('//'):
        first -= 1
    return first + 1, lines[first:last + 1]


def is_code(line):
    return bool(line.strip()) and not line.strip().startswith('//')


def count(path):
    return sum(map(is_code, open(f'Sources/{path}.swift').read().split('\n')))


def paint(line):
    m = re.match(r'^(\s*)(//.*)$', line)
    return f'{m[1]}<i>{escape(m[2])}</i>' if m else escape(line)


seen = set()       # 対象の行。同じ行を2度数えない
targets = {}       # ファイルごとの対象項目
steps_html = []
for s, (title, lead, items) in enumerate(STEPS, 1):
    body = ''
    before = len(seen)
    for k, (question, how, examples, parts) in enumerate(items, 1):
        no = f'{s}-{k}'
        code = ''
        size = 0
        for path, start in parts:
            first, lines = cut(path, start)
            size += sum(map(is_code, lines))
            seen |= {(path, first + i) for i, l in enumerate(lines) if is_code(l)}
            targets.setdefault(path, []).append(no)
            code += (f'<p class="file"><a href="{REPO}/blob/main/Sources/{path}.swift">{path.split("/")[1]}.swift</a> {first}〜{first + len(lines) - 1}行</p>'
                     f'<pre class="code" data-file="{path}" data-first="{first}" style="counter-reset:n {first - 1}">'
                     + '\n'.join(f'<span>{paint(l)}</span>' for l in lines) + '</pre>')
        tries = ''.join(f'<li><kbd data-keys="{escape(a)}" data-shows="{escape(b)}">{escape(a)}</kbd> → <b>{escape(b.rstrip("!"))}</b>{"（点滅）" if b.endswith("!") else ""}</li>'
                        for a, b in examples)
        tries = f'<p class="m">アプリで試す（59 に Master Library を差し、1行ごとに電源を入れ直して、左から順に押す）</p><ul>{tries}</ul>' if tries else ''
        choices = ''.join(f'<label><input type="radio" name="r{no}" value="{v}"> {v}</label>' for v in ('問題なし', '指摘あり', '判断できない'))
        body += f'''<article id="c{no}" data-title="{question}">
<h4><span>{no}</span>{question}</h4>
<p>{how}</p>{tries}
<details><summary>対象のコードを見る（{size}行）</summary>{code}</details>
<div class="answer">{choices}</div>
<textarea id="t{no}" rows="2" aria-label="{no} のメモ" placeholder="気づいたこと（どの行で、どんなときに、何が起きるか）"></textarea>
</article>'''
    steps_html.append((title, lead, len(items), len(seen) - before, body))

FILES = [
    ('CalcCore/Execute', '命令の実行。優先順位、関数、分岐、統計、Op、印字'),
    ('CalcCore/Calculator', '状態、キー入力、LRN、電源、実行ループ'),
    ('CalcApp/AppState', 'エンジンと画面の橋渡し、保存、カードの通過'),
    ('CalcCore/CardReader', 'カードの読み書きの条件'),
    ('CalcCore/Card', 'カードの型と、取り込み時の検査'),
    ('CalcCore/Num', '13桁の10進数と、メモリ上の表現'),
    ('CalcCore/DisplayFormat', 'LED に出す文字列（Fix・EE・Eng）'),
    ('CalcCore/Keys', 'キー配列とキーコード'),
    ('CalcCore/Assembler', 'ライブラリ用の記号の変換'),
    ('CalcCore/Module', 'モジュールとプログラムの型'),
    ('CalcCore/MasterLibrary', '互換モジュール25本'),
    ('CalcCore/ExtraModules', '独自の12モジュール49本'),
    ('CalcCore/SampleCards', '付属カード5枚'),
    ('CalcApp/CalculatorView', '本体、キー、スロット、キーボード入力'),
    ('CalcApp/ContentView', 'カード、モジュール、プリンターの各パネル'),
    ('CalcApp/LEDView', '7セグメント表示'),
    ('CalcApp/TapeView', '印字した紙と、点の文字'),
    ('CalcApp/CardView', 'カードの絵と配色'),
    ('CalcApp/HelpView', 'ヘルプ'),
    ('CalcApp/AnoDentakuApp', '起動、ウインドウ、メニュー'),
]
total = sum(count(p) for p, _ in FILES)
checks = sum(s[2] for s in steps_html)
rows = ''.join(f'<tr><td><a href="{REPO}/blob/main/Sources/{p}.swift">{p.split("/")[1]}</a></td><td>{d}</td><td class="num">{count(p)}</td><td>'
               + ('、'.join(f'<a href="#c{n}">{n}</a>' for n in dict.fromkeys(targets.get(p, []))) or '対象外') + '</td></tr>' for p, d in FILES)
cards = ''.join(f'<a href="#s{i}"><b>{i}. {t}</b><span>確認 {n}件、コード {l}行</span><span class="done" data-step="{i}"></span></a>'
                for i, (t, _, n, l, _) in enumerate(steps_html, 1))
review = ''.join(f'<section id="s{i}"><h3>{i}. {t}</h3><p>{lead}</p>{b}</section>' for i, (t, lead, _, _, b) in enumerate(steps_html, 1))

CSS = ''':root{color-scheme:light dark;--bg:light-dark(#fff,#1b1614);--ink:light-dark(#2a201c,#f1e9dc);--mut:light-dark(#6a5b53,#b9aa9c);--line:light-dark(#d9d0c8,#4a3d37);--zone:light-dark(#f5f1ed,#261f1c);--key:#33261f;--keyt:#f7efdf;--or:light-dark(#fbdfcf,#5c2f18);--gr:light-dark(#e3e6cf,#3c4227);--red:light-dark(#c9241a,#ff6a5c)}
*{box-sizing:border-box;min-width:0}html{scroll-padding-top:16px}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.75 -apple-system,"Hiragino Sans","Noto Sans JP",sans-serif}
header{background:#33261f;color:#f7efdf;padding:clamp(28px,5vw,56px) max(5vw,16px)}
main{padding:0 max(5vw,16px) 64px}header>*,main>section{max-width:1040px;margin-inline:auto}
h1{font-size:clamp(28px,5vw,42px);line-height:1.2;margin:0 auto 12px}header p{margin-block:0 16px}
.led{display:flex;flex-wrap:wrap;gap:8px 32px;background:#1d0202;border-radius:10px;padding:14px 20px;color:#ff4a36}.led b{font-size:26px;font-variant-numeric:tabular-nums;margin-right:6px}.led span{color:#ffb3a8;font-size:14px}
nav{display:flex;flex-wrap:wrap;gap:4px 20px;margin-top:20px}nav a{color:#f0c46a;padding:6px 0}
section{padding-top:44px}h2{font-size:26px;line-height:1.35;margin:0 0 8px}h3{font-size:18px;margin:0 0 4px}h3 span{font-weight:400;font-size:14px;color:var(--mut);margin-left:10px}
p{max-width:44em;margin:0 0 12px}.m,figcaption{color:var(--mut);font-size:14px}a{color:light-dark(#a3400f,#f0a070)}
code{font:.92em ui-monospace,Menlo,monospace;overflow-wrap:anywhere}pre{background:var(--zone);border-radius:8px;padding:14px 16px;overflow-x:auto}
figure{margin:16px 0 20px}figcaption{max-width:52em;margin-top:8px}.scroll{overflow-x:auto}svg{display:block;width:100%;height:auto}
table{border-collapse:collapse;width:100%;font-size:15px}th,td{text-align:left;padding:8px 14px 8px 0;border-bottom:1px solid var(--line);vertical-align:top}th{font-size:14px;color:var(--mut)}.scroll table{min-width:640px}.num{white-space:nowrap;font-variant-numeric:tabular-nums}.bar{display:inline-block;height:10px;background:#d9661f;border-radius:2px;margin-right:8px}
ol.r{padding:0;margin:16px 0;list-style:none;counter-reset:r;display:grid;gap:20px}ol.r li{counter-increment:r;padding-left:48px;position:relative}ol.r li::before{content:counter(r);position:absolute;left:0;top:0;width:32px;height:32px;border-radius:8px;background:#33261f;color:#f7efdf;display:grid;place-items:center;font-weight:700}ol.r p{margin-bottom:4px}
dl{display:grid;grid-template-columns:minmax(0,9em) minmax(0,1fr);gap:8px 16px;margin:0}dt{font-weight:700}dd{margin:0}li{margin-bottom:6px}
text{fill:var(--ink);font-size:13px;text-anchor:middle}.t{font-size:15px;font-weight:700}.h{font-size:14px;font-weight:700}.s{font-size:13px}
rect.b{fill:var(--bg);stroke:var(--mut)}rect.k{fill:var(--key);stroke:var(--mut)}text.kt{fill:var(--keyt)}rect.o,.oz{fill:var(--or);stroke:var(--mut)}rect.g,.gz{fill:var(--gr);stroke:var(--mut)}.z{fill:var(--zone);stroke:var(--line)}
.l{fill:none;stroke:var(--mut);stroke-width:1.6}.red{stroke:var(--red);stroke-width:3;marker-end:none}.n{marker-end:none}.d{stroke-dasharray:4 4}#a path{fill:var(--mut)}
@media(max-width:600px){dl{grid-template-columns:minmax(0,1fr);gap:0}dd{margin-bottom:10px}}
h4{font-size:17px;margin:0 0 6px;line-height:1.5}h4 span{color:var(--mut);margin-right:10px;font-variant-numeric:tabular-nums}
section section{padding-top:32px}section section h3{font-size:22px}
article{border-top:1px solid var(--line);padding:20px 0}article ul{margin:0 0 12px;padding-left:20px}
kbd{font:.92em ui-monospace,Menlo,monospace;background:var(--zone);border-radius:4px;padding:2px 6px;overflow-wrap:anywhere}
summary{cursor:pointer;padding:10px 0;font-weight:700}.file{margin:8px 0 4px;font-size:14px;color:var(--mut)}
.code{font:13px/1.6 ui-monospace,Menlo,monospace;margin:0 0 12px;tab-size:4}.code span{counter-increment:n}.code span::before{content:counter(n);display:inline-block;width:3em;margin-right:1em;text-align:right;color:var(--mut);user-select:none}.code i{color:var(--mut);font-style:normal}
.answer{display:flex;flex-wrap:wrap;gap:4px 20px;margin:4px 0 8px}.answer label{padding:8px 0;cursor:pointer}
textarea{width:100%;font:16px/1.5 inherit;font-family:inherit;padding:10px;border:1px solid var(--mut);border-radius:8px;background:var(--bg);color:var(--ink);resize:vertical}
button{font:inherit;font-weight:700;padding:10px 20px;border:0;border-radius:8px;background:#33261f;color:#f7efdf;cursor:pointer;outline:1px solid var(--mut)}
:focus-visible{outline:3px solid #d9661f;outline-offset:2px}
.steps{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,220px),1fr));gap:12px;margin:16px 0}.steps a{display:grid;gap:2px;padding:14px 16px;border:1px solid var(--line);border-radius:8px;background:var(--zone);color:inherit;text-decoration:none}.steps span{font-size:14px;color:var(--mut)}'''

SCRIPT = '''{
const key = 'ano-dentaku-review-' + document.body.dataset.version;
const articles = [...document.querySelectorAll('article')];
const name = document.getElementById('name');
const result = document.getElementById('result');
let saved = {};
try { saved = JSON.parse(localStorage.getItem(key)) || {}; } catch {}
const no = a => a.id.slice(1);
const choice = a => a.querySelector('input:checked')?.value || '';
const note = a => a.querySelector('textarea').value.trim();
for (const a of articles) {
    const s = saved[no(a)] || {};
    for (const i of a.querySelectorAll('input')) i.checked = i.value === s.choice;
    a.querySelector('textarea').value = s.note || '';
}
name.value = saved.name || '';
const update = () => {
    const data = { name: name.value };
    for (const a of articles) data[no(a)] = { choice: choice(a), note: note(a) };
    try { localStorage.setItem(key, JSON.stringify(data)); } catch {}
    for (const d of document.querySelectorAll('.done')) {
        const own = articles.filter(a => no(a).startsWith(d.dataset.step + '-'));
        d.textContent = '回答 ' + own.filter(choice).length + ' / ' + own.length;
    }
    const lines = ['## Ano Dentaku ' + document.body.dataset.version + ' のレビュー結果', ''];
    if (name.value.trim()) lines.push('レビューした人：' + name.value.trim(), '');
    lines.push('回答 ' + articles.filter(choice).length + ' / ' + articles.length + ' 件', '');
    for (const a of articles) {
        if (!choice(a) && !note(a)) continue;
        lines.push('- **' + no(a) + ' ' + a.dataset.title + '**：' + (choice(a) || '未回答'));
        if (note(a)) lines.push(...note(a).split('\\n').map(l => '  > ' + l));
    }
    result.value = lines.join('\\n');
};
document.addEventListener('input', e => { if (e.target !== result) update(); });
document.getElementById('copy').addEventListener('click', async e => {
    result.select();
    try { await navigator.clipboard.writeText(result.value); } catch { document.execCommand('copy'); }
    e.target.textContent = 'コピーしました';
    setTimeout(() => { e.target.textContent = '結果をコピー'; }, 2000);
});
update();
}'''

html = f'''<!DOCTYPE html>
<html lang="ja">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Ano Dentaku レビューガイド</title>
<style>{CSS}</style>
</head>
<body data-version="{VERSION}">
<svg width="0" height="0" style="position:absolute;width:0" aria-hidden="true"><defs><marker id="a" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0 0 10 5 0 10z"/></marker></defs></svg>
<header>
<h1>Ano Dentaku レビューガイド</h1>
<p>TI-58C / TI-59 と操作互換の電卓エミュレータ（Swift、版 {VERSION}）のレビューを、このページだけで進められるようにまとめました。見てほしいコードはページの中に入っています。</p>
<div class="led"><div><b>{checks}</b><span>件の確認項目</span></div><div><b>{len(seen)}</b><span>行が対象（全体は {total:,}行）</span></div><div><b>{T1 + T2}</b><span>件の自動テストは実行済み</span></div></div>
<nav><a href="#start">進め方</a><a href="#review">レビュー</a><a href="#send">結果を送る</a><a href="#key">構造の図解</a><a href="#files">ファイル</a><a href="#words">用語</a></nav>
</header>
<main>
<section id="start"><h2>読む、答える、送るの3つで終わる</h2>
<ol>
<li>下の全体像を見てから、確認項目を選びます。1つのまとまりだけでも、1件だけでもかまいません。</li>
<li>「対象のコードを見る」を開いて読み、判断を選びます。気づいたことはメモ欄に書きます。入力はこのブラウザに残るので、途中で閉じても続きから始められます。</li>
<li>最後に<a href="#send">結果をコピー</a>して送ります。</li>
</ol>
<p>Swift を読まない方は、「アプリで試す」のキーを押して、表示が合うかを確かめるだけでも助かります。</p>
{{f1}}</section>

<section id="review"><h2>レビューする</h2>
<div class="steps">{cards}</div>
{review}</section>

<section id="send"><h2>結果を送る</h2>
<p>回答した項目がここにまとまります。コピーして <a href="{REPO}/issues/new">GitHub の Issue</a> に貼るか、依頼した人に送ってください。このページが自動で送信することはありません。</p>
<p><label for="name">お名前（なくてもかまいません）</label><br><input id="name" type="text" autocomplete="off" style="font:inherit;padding:8px;width:min(100%,320px)"></p>
<textarea id="result" rows="12" readonly aria-label="レビュー結果"></textarea>
<p style="margin-top:12px"><button id="copy" type="button">結果をコピー</button></p></section>

<section id="key"><h2>計算の命令は、手操作でもプログラムでも execute を通る</h2>{{f2}}
<p>たとえば <code>STO 0 5</code> は、STO で「レジスタ番号が2桁続く」と記録し（<code>operandList</code>）、0 と 5 を <code>feed</code> が受け取り、そろった時点で <code>perform</code> が実行します。</p></section>
<section id="state"><h2>計算機は5つの状態を行き来する</h2>{{f3}}</section>
<section id="memory"><h2>プログラムとデータは1本のメモリを分け合う</h2>{{f4}}
<p>実機と同じ配置なので、区分を変えると同じバイトがプログラムにもデータにも見えます。Ins と Del は境界の手前だけを動かします。</p></section>
<section id="aos"><h2>優先順位は、保留した演算を積んで処理する</h2>
<p><code>2 + 3 × 4 =</code> を押したときの変化です。<code>binary</code> が演算を積み、<code>collapse</code> が優先順位の高いものから済ませます。</p>
<div class="scroll"><table><thead><tr><th>押したキー</th><th>表示の値 x</th><th>保留中の数 hir</th><th>保留中の演算 operators</th><th>起きること</th></tr></thead><tbody>
<tr><td>2 +</td><td>2</td><td>2</td><td>+</td><td>足し算を保留する</td></tr>
<tr><td>3 ×</td><td>3</td><td>2、3</td><td>+、×</td><td>× は + より優先なので、+ を残して積む</td></tr>
<tr><td>4 =</td><td>14</td><td>（空）</td><td>（空）</td><td>3×4＝12、2＋12＝14 の順に済ませる</td></tr></tbody></table></div>
<p>かっこは、開いた時点の保留の数を <code>parens</code> に覚えておき、閉じたときにそこまでを計算します。保留は8個、かっこは9段までです。四則は整数で13桁に切り捨て、三角関数や対数は <code>Double</code> で計算してから13桁に直します。</p></section>
<section id="run"><h2>プログラムは少し進めては画面に戻る</h2>{{f6}}</section>
<section id="card"><h2>カードの読み書きは、表示中の数で決まる</h2>{{f7}}</section>
<section id="lib"><h2>ライブラリも同じ命令で動く</h2>{{f8}}
<p>ライブラリの74本は今回の対象に入れていません。計算の分野に詳しい方に、<a href="{REPO}/blob/main/docs/03-ライブラリ.md">使い方の一覧</a>のとおりに操作し、別の計算と答えを比べてもらうのが確実です。1.1.2 では AI が約4,600通りの操作で検算し、見つかった誤りを直しました。</p></section>

<section id="files"><h2>読むのは全体の約{round(len(seen) / total * 10)}割</h2>
<p>対象のファイルでも、印字のように誤りがすぐ目に見える処理は省いています。画面の見た目と操作は、アプリを使って確かめます。行数は空行とコメントを除いた数です。</p>
<div class="scroll"><table><thead><tr><th>ファイル</th><th>役割</th><th>行数</th><th>確認項目</th></tr></thead><tbody>{rows}</tbody></table></div>
<p style="margin-top:16px">手元で動かす場合は、macOS 15 以降と Xcode を用意して次を実行します。</p>
<pre>git clone {REPO}.git
cd ano-dentaku
swift test
bash scripts/build-app.sh
open "build/Ano Dentaku.app"</pre>
<p>実機の挙動の根拠と、確認できていない挙動は <a href="{REPO}/blob/main/docs/01-仕様.md">仕様</a> にあります。PP は公式マニュアル Personal Programming のページ番号です。</p></section>

<section id="words"><h2>コードを読むための用語</h2>
<dl>
<dt>x、t</dt><dd>x は表示中の値、t は比較と座標変換に使うもう1つの値</dd>
<dt>キーコード</dt><dd>キーの行と列で決まる2桁の番号。1行1列の A は 11。2nd 側は列に5を足す。数字キーだけは数字そのもの</dd>
<dt>ステップ</dt><dd>プログラムの1単位。キーコードなどの2桁が1つ入る</dd>
<dt>区分（partition）</dt><dd>メモリのうちデータに使うレジスタの組数。1組は10個</dd>
<dt>バンク</dt><dd>メモリを240ステップごとに分けた単位。カードの1面に入る量</dd>
<dt>HIR</dt><dd>保留中の数を入れる8個の内部レジスタ</dd>
<dt>Ind</dt><dd>レジスタの中身を番号や番地として使う間接指定</dd>
<dt>Pgm、Op</dt><dd>Pgm はライブラリのプログラムを選ぶ命令、Op は番号で選ぶ特殊機能</dd>
<dt>Dsz</dt><dd>レジスタを1減らし、0 でなければ飛ぶ命令。くり返しに使う</dd>
</dl></section>
</main>
<script>
{SCRIPT}
</script>
</body>
</html>
'''
for name, figure in [('f1', f1), ('f2', f2), ('f3', f3), ('f4', f4), ('f6', f6), ('f7', f7), ('f8', f8)]:
    html = html.replace('{' + name + '}', figure)
open(OUT, 'w').write(html)
print(f'{OUT}: 確認 {checks}件、対象 {len(seen)}行 / 全体 {total}行')
