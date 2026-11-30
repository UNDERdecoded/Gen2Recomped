-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL: WHAT THE DAMAGE'S ONE MULTIPLY ASKS OF ABILITIES AND
-- ITEMS (round 113, field.polished.battle113).  Read off the player's ROM;
-- only ever runs for version 'polishedcrystal' (Gen2PolishedObjects.extenders).
--
--   abilities   GetAbility (00:$31d5): with the wInitialOptions bit `option`
--               clear every mon has none; otherwise BaseData + index * entry
--               + offset holds three ability ids (index = GetSpeciesAndForm-
--               Index: species - 1, or the variant form's own row), and the
--               personality byte's `mask` bits pick one -- `first` the first,
--               `second` the second, anything else the third (hidden)
--   species     those three ids per species ("SPECIES_xxx") and per variant
--               form ("SPECIES_xxx_Fn")
--   adaptability  BattleCommand_stab.stab: `call GetTrueUserAbility / cp id`
--               -- the STAB step doubles the matchup instead of adding half
--   expertBelt  `call GetUserItem / ld a, b / cp effect / jr nz / ld a,
--               [wTypeModifier] / cp T / ld a, $MD / call nc,
--               MultiplyAndDivide` -- a chart matchup of T and up (super
--               effective) multiplies the product by M / D
local M = {}

local function byteAt(x, bank, address)
  local ok, b = pcall(function() return x.rom:byte(bank, address) end)
  return ok and b or nil
end

local function wordAt(x, bank, address)
  local lo, hi = byteAt(x, bank, address), byteAt(x, bank, address + 1)
  return lo and hi and lo + hi * 256 or nil
end

local function codeIs(x, bank, address, want)
  for i, w in ipairs(want) do
    local b = byteAt(x, bank, address + i - 1)
    if b == nil or (w ~= false and b ~= w) then return false end
  end
  return true
end

local function abilities(x)
  local f = x:symbol("GetAbility.Function")
  local base = x:symbol("BaseData")
  local opts = x:symbol("wInitialOptions")
  if not (f and base and opts) then return nil end
  -- ld a, [wInitialOptions] / and MASK / jr z, .got_ability / inc hl /
  -- ld a, [hl-] / and $3f / ld b, a / push hl / push bc / push hl /
  -- call GetSpeciesAndFormIndex / ld a, ENTRY / ld hl, BaseData + OFF / rst $18 /
  -- pop bc / ld a, [bc] / and PMASK / cp FIRST / jr z / inc hl / cp SECOND
  if not codeIs(x, f.bank, f.address, { 0xFA, opts.address % 256, math.floor(opts.address / 256), 0xE6, false,
       0x28, false, 0x23, 0x3A, 0xE6, false, 0x47, 0xE5, 0xC5, 0xE5, 0xCD, false, false,
       0x3E, false, 0x21, false, false, 0xDF, 0xC1, 0x0A, 0xE6, false, 0xFE, false, 0x28, false,
       0x23, 0xFE, false }) then
    return nil
  end
  local entry = byteAt(x, f.bank, f.address + 19)
  local first = wordAt(x, f.bank, f.address + 21)
  if entry ~= x:layout("baseDataEntry", 32) then return nil end
  local offset = first - base.address
  if offset < 0 or offset + 3 > entry then return nil end
  local out = {
    option = byteAt(x, f.bank, f.address + 4),
    mask = byteAt(x, f.bank, f.address + 27),
    first = byteAt(x, f.bank, f.address + 29),
    second = byteAt(x, f.bank, f.address + 34),
    species = {},
  }
  local function three(index)
    local at = base.address + index * entry + offset
    return { byteAt(x, base.bank, at), byteAt(x, base.bank, at + 1), byteAt(x, base.bank, at + 2) }
  end
  local order = x:constants().speciesOrder or {}
  for i, id in ipairs(order) do out.species[id] = three(i - 1) end
  local T = require("src.import.Gen2PolishedForms").tables(x)
  if T then
    for _, row in ipairs(T.rows) do
      local id = order[row.species]
      if id and row.form > 0 and row.position >= T.variantAt then
        out.species[id .. "_F" .. row.form] = three(T.first + row.position - T.variantAt)
      end
    end
  end
  return out
end

local function adaptability(x)
  local s, g = x:symbol("BattleCommand_stab.stab"), x:symbol("GetTrueUserAbility")
  if not (s and g) then return nil end
  if codeIs(x, s.bank, s.address, { 0xCD, g.address % 256, math.floor(g.address / 256), 0xFE, false }) then
    return byteAt(x, s.bank, s.address + 4)
  end
  return nil
end

local function expertBelt(x)
  local s = x:symbol("BattleCommand_stab.stab_done")
  local e = x:symbol("BattleCommand_stab.no_expert_belt")
  local tm = x:symbol("wTypeModifier")
  if not (s and e and tm and e.bank == s.bank and e.address > s.address) then return nil end
  for at = s.address, e.address - 1 do
    if codeIs(x, s.bank, at, { 0x78, 0xFE, false, 0x20, false, 0xFA, tm.address % 256, math.floor(tm.address / 256),
                               0xFE, false, 0x3E, false, 0xD4 }) then
      local md = byteAt(x, s.bank, at + 11)
      return { effect = byteAt(x, s.bank, at + 2), threshold = byteAt(x, s.bank, at + 9),
               mul = math.floor(md / 16), div = md % 16 }
    end
  end
  return nil
end

-- ---------------------------------------------------------------------------
-- round 115: the abilities' NAMES and the damage hooks' parameters
--
--   names    AbilityNames: a dw per ability id (0 = none), each at a string
--            in the same bank -- the runtime keys its ability rules by these
--            (src/battle/Gen2PolishedAbilityHooks.lua)
--   damage   ApplyDamageAbilities / _AfterTypeMatchup's four `db id / dw
--            handler` tables ($FF-terminated): per ability id, what its
--            handler's code loads -- `ld a, n` (lda), `ld b, n` (ldb), `cp n`
--            (cp), a move list behind `ld hl` (moves) and the type ids it
--            compares (types) -- walking `jr`s, stopping at a `jp` / `ret`
-- ---------------------------------------------------------------------------
M.DAMAGE_TABLES = {
  { "OffensiveDamageAbilities", "user" }, { "DefensiveDamageAbilities", "target" },
  { "OffensiveDamageAbilities_AfterTypeMatchup", "user" },
  { "DefensiveDamageAbilities_AfterTypeMatchup", "target" },
}
M.MAX_HANDLER_BYTES = 48

local function glyphString(x, bank, address, cm)
  local out = {}
  for k = 0, 19 do
    local b = byteAt(x, bank, address + k)
    if b == nil then return nil end
    local g = x:textGlyph(cm, b)
    if type(g) ~= "string" or g == "" or g == "@" or g:find("^{") then break end
    out[#out + 1] = g
  end
  return table.concat(out)
end

local function names(x, count)
  local t = x:symbol("AbilityNames")
  if not (t and x.textGlyph) then return nil end
  local okC, cm = pcall(function() return x:readSourceTable("charmap") end)
  cm = okC and type(cm) == "table" and cm or nil
  local out = {}
  for id = 1, count do
    local p = wordAt(x, t.bank, t.address + id * 2)
    if not p or p < 0x4000 or p >= 0x8000 then break end
    local s = glyphString(x, t.bank, p, cm)
    if s and s ~= "" then out[id] = s end
  end
  return next(out) and out or nil
end

-- instruction lengths the walker needs (everything else is one byte)
local LEN2 = { [0x06] = 1, [0x0E] = 1, [0x16] = 1, [0x1E] = 1, [0x26] = 1, [0x2E] = 1, [0x36] = 1,
  [0x3E] = 1, [0xE6] = 1, [0xF6] = 1, [0xFE] = 1, [0xE0] = 1, [0xF0] = 1, [0xCB] = 1, [0xEE] = 1,
  [0x20] = 1, [0x28] = 1, [0x30] = 1, [0x38] = 1, [0xC6] = 1, [0xD6] = 1 }
local LEN3 = { [0x01] = 1, [0x11] = 1, [0x21] = 1, [0x31] = 1, [0xC2] = 1, [0xC4] = 1, [0xCA] = 1,
  [0xCC] = 1, [0xCD] = 1, [0xD2] = 1, [0xD4] = 1, [0xDA] = 1, [0xDC] = 1, [0xEA] = 1, [0xFA] = 1, [0x08] = 1 }

local function moveList(x, bank, address)
  local byIndex = x:gen2MoveIdsByIndex()
  local out = {}
  for k = 0, 63 do
    local b = byteAt(x, bank, address + k)
    if b == nil or b == 0xFF then break end
    out[#out + 1] = byIndex[b] or b
  end
  return out
end

local function handlerParams(x, bank, address)
  local p = { lda = {}, ldb = {}, cp = {} }
  local at, used = address, 0
  while used < M.MAX_HANDLER_BYTES do
    local op = byteAt(x, bank, at)
    if op == nil then break end
    if op == 0x18 then                                 -- jr e: follow it
      local e = byteAt(x, bank, at + 1) or 0
      at = at + 2 + (e >= 128 and e - 256 or e)
    elseif op == 0xC3 or op == 0xC9 then               -- jp / ret: the end
      break
    elseif op == 0xD7 then                             -- farcall: rst + 3
      at = at + 4
    elseif op == 0x3E or op == 0x06 or op == 0xFE then
      local v = byteAt(x, bank, at + 1)
      local key = (op == 0x3E and "lda") or (op == 0x06 and "ldb") or "cp"
      p[key][#p[key] + 1] = v
      at = at + 2
    elseif op == 0x21 then
      local w = wordAt(x, bank, at + 1)
      if w and w >= 0x4000 and w < 0x8000 then p.moves = p.moves or moveList(x, bank, w) end
      at = at + 3
    elseif LEN2[op] then at = at + 2
    elseif LEN3[op] then at = at + 3
    else at = at + 1 end
    used = used + 1
  end
  p.types = {}
  for _, v in ipairs(p.cp) do p.types[#p.types + 1] = x.gen2TypeName and x:gen2TypeName(v) or v end
  p.ldbTypes = {}
  for _, v in ipairs(p.ldb) do p.ldbTypes[#p.ldbTypes + 1] = x.gen2TypeName and x:gen2TypeName(v) or v end
  return p
end

local function damageHooks(x)
  local out = {}
  for _, row in ipairs(M.DAMAGE_TABLES) do
    local t = x:symbol(row[1])
    if t then
      for k = 0, 63 do
        local id = byteAt(x, t.bank, t.address + k * 3)
        if id == nil or id == 0xFF then break end
        local h = wordAt(x, t.bank, t.address + k * 3 + 1)
        if h and h >= 0x4000 and h < 0x8000 then
          local p = handlerParams(x, t.bank, h)
          p.side, p.stage = row[2], row[1]:find("After") and "after" or "before"
          out[id] = p
        end
      end
    end
  end
  return next(out) and out or nil
end

function M.extend(x)
  local out = {}
  local ok, v = pcall(abilities, x)
  if ok and v then out.abilities = v end
  ok, v = pcall(adaptability, x)
  if ok and v then out.adaptability = v end
  ok, v = pcall(expertBelt, x)
  if ok and v and v.div and v.div > 0 then out.expertBelt = v end
  -- round 115: names + damage hooks (the highest id any species carries)
  local top = 0
  for _, row in pairs(out.abilities and out.abilities.species or {}) do
    for _, id in ipairs(row) do if type(id) == "number" and id > top then top = id end end
  end
  ok, v = pcall(names, x, math.max(top, 1))
  if ok and v then out.names = v end
  ok, v = pcall(damageHooks, x)
  if ok and v then out.damage = v end
  return next(out) and out or nil
end

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    return "battle113", M.extend(x)
  end
end

return M
