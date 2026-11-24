## Why

Guardian Tales runs in Waydroid on the host. Playing it with the Steam Controller took six manual steps on every start, split between the host and the nix distrobox:
- re-announce Steam's virtual X-Box pad to Android with `sudo`,
- enable adbd on TCP through `sudo waydroid shell`,
- look up the container's IP,
- run `adb connect`,
- start scrcpy,
- launch the game.

Investigation (2026-11-24) removed most of them:

- **adb and scrcpy already run on the host.** The host has `/nix` and shares `~/.nix-profile` with the container, and the Hyprland session's `PATH` includes it.
- **adbd needs no setup.** It listens on TCP 5555 right after the session starts, and the host's key is authorized.
- **scrcpy can bring its own gamepad.** `scrcpy --gamepad=uhid` reads the controller on the host and creates a virtual HID gamepad inside Android. That replaces re-announcing devices, which re-adds host input devices, and Bazzite's `waydroid-fix-controllers` doubles every key press, because it also re-adds Vicinae's and Steam's virtual keyboards.
- **scrcpy also opens the game.** `--start-app` starts the app itself.
- **The game needs scrcpy for mouse input.** Waydroid's own window doesn't work with this game: clicks don't register as taps, even with `fake_touch`. Through scrcpy, clicks register as taps.

What's left fits in one launcher.

## What Changes

- A launcher entry, "Guardian Tales (scrcpy)", that starts the game ready to play:
  - it starts the Waydroid session if needed and waits for Android to finish booting,
  - it connects adb,
  - it opens the game in a scrcpy window, with the controller forwarded as a UHID gamepad.
- No `sudo`, no `waydroid shell`, no re-announced host input devices.
- When the window closes, the launcher disconnects adb. It stops the Waydroid session if it started it.
- Failures are shown as desktop notifications, since the launcher has no terminal. Covered: `/dev/uhid` unusable, Android not booting in time, adb not connecting.
- `android-tools` and `scrcpy` move from `home.nix` into the new module. Both stay on `PATH` for manual use.

Non-goals:
- Other Android games, or a generic launcher. There is no other game to play.
- Steam Input layouts. The controller works as a gamepad through scrcpy, and mouse clicks register as taps.
- Loading the `uhid` module and its permissions. That's host configuration: `/etc/modules-load.d/uhid.conf` by hand for now, then the bazzite-hyprland image (`waydroid-uhid` change there).
- Waydroid's own generated "Guardian Tales" entry. Waydroid rewrites it every session, so it stays as it is.

## Capabilities

### New Capabilities
- `android-games`: playing Android games from Waydroid in the Hyprland session with the Steam Controller, started from one launcher entry.

### Modified Capabilities

## Impact

- `desktop/waydroid.nix` (new): the launcher script, its desktop entry, and the two packages. It's imported from `desktop/default.nix`.
- `home.nix`: `android-tools scrcpy` removed from `home.packages`.
- The launcher calls host binaries outside Nix: `/usr/bin/waydroid`, `systemd-run`, `notify-send`.
- Needs the host's `uhid` module loaded and `/dev/uhid` usable by Android's `uhid` group, as described above.
