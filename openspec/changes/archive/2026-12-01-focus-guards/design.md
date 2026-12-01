## Context

- `input.follow_mouse = 1` (`input.lua`). Hyprland only blocks pointer refocus while an `exclusive` layer has keyboard focus; Vicinae is `on_demand` (`shell.nix`, hyprland-desktop D8).
- `stack.lua` places only tiled windows: the front one fills the monitor and the rest are parked below all monitors. Floating windows are left where they are and draw above tiled ones. Its `window.active` handler skips floating windows.
- `misc.on_focus_under_fullscreen` is at its default, 2: focusing a tiled window on a workspace with a fullscreen window unfullscreens that window.
- Hyprland 0.57.1's Lua API has `layer.opened`/`layer.closed` (layer surface with `namespace`, `keyboard_interactivity`), windows expose `fullscreen` and `fullscreen_client` separately, and `hl.dsp.window.fullscreen_state` sets the two separately.

## Goals / Non-Goals

**Goals:**
- Each fix is small, lives in one obvious place, and leaves the stack model unchanged for every other window.

**Non-Goals:**
- Making Vicinae `exclusive` work with Switch Windows.
- Fixed-size games that float outside the stack (D2, dropped).
- Running games in gamescope.

## Decisions

### D1: Pause follow-mouse while Vicinae's layer is mapped

New module `focus.lua`. On `layer.opened` with Vicinae's namespace, set `input.follow_mouse = 0`; on `layer.closed` with that namespace, restore the value that was configured before (read once at load with `hl.get_config`, not hard-coded, so `input.lua` stays the source of truth). With 0, the pointer still hovers and clicks the panel's entries, and clicking a window still focuses it; only pointer motion no longer moves keyboard focus.

- The namespace is read from `hyprctl layers` with the panel open (not found in the binary during exploration), and kept in one local. It is `vicinae`; `vicinae close` unmaps the layer.
- A counter rather than a flag, in case Vicinae ever maps two surfaces at once.
- **Found during apply: `layer.opened` comes too late.** By the time it reaches Lua, the pointer has already given the keyboard to the window below, and `follow_mouse = 0` then keeps it there. So the Ctrl+Space and Super+Space binds turn follow-mouse off before they run Vicinae (`focus.launcher` in `focus.lua`), and turn it back on after 1 s if no panel has mapped. `layer.closed` still restores it, and `layer.opened` stays as a backstop for other ways of opening the panel. Runtime `hl.config` changes are applied with `hl.exec_scheduled_prop_refresh_immediately()`, so they take effect before the panel maps.
- **Found during apply: a panel opened by a deeplink doesn't get the keyboard** until the pointer touches it (it is `on_demand` either way). Super+Space therefore runs `vicinae open` first and the Switch Windows deeplink after it (`nix.windows` in `shell.nix`).
- **Alternatives:** `follow_mouse = 2` (keyboard focus only on click) behaves the same here, 0 is the plainer of the two. `exclusive` breaks Switch Windows (D8). `input.mouse_refocus = false` still refocuses once the pointer crosses the panel's edge. Wrapping the binds alone can't see the panel close on Escape or after an action, so it only switches follow-mouse off; the layer events do the rest.

### D2: Tile Steam games (dropped)

Dropped during apply, together with the game it was for (D4). Tiling `steam_app_*` windows rested on the unconfirmed guess that games float for a fixed size. Revisit in a new change once a game misbehaves.

### D3: Sticky fullscreen

In `focus.lua`, on `window.active` for a tiled window W: every other window on W's workspace that has `fullscreen > 0` goes to `fullscreen_state` internal 0, client unchanged (it keeps telling the app it's fullscreen), and its stable ID and mode are noted. When a noted window becomes active again, it goes back to `fullscreen_state` internal = its noted mode, and the note is cleared. Notes are cleared on `window.close`. A focused floating window (e.g. a dialog of the fullscreen app) doesn't take the game out of fullscreen.

With internal 0, the window is tiled as far as Hyprland is concerned, so `stack.lua` parks it behind W like any other window. Coming back to the front restores fullscreen, so the bar is hidden again.

**The ordering question.** With `on_focus_under_fullscreen = 2`, Hyprland unfullscreens the old window itself, internal and client state, before `window.active` reaches Lua. The handler then puts the client state back, but in between the app has seen one configure without fullscreen, and a game may request fullscreen again. So D3 has a second half: on `window.fullscreen`, a window that isn't the active one and became fullscreen (the app fighting back) is set to internal 0 and client fullscreen, and noted like above. Whatever the app does in between, it ends up believing it's fullscreen while it stays behind. Task 4.2 measures how visible the gap is, with a fullscreen video in Zen; a flicker of the video's controls is acceptable.

**Measured (4.2, YouTube in Zen):** no flicker of the video's controls; the video stays in fullscreen mode throughout. On the way back the window shows at its tiled size, below the bar, for a split second before it covers the monitor again: `stack.lua`'s `window.active` handler lays it out before `focus.lua` restores fullscreen (1–4 ms apart in the event log). Acceptable. Leaving: `fullscreen>>0` comes 1 ms before `activewindow`, confirming that Hyprland unfullscreens before Lua sees the focus change, so `focus.lua` tracks which windows just left fullscreen.

Mode 0 isn't an option: it ignores the focus request, so the other window never gets focus. Our binds can't pre-empt it either, since focus also moves through the launcher, new windows and `focus_on_close`.

- **Alternatives:** suppressing fullscreen requests from games and faking fullscreen permanently (`fullscreen_state 0 2` by rule) loses true fullscreen over the bar, which the spec requires. `on_focus_under_fullscreen = 1` (new window takes over fullscreen) makes every window fullscreen in turn.

### D4: Probe first (dropped)

The probe needed Pathfinder: Wrath of the Righteous, which is no longer installed. D3 was verified with fullscreen video instead (task 4.2).

## Risks / Trade-offs

- [Vicinae hides its panel without unmapping the layer, so `layer.closed` never fires and follow-mouse stays off] → Task 2.1 checks this before anything else. Fallback: restore on the next `window.active` that isn't caused by pointer motion, or on a timer that checks `hl.get_layers` for Vicinae's namespace.
- [`hl.config` at runtime triggers more than the one option, e.g. a re-layout] → Task 2.3 watches for flicker; fallback is `hyprctl keyword input:follow_mouse`.
- [A config reload while Vicinae is open resets the counter] → follow-mouse comes back from `input.lua` on reload anyway; the panel just loses its guard until it closes. Acceptable.
- [An app reacts to the momentary unfullscreen before the client state is restored (D3)] → Task 4.2 measures; see D3.
