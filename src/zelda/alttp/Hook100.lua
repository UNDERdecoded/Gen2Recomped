-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 100: the hookshot turns back on indoor stair tiles.
--
-- Ancilla1F_Hookshot's turn test on the GBA (0x0811CE24..0x0811CE50): (R14
-- (+0x97C) >> 4 | R14 | +0x1713 | R12 (+0x978)) & 3, while the hook goes
-- out (+0xE1F == 0) -> it turns back (speeds negated) and, with no hookable
-- bit (+0x1784 & 3), clinks. +0x1713 is tiledetect_stair_tile: the indoor
-- TileDetect handlers (table 0x0816832C) of the stair attributes OR the
-- point's bit (+0x974) into it -- directly (0x22 at 0x080A06D8, 0x30-0x37 at
-- 0x080A06F8: literal 0x1713) or through the pointer 0x03003966 - 0x23 (the
-- in-room stairs 0x1D / 0x1E / 0x1F, 0x0809FEBC / 0x0809FEF8, which also set
-- +0x1745). The port's hook (Tools.lua hookTiles) turned only on walls of
-- collision class 1 / 2, so it flew on over stair tiles (zelda3's
-- tiledetect_stair_tile rule; r99's open question, now traced on the GBA).
-- The set of stair attributes is found at import by walking the handler
-- table: a handler whose literal pool holds 0x1713, or 0x03003966 with a
-- `subs r2, #0x23`.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "hook100" }

M.TABLE = 0x0816832C      -- the indoor TileDetect handler table (256 words)
M.TURN = 0x0811CE36       -- `ldr r4, =0x1713` in the turn test
M.STAIR, M.PTR, M.SUB = 0x1713, 0x03003966, 0x3A23

local function off(a) return a - 0x08000000 end

-- a handler's literals and halfwords up to its `bx lr` / `pop {.., pc}` (at most n halfwords)
local function scan(rom, a, n)
  local lits, hws = {}, {}
  local o = off(band(a, bit.bnot(1)))
  for i = 0, n - 1 do
    local p = o + i * 2
    local h = rom:u16(p)
    hws[#hws + 1] = h
    if band(h, 0xF800) == 0x4800 then
      lits[#lits + 1] = rom:u32(band(p + 4, bit.bnot(3)) + band(h, 0xFF) * 4)
    end
    if h == 0x4770 or band(h, 0xFF00) == 0xBD00 then break end
  end
  return lits, hws
end
M.scan = scan

function M.extract(rom, R, check)
  if not rom then return {} end
  local h = rom:u16(off(M.TURN))
  local ok = band(h, 0xF800) == 0x4800 and rom:u32(band(off(M.TURN) + 4, bit.bnot(3)) + band(h, 0xFF) * 4) == M.STAIR
  local stairs, n = {}, 0
  if ok then
    for at = 0, 255 do
      local fn = rom:u32(off(M.TABLE) + at * 4)
      if fn >= 0x08000000 and fn < 0x08400000 then
        local lits, hws = scan(rom, fn, 32)
        local hit = false
        for _, v in ipairs(lits) do if v == M.STAIR then hit = true end end
        if not hit then
          local ptr, sub = false, false
          for _, v in ipairs(lits) do if v == M.PTR then ptr = true end end
          for _, v in ipairs(hws) do if v == M.SUB then sub = true end end
          hit = ptr and sub
        end
        if hit then stairs[at] = true; n = n + 1 end
      end
    end
  end
  ok = ok and n > 0
  if check then check(ok, "hook100: the hookshot's stair-tile turn (+0x1713) and its handlers") end
  if not ok then return {} end
  return { stairs = stairs, n = n }
end

local function tabs(game) local t = game and game.data and game.data.t and game.data.t.hook100 return t and t.stairs and t or nil end
M.tabs = tabs

-- does this indoor attribute turn the hookshot (tiledetect_stair_tile)?
function M.stair(game, at)
  local t = tabs(game)
  return t ~= nil and at ~= nil and t.stairs[at] == true
end

function M.install(G)
  if G.hook100Installed then return end
  G.hook100Installed = true
end

return M
