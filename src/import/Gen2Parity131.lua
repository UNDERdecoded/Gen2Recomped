-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 131: DOES THIS CARTRIDGE HAVE A MAP-NAME SIGN AT ALL?
--
--   mapSign131 = { none = true }   Gold and Silver: their MapSetupCommands
--       carry no InitMapNameSign command and their WRAM has no
--       wLandmarkSignTimer -- the sign is Crystal's addition (Crystal,
--       Polished and Prism keep it).  Answered only from a manifest that
--       names the map setup commands AND the map WRAM (a full symbol set),
--       so a cartridge whose symbols are sparse (Prism) keeps its sign.
-- Nothing here holds cartridge data.
local M = {}

local function has(x, name)
  local ok, s = pcall(x.symbol, x, name)
  return ok and s ~= nil
end

local function mapSign131(x)
  if not (has(x, "MapSetupCommands") and has(x, "wMapGroup")) then return nil end
  if has(x, "InitMapNameSign") or has(x, "wLandmarkSignTimer") or has(x, "InitMapNameSign_MapSetupCmd") then
    return { none = false }
  end
  return { none = true }
end

function M.register(T)
  T.readers.mapSign131 = mapSign131
end

M._mapSign131 = mapSign131
return M
