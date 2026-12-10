-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 120: WHAT A PICKED-UP ABSORBABLE GIVES, FROM THE CARTRIDGE.
--
-- Drops.lua's absorb had the amounts as literals (a heart, the rupees, the
-- bombs, small / full magic, the arrows, a fairy). On the GBA the absorption
-- (0x080CF420..) plays the type's sound (the table at the literal of
-- 0x080CF452) and calls the type's routine from the table at the literal of
-- 0x080CF45E, indexed by type + 0x28 (`adds r4, #0x28` 0x080CF44C: type -
-- 0xD8). The routines write the HUD fillers (hearts 0x02002352, magic
-- 0x02002353, bombs 0x02002355, arrows 0x02002356 -- refilled one a frame
-- by Hud_RefillLogic) or call AddRupees (0x080AA83C, r0 = the amount).
--
-- Here each routine of the absorbables 0xD8..0xE3 is run at import (FrontRun)
-- with the fillers at 0 (and the magic filler once at 1: added or set), the
-- sprite's own amount byte (+0x1082, read by the 5-arrow routine) at 0 and
-- the calls out (AddRupees caught, the fairy's sound / ancilla skipped);
-- what lands in the fillers / AddRupees is the amount. Drops' absorb reads
-- them (data.t.absorb120, bound into Drops.AMOUNT in place).

local bit = require("bit")
local band = bit.band

local M = { NAME = "absorb120" }

M.SITES = { idx = 0x080CF44C, tab = 0x080CF45E, sndTab = 0x080CF452 }
M.FILL = { hearts = 0x02002352, magic = 0x02002353, bombs = 0x02002355, arrows = 0x02002356 }
M.ADD_RUPEES = 0x080AA83C
M.SKIP = { 0x080CF0AC, 0x080BEA28, 0x080A1588 }   -- the fairy's sound / ancilla, the key's sound
M.TYPE_VAR, M.AMOUNT_VAR = 0x03002230 + 0xFF2, 0x03002230 + 0x1082
M.FIRST, M.COUNT = 0xD8, 12

local function off(a) return a - 0x08000000 end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end

-- one routine run: { hearts, magic, bombs, arrows, rupees } (the non-zero ones)
function M.run(romStr, fn, typ, magic0)
  local FR = require("src.zelda.alttp.FrontRun")
  local S = FR.new(romStr)
  local r = S.r
  local function ret() r[15] = r[14] - r[14] % 2; return true end
  for _, a in ipairs(M.SKIP) do S.hooks[a] = ret end
  local out = {}
  S.hooks[M.ADD_RUPEES] = function() out.rupees = (out.rupees or 0) + r[0]; return ret() end
  S.iw[M.TYPE_VAR - 0x03000000] = typ
  S.iw[M.AMOUNT_VAR - 0x03000000] = 0
  S.ew[M.FILL.magic - 0x02000000] = magic0 or 0
  r[13] = 0x03007E00
  local ok = pcall(S.call, fn, 20000, 0)
  if not ok then return nil end
  for k, a in pairs(M.FILL) do
    local v = S.ew[a - 0x02000000]
    if k == "magic" then v = v - (magic0 or 0); if v == 0 then v = nil end
    elseif v == 0 then v = nil end
    out[k] = v
  end
  return out
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local s = rom.data
  local add = rom:u16(off(M.SITES.idx))
  local tab = lit(rom, M.SITES.tab)
  local snd = lit(rom, M.SITES.sndTab)
  local ok = add == 0x3428 and tab and snd and band(0x100 - 0x28, 0xFF) == M.FIRST
  local t = {}
  if ok then
    for i = 0, M.COUNT - 1 do
      local fn = rom:u32(off(tab) + i * 4)
      local typ = M.FIRST + i
      local a = M.run(s, fn, typ, 0)
      local b = M.run(s, fn, typ, 1)
      if not (a and b) then ok = false break end
      local e = {}
      for k, v in pairs(a) do e[k] = v end
      -- magic: the filler added to (+n) or set (the value; then 1 -> v - 1)
      if a.magic then
        if b.magic == a.magic then e.magicAdd = a.magic else e.magicSet = a.magic end
        e.magic = nil
      end
      t[typ] = e
    end
  end
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  ok = ok and n == M.COUNT and t[0xD9] and t[0xD9].rupees and t[0xDC] and t[0xDC].bombs and t[0xE1] and t[0xE1].arrows
  if not ok then check(false, "absorb120: the absorbables' routines") return {} end
  check(true, "absorb120: the absorbables' routines")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game) return game.data and game.data.t and game.data.t.absorb120 end
M.T = T

function M.bind(game)
  local t = T(game)
  if not t or M.bound == t then return t end
  M.bound = t
  local D = require("src.zelda.alttp.Drops")
  local A = D.AMOUNT
  for k in pairs(A) do A[k] = nil end
  for k, v in pairs(t) do
    A[k] = v
    local kind = D.ABSORB[k]
    if kind then A[kind] = v end
  end
  return t
end

function M.install(G)
  if G.absorb120Installed then return end
  G.absorb120Installed = true
  local upd0 = G.update
  if upd0 then
    function G:update(dt, ...)
      if M.bound ~= T(self) and T(self) then M.bind(self) end
      return upd0(self, dt, ...)
    end
  end
end

return M
