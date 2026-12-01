# hyprland-session Specification

## Purpose

Defines how the Hyprland session is configured from Home Manager and integrated with uwsm, which components come from the image versus Nix, and how Hyprland-only services stay out of the GNOME fallback session.

## Requirements

### Requirement: Clean Hyprland configuration
The Hyprland configuration SHALL be generated from the Home Manager flake in Hyprland 0.56's Lua format and SHALL load without configuration errors. Its scripts SHALL NOT raise errors at runtime, including while monitors disconnect and reconnect.

#### Scenario: Session starts without config errors
- **WHEN** the user logs in via SDDM into "Hyprland (uwsm-managed)" after `home-manager switch`
- **THEN** `hyprctl configerrors` reports no errors

#### Scenario: Config edits apply without re-login
- **WHEN** the Hyprland configuration is changed and activated
- **THEN** the running session reloads it without the user logging out

#### Scenario: Monitor changes raise no errors
- **WHEN** the only monitor disconnects and reconnects (input switched away and back, or standby), or one of two monitors disconnects
- **THEN** no error message appears and `hyprctl configerrors` reports no errors

### Requirement: Image-provided session components
Hyprland, hyprlock, hypridle, xdg-desktop-portal-hyprland, uwsm and hyprpolkitagent SHALL be used from the image. The Home Manager configuration MUST NOT install any of them from Nix, and MUST NOT install any Nix-built binary that checks user passwords.

#### Scenario: No Nix copies of image components
- **WHEN** the Home Manager profile is inspected after activation
- **THEN** it contains no hyprland, hyprlock, hypridle, xdg-desktop-portal-hyprland, uwsm or hyprpolkitagent binaries, and no lock screen or polkit agent

### Requirement: Hyprland-only services are scoped to the Hyprland session
Every user service that exists only for the Hyprland desktop (idle daemon, polkit agent, bar/shell, launcher daemon, clipboard history, automount, etc.) SHALL start only in the Hyprland session and SHALL NOT start in the GNOME session.

#### Scenario: Services run in Hyprland
- **WHEN** the user logs into the Hyprland session
- **THEN** the Hyprland-only services are active

#### Scenario: GNOME stays untouched
- **WHEN** the user logs into the GNOME session
- **THEN** none of the Hyprland-only services are running, and GNOME's own polkit agent handles authentication

### Requirement: Session-managed app launching
Applications launched from Hyprland (keybindings, launcher) SHALL run as uwsm-managed units, so they are part of the session and stop with it.

#### Scenario: Launched app belongs to the session
- **WHEN** an application is started from a keybinding or the launcher
- **THEN** it runs in its own user unit under the graphical session slices

### Requirement: Autostart
In the Hyprland session, Bitwarden, Synology Drive and Steam SHALL start at login using their existing installations. Vesktop SHALL NOT start at login in either session. Autostart entries restricted to other desktops SHALL NOT start in Hyprland.

#### Scenario: Wanted apps autostart
- **WHEN** the user logs into Hyprland
- **THEN** Bitwarden, Synology Drive and Steam are started, each from its single existing installation

#### Scenario: Vesktop does not autostart
- **WHEN** the user logs into Hyprland or GNOME
- **THEN** Vesktop is not started automatically

### Requirement: GNOME fallback remains usable
Nothing in this configuration SHALL prevent logging into the GNOME session, so that a broken Hyprland configuration can be repaired from GNOME.

#### Scenario: Recovery from a broken Hyprland config
- **WHEN** a Hyprland configuration change breaks the Hyprland session
- **THEN** the user can log into GNOME and roll back to the previous Home Manager generation

### Requirement: Messenger secrets in the login keyring
Element SHALL store its secrets in the login keyring's Secret Service in the Hyprland session, and SHALL NOT ask to use weaker encryption. Its session SHALL survive restarts, however Element is started, without logging in again or unlocking a keyring.

#### Scenario: First start uses the keyring
- **WHEN** Element is started from the launcher in the Hyprland session with no keyring backend recorded yet
- **THEN** no dialog about an unsupported keyring or weaker encryption appears, and Element records `gnome_libsecret` as its backend

#### Scenario: Secret lives in the login collection
- **WHEN** Element has started once with the keyring
- **THEN** the Secret Service's `login` collection holds Element's safe-storage item

#### Scenario: Session survives a restart
- **WHEN** Element is quit and started again, from the launcher or by a command that doesn't pass `--password-store`
- **THEN** it opens logged in, its messages are readable, and no keyring prompt or weaker-encryption dialog appears

### Requirement: Element links open in Element
In the Hyprland session, `io.element.desktop:` and `element://` links opened in the browser SHALL be handed to Element, so that a login started in Element and completed in the browser returns to Element.

#### Scenario: Login redirect returns to Element
- **WHEN** a login is started in Element and confirmed on the homeserver's page in Zen
- **THEN** Zen hands the redirect to Element without an "unknown protocol" error, and Element is logged in

#### Scenario: Element link from a page
- **WHEN** an `element://` or `io.element.desktop:` link on a web page is clicked in Zen
- **THEN** Zen offers to open it in Element, or opens it there, instead of reporting an unknown protocol

#### Scenario: Handler survives activation
- **WHEN** `home-manager switch` runs again
- **THEN** the desktop portal still reports both schemes as supported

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
