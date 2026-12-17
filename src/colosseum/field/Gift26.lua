-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A GIFT POKeMON WITHOUT LISTED MOVES (round 26). Native 217's gift functions
-- set moves for some gifts only (ColosseumBattleData); round 11 made the
-- others with no moves at all, so Duking's gift fought with nothing to use
-- ("move id nil" in a played double battle). Such a POKeMON now gets the
-- moves of its level-up list up to its level, the last four kept (each new one
-- pushing the oldest out once four are known). RECONSTRUCTED: this is Gen 3's
-- initial-moveset rule; the game's own creation function was not followed.
-- Party members saved without moves get them on the next load.

local M = {}
M.stats = { filled = 0 }

-- the default moves of species sp at level lv from the learnsets doc
function M.defaultMoves(learnDoc, sp, lv)
  local out = {}
  for _, e in ipairs(learnDoc and learnDoc.learn and learnDoc.learn[sp] or {}) do
    if e[1] <= lv then
      local have = false
      for _, x in ipairs(out) do if x == e[2] then have = true end end
      if not have then
        if #out == 4 then table.remove(out, 1) end
        out[#out + 1] = e[2]
      end
    end
  end
  return out
end

local function learnDoc(f)
  local ok, B19 = pcall(require, "src.colosseum.battle.Battle19")
  return ok and f and f.cache and B19.data(f) or nil
end

function M.fill(f, m)
  if not (m and m.species and m.level) or (m.moves and #m.moves > 0) then return false end
  local mv = M.defaultMoves(learnDoc(f), m.species, m.level)
  if #mv == 0 then return false end
  m.moves = mv
  M.stats.filled = M.stats.filled + 1
  return true
end

function M.install(scripts)
  local f = scripts and scripts.f
  local shop = scripts and scripts.shop
  local changed = false
  for _, m in ipairs(shop and shop.st and shop.st.party or {}) do if M.fill(f, m) then changed = true end end
  if changed then pcall(shop.save, shop) end
  local FP = require("src.colosseum.field.FieldParty")
  if FP._gift26 then return end
  FP._gift26 = true
  local oMember = FP.member
  FP.member = function(field, species, level, moves, text)
    local m = oMember(field, species, level, moves, text)
    if m and not (moves and #moves > 0) then M.fill(field, m) end
    return m
  end
end

return M
