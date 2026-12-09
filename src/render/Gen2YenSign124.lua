-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 124: THE MONEY SIGN, AS THE CARTRIDGE'S PrintNum WRITES IT.
--
-- Every money box the port draws (Mom's, the ATM's, the mart's, the trainer
-- card) prints GameVersion.moneySign() -- "¥" -- through the font's charmap.
-- Polished Crystal's charmap has no "¥" (its PrintNum writes tile $EA, where
-- Gold / Silver / Crystal / Prism write $F0), so the sign drew as nothing.
-- Font.load hands its charmap here; the glyph PrintNum writes
-- (field.gen2RomTables.yen124, src/import/Gen2Parity124.lua) becomes the
-- "¥" sequence.  Nothing here holds cartridge data.
local M = {}

M.SEQ = "\194\165"

function M.code(data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  local y = type(t) == "table" and t.yen124
  return type(y) == "table" and tonumber(y.code) or nil
end

-- byFirstByte: Font's bucketed charmap; bucket(entry) adds one entry
function M.fill(data, byFirstByte, bucket)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return false end
  local code = M.code(data)
  if not code then return false end
  for _, entry in ipairs((byFirstByte or {})[M.SEQ:byte(1)] or {}) do
    if entry.seq == M.SEQ then
      entry.code = code
      return true
    end
  end
  bucket({ seq = M.SEQ, code = code })
  return true
end

return M
