-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLO-BFX-13 (tag "-- cbfx13"): THE HIT ORDER OF AN ALL-TARGET MOVE (EARTHQUAKE, MAGNITUDE, SELF-DESTRUCT, EXPLOSION).
-- BattleRules.targets listed the foes first and then the user's partner. Gen 3's spread script walks the battler
-- INDEX from 0 up and skips the user and the empty slots (selectfirstvalidtarget / jumpifnexttargetvalid). The index
-- alternates sides, player side first: 0 = own slot 1, 1 = foe slot 1, 2 = own slot 2, 3 = foe slot 2. The
-- script structure is Gen 3's. That Colosseum's index layout is the same is RECONSTRUCTED, but it matches Dolphin.
-- MEASURED, Dolphin m3 (ESPEON in slot 2 uses EARTHQUAKE): the hits go UMBREON (own slot 1) f480, MAKUHITA (foe slot 1)
-- f592, SPINARAK (foe slot 2) f712, then "UMBREON used SURF!" at f772 with UMBREON standing. The port hit UMBREON last,
-- so its SURF box opened while UMBREON was still in wzx_jisin_damage (cbfx12 run b12, age 211 of 298). That was the
-- "queue moves on 2.4 s early" lead: the 12.0 s turn had two targets, while Dolphin's 14.4 s turn had three. The
-- port's three-target turn takes 14.56 s.
-- Only for battles that set b.order13 (Colosseum's BattleApp). XdBattle and ColoLink keep the old order. ORDER13=0 turns it off.

local M = {}
M.ON = os.getenv("ORDER13") ~= "0"
M.stats = { reordered = 0 }

function M.order(b, out)
  local seen, res = {}, {}
  for _, m in ipairs(out) do seen[m] = true end
  for idx = 0, 3 do
    local side = b.sides[(idx % 2 == 0) and 1 or 2]
    local m = side and side.active and side.active[math.floor(idx / 2) + 1]
    if m and seen[m] then res[#res + 1] = m; seen[m] = nil end
  end
  for _, m in ipairs(out) do if seen[m] then res[#res + 1] = m; seen[m] = nil end end
  return res
end

function M.install()
  if M._installed then return end
  M._installed = true
  local R = require("src.colosseum.battle.BattleRules")
  local oTargets = R.targets
  function R.targets(b, att, mv, chosen, ...)
    local out, spread = oTargets(b, att, mv, chosen, ...)
    if M.ON and b and b.order13 and mv and (mv.target or 0) == R.TARGET.ALL and type(out) == "table" and #out > 1 then
      out = M.order(b, out)
      M.stats.reordered = M.stats.reordered + 1
    end
    return out, spread
  end
end

-- called by BattleApp.new on its rules state
function M.attach(b)
  M.install()
  if b then b.order13 = true end
end

return M
