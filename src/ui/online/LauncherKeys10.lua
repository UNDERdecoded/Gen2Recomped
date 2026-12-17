-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LAUNCHER'S SECTIONS FROM THE KEYBOARD (Colosseum online round 10).
--
-- Found in round 10's keyboard-only pass: the sidebar launcher's sections
-- (News, Games, Monster Walker, ONLINE HUB, Mods, Tools, Settings) change
-- by a click / tap or a pad's LB / RB (RomImporter:_cycleTab) - no key did
-- it, so a keyboard-only player could not reach the Online Hub's HOST WITH
-- FRIENDS / JOIN FRIEND at all. Here, while nothing is being typed:
--   Page Down / Ctrl+Tab        the next section
--   Page Up / Ctrl+Shift+Tab    the previous one
-- (the pad's LB / RB path, so whatever those do, these do). Esc already
-- steps back. One anchored line in RomImporter:keypressed calls M.keypressed.
-- No game data here.

local M = {}

M.stats = { cycles = 0 }

local function down(...)
  return love and love.keyboard and love.keyboard.isDown and love.keyboard.isDown(...) or false
end

-- is something being typed (a search box, a rename, the hub's code field)?
function M.typing(ri)
  if ri._modSearchFocus or ri._findSearchFocus or ri._rename or ri._indexPrompt then return true end
  local h = ri.hubScreen
  if ri.section == "hub" and h and h.editing then return true end
  return false
end

-- the step for a key (pure): +1 / -1 / nil
function M.step(key, ctrl, shift)
  if key == "pagedown" then return 1 end
  if key == "pageup" then return -1 end
  if key == "tab" and ctrl then return shift and -1 or 1 end
  return nil
end

function M.keypressed(ri, key)
  if not (ri and ri.sidebarMode and ri._cycleTab) then return false end
  if M.typing(ri) then return false end
  local d = M.step(key, down("lctrl", "rctrl"), down("lshift", "rshift"))
  if not d then return false end
  ri:_cycleTab(d)
  M.stats.cycles = M.stats.cycles + 1
  return true
end

return M
