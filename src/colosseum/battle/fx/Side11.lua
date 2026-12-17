-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE'S MODE ROW (move fx round 11): battle/fx/Side10 forced the camera's mirror flag to 1 for every battle;
-- here each battle's flag is the one the game's set-up reads (battle row +0x04 -> team-style row +0x14 -> mode
-- table row +0x00; FROM CODE, see battle/fx/Side11Import). On the USA disc every story / colosseum battle gives 1
-- (the same as round 10), battle 0 gives 0; a cache without the file, or a battle id the table does not know
-- (Battle Mode, link and Colosseum+ battles built at run time), keeps Side10.FLAG's default 1.

local M = {}
M.OFF = false
M.DEFAULT = true
M.stats = { lookups = 0, zero = 0, missing = 0 }

-- the flag for a battle app (self.f = the field, self.id = the battle id); true / false
function M.flagFor(self)
  local I = require("src.colosseum.battle.fx.Side11Import")
  local doc = self and I.load(self.f)
  local id = self and tonumber(self.id)
  local f = doc and id and I.flagOf(doc, id)
  M.stats.lookups = M.stats.lookups + 1
  if f == nil then M.stats.missing = M.stats.missing + 1; return M.DEFAULT end
  if f == 0 then M.stats.zero = M.stats.zero + 1 end
  return f ~= 0
end

function M.install()
  local C = require("src.colosseum.battle.Cam36Battle")
  if C._fx11side then return end
  C._fx11side = true
  local oStart = C.start
  C.start = function(self, ...)
    if not M.OFF then
      local S10 = require("src.colosseum.battle.fx.Side10")
      if self and self._fx11flag == nil then
        local ok, f = pcall(M.flagFor, self)
        self._fx11flag = (ok and f ~= nil) and f or M.DEFAULT
      end
      if self then S10.FLAG = self._fx11flag end
    end
    return oStart(self, ...)
  end
end

return M
