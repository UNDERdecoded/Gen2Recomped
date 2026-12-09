-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 131: THE REST OF THE HACKS' EFFECTS, AND RECOIL, READ OFF THE ROM.
--
--   recoil131 (all five)  BattleCommand_Recoil: the damage divisor (the
--       `srl b / rr c` pairs or HalveBC calls on the main path), the moves
--       a `cp n / jr z` sends to a third (`ld a, 3 / ldh [hDivisor]`), and
--       the move the routine sends to GetQuarterMaxHP (Polished / Prism
--       Struggle: a quarter of the USER's max HP).  The damage the routine
--       divides is wCurDamage after DoEnemyDamage / _SubtractHP capped it at
--       the HP the target had.
--   boost131 (Polished)   BattleCommand_conditionalboost: `ld hl, table / ld
--       a, MOVE_ANIM / call GetBattleVar / jp BattleJumptable`; each row's
--       routine is decoded (a battle var masked, no item, hurt first, the
--       deferred switch) and doubles wCurDamage when it holds.
--   gyro131 / lowkick131 (Polished)  Gyro Ball's multiplier and cap; Low
--       Kick's LowKickPowerByWeight rows, the Light Metal ability, and every
--       species' / form's weight word GetSpeciesWeight returns.
--   trickRoom131 / toxicSpikes131 / bugBite131 (Polished)  turns, layer
--       limit, berry pocket and the battle texts the routines print.
--   finalChance131 / prismSpray131 / lavaPool131 / naturePower131 (Prism)
--       Final Chance's perish count, Prism Spray's type pool, Lava Pool's
--       immune types and held effect, Nature Power's move by tileset / group.
-- Nothing here holds cartridge data; opcode values are the SM83 ISA.
local M = {}

local function byte(x, bank, a)
  if a < 0x4000 then bank = 0 end
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end

local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and (lo + hi * 256) or nil
end

local function sym(x, ...)
  for _, name in ipairs({ ... }) do
    local ok, s = pcall(x.symbol, x, name)
    if ok and s then return s end
  end
  return nil
end

local function same(s, bank, a)
  if not s then return false end
  if a < 0x4000 then return s.address == a and (s.bank == 0 or bank == 0 or s.address < 0x4000) end
  return s.address == a and s.bank == bank
end

-- the instruction at (bank, a): length and, for a call/farcall, its target
-- (call nn; Polished's `rst $10 / dw / db`; Prism's `rst $08 / db / dw`)
local LEN2 = { [0x06]=1,[0x0E]=1,[0x16]=1,[0x1E]=1,[0x26]=1,[0x2E]=1,[0x36]=1,[0x3E]=1,
  [0x18]=1,[0x20]=1,[0x28]=1,[0x30]=1,[0x38]=1,[0xC6]=1,[0xCE]=1,[0xD6]=1,[0xDE]=1,
  [0xE6]=1,[0xEE]=1,[0xF6]=1,[0xFE]=1,[0xE0]=1,[0xF0]=1,[0xCB]=1,[0xE8]=1,[0xF8]=1 }
local LEN3 = { [0x01]=1,[0x11]=1,[0x21]=1,[0x31]=1,[0xC2]=1,[0xC3]=1,[0xCA]=1,[0xD2]=1,[0xDA]=1,
  [0xC4]=1,[0xCC]=1,[0xCD]=1,[0xD4]=1,[0xDC]=1,[0xEA]=1,[0xFA]=1,[0x08]=1 }
local function farcallStyle(x)
  return x.version == "polishedcrystal" and 0xD7 or (x.version == "prism" and 0xCF or nil)
end
local function insn(x, bank, a)
  local op = byte(x, bank, a)
  if not op then return nil end
  local fc = farcallStyle(x)
  if op == 0xCD then return 3, bank, word(x, bank, a + 1) end
  if fc == 0xD7 and op == 0xD7 then return 4, byte(x, bank, a + 3), word(x, bank, a + 1) end
  if fc == 0xCF and op == 0xCF then return 4, byte(x, bank, a + 1) % 0x80, word(x, bank, a + 2) end
  if LEN3[op] then return 3 end
  if LEN2[op] then return 2 end
  return 1
end

local function calls(x, bank, a, target)
  local n, tb, ta = insn(x, bank, a)
  return ta ~= nil and same(target, tb or bank, ta), n
end

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

-- a StdBattleTextbox `ld hl, nn` text in BattleText's bank
local function battleText(x, addr)
  local bt = sym(x, "BattleText")
  if not (bt and addr) then return nil end
  local ok, s = pcall(x.decodeGen2TextAt, x, bt.bank, addr, charmap(x), true)
  if ok and type(s) == "string" then return (s:gsub("%s+$", "")) end
  return nil
end

-- the first `ld hl, nn` (21 lo hi) in [a, a + span)
local function firstHl(x, bank, a, span)
  for p = a, a + span do
    if byte(x, bank, p) == 0x21 then return word(x, bank, p + 1), p end
  end
end

local function typeName(x, id)
  local ok, n = pcall(x.gen2TypeName, x, id)
  return ok and n or nil
end

-- ------------------------------------------------------------- recoil
local function recoil131(x)
  local r = sym(x, "BattleCommand_Recoil", "BattleCommand_recoil")
  if not r then return nil end
  local b = r.bank
  local quarter = sym(x, "GetQuarterMaxHP")
  local halve = sym(x, "HalveBC")
  local out = { divisor = 1, thirds = {} }
  local cmp
  local branches = {}
  local a, ended = r.address, false
  for _ = 1, 96 do
    local op = byte(x, b, a)
    if not op then break end
    local n = insn(x, b, a)
    local nextCmp
    if op == 0xFE then nextCmp = byte(x, b, a + 1)
    elseif op == 0x3C then nextCmp = 0xFF   -- `inc a / jr z`: the move id $FF
    elseif op == 0x28 and cmp then
      local d = byte(x, b, a + 1)
      branches[#branches + 1] = { id = cmp, at = a + 2 + (d >= 128 and d - 256 or d) }
    elseif op == 0xCB and byte(x, b, a + 1) == 0x38 and byte(x, b, a + 2) == 0xCB and byte(x, b, a + 3) == 0x19 then
      out.divisor = out.divisor * 2
      n = 4
    elseif halve and calls(x, b, a, halve) then out.divisor = out.divisor * 2
    end
    -- a compare reaches only the `jr z` right after it
    cmp = nextCmp
    if op == 0xC3 or op == 0xC9 or op == 0x18 then ended = true break end
    a = a + n
  end
  if not ended or out.divisor < 2 then return nil end
  for _, br in ipairs(branches) do
    local p = br.at
    for _ = 1, 12 do
      local n = insn(x, b, p)
      if not n then break end
      if quarter and calls(x, b, p, quarter) then out.struggle = { id = br.id, maxHpDivisor = 4 } break end
      if byte(x, b, p) == 0x3E and byte(x, b, p + 2) == 0xE0 then
        out.thirds[br.id] = byte(x, b, p + 1)
        break
      end
      p = p + n
    end
  end
  if not next(out.thirds) then out.thirds = nil end
  return out
end

-- ------------------------------------------------ Polished: conditional boost
local function boost131(x)
  local c = sym(x, "BattleCommand_conditionalboost")
  local jt = sym(x, "BattleJumptable")
  if not (c and jt) then return nil end
  local b = c.bank
  if byte(x, b, c.address) ~= 0x21 then return nil end
  local tbl = word(x, b, c.address + 1)
  local getVar = sym(x, "GetBattleVar")
  local dbl, dblIf = sym(x, "DoubleDamage"), sym(x, "DoubleDamageIfNZ")
  local hurt, went = sym(x, "HasOpponentDamagedUs"), sym(x, "CheckOpponentWentFirst")
  local defer = sym(x, "wDeferredSwitch")
  local moves = {}
  for i = 0, 40 do
    local mv = byte(x, b, tbl + i * 3)
    if not mv or mv == 0xFF then break end
    local p = word(x, b, tbl + i * 3 + 1)
    local rec
    -- `ld a, var / call GetBattleVar / (and n | and a | bit k, a) / jr DoubleDamageIfNZ`
    if byte(x, b, p) == 0x3E and getVar and calls(x, b, p + 2, getVar) then
      local var, q = byte(x, b, p + 1), p + 5
      local mask
      if byte(x, b, q) == 0xE6 then mask = byte(x, b, q + 1) q = q + 2
      elseif byte(x, b, q) == 0xA7 then mask = 0xFF q = q + 1
      elseif byte(x, b, q) == 0xCB and byte(x, b, q + 1) >= 0x47 and byte(x, b, q + 1) <= 0x7F
             and (byte(x, b, q + 1) - 0x47) % 8 == 0 then
        mask = 2 ^ ((byte(x, b, q + 1) - 0x47) / 8) q = q + 2
      end
      if mask and byte(x, b, q) == 0x18 then
        rec = { kind = "status", var = var, mask = mask }
      end
    -- `ld a, cats / call HasOpponentDamagedUs / jr DoubleDamageIfNZ`
    elseif byte(x, b, p) == 0x3E and hurt and calls(x, b, p + 2, hurt) then
      rec = { kind = "hurtFirst", categories = byte(x, b, p + 1) }
    -- `ld a, [wDeferredSwitch] / and a / jr`
    elseif byte(x, b, p) == 0xFA and defer and word(x, b, p + 1) == defer.address then
      rec = { kind = "switching" }
    else
      -- `ld hl, <user item> ... ld a, [hl] / and a / ret nz / jr DoubleDamage`
      for q = p, p + 16 do
        if byte(x, b, q) == 0x7E and byte(x, b, q + 1) == 0xA7 and byte(x, b, q + 2) == 0xC0 and byte(x, b, q + 3) == 0x18 then
          rec = { kind = "noItem" } break
        end
      end
    end
    local okN, name = pcall(x.gen2AsmName, x, b, p)
    if rec then rec.label = okN and name or nil moves[mv] = rec
    else moves[mv] = { kind = "own", label = okN and name or nil } end
  end
  return next(moves) and { moves = moves, double = dbl and true or false, ifNZ = dblIf and true or false } or nil
end

-- --------------------------------------------------------- Polished: gyro
local function gyro131(x)
  local g = sym(x, "BattleCommand_gyroball")
  if not g then return nil end
  local b, out = g.bank, {}
  for p = g.address, g.address + 0x60 do
    if not out.mult and byte(x, b, p) == 0x3E and byte(x, b, p + 2) == 0xE0 and byte(x, b, p - 2) == 0xE0 then
      out.mult = byte(x, b, p + 1)
    end
    -- `ld a, cap / jr nz` (a quotient over a byte) then `cp cap+1 / jr c`
    if out.mult and not out.cap and byte(x, b, p) == 0x3E and byte(x, b, p + 2) == 0x20 then out.cap = byte(x, b, p + 1) end
    if out.cap and byte(x, b, p) == 0xFE and byte(x, b, p + 2) == 0x38 then out.capCmp = byte(x, b, p + 1) break end
  end
  if not (out.mult and out.cap) then return nil end
  out.min = 1
  return out
end

-- ------------------------------------------------------ Polished: low kick
local function lowkick131(x)
  local lk, rows = sym(x, "BattleCommand_lowkick"), sym(x, "LowKickPowerByWeight")
  local gw = sym(x, "GetSpeciesWeight")
  if not (lk and rows and gw) then return nil end
  local out = { rows = {} }
  for i = 0, 15 do
    local p, w = byte(x, rows.bank, rows.address + i * 3), word(x, rows.bank, rows.address + i * 3 + 1)
    if not (p and w) then break end
    out.rows[#out.rows + 1] = { power = p, weight = w }
    if w == 0 then break end
  end
  -- `cp ability / jr nz / srl d / rr e`: that ability halves the weight
  for p = lk.address, lk.address + 0x30 do
    if byte(x, lk.bank, p) == 0xFE and byte(x, lk.bank, p + 2) == 0x20 and byte(x, lk.bank, p + 4) == 0xCB
       and byte(x, lk.bank, p + 5) == 0x3A then
      out.halveAbility = byte(x, lk.bank, p + 1)
      break
    end
  end
  -- GetSpeciesWeight: `call GetSpeciesAndFormIndex / ld hl, t / add hl, bc x4 / ld a, bank`
  if byte(x, gw.bank, gw.address + 3) ~= 0x21 or byte(x, gw.bank, gw.address + 10) ~= 0x3E then return nil end
  local wt, wb = word(x, gw.bank, gw.address + 4), byte(x, gw.bank, gw.address + 11)
  local okF, Forms = pcall(require, "src.import.Gen2PolishedForms")
  local first = okF and Forms.firstIndex(x) or 0
  out.weight = {}
  for s = 1, math.max(0, (first or 0) - 1) do
    local w = word(x, wb, wt + (s - 1) * 4)
    if w then out.weight[s] = w end
  end
  if okF and Forms.active(x) then
    local T = Forms.tables(x)
    if T then
      out.forms = {}
      for _, row in ipairs(T.rows or {}) do
        if row.position >= T.variantAt and row.form and row.form > 0 then
          local w = word(x, wb, wt + (T.first + row.position - T.variantAt) * 4)
          if w then out.forms[row.species] = out.forms[row.species] or {} out.forms[row.species][row.form] = w end
        end
      end
    end
  end
  return #out.rows > 0 and out or nil
end

-- -------------------------------------------------- Polished: small ones
local function trickRoom131(x)
  local t = sym(x, "BattleCommand_trickroom")
  if not t then return nil end
  local out = {}
  for p = t.address, t.address + 0x20 do
    if byte(x, t.bank, p) == 0x36 and not out.turns and (byte(x, t.bank, p + 1) or 0) > 0 then out.turns = byte(x, t.bank, p + 1) end
  end
  -- `ld [hl], 0 / ld hl, <ended>` then `.new: ld hl, <set>`
  local new = sym(x, "BattleCommand_trickroom.new_trick_room")
  for p = t.address, t.address + 0x20 do
    if byte(x, t.bank, p) == 0x36 and byte(x, t.bank, p + 1) == 0 and byte(x, t.bank, p + 2) == 0x21 then
      out.ended = battleText(x, word(x, t.bank, p + 3))
    end
  end
  if new and byte(x, new.bank, new.address) == 0x21 then out.set = battleText(x, word(x, new.bank, new.address + 1)) end
  return out.turns and out or nil
end

local function toxicSpikes131(x)
  local t = sym(x, "BattleCommand_toxicspikes")
  if not t then return nil end
  local out = {}
  for p = t.address, t.address + 0x20 do
    -- `and $C0 / cp full / jp z, FailSpikes`, then `ld a, $40 / add [hl]`
    if byte(x, t.bank, p) == 0xE6 and byte(x, t.bank, p + 2) == 0xFE then
      out.mask = byte(x, t.bank, p + 1)
      out.full = byte(x, t.bank, p + 3)
    end
    if byte(x, t.bank, p) == 0x3E and byte(x, t.bank, p + 2) == 0x86 then out.step = byte(x, t.bank, p + 1) end
    if out.step and byte(x, t.bank, p) == 0x21 and byte(x, t.bank, p + 3) == 0xC3 then out.text = battleText(x, word(x, t.bank, p + 1)) break end
  end
  if not (out.mask and out.full and out.step) then return nil end
  out.maxLayers = math.floor(out.full / out.step)
  -- SpikesDamage_GotAbility.ToxicSpikes: `cp 2 layers / ld a, PSN / ld hl, <poisoned> / jr nz / or TOX / ld hl, <badly>`
  local ts = sym(x, "SpikesDamage_GotAbility.ToxicSpikes")
  if ts then
    for p = ts.address, ts.address + 0x40 do
      if byte(x, ts.bank, p) == 0xFE and byte(x, ts.bank, p + 2) == 0x3E and byte(x, ts.bank, p + 4) == 0x21
         and byte(x, ts.bank, p + 7) == 0x20 and byte(x, ts.bank, p + 11) == 0x21 then
        out.poisoned = battleText(x, word(x, ts.bank, p + 5))
        out.badly = battleText(x, word(x, ts.bank, p + 12))
        break
      end
    end
  end
  return out
end

local function bugBite131(x)
  local t = sym(x, "BattleCommand_bugbite")
  if not t then return nil end
  local out = {}
  local cip = sym(x, "CheckItemPocket")
  for p = t.address, t.address + 0x60 do
    if not out.blockAbility and byte(x, t.bank, p) == 0xFE and byte(x, t.bank, p + 2) == 0xC8 then out.blockAbility = byte(x, t.bank, p + 1) end
    -- after CheckItemPocket: `ld a, [wItemAttributeValue] / cp POCKET / ret nz`
    if cip and calls(x, t.bank, p, cip) then
      for q = p, p + 10 do
        if byte(x, t.bank, q) == 0xFE and byte(x, t.bank, q + 2) == 0xC0 then out.pocket = byte(x, t.bank, q + 1) break end
      end
    end
    if out.pocket and byte(x, t.bank, p) == 0x21 and (byte(x, t.bank, p + 3) == 0xCD or byte(x, t.bank, p + 3) == 0xC3) then
      out.text = battleText(x, word(x, t.bank, p + 1))
      break
    end
  end
  if not out.pocket then return nil end
  -- the items whose ItemAttributes pocket byte is that pocket
  local attrs = sym(x, "ItemAttributes")
  if attrs then
    local okB, size = pcall(x.layout, x, "itemAttrBytes", 7)
    local okP, at = pcall(x.layout, x, "itemAttrPocketAt", 5)
    size, at = okB and tonumber(size) or 7, okP and tonumber(at) or 5
    out.items = {}
    for i = 1, 255 do
      local a = attrs.address + (i - 1) * size + at
      if a >= 0x8000 then break end
      if byte(x, attrs.bank, a) == out.pocket then out.items[i] = true end
    end
  end
  return out
end

-- ------------------------------------------------------------- Prism
local function prismCommand(x, name)
  return sym(x, "BattleCommand_" .. name)
end

local function finalChance131(x)
  local t = prismCommand(x, "FinalChance")
  if not t then return nil end
  local out = {}
  for p = t.address, t.address + 0x30 do
    if byte(x, t.bank, p) == 0x3E and byte(x, t.bank, p + 2) == 0x12 then out.count = byte(x, t.bank, p + 1) end
    if out.count and byte(x, t.bank, p) == 0x21 and byte(x, t.bank, p + 3) == 0xC3 then out.text = battleText(x, word(x, t.bank, p + 1)) break end
  end
  return out.count and out or nil
end

local function prismSpray131(x)
  local t = prismCommand(x, "PrismSpray")
  local g = sym(x, "GenerateRandomType")
  local v = sym(x, "IsValidType")
  if not (t and g and v) then return nil end
  local out = {}
  -- GenerateRandomType: `call BattleRandom / and mask / call IsValidType`
  for p = g.address, g.address + 12 do
    if byte(x, g.bank, p) == 0xE6 then out.mask = byte(x, g.bank, p + 1) break end
  end
  -- IsValidType: `cp bound / ccf / ret c / ... ld hl, <invalid list>`
  local bound, list
  if byte(x, v.bank, v.address) == 0xFE then bound = byte(x, v.bank, v.address + 1) end
  local hl = firstHl(x, v.bank, v.address, 8)
  if hl then
    list = {}
    for i = 0, 31 do
      local c = byte(x, v.bank, hl + i)
      if not c or c == 0xFF then break end
      list[c] = true
    end
  end
  -- PrismSpray: `call GenerateRandomType / cp n / jr z, back` and `or category`
  local skip, cat
  for p = t.address, t.address + 0x24 do
    if calls(x, t.bank, p, g) and byte(x, t.bank, p + 3) == 0xFE and byte(x, t.bank, p + 5) == 0x28 then skip = byte(x, t.bank, p + 4) end
    if byte(x, t.bank, p) == 0xF6 then cat = byte(x, t.bank, p + 1) end
    if cat and byte(x, t.bank, p) == 0x21 and byte(x, t.bank, p + 3) == 0xC3 then out.text = battleText(x, word(x, t.bank, p + 1)) break end
  end
  if not (out.mask and bound and list and cat) then return nil end
  out.types = {}
  for id = 0, math.min(out.mask, bound - 1) do
    if not list[id] and id ~= skip then
      local n = typeName(x, id)
      if n then out.types[#out.types + 1] = n end
    end
  end
  local okC, cats = pcall(function() return require("src.import.RomExtractorGen2").MOVE_CATEGORIES end)
  out.category = okC and cats and cats[math.floor(cat / 0x40)] or nil
  return #out.types > 0 and out or nil
end

local function lavaPool131(x)
  local t = prismCommand(x, "LavaPool")
  if not t then return nil end
  local out = {}
  for p = t.address, t.address + 0x20 do
    if byte(x, t.bank, p) == 0xCB and byte(x, t.bank, p + 1) >= 0x46 and byte(x, t.bank, p + 1) <= 0x7E and not out.bit then
      out.bit = (byte(x, t.bank, p + 1) - 0x46) / 8
    end
    if byte(x, t.bank, p) == 0x21 and byte(x, t.bank, p + 3) == 0xC3 and p > t.address + 3 then out.setText = battleText(x, word(x, t.bank, p + 1)) break end
  end
  if not out.bit then return nil end
  -- the switch-in: `bit n, [hl] / jr z` with the screens of the side coming in,
  -- then `cp type / jr z` for both types, the held effect, the burn text
  local bitOp = 0x46 + out.bit * 8
  local hits = {}
  for bank = 0x0E, 0x0F do
    for p = 0x4000, 0x7FF0 do
      local pre = byte(x, bank, p - 3)
      if byte(x, bank, p) == 0xCB and byte(x, bank, p + 1) == bitOp and byte(x, bank, p + 2) == 0x28
         and (pre == 0x21 or pre == 0x11 or pre == 0x01) then
        hits[#hits + 1] = { bank, p }
      end
    end
  end
  for _, h in ipairs(hits) do
    local b, q = h[1], h[2]
    local immune, held, text = {}, nil, nil
    -- `ld a, [de]` (the type bytes) / `ld a, b` (the held effect), each
    -- followed by `cp n / jr z, immune` rows
    local mode
    for _ = 1, 48 do
      local op = byte(x, b, q)
      if not op then break end
      if op == 0x1A then mode = "type"
      elseif op == 0x78 then mode = "held"
      elseif op == 0xFE and byte(x, b, q + 2) == 0x28 then
        if mode == "type" then immune[#immune + 1] = byte(x, b, q + 1) end
        if mode == "held" then held = byte(x, b, q + 1) end
      elseif op == 0x28 or op == 0x13 or op == 0xE5 or op == 0xD5 or op == 0xC5 then -- keeps the mode
      elseif op == 0x21 and byte(x, b, q + 3) == 0xCD and #immune > 0 then
        text = battleText(x, word(x, b, q + 1))
        break
      else mode = nil end
      q = q + (insn(x, b, q) or 1)
    end
    if #immune > 0 then
      out.immuneTypes = {}
      local seen = {}
      for _, id in ipairs(immune) do
        local n = typeName(x, id)
        if n and not seen[n] then seen[n] = true out.immuneTypes[#out.immuneTypes + 1] = n end
      end
      out.immuneHeld = held
      out.burnText = text
      break
    end
  end
  return out
end

local function naturePower131(x)
  local t = prismCommand(x, "NaturePower")
  local tbl = sym(x, "NaturePowerMoves")
  if not (t and tbl) then return nil end
  local b = t.bank
  local out = { byGroup = {} }
  local names = {}
  pcall(function() names = x:gen2TilesetNames() or {} end)
  -- `ld a, [wMapTileset] / dec a / ... ld hl, NaturePowerMoves`
  local hl, at = firstHl(x, b, t.address, 16)
  if hl ~= tbl.address then return nil end
  -- the group rows: `cp g / jr z, L` ... then `ld a, move / jr`
  local pending = {}
  local a = at + 3
  for _ = 1, 40 do
    local op = byte(x, b, a)
    if not op then break end
    if op == 0xFE and byte(x, b, a + 2) == 0x28 then
      local d = byte(x, b, a + 3)
      pending[#pending + 1] = { g = byte(x, b, a + 1), to = a + 4 + (d >= 128 and d - 256 or d) }
      a = a + 4
    elseif op == 0x3E and byte(x, b, a + 2) == 0x18 and not out.default and #pending > 0 then
      out.default = byte(x, b, a + 1)
      a = a + 4
    elseif op == 0xEA then break
    else a = a + (insn(x, b, a) or 1) end
  end
  for _, pnd in ipairs(pending) do
    if byte(x, b, pnd.to) == 0x3E then out.byGroup[pnd.g] = byte(x, b, pnd.to + 1) end
  end
  out.byTileset = {}
  for i = 1, 64 do
    local m = byte(x, tbl.bank, tbl.address + i - 1)
    if m == nil then break end
    if names[i] and m ~= 0 then out.byTileset[names[i]] = m end
  end
  for p = t.address, t.address + 0x50 do
    if byte(x, b, p) == 0x21 and byte(x, b, p + 3) == 0xC3 and p > at then out.text = battleText(x, word(x, b, p + 1)) break end
  end
  return out.default and out or nil
end

function M.register(T)
  T.readers.recoil131 = recoil131
  T.readers.boost131 = boost131
  T.readers.gyro131 = gyro131
  T.readers.lowkick131 = lowkick131
  T.readers.trickRoom131 = trickRoom131
  T.readers.toxicSpikes131 = toxicSpikes131
  T.readers.bugBite131 = bugBite131
  T.readers.finalChance131 = finalChance131
  T.readers.prismSpray131 = prismSpray131
  T.readers.lavaPool131 = lavaPool131
  T.readers.naturePower131 = naturePower131
end

M._recoil131 = recoil131
M._boost131 = boost131
M._gyro131 = gyro131
M._lowkick131 = lowkick131
M._trickRoom131 = trickRoom131
M._toxicSpikes131 = toxicSpikes131
M._bugBite131 = bugBite131
M._finalChance131 = finalChance131
M._prismSpray131 = prismSpray131
M._lavaPool131 = lavaPool131
M._naturePower131 = naturePower131
return M
