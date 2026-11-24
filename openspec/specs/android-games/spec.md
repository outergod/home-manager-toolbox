# android-games Specification

## Purpose
Playing Android games from Waydroid in the Hyprland session with the Steam Controller, started from a single launcher entry with no manual setup per session.

## Requirements

### Requirement: One launcher entry starts Guardian Tales ready to play
The configuration SHALL provide a launcher entry named "Guardian Tales (scrcpy)" that, with no further input, ends with Guardian Tales running in a window that takes mouse, keyboard and controller input. It SHALL NOT ask for a password or open a terminal.

#### Scenario: Waydroid not running
- **WHEN** the user starts the entry from the launcher while the Waydroid session is stopped
- **THEN** the session starts, and once Android has booted a window titled "Guardian Tales" opens with the game starting in it

#### Scenario: Waydroid already running
- **WHEN** the user starts the entry while the Waydroid session is running
- **THEN** the game window opens without restarting the session

#### Scenario: Distinct from Waydroid's own entry
- **WHEN** the user searches the launcher for "Guardian Tales"
- **THEN** this entry is listed with its own name, separate from the "Guardian Tales" entry Waydroid generates

### Requirement: The controller reaches the game without touching host input devices
The launcher SHALL forward the controller to Android as a gamepad created for the game window. It SHALL NOT re-announce or otherwise re-add existing host input devices.

#### Scenario: Playing with the controller
- **WHEN** the Steam Controller is on and the game window is open
- **THEN** Android lists one gamepad and the game responds to its sticks and buttons in gameplay

#### Scenario: Host keyboards unaffected
- **WHEN** the game window has been opened and closed
- **THEN** every host keyboard, including Vicinae's and Steam's virtual ones, still produces exactly one key press per key in host apps

### Requirement: Mouse clicks act as touches
Mouse input in the game window SHALL reach the game as touch input.

#### Scenario: Selecting in a menu
- **WHEN** the user clicks an option on a selection screen, such as gender selection
- **THEN** the option is selected

### Requirement: Closing the window ends what the launcher started
When the game window closes, the launcher SHALL disconnect adb from Waydroid. It SHALL stop the Waydroid session if and only if the launcher started it.

#### Scenario: Session started by the launcher
- **WHEN** the launcher started the session and the user closes the game window
- **THEN** the Waydroid session is stopped

#### Scenario: Session already running before
- **WHEN** the session was running before the launcher started and the user closes the game window
- **THEN** the session keeps running

### Requirement: Failures are reported as notifications
If the launcher can't open the game window, it SHALL show a desktop notification naming the cause, and it SHALL stop a session it started.

#### Scenario: Virtual gamepads unavailable
- **WHEN** the host's `uhid` module isn't loaded, or `/dev/uhid` isn't readable and writable for Android's `uhid` group (GID 3011)
- **THEN** a notification says so before anything is started, and no window opens

#### Scenario: Android doesn't come up
- **WHEN** Android hasn't finished booting, or adb can't connect, within the time limit
- **THEN** a notification names the step that timed out, and no window opens
