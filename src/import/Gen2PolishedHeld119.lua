-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 119: the rest of BattleCommand_damagecalc's own
-- steps and the Life Orb's recoil (field.polished.held119), for
-- src/battle/Gen2PolishedHeld119.lua.  Read off the player's ROM; version
-- 'polishedcrystal' only (Gen2PolishedObjects.extenders).  Each value is the
-- operand the code itself uses.
--
--   flashFire  .burn_done: `ld a, BATTLE_VARS_SUBSTATUS / call GetBattleVar
--              / bit b, a / jr z / call GetOpponentAbility / cp <ability> /
--              jr z / ld a, BATTLE_VARS_MOVE_TYPE / call GetBattleVar / cp
--              <type> / ld a, <mod> / call z, MultiplyAndDivide` -- on the
--              PRODUCT, after the burn and before the critical hit
--   stages     the stat stages, also on the product: ApplyStatBoostDamage /
--              ApplyDefStatBoostDamage (`cp <neutral> / ... / call CheckCrit /
--              ret nz` -- a crit drops the user's lowered stage and the
--              target's raised one), DoStatChangeMod's two bases (`ld a,
--              <lo> / sub b` below neutral, `ld a, <hi> / add b / swap a`
--              above), the mirror the defence takes (`ld a, <mirror> / sub
--              b`), the Unaware ability both sides ask (`cp <ability> / ret
--              z`), and TruncateHL_BC halving both stats until they fit a
--              byte
--   metronome  IncreaseMetronomeCount: `cp <cap> / ret nc / inc [hl]`
--   lifeOrb    EndMoveDamageChecks.EndMoveUserItems' `cp <effect> / jr z,
--              .life_orb`, and .life_orb: `cp <Magic Guard> / ret z`, the max
--              HP divided by `ld a, <n> / ldh [hDivisor], a`, the text it
--              prints (`ld hl, <text> / jp StdBattleTextbox`)
local M = {}

local function b(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function w(x, bank, a)
  local lo, hi = b(x, bank, a), b(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end
local function calls(x, bank, at, name)
  local s = x:symbol(name)
  return s and b(x, bank, at) == 0xCD and w(x, bank, at + 1) == s.address or false
end

local function flashFire(x)
  local bd, nf = x:symbol("BattleCommand_damagecalc.burn_done"), x:symbol("BattleCommand_damagecalc.no_flash_fire")
  if not (bd and nf) or bd.bank ~= nf.bank then return nil end
  local bank, out = bd.bank, {}
  local p = bd.address
  while p < nf.address do
    local op = b(x, bank, p)
    if not op then return nil end
    if op == 0xCB and not out.bit then out.bit = math.floor(((b(x, bank, p + 1) or 0) - 0x47) / 8)
    elseif op == 0xFE and calls(x, bank, p - 3, "GetOpponentAbility") then out.blockAbility = b(x, bank, p + 1)
    elseif op == 0xFE and calls(x, bank, p - 3, "GetBattleVar") then
      local ok, name = pcall(x.gen2TypeName, x, b(x, bank, p + 1))
      out.type = ok and name or nil
    elseif op == 0x3E and b(x, bank, p + 2) == 0xCC then out.mod = b(x, bank, p + 1)
    end
    p = p + 1
  end
  if out.type and out.mod then return out end
  return nil
end

local function stages(x)
  local dsc, up = x:symbol("DoStatChangeMod"), x:symbol("DoStatChangeMod.higher")
  local atk, def = x:symbol("ApplyStatBoostDamage"), x:symbol("ApplyDefStatBoostDamage")
  local un = x:symbol("ApplyStatBoostDamageAfterUnaware")
  if not (dsc and up and atk and def) then return nil end
  local bank = dsc.bank
  local out = {}
  -- `ld a, b / cp <neutral> / jr nc, .higher / ld a, <lo> / sub b / ret`
  if b(x, bank, dsc.address + 1) == 0xFE and b(x, bank, dsc.address + 5) == 0x3E and b(x, bank, dsc.address + 7) == 0x90 then
    out.neutral, out.low = b(x, bank, dsc.address + 2), b(x, bank, dsc.address + 6)
  end
  -- `.higher: ld a, <hi> / add b / swap a`
  if b(x, bank, up.address) == 0x3E and b(x, bank, up.address + 2) == 0x80 and b(x, bank, up.address + 3) == 0xCB then
    out.high = b(x, bank, up.address + 1)
  end
  -- the user's stage: `call GetStatBoost / cp n / jr nc / ld b, a / call
  -- CheckCrit / ret nz` -- a lowered stage is dropped on a crit
  for i = 0, 8 do
    if b(x, bank, atk.address + i) == 0x30 and calls(x, bank, atk.address + i + 3, "CheckCrit")
       and b(x, bank, atk.address + i + 6) == 0xC0 then out.critDropsUserLow = true break end
  end
  -- the target's: `cp n / ld b, a / jr c / call CheckCrit / ret nz / ...
  -- ld a, <mirror> / sub b` -- a raised (or even) stage is dropped on a crit
  for i = 0, 16 do
    if b(x, bank, def.address + i) == 0x38 and calls(x, bank, def.address + i + 2, "CheckCrit")
       and b(x, bank, def.address + i + 5) == 0xC0 then out.critDropsTargetHigh = true end
    if b(x, bank, def.address + i) == 0x3E and b(x, bank, def.address + i + 2) == 0x90 then
      out.mirror = b(x, bank, def.address + i + 1)
    end
  end
  if un then
    for i = 0, 10 do
      if b(x, bank, un.address + i) == 0xFE and b(x, bank, un.address + i + 2) == 0xC8 then
        out.unaware = b(x, bank, un.address + i + 1) break
      end
    end
  end
  -- TruncateHL_BC: `call HalveBC / srl h / rr l`, looped while either high
  -- byte is set
  local tr = x:symbol("TruncateHL_BC")
  if tr and calls(x, tr.bank, tr.address + 4, "HalveBC") then out.halve = true end
  if out.neutral and out.low and out.high and out.mirror then return out end
  return nil
end

local function metronome(x)
  local s = x:symbol("IncreaseMetronomeCount")
  if not s then return nil end
  for i = 0, 48 do
    if b(x, s.bank, s.address + i) == 0xFE and b(x, s.bank, s.address + i + 2) == 0xD0
       and b(x, s.bank, s.address + i + 3) == 0x34 then
      return { cap = b(x, s.bank, s.address + i + 1) }
    end
  end
  return nil
end

local function lifeOrb(x)
  local items, lo = x:symbol("EndMoveDamageChecks.EndMoveUserItems"), x:symbol("EndMoveDamageChecks.life_orb")
  if not (items and lo) then return nil end
  local out = {}
  for i = 0, 24 do
    local p = items.address + i
    if b(x, items.bank, p) == 0xFE and b(x, items.bank, p + 2) == 0x28 then
      local r = b(x, items.bank, p + 3)
      if p + 4 + (r >= 128 and r - 256 or r) == lo.address then out.effect = b(x, items.bank, p + 1) break end
    end
  end
  for i = 0, 40 do
    local p = lo.address + i
    local op = b(x, lo.bank, p)
    if op == 0xFE and b(x, lo.bank, p + 2) == 0xC8 and not out.magicGuard then out.magicGuard = b(x, lo.bank, p + 1) end
    if op == 0x3E and b(x, lo.bank, p + 2) == 0xE0 and not out.divisor then out.divisor = b(x, lo.bank, p + 1) end
    if op == 0x21 and b(x, lo.bank, p + 3) == 0xC3 then
      local at = w(x, lo.bank, p + 1)
      for name, loc in pairs(x.symbols or {}) do
        if type(loc) == "table" and tonumber(loc[2]) == at and type(name) == "string"
           and name:match("^BattleText_") then out.text = name break end
      end
      break
    end
  end
  if out.effect and out.divisor and out.divisor > 0 then return out end
  return nil
end

local function extend(x)
  local out = { flashFire = flashFire(x), stages = stages(x), metronome = metronome(x), lifeOrb = lifeOrb(x) }
  return next(out) and out or nil
end
M.extend = extend

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    local ok, v = pcall(extend, x)
    if ok and v then return "held119", v end
  end
end

return M
