-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 131: no map-name sign on a cartridge that has none (Gold /
-- Silver; field.gen2RomTables.mapSign131, src/import/Gen2Parity131.lua).
-- OverworldController:updateMapNameSign asks `none()` first.
local M = {}

function M.none(data)
  if not data then
    local G = package.loaded["src.core.Game"]
    data = type(G) == "table" and G.data or nil
  end
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  local s = type(t) == "table" and t.mapSign131
  return type(s) == "table" and s.none == true
end

return M
