-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================
-- User environment overrides template.
-- Keep this file for personal env additions that should survive updates.

-- Examples:
-- hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
-- hl.env("GDK_SCALE", "1")
-- hl.env("QT_SCALE_FACTOR", "1")
hl.env("WEATHER_UNITS", "metric")

-- Include Flatpak applications in desktop searches.
do
  local home = os.getenv("HOME") or ""
  local dirs = os.getenv("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
  for _, path in ipairs({home .. "/.local/share/flatpak/exports/share", "/var/lib/flatpak/exports/share"}) do
    if not (":" .. dirs .. ":"):find(":" .. path .. ":", 1, true) then
      dirs = dirs .. ":" .. path
    end
  end
  hl.env("XDG_DATA_DIRS", dirs)
end
