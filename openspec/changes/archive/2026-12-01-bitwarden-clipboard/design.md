## Context

See proposal.md (Why) for the findings. The constraints that shape the approach:

- Hyprland withholds `zwlr_data_control_manager_v1` from clients whose Wayland connection carries a security context, which flatpak sets. Bitwarden's native clipboard code falls back to X11, which only reaches Wayland apps while an X11 window has focus.
- `xdg.dataFile."flatpak/overrides/com.bitwarden.desktop"` owns the whole override file, so every override for Bitwarden lives there.
- Hyprland 0.56's X11 bridge doesn't forget the X11 window it last focused when that window unmaps.

## Goals / Non-Goals

**Goals:**
- Fix the clipboard, the tray icon and the menus without touching the Bitwarden package or the sandbox's Wayland socket.

**Non-Goals:**
- Getting Bitwarden data-control under Wayland (bitwarden/clients#21288).
- Fixing Hyprland's X11 bridge itself.

## Decisions

### D1: Run Bitwarden under XWayland, explicitly

`DISPLAY_MODE=X11` in the override. The X11 fallback then works, and `force_zero_scaling` with `GDK_SCALE=2` (env-hyprland) keeps the window sharp. It stays explicit even though the launcher picks X11 today, because upstream will switch the launcher back to Wayland once PM-31080's workaround goes.

- **Alternatives:** an untagged Wayland socket for the flatpak (weakens the sandbox, needs a service to keep the link alive), the Nix `bitwarden-desktop` package, or another client. See proposal.md.

### D2: Refocus reappearing X11 windows through a Wayland window

New module `desktop/hypr/xwayland.lua`, loaded after `stack`. It notes when the active window closes and is an X11 window. When an X11 window next becomes active, on a timer after the event, it focuses the previously active window and then the X11 window again. That clears the bridge's stale state, so the X11 window gets real input focus. It only does this if the previous window is a mapped Wayland window on the same workspace, so the focus order and the stack placement stay as they were, and it puts the pointer back where it was.

- Triggered only by "focused X11 window closed, then an X11 window became active", so Wayland apps and an X11 app's first window are unaffected (task 3.4).
- **Alternatives:** focusing an empty workspace or no window in between would change what is on screen and could lose the split partner. Patching Hyprland means maintaining a fork until upstream clears the focused surface on unmap.

### D3: Let Bitwarden own its tray name, exactly

`[Session Bus Policy] org.freedesktop.StatusNotifierItem-2-1=own`. Since 2026.10, Electron names the item `org.freedesktop.StatusNotifierItem-<pid>-<n>`, and the PID inside the sandbox is 2. Flatpak policies only accept `.*` wildcards on whole dot-separated segments, so `StatusNotifierItem-*` can't be expressed and the exact name is used.

- **Alternatives:** `org.freedesktop.*=own` would let the app own any freedesktop name, far wider than needed.

## Risks / Trade-offs

- [Bitwarden's in-sandbox PID or item counter changes, so the exact name no longer matches] → The journal shows `Failed to get the ownership of org.freedesktop.StatusNotifierItem-…`. Update the name in the override.
- [D2 applies to every X11 app, Steam included] → It only acts in the one case where the bridge is known to be stale, and leaves focus where it was. Remove the module once Hyprland clears the focused surface on unmap.
- [Under XWayland, other X11 clients can read Bitwarden's clipboard] → Accepted. Copied passwords still stay out of Vicinae's history (spec).
- [Upstream fixes data-control for flatpaks, or the launcher defaults to Wayland] → D1 keeps X11 until this override is changed deliberately. Revisit when bitwarden/clients#21288 closes.
