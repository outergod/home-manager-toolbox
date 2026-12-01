# window-management Specification

## Purpose

Defines the GNOME-inspired window model: each monitor holds a stack of full-screen windows, with opt-in half splits, floating dialogs, no user-facing workspaces, and keyboard control of windows and monitors.

## Requirements

### Requirement: Fixed monitor arrangement
The BenQ PD3200U SHALL run at native resolution and scale 2. It SHALL be identified by its description (model and serial), not by connector name. Any other display, such as a laptop panel or an external screen on another machine using this configuration, SHALL be placed automatically next to the connected ones, at its preferred mode, without configuration.

#### Scenario: Monitors survive a cable change
- **WHEN** the BenQ is connected through a different port
- **THEN** its resolution and scale stay the same

#### Scenario: Another display connects
- **WHEN** a display other than the BenQ connects
- **THEN** it is placed next to the connected monitors at its preferred mode and holds a stack of its own

### Requirement: One stack per monitor
Each connected monitor SHALL show exactly one workspace. By default, every tiled window SHALL fill the monitor's usable area (below the bar), with the most recently focused window in front. Opening a new window SHALL put it in front, filling the monitor. Closing the focused window SHALL bring the most recently focused remaining window of that monitor to the front, regardless of the order the windows were opened in.

#### Scenario: New window takes over the screen
- **WHEN** a window is open on a monitor and a second tiled window opens there
- **THEN** the new window fills the monitor's usable area in front of the first

#### Scenario: Focusing brings to front
- **WHEN** a window hidden behind another on the same monitor is focused
- **THEN** it is shown in front, filling the monitor

#### Scenario: Closing the front window shows the previous one
- **WHEN** windows A, B and C are open on a monitor, in any order of opening, the user focuses A, then B, then C, and closes C
- **THEN** B is in front and focused, not A or any other window on that monitor

### Requirement: No workspace switching
The user SHALL NOT need to manage or switch workspaces; there SHALL be no workspace keybindings.

#### Scenario: No hidden workspaces
- **WHEN** any window is open
- **THEN** it is on the stack of a connected monitor

#### Scenario: No hidden workspaces after monitor changes
- **WHEN** monitors have disconnected and reconnected, in any combination, and the session has settled
- **THEN** every open window is on the stack of a connected monitor, and no monitor shows an empty extra workspace while windows exist

### Requirement: Stacks survive monitor changes
When a monitor disconnects while another one stays connected, its windows SHALL join the stack of a remaining monitor, keeping their order of use relative to the windows already there. When the last monitor disconnects, for example because its input is switched to another machine or it goes into standby, and a monitor connects again, all windows SHALL be on that monitor's stack, with the most recently used window in front and focused. A monitor that connects while another one is already connected SHALL start with an empty stack; windows SHALL NOT move to it on their own.

#### Scenario: One of two monitors disconnects
- **WHEN** two monitors are connected and one of them disconnects
- **THEN** its windows join the remaining monitor's stack in their order of use, so the most recently used window of both stacks is in front and focused

#### Scenario: The only monitor leaves and returns
- **WHEN** only one monitor is connected, window A is focused, and the monitor's input is switched to another machine and back
- **THEN** A is in front and focused, and every other window is in the stack behind it

#### Scenario: A monitor connects next to another
- **WHEN** one monitor is connected with windows on it and a second monitor connects
- **THEN** the second monitor shows an empty stack, and the windows stay on the first monitor until moved with Super+Shift+Left/Right

### Requirement: Opt-in half splits
Super+Left and Super+Right SHALL split the current monitor in halves, putting the focused window on the chosen side and the most recently used other window of that monitor on the other side. Super+Up SHALL return the monitor to the full stack. Only halves are supported.

#### Scenario: Split with previous window
- **WHEN** window A is focused on a monitor whose previously focused window is B, and the user presses Super+Left
- **THEN** A occupies the left half and B the right half of that monitor

#### Scenario: Return to stack
- **WHEN** a monitor is split and the user presses Super+Up
- **THEN** the focused window fills the monitor again, with the others behind it

#### Scenario: Another window focused while split
- **WHEN** a monitor is split between A and B and a third window C on that monitor is focused
- **THEN** C fills the monitor in front, and focusing A or B again shows the split

#### Scenario: Split ends when a partner leaves
- **WHEN** one of the two split windows is closed or moved to the other monitor
- **THEN** the remaining windows on that monitor return to the full stack

### Requirement: Dialogs float
Dialogs and other transient or fixed-size windows SHALL float at their own size, centred over their parent or monitor, and SHALL NOT be maximized, fullscreened or tiled.

#### Scenario: File chooser stays a dialog
- **WHEN** an application opens a file chooser, confirmation dialog or authentication prompt
- **THEN** it appears as a floating window at its natural size, not filling the monitor

### Requirement: Moving windows between monitors
Super+Shift+Left and Super+Shift+Right SHALL move the focused window to the monitor in that direction, putting it in front there.

#### Scenario: Move to other monitor
- **WHEN** the user presses Super+Shift+Right on a window on the left monitor
- **THEN** the window appears in front on the right monitor and keeps focus

### Requirement: Swapping the front windows of both monitors
Super+Down SHALL swap the front windows of the two monitors, each arriving in front on the other monitor. Focus SHALL stay on the current monitor, on the window that came over. If one monitor has no tiled window, the other monitor's front window SHALL move over.

#### Scenario: Swap front windows
- **WHEN** A is in front on the left monitor and focused, B is in front on the right monitor, and the user presses Super+Down
- **THEN** B is in front on the left monitor and focused, and A is in front on the right monitor

### Requirement: Focus follows mouse and raising does not move windows
Keyboard focus SHALL follow the mouse pointer, except while the launcher is open, which keeps keyboard focus until it closes (launcher capability). Raising or focusing a window by keyboard or launcher SHALL NOT move it to another monitor; instead the pointer SHALL move to the raised window.

#### Scenario: Raise window on the other monitor
- **WHEN** the pointer is on the left monitor and the user raises a window that lives on the right monitor
- **THEN** the window stays on the right monitor, comes to front there, and the pointer and focus move to it

#### Scenario: Pointer movement while the launcher is open
- **WHEN** the launcher is open and the pointer moves over a window
- **THEN** the launcher keeps keyboard focus

### Requirement: Window keybindings
Super+Q SHALL close the focused window. Alt+Tab SHALL focus the previously focused window. Super+F SHALL toggle true fullscreen for the focused window. Super with left/right mouse drag SHALL move/resize floating windows.

#### Scenario: Close window
- **WHEN** the user presses Super+Q
- **THEN** the focused window is asked to close

#### Scenario: Toggle between two windows
- **WHEN** the user focuses window A, then window B, then presses Alt+Tab
- **THEN** window A is focused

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
