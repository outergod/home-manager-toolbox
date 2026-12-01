## Why

Two parts of the window model work against the user. Typing into Vicinae goes to the window under the pointer as soon as the mouse moves. And a fullscreen window that loses focus is taken out of fullscreen for good: its app sees it leave fullscreen (a video shows its controls again), and an app that asks for fullscreen again covers the window that has focus.

Findings (Hyprland 0.57.1, Vicinae 0.29):
- **Vicinae holds the keyboard `on_demand`, so focus-follows-mouse can take it away.** Hyprland only blocks pointer refocus while an `exclusive` layer has keyboard focus. Vicinae was set to `on_demand` on purpose (hyprland-desktop D8): under `exclusive`, Hyprland refuses the focus request of Switch Windows, and the chosen window stays parked. Going back to `exclusive` would break that again.
- **Hyprland 0.57 reports layer surfaces to Lua** (`layer.opened`, `layer.closed`, with the layer's `namespace`), so the config can tell when Vicinae is open and turn off follow-mouse for that time.
- **Fullscreen apps get unfullscreened.** With `misc.on_focus_under_fullscreen = 2`, focusing another window takes the fullscreen one out of fullscreen, compositor and client state alike. Apps that want fullscreen, games in particular, tend to request it again right away and cover the stack.

## What Changes

- While Vicinae's panel is open, pointer movement doesn't move keyboard focus; typing goes to Vicinae until it closes. Clicking still works, and Switch Windows still raises parked windows.
- Fullscreen becomes sticky. When a fullscreen window loses the front of its stack, it leaves compositor fullscreen but its app is still told it is fullscreen, so it has nothing to fight. When it comes back to the front, it is fullscreen again. This covers fullscreen video, F11 windows and games.
- Dropped during apply: a tile rule for Steam games and a probe of Pathfinder: Wrath of the Righteous, which motivated it. The game is no longer installed, and the rule only guessed that games float.
- Not chosen: Vicinae back to `exclusive` (breaks Switch Windows), `input.mouse_refocus = false` (only refocuses on crossing a window boundary, but crossing the panel's edge still counts), and running games in gamescope (heavy, and leaves other fixed-size games floating outside the stack).

## Capabilities

### New Capabilities
<!-- None. -->

### Modified Capabilities
- `launcher`: the omnibox keeps keyboard input while it is open, whatever the pointer does.
- `window-management`: follow-mouse pauses while the launcher is open; fullscreen windows go behind others when another window on their monitor is focused, and come back fullscreen.

## Impact

- `desktop/hypr/focus.lua`, new, required from `desktop/hypr/desktop.lua`: the Vicinae guard and sticky fullscreen.
- `desktop/hypr/input.lua`: comment on `follow_mouse` points at the guard.
- `desktop/shell.nix`: the comment on `keyboard_interactivity = "on_demand"` points at the guard.
- `desktop/hypr/binds.lua`: Ctrl+Space and Super+Space go through the guard, which turns follow-mouse off before Vicinae opens.
- `desktop/shell.nix`: Super+Space opens Vicinae before the Switch Windows deeplink, so the panel gets the keyboard.
- No package changes.
