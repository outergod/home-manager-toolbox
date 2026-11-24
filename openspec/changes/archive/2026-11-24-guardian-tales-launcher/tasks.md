## 1. Module

- [x] 1.1 Create `desktop/waydroid.nix` with `android-tools` and `scrcpy` in `home.packages`, import it from `desktop/default.nix`, and remove `android-tools scrcpy` from `home.nix`. Verify with `home-manager build` and that `adb` and `scrcpy` still resolve to `~/.nix-profile/bin` after switching
- [x] 1.2 Add the `guardian-tales` script with `writeShellApplication` following design.md D2 and D3: uhid check, session start through `systemd-run --user --collect`, waits with one shared time limit, scrcpy with `--gamepad=uhid --no-audio --start-app=com.kakaogames.gdts --window-title="Guardian Tales"`, and an exit trap for `adb disconnect` and stopping a session it started. Failures go to `notify-send`. Verify the build passes shellcheck
- [x] 1.3 Add `xdg.desktopEntries.guardian-tales`, named "Guardian Tales (scrcpy)", running the script with Waydroid's extracted icon (design.md D4). Verify after switching that Vicinae lists it next to Waydroid's own "Guardian Tales"

## 2. Launcher behaviour

- [x] 2.1 With the Waydroid session stopped, start the entry from Vicinae. Verify the session starts (`systemctl --user status waydroid-session`), the "Guardian Tales" window opens without a password prompt, and after closing the window `waydroid status` shows `Session: STOPPED` and `adb devices` doesn't list Waydroid
- [x] 2.2 Start the session by hand (`waydroid session start` in a terminal), then start the entry. Verify the game opens without a restart, and after closing the window the session is still `RUNNING`
- [x] 2.3 Unload the prerequisite temporarily (`sudo modprobe -r uhid` with Waydroid stopped), then start the entry. Verify a notification about `/dev/uhid` appears and no session is started. Reload with `sudo modprobe uhid` afterwards
- [x] 2.4 Verify the timeout path: start the entry with Waydroid's container stopped and blocked (`sudo systemctl stop waydroid-container && sudo systemctl mask --runtime waydroid-container`; stopping alone isn't enough, since `waydroid session start` activates it over D-Bus). After the time limit, a notification names the step that timed out, and no unit `waydroid-session` is left over (`systemctl --user list-units 'waydroid*'`). Afterwards `sudo systemctl unmask --runtime waydroid-container`

## 3. In the game

- [x] 3.1 With the controller on, open the game through the entry and run `adb -s <IP>:5555 shell dumpsys input | grep -i -B1 -A3 gamepad`. Verify exactly one gamepad. If there are two, add the SDL ignore setting from design.md Risks and repeat. Verify gameplay responds to sticks and buttons, and that Steam doesn't take over the scrcpy gamepad
- [x] 3.2 Verify mouse clicks select options on a selection screen, and that after closing the window, typing in a host app gives single key presses on all keyboards
- [x] 3.3 Check the window in Hyprland's stack: it opens in front on its monitor and scales the game sensibly. Add a window rule in `desktop/hypr/rules.lua` only if it doesn't, and record why in design.md
- [x] 3.4 Run `openspec validate guardian-tales-launcher --strict` and verify it passes
