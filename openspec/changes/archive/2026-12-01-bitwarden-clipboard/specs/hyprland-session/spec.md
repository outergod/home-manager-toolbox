## ADDED Requirements

### Requirement: Password manager clipboard
In the Hyprland session, Bitwarden's copy actions SHALL put the value on the clipboard, where every app can paste it, for secret and non-secret fields alike. Copied passwords SHALL NOT appear in the clipboard history. Bitwarden's window SHALL render sharply at the monitor's scale. Closing Bitwarden's window SHALL leave it running with an icon in the bar's tray that brings the window back.

#### Scenario: Copy button reaches other apps
- **WHEN** the copy button of a password field, and of a non-secret field such as a website, is pressed in Bitwarden
- **THEN** pasting into Zen and into a terminal inserts that value

#### Scenario: Passwords stay out of clipboard history
- **WHEN** a password is copied with Bitwarden's copy button
- **THEN** it does not appear in Vicinae's clipboard history

#### Scenario: Sharp window
- **WHEN** Bitwarden is open on a monitor at scale 2
- **THEN** its text and icons are as sharp as those of native Wayland apps, and its menus open at the pointer

#### Scenario: Menus after reopening from the tray
- **WHEN** Bitwarden is closed to the tray and opened again from it, without the pointer leaving its window
- **THEN** its menu bar menus and dropdowns open and stay open until dismissed

#### Scenario: Closed to the tray
- **WHEN** Bitwarden's window is closed with Super+Q
- **THEN** Bitwarden's icon is in the bar's tray, and activating it brings the window back in the state it was closed in
