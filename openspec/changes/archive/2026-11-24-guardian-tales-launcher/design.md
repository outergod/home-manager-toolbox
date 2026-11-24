## Context

See proposal.md for why. Facts that shape the approach (host: Bazzite 45, Waydroid 1.6.3, Android 13 image, scrcpy 4.1):

- Launcher entries run on the host, with `~/.nix-profile/bin` on `PATH`. `/usr/bin/waydroid`, `systemd-run` and `notify-send` are host binaries.
- `waydroid status` works without root and prints `Session:` and `IP address:` (currently `192.168.240.112`, from Waydroid's dnsmasq lease). `waydroid shell` and `getprop` through it need root; adb doesn't.
- adbd listens on 5555 as soon as Android is up, and the host's adb key is authorized ("Always allow"). `auto_adb` in `waydroid.cfg` is `False`, and this change doesn't depend on it.
- `waydroid session start` stays in the foreground for the session's lifetime. `waydroid session stop` ends it.
- `scrcpy -s <IP>:5555 --gamepad=uhid --no-audio --start-app=com.kakaogames.gdts` was verified by hand: the game started at once on a booted session, the controller and mouse clicks worked, and Steam reported the new controller connecting and disconnecting.
- Waydroid plays the game's audio itself, so scrcpy's audio would duplicate it.
- `/dev/uhid` comes from the host: the module is loaded by `/etc/modules-load.d/uhid.conf` now and by the image later. On the host, `/sys/module/uhid` exists once it's loaded.

## Goals / Non-Goals

**Goals:**
- One entry, no root, no terminal, nothing to clean up by hand.
- Run nothing on the host that touches other input devices.

**Non-Goals:**
- Guarding against two launcher instances at once. A second start opens a second scrcpy window on the same Android display. That's harmless and easy to close.
- Hyprland rules for the window. Task 3.3 showed fullscreen is needed; scrcpy's flag covers it (D5).

## Decisions

### D1: A `writeShellApplication` in a new `desktop/waydroid.nix`

The module defines `guardian-tales` with `writeShellApplication`. Its `runtimeInputs` are `android-tools` and `scrcpy`, which also go into `home.packages` for manual use. An `xdg.desktopEntries.guardian-tales` entry runs it.

- `writeShellApplication` checks the script with shellcheck and prepends only its inputs to `PATH`. Host binaries under `/usr/bin` keep working, so `waydroid` doesn't need to come from nixpkgs (the host's Waydroid is the one that matters).
- One module for one concern, as in `desktop/default.nix`.
- **Alternative rejected:** a script in `~/.local/bin` plus a hand-written `.desktop` file. That's what was suggested originally, but it lives outside the configuration.

### D2: The sequence

```
check uhid ----x--> notify, exit
    |
session running? --no--> systemd-run --user --unit=waydroid-session ... waydroid session start
    |                      (remember: started=1)
    v
wait for "IP address" in `waydroid status`           (timeout -> notify)
    v
adb connect <IP>:5555, retried until `get-state` = device   (timeout -> notify)
    v
wait for `adb shell getprop sys.boot_completed` = 1   (timeout -> notify)
    v
wake + `wm dismiss-keyguard`, until isKeyguardShowing=false   (timeout -> notify)
    v
SDL_GAMECONTROLLER_IGNORE_DEVICES=0x045e/0x028e,0x28de/0x11ff
scrcpy -s <IP>:5555 --gamepad=uhid --no-audio --stay-awake --fullscreen
       --start-app=com.kakaogames.gdts --window-title="Guardian Tales"
    v  (window closed)
trap: adb disconnect; started=1 -> waydroid session stop
```

- **Boot and connection checks go through adb, not `waydroid shell`.** That's what removes all root from the launcher.
- **The IP is read from `waydroid status`.** It's Waydroid's public interface; its dnsmasq lease file is an internal detail. The status output also tells whether the session runs.
- **The session runs as a transient user unit**, not as a background child of the launcher. It isn't tied to whatever process Vicinae started, it logs to the journal, and `waydroid session stop` ends it cleanly. `--collect` keeps a failed unit from blocking the next start.
- **The time limit is about two minutes** for the whole wait. A cold boot takes well under one.
- **The uhid check** is `/sys/module/uhid` existing plus a mode on `/dev/uhid` that grants read and write to group 3011 or to everyone. It runs first, so a broken host doesn't start a session for nothing.
- **The lock screen is dismissed before scrcpy starts.** A cold boot ends on Android's lock screen, and `--start-app` launched the game behind it: Android paused it and restarted its process (`Activity pause timeout` in logcat, 2026-11-24 run). Without a credential, `wm dismiss-keyguard` over adb clears it. Disabling it in Android's settings would also work, but would change Waydroid's state outside this configuration.
- **scrcpy keeps Android awake (`--stay-awake`).** Waydroid's `suspend_action = freeze` freezes the container once Android's display sleeps, and the window goes black. That happened 8 seconds into a lock screen and could happen in a long cutscene (screen timeout 60 s). The option only applies while plugged in; Waydroid reports AC power. scrcpy restores the setting on exit.
- **The lock screen has no credential.** The Workspace account behind Android's Google login enforced a PIN, which no launcher can dismiss. The requirement was removed in the Admin console and the PIN in Android (2026-11-24). If a policy brings it back, the launcher times out with "Timed out dismissing Android's lock screen".
- **SDL ignores scrcpy's own pad (`045e:028e`).** Waydroid shares the host kernel, so the UHID gamepad scrcpy creates inside Android appears on the host too. SDL picked it up as a new controller and forwarded it, creating another pad, and so on: 8 pads in 4 seconds. Steam announced each one, scrcpy's control queue overflowed (`Could not push UHID_INPUT`, mouse events dropped), and Android stopped answering adb. Side effect: a real wired X-Box 360 pad would be ignored as well, which doesn't matter with the Steam Controller.
- **Mouse mode stays at scrcpy's default (`sdk`).** That's the mode that was verified; naming it would only repeat the default.

### D3: Stop only the session the launcher started

Spec: "Closing the window ends what the launcher started". A session that was already running belongs to whoever started it, for example while installing updates in Waydroid's full UI. Stopping a session the launcher started frees Android's memory and CPU once the game window closes.

- **Alternative rejected:** always leave the session running, for an instant next start. Waydroid would keep running unnoticed in the background. The cold boot it saves is short.

### D4: Entry named "Guardian Tales (scrcpy)", Waydroid's entry untouched

Waydroid rewrites `~/.local/share/applications/waydroid.com.kakaogames.gdts.desktop` on every session start (`user_manager.py`, `updateDesktopFile`). Taking over that file would fight Waydroid, so this entry has its own ID and a name that tells the two apart. The icon is the one Waydroid extracts to `~/.local/share/waydroid/data/icons/com.kakaogames.gdts.png`, referenced by path.

### D5: The window opens fullscreen through scrcpy, not a window rule

Task 3.3 showed the window opening in front but tiled, and it had to be made fullscreen by hand (Super+F). scrcpy's `--fullscreen` asks for fullscreen itself, and Hyprland honours that for ordinary windows (`rules.lua` suppresses it only for dialogs).

- **Alternative rejected:** a window rule in `desktop/hypr/rules.lua` matching the title. It would need to match the window by its title and would only apply under Hyprland. The flag belongs to the launcher and also works under GNOME. scrcpy's own shortcut (MOD+f) or Super+F still leaves fullscreen.

## Risks / Trade-offs

- **SDL sees the controller twice**: the physical Steam Controller through its HID driver and Steam's virtual X-Box pad. Android would then get two gamepads. The manual test logged `Gamepad added: [4] Steam Controller` twice, and the first launcher run created two pads before the loop above started. → The script ignores Steam's virtual pad (`0x28de/0x11ff`) with `SDL_GAMECONTROLLER_IGNORE_DEVICES`. Task 3.1 checks that exactly one pad is left.
- **scrcpy 4.1 adds gamepads connected at startup twice.** `init_sdl_gamepads()` pushes an added event for each, as SDL2 needed, and SDL3 reports them as well. Android got a second, idle pad with the same SDL ID (`Gamepad added: [4] Steam Controller` twice), with or without Steam's virtual pad ignored. Unfixed upstream as of 5.0.1, reported as https://github.com/Genymobile/scrcpy/issues/7187. → `desktop/scrcpy-gamepad-added-once.patch` skips an added event for a gamepad that's already open. The module uses the patched scrcpy for the launcher and on PATH, which builds the client from source. Drop the patch once upstream fixes it.
- **Steam treats scrcpy's virtual gamepad as a controller.** It showed connect and disconnect messages; nothing else was seen. → Watch for Steam layering its own emulation on top during task 3.1.
- **The icon path disappears** if Waydroid's data is reset. → The entry still works with a missing icon.
- **Waydroid's IP changes.** It comes from a DHCP lease, so it's read on every start.

## Migration Plan

1. Switch with the new module. `adb` and `scrcpy` stay on `PATH`, now provided by the module.
2. Remove any leftover hand-made launcher script or `.desktop` file from the earlier experiments, if one was created.

Rollback: revert the commit and switch. Nothing outside the profile changes.
