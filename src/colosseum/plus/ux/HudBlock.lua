-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- CPLUS-HUD-2 (user, phone: THROW stayed on screen, and tappable, over the pause menu opened by BACK): is a
-- full-screen menu up over the + field? The + field's touch-only buttons (THROW, USE, JUMP) and the HUD chips hide
-- while one is, and the outpost's field input (outpost/Outpost quietField) stands down, so a tap on the menu never
-- lands on a hidden button. The menus: the field's START menu / bag / party / P*DA (+ journal) (FieldBag ui), the
-- mart / PC (FieldShop ui), the + panels (ui/PlusPanels: research board, raid den, summon tomes...), and the outpost's
-- own windows (build menu, placement, editor, a visited base's window, the ROOM SIZE panel, the on-screen keyboard).
-- -- hud2

local M = {}
M.ON = true -- false = the old behaviour (buttons drawn over the menus)
M.last = nil -- the last answer's reason (tests / logs)

local function loaded(n) return package.loaded[n] end
local function call(mod, fn)
  if not (mod and mod[fn]) then return false end
  local ok, v = pcall(mod[fn])
  return ok and v and true or false
end

-- the open menu's name, or nil
function M.why(f)
  if not f then return nil end
  if f.bag and f.bag.ui then return "bag:" .. tostring(f.bag.ui.kind or "menu") end
  local sh = f.scripts and f.scripts.shop
  if sh and sh.ui then return "shop:" .. tostring(sh.ui.kind or "?") end
  local PP = loaded("src.colosseum.plus.ui.PlusPanels")
  if PP and PP.top then local ok, p = pcall(PP.top); if ok and p then return "panel:" .. tostring(p.id or "?") end end
  if call(loaded("src.colosseum.plus.outpost.OutpostMenu"), "isOpen") then return "outpost:menu" end
  if call(loaded("src.colosseum.plus.outpost.OutpostPlace"), "active") then return "outpost:place" end
  if call(loaded("src.colosseum.plus.outpost.OutpostEditor"), "active") then return "outpost:editor" end
  if call(loaded("src.colosseum.plus.outpost.OutpostOsk"), "active") then return "outpost:osk" end
  local V = loaded("src.colosseum.plus.outpost.OutpostVisit"); if V and V.menu then return "outpost:visit" end
  local R14 = loaded("src.colosseum.plus.outpost.OutpostDoor14"); if R14 and R14.panel then return "outpost:roomsize" end
  return nil
end

-- true while a full-screen menu is up
function M.up(f)
  if not M.ON then M.last = nil; return false end
  local w = M.why(f)
  M.last = w
  return w ~= nil
end

-- the same, for the outpost's own input: its own windows take their input before this test, so only the menus that
-- are not the outpost's count here
function M.foreign(f)
  if not M.ON then return false end
  local w = M.why(f)
  return w ~= nil and w:sub(1, 8) ~= "outpost:"
end

-- hud3 (user, phone, landscape: the GameCube touch controls - stick / A / B / X / Y / L / R - stayed drawn over the pause
-- menu BACK opens): the touch overlay hides while a full-screen menu is up over the + field (front/Input13.holds, as the
-- OUTPOST menu / editor already do). Every menu here takes taps itself (FieldBag / FieldShop rows, a tap outside closes;
-- ui/PlusPanels; the outpost windows), and a finger already on a control keeps its release (Touch13 owns it).
M.OVERLAY = true -- false = the overlay stays drawn over the menus (the old behaviour)
function M.overlayHold()
  if not (M.ON and M.OVERLAY) then return false end
  local I13 = loaded("src.colosseum.front.Input13")
  local cur = I13 and I13.current
  local host = cur and cur.host
  local g = host and host.game
  local f = g and (g.screen or g)
  if type(f) ~= "table" or not f.plus and not (g and g.plus) and not (host and host.plus) then return false end
  return M.why(f) ~= nil
end
-- coordfix marttap (user, phone, Sable Ranch mart: "Touch controls dissapear in the mart menu"): the mart and the PC are
-- played with A / B and the stick (quantities, the wheel, the boxes), so the touch controls stay up over them.
M.SHOP_PAD = true -- false = hidden there too (hud3)
-- coordfix menupad (user 2026-12-28: "make sure controls stay open in the start menu options as well like pokemon, bag, pda,
-- options etc"): the same for the START menu and every page under it (FieldBag ui). hud3's hiding is left for the + panels
-- and the outpost's windows, which are played by taps.
M.MENU_PAD = true -- false = hidden there (hud3)
function M.padHold()
  if not M.overlayHold() then return false end
  local g = package.loaded["src.colosseum.front.Input13"].current.host.game
  local w = M.why(g.screen or g) or ""
  if w:sub(1, 5) == "shop:" then return not M.SHOP_PAD end
  if w:sub(1, 4) == "bag:" then return not M.MENU_PAD end
  return true
end
pcall(function() require("src.colosseum.front.Input13").holds.hudBlock = M.padHold end) -- hud3

return M
