-- Hyprland 0.56's X11 bridge skips focusing the X11 window it focused last,
-- but doesn't forget that window when it unmaps. An X11 window that comes
-- back, e.g. Bitwarden reopened from the tray, is then active without X11
-- input focus, and its menus close as soon as they open because they can't
-- grab input. Focusing a Wayland window resets the bridge, so the next X11
-- window to get focus after a focused one closed is focused again by way of
-- the window that was active before it, which keeps the focus order.

-- Stable IDs of the active window and the one before it.
local current, previous
-- Whether the bridge may still hold a closed X11 window.
local stale = false

local function by_id(id)
    for _, w in ipairs(hl.get_windows()) do
        if w.stable_id == id then return w end
    end
end

local function refocus(id, via_id)
    local x, via = by_id(id), by_id(via_id)
    if not (x and x.active and via and via.mapped and not via.xwayland
        and x.workspace and via.workspace and via.workspace.id == x.workspace.id) then
        return
    end
    -- Focusing warps the pointer to the window's centre; it goes back.
    local pos = hl.get_cursor_pos()
    hl.dispatch(hl.dsp.focus({ window = "address:" .. via.address }))
    hl.dispatch(hl.dsp.focus({ window = "address:" .. x.address }))
    if pos then hl.dispatch(hl.dsp.cursor.move({ x = pos.x, y = pos.y })) end
end

hl.on("window.active", function(w)
    -- Focus moving to no window still comes with a window object, just with
    -- every field nil (stack.lua).
    if w.stable_id == nil or w.stable_id == current then return end
    previous, current = current, w.stable_id
    if stale and w.xwayland then
        stale = false
        local id, via = current, previous
        -- After the event, so the window is fully focused and laid out.
        hl.timer(function() refocus(id, via) end, { timeout = 1, type = "oneshot" })
    end
end)

hl.on("window.close", function(w)
    if w.xwayland and w.stable_id == current then stale = true end
end)
