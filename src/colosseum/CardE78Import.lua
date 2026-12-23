-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STORY ROUND 78'S IMPORT PIECE: THE e-READER CARD MENU'S TEXT.
--
-- Scene 0x393 (floor 915 `carde_menu`, archive 0x37B; natives 201 / 202 open it from Phenac's card room
-- M1_carde_1) draws its lines from its own archive's message table `card_e` (type 0x0A: ids 15187..15571 and
-- 17011 / 17645), which no room archive carries. Written like a room's text: data/generated/colosseum_text/card_e.lua.
-- No love.* here; nothing from the disc in the repo.

local M = {}

M.ARCHIVE, M.ENTRY, M.TYPE = "carde_menu", "card_e", 0x0A

function M.path()
  return require("src.colosseum.FieldImport").textPath(M.ENTRY)
end

function M.collect(imp, fs, archive)
  if archive ~= M.ARCHIVE or imp.cardE78 then return end
  local e = fs:find(M.ENTRY, M.TYPE)
  if not e then return end
  local ok, s = pcall(fs.read, fs, e)
  local t = ok and require("src.colosseum.MsgTable").decode(s)
  if not (t and next(t)) then return end
  local FI = require("src.colosseum.FieldImport")
  imp:_write(M.path(), FI.textSource(t))
  imp.cardE78 = true
  imp.stats.cardE78 = 1
end

return M
