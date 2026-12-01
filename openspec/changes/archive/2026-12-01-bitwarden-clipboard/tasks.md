## 1. Override

- [x] 1.1 In `desktop/session.nix`, set `DISPLAY_MODE=X11` in the `com.bitwarden.desktop` flatpak override and rewrite its comment: X11 because the copy buttons only reach the clipboard from an X11 window, sharp through `force_zero_scaling` and `GDK_SCALE`, and explicit because the launcher's own choice will move to Wayland upstream. After `home-manager switch`, `flatpak override --user --show com.bitwarden.desktop` shows `DISPLAY_MODE=X11`
- [x] 1.2 Quit Bitwarden from its tray menu (Super+Q only closes it to the tray) and start it again. `hyprctl clients` lists its window with `xwayland: 1`

## 2. Verification

- [x] 2.1 Copy a password and a website with Bitwarden's copy buttons and paste each into Zen and into foot. Both insert the copied value
- [x] 2.2 After 2.1, Vicinae's clipboard history has no entry for the password
- [x] 2.3 Bitwarden's window is as sharp as foot's, and its right-click menu and a dropdown (vault filter or "+") open at the pointer. Sharp and the right-click menu work; the menu bar menus close at once after a reopen from the tray, which group 3 fixes
- [x] 2.4 Bitwarden's tray icon shows in Noctalia's bar and its menu works, and no IBus portal failure notification appears when Bitwarden starts

## 3. X11 focus after reopening

- [x] 3.1 Add `desktop/hypr/xwayland.lua`, required from `desktop.lua` after `stack`: when the active window closes and it is an X11 window, note it; when an X11 window next becomes active, on a 0 ms timer, focus the window that was active before it and then the X11 window again, if that one is a mapped Wayland window on the same workspace, and clear the note. After `home-manager switch`, `hyprctl configerrors` is empty
- [x] 3.2 With the window probe running (X11 input focus and `_NET_ACTIVE_WINDOW`), close Bitwarden to the tray and reopen it with the pointer over its window. X11 focus is on Bitwarden right after the reopen, and its menu bar menus stay open until dismissed
- [x] 3.3 After the reopen in 3.2, the window that was in front before Bitwarden is still its split partner (Super+Left pairs them) and comes back to the front when Bitwarden closes again; no window flashes during the reopen
- [x] 3.4 Opening a Wayland app, and opening Bitwarden for the first time after starting it, don't trigger the workaround (no extra focus events in the probe)

## 4. Tray icon

- [x] 4.1 In the `com.bitwarden.desktop` override in `desktop/session.nix`, add a `[Session Bus Policy]` section with `org.freedesktop.StatusNotifierItem-2-1=own`, commented: since 2026.10 Bitwarden registers its tray icon under the `org.freedesktop.` name, which the flatpak's own policy doesn't let it own (journal: `Failed to get the ownership of org.freedesktop.StatusNotifierItem-2-1: ServiceUnknown`); 2 is the app's PID inside the sandbox; exact name, since flatpak only takes `.*` wildcards on dot-separated segments. After `home-manager switch`, `flatpak override --user --show com.bitwarden.desktop` lists it next to `DISPLAY_MODE=X11`
- [x] 4.2 Quit Bitwarden from a terminal (`flatpak kill com.bitwarden.desktop`) and start it. The journal has no StatusNotifierItem ownership error, `busctl --user get-property org.kde.StatusNotifierWatcher /StatusNotifierWatcher org.kde.StatusNotifierWatcher RegisteredStatusNotifierItems` lists `org.freedesktop.StatusNotifierItem-2-1`, and the icon shows in Noctalia's bar with a working menu
- [x] 4.3 Super+Q on Bitwarden's window, then click the tray icon: the window comes back with its state, e.g. an active search, and the menu bar menus stay open (3.2)

## 5. After re-login

- [x] 5.1 After logging out and back into Hyprland, the autostarted Bitwarden is an X11 window again (`xwayland: 1`), its tray icon shows, and 2.1 still holds
- [x] 5.2 `openspec validate bitwarden-clipboard --strict` passes
