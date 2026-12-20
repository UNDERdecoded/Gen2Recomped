-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ONE STEP OF A CHARACTER IN THE GAME'S ORDER (round 33), and native 180.
--
-- start.dol's character step (0x8018E9B4) runs its tests in this order:
--   flag 0x400  the other characters (0x8010FDF8: the field object's actor
--               list at +0xA00, the sum of the two radii),
--   flag 0x100  the walls (0x8010F320, the character row's radius),
--   flag 0x200  the floor (0x8010E138 collects up to 8 floors under the
--               point; the step keeps the highest one not more than the
--               step height above the feet, else the highest of all).
-- The port's Field:tryMove pushed the walls first and the characters after,
-- so a character standing by a wall could push Wes THROUGH it: on subway
-- B2_1 the trainer on the 210 landing pushed Wes past the ramp's west wall
-- (x 35), whose floor is gone there - he dropped to the 150 landing below
-- (round 32's "drop from the 210 landing"). Walls now come after the
-- characters, as in the game.
--
-- NATIVE 180 (0x8011393C) is word +0x04 of the transition record 0x80408378:
-- the room the last room change went to (0x80113828 / 0x8011388C store the
-- current room at +0x00 (native 94) and the target at +0x04). In a room's
-- Post function (run while leaving) that is the room being entered; at any
-- other time it is the room the player is in. The port returned the entry
-- index outside Post. Only four Post functions call 180 (M1_out, M1_gym_1F,
-- M2_out), comparing it with room ids.

local M = {}
M.N = { FLOOR = 180 }
M.stats = { steps = 0, wallsAfter = 0, n180 = 0 }

local FC = require("src.colosseum.field.FieldCollision")

-- the step: characters, then walls, then the floor
function M.tryMove(self, mx, mz)
  local p, coll = self.player, self.coll
  M.stats.steps = M.stats.steps + 1
  local nx, nz = p.x + mx, p.z + mz
  local pushed = false
  local list = self.npcs or {}
  do local okP, P74 = pcall(require, "src.colosseum.field.Partner74"); if okP then list = P74.others(self, list) end end -- story74: Rui is in the push list (native 151's 101)
  for _, n in ipairs(list) do
    local dx, dz = nx - n.x, nz - n.z
    local rr = p.radius + (n.radius or 0)
    local d2 = dx * dx + dz * dz
    if d2 < rr * rr and math.abs((n.y or p.y) - p.y) < p.height then
      local d = math.sqrt(d2)
      if d < 1e-4 then dx, dz, d = 1, 0, 1 end
      nx, nz = n.x + dx / d * rr, n.z + dz / d * rr
      pushed = true
    end
  end
  nx, nz = coll:pushWalls(nx, p.y, nz, p.radius, p.height)
  if pushed then M.stats.wallsAfter = M.stats.wallsAfter + 1 end
  local y, t = require("src.colosseum.field.Floor72").floor(coll, nx, nz, p.y) -- story73: the step limit 18.5 on disc floors (was FC.STEP)
  if not y or not require("src.colosseum.field.Floor72").ok(coll, t) then return false end -- story72: no slope limit on disc floors (was FC.walkable)
  p.x, p.z, p.y = nx, nz, y
  p.floorAttr = t.attr
  return true
end

function M.patch(Field)
  if not Field or Field._move33 then return end
  Field._move33 = true
  M.orig = Field.tryMove -- the round-4 order (walls, then characters), kept for comparison
  Field.tryMove = M.tryMove
end

-- native 180: Post's target while leaving, else the room the player is in
function M.floor(scripts)
  if scripts.leavingTo then return scripts.leavingTo end
  local f = scripts.f
  local rid = f and f.rec and f.rec.field and f.rec.field.rid
  return rid or 0
end

function M.install(scripts, t)
  pcall(function() M.patch(require("src.colosseum.field.Field")) end)
  local H = require("src.colosseum.ScriptNatives").HANDLED
  t[M.N.FLOOR] = function()
    M.stats.n180 = M.stats.n180 + 1
    return M.floor(scripts)
  end
  H[M.N.FLOOR] = true
end

return M
