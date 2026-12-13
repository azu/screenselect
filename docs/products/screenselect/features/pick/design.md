# Screen selection design

[日本語](design.ja.md)

This design describes how [ScreenSelect](../../product.md) meets the [selection requirements](requirements.md). It separates the decisions described in the [research notes](../../../../research.md) so users can compare their effects.

## Approach

A transparent AppKit panel receives input. A help bar shows the target name, window layer, source of the outline, and controls. The panel converts the outline from screen coordinates to local coordinates. The built-in demo renders its own table and floating panel directly into images so users can experiment without granting permissions.

## Selection flow and interfaces

```mermaid
sequenceDiagram
    actor U as User
    participant P as Selection panel
    participant W as Window list
    participant A as Accessibility
    participant S as Capture
    U->>P: Move the pointer or press Space
    P->>W: Point and layer filter
    W-->>P: First eligible window from the front
    P->>A: Query the owning app at this point
    A-->>P: Element bounds and description, if available
    P-->>U: Blue outline around the candidate
    U->>P: Confirm
    P->>S: Window ID or display and region
    S-->>P: Image or reason for failure
    P-->>U: Preview and source of bounds after edge detection
```

Preserve the front-to-back order from `CGWindowListCopyWindowInfo`. Exclude ScreenSelect’s own windows and fully transparent windows. Standard mode accepts only `layer = 0`. A system-wide query could find the foreground window again, so create an `AXUIElement` for the owning process and query that app. Clip the returned bounds to the candidate window. A point alone may be ambiguous when two windows from the same app overlap.

## Selection data and image processing

A candidate holds a window ID, process ID, layer, screen rectangle, and the reason for choosing that rectangle. ScreenSelect keeps one result in memory and stores nothing persistently, so no entity relationship diagram is needed. ScreenCaptureKit captures a single window or a display excluding ScreenSelect. Convert the top-left-based rectangle to pixels using the output image dimensions. A manual drag takes precedence over automatic bounds.

When text clues are missing, look for color changes in four directions from the pointer. Check that an edge continues along a line to reduce false matches on letters. Reject candidates larger than a quarter of the original area. Live selection analyzes pixels after confirmation. ScreenSelect does not attempt to reproduce Grok Bot’s internal behavior.

## Permissions, failures, and alternatives

Handle Accessibility and Screen Recording permissions independently. If capture fails, report the failure without switching sources. Make composite capture opt-in because it can include other windows. Text recognition alone cannot identify empty cells or determine window overlap. No external connection or data migration is necessary.

## Highlighting and window lifetime

The selection panel can be the only visible window while the main window is hidden. Quit when the user explicitly closes the main window. Dim the area outside the selection, draw a white and blue outline, and attach a name label. Move the help bar to the bottom when the pointer approaches the top.

The built-in demo can use its in-memory image to identify a cell while hovering. For live selection, display the accessible element’s bounds or the window bounds until confirmation, then analyze the image.
