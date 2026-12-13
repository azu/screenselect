# Grok Bot は画面のどこを選ぶか

macOS版1.11.1には、**ウィンドウを絞る → そのアプリからUIの情報を読む → 必要なら画像から小さい矩形を探す → 情報と画像を組にする**経路がある。前に見えているもの、青枠の対象、最終的な画像は別々に決まる。

## 観察と証拠の強さ

提供録画「画面収録 2026-12-13 9.10.48.mov」はX上の紹介動画を収録したもの。1.82秒ではSlackの発言、9.09秒ではSafariの「32,000×」のセル、14.55秒ではMessagesの吹き出しに枠と短いラベルが付く。10.91秒のファイル参照表示は選択後の処理。映像からは文字や枠の取得方法を判別できない。添付の許可画面も画面・音声へのアクセス要求を示すだけで、音声収録の実行やAXの使用は証明しない。

以下は2026-12-13に /Applications/Grok Bot.app/Contents 以下を読み取った結果。実行中の通信やサーバーの挙動は観測していない。識別子はこのビルドの検索用で、他の版では変わり得る。

| 調べたもの | 追跡の起点 |
|---|---|
| Info.plist | com.anysphere.sand、1.11.1 |
| Resources/app.asar | SHA-256 e586af806d749e131851832ea76639124a7a3e2445aaf7c25507cfbe62c53a14 |
| Helpers/Grok Bot Computer Use.app/Contents/MacOS/CUGrokBotService | SHA-256 4df400af2c05b7681aee56fbc8e51e584342d46f1f9d73dca5529f1538175b3d |
| Resources/app.asar.unpacked/dist/deps/sand-window-capture | index.jsとbuild/Release/sand_window_capture.nodeの公開関数・ObjCセレクタ |

## なぜ手前を飛ばすか

1. 補助アプリのCUInspect.InspectWindows.onScreenは、ID、所有PID、矩形、レイヤー、不透明度を読む。arm64の0x1001a8cf4でkCGWindowLayerを参照し、0x1001a8e7cと直後で構造体の+48と+56にレイヤーと不透明度を格納する。
2. ScreenInspector.inspectの点探索では矩形の先頭（構造体+16）を基準に、0x1001b8d94で+32を読み、非ゼロなら次へ進む。続く+40が0以下でも次へ進む。自プロセスを飛ばし、0x1001b8de0で座標を含むか判定する。範囲探索にも交差判定とレイヤー・不透明度の判定がある（0x1001b0f04、0x1001b15bc）。呼び出し側Pbtは自アプリのPIDと除外アプリの識別子も渡す。
3. つまり通常レイヤーの先頭と、全レイヤーの先頭は異なる。見た目が浮いていてもレイヤー0の別窓や、同じウィンドウ内に描いたポップアップにはこの説明を適用できない。ユーザーが見た個別の窓のレイヤーは未測定。

## 何を読み取るか

Electron側はホバー時にdetail=false、点の確定時にCYnでdetail=trueを指定する。KAtからinspect/element-at-point、範囲ではinspect/element-in-areaへ渡す。補助アプリにはLiveAXSource、InspectRendererTree.arm/probe、AXManualAccessibilityがあり、0x1001b2270に[位置から要素を取得するAPI](https://developer.apple.com/documentation/applicationservices/1462077-axuielementcopyelementatposition?language=objc)の呼び出しがある。権限不足はneeds_accessibilityとして扱う。

jAt、FJn、UJnでアプリ、ウィンドウ、要素の情報を検査する。要素には枠、役割、ラベル、値、URL、本文と任意のツリー（深さ・役割・テキスト）がある。C6とpytはページ名、URL、選択文字列、要素のツリーなどを整形し、onPickへcontextとscreenshotを渡す。ホバー用タグはmytで情報を絞る。ツリー全体を毎回送るという証拠はない。

## セルのような小さい枠

YDは要素の矩形、なければ窓の矩形を使う。EYnでは要素がないか、label・value・urlがすべてnullのときだけ追加判定に進む。ueは小さすぎる元領域を除外する。e_tは座標を画像のピクセルに変換し、nYnはポインターから左右上下へ境界を反復探索する。eYnは隣接画素の色差や線上の色の揃い方を見る。候補面積が元の25%を超えると棄却する。採用時には範囲を再調査する。これは文字認識を必要としない。録画のセルがAXCellだったのか画像判定だったのかは不明。

## 青枠と画像が違う理由

| 操作 | CYnからy9nへ渡す撮影元 | 予想される結果 |
|---|---|---|
| 通常の点選択 | window_part、窓IDと相対矩形 | 手前の別窓は写らない |
| 画像判定で採用した枠、手動範囲 | screen、矩形とhiddenWindowIds | 自分の窓と指定IDを除いた合成画面。別窓が残る可能性がある |
| frozen状態 | 確定時に撮影元を上書き | ライブの単一窓と同じとは限らない |

ネイティブ側にinitWithDesktopIndependentWindow:とinitWithDisplay:excludingWindows:がある。[AppleのSCContentFilter](https://developer.apple.com/documentation/screencapturekit/sccontentfilter?changes=_8)の2種類の使い分けと一致する。ライブでの単独点選択には画像取得後にraiseWindowを呼ぶ分岐もある。前後関係が変化して見える一因になり得る。範囲ごとの除外IDの全条件、WebコンテンツごとのAX公開範囲、サーバーでの回答生成は未確定。

## 再調査

アプリのContentsで次を実行する。アプリ更新時にはハッシュと関数名を確認し、上のアドレスを流用しない。

```sh
helper="Helpers/Grok Bot Computer Use.app/Contents/MacOS/CUGrokBotService"
shasum -a 256 "$helper" Resources/app.asar
nm -arch arm64 "$helper" | swift demangle | grep CUInspect
otool -arch arm64 -tvV "$helper" | grep -E 'kCGWindowLayer|CGRectContainsPoint|AXUIElementCopyElementAtPosition'
rg -ao '.{0,65}(inspect/element-at-point|isRuledBox|hiddenWindowIds|function EYn|function pyt).{0,130}' Resources/app.asar
strings Resources/app.asar.unpacked/dist/deps/sand-window-capture/build/Release/*.node | grep -E 'initWithDisplay|DesktopIndependent|captureImage'
```

## 追加調査で分かった制限

- macOSの組み立て箇所はObt → KAt → Pbt。Windows側のxbtが使うinspect_point_asyncとは別経路。IbtのisAlwaysOnTop判定はGrok自身の窓の境界を列挙するためのもので、他社アプリの小窓を飛ばす根拠は補助アプリ側のレイヤー判定にある。
- 画像を読むReは候補矩形とカーソル周辺の最大960 × 640座標単位の交差を使う（wYn、cye）。同じ候補内で中心から横240、縦160以内なら条件により前の読み取りを再利用する。i_eのcaptureSurfaceは許可済みの矩形画像を要求する。画面全体を毎フレーム画像モデルで解析する必要はない。
- 罫線探索は最小辺10座標単位、反復上限64。eYnは端を一部除き、隣との色成分の最大差が10を超え、線の代表色から各成分が10以内の点が区間の90%以上あるかを調べる。文字の縦棒を境界と見間違いにくくする仕組み。デモでは別の簡易判定を使う。
- mZnは要素の各行を深さに応じて空白2個ずつ下げ、役割とテキストを改行で連結する。長さ0または16,000超ならツリー欄をnullにする。pytとC6の値・本文・選択文字列の上限は各4,000、URLは2,048。これはJavaScript側の長さと整形の制限で、送信トークン数ではない。
- y9nの画像取得はcaptureIfGranted。権限不足などで画像がnullでも、対象情報があればonPickに進める分岐がある。AX権限不足は別の処理。確認時にpgrepでCUGrokBotServiceの常駐は確認できなかった。起動のたびに解析した同梱版が使われるかは未検証。

## デモと実物の境界

サンプルの通常窓と浮動窓は実際のAppKitウィンドウ。画像は同じ内容を描画したメモリ内のデータを使う。実画面モードはウィンドウ一覧と個別アプリへのAX照会、ScreenCaptureKitを使う。Spaceで浮動窓を含める操作と合成撮影のチェックボックスは比較実験用。Grok Botの操作仕様ではない。Grok Botは画素探索のために周辺を先に読み、デモは確定後に選択画像の中を調べる。
