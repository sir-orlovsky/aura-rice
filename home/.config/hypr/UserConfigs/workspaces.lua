-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================

-- User workspace rules for Lua workflow.
-- PersistWorkspaceLayout.sh writes workspace layout rules into this file.
-- Keep custom hl.workspace_rule(...) entries here so upgrades preserve them.

-- Example:
-- hl.workspace_rule({
--     workspace = "1",
--     monitor = "eDP-1",
--     layout = "dwindle",
-- })

-- The screens are numbered from 1: in the order of the desk they belong to, any other monitor from left to right, and the
-- laptop's own screen last. So nothing changes when the lid is closed. A name is the description of the monitor (or its
-- beginning) as "hyprctl monitors" shows it, or the socket.
local desks = {
  -- { "Dell Inc. DELL U2720Q", "DP-2" }, -- an example: the Dell is 1, whatever is in DP-2 is 2
}

local function rank(monitor)
  if monitor.name:match("^eDP") or monitor.name:match("^LVDS") or monitor.name:match("^DSI") then
    return 1e9
  end
  for _, desk in ipairs(desks) do
    for place, wanted in ipairs(desk) do
      if monitor.name == wanted or (monitor.description or ""):sub(1, #wanted) == wanted then
        return place
      end
    end
  end
  return 1e6 + monitor.x
end
local function empty(workspace)
  for _, window in ipairs(hl.get_windows()) do
    if window.mapped and window.workspace and window.workspace.id == workspace.id then
      return false
    end
  end
  return true
end
local function first_used()
  local first
  for _, window in ipairs(hl.get_windows()) do
    local id = window.mapped and window.workspace and window.workspace.id or 0
    if id > 0 and (not first or id < first) then
      first = id
    end
  end
  return first
end

local rules, bound = {}, {} -- rules: one per number and screen, switched on and off; bound: which one is on
local function bind(n, name)
  if bound[n] == name then
    return
  end
  if bound[n] then
    rules[n .. " " .. bound[n]]:set_enabled(false)
  end
  if name then
    local key = n .. " " .. name
    if rules[key] then
      rules[key]:set_enabled(true)
    else
      rules[key] = hl.workspace_rule({ workspace = tostring(n), monitor = name, default = true })
    end
  end
  bound[n] = name
end
-- Windows games and other X11 programs take the first screen of their list, unless one is marked as the main one. That is screen 1.
-- Never while a game runs, it would notice. It is made up for when the game closes.
local function is_game(window)
  return (window.class or ""):match("^steam_app_") or window.class == "gamescope"
end
local marked
local function mark_main_screen()
  local first, x11
  for _, monitor in ipairs(hl.get_monitors()) do
    first = (not first or rank(monitor) < rank(first)) and monitor or first
  end
  marked = nil
  for _, window in ipairs(hl.get_windows()) do
    if is_game(window) then
      return
    end
    x11 = x11 or window.xwayland
  end
  if x11 and first and first.name:match("^[%w-]+$") then
    marked = first.name
    hl.dispatch(hl.dsp.exec_cmd("xrandr --output " .. marked .. " --primary"))
  end
end
hl.on("window.open", function(window)
  if window.xwayland and not marked and not is_game(window) then
    mark_main_screen()
  end
end)
hl.on("window.close", function(window)
  if is_game(window) then
    hl.timer(mark_main_screen, { timeout = 500, type = "oneshot" })
  end
end)

local function number_screens()
  local monitors = hl.get_monitors()
  table.sort(monitors, function(a, b) return rank(a) < rank(b) end)
  for n = 1, 10 do
    bind(n, monitors[n] and monitors[n].name)
  end

  local focused = hl.get_active_monitor()
  focused = focused and focused.name
  -- Each number goes to its screen, with its windows.
  for n, monitor in ipairs(monitors) do
    local workspace = hl.get_workspace(tostring(n))
    if workspace and workspace.monitor and workspace.monitor.name ~= monitor.name then
      hl.dispatch(hl.dsp.workspace.move({ workspace = tostring(n), monitor = monitor.name }))
    end
  end
  -- A screen that shows an empty desktop switches to its number. One with windows is never switched away from.
  for n, monitor in ipairs(monitors) do
    local now = hl.get_monitor(monitor.name)
    local shown = now and now.active_workspace
    local number = #monitors == 1 and first_used() or n
    if shown and shown.id ~= number and empty(shown) then
      hl.dispatch(hl.dsp.focus({ monitor = monitor.name }))
      hl.dispatch(hl.dsp.focus({ workspace = tostring(number) }))
    end
  end
  local last = hl.get_active_monitor()
  if focused and last and last.name ~= focused and hl.get_monitor(focused) then
    hl.dispatch(hl.dsp.focus({ monitor = focused }))
  end
  mark_main_screen()
end

local function soon()
  hl.timer(number_screens, { timeout = 500, type = "oneshot" })
end
soon() -- also after the settings were reloaded
for _, event in ipairs({ "hyprland.start", "monitor.added", "monitor.removed" }) do
  hl.on(event, soon)
end
