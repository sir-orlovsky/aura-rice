-- Minimize, Alt+Tab and "clicked window comes forward" (loaded from user_keybinds.lua).
--
-- Everything happens inside the compositor, so nothing has to start when a key is pressed.
--  * Minimized windows wait in special:minimized and come back to the desktop you are on.
--  * Hyprland always draws floating windows above tiled ones. Clicking a tiled window therefore moves the floating
--    windows covering it to special:underlay-<desktop>, and choosing one of them puts it back where it was.
-- No list is kept on disk: which windows are away is read from those two workspaces, so a reload loses nothing.
-- Other programs can call desktop.focus("0x..."), desktop.minimize("0x..."), desktop.choose(n) through hyprctl eval.

local keys = ...
local KEEP = "+keep-above"
local MINIMIZED, UNDERLAY = "special:minimized", "special:underlay-"
local OFF = (os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state")) .. "/hypr-window-mode/disabled"
local desktop = {}
_G.desktop = desktop

-- These always stay above. To exempt another app, add a rule here with the same tag.
local keep_above = {
  ["window-mode-modal"] = { modal = true },
  ["window-mode-prompts"] = { class = "(?i)^(xdg-desktop-portal.*|org\\.freedesktop\\.impl\\.portal.*|hyprland-share-picker|hyprpolkitagent|polkit-.*|org\\.kde\\.polkit.*|lxqt-policykit.*|gcr-prompter|pinentry.*|.*ssh-askpass.*|zenity|yad)$" },
  ["window-mode-agent-viewers"] = { class = "^(aquamarine|dev\\.hypr_computer\\.viewer)$" },
  ["window-mode-pip"] = { title = "(?i)^(picture[- ]in[- ]picture|bild[- ]im[- ]bild|картинка в картинке)$" },
  ["window-mode-pickers"] = { title = "(?i)^(open|save|open (file|folder|files)|save (as|file)|file upload|choose (a )?(file|files|folder)|select (a )?(file|files|folder))( .*)?$" },
}
for name, match in pairs(keep_above) do
  hl.window_rule({ name = name, match = match, tag = KEEP })
end

-- Not every toolkit marks its dialogs as modal. One that is already floating when it opens, next to another
-- window of the same process, is a dialog; a window you float yourself later is not.
hl.on("window.open", function(window)
  if not window or not window.floating then
    return
  end
  for _, other in ipairs(hl.get_windows()) do
    if other.address ~= window.address and other.mapped and other.pid == window.pid then
      hl.dispatch(hl.dsp.window.tag({ tag = KEEP, window = "address:" .. window.address }))
      return
    end
  end
end)

local function overlap(a, b)
  local w = math.min(a.at.x + a.size.x, b.at.x + b.size.x) - math.max(a.at.x, b.at.x)
  local h = math.min(a.at.y + a.size.y, b.at.y + b.size.y) - math.max(a.at.y, b.at.y)
  return w > 4 and h > 4
end


local function name_of(window)
  return window.workspace and window.workspace.name or ""
end
local function is_minimized(window)
  return name_of(window) == MINIMIZED
end
local function underlay_of(window)
  return tonumber(name_of(window):match("^special:underlay%-(%d+)$"))
end
local function on_desktop(window)
  return window.mapped and window.workspace ~= nil and not window.workspace.special
end
local function select(window)
  return "address:" .. window.address
end
local function find(address)
  return address and hl.get_window("address:" .. address)
end
local function send(window, workspace)
  hl.dispatch(hl.dsp.window.move({ window = select(window), workspace = workspace, follow = false }))
end
local function current_desktop()
  local monitor = hl.get_active_monitor()
  local here = monitor and monitor.active_workspace
  return here and here.id or 1
end
local function notify(text)
  hl.notification.create({ text = text, timeout = 2000 })
end
local function enabled()
  local file = io.open(OFF, "r")
  if file then
    file:close()
  end
  return file == nil
end

-- A fullscreen or maximized window becomes normal as soon as another one gets the focus. Remember that it was, so
-- choosing it again (Alt+Tab, top bar, Super+Z) or closing the window that took over makes it fullscreen again.
-- Leaving fullscreen yourself forgets it. lost[address] = { mode, by = the window that took over, x, y, w, h }.
-- The mode is also kept as a tag on the window, so a reload does not forget it.
local full, lost = {}, {}
local WAS = "was-full-"
local taken_over
local function forget(address)
  if lost[address] and find(address) then
    hl.dispatch(hl.dsp.window.tag({ tag = "-" .. WAS .. lost[address].mode, window = "address:" .. address }))
  end
  lost[address] = nil
end
local function note_fullscreen(window)
  local address, mode = window.address, window.fullscreen or 0
  if mode ~= 0 then
    full[address] = mode
    forget(address)
  elseif full[address] then
    mode, full[address] = full[address], nil
    -- The focus moves right after this event; only then is it clear who ended the fullscreen.
    hl.timer(function()
      local active = hl.get_active_window()
      if find(address) and not (active and active.address == address) then
        taken_over(address, mode, active)
      end
    end, { timeout = 1, type = "oneshot" })
  end
end
for _, window in ipairs(hl.get_windows()) do
  note_fullscreen(window)
  for _, tag in ipairs(type(window.tags) == "table" and window.tags or { window.tags }) do
    local mode = tostring(tag):match("^was%-full%-(%d)")
    if mode then
      lost[window.address] = { mode = tonumber(mode) }
    end
  end
end
hl.on("window.fullscreen", function(window)
  if window then
    note_fullscreen(window)
  end
end)
hl.on("window.close", function(window)
  if window then
    full[window.address], lost[window.address] = nil, nil
  end
end)

-- What a window looked like when it was put away: order, position, pinned. Only a convenience.
local away, counter = {}, 0
local function remember(window)
  counter = counter + 1
  away[window.address] = {
    order = counter, monitor = window.monitor and window.monitor.name, floating = window.floating,
    x = window.at.x, y = window.at.y, w = window.size.x, h = window.size.y,
    pinned = window.pinned,
  }
end

local function bring_back(window, workspace)
  local was = away[window.address] or {}
  away[window.address] = nil
  send(window, tostring(workspace))
  window = find(window.address)
  if not window then
    return
  end
  if was.floating and window.floating and window.monitor and window.monitor.name == was.monitor then
    if window.size.x ~= was.w or window.size.y ~= was.h then
      hl.dispatch(hl.dsp.window.resize({ window = select(window), x = was.w, y = was.h, relative = false }))
    end
    if window.at.x ~= was.x or window.at.y ~= was.y then
      hl.dispatch(hl.dsp.window.move({ window = select(window), x = was.x, y = was.y, relative = false }))
    end
  end
  if was.pinned then
    hl.dispatch(hl.dsp.window.pin({ window = select(window), action = "set" }))
  end
end

-- Pinned windows, dialogs, pickers, prompts, picture-in-picture and agent viewers are never tucked away.
local function ordinary_float(window)
  if not window.floating or window.pinned or window.hidden or (window.fullscreen or 0) ~= 0 then
    return false
  end
  local tags = type(window.tags) == "table" and window.tags or { window.tags }
  for _, tag in ipairs(tags) do
    if tostring(tag):gsub("%*$", "") == "keep-above" then
      return false
    end
  end
  return true
end

-- A new fixed window cannot open in front of a big windowed one, so that one shrinks. Put it behind instead of leaving it small on top.
taken_over = function(address, mode, active)
  hl.dispatch(hl.dsp.window.tag({ tag = "+" .. WAS .. mode, window = "address:" .. address }))
  local window = find(address)
  lost[address] = { mode = mode, by = active and active.address, x = window.at.x, y = window.at.y, w = window.size.x, h = window.size.y }
  if active and not active.floating and on_desktop(active) and on_desktop(window) and active.workspace.id == window.workspace.id
    and ordinary_float(window) and enabled() then
    remember(window)
    send(window, UNDERLAY .. window.workspace.id)
  end
end

local function tuck(tile)
  local count = 0
  if tile.floating or not on_desktop(tile) or tile.fullscreen == 2 then
    return count
  end
  for _, window in ipairs(hl.get_windows({ workspace = tile.workspace })) do
    if window.address ~= tile.address and window.mapped and ordinary_float(window) and overlap(window, tile) then
      remember(window)
      send(window, UNDERLAY .. tile.workspace.id)
      count = count + 1
    end
  end
  return count
end

local deliberate, clicking = false, false
local function raise(window)
  deliberate = true
  hl.dispatch(hl.dsp.focus({ window = select(window) }))
  hl.dispatch(hl.dsp.window.bring_to_top())
  deliberate = false
end

-- Windows in front of a fullscreen or maximized one go behind it. They are where they were once it leaves fullscreen.
local function cover(window)
  for _, other in ipairs(hl.get_windows({ workspace = window.workspace })) do
    if other.address ~= window.address and other.allowed_over_fullscreen and ordinary_float(other) then
      hl.dispatch(hl.dsp.window.alter_zorder({ mode = "bottom", window = select(other) }))
    end
  end
end
local function is_full(window)
  return (window.fullscreen or 0) ~= 0
end

-- A fullscreen window behind a windowed one is under the pointer nearly everywhere. Only a click, Alt+Tab, the bar or
-- a Super shortcut gives it the keyboard back, not the pointer passing over it.
local in_front
hl.on("window.active", function(window)
  if not window then
    return
  end
  local before = in_front
  in_front = window.floating and not is_full(window) and window.address or nil
  if not before or not is_full(window) or deliberate or clicking or hl.is_key_down("Super_L") or hl.is_key_down("Super_R") then
    return
  end
  local address = window.address
  hl.timer(function()
    local front, active = find(before), hl.get_active_window()
    if front and front.allowed_over_fullscreen and on_desktop(front) and active and active.address == address
      and is_full(active) and front.workspace.id == active.workspace.id then
      hl.dispatch(hl.dsp.focus({ window = select(front) }))
    end
  end, { timeout = 1, type = "oneshot" })
end)

-- Deliberately go to a window, wherever it is.
function desktop.focus(address)
  local window = find(address)
  if not window then
    return
  end
  if is_minimized(window) then
    bring_back(window, current_desktop())
  elseif underlay_of(window) then
    bring_back(window, underlay_of(window))
  end
  window = find(address)
  if not window then
    return
  end
  raise(window)
  local mode = lost[address] and lost[address].mode
  if mode then
    forget(address)
    hl.dispatch(hl.dsp.window.fullscreen({ window = select(window), mode = mode == 1 and "maximized" or "fullscreen", action = "set" }))
  end
  window = find(address)
  if window and is_full(window) then
    cover(window)
  elseif window and not window.floating and enabled() then
    tuck(window)
  end
end

-- The window that took over is gone: the big one comes back, unless you have moved it or are busy in another window.
local function make_way(gone, was_active)
  for address, was in pairs(lost) do
    if was.by == gone then
      hl.timer(function()
        local window, active = find(address), hl.get_active_window()
        if not window or lost[address] ~= was then
          return
        elseif not was_active then
          was.by = active and active.address
          return
        end
        local here = current_desktop()
        if underlay_of(window) == here or (on_desktop(window) and window.workspace.id == here and (not window.floating
          or (window.at.x == was.x and window.at.y == was.y and window.size.x == was.w and window.size.y == was.h))) then
          desktop.focus(address)
        end
      end, { timeout = 40, type = "oneshot" })
    end
  end
end
local now, before_now -- the window with the keyboard, and the one before
hl.on("window.active", function(window)
  if window and window.address ~= now then
    now, before_now = window.address, now
  end
end)
hl.on("window.close", function(window)
  if window then
    make_way(window.address, now == window.address)
  end
end)

function desktop.minimize(address)
  local window = address and find(address) or (not address and hl.get_active_window()) or nil
  if not window or not on_desktop(window) then
    return
  end
  local x, y, w, h = window.at.x, window.at.y, window.size.x, window.size.y
  if is_full(window) then
    hl.dispatch(hl.dsp.window.fullscreen({ window = select(window), mode = window.fullscreen == 1 and "maximized" or "fullscreen", action = "unset" }))
    window = find(window.address)
  end
  remember(window) -- its windowed size, not the fullscreen one
  if window.pinned then
    hl.dispatch(hl.dsp.window.pin({ window = select(window), action = "unset" }))
  end
  -- Aura draws the window flying into the top bar; the window itself is gone at once.
  hl.dispatch(hl.dsp.event(string.format("aura minimized %s %d %d %d %d", window.address, x, y, w, h)))
  local was_active = now == window.address
  send(window, MINIMIZED)
  make_way(window.address, was_active)
end

local function put_away()
  local list = {}
  for _, window in ipairs(hl.get_windows()) do
    if is_minimized(window) or underlay_of(window) then
      list[#list + 1] = window
    end
  end
  table.sort(list, function(a, b)
    return (away[a.address] or { order = 0 }).order > (away[b.address] or { order = 0 }).order
  end)
  return list
end

-- Move the floating windows off the tiled window: the active one, or the one under the active floating window.
function desktop.clear()
  local active = hl.get_active_window()
  if not active or not on_desktop(active) then
    return 0
  end
  if active.floating then
    local below
    for _, window in ipairs(hl.get_windows({ workspace = active.workspace })) do
      if window.mapped and not window.floating and overlap(active, window)
        and (not below or window.focus_history_id < below.focus_history_id) then
        below = window
      end
    end
    active = below
  end
  if not active then
    return 0
  end
  local count = tuck(active)
  hl.dispatch(hl.dsp.focus({ window = select(active) }))
  return count
end

function desktop.restore_last()
  local last = put_away()[1]
  if last then
    desktop.focus(last.address)
  elseif desktop.clear() == 0 then
    notify("Nothing is minimized or hidden")
  end
end

function desktop.recover_all()
  local list = put_away()
  for _, window in ipairs(list) do
    bring_back(window, underlay_of(window) or current_desktop())
  end
  notify(#list == 0 and "Nothing is minimized or hidden" or ("Brought back " .. #list .. " window" .. (#list == 1 and "" or "s")))
end

-- The app icons in the top bar are Waybar's own taskbar. It asks to minimize a window, or to activate one that may be
-- away; Hyprland would then show the hidden workspace itself, so bring the window back instead.
hl.on("window.minimize", function(window, minimize)
  if window and minimize ~= false then
    desktop.minimize(window.address)
  end
end)
hl.on("window.active", function(window)
  if not window or not (is_minimized(window) or underlay_of(window)) then
    return
  end
  local address, hidden = window.address, name_of(window):gsub("^special:", "")
  hl.timer(function()
    local monitor = hl.get_active_monitor()
    local open = monitor and monitor.active_special_workspace
    if open and open.name == "special:" .. hidden then
      hl.dispatch(hl.dsp.workspace.toggle_special(hidden))
    end
    desktop.focus(address)
  end, { timeout = 1, type = "oneshot" })
end)

-- Do not leave an empty desktop behind while one of its windows is tucked away.
local function fill_empty_desktop()
  local here = hl.get_active_workspace()
  if not here or here.special or not here.id then
    return
  end
  for _, window in ipairs(hl.get_windows({ workspace = here })) do
    if window.mapped then
      return
    end
  end
  for _, window in ipairs(put_away()) do
    if underlay_of(window) == here.id then
      desktop.focus(window.address)
      return
    end
  end
end
for _, event in ipairs({ "window.close", "window.move_to_workspace" }) do
  hl.on(event, function()
    hl.timer(fill_empty_desktop, { timeout = 60, type = "oneshot" })
  end)
end

local DRAG = 8 -- a press that travels further than this is a drag or a text selection

local function inside(p, x, y, w, h)
  return p.x >= x and p.x < x + w and p.y >= y and p.y < y + h
end

-- The tile or fullscreen window that receives a click at p, or nil for floating windows, bars, menus, the scratchpad and the desktop.
local function tile_at(p)
  local monitor = hl.get_monitor_at_cursor()
  if not monitor or not monitor.active_workspace or monitor.active_special_workspace then
    return nil
  end
  for _, layer in ipairs(hl.get_layers()) do
    -- Aura's surface is always as tall as its panels. With none open, clicks below the bar go through to the window.
    local open = layer.monitor and aura_open == layer.monitor.name -- told by Aura (Shell.qml)
    local height = layer.namespace == "aura" and not open and 50 or layer.h
    if layer.mapped and layer.layer >= 2 and inside(p, layer.x, layer.y, layer.w, height) then
      return nil
    end
  end
  local full_window = monitor.active_workspace.fullscreen_window
  if full_window then
    for _, window in ipairs(hl.get_windows({ workspace = monitor.active_workspace })) do
      if window.mapped and window.floating and window.allowed_over_fullscreen and window.address ~= full_window.address
        and inside(p, window.at.x, window.at.y, window.size.x, window.size.y) then
        return nil
      end
    end
    return full_window.address
  end
  local tile
  for _, window in ipairs(hl.get_windows()) do
    if window.mapped and not window.hidden and window.visible and window.workspace
      and (window.workspace.id == monitor.active_workspace.id or window.pinned)
      and inside(p, window.at.x, window.at.y, window.size.x, window.size.y) then
      if window.floating then
        return nil
      end
      tile = window
    end
  end
  return tile and tile.address
end

for _, button in ipairs({ "mouse:272", "mouse:273", "mouse:274" }) do
  keys.bind("", button, function() clicking = true end, { non_consuming = true, transparent = true, description = "Note that a mouse button is down" })
  keys.bind("", button, function() clicking = false end, { release = true, non_consuming = true, transparent = true, description = "Note that a mouse button is up" })
end

local pressed
keys.bind("", "mouse:272", function()
  pressed = nil
  local p = hl.get_cursor_pos()
  local address = p and tile_at(p)
  if address then
    pressed = { x = p.x, y = p.y, address = address }
  end
end, { non_consuming = true, transparent = true, description = "Overlap mode: note where a click starts" })

keys.bind("", "mouse:272", function()
  local start, p = pressed, hl.get_cursor_pos()
  pressed = nil
  if not start or not p or math.abs(p.x - start.x) > DRAG or math.abs(p.y - start.y) > DRAG then
    return
  end
  -- Let the compositor finish its own click-to-focus first.
  hl.timer(function()
    local active = hl.get_active_window()
    if not active or active.address ~= start.address or not active.workspace then
      return
    end
    if is_full(active) then
      cover(active)
    elseif not active.floating and enabled() then
      tuck(active)
    end
  end, { timeout = 15, type = "oneshot" })
end, { release = true, non_consuming = true, transparent = true, description = "Overlap mode: bring clicked tile forward" })


-- Alt+Tab. The list and the choice live here; ~/.config/quickshell/aura/Switcher.qml only draws them.
local SHOW_AFTER = 60 -- ms; a quick Alt+Tab switches without showing anything
local chosen, list, cards_shown, alt_watch
local held_keys = {}

local function tell(message)
  hl.dispatch(hl.dsp.event("switcher " .. message))
end
local function announce()
  local addresses = {}
  for i, window in ipairs(list) do
    addresses[i] = window.address
  end
  tell("show " .. chosen .. " " .. table.concat(addresses, ","))
end
local function finish(go)
  if not list then
    return
  end
  local target = go and list[chosen]
  list, cards_shown = nil, false
  alt_watch:set_enabled(false)
  for _, bind in ipairs(held_keys) do
    bind:set_enabled(false)
  end
  tell("hide")
  if target then
    desktop.focus(target.address)
  end
end
local function step(by)
  if not list then
    local here = hl.get_active_workspace()
    if not here then
      return
    end
    list = {}
    for _, window in ipairs(hl.get_windows()) do
      if window.mapped and ((on_desktop(window) and window.workspace.id == here.id)
        or underlay_of(window) == here.id or is_minimized(window)) then
        list[#list + 1] = window
      end
    end
    if #list == 0 then
      list = nil
      return
    end
    local active = hl.get_active_window()
    table.sort(list, function(a, b)
      if active and (a.address == active.address) ~= (b.address == active.address) then
        return a.address == active.address
      end
      if is_minimized(a) ~= is_minimized(b) then
        return is_minimized(b)
      end
      return a.focus_history_id < b.focus_history_id
    end)
    -- With no active window (everything minimized) the first entry is already another window.
    chosen = (active and list[1].address == active.address) and 1 or 0
    alt_watch:set_enabled(true)
    for _, bind in ipairs(held_keys) do
      bind:set_enabled(true)
    end
    hl.timer(function()
      if list and not cards_shown then
        cards_shown = true
        announce()
      end
    end, { timeout = SHOW_AFTER, type = "oneshot" })
    if chosen == 0 and by < 0 then
      chosen = 1
    end
  end
  chosen = (chosen - 1 + by) % #list + 1
  if cards_shown then
    tell("select " .. chosen)
  end
end
-- A window that closes while the cards are up, for example with its cross, leaves the list; the next one is chosen.
hl.on("window.close", function(window)
  for i, one in ipairs(window and list or {}) do
    if one.address == window.address then
      table.remove(list, i)
      if #list == 0 then
        finish(false)
        return
      end
      if i < chosen or chosen > #list then
        chosen = math.max(1, chosen - 1)
      end
      if cards_shown then
        announce()
      end
      return
    end
  end
end)
-- Chosen with the mouse: when the cards disappear, Hyprland hands focus to whatever lies under the pointer.
-- So the choice is confirmed once more as soon as they are gone.
local picked
function desktop.pick(address)
  picked = address
  desktop.focus(address)
end
function desktop.choose(index)
  if list and list[index] then
    chosen = index
    picked = list[index].address
    finish(true)
  end
end
hl.on("layer.closed", function(layer)
  if not picked or layer.namespace ~= "aura-switcher" then
    return
  end
  local address = picked
  picked = nil
  hl.timer(function()
    local active, window = hl.get_active_window(), find(address)
    if window and not (active and active.address == window.address) then
      raise(window)
    end
  end, { timeout = 1, type = "oneshot" })
end)
-- The release of Alt can get lost, for example when the screen locks.
alt_watch = hl.timer(function()
  if list and not hl.is_key_down("Alt_L") and not hl.is_key_down("Alt_R") then
    finish(true)
  end
end, { timeout = 150, type = "repeat" })
alt_watch:set_enabled(false)

for _, chord in ipairs({ { "ALT", "Tab" }, { "ALT SHIFT", "Tab" }, { "", "Alt_L" }, { "", "Alt_R" } }) do
  keys.unbind(chord[1], chord[2])
end
keys.bind("ALT", "Tab", function() step(1) end, { repeating = true, description = "Switch windows" })
keys.bind("ALT SHIFT", "Tab", function() step(-1) end, { repeating = true, description = "Switch windows backwards" })
for _, key in ipairs({ "Alt_L", "Alt_R" }) do
  -- transparent: Hyprland otherwise drops a modifier-only bind once Tab has triggered another one.
  keys.bind("", key, function() finish(true) end,
    { release = true, ignore_mods = true, non_consuming = true, transparent = true, description = "Switch to the chosen window" })
end
for _, entry in ipairs({ { "Right", 1 }, { "Down", 1 }, { "Left", -1 }, { "Up", -1 } }) do
  held_keys[#held_keys + 1] = hl.bind("ALT + " .. entry[1], function() step(entry[2]) end, { repeating = true })
end
held_keys[#held_keys + 1] = hl.bind("ALT + Escape", function() finish(false) end)
for _, bind in ipairs(held_keys) do
  bind:set_enabled(false)
end

-- Super+Ctrl+Down/Up: move the window. Down leaves fullscreen first, and stops at the bottom edge (Super+X minimizes); up makes a floating one fullscreen at the top edge.
local function edge(direction)
  local window = hl.get_active_window()
  local monitor = window and window.monitor
  if not monitor or not on_desktop(window) then
    return
  end
  if direction == "down" and is_full(window) then
    hl.dispatch(hl.dsp.window.fullscreen({ window = select(window), mode = window.fullscreen == 1 and "maximized" or "fullscreen", action = "unset" }))
    return
  end
  local height = monitor.transform % 2 == 1 and monitor.width or monitor.height -- a screen that stands upright
  local bottom = monitor.y + height / monitor.scale - 3
  local below, above = window.at.y + window.size.y, window.at.y
  if direction == "down" and below >= bottom - (window.floating and 0 or 12) then
    return
  elseif direction == "up" and window.floating and above <= monitor.y + 70 then
    hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set" }))
  elseif window.floating and direction == "down" then
    hl.dispatch(hl.dsp.window.move({ x = window.at.x, y = math.floor(bottom + 2 - window.size.y), relative = false }))
  else
    hl.dispatch(hl.dsp.window.move({ direction = direction }))
  end
end
for _, direction in ipairs({ "down", "up" }) do
  keys.unbind("SUPER CTRL", direction)
  keys.bind("SUPER CTRL", direction, function() edge(direction) end,
    { description = direction == "down" and "Move window down, out of fullscreen" or "Move window up, fullscreen at the top edge" })
end

keys.bind("SUPER", "X", function() desktop.minimize() end, { description = "Minimize window" })
-- Z and Y both work, so this does not depend on where they are on the keyboard.
for _, key in ipairs({ "Z", "Y" }) do
  keys.bind("SUPER", key, function() desktop.restore_last() end, { description = "Bring back the last minimized or hidden window" })
end
keys.bind("SUPER SHIFT", "Z", function() desktop.recover_all() end, { description = "Bring back all minimized and hidden windows" })
keys.bind("SUPER CTRL", "Z", function() desktop.clear() end, { description = "Move floating windows off the tiled window" })
keys.bind("SUPER ALT", "Z", function()
  if enabled() then
    os.execute("mkdir -p '" .. OFF:match("(.*)/") .. "'")
    local file = io.open(OFF, "w")
    if file then
      file:close()
    end
    desktop.recover_all()
    notify("Clicked windows no longer push floating windows away")
  else
    os.remove(OFF)
    notify("Clicked windows come forward again")
  end
end, { description = "Turn 'clicked window comes forward' on or off" })
