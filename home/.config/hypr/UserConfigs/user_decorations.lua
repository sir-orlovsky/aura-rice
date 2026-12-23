-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================
-- User decorations overrides.

local active_col = { colors = { "rgba(8f7bffcc)", "rgba(3fd0ffcc)" }, angle = 35 }
local inactive_col = "rgba(ffffff12)"

hl.config({
  general = {
    border_size = 2,
    gaps_in = 4,
    gaps_out = 8,
    col = {
      active_border = active_col,
      inactive_border = inactive_col,
    },
  },
})

hl.config({
  decoration = {
    rounding = 14,
    active_opacity = 1.0,
    inactive_opacity = 1.0,
    fullscreen_opacity = 1.0,
    dim_inactive = true,
    dim_strength = 0.05,
    dim_special = 0.8,
    shadow = {
      enabled = true,
      range = 28,
      render_power = 3,
      color = "rgba(00000073)",
      color_inactive = "rgba(00000038)",
    },
    blur = {
      enabled = true,
      size = 9,
      passes = 3,
      new_optimizations = true,
      xray = false,
      vibrancy = 0.25,
      noise = 0.015,
      ignore_opacity = true,
      special = true,
      popups = true,
    },
  },
})

hl.config({
  group = {
    col = {
      border_active = active_col,
    },
    groupbar = {
      col = {
        active = "rgba(151515ff)",
      },
    },
  },
})

-- The active window wears the same two colours as the top bar. Aura calls this when the wallpaper changes.
function aura_border(first, second)
  hl.config({
    general = { col = { active_border = { colors = { "rgba(" .. first .. "cc)", "rgba(" .. second .. "cc)" }, angle = 35 } } },
    decoration = { shadow = { color = "rgba(" .. first .. "2e)" } },
  })
end

-- The colours Aura saved last, so a login, a reload or the wallpaper script does not bring back other ones.
do
  local file = io.open((os.getenv("HOME") or "") .. "/.local/state/aura/colours.conf")
  if file then
    local text = file:read("a")
    file:close()
    local first, second = text:match("%$aura1 = rgb%((%x+)%)"), text:match("%$aura2 = rgb%((%x+)%)")
    if first and second then
      aura_border(first, second)
    end
  end
end
