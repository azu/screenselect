# How can you select an event behind a floating window?

[日本語](research.ja.md)

[Grok Bot’s demo](https://x.com/bot/status/2131436802481467495) shows how to point at a Slack thread, a spreadsheet table, or a calendar day and ask a question. What happens when another window covers part of the item you want?

ScreenSelect explores three decisions that can produce different results even when the pointer stays still. The examples below describe what we can reproduce on macOS. The demo alone does not establish how Grok Bot implements the feature.

## Which window is the target?

Imagine a calculator floating over a calendar event. The calculator is the first window under the pointer. If the picker considers only standard windows, it can reach the calendar underneath. In ScreenSelect’s built-in demo, press **Space** over the floating panel to switch between the panel and the table behind it.

This distinction depends on how the app displays the panel. A popover drawn inside the calendar window shares that window’s layer, so filtering windows by layer cannot separate the two.

## Where should the outline go?

The [macOS Accessibility API](https://developer.apple.com/documentation/applicationservices/1462077-axuielementcopyelementatposition?language=objc) can identify the UI element at a point. In the [live Calculator demo](assets/calculator-live.webm), the blue outline follows individual buttons, and the label changes from a digit to an operation such as “Multiply”.

A spreadsheet might expose an entire grid as one element. When the app provides too little detail, ScreenSelect looks for four edges around the pointer in the image. This can isolate an empty cell without reading any text. Faint lines and letter shapes can confuse the detector.

## What appears in the capture?

[ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit/sccontentfilter?changes=_8) lets an app capture one window or a display with selected windows excluded. The same outline can therefore produce two images.

| Capture source | What appears inside the outline |
| --- | --- |
| Calendar window alone | The event, including the part behind the calculator |
| Display excluding ScreenSelect | The visible part of the event and the calculator covering it |

To compare the two, keep **Standard windows only** selected and drag over the same area twice. Toggle **Include overlapping windows in screen captures** between captures. This changes the image source while keeping the target window the same.
