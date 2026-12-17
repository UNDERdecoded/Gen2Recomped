-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE DRAIN'S ORDER (move fx round 8). Gen 3's absorb script, which Colosseum runs (the effect -> script table
-- 0x80379BFF, the script commands 0x8027A00C): the hit (animation, the target's HP, the result lines), then the
-- user's HP going up (healthbarupdate / datahpupdate on the attacker - phase 1 of the drain class 0x80210D04, the
-- stream from the target back to the user: battle/fx/Drain6) and "<target> had its energy drained!", and only
-- THEN tryfaintmon on the target. The port's rules put a fainted target's faint (motion, line, removal) before
-- the drain, so the stream flew from a POKeMON already gone (and after its EXP lines). Here the target's faint
-- events of a drain move are moved after the drained line.

local M = {}
M.OFF = false
M.EFFECT = 3          -- Gen 3's EFFECT_ABSORB (ABSORB, MEGA DRAIN, GIGA DRAIN, LEECH LIFE)
M.TEXT_DRAINED = 30039
M.stats = { moved = 0 }

function M.reorder(ev, n0, m)
  -- the drained line of this action
  local drained
  for i = #ev, n0 + 1, -1 do
    if ev[i].t == "msg" and ev[i].id == M.TEXT_DRAINED then drained = i; break end
  end
  if not drained then return 0 end
  local moved = 0
  local i = n0 + 1
  while i < drained do
    local e = ev[i]
    if e.t == "motion" and e.motion == "faint" and e.mon ~= m then
      -- the faint triple: motion, "<mon> fainted!", the removal
      local d = e.mon
      local j, take = i, {}
      while j < drained and #take < 3 do
        local x = ev[j]
        if (x.t == "motion" and x.motion == "faint" and x.mon == d) or (x.t == "msg" and x.id == 30465 and x.vars and x.vars[0x1E] == d)
          or (x.t == "faint" and x.mon == d) then
          take[#take + 1] = table.remove(ev, j)
          drained = drained - 1
        else
          j = j + 1
        end
      end
      for k = #take, 1, -1 do table.insert(ev, drained + 1, take[k]) end
      moved = moved + 1
    else
      i = i + 1
    end
  end
  return moved
end

function M.wrapRules()
  local R = require("src.colosseum.battle.BattleRules")
  if R._fx8drain then return end
  R._fx8drain = true
  local oAct = R.act
  R.act = function(b, a, ev, say, ...)
    local n0 = #ev
    local r = oAct(b, a, ev, say, ...)
    if not M.OFF and a and a.mv and a.mv.effect == M.EFFECT then
      local ok, n = pcall(M.reorder, ev, n0, a.mon)
      if ok then M.stats.moved = M.stats.moved + (n or 0) else M.lastError = tostring(n) end
    end
    return r
  end
end

return M
