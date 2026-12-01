## MODIFIED Requirements

### Requirement: Focus follows mouse and raising does not move windows
Keyboard focus SHALL follow the mouse pointer, except while the launcher is open, which keeps keyboard focus until it closes (launcher capability). Raising or focusing a window by keyboard or launcher SHALL NOT move it to another monitor; instead the pointer SHALL move to the raised window.

#### Scenario: Raise window on the other monitor
- **WHEN** the pointer is on the left monitor and the user raises a window that lives on the right monitor
- **THEN** the window stays on the right monitor, comes to front there, and the pointer and focus move to it

#### Scenario: Pointer movement while the launcher is open
- **WHEN** the launcher is open and the pointer moves over a window
- **THEN** the launcher keeps keyboard focus

### Requirement: Fullscreen modes
Normally, windows SHALL leave the bar visible. Applications SHALL be able to enter true fullscreen themselves (e.g. video, games, F11), which hides the bar on that monitor. A fullscreen window SHALL go behind like any other window when another window on its monitor is focused, without the application noticing that it left fullscreen, and SHALL be fullscreen again when it comes back to the front.

#### Scenario: Application goes fullscreen
- **WHEN** an application requests fullscreen
- **THEN** it covers the whole monitor including the bar's area, and leaving fullscreen restores the bar

#### Scenario: Focusing away from a fullscreen window
- **WHEN** a window is fullscreen, e.g. a video or a game, and the user focuses another window on the same monitor, e.g. with Alt+Tab
- **THEN** the other window is in front with the bar visible, and the fullscreen window stays behind it until focused again, even if its application asks for fullscreen again

#### Scenario: Coming back to a fullscreen window
- **WHEN** a window that was fullscreen when it went behind another is focused again
- **THEN** it covers the whole monitor again, and its application has not left its fullscreen mode in between, e.g. a video player still shows no controls
