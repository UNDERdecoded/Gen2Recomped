-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 120: WHICH WARES EACH SHOP LAYS OUT, FROM THE CARTRIDGE.
--
-- Shop.lua's WARES (shop index -> the three wares) was hand-copied. On the
-- GBA the shopkeeper's prep (0x0810E1AC) finds the room's low byte in the
-- room list (the literal of 0x0810E1EC; `cmp r4, #n` 0x0810E206 its last
-- index) and calls that shop's routine from the table at the literal of
-- 0x0810E1F4. The routines lay the wares out through 0x0810E24C (r1 = the
-- place 0..2, r2 = the ware; it spawns sprite `movs r0, #0xbb` 0x0810E260,
-- the ware kept at +0x1052 / +0x1172, x from the shop.itemX table).
--
-- Each routine is run at import (FrontRun) with 0x0810E24C caught: the wares
-- per place. One routine also tests a save byte (shop 1: 0x020023F1, the
-- literal of 0x0810F130) for another set; the run is repeated with that byte
-- set (`alt`). Compared with the old literal: shops 0 / 5 / 7 / 8 equal;
-- shop 1 (room low byte 0x10) is wares 8 / 9 on the cartridge (the old map
-- had 9 / 13 / 11), with the byte set 8 / 0xF / 0xE. Shops whose routines
-- lay out no ware are kept out; wares the port has no data for (0xE and up:
-- the alternate set and shop 13) are left out of Shop.WARES (OURS: the port
-- has no ShopItem routine for them) and listed in data.t.shop120.unknown.

local bit = require("bit")
local band = bit.band

local M = { NAME = "shop120" }

M.SITES = { rooms = 0x0810E1EC, last = 0x0810E206, tab = 0x0810E1F4, spawn = 0x0810E24C, spawnType = 0x0810E260,
            altLit = 0x0810F130 }

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end

-- one shop routine's wares: { [place + 1] = ware }
function M.run(romStr, fn, preset)
  local FR = require("src.zelda.alttp.FrontRun")
  local S = FR.new(romStr)
  local r = S.r
  for a, v in pairs(preset or {}) do S.ew[a - 0x02000000] = v end
  local got, n = {}, 0
  S.hooks[M.SITES.spawn] = function()
    got[r[1] + 1] = r[2]; n = n + 1
    r[0] = 1
    r[15] = r[14] - r[14] % 2
    return true
  end
  r[13] = 0x03007E00
  local ok = pcall(S.call, fn, 200000, 0)
  if not ok then return nil end
  return got, n
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local s = rom.data
  local S = M.SITES
  local rooms, tab = lit(rom, S.rooms), lit(rom, S.tab)
  local last = rom:u16(off(S.last))
  local alt = lit(rom, 0x0810F130)
  local ok = rooms and tab and band(last, 0xFF00) == 0x2C00 and rom:u16(off(S.spawnType)) == 0x2000 + require("src.zelda.alttp.Shop").TYPE
             and alt and alt >= 0x02000000 and alt < 0x02040000
  local t = { wares = {}, alt = {}, rooms = {}, unknown = {}, altByte = alt }
  if ok then
    local nShops = band(last, 0xFF) + 1
    for i = 0, nShops - 1 do
      t.rooms[i] = rom:u8(off(rooms) + i)
      local fn = rom:u32(off(tab) + i * 4)
      local w, n = M.run(s, fn, { [alt] = 0 })
      local w2 = M.run(s, fn, { [alt] = 1 })
      if not (w and w2) then ok = false break end
      if n > 0 then t.wares[i] = w end
      local same = true
      for k = 1, 3 do if (w2[k] or -1) ~= (w[k] or -1) then same = false end end
      if not same then t.alt[i] = w2 end
    end
  end
  local n = 0
  for _ in pairs(t.wares) do n = n + 1 end
  ok = ok and n >= 3
  if not ok then check(false, "shop120: the shops' wares (the shopkeeper's prep routines)") return {} end
  check(true, "shop120: the shops' wares (the shopkeeper's prep routines)")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game) return game.data and game.data.t and game.data.t.shop120 end
M.T = T

-- Shop.WARES filled in place: only the wares the port's Shop.ITEMS knows
function M.bind(game)
  local t = T(game)
  if not (t and t.wares) or M.bound == t then return t end
  M.bound = t
  local Shop = require("src.zelda.alttp.Shop")
  local W = Shop.WARES
  for k in pairs(W) do W[k] = nil end
  for i, w in pairs(t.wares) do
    local list, all = {}, true
    for k = 1, 3 do
      if w[k] then
        if Shop.ITEMS[w[k]] then list[#list + 1] = w[k] else all = false end
      end
    end
    if #list > 0 then W[i] = list end
    if not all then t.unknown[i] = true end
  end
  return t
end

function M.install(G)
  if G.shop120Installed then return end
  G.shop120Installed = true
  local upd0 = G.update
  if upd0 then
    function G:update(dt, ...)
      if T(self) and M.bound ~= T(self) then M.bind(self) end
      return upd0(self, dt, ...)
    end
  end
end

return M
