-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================
-- User settings overrides template.
-- Add your personal hl.config(...) values here.

hl.config({
  misc = {
    -- A selected tiled app keeps its normal tile instead of inheriting fullscreen.
    on_focus_under_fullscreen = 2,
  },
  input = {
    kb_layout = "ch,ru,us",
    kb_variant = ",,",
    kb_model = "pc105+inet",
    kb_options = "",
    kb_rules = "",
    repeat_rate = 50,
    repeat_delay = 300,
    sensitivity = 0,
    numlock_by_default = true,
    left_handed = false,
    -- The window under the pointer gets the keyboard. Hovering never hides or raises anything; a click does that
    -- (see window_mode.lua). For click-to-focus use 2 here.
    follow_mouse = 1,
    mouse_refocus = false, -- only a moving pointer changes focus, not a window moving underneath it
    float_switch_override_focus = false,
    touchpad = {
      disable_while_typing = true,
      natural_scroll = true,
      clickfinger_behavior = true, -- press with two fingers = right click, three = middle click
      middle_button_emulation = false,
      tap_to_click = true,
      drag_lock = false,
    },
    touchdevice = {
      enabled = true,
    },
    tablet = {
      transform = 0,
      left_handed = 0,
    },
  },
})

-- No acceleration for the Logitech mouse: the same hand movement always moves the pointer equally far. The touchpad keeps its own.
-- It has another name with every receiver and driver, and sometimes a number behind it.
for _, name in ipairs({ "logitech-pro-x-2", "logitech-usb-receiver", "logitech-usb-receiver-mouse" }) do
  for _, number in ipairs({ "", "-1", "-2", "-3" }) do
    hl.device({ name = name .. number, accel_profile = "flat", sensitivity = 0 })
  end
end

-- Adaptive sync only for games in fullscreen (the rule "games-sync" in user_window_rules.lua), so nothing else can flicker on an OLED. 0 = off.
hl.config({ misc = { vrr = 3 } })

-- The colour behind everything until the wallpaper is there: the login screen's night sky instead of grey.
hl.config({ misc = { background_color = "rgb(05060b)" } })
-- Three fingers up or down shows all windows (the defaults zoomed the screen). A default has to be unset first.
for _, direction in ipairs({ "up", "down" }) do
  hl.gesture({ fingers = 3, direction = direction, action = "unset" })
  hl.gesture({ fingers = 3, direction = direction, action = function() hl.dispatch(hl.dsp.event("aura windows")) end })
end

-- Multi-language example:
-- NOTE: If specifying multiple layouts in kb_layout, kb_variant must have matching
-- comma separators (e.g. kb_layout = "fr,de", kb_variant = "azerty," or kb_variant = "").
--
-- hl.config({
--   input = {
--     kb_layout = "fr,de",
--     kb_variant = "azerty,",
--     kb_options = "grp:alt_shift_toggle",
--   },
--   misc = {
--     focus_on_activate = true,
--   },
-- })

-- Example:
-- hl.config({
--   general = {
--     gaps_in = 4,
--     gaps_out = 8,
--     border_size = 1,
--   },
-- })
--

-- Disable cursor being centered when swap workspaces
--
-- hl.config({
-- 	cursor = {
-- 		no_warps = true,
-- 		warp_on_change_workspace = 0,
-- 	},
-- })
