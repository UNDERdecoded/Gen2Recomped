-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 119: the park minigame's last three rules and Prism's own
-- TryEnemyFlee, read off the player's ROM for src/battle/Gen2Prism119.lua and
-- src/ui/Gen2ParkTimer119.lua (field.prismParity.park119 / flee119).
-- Nothing here holds cartridge data; a build laid out another way gives nil
-- and the runtime keeps its round 118 behaviour.
--
--   park119.flag    the "park game running" bit InitializeParkMinigame sets
--                   (`ld hl, n / set b, [hl]`) -- the bit the three rules ask
--   park119.catch   CalculateModifiedCatchRate's tail: `ld a, [flag] / bit b,
--                   a / ret z` falling into ParkMinigameMultiplier, which adds
--                   half of hProduct back onto it (srl / rra x3, then add /
--                   adc x4): every ball but the Master Ball (which never
--                   reaches the routine) at x 3/2
--   park119.timer   the START menu's park box: the routine its `bit b, [hl] /
--                   call nz` reaches -- CalculateRemainingParkMinigameTime,
--                   then `ld de, <tile>` for the stopwatch value (the format
--                   _PrintFormattedStopwatchValue prints), then `ld hl,
--                   <label> / ld de, <tile> / ld bc, <n> / rst CopyBytes`; the
--                   box it clears first (`ld hl, <tile> / ld bc, <h, w> / call
--                   ClearBox`)
--   flee119         TryEnemyFlee: its `ld a, [flag] / bit b, a / jr nz,
--                   .park` arm (`ld a, [<last ball's shakes - 1>] / sub cut /
--                   ret nc`, then (high * 256 + catch rate) x (that byte -
--                   cut) against two Random bytes) and the species list it
--                   falls back to (`ld hl, <list> / ld e, 2 / call
--                   IsInArray`, rows of species, percent, to $FF)
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end
local function bitOf(op) -- CB 46+8n (bit n,[hl]) / CB 47+8n (bit n,a)
  return op and math.floor((op - 0x40) / 8) % 8 or nil
end

-- the flag InitializeParkMinigame raises
local function parkFlag(x)
  local s = x:symbol("InitializeParkMinigame")
  if not s then return nil end
  for i = 0, 8 do
    if byte(x, s.bank, s.address + i) == 0x21 and byte(x, s.bank, s.address + i + 3) == 0xCB then
      local op = byte(x, s.bank, s.address + i + 4)
      if op and op >= 0xC6 and (op - 0xC6) % 8 == 0 then
        return { address = word(x, s.bank, s.address + i + 1), bit = (op - 0xC6) / 8 }
      end
    end
  end
  return nil
end

local function catch(x, flag)
  local mult = x:symbol("ParkMinigameMultiplier")
  if not (mult and flag) then return nil end
  local b, a = mult.bank, mult.address
  if not (byte(x, b, a - 6) == 0xFA and word(x, b, a - 5) == flag.address and byte(x, b, a - 3) == 0xCB
          and bitOf(byte(x, b, a - 2)) == flag.bit and byte(x, b, a - 1) == 0xC8) then
    return nil
  end
  -- the multiplier: `ld hl, hProduct / ld a, [hl+] / srl a` then three `rra`
  -- (the 4-byte value halved), then `add` and three `adc` back into it
  local srl, rra, add, adc = 0, 0, 0, 0
  for i = 0, 40 do
    local op = byte(x, b, a + i)
    if op == 0xC9 then break end
    if op == 0xCB and byte(x, b, a + i + 1) == 0x3F then srl = srl + 1 end
    if op == 0x1F then rra = rra + 1 end
    if op == 0x83 then add = add + 1 end
    if op == 0x88 or op == 0x89 or op == 0x8A then adc = adc + 1 end
  end
  if srl == 1 and rra >= 3 and add == 1 and adc == 3 then return { num = 3, den = 2 } end
  return nil
end

local function tilemapBase(x)
  local ctm = x:symbol("ClearTileMapNoDelay") or x:symbol("ClearTilemap")
  if ctm and byte(x, ctm.bank, ctm.address) == 0x21 then return word(x, ctm.bank, ctm.address + 1) end
  return nil
end

local function timer(x, flag)
  local calc, sm = x:symbol("CalculateRemainingParkMinigameTime"), x:symbol("StartMenu")
  local base = tilemapBase(x)
  if not (calc and sm and base and flag) then return nil end
  local function tile(v)
    local at = v and v - base
    if not at or at < 0 or at >= 360 then return nil end
    return { at % 20, math.floor(at / 20) }
  end
  -- the farcall (Prism's `rst $08`: bank, address) in the START menu's bank
  local lo, hi = calc.address % 256, math.floor(calc.address / 256)
  for a = 0x4000, 0x7FF0 do
    if byte(x, sm.bank, a) == 0xCF and byte(x, sm.bank, a + 1) == calc.bank
       and byte(x, sm.bank, a + 2) == lo and byte(x, sm.bank, a + 3) == hi then
      local p = a + 4
      if byte(x, sm.bank, p) ~= 0x11 then return nil end
      local out = { time = tile(word(x, sm.bank, p + 1)) }
      -- `ld hl, <label> / ld de, <tile> / ld bc, <n> / rst $30`
      for q = p + 3, p + 20 do
        if byte(x, sm.bank, q) == 0x21 and byte(x, sm.bank, q + 3) == 0x11 and byte(x, sm.bank, q + 6) == 0x01
           and byte(x, sm.bank, q + 9) == 0xF7 then
          local src, n = word(x, sm.bank, q + 1), byte(x, sm.bank, q + 7)
          out.labelAt = tile(word(x, sm.bank, q + 4))
          local bytes = {}
          for i = 0, (n or 0) - 1 do bytes[#bytes + 1] = byte(x, sm.bank, src + i) end
          local ok, s = pcall(x.gen2GlyphBytes, x, bytes, x:readSourceTable("charmap"))
          out.label = ok and type(s) == "string" and s ~= "" and s or nil
          break
        end
      end
      -- the box cleared under the flag: `ld hl, flag / bit b, [hl] / ret z /
      -- ld hl, <tile> / ld bc, <h w> / call ClearBox`
      local cb = x:symbol("ClearBox")
      for q = 0x4000, 0x7FF0 do
        if cb and byte(x, sm.bank, q) == 0x21 and word(x, sm.bank, q + 1) == flag.address
           and byte(x, sm.bank, q + 3) == 0xCB and bitOf(byte(x, sm.bank, q + 4)) == flag.bit
           and byte(x, sm.bank, q + 5) == 0xC8 and byte(x, sm.bank, q + 6) == 0x21
           and byte(x, sm.bank, q + 9) == 0x01 and byte(x, sm.bank, q + 12) == 0xCD
           and word(x, sm.bank, q + 13) == cb.address then
          local t = tile(word(x, sm.bank, q + 7))
          if t then out.clear = { t[1], t[2], byte(x, sm.bank, q + 10), byte(x, sm.bank, q + 11) } end
          break
        end
      end
      if out.time and out.label and out.labelAt then return out end
      return nil
    end
  end
  return nil
end

local function flee(x)
  local s = x:symbol("TryEnemyFlee")
  if not s then return nil end
  local b, a = s.bank, s.address
  for i = 0, 64 do
    if byte(x, b, a + i) == 0xFA and byte(x, b, a + i + 3) == 0xCB and byte(x, b, a + i + 5) == 0x20 then
      local out = { flag = { address = word(x, b, a + i + 1), bit = bitOf(byte(x, b, a + i + 4)) } }
      local r = byte(x, b, a + i + 6)
      local t = a + i + 7 + (r >= 128 and r - 256 or r)
      if byte(x, b, t) == 0xFA and byte(x, b, t + 3) == 0xD6 and byte(x, b, t + 5) == 0xD0 then
        local park = { cut = byte(x, b, t + 4) }
        for k = t + 6, t + 16 do
          if byte(x, b, k) == 0x36 then park.high = byte(x, b, k + 1) break end
        end
        if park.high then out.park = park end
      end
      -- the species list: `ld hl, <list> / ld e, 2 / call IsInArray`
      for j = i + 7, i + 30 do
        if byte(x, b, a + j) == 0x21 and byte(x, b, a + j + 3) == 0x1E and byte(x, b, a + j + 4) == 0x02 then
          local list, at = {}, word(x, b, a + j + 1)
          for k = 0, 31 do
            local sp = byte(x, b, at + k * 2)
            if not sp or sp == 0xFF then break end
            list[string.format("SPECIES_%03d", sp)] = byte(x, b, at + k * 2 + 1)
          end
          out.list = list
          break
        end
      end
      return (out.park or out.list) and out or nil
    end
  end
  return nil
end

function M.register(P)
  P.extenders[#P.extenders + 1] = function(x)
    local ok, v = pcall(function()
      local flag = parkFlag(x)
      if not flag then return nil end
      local out = { flag = flag, catch = catch(x, flag), timer = timer(x, flag) }
      return (out.catch or out.timer) and out or nil
    end)
    if ok and v then return "park119", v end
  end
  P.extenders[#P.extenders + 1] = function(x)
    local ok, v = pcall(flee, x)
    if ok and v then return "flee119", v end
  end
end

return M
