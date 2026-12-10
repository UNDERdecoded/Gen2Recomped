-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 130: smaller rules read off the ROM.
--
--   signEvent130 (field.gen2RomTables)   Crystal's and Polished Crystal's PlayerEvents end
--       every player event (a talk, the START menu, a script, a trainer, an
--       item ball ...) with
--           ld a, [wCurPlayerEvent?] / cp CONNECTION / jr z / cp JOYCHANGEFACING
--           / jr z / xor a / ld [wLandmarkSignTimer], a
--       so the map-name sign is dropped the moment anything happens, except a
--       map connection or turning on the spot.  Read as { keep = { n, ... } }
--       when that exact store exists (src/world/Gen2SignEvent130.lua uses it).
--       Gold / Silver / Prism have no such store: nil.
-- Nothing here holds cartridge data.
local M = {}

local function byte(x, bank, a)
  if a < 0x4000 then bank = 0 end
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end

local function sym(x, name)
  local ok, s = pcall(x.symbol, x, name)
  return ok and s or nil
end

local function signEvent130(x)
  local pe, timer = sym(x, "PlayerEvents"), sym(x, "wLandmarkSignTimer")
  if not (pe and timer) then return nil end
  local lo, hi = timer.address % 256, math.floor(timer.address / 256)
  for a = pe.address, pe.address + 0x100 do
    if byte(x, pe.bank, a) == 0xAF and byte(x, pe.bank, a + 1) == 0xEA
       and byte(x, pe.bank, a + 2) == lo and byte(x, pe.bank, a + 3) == hi then
      -- the `cp n / jr z` pairs just before it name the events that keep it
      local keep = {}
      local b = a - 4
      while b >= pe.address and byte(x, pe.bank, b) == 0xFE and byte(x, pe.bank, b + 2) == 0x28 do
        table.insert(keep, 1, byte(x, pe.bank, b + 1))
        b = b - 4
      end
      return { keep = keep }
    end
  end
  return nil
end

function M.register(T)
  T.readers.signEvent130 = signEvent130
end

M._signEvent130 = signEvent130
return M
