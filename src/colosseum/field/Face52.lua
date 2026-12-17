-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- TURNING TO A CHARACTER THAT IS NOT SHOWN YET (round 52, start.dol USA).
--
-- In the game every character of a room exists from the room's setup on; native 50 (0x8018C1E8) only flips its
-- shown flag (+0x21). Natives 165 (body turn to character 2) and 181 (0x80188FA0, head look at character 2) find
-- character 2 by (scope, id) whether it is shown or not and aim at its position. Scenes rely on that: Realgam
-- tower 2F's main function (D4_tower_2F fn 4) turns Wes and Rui (165 + 181 on 100 / 101) toward row 1 BEFORE the
-- script shows it (50 (1, 1, 1) a few lines later), so both face the spot the speaker is about to appear at.
-- The port keeps hidden rows out of Field.npcs (cut:who answers nil), so the two natives did nothing: Wes and Rui
-- kept their walking facing through the scene (round 52 play: facing -66 / -155 for 80 frames).
-- Now a target row that is not placed yet is aimed at by its placement: the spot a script gave it (59 / 61 while
-- hidden, FieldCutscene.rowPlace) or else the room REL row's position.
-- RECONSTRUCTED: the head's aim height at such a spot (the row's floor + M.EYE; a shown character's own eye height
-- is Look51's).
-- No game data here.

local M = {}
M.ON = true
M.EYE = 14
M.stats = { turns = 0, looks = 0 }

local function num(v) return type(v) == "number" and v or 0 end

-- the spot of a row that is not placed: { x, y, z } or nil
function M.rowSpot(scripts, row)
  local cut = scripts.cut
  local p = cut and cut.rowPlace and cut.rowPlace[row]
  if p and p.x then return { x = p.x, y = p.y or 0, z = p.z } end
  local n = scripts.rec and scripts.rec.field and scripts.rec.field.npcs and scripts.rec.field.npcs[row]
  if n and n[1] then return { x = num(n[1]), y = num(n[2]), z = num(n[3]) } end
  return nil
end

-- character 2 of a 165 / 181: the actor, or the spot of a row not placed yet
function M.target(scripts, scope, id)
  local cut = scripts.cut
  local o, kind, row = cut:who(scope, id)
  if o then return o, false end
  if kind == "row" and row then
    local s = M.rowSpot(scripts, row)
    if s then return s, true end
  end
  return nil
end

function M.install(scripts, t)
  if not M.ON or not t then return end
  local cut = scripts.cut
  if not cut then return end
  local o165, o181 = t[165], t[181]
  if o165 then
    t[165] = function(vm, th, a, recv)
      local other = cut:who(a[4], a[5])
      if other then return o165(vm, th, a, recv) end
      local who = cut:who(a[2], a[3])
      local s = M.target(scripts, a[4], a[5])
      if who and s then
        local dx, dz = s.x - num(who.x), s.z - num(who.z)
        if dx * dx + dz * dz > 1e-4 then who.turnTo = math.deg(math.atan2(dx, dz)); M.stats.turns = M.stats.turns + 1 end
        return 0
      end
      return o165(vm, th, a, recv)
    end
  end
  if o181 then
    t[181] = function(vm, th, a, recv)
      local other = cut:who(a[4], a[5])
      if other then return o181(vm, th, a, recv) end
      local who = cut:who(a[2], a[3])
      local s = M.target(scripts, a[4], a[5])
      if who and s then
        local ok = pcall(function() require("src.colosseum.field.Look51").set(who, 2, { x = s.x, y = s.y + M.EYE, z = s.z }) end)
        if ok then M.stats.looks = M.stats.looks + 1 end
        return 0
      end
      return o181(vm, th, a, recv)
    end
  end
end

return M
