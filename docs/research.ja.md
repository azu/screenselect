# 手前の小窓に隠れた予定をどう選ぶか

[English](research.md)

[Grok Botの紹介動画](https://x.com/bot/status/2131436802481467495)では、Slackのスレッド、表計算の表、カレンダーの日付を指して質問できる。選びたい予定の一部に別の窓が重なっていたら、何が選ばれるだろうか。

ScreenSelectでは、ポインターを動かさなくても結果が変わる理由を3つに分けて試せる。以下はmacOSで再現できる仕組みを説明する。紹介動画だけでは、Grok Botが実際にどの方法を使っているかまでは分からない。

## どの窓を選ぶか

カレンダーの予定に計算機の小窓が重なっているとする。ポインターの下で一番手前にあるのは計算機だ。選択対象を通常の窓に絞ると、背後のカレンダーを選べる。ScreenSelectの内蔵デモでは、小窓の上で**Space**を押すと、手前のパネルと背後の表を切り替えられる。

この方法が使えるかどうかは、小窓の表示方法による。カレンダーと同じ窓の中に描かれたポップアップは、窓のレイヤーで絞り込んでも分離できない。

## どこに枠を付けるか

[macOSのアクセシビリティAPI](https://developer.apple.com/documentation/applicationservices/1462077-axuielementcopyelementatposition?language=objc)を使うと、指定した位置にあるUI要素を調べられる。[計算機の実機デモ](assets/calculator-live.webm)では、青枠がボタンごとに移動し、ラベルも数字から「Multiply」のような演算名に変わる。

表計算アプリによっては、表全体が1つの要素として扱われる。要素の情報だけでは範囲を絞れないとき、ScreenSelectは画像の中でポインターを囲む四辺を探す。文字を読まずに空のセルも選べる一方で、薄い罫線を見落としたり、文字を罫線と誤認したりすることがある。

## 画像には何が写るか

[ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit/sccontentfilter?changes=_8)では、1つの窓を撮影することも、指定した窓を除いて画面を撮影することもできる。同じ枠でも、撮影元を変えると写るものが変わる。

| 撮影元 | 枠の中に写るもの |
| --- | --- |
| カレンダーの窓だけ | 計算機に隠れた部分を含む予定 |
| ScreenSelectを除いた画面 | 予定の見えている部分と、その上に重なった計算機 |

比べるには、**Standard windows only**のまま、**Include overlapping windows in screen captures**の設定を変えて同じ範囲を2回ドラッグする。対象の窓を変えずに、撮影元だけを切り替えられる。
