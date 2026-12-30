-- Super+Ctrl+Q quits the whole program (loaded from user_keybinds.lua). Super+Q only closes the window, as always.
--
--  1. All windows of the program are asked to close, so it can still ask "Save?". As long as it shows a window, it is left alone.
--  2. If it stays in the background without a window (Teams, Outlook, Claude), it is told to quit, and ended by force if it ignores that.
-- The cross in Alt+Tab closes one window. If it was the last one of its program, the program quits in the same way.
-- Dialogs, file pickers, password prompts, picture-in-picture and agent viewers are only closed, one at a time.
-- Runs inside the compositor and only when a window closes; no program waits in the background.

local keys = ...
local REST, FORCE = 1500, 8000 -- ms: from the last window to "please quit", from there to "end it now"
local PATIENCE = 120           -- s: how long a "Save?" may stay open and the program is still ended afterwards
local CANCELLED = 3000         -- ms: still a window this long after "Save?" was answered: the answer was "Cancel"

-- These end by themselves once they have finished saving or copying files. Agent Control: agents must never be stopped.
local on_their_own = { firefox = true, dolphin = true, nautilus = true, kitty = true, ["dev.agentcontrol.App"] = true }

local quitting = {} -- by process: { since = seconds, started = start time of the process }

local function read(path)
  local file = io.open(path, "r")
  local text = file and file:read("*a")
  if file then
    file:close()
  end
  return text or ""
end
-- The start time tells a process apart from a later one with the same number. nil: it has ended.
local function started(pid)
  local state, rest = read("/proc/" .. pid .. "/stat"):match("^.*%) (%a) (.*)$")
  if not state or state == "Z" then
    return nil
  end
  local n = 3
  for field in rest:gmatch("%S+") do
    n = n + 1
    if n == 22 then
      return field
    end
  end
end
local function windows_of(pid, except)
  local list = {}
  for _, window in ipairs(hl.get_windows()) do
    if window.mapped and window.pid == pid and window.address ~= except then
      list[#list + 1] = window
    end
  end
  return list
end
local function small(window)
  for _, tag in ipairs(type(window.tags) == "table" and window.tags or { window.tags }) do
    if tostring(tag):gsub("%*$", "") == "keep-above" then
      return true
    end
  end
  return false
end
-- Parts of the desktop run as services: the top bar, the file picker, the password window.
local function may_end(window)
  return not on_their_own[read("/proc/" .. window.pid .. "/comm"):gsub("\n", "")] and not on_their_own[window.initial_class or ""]
    and not read("/proc/" .. window.pid .. "/cgroup"):match("%.service%s*$")
end
local function close(window)
  hl.dispatch(hl.dsp.window.close({ window = "address:" .. window.address }))
end

-- Steam starts its window again if only that part is ended, so Steam itself is asked, and not while a game is running.
local function end_command(pid, signal)
  if read("/proc/" .. pid .. "/comm") ~= "steamwebhelper\n" then
    return "kill -" .. signal .. " " .. pid
  end
  for _, window in ipairs(hl.get_windows()) do
    if (window.class or ""):match("^steam_app_") then
      return nil
    end
  end
  return signal == "TERM" and "steam -shutdown" or nil
end

local function finish(pid, signal)
  local q = quitting[pid]
  if not q or #windows_of(pid) > 0 then
    return
  end
  if started(pid) ~= q.started then
    quitting[pid] = nil
    return
  end
  local command = end_command(pid, signal)
  if command then
    hl.dispatch(hl.dsp.exec_cmd(command))
  end
  if signal == "TERM" then
    hl.timer(function() finish(pid, "KILL") end, { timeout = FORCE, type = "oneshot" })
  else
    quitting[pid] = nil
  end
end

hl.on("window.close", function(window)
  local pid = window and window.pid
  local q = pid and quitting[pid]
  if not q then
    return
  end
  if os.time() - q.since > PATIENCE then
    quitting[pid] = nil
  elseif #windows_of(pid, window.address) == 0 then
    hl.timer(function() finish(pid, "TERM") end, { timeout = REST, type = "oneshot" })
  elseif small(window) then
    hl.timer(function()
      local left = windows_of(pid)
      for _, one in ipairs(left) do
        if small(one) then
          return -- the next question
        end
      end
      if #left > 0 and quitting[pid] == q then
        quitting[pid] = nil
      end
    end, { timeout = CANCELLED, type = "oneshot" })
  end
end)
-- Opened again before it was gone: keep it.
hl.on("window.open", function(window)
  if window and quitting[window.pid] and #windows_of(window.pid, window.address) == 0 then
    quitting[window.pid] = nil
  end
end)

local function quit(window)
  if not window then
    return
  end
  local pid = window.pid or 0
  if pid <= 1 or small(window) then
    close(window)
    return
  end
  quitting[pid] = may_end(window) and { since = os.time(), started = started(pid) } or nil
  for _, one in ipairs(windows_of(pid)) do
    close(one)
  end
end
keys.bind("SUPER CTRL", "Q", function() quit(hl.get_active_window()) end, { description = "Quit the whole program" })
function desktop.close(address)
  local window = hl.get_window("address:" .. address)
  if window and #windows_of(window.pid, window.address) > 0 then
    close(window)
  else
    quit(window)
  end
end
