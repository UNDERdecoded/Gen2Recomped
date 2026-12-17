-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PRIZE'S TWO MISSING TERMS (round 26), on top of Prize25. start.dol
-- 0x8021E754, FROM CODE:
--   * the LEVEL is the highest of the foe's six POKeMON (Prize25) AND of the
--     player's own POKeMON whose field 0xCF reads 1 (0x8012640C; the battle
--     POKeMON's byte +0x14E). The game sets 0xCF to 1 in one place only
--     (0x80213A78: a POKeMON copied into the battle from save area 3) and to 0
--     when POKeMON are set up (0x80206AEC / 0x80206C94 / 0x802077D4 /
--     0x802078F0): a story battle marks none, so the term adds nothing there.
--     The port marks a battle POKeMON with `cf = 1` when it has that origin.
--   * the MULTIPLIER is the player trainer's battle field 0x48: 1 at the
--     battle's start (0x801FA6D8 / 0x801FA8CC), 2 once a POKeMON whose held
--     item has hold effect 0x20 enters the battle (0x8022D084, run on entry:
--     it raises its own trainer's field). The hold effect comes from the item
--     row (Items26Import). Port POKeMON hold an item in `item` (the foe's from
--     its trainer row; the player's party has no held items yet).

local M = {}
M.HOLD_DOUBLE = 0x20
M.stats = { doubled = 0, playerLevel = 0, entered = 0 }

local function held(m) return m and (m.item or (m.src and m.src.item)) end

-- the player's side's multiplier: 2 when a POKeMON that entered holds hold effect 0x20
function M.multiplier(app)
  local side = app and app.b and app.b.sides and app.b.sides[1]
  if not side then return 1 end
  local I = require("src.colosseum.field.Items26")
  local cache = app.f and app.f.cache
  for _, m in ipairs(side.party or {}) do
    local id = held(m)
    if m._entered26 and id and id > 0 and I.holdEffect(cache, id) == M.HOLD_DOUBLE then return 2 end
  end
  return 1
end

-- the player's own levels that count (field 0xCF = 1)
function M.playerLevels(app)
  local out = {}
  local side = app and app.b and app.b.sides and app.b.sides[1]
  for _, m in ipairs(side and side.party or {}) do if m.cf == 1 and (m.level or 0) > 0 then out[#out + 1] = m.level end end
  return out
end

function M.install(BA)
  local P = require("src.colosseum.battle.Prize25")
  if P._prize26 then return end
  P._prize26 = true
  local oPay, oPrize = P.pay, P.prize
  local cur
  P.pay = function(app, ...)
    cur = app
    local ok, err = pcall(oPay, app, ...)
    cur = nil
    if not ok then error(err) end
  end
  P.prize = function(f, battleId, foeTrainer, foeLevels)
    local levels = {}
    for _, lv in ipairs(foeLevels or {}) do levels[#levels + 1] = lv end
    local mine = M.playerLevels(cur)
    for _, lv in ipairs(mine) do levels[#levels + 1] = lv; M.stats.playerLevel = M.stats.playerLevel + 1 end
    local mult = M.multiplier(cur)
    if mult ~= 1 then M.stats.doubled = M.stats.doubled + 1 end
    local keep = P.MULT
    P.MULT = mult
    local ok, a, b = pcall(oPrize, f, battleId, foeTrainer, levels)
    P.MULT = keep
    if not ok then error(a) end
    return a, b
  end
  -- 0x8022D084 runs as a POKeMON enters: note every player POKeMON that stood in the battle
  if BA and not BA._prize26 then
    BA._prize26 = true
    local oNext = BA.next
    BA.next = function(self, ...)
      local side = self.b and self.b.sides and self.b.sides[1]
      for _, m in ipairs(side and side.active or {}) do
        if m and not m._entered26 then m._entered26 = true; M.stats.entered = M.stats.entered + 1 end
      end
      return oNext(self, ...)
    end
  end
end

return M
