-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 48 (XD-MENUS, -- xd48m): THE DOUBLES HUD AGAINST DOLPHIN (XD-STORY r32's relay; Dolphin
-- xd31d d395g1-g3 = story battle 395, a double; sheet xd29s out/r32_hud_sheet.png).
--   * THE TURN BOX (window 0xB5): Dolphin's story battles show none (395 double; 224 NAPS single, open1 k1 900 / 1100);
--     the opening sim (kind 0x0F, open1 o1 f2220) shows it. The port drew it in every battle. Now it shows only where
--     the command window carries GIVE IN (Xd21Battle.commands: the sim / tutorial / Bingo / kinds 6 / 7 - the
--     Colosseum-style battles), not in the story's ITEM / CALL battles. RECONSTRUCTED: the rule (the turn window's
--     opener not read).
--   * THE BALL ROWS: in 395 Dolphin's rows sit ABOVE the first boxes (y ~ 39 = windows 0x42 / 0x44, the singles'),
--     the port drew 0x43 / 0x45 (y 172, under the second boxes). Now 0x42 / 0x44 in doubles too (0x43 / 0x45 kept
--     for the swapped layout). RECONSTRUCTED: which battles pick 0x43 / 0x45 is not read.
--   * TARGETING: Dolphin outlines the chosen foe's HP box in red (a rounded line round the panel) and dims the
--     bottom windows (name bar, moves, PP) while the target is picked. RECONSTRUCTED: colour / width measured by eye.

local M = {}
M.ON = true
M.BALLS_DOUBLES = { 0x42, 0x44 }
M.OUTLINE = { 0.93, 0.25, 0.33, 1 }
M.OUTLINE_W, M.OUTLINE_PAD = 3, 2
M.DIM_A = 0.5
M.DIM_RECTS = { { 33, 324, 367, 33 }, { 40, 367, 373, 70 }, { 420, 367, 194, 70 } } -- XdBattleHud.GAME name / grid / pp
M.stats = { outline = 0, dim = 0, turnHidden = 0 }

-- (pure) whether the turn box shows for a battle row kind (nil kind: shown, the port's old behaviour)
function M.turnShown(kind)
  if not M.ON or kind == nil then return true end
  local ids = require("src.xd.Xd21Battle").commands(kind, true)
  local GI = require("src.xd.Xd21Battle").TEXT.GIVEIN
  return ids[2] == GI or ids[4] == GI
end

-- (pure) the ball-row windows for doubles
function M.ballWins(default)
  if not M.ON then return default end
  return M.BALLS_DOUBLES
end

-- the command being chosen, if it is the target stage: the targeted foe
function M.targetOf(me)
  local c = me and me.phase == "command" and me.cmd
  local ball2 = c and c.stage == "btarget" and package.loaded["src.xd.XdBag1"] and package.loaded["src.xd.XdBag1"].ON -- xdbag2: the ball's foe pick (doubles) outlines the foe's box like a move's target (RECONSTRUCTED: XD's ball pick not filmed)
  if not (c and (c.stage == "target" or ball2) and c.foes) then return nil end
  return c.foes[c.sel or 1]
end

-- the red outline round a box window's panel element (E = the window's elements by id, K = its element map)
function M.outline(E, K, ox, oy, s)
  local e = E and K and E[K.panel[1]]
  if not (M.ON and e) then return false end
  local g = love.graphics
  local p = M.OUTLINE_PAD
  local w, h = math.abs(e.w), math.abs(e.h)
  g.setColor(M.OUTLINE)
  g.setLineWidth(M.OUTLINE_W * s)
  g.rectangle("line", ox + (e.x - p) * s, oy + (e.y - p) * s, (w + 2 * p) * s, (h + 2 * p) * s, (h / 2 + p) * s, (h / 2 + p) * s)
  g.setLineWidth(1)
  g.setColor(1, 1, 1, 1)
  M.stats.outline = M.stats.outline + 1
  return true
end

-- the bottom windows dimmed while a target is picked
function M.dim(me, ox, oy, s)
  local c = me and me.phase == "command" and me.cmd
  if not (M.ON and c and c.stage == "target") then return false end
  local g = love.graphics
  g.setColor(0, 0, 0, M.DIM_A)
  for _, r in ipairs(M.DIM_RECTS) do g.rectangle("fill", ox + r[1] * s, oy + r[2] * s, r[3] * s, r[4] * s, 10 * s, 10 * s) end
  g.setColor(1, 1, 1, 1)
  M.stats.dim = M.stats.dim + 1
  return true
end

return M
