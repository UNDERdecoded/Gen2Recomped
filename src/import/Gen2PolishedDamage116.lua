-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL: what the damage-hook abilities added in round 116 ask of
-- the move (field.polished.battle116).  Read off the player's ROM; only ever
-- runs for version 'polishedcrystal' (Gen2PolishedObjects.extenders).  Every
-- table is found through the code that reads it and checked against that
-- code's bytes; a build laid out differently contributes nothing for it.
--
--   contact     _CheckContactMove: the held-effect ids of the two items that
--               change it (`cp n` after the item predef), the category
--               column's offset (`ld hl, Moves + n / call GetMoveProperty`),
--               AbnormalContactMoves and PunchingMoves ($FF-terminated move
--               ids, as move keys).  A move makes contact when its category
--               byte equals 1 for an abnormal move and 0 otherwise.
--   sheerForce  CheckSheerForceNegation: the move keys whose move script
--               (GetMoveScript: the effect's dw in MoveEffectsPointers, in
--               the bank GetFarWord is handed) holds either battle command
--               it looks for, walked exactly as HasBattleCommand walks it
--               (stop at $FE and up, commands in its operand range skip one
--               byte)
--   effects     every move key's effect byte (Reckless compares it)
--   moldBreaker _GetOpponentAbilityAfterMoldBreaker: the user ability id it
--               compares, and MoldBreakerSuppressedAbilities
--   pinch       TypeDependentAbility's multiplier (the pinch abilities')
--   normalType  AteAbilities retypes only a type-0 move (`ld a, [hl] / and
--               a / ret nz`): that type's name
local M = {}

local function b(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function w(x, bank, a)
  local lo, hi = b(x, bank, a), b(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end

local function byteList(x, sym, max)
  if not sym then return nil end
  local out = {}
  for i = 0, (max or 255) - 1 do
    local v = b(x, sym.bank, sym.address + i)
    if v == nil then return nil end
    if v == 0xFF then return out end
    out[#out + 1] = v
  end
  return nil
end

local function keysOf(x, ids)
  if not ids then return nil end
  local byIndex = x:gen2MoveIdsByIndex() or {}
  local out = {}
  for _, id in ipairs(ids) do
    local k = byIndex[id]
    if k then out[#out + 1] = k end
  end
  return out
end

local function contact(x)
  local s = x:symbol("_CheckContactMove")
  local abnormal = x:symbol("AbnormalContactMoves")
  local prop = x:symbol("GetMoveProperty")
  local moves = x:symbol("Moves")
  local punching = x:symbol("PunchingMoves")
  if not (s and abnormal and prop and moves) then return nil end
  local out = { abnormal = keysOf(x, byteList(x, abnormal, 64)) }
  if not out.abnormal then return nil end
  -- the two item `cp n`s at the head (protective pads, then the glove)
  local cps = {}
  for a = s.address, s.address + 0x30 do
    local op = b(x, s.bank, a)
    if op == 0xFE and #cps < 2 then cps[#cps + 1] = { at = a, v = b(x, s.bank, a + 1) } end
    if op == 0x21 and w(x, s.bank, a + 1) == abnormal.address then break end
  end
  -- ld hl, Moves + n / call GetMoveProperty: the category column
  for a = s.address, s.address + 0x30 do
    if b(x, s.bank, a) == 0x21 and b(x, s.bank, a + 3) == 0xCD and w(x, s.bank, a + 4) == prop.address then
      out.categoryAt = w(x, s.bank, a + 1) - moves.address
      break
    end
  end
  if not (out.categoryAt and out.categoryAt >= 0 and out.categoryAt < 16) then return nil end
  if #cps == 2 then out.pads, out.glove = cps[1].v, cps[2].v end
  out.punching = keysOf(x, byteList(x, punching, 64))
  return out
end

local function sheerForce(x, effects)
  local chk = x:symbol("CheckSheerForceNegation")
  local has = x:symbol("HasBattleCommand")
  local gms = x:symbol("GetMoveScript")
  local gfw = x:symbol("GetFarWord")
  if not (chk and has and gms and gfw) then return nil end
  -- CheckSheerForceNegation: call GetTrueUserAbility / cp id / ret nz /
  -- ld b, c1 / call HasBattleCommand / ret z / ld b, c2 / (falls in)
  if b(x, chk.bank, chk.address) ~= 0xCD or b(x, chk.bank, chk.address + 3) ~= 0xFE
     or b(x, chk.bank, chk.address + 6) ~= 0x06 or b(x, chk.bank, chk.address + 8) ~= 0xCD
     or w(x, chk.bank, chk.address + 9) ~= has.address or b(x, chk.bank, chk.address + 12) ~= 0x06 then
    return nil
  end
  local ability = b(x, chk.bank, chk.address + 4)
  local c1, c2 = b(x, chk.bank, chk.address + 7), b(x, chk.bank, chk.address + 13)
  -- GetMoveScript: ld a, n / call GetBattleVar / ld c, a / ld b, 0 /
  -- ld hl, table / add hl, bc / add hl, bc / ld a, bank / jp GetFarWord
  local g = gms.address
  if b(x, gms.bank, g + 8) ~= 0x21 or b(x, gms.bank, g + 11) ~= 0x09 or b(x, gms.bank, g + 12) ~= 0x09
     or b(x, gms.bank, g + 13) ~= 0x3E or b(x, gms.bank, g + 15) ~= 0xC3 or w(x, gms.bank, g + 16) ~= gfw.address then
    return nil
  end
  local tbl, tbank = w(x, gms.bank, g + 9), b(x, gms.bank, g + 14)
  -- HasBattleCommand.loop: ... cp stop / jr nc / cp b / jr z / cp lo / jr c /
  -- cp hi / jr nc / inc hl -- the constants by their `cp`s, in order
  local cps = {}
  for a = has.address, has.address + 0x20 do
    if b(x, has.bank, a) == 0xFE then cps[#cps + 1] = b(x, has.bank, a + 1) end
    if #cps == 3 then break end
  end
  if #cps ~= 3 then return nil end
  local stop, lo, hi = cps[1], cps[2], cps[3]
  local byIndex = x:gen2MoveIdsByIndex() or {}
  local out = {}
  for index, key in pairs(byIndex) do
    local effect = effects[key]
    local script = effect and w(x, tbank, tbl + effect * 2)
    if script and script >= 0x4000 and script < 0x8000 then
      local at = script
      for _ = 1, 128 do
        local c = b(x, tbank, at)
        if c == nil or c >= stop then break end
        if c == c1 or c == c2 then out[#out + 1] = key break end
        if c >= lo and c < hi then at = at + 1 end
        at = at + 1
      end
    end
  end
  table.sort(out)
  return { ability = ability, moves = out }
end

local function effectsOf(x)
  local sym = x:symbol("Moves")
  if not sym then return nil end
  local stride = x:layout("moveEntryBytes", 7)
  local out = {}
  for index, key in pairs(x:gen2MoveIdsByIndex() or {}) do
    local v = b(x, sym.bank, sym.address + (index - 1) * stride + 1)
    if v then out[key] = v end
  end
  return next(out) and out or nil
end

local function moldBreaker(x)
  local s = x:symbol("_GetOpponentAbilityAfterMoldBreaker")
  local list = x:symbol("MoldBreakerSuppressedAbilities")
  if not (s and list) then return nil end
  local id
  for a = s.address, s.address + 16 do
    if b(x, s.bank, a) == 0xFE then id = b(x, s.bank, a + 1) break end
  end
  local ids = byteList(x, list, 128)
  if not (id and ids) then return nil end
  return { id = id, suppressed = ids }
end

-- TypeDependentAbility (where PinchAbility's `jr z` lands): `ld a, n / jp
-- MultiplyAndDivide` -- the pinch abilities' multiplier
local function pinchMod(x)
  local s = x:symbol("TypeDependentAbility")
  local mad = x:symbol("MultiplyAndDivide")
  if not (s and mad) then return nil end
  for a = s.address, s.address + 16 do
    if b(x, s.bank, a) == 0x3E and b(x, s.bank, a + 2) == 0xC3 and w(x, s.bank, a + 3) == mad.address then
      return { mod = b(x, s.bank, a + 1) }
    end
  end
  return nil
end

function M.extend(x)
  local out = {}
  local okP, pm = pcall(pinchMod, x)
  if okP and pm then out.pinch = pm end
  local ok, eff = pcall(effectsOf, x)
  if ok and eff then out.effects = eff end
  local v
  ok, v = pcall(contact, x)
  if ok and v then out.contact = v end
  if out.effects then
    ok, v = pcall(sheerForce, x, out.effects)
    if ok and v then out.sheerForce = v end
  end
  ok, v = pcall(moldBreaker, x)
  if ok and v then out.moldBreaker = v end
  ok, v = pcall(function() return x:gen2TypeName(0) end)
  if ok and type(v) == "string" then out.normalType = v end
  return next(out) and out or nil
end

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    return "battle116", M.extend(x)
  end
end

return M
