Sections 1 and 3 and tasks 4.3 and 5.1 were dropped during apply, with D2 and D4: Pathfinder is no longer installed.

## 2. Vicinae keeps the keyboard (D1)

- [x] 2.1 With Vicinae open, `hyprctl layers` shows its namespace; after Escape, and after launching an app from it, the layer is gone. If it stays mapped, switch to the fallback in design.md (Risks) before 2.2
- [x] 2.2 Add `desktop/hypr/focus.lua`, required from `desktop.lua` after `xwayland`: on `layer.opened` for Vicinae's namespace, count up and set `input.follow_mouse = 0`; on `layer.closed`, count down and restore the value read at load. After `home-manager switch`, `hyprctl configerrors` is empty and `hyprctl getoption input:follow_mouse` is 1
- [x] 2.3 With the pointer over a window, Ctrl+Space, move the mouse over the window, type "zed": the text is in Vicinae's field, nothing reaches the window, and no window flickers while the panel opens or closes. `hyprctl getoption input:follow_mouse` reads 0 while it's open and 1 after Escape, and the pointer focuses windows again
- [x] 2.4 Super+Space, select a window that is parked behind the front one: it comes to the front, focused (launcher spec, "Raise a window behind another"). Clicking an entry in the omnibox acts on it
- [x] 2.5 Update the comments on `follow_mouse` in `input.lua` and on `keyboard_interactivity` in `shell.nix` to point at the guard in `focus.lua`

## 4. Sticky fullscreen (D3)

- [x] 4.1 In `focus.lua`: on `window.active` for a tiled window, set every other fullscreen window on its workspace to internal 0 with its client state kept, and note it with its mode; on `window.active` for a noted window, restore its internal mode and clear the note; on `window.fullscreen` for a window that isn't active and became fullscreen, set internal 0, client fullscreen, and note it; clear notes on `window.close`. After `home-manager switch`, `hyprctl configerrors` is empty
- [x] 4.2 Fullscreen video in Zen (YouTube, `f`), Alt+Tab to another window and back: the other window shows with the bar while away, and on return the video covers the monitor without its controls, still in fullscreen mode. Note how visible the gap during the switch is in design.md D3
- [x] 4.4 Super+F on a normal window toggles true fullscreen both ways; a floating dialog opened from a fullscreen window doesn't take that window out of fullscreen

## 5. Wrap-up

- [x] 5.2 `openspec validate focus-guards --strict` passes
