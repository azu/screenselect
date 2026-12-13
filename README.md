# ScreenSelect

[日本語](README.ja.md)

ScreenSelect is a macOS app that lets you select a UI element behind a floating window and capture it with or without the window in front. It was built to investigate why Grok Bot sometimes skips floating windows during screen selection.

## Live demo

As the pointer moves from digits to operators, the blue outline follows each button. The label shows the button name reported by the macOS Accessibility API.

https://github.com/user-attachments/assets/3a583e6e-7829-4a42-8768-44a6995b4290

The screenshot below shows ScreenSelect previewing a capture of Calculator.

![ScreenSelect showing a preview of the macOS Calculator window](docs/assets/calculator-preview.png)

## How it works

ScreenSelect makes two independent decisions. **Space** changes which window the pointer can select. **Include overlapping windows in screen captures** changes which windows appear in the image. That’s how the same blue outline can yield two different captures.

### From pointer to preview

This flow shows what happens when you click an element in **Select on Screen** mode.

```mermaid
flowchart TD
    A["AppKit · Read the pointer position"] --> B["Core Graphics · Pick the first eligible window"]
    B --> C{"Does the app expose element bounds<br/>through the Accessibility API?"}
    C -->|Yes| D["Use the element bounds"]
    C -->|No| E["Use the window bounds"]
    D --> F["AppKit · Draw the blue outline with NSBezierPath"]
    E --> F
    F -->|Move pointer or press Space| A
    F -->|Click| G{"Include overlapping windows?"}
    G -->|Off| H["ScreenCaptureKit · Capture the target window"]
    G -->|On| I["ScreenCaptureKit · Capture the display<br/>excluding ScreenSelect"]
    H --> J["Crop to the outline"]
    I --> J
    J --> K["Refine to a cell when possible<br/>and show the preview"]
```

### Frameworks and APIs

| macOS framework or API | Role in ScreenSelect |
| --- | --- |
| [AppKit](https://developer.apple.com/documentation/appkit) | A transparent `NSPanel` receives clicks and drags. An `NSView` dims the surrounding area and draws the label. It strokes the same rounded `NSBezierPath` twice, first in white and then with a narrower blue line. |
| [Core Graphics](https://developer.apple.com/documentation/coregraphics/cgwindowlistcopywindowinfo%28_%3A_%3A%29) | `CGWindowListCopyWindowInfo` lists windows from front to back. ScreenSelect picks the first eligible window under the pointer. By default, it considers only standard windows (layer 0). |
| [Accessibility API](https://developer.apple.com/documentation/applicationservices/1462077-axuielementcopyelementatposition?language=objc) | `AXUIElementCopyElementAtPosition` queries the app that owns the selected window. The element’s position and size determine the outline. Its role and text supply the label, such as `AXButton 7`. |
| [ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit/sccontentfilter?changes=_8) | `SCContentFilter` selects either the window alone or the display excluding ScreenSelect. `SCScreenshotManager` takes a snapshot, which ScreenSelect crops to the selected area. |

If the app provides no usable element bounds, ScreenSelect outlines the window. When a click yields no descriptive text, ScreenSelect can narrow the capture to a cell by looking for four continuous edges around the pointer. This uses pixel contrast, so it works on empty cells but can miss faint borders or mistake text for an edge. The built-in demo already has the table image in memory and can highlight cells as you hover.

See [main.swift](Sources/main.swift) for the overlay and input handling, and [Selection.swift](Sources/Selection.swift) for window selection, accessibility queries, capture, and edge detection.

## Build and run

ScreenSelect requires macOS 14 or later. To build it, you need Swift 6 and the macOS SDK. If you already have the app, skip the build command.

```sh
bash build.sh
open ScreenSelect.app
```

## Try the built-in demo

1. Click **Try Demo** and move the pointer near the center of the floating panel.
2. Press **Space** to switch between the table underneath (`Table L0`) and the panel itself (`Panel L3`).
3. In **Standard windows only** mode, click to capture the table. Try pointing at the blank space inside a cell. If ScreenSelect detects all four edges, it captures just that cell.
4. Run the demo again and switch to **Include floating windows**. Click the same spot to capture the panel.

Press **Esc** or right-click to cancel a selection.

## Capture another app

Place the target window on the display where you start the selection, then click **Select on Screen**. Click an element to capture it or drag to select an area.

ScreenSelect uses **Accessibility** to read UI elements and **Screen Recording** to capture images. Restart the app if needed after granting access. Rebuilding changes the app signature, so macOS may ask you to grant access again.

To see how overlapping windows affect the image, stay in **Standard windows only** mode and drag over the same area twice. Toggle **Include overlapping windows in screen captures** between captures.

- **Off** — The capture stays within the window where you started dragging.
- **On** — The capture can include other windows on the same display. Avoid using this mode when sensitive information is visible.

ScreenSelect runs locally. It does not send prompts or connect to an AI service.

## Verification

```sh
./ScreenSelect.app/Contents/MacOS/ScreenSelect --test
sdev lint
```

The app test checks window stacking order and layers, keyboard focus, cell bounds, dragging, cancellation, and previews of both sample windows. It leaves other apps’ permissions unchanged. The second command checks documentation links and reference direction.

## Generate a demo with sample data

Run the following command with Swift 6 and FFmpeg installed. Choose an output path that does not already exist.

```sh
bash Demo/record.sh /tmp/ScreenSelect-demo.mp4
```

This generates a 14-second silent video using simulated Calendar and Calculator windows. It runs the app’s selection, edge detection, and highlighting code with scripted pointer positions and floating-window toggles. The final close-up uses the detected event bounds to crop a higher-resolution version of the same sample.

The script never records your desktop, moves your pointer, or requests Screen Recording access. It does not interact with Calendar or Calculator or read or write calendar events.

## Background

The [research notes](docs/research.md) include examples of how window selection, element bounds, and capture sources affect the result. The [requirements and design](docs/README.md) are maintained with sdev.
