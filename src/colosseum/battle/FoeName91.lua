-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FOE TRAINER'S NAME IN THE BATTLE LINES (story r91, -- r91).
-- The battle lines' code 0x25 is the foe trainer: the game prints the CLASS and the name - Dolphin (scratch
-- colosseum/dolphin2 c55 / c57, kit r90 dol90 r90a f660): "MIROR B.PEON FOLLY sent out WHISMUR and LOTAD!",
-- "MIROR B.PEON TRUDLY sent out MAKUHITA!" (fight 30323 / 30326 = "\1% sent out ..."). The port passed the name
-- alone ("TRUDLY sent out MAKUHITA!", BATTLE NOW's "Player defeated FLEGAL!"). Here a Colosseum battle's 0x25 that
-- is the foe's name becomes "<class> <name>" (the class: box25's trainerClass -> the class text, as UiFx1Msg's
-- 30317 intro). Two trainers (0x25 + 0x26 lines) and unknown classes keep the name.
-- The win line 30268 is the disc's "Player defeated\n<0x25>!": "Player" is literal text; story battles put the
-- player's name there (field/Field21, round 21); Battle Mode (no story name) now puts the team's name (BATTLE NOW's
-- "Name:" row, BattleMode5 cfg.myName) - RECONSTRUCTED: no Dolphin Battle Mode reference and the line's caller is
-- not found in start.dol (no immediate 0x763C: the lines come from tables).
-- M.OFF = the name alone, "Player" kept.

local M = {}
M.OFF = false
M.stats = { classed = 0, player = 0 }

function M.className(self)
  if self._foeClass91 == nil then
    local cls = false
    local ok, U = pcall(require, "src.colosseum.field.UiFx1Msg")
    if ok and U and U.trainerClassName and self.foeTrainer then
      local ok2, c = pcall(U.trainerClassName, self.f, self.foeTrainer)
      if ok2 and type(c) == "string" and c ~= "" then cls = c end
    end
    self._foeClass91 = cls
  end
  return self._foeClass91 or nil
end

-- pure: the vars with 0x25 classed (a copy) or the same table
function M.classed(vars, name, cls)
  if type(vars) ~= "table" or not cls or not name or name == "" then return vars end
  if vars[0x25] ~= name or vars[0x26] ~= nil then return vars end
  local out = {}
  for k, v in pairs(vars) do out[k] = v end
  out[0x25] = cls .. " " .. name
  return out
end

function M.install()
  local BA = require("src.colosseum.battle.BattleApp")
  if BA._foeName91 then return end
  BA._foeName91 = true
  local oLine = BA.line
  BA.line = function(self, id, vars, ...)
    if M.OFF or self.xd then return oLine(self, id, vars, ...) end
    local v2 = M.classed(vars, self.foeName, M.className(self))
    if v2 ~= vars then M.stats.classed = M.stats.classed + 1 end
    local s = oLine(self, id, v2, ...)
    local mine = self.b and self.b.sides and self.b.sides[1] and self.b.sides[1].name
    if type(s) == "string" and s:sub(1, 6) == "Player" and self.f and self.f.battleMode5 and type(mine) == "string" and mine ~= "" then
      s = mine .. s:sub(7)
      M.stats.player = M.stats.player + 1
    end
    return s
  end
end

return M
