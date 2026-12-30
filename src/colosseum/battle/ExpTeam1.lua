-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- EXP SHARE LIKE THE NEWER GAMES (user request; Colosseum, Heart of Orre and XD): OPTIONS > TEXT & GAMEPLAY > EXP SHARE,
-- ColoOptionsSettings `expShare`.
--   HOLDER ONLY (the default)  the game's own rule: battle/Held50's split with the POKeMON holding the item.
--   WHOLE TEAM                 every POKeMON that fought gets the foe's full EXP (not divided), every other one that can
--                              still battle gets half of it; the EVs go to all of them. No item is needed, and one held
--                              adds nothing more. LUCKY EGG, MACHO BRACE and Heart of Orre's EXP RATE work as before.
-- A Shadow POKeMON's part is kept back for its purification, as always (Battle20 / Xd21Story). The bench shares one line
-- of text, then its level-ups follow. Co-op battles keep the original rule: both games must work out the same numbers.
-- Battle19.expEvents builds the list here (the first link of the chain); Held50 asks M.on; Battle19's next shows it.

local M = {}
M.BENCH = 0.5
M.LINE = "The rest of the team gained EXP. Points too!"
M.stats = { faints = 0, bench = 0 }

function M.on(battle)
  if battle and battle.coop then return false end
  local ok, v = pcall(function()
    local S = require("src.colosseum.ColoOptionsSettings")
    return S.get(S.load(), "expShare")
  end)
  return ok and v == "team"
end

local function up(m) return ((m.disp or m.hp) or 0) > 0 end

-- full = the EXP one POKeMON alone would get; fought = the members paid in full
function M.events(battle, fought, full)
  local out, isIn = {}, {}
  for _, m in ipairs(fought) do
    isIn[m] = true
    out[#out + 1] = { t = "exp19", mon = m, amount = full }
  end
  local half = math.max(1, math.floor(full * M.BENCH))
  for _, m in ipairs(battle.b.sides[1].party) do
    local mem = m.src and m.src.member
    if not isIn[m] and up(m) and (m.level or 1) < 100 and not (mem and mem.egg) then
      out[#out + 1] = { t = "exp19", mon = m, amount = half, team = true }
      M.stats.bench = M.stats.bench + 1
    end
  end
  M.stats.faints = M.stats.faints + 1
  return out
end

-- the bench's events at the head of the queue, taken together with `e` (the one showing): the level-ups they cause
function M.take(battle, e, apply)
  local ups = {}
  local cur = e
  while cur do
    for _, x in ipairs(apply(battle, cur.mon, cur.amount)) do ups[#ups + 1] = x end
    local q = battle.queue[1]
    cur = q and q.t == "exp19" and q.team and table.remove(battle.queue, 1) or nil
  end
  return ups
end

return M
