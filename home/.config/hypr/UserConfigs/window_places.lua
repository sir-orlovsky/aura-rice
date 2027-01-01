-- Apps open the way they were closed: fixed (tiled) or windowed (floating), with the same place and size.
-- (loaded from user_keybinds.lua)
--
-- Runs inside the compositor and only when a window opens or closes. Each app you have floated, moved or fixed yourself
-- has one line in FILE and one window rule, so its window appears in the right place at once.
--  * Only the first window of an app is placed. Further windows and dialogs open as usual.
--  * The last window of an app decides. If you changed nothing, nothing is saved.
-- To forget everything: delete FILE and run "hyprctl reload".

local DIR = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/hypr-window-mode"
local FILE = DIR .. "/places"
local places, rules = {}, {} -- by app
local opened = {}            -- by window: how it looked when it opened

local function write()
  local lines = {}
  for app, p in pairs(places) do
    lines[#lines + 1] = p.float and table.concat({ "float", p.x or "-", p.y or "-", p.w or "-", p.h or "-", app }, " ") or ("tile - - - - " .. app)
  end
  table.sort(lines)
  local file = io.open(FILE .. ".new", "w")
  if not file then
    os.execute("mkdir -p '" .. DIR .. "'")
    file = io.open(FILE .. ".new", "w")
  end
  if file then
    file:write(table.concat(lines, "\n"), "\n")
    file:close()
    os.rename(FILE .. ".new", FILE)
  end
end

local function rule(app)
  local p = places[app]
  local spec = { name = "place-" .. app, match = { initial_class = "^(" .. app:gsub("[^%w_\128-\255]", "\\%0") .. ")$" } }
  if not p.float then
    spec.tile = true
  else
    spec.float = true
    if p.x then
      spec.size, spec.move = p.w .. " " .. p.h, p.x .. " " .. p.y
    end
  end
  rules[app] = hl.window_rule(spec)
end

local function look(window)
  local monitor = window.monitor
  if not window.floating then
    return { float = false }
  elseif not monitor or (window.fullscreen or 0) ~= 0 then
    return { float = true }
  end
  return { float = true, x = math.floor(window.at.x - monitor.x), y = math.floor(window.at.y - monitor.y),
    w = math.floor(window.size.x), h = math.floor(window.size.y) }
end
local function same(a, b)
  return a and b and a.float == b.float and a.x == b.x and a.y == b.y and a.w == b.w and a.h == b.h
end

-- Dialogs, file pickers, password prompts, picture-in-picture and agent viewers carry this tag (window_mode.lua).
local function ordinary(window)
  if window.pinned or (window.initial_class or "") == "" or window.initial_class:find("%c") then
    return false
  end
  for _, tag in ipairs(type(window.tags) == "table" and window.tags or { window.tags }) do
    if tostring(tag):gsub("%*$", "") == "keep-above" then
      return false
    end
  end
  return true
end
local function another(window)
  for _, other in ipairs(hl.get_windows()) do
    if other.mapped and other.address ~= window.address and other.initial_class == window.initial_class then
      return true
    end
  end
  return false
end

-- Returns true if there is something new to write down.
local function note(window)
  local app, was, now = window.initial_class, opened[window.address], look(window)
  local old = places[app]
  if same(was, now) or same(old, now) or (not now.float and not old and not (was and was.float)) then
    return false
  end
  if now.float and not now.x and old and old.x then
    now.x, now.y, now.w, now.h = old.x, old.y, old.w, old.h -- closed while maximized: keep the last place
  end
  places[app] = now
  return true
end

hl.on("window.open", function(window)
  if not window then
    return
  end
  local app = window.initial_class
  local p = places[app]
  if p and rules[app] and rules[app]:is_enabled() then
    rules[app]:set_enabled(false) -- until the app's last window is closed
    local monitor = window.monitor
    if p.x and window.floating and monitor then
      -- Another rule may centre the window, and a different screen may be smaller.
      local sw, sh = monitor.width / monitor.scale, monitor.height / monitor.scale
      if monitor.transform % 2 == 1 then
        sw, sh = sh, sw -- a screen that stands upright
      end
      local w, h = math.min(p.w, sw), math.min(p.h, sh)
      local x = monitor.x + math.max(0, math.min(p.x, sw - w))
      local y = monitor.y + math.max(0, math.min(p.y, sh - h))
      local target = "address:" .. window.address
      if window.size.x ~= w or window.size.y ~= h then
        hl.dispatch(hl.dsp.window.resize({ window = target, x = math.floor(w), y = math.floor(h), relative = false }))
      end
      if window.at.x ~= x or window.at.y ~= y then
        hl.dispatch(hl.dsp.window.move({ window = target, x = math.floor(x), y = math.floor(y), relative = false }))
      end
    end
  end
  opened[window.address] = look(window)
end)

hl.on("window.close", function(window)
  if not window then
    return
  end
  if ordinary(window) and not another(window) then
    local app = window.initial_class
    if note(window) then
      write()
      rule(app)
    end
    if rules[app] then
      rules[app]:set_enabled(true)
    end
  end
  opened[window.address] = nil
end)

-- Logging out or shutting down with apps still open. The window used last is noted last.
hl.on("hyprland.shutdown", function()
  local windows, changed = hl.get_windows(), false
  table.sort(windows, function(a, b) return a.focus_history_id > b.focus_history_id end)
  for _, window in ipairs(windows) do
    if window.mapped and ordinary(window) and note(window) then
      changed = true
    end
  end
  if changed then
    write()
  end
end)

local file = io.open(FILE, "r")
if file then
  for line in file:lines() do
    local mode, x, y, w, h, app = line:match("^(%a+) (%S+) (%S+) (%S+) (%S+) (.+)$")
    if app and (mode == "float" or mode == "tile") then
      places[app] = { float = mode == "float", x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h) }
      rule(app)
    end
  end
  file:close()
  for _, window in ipairs(hl.get_windows()) do -- after a reload: these apps are open already
    if window.mapped and rules[window.initial_class] then
      rules[window.initial_class]:set_enabled(false)
    end
  end
end
