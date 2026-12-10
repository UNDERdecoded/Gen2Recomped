-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 126, read off the player's ROM for field.gen2RomTables
-- (registered into src/import/Gen2RomTables.lua's `readers`).  Each reader
-- checks the routine's instruction shape first; a cartridge laid out another
-- way contributes nothing and the runtime keeps its previous value.
--
--   happy126    the happiness a new POKéMON starts with:
--                 GeneratePartyMonStats (GSC) / TryAddMonToParty (Polished,
--               Prism): right after FillPP's `pop de / pop hl / inc de x4`,
--               either `ld a, n / ld [de], a` (one value for every new mon)
--               or Polished's three-way pick `ld a, [wMonType] / and m /
--               ld a, n / jr z / ld a, [wBattleMode] / dec a / ld a, n2 /
--               jr z / ld a, n3` -- the player's and a wild battle's mons
--               get n / n2, a trainer's party n3;
--                 HatchEggs: the `ld [hl], n` a hatching egg's happiness
--               byte (its hatch counter until then) is set to;
--                 AddTempmonToParty (the link trade's receive, LinkTrade's
--               predef): the `ld [hl], n` a traded-in mon's happiness is
--               reset to, after `ld bc, PARTYMON_STRUCT_LENGTH / AddNTimes`.
--   gluttony126 Polished Crystal's QuarterPinchOrGluttony: `call
--               GetQuarterMaxHP / call GetTrueUserAbility / cp n / call z,
--               GetHalfMaxHP` -- the ability index that moves a pinch berry's
--               wait from a quarter of the max HP to the fraction the `call z`
--               names.
-- Nothing here holds cartridge data.
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end
local function sym(x, name)
  local ok, v = pcall(x.symbol, x, name)
  return ok and v or nil
end
local ANY = false
local function code(x, bank, a, want)
  for i, v in ipairs(want) do
    if v ~= false and byte(x, bank, a + i - 1) ~= v then return false end
  end
  return true
end
local function find(x, bank, from, span, want)
  for i = 0, span - 1 do
    if code(x, bank, from + i, want) then return from + i end
  end
  return nil
end
local function nameAt(x, bank, a)
  local best
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and tonumber(loc[2]) == a
       and (tonumber(loc[1]) == bank or (a < 0x4000 and tonumber(loc[1]) == 0)) then
      if not best or #name < #best then best = name end
    end
  end
  return best
end
local function addrOf(x, name)
  local s = sym(x, name)
  return s and s.address or nil
end

-- ------------------------------------------------------------- happy126
local function happy126(x)
  local out = {}
  for _, name in ipairs({ "GeneratePartyMonStats", "TryAddMonToParty" }) do
    local s = sym(x, name)
    local k = s and find(x, s.bank, s.address, 0x300, { 0xD1, 0xE1, 0x13, 0x13, 0x13, 0x13 })
    if k then
      local p = k + 6
      if code(x, s.bank, p, { 0x3E, ANY, 0x12 }) then
        out.base = byte(x, s.bank, p + 1)
        break
      end
      -- Polished: ld a,[wMonType] / and m / ld a,n / jr z,set / ld a,[wBattleMode] /
      -- dec a / ld a,n2 / jr z,set / ld a,n3 / set: ld [de],a
      if code(x, s.bank, p, { 0xFA, ANY, ANY, 0xE6, ANY, 0x3E, ANY, 0x28, 0x0A,
                              0xFA, ANY, ANY, 0x3D, 0x3E, ANY, 0x28, 0x02, 0x3E, ANY, 0x12 }) then
        local monType, battleMode = addrOf(x, "wMonType"), addrOf(x, "wBattleMode")
        if (not monType or word(x, s.bank, p + 1) == monType)
           and (not battleMode or word(x, s.bank, p + 10) == battleMode) then
          out.base = byte(x, s.bank, p + 6)
          out.wild = byte(x, s.bank, p + 14)
          out.trainer = byte(x, s.bank, p + 18)
          out.monTypeMask = byte(x, s.bank, p + 4)
        end
        break
      end
    end
  end
  if not out.base then return nil end
  -- HatchEggs: `jp nz|jp z, .next / ld [hl], n`
  local h = sym(x, "HatchEggs")
  if h then
    for i = 0, 0x40 do
      local a = h.address + i
      local op = byte(x, h.bank, a)
      if (op == 0xC2 or op == 0xCA) and byte(x, h.bank, a + 3) == 0x36 then
        out.hatch = byte(x, h.bank, a + 4)
        break
      end
    end
  end
  -- AddTempmonToParty: `ld bc, $30 / (call AddNTimes | rst AddNTimes) / ld [hl], n`
  local t = sym(x, "AddTempmonToParty") or sym(x, "AddTempMonToParty")
  if t then
    for i = 0, 0x100 do
      local a = t.address + i
      if code(x, t.bank, a, { 0x01, 0x30, 0x00 }) then
        local j = a + 3
        local op = byte(x, t.bank, j)
        if op == 0xCD then j = j + 3 elseif op == 0xDF then j = j + 1 else j = nil end
        if j and byte(x, t.bank, j) == 0x36 then out.traded = byte(x, t.bank, j + 1) end
      end
    end
  end
  return out
end

-- ----------------------------------------------------------- gluttony126
local FRACTION = { GetHalfMaxHP = 2, GetQuarterMaxHP = 4, GetThirdMaxHP = 3 }
local function gluttony126(x)
  local s = sym(x, "QuarterPinchOrGluttony")
  if not s then return nil end
  local b = s.bank
  -- call <fraction> / call <ability> / cp n / call z, <fraction>
  if not code(x, b, s.address, { 0xCD, ANY, ANY, 0xCD, ANY, ANY, 0xFE, ANY, 0xCC, ANY, ANY }) then return nil end
  local first = FRACTION[nameAt(x, b, word(x, b, s.address + 1)) or ""]
  local abil = nameAt(x, b, word(x, b, s.address + 4)) or ""
  local swap = FRACTION[nameAt(x, b, word(x, b, s.address + 9)) or ""]
  if not (first and swap and abil:find("Ability")) then return nil end
  return { ability = byte(x, b, s.address + 7), pinch = first, divisor = swap }
end

function M.register(T)
  T.readers.happy126 = happy126
  T.readers.gluttony126 = gluttony126
end

M._happy126, M._gluttony126 = happy126, gluttony126

return M
