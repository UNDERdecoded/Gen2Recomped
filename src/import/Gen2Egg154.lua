-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 154: WHERE EACH CARTRIDGE KEEPS THE EGG'S PARTY ICON AND
-- COLOURS (RomExtractorGen2:gen2Egg asks this file; it holds no data).
--
-- Gold / Silver / Crystal: EggIcon is 8 raw tiles, the colours are
--   PokemonPalettes entry 252 -- unchanged, this file answers nil for them.
-- Polished Crystal: EggIcon is an LZ stream like every one of its icons
--   (no MonMenuIcons table: each icon is named after its species), and the
--   colours are what InitPartyMenuOBPals loads for an egg: `ld a, n` right
--   before .not_egg puts a stand-in species in a, and _GetMonPalettePointer
--   does `inc hl` before `add hl, hl` x3 -- the row is (n + 1) * 8 bytes in.
-- Prism: no EggIcon.  MonIconPointers is a `dba` per species (entry =
--   species - 1, GetMonIconPointer's `dec a`), the egg's species is the
--   `cp n` in CheckFirstMonIsEgg, and the colours are EggPalette.
local M = {}

local function bytes(x, sym, n)
  local ok, raw = pcall(function() return x.rom:bytes(sym.bank, sym.address, n) end)
  return ok and type(raw) == "table" and raw or nil
end

-- the PokemonPalettes row the cartridge reads for an egg, or nil (= 252)
function M.palRow(x)
  if not x.rom then return nil end
  local ne = x:symbol("InitPartyMenuOBPals.not_egg")
  local gp = x:symbol("_GetMonPalettePointer") or x:symbol("GetMonPalettePointer")
  if not (ne and gp) then return nil end
  local ok, op, n = pcall(function()
    return x.rom:byte(ne.bank, ne.address - 2), x.rom:byte(ne.bank, ne.address - 1)
  end)
  if not ok or op ~= 0x3E or type(n) ~= "number" then return nil end
  local code = bytes(x, gp, 24)
  if not code then return nil end
  for i = 1, #code - 1 do
    if code[i] == 0x29 then -- the first add hl, hl
      return (code[i - 1] == 0x23) and (n + 1) or n
    end
  end
  return nil
end

-- Prism's own EggPalette: the two middle colours, or nil
function M.palWords(x)
  local s = x.rom and x:symbol("EggPalette")
  local raw = s and bytes(x, s, 4)
  if not raw then return nil end
  return raw[1] + raw[2] * 256, raw[3] + raw[4] * 256
end

-- the egg's EGG species byte from CheckFirstMonIsEgg's `cp n`
local function eggSpecies(x)
  local s = x:symbol("CheckFirstMonIsEgg")
  local code = s and bytes(x, s, 16)
  if not code then return nil end
  for i = 1, #code - 1 do if code[i] == 0xFE then return code[i + 1] end end
  return nil
end

-- where the icon's 128 bytes are: bank, address, compressed
function M.icon(x)
  if not x.rom then return nil end
  local s = x:symbol("EggIcon")
  if s then return s.bank, s.address, x:symbol("MonMenuIcons") == nil end
  local ptr = x:symbol("MonIconPointers")
  local stride = x:layout("iconEntryBytes", 2)
  local egg = ptr and stride >= 3 and eggSpecies(x)
  if not egg or egg < 1 then return nil end
  local ok, bank, addr = pcall(function()
    local e = ptr.address + (egg - 1) * stride
    return x.rom:byte(ptr.bank, e), x.rom:word(ptr.bank, e + 1)
  end)
  if not ok or type(addr) ~= "number" or addr < 0x4000 or addr >= 0x8000 then return nil end
  return bank, addr, x:layout("iconsCompressed", 0) ~= 0
end

return M
