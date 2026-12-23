-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE BATTLE PRESENTATION, PART 3 (round 19).
--
--   * THE THROW LINE (0x80219600..0x80219684): the ball item's throw line is "\1\19 threw\1\0the \1)!" (fight
--     20476, \1) = the ball's item name, var 0x29 set by 0x802370EC from 0x8015EF7C) when the battle's kind
--     (0x801F7898) is 0x0C or 0x0D, else "\1\19 threw a SNAG BALL!" (20441). The port's wild battles
--     (XdBattle's opts.wild) are the 0x0C / 0x0D case (RECONSTRUCTED: the wild battles' kind is not read).

local M = {}
M.THROW_ITEM, M.THROW_SNAG = 20476, 20441
M.stats = { throwLines = 0 }

local function itemName(self, id)
  local s = self.f and self.f.scripts and self.f.scripts.shop
  local ok, n = pcall(function() return s and s:itemName(id) end)
  return ok and n or nil
end

-- the wild catch's throw line: Battle19's SNAG message (ev[n0+1..]) -> 20476 with the ball's name
function M.throwLine(self, ch, ev, n0)
  local B19 = require("src.colosseum.battle.Battle19")
  for i = (n0 or 0) + 1, #ev do
    local e = ev[i]
    if e.t == "msg" and e.id == B19.TEXT.SNAG then
      e.id = M.THROW_ITEM
      e.vars = e.vars or {}
      e.vars[0x29] = itemName(self, ch and ch.item) or "POKé BALL"
      M.stats.throwLines = M.stats.throwLines + 1
      return true
    end
  end
  return false
end

return M
