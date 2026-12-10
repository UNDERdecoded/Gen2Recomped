-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 143: THE GLYPHS POLISHED'S CHARMAP NEVER NAMED.
--
-- Polished Crystal's font draws a two-tile PK MN (the battle menu's party
-- button) and the party menu's HP slash at codes its charmap leaves unnamed,
-- so "Which PKMN?" decoded as "Which 'm'r?" and "151/151" lost its slash.
-- The import names them off the ROM's own code (field.gen2RomTables.glyphs143,
-- src/import/Gen2Parity143.lua) and the text decoder spells them "PK" / "MN" /
-- "/"; this puts the same sequences in the font, so the text draws the very
-- tiles the cartridge prints -- exactly as Crystal's font maps "PK" and "MN"
-- to its own $E1 $E2.  A sequence the font already maps is left alone.
-- Nothing here holds cartridge data.
local M = {}

function M.list(data)
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  local g = type(t) == "table" and t.glyphs143
  return type(g) == "table" and g or nil
end

function M.fill(data, byFirstByte, bucket)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return false end
  local list = M.list(data)
  if not list then return false end
  local added = false
  for _, e in ipairs(list) do
    local seq, code = type(e) == "table" and e.seq, type(e) == "table" and tonumber(e.code)
    if type(seq) == "string" and seq ~= "" and code then
      local have = false
      for _, entry in ipairs((byFirstByte or {})[seq:byte(1)] or {}) do
        if entry.seq == seq then have = true break end
      end
      if not have then bucket({ seq = seq, code = code }) added = true end
    end
  end
  return added
end

return M
