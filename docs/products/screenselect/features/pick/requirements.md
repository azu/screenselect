# Comparing screen selections

[日本語](requirements.ja.md)

[ScreenSelect](../../product.md) lets users investigate window overlap and how the app determines selection bounds. Answering questions, controlling other apps, recording audio, and continuous monitoring are out of scope.

## User stories and acceptance criteria

### Switch windows at the same point

Scenario: Compare a floating panel with the table beneath it

- Given: The built-in sample shows a panel over a table without requiring permissions.
- When: The user presses Space where the two windows overlap.
- Then: The mode switches between “Standard windows only” and “Include floating windows”. The target name and outline change. The resulting image shows only the selected target.

### Understand what determines the outline in another app

Scenario: Distinguish an element from its window when the app provides its bounds

- Given: The user has started selecting a target in another app.
- When: The user points to an element and clicks.
- Then: The user sees a blue outline and the source of the selection. The underlying app receives no click. If capture succeeds, the preview shows the selected region.

Scenario: Use grid lines when an element has no description

- Given: A large region has clear grid lines.
- When: The user selects a point inside an unlabeled region.
- Then: If four edges enclose a small rectangle, the result identifies the image as the source of the bounds. Otherwise the original bounds remain in effect.

Scenario: Identify a failed capture when access is missing or the target disappears

- Given: The element or its image is unavailable.
- When: The user confirms the selection.
- Then: ScreenSelect identifies the missing information and never presents a previous image as the new result.

### Preview the target before confirming

Scenario: Follow the pointer without quitting when live selection starts

- Given: The main window is open.
- When: The user clicks “Select on Screen” and moves the pointer over different targets.
- Then: The selection panel stays open. The area outside the target dims, and the blue outline and label follow the target. Esc returns to the main window.

### Cancel a selection

Scenario: Cancel before confirming

- Given: A selection is in progress.
- When: The user presses Esc.
- Then: The outline disappears and the main window returns without a new result.

## Behavior and success criteria

Start with standard windows only. For live captures, let the user choose between a single window and a composite of the display that excludes ScreenSelect itself. Support dragging to select an area. Users should be able to reproduce two distinct images at the same point in the overlapping sample windows and isolate a single cell within the grid.

## Data and privacy

Coordinates, window names and stacking order, element descriptions, and images must refer to the same selection. Screen content and text may contain personal information. Keep them out of external services, files, and automatic clipboard transfers. Let the user decide whether to grant permissions.
