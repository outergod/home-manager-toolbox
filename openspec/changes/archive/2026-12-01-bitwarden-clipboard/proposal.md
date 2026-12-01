## Why

Bitwarden's copy buttons put nothing on the clipboard in the Hyprland session, for passwords and plain fields alike, which makes the desktop app close to useless. Selecting text and pressing Ctrl+C works, except in password fields, where Chromium refuses to copy by design.

Findings (Bitwarden flatpak 2026.9.1, Hyprland 0.56):
- **The copy buttons don't use Electron's clipboard.** Bitwarden copies through its own native code, which tries the Wayland data-control protocol first. Flatpak tags its Wayland connection with a security context, and Hyprland withholds data-control from such clients. Every copy logs `Tried to initialize the wayland data control protocol clipboard, but failed. Falling back to the X11 clipboard protocol` (`zwlr_data_control_manager_v1 … not supported by the compositor`), 50 times between 5 and 16 Oct. Upstream tracks this as bitwarden/clients#21288, still open.
- **The X11 fallback only works while Bitwarden is an X11 window.** Since `cdac926` the flatpak override sets `DISPLAY_MODE=WAYLAND`, so no X11 window has focus when the fallback sets the X11 clipboard, and nothing reaches Wayland apps. Started with `--env=DISPLAY_MODE=X11`, the copy button works: a copied password pastes into Zen, and it doesn't show up in Vicinae's history.
- **The tray icon disappeared with Bitwarden 2026.10.** Since 29 Oct, every start logs `Failed to get the ownership of org.freedesktop.StatusNotifierItem-2-1: org.freedesktop.DBus.Error.ServiceUnknown`, and no Bitwarden item is registered with the StatusNotifierWatcher. Its Electron now names the tray item `org.freedesktop.StatusNotifierItem-*` instead of `org.kde.StatusNotifierItem-*`, and the flatpak's D-Bus proxy doesn't let it own that name. Super+Q still closes Bitwarden to the background (the process keeps running, and a relaunch hands over to it in about a second with its state intact); there's just no icon to bring it back.
- **The reasons for Wayland mode are gone.** It was chosen because Bitwarden under X11 was blurry at scale 2 and opened menus on the wrong monitor. `ea06376`, 50 minutes later, made X11 apps sharp (`force_zero_scaling` with `GDK_SCALE=2`, which Electron honours), and Bitwarden under X11 is indeed sharp now. The second monitor has been removed. The IBus notifications Bitwarden caused under X11 were fixed in `env-hyprland`.

## What Changes

- The Bitwarden flatpak override sets `DISPLAY_MODE=X11` instead of `WAYLAND`, with the comment rewritten around the clipboard. It stays explicit rather than leaving the choice to the launcher, which picks X11 today but will pick Wayland again once upstream's Electron crash workaround (PM-31080) is dropped.
- The same override lets Bitwarden own `org.freedesktop.StatusNotifierItem-2-1`, so its tray icon registers again.
- X11 windows that come back after being hidden, e.g. Bitwarden reopened from the tray, get their X11 input focus again. Hyprland 0.56's X11 bridge remembers the X11 window it last focused and skips focusing it again, but doesn't forget it when that window is unmapped. The reopened window is then active in Hyprland without X11 focus, and its menus close the moment they open because they can't grab input. Focusing any Wayland window clears the stale state, so after a focused X11 window closes, the next X11 window to get focus is focused via the window that was active before it. That window ends up where it was in the focus order.
- Not chosen: handing Bitwarden an untagged Wayland socket so it gets data-control (weakens the sandbox, needs a service to keep a socket link alive), the Nix `bitwarden-desktop` package (Electron outside the image's GPU setup, polkit unlock and browser integration to redo), or a different client (rbw, Goldwarden), which would lose system-authentication unlock and browser biometrics.

## Capabilities

### New Capabilities
<!-- None. -->

### Modified Capabilities
- `hyprland-session`: Bitwarden's copy actions reach the clipboard of every app, copied passwords stay out of clipboard history, the window stays sharp at scale 2, and its tray icon shows.

## Impact

- `desktop/session.nix`: the `com.bitwarden.desktop` flatpak override (environment and session bus policy) and its comment.
- `desktop/hypr/xwayland.lua`, new, loaded from `desktop/hypr/desktop.lua`: the X11 focus workaround. It applies to every X11 app, Steam included. Once Hyprland clears the focused surface on unmap, it can go.
- Bitwarden runs through XWayland. Its window menus and the tray icon need a check, since they behaved differently under X11 before.
- No package changes.
