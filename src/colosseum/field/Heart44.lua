-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 44: THE HEART GAUGE EXACTLY AS THE CODE DOES IT (user request).
-- Rounds 20 / 29 read the heart tables (Battle20Import) and the actions;
-- this round re-read the code that applies them and fixes four differences.
--
-- start.dol (USA):
--   * 0x8011F910 (member, item, action) - the CHANGE. Single-precision
--     floats all through: d = (float) the action's signed delta; action 4
--     (an item) and the item's kind byte 6 (the scents): d x the item's
--     +0x18 value; action 5 (a share): d = -1.0 x counter / 100 (the whole
--     gauge); actions 0..4: d x num / den of the nature's pair (the nature
--     row's pick per action); new = counter / 100 + d, below 0 -> 0, the
--     counter = (int) (new x 100), truncated (fctiwz). The port did this in
--     doubles: a counter could land one unit off (e.g. 0.29 x 100).
--   * 0x8011F77C - the HEART LEVEL: p = 100 x (counter / 100) / points in
--     single precision; >= 100 -> 0, >= 80 -> 1, >= 60 -> 2, >= 40 -> 3,
--     >= 20 -> 4, > 0 -> 5, else 6 (7 = not Shadow); points 0 counts as 1.
--   * 0x801ED3B8 - the STEP (a step callback the field runs from native 31,
--     0x8012EF2C: the leader's walked distance is added to +0x13C of the
--     slot table and every 7.0 units is one step, unless flag 0x8AE is set).
--     Per party Shadow POKeMON, skipped when the Shadow row's +0x14 flag is
--     set (0x801EEC74): the step count >= 256 -> action 1 and the count back
--     to 0, else count + 1 (so a change every 257 steps). The port counted
--     a step per 12 units and changed at the 256th step.
--   * 0x8022E6F0 sends action 0 once a battle; 0x80212D6C action 2 on a
--     CALL (round 20, unchanged). Day Care steps (action 3) run in the same
--     step function on the Day Care slot (the port has no Day Care).
-- RECONSTRUCTED: none of the rules; the scents' use from the bag is not
-- hooked (no scent is sold or found on the story path so far).
--
-- No game data here.

local M = {}
M.STEP_UNITS = 7.0  -- 0x8012EF2C: -0x663C
M.STEPS = 256       -- 0x801ED450
M.stats = { changes = 0, steps = 0, frozen = 0 }

-- round a number to single precision (round to nearest, ties to even)
local floor, frexp = math.floor, math.frexp
function M.f32(x)
  if x == 0 or x ~= x or x == math.huge or x == -math.huge then return x end
  local m, e = frexp(x)
  local s = m * 16777216 -- 2^24
  local r = floor(s)
  local d = s - r
  if d > 0.5 or (d == 0.5 and r % 2 == 1) then r = r + 1 end
  return r * 2 ^ (e - 24)
end
local f32 = M.f32

local function trunc(x) if x >= 0 then return floor(x) end return -floor(-x) end

-- the counter after an action (0x8011F910). factor: the item's +0x18 for action 4 (a scent)
function M.change(doc, counter, nature, action, factor)
  local base = doc and doc.actions and doc.actions[action]
  if action ~= 5 and not base then return counter end
  local c = f32(f32(counter or 0) / 100)
  local d = f32(base or 0)
  if action == 4 and factor then d = f32(d * f32(factor)) end
  if action == 5 then d = f32(-1.0 * c) end
  if action ~= 5 then
    local nat = doc.natures and doc.natures[nature or 0]
    local idx = nat and nat.pick and nat.pick[action]
    local pr = idx and doc.pairs and doc.pairs[idx]
    if pr and pr[2] and pr[2] > 0 then d = f32(f32(d * pr[1]) / pr[2]) end
  end
  local new = f32(c + d)
  if new < 0 then new = 0 end
  return trunc(f32(100 * new))
end

-- the heart level 0..6 (0x8011F77C)
function M.level(counter, points)
  local pts = (points and points ~= 0) and points or 1
  local c = f32(f32(counter or 0) / 100)
  local p
  if c < 0 then p = 0 else p = f32(f32(100 * c) / pts) end
  if p >= 100 then return 0 elseif p >= 80 then return 1 elseif p >= 60 then return 2
  elseif p >= 40 then return 3 elseif p >= 20 then return 4 elseif p > 0 then return 5 end
  return 6
end

-- one step for the party (0x801ED3B8); flags: the story flags (the Shadow row's +0x14 freeze flag)
function M.step(f, members)
  if not require("src.colosseum.field.OnFoot").is(f) then M.stats.rode = (M.stats.rode or 0) + 1; return end -- onfoot1: riding is not walking
  local d = require("src.colosseum.battle.Battle20").data(f)
  M.stats.steps = M.stats.steps + 1
  local flags = f and (f.flags or (f.scripts and f.scripts.flags))
  for _, m in ipairs(members or {}) do
    local row = m.shadow and d and d.heart and d.heart[m.shadow]
    if row then
      local fz = row.freeze
      if fz and fz ~= 0 and flags and flags.test and flags:test(fz) then
        M.stats.frozen = M.stats.frozen + 1
      else
        m.heart = m.heart or row.points * 100
        m.steps20 = m.steps20 or 0
        if m.steps20 >= M.STEPS then
          local nat = m.nature or (m.pid and m.pid % 25) or 0
          local before = m.heart
          m.heart = M.change(d, m.heart, nat, 1)
          m.steps20 = 0
          if m.heart ~= before then M.stats.changes = M.stats.changes + 1 end
        else
          m.steps20 = m.steps20 + 1
        end
      end
    end
  end
end

function M.install()
  local B = require("src.colosseum.Battle20Import")
  if B._heart44 then return end
  B._heart44 = true
  B.change = M.change
  B.level = M.level
  local F20 = require("src.colosseum.field.Field20")
  F20.STEP_UNITS = M.STEP_UNITS
  F20.step = function(f, members) return M.step(f, members) end
end

return M
