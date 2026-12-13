# ScreenSelect

ScreenSelect is a macOS app that lets you select a UI element behind a floating window and capture it with or without the window in front. It was built to investigate why Grok Bot sometimes skips floating windows during screen selection.

## Live demo

[Watch ScreenSelect highlight buttons in the macOS Calculator app (WebM, 10 seconds)](docs/assets/calculator-live.webm)

As the pointer moves from digits to operators, the blue outline follows each button. The label shows the button name reported by the macOS Accessibility API.

The screenshot below shows ScreenSelect previewing a capture of Calculator.

![ScreenSelect showing a preview of the macOS Calculator window](docs/assets/calculator-preview.png)

https://github.com/user-attachments/assets/3a583e6e-7829-4a42-8768-44a6995b4290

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

If an app exposes no accessible element at the pointer, ScreenSelect falls back to the whole window. Cell detection relies on color contrast and can miss faint borders or mistake text for an edge.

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

The [research notes](docs/research.md) include recording timestamps, the Grok Bot version examined, identifiers for tracing the selection logic, and open questions. The [requirements and design](docs/README.md) are maintained with sdev. Both resources are in Japanese.
