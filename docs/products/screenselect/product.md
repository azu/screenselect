# ScreenSelect

[日本語](product.ja.md)

## Background and audience

Developers building screen selection tools for macOS can see a floating panel disappear from a capture or a highlight snap to one cell in a table. A video alone rarely explains how the app chose that region.

## Value and key concepts

ScreenSelect lets developers change selection settings while keeping the pointer in the same place. They can distinguish the selected window, the UI element exposed by the app, and the boundaries detected in the image. A target is the source of information. It receives no input from the selection.

## Features and success criteria

ScreenSelect lets users compare screen selections. A successful comparison lets the user explain which window was selected, what determined the outline, and what appeared in the image.

## Principles and guarantees

Let users start with sample data and keep real captures on their device. Distinguish observations from inferences. This local experiment has no uptime guarantee.
