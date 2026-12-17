-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ROUND 49: EV GAIN. The species' EV yields are the disc's (Round49Import: the species rows' 6 x u16 at the name
-- column + 0x78). When a foe faints, every member that gets its EXP (battle/Battle19.expEvents, after Battle20 kept
-- a Shadow member's EXP back) gains the foe's yields into its record (member.evs, 1..6 = HP, ATTACK, DEFENSE,
-- SP. ATK, SP. DEF, SPEED); battle/Stats47 recomputes the stats from them at the next level-up / write-back.
-- RECONSTRUCTED (Gen 3's rule, the game's own EV code not traced): each stat at most 255, all six at most 510, a
-- yield is cut to what fits; no Macho Brace doubling; Shadow members (no EXP event) gain none.
local M = { ENABLED = true, MAX_STAT = 255, MAX_TOTAL = 510 }
M.stats = { gains = 0, points = 0 }

-- add yields y (6) into evs (6), capped; returns the points added (pure)
function M.add(evs, y)
  if type(evs) ~= "table" or type(y) ~= "table" then return 0 end
  local total = 0
  for k = 1, 6 do evs[k] = evs[k] or 0; total = total + evs[k] end
  local added = 0
  for k = 1, 6 do
    local want = y[k] or 0
    if want > 0 then
      local fit = math.min(want, M.MAX_STAT - evs[k], M.MAX_TOTAL - total)
      if fit > 0 then evs[k] = evs[k] + fit; total = total + fit; added = added + fit end
    end
  end
  return added
end

function M.data(f)
  if not (f and f.cache) then return nil end
  if f._r49 == nil then f._r49 = require("src.colosseum.Round49Import").load(f.cache) or false end
  return f._r49 or nil
end

function M.install()
  if M.installed or not M.ENABLED then return end
  local ok, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (ok and type(B19) == "table" and B19.expEvents) then return end
  M.installed = true
  local oExp = B19.expEvents
  B19.expEvents = function(self, foe)
    local out = oExp(self, foe)
    local d = M.data(self.f)
    local y = d and d.evYield and foe and d.evYield[foe.species]
    if y then
      for _, e in ipairs(out) do
        local mem = e.t == "exp19" and e.mon and not e.mon.heartPts and e.mon.src and e.mon.src.member
        if mem then
          mem.evs = mem.evs or { 0, 0, 0, 0, 0, 0 }
          local n = M.add(mem.evs, y)
          if n > 0 then M.stats.gains = M.stats.gains + 1; M.stats.points = M.stats.points + n end
        end
      end
    end
    return out
  end
end

return M
