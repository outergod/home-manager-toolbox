-- Two guards on keyboard focus (focus-guards design.md).
--
-- Vicinae keeps the keyboard while its panel is open (D1). It is
-- `on_demand` (shell.nix), and Hyprland only stops the pointer from moving
-- focus away from `exclusive` layers. So follow-mouse is off while the
-- panel is mapped. It goes off before the panel opens: by the time
-- layer.opened reaches Lua, the pointer has already handed the keyboard to
-- the window below.
--
-- Returns the launcher binds' handler (binds.lua).
--
-- Fullscreen is sticky (D3). A fullscreen window that loses the front of
-- its stack leaves compositor fullscreen, so the stack parks it like any
-- window, but its app is still told it is fullscreen and has nothing to
-- fight. Back in front, it is fullscreen again.

-- D1 ---------------------------------------------------------------------

-- Vicinae's layer namespace, from `hyprctl layers` with the panel open.
local VICINAE = "vicinae"

-- input.lua is the source of truth; on a reload it sets the value again
-- before this runs.
local follow_mouse = hl.get_config("input.follow_mouse")
-- A count rather than a flag, in case Vicinae maps two surfaces at once.
local panels = 0

-- Runtime config changes otherwise wait for a later refresh, which may
-- come after the panel has mapped.
local function set_follow_mouse(value)
    hl.config({ input = { follow_mouse = value } })
    hl.exec_scheduled_prop_refresh_immediately()
end

-- How long a launcher bind waits for the panel before the pointer gets
-- focus back, e.g. when the daemon isn't running.
local OPEN_TIMEOUT_MS = 1000
local waiting

local function restore_unless_open()
    if panels == 0 then set_follow_mouse(follow_mouse) end
end

-- Runs a launcher command with follow-mouse already off. With the panel
-- open, the command toggles it closed or switches its view, and
-- layer.closed handles the rest.
local function launcher(cmd)
    return function()
        if panels == 0 then
            set_follow_mouse(0)
            if waiting and waiting:is_enabled() then
                waiting:set_timeout(OPEN_TIMEOUT_MS)
            else
                waiting = hl.timer(restore_unless_open, { timeout = OPEN_TIMEOUT_MS, type = "oneshot" })
            end
        end
        hl.dispatch(hl.dsp.exec_cmd(cmd))
    end
end

-- Also when Vicinae opens some other way; then the first keys may still
-- land below.
hl.on("layer.opened", function(layer)
    if not (layer and layer.namespace == VICINAE) then return end
    panels = panels + 1
    if panels == 1 then
        set_follow_mouse(0)
    end
end)

hl.on("layer.closed", function(layer)
    if not (layer and layer.namespace == VICINAE) or panels == 0 then return end
    panels = panels - 1
    if panels == 0 then
        set_follow_mouse(follow_mouse)
    end
end)

-- D3 ---------------------------------------------------------------------

-- Internal fullscreen mode by stable ID, for windows fullscreen right now.
local modes = {}
for _, w in ipairs(hl.get_windows()) do
    if w.fullscreen and w.fullscreen > 0 then modes[w.stable_id] = w.fullscreen end
end

-- Windows that left fullscreen during the current event, with the mode
-- they had. With misc.on_focus_under_fullscreen at 2, Hyprland
-- unfullscreens the old window, internal and client state, before
-- window.active reaches Lua; this is how the handler finds it. Cleared on
-- the next tick, so a window that left fullscreen on its own (Super+F, the
-- app) isn't mistaken for one that was pushed out later.
local left = {}

-- Windows parked behind with their client still fullscreen, with the
-- internal mode to restore.
local behind = {}

local function address(w) return "address:" .. w.address end

local function by_id(id)
    for _, w in ipairs(hl.get_windows()) do
        if w.stable_id == id then return w end
    end
end

local function same_workspace(a, b)
    return a.workspace and b.workspace and a.workspace.id == b.workspace.id
end

-- Compositor not fullscreen, app told it is, remembered for later.
local function send_behind(w, mode)
    behind[w.stable_id] = mode
    hl.dispatch(hl.dsp.window.fullscreen_state({
        internal = 0, client = mode, action = "set", window = address(w),
    }))
end

hl.on("window.fullscreen", function(w)
    if w.stable_id == nil then return end
    local id = w.stable_id

    -- Our own send_behind, or the app confirming it.
    if behind[id] then
        if w.fullscreen > 0 and not w.active then
            -- The app fought back with a new fullscreen request.
            send_behind(w, w.fullscreen)
        end
        return
    end

    if w.fullscreen > 0 then
        -- Fullscreen behind the front window on the focused workspace: the
        -- app asked while it wasn't in front. It stays behind.
        local active = hl.get_active_window()
        if not w.active and active and active.stable_id ~= nil
            and not active.floating and same_workspace(w, active) then
            modes[id] = nil
            send_behind(w, w.fullscreen)
            return
        end
        modes[id] = w.fullscreen
    elseif modes[id] then
        left[id] = modes[id]
        modes[id] = nil
        hl.timer(function() left[id] = nil end, { timeout = 1, type = "oneshot" })
    end
end)

hl.on("window.active", function(w)
    if w.stable_id == nil then return end

    -- Back in front: fullscreen again.
    local mode = behind[w.stable_id]
    if mode then
        behind[w.stable_id] = nil
        hl.dispatch(hl.dsp.window.fullscreen_state({
            internal = mode, client = mode, action = "set", window = address(w),
        }))
        return
    end

    -- Windows on this workspace that Hyprland just took out of fullscreen
    -- for this focus change. Behind a tiled window they stay behind; a
    -- floating one, e.g. a dialog of the fullscreen app, doesn't end fullscreen.
    for id, was in pairs(left) do
        local other = by_id(id)
        if other and other.stable_id ~= w.stable_id and same_workspace(other, w) then
            left[id] = nil
            if w.floating then
                hl.dispatch(hl.dsp.window.fullscreen_state({
                    internal = was, client = was, action = "set", window = address(other),
                }))
            else
                send_behind(other, was)
            end
        end
    end
end)

hl.on("window.close", function(w)
    if w.stable_id == nil then return end
    modes[w.stable_id], left[w.stable_id], behind[w.stable_id] = nil, nil, nil
end)

return { launcher = launcher }
