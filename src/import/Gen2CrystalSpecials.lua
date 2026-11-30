-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- CRYSTAL: the tables two of its specials read, off the player's ROM
-- (round 116; field.gen2CrystalSpecials).  Read through the routines' own
-- code, so a cartridge without them (Gold, Silver, the hacks) contributes
-- nothing.  The runtime is src/script/Gen2Specials.lua.
--
--   dratini  GiveDratini: `ld a, [wScriptVar] / cp n / ret nc` (how many
--            movesets), `ld a, [hl] / cp species / jr z` (the species it
--            looks for, from the last party slot back), and `ld hl,
--            Movesets / ld bc, stride / call AddNTimes` -- each set a list of
--            move ids ended by 0
--   tutor    MoveTutor.GetMoveTutorMove: `ld a, [wScriptVar]` then `cp n /
--            jr z, .x` pairs, each .x `ld a, move / ret`, and the fall-
--            through `ld a, move / ret`
--   buena    Buena_PrizeMenu.Prizes (db count, then the menu's selection ids
--            to $FF) and Buena_GetPrize (`dec a / ld hl, BuenaPrizeItems /
--            ld b, 0 / ld c, a / add hl, bc / add hl, bc`): per row the
--            item id and its cost in points
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end

local function moveKey(x, id)
  local byIndex = x:gen2MoveIdsByIndex() or {}
  return byIndex[id]
end

local function dratini(x)
  local s = x:symbol("GiveDratini")
  local add = x:symbol("AddNTimes")
  if not (s and add) then return nil end
  local count, species, tbl, stride
  for a = s.address, s.address + 0x40 do
    local op = byte(x, s.bank, a)
    if op == 0xFE and not count then
      count = byte(x, s.bank, a + 1)
    elseif op == 0x7E and byte(x, s.bank, a + 1) == 0xFE and byte(x, s.bank, a + 3) == 0x28 and not species then
      species = byte(x, s.bank, a + 2)
    elseif op == 0x21 and byte(x, s.bank, a + 3) == 0x01 and byte(x, s.bank, a + 6) == 0xCD
       and word(x, s.bank, a + 7) == add.address then
      tbl, stride = word(x, s.bank, a + 1), word(x, s.bank, a + 4)
      break
    end
  end
  if not (count and species and tbl and stride and count >= 1 and count <= 8 and stride >= 2 and stride <= 8) then
    return nil
  end
  local sets = {}
  for v = 0, count - 1 do
    local set = {}
    for i = 0, stride - 1 do
      local id = byte(x, s.bank, tbl + v * stride + i)
      if not id or id == 0 then break end
      set[#set + 1] = moveKey(x, id) or string.format("MOVE_%03d", id)
    end
    sets[v] = set
  end
  return { species = species, sets = sets }
end

local function tutor(x)
  local s = x:symbol("MoveTutor.GetMoveTutorMove")
  if not s then return nil end
  local a = s.address
  if byte(x, s.bank, a) ~= 0xFA then return nil end
  a = a + 3
  local moves = {}
  for _ = 1, 8 do
    if byte(x, s.bank, a) == 0xFE and byte(x, s.bank, a + 2) == 0x28 then
      local v, e = byte(x, s.bank, a + 1), byte(x, s.bank, a + 3)
      local t = a + 4 + (e >= 128 and e - 256 or e)
      if byte(x, s.bank, t) ~= 0x3E or byte(x, s.bank, t + 2) ~= 0xC9 then return nil end
      moves[v] = moveKey(x, byte(x, s.bank, t + 1))
      a = a + 4
    else
      break
    end
  end
  if byte(x, s.bank, a) ~= 0x3E or byte(x, s.bank, a + 2) ~= 0xC9 or not next(moves) then return nil end
  return { moves = moves, default = moveKey(x, byte(x, s.bank, a + 1)) }
end

local function buena(x)
  local menu = x:symbol("Buena_PrizeMenu.Prizes")
  local get = x:symbol("Buena_GetPrize")
  if not (menu and get) then return nil end
  local g = get.address
  if byte(x, get.bank, g) ~= 0x3D or byte(x, get.bank, g + 1) ~= 0x21 or byte(x, get.bank, g + 4) ~= 0x06
     or byte(x, get.bank, g + 7) ~= 0x09 or byte(x, get.bank, g + 8) ~= 0x09 then
    return nil
  end
  local tbl = word(x, get.bank, g + 2)
  local count = byte(x, menu.bank, menu.address)
  if not (tbl and count and count >= 1 and count <= 16) then return nil end
  local rows = {}
  for i = 1, count do
    local sel = byte(x, menu.bank, menu.address + i)
    if not sel or sel == 0xFF or sel < 1 then break end
    local item = byte(x, get.bank, tbl + (sel - 1) * 2)
    local cost = byte(x, get.bank, tbl + (sel - 1) * 2 + 1)
    if not (item and cost) then return nil end
    rows[#rows + 1] = { item = string.format("ITEM_%03d", item), cost = cost }
  end
  return #rows > 0 and rows or nil
end

function M.read(x)
  local out = {}
  local okB, vb = pcall(buena, x)
  if okB and vb then out.buena = vb end
  local ok, v = pcall(dratini, x)
  if ok and v then out.dratini = v end
  ok, v = pcall(tutor, x)
  if ok and v then out.tutor = v end
  return next(out) and out or nil
end

return M
