# ScreenSelect

[English](README.md)

ScreenSelectは、手前の小窓に隠れたUI要素を選び、小窓を含めるかどうかを切り替えて撮影できるmacOSアプリです。Grok Botの画面選択で浮動ウィンドウが対象から外れる理由を調べるために作りました。

## 実機デモ

ポインターを数字キーから演算キーに移すと、青い枠がボタンを追いかけます。ラベルにはmacOSのアクセシビリティAPIから取得したボタン名が表示されます。

https://github.com/user-attachments/assets/3a583e6e-7829-4a42-8768-44a6995b4290

下の画像は、ScreenSelectで「計算機」を取り込んだ後のプレビューです。

![ScreenSelectのプレビューに表示されたmacOSの計算機](docs/assets/calculator-preview.png)

## 仕組み

ScreenSelectでは、**どの窓を選ぶか**と**どの窓を画像に含めるか**を別々に決めます。前者は **Space** で、後者は **Include overlapping windows in screen captures** で切り替えます。同じ青枠でも、手前の小窓が写る場合と写らない場合があるのはこのためです。

### ポインターを合わせてからプレビューが表示されるまで

**Select on Screen** で要素をクリックしたときの流れです。

```mermaid
flowchart TD
    A["AppKit · ポインターの位置を取得"] --> B["Core Graphics · 条件に合う窓を手前から選択"]
    B --> C{"アクセシビリティAPIで<br/>要素の位置と大きさを取得できる？"}
    C -->|はい| D["要素の範囲を使う"]
    C -->|いいえ| E["窓全体の範囲を使う"]
    D --> F["AppKit · NSBezierPath で青枠を描画"]
    E --> F
    F -->|ポインターを動かすか Space を押す| A
    F -->|クリック| G{"重なった窓も画像に含める？"}
    G -->|オフ| H["ScreenCaptureKit · 対象の窓だけを撮影"]
    G -->|オン| I["ScreenCaptureKit · ScreenSelect を除いて<br/>画面を撮影"]
    H --> J["青枠の範囲を切り出す"]
    I --> J
    J --> K["セルを検出できればその範囲に絞り<br/>プレビューを表示"]
```

### フレームワークとAPIの役割

| macOSのフレームワーク・API | ScreenSelectでの役割 |
| --- | --- |
| [AppKit](https://developer.apple.com/documentation/appkit) | 透明な `NSPanel` でクリックやドラッグを受け取ります。`NSView` で対象の周囲を暗くし、ラベルを描きます。青枠は、角を丸めた `NSBezierPath` に白い線を引き、その上に少し細い青い線を重ねて描きます。 |
| [Core Graphics](https://developer.apple.com/documentation/coregraphics/cgwindowlistcopywindowinfo%28_%3A_%3A%29) | `CGWindowListCopyWindowInfo` で窓の一覧を手前から順に取得し、ポインターの位置を含む最初の候補を選びます。初期状態では通常の窓（レイヤー0）だけが候補です。 |
| [アクセシビリティAPI](https://developer.apple.com/documentation/applicationservices/1462077-axuielementcopyelementatposition?language=objc) | `AXUIElementCopyElementAtPosition` で、選んだ窓のアプリにポインター位置のUI要素を問い合わせます。要素の位置と大きさから青枠を決め、役割とテキストを `AXButton 7` のように表示します。 |
| [ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit/sccontentfilter?changes=_8) | `SCContentFilter` で対象の窓だけを撮るか、ScreenSelectを除いた画面を撮るかを指定します。`SCScreenshotManager` で撮影し、選択範囲を切り出します。 |

アプリから要素の位置や大きさを取得できない場合は、窓全体に枠を付けます。クリックした要素の説明が得られない場合は、撮影した画像の中でポインターを囲む連続した四辺を探し、セルまで絞り込みます。画素の色の差を使うので、空のセルも選べますが、薄い罫線を見落としたり、文字を罫線と誤認したりすることがあります。内蔵デモでは表の画像がすでにメモリ上にあるため、ポインターを合わせた時点でセルに枠を付けられます。

選択画面の描画と入力処理は [main.swift](Sources/main.swift) に、窓の選択、UI要素の取得、撮影、罫線の検出は [Selection.swift](Sources/Selection.swift) にあります。

## ビルドと起動

動作にはmacOS 14以降、ビルドにはSwift 6とmacOS SDKが必要です。ビルド済みの場合は2行目だけを実行してください。

```sh
bash build.sh
open ScreenSelect.app
```

## アプリ内のデモを試す

1. **Try Demo**を押して、浮動パネルの中央付近にポインターを合わせます。
2. **Space**を押すと、背後の表（`Table L0`）と手前のパネル（`Panel L3`）が切り替わります。
3. **Standard windows only**の状態でクリックすると、背後の表を撮影できます。セル内の余白にポインターを合わせてみてください。四辺を検出できれば、そのセルだけを切り出します。
4. もう一度デモを開き、**Include floating windows**に切り替えて同じ場所をクリックすると、手前のパネルが写ります。

選択を中止するには**Esc**を押すか、右クリックします。

## 他のアプリを撮影する

選択を開始するディスプレイに対象の窓を置き、**Select on Screen**を押します。要素をクリックするか、ドラッグして範囲を指定します。

UI要素の情報を読むには「アクセシビリティ」、画像を取得するには「画面収録」の許可が必要です。許可後は必要に応じてアプリを再起動してください。再ビルドで署名が変わると、macOSから再許可を求められることがあります。

窓の重なりが画像にどう影響するかを比べるには、**Standard windows only**のまま、**Include overlapping windows in screen captures**の設定を変えて同じ範囲を2回ドラッグします。

- **オフ**の場合、ドラッグを開始した窓の内側だけが写ります。
- **オン**の場合、同じディスプレイにある他の窓も写ることがあります。機密情報が見えているときは使わないでください。

ScreenSelectはローカルで動作します。質問の送信やAIサービスへの接続は行いません。

## 検証

```sh
./ScreenSelect.app/Contents/MacOS/ScreenSelect --test
sdev lint
```

アプリのテストでは、窓の前後順とレイヤー、キー入力の受け取り、セルの位置、ドラッグ、中止、両方のサンプル窓のプレビューを確認します。他のアプリの権限は変更しません。2行目のコマンドでは文書のリンク切れと参照方向を検査します。

## サンプルデータでデモ動画を作る

Swift 6とFFmpegを用意し、次のコマンドを実行します。出力先にはまだ存在しないファイル名を指定してください。

```sh
bash Demo/record.sh /tmp/ScreenSelect-demo.mp4
```

カレンダーと計算機を模した画面で、14秒の無音動画を生成します。ポインター位置と浮動窓の切り替えは台本で指定し、選択、罫線検出、ハイライトにはアプリと同じ処理を使います。最後は、検出した予定の範囲を同じサンプルの高解像度版から切り出して拡大表示します。

実際のデスクトップを録画したり、ポインターを動かしたり、画面収録の許可を求めたりすることはありません。カレンダーや計算機の操作、予定の読み書きも行いません。

## 背景

[調査記録](docs/research.ja.md)に対象の窓、要素の枠、撮影元によって結果が変わる例をまとめています。[要件と設計](docs/README.ja.md)はsdevで管理しています。
