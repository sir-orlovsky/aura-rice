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


-- If desktops 1-3 belong to external monitors, Hyprland starts the laptop screen on 4 even when it is
-- the only screen. Without external monitors, go to the first used desktop instead, or to 1.
-- A desktop that has windows is never switched away from.
local function laptop_alone()
  local monitors = hl.get_monitors()
  local screen = monitors[1]
  if #monitors ~= 1 or not (screen.name:match("^eDP") or screen.name:match("^LVDS") or screen.name:match("^DSI")) then
    return
  end
  local current = screen.active_workspace and screen.active_workspace.id or 0
  local target
  for _, window in ipairs(hl.get_windows()) do
    local id = window.mapped and window.workspace and window.workspace.id or 0
    if id == current then
      return
    end
    if id > 0 and (not target or id < target) then
      target = id
    end
  end
  target = target or 1
  if target ~= current then
    hl.dispatch(hl.dsp.focus({ workspace = target }))
  end
end

for _, event in ipairs({ "hyprland.start", "monitor.removed" }) do
  hl.on(event, function()
    hl.timer(laptop_alone, { timeout = 700, type = "oneshot" })
  end)
end
