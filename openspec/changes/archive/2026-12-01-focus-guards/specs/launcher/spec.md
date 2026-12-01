## ADDED Requirements

### Requirement: Omnibox keeps the keyboard
While the omnibox or the window switcher is open, everything typed SHALL go to it, wherever the pointer is and however it moves. Clicking an entry SHALL still act on it. Once it closes, focus SHALL follow the pointer again.

#### Scenario: Typing with the pointer over a window
- **WHEN** the pointer is over a window, the user presses Ctrl+Space, moves the mouse across that window and types "zed"
- **THEN** "zed" appears in the omnibox's search field and nothing reaches the window

#### Scenario: Focus follows the pointer again after closing
- **WHEN** the omnibox was open and is closed with Escape, and the pointer then moves onto a different visible window
- **THEN** that window gets keyboard focus
