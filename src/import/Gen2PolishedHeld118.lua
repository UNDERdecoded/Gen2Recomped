-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 118: what BattleCommand_damagecalc does to the
-- level x power x attack PRODUCT after the damage-hook abilities and before
-- DamagePass3 divides it -- the burn, the critical hit and the held items --
-- and Neutralizing Gas (field.polished.held118).  Read off the player's ROM;
-- runs for version 'polishedcrystal' only (Gen2PolishedObjects.extenders).
-- Each value is the operand the code itself uses; a build laid out another
-- way contributes nothing.
--
--   burn      .check_burn: `bit n, a / jr z / call GetTrueUserAbility / cp
--             <Guts> / ld a, <mod> / call nz, ApplyPhysicalAttackDamageMod`
--   crit      .no_flash_fire: `call CheckCrit / jr z / call
--             GetTrueUserAbility / cp <Sniper> / ld a, <mod> / jr z / ld a,
--             <mod>`
--   user      .no_crit: `call GetUserItem / ld a, b`, then the `cp <held
--             effect> / [ld a, <mod>] / jr z, .<label>` chain; each label's
--             own multiplier (`cp c / ld a, <mod>` for the type and category
--             boosts, `ld a, c / cp <special> / ... / ld a, <mod>` for the
--             choice items, `ld b, <base>` for the Metronome, the punching
--             glove's `ld a, <mod>`)
--   target    .done_attacker_item: `call GetOpponentItem / ld a, b / cp
--             <effect> / jr nz / ld a, <mod> / call
--             ApplySpecialDefenseDamageMod`, which skips the move effect its
--             own `cp n` names
--   types     GetTypeName for each type id (the type boost's parameter)
--   gas       CheckNeutralizingGas' `cp <ability>`, and the abilities
--             AbilityCanBeSuppressed (`ld hl, <list>`) never suppresses
-- Every multiplier is a MultiplyAndDivide byte: high nibble over low nibble.
local M = {}

local function b(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function w(x, bank, a)
  local lo, hi = b(x, bank, a), b(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end

local function label(x, name)
  local s = x:symbol("BattleCommand_damagecalc." .. name)
  return s and s.address or nil
end

local function extend(x)
  local dc = x:symbol("BattleCommand_damagecalc")
  if not dc then return nil end
  local bank = dc.bank
  local out = {}
  -- the burn
  local cb = label(x, "check_burn")
  if cb and b(x, bank, cb) == 0xCB and b(x, bank, cb + 4) == 0xCD and b(x, bank, cb + 7) == 0xFE
     and b(x, bank, cb + 9) == 0x3E then
    out.burn = { guts = b(x, bank, cb + 8), mod = b(x, bank, cb + 10) }
  end
  -- the critical hit
  local nf = label(x, "no_flash_fire")
  if nf and b(x, bank, nf) == 0xCD and b(x, bank, nf + 3) == 0x28 and b(x, bank, nf + 5) == 0xCD
     and b(x, bank, nf + 8) == 0xFE and b(x, bank, nf + 10) == 0x3E and b(x, bank, nf + 12) == 0x28
     and b(x, bank, nf + 14) == 0x3E then
    out.crit = { sniper = b(x, bank, nf + 9), sniperMod = b(x, bank, nf + 11), mod = b(x, bank, nf + 15) }
  end
  -- the user's item: the dispatch chain
  local nc = label(x, "no_crit")
  if nc and b(x, bank, nc) == 0xCD and b(x, bank, nc + 3) == 0x78 then
    local pc, user = nc + 4, {}
    local names = { "type_boost", "category_boost", "choice", "metronome_item", "punching_glove", "life_orb" }
    local byAddr = {}
    for _, n in ipairs(names) do
      local a = label(x, n)
      if a then byAddr[a] = n end
    end
    for _ = 1, 16 do
      if b(x, bank, pc) ~= 0xFE then break end
      local effect = b(x, bank, pc + 1)
      local pre
      local j = pc + 2
      if b(x, bank, j) == 0x3E then pre = b(x, bank, j + 1) j = j + 2 end
      if b(x, bank, j) ~= 0x28 then break end
      local r = b(x, bank, j + 1)
      local target = j + 2 + (r >= 128 and r - 256 or r)
      local name = byAddr[target]
      if name then user[name] = { effect = effect, mod = pre } end
      pc = j + 2
    end
    local function modAfterCpC(a)
      for i = 0, 12 do
        if b(x, bank, a + i) == 0xB9 and b(x, bank, a + i + 1) == 0x3E then return b(x, bank, a + i + 2) end
      end
    end
    if user.type_boost then user.type_boost.mod = modAfterCpC(label(x, "type_boost")) end
    if user.category_boost then user.category_boost.mod = modAfterCpC(label(x, "category_boost")) end
    if user.choice then
      local a = label(x, "choice")
      if b(x, bank, a) == 0x79 and b(x, bank, a + 1) == 0xFE and b(x, bank, a + 5) == 0xA7 and b(x, bank, a + 8) == 0x3E then
        user.choice.special, user.choice.mod = b(x, bank, a + 2), b(x, bank, a + 9)
      else
        user.choice = nil
      end
    end
    if user.punching_glove then
      local a = label(x, "punching_glove")
      user.punching_glove.mod = b(x, bank, a + 4) == 0x3E and b(x, bank, a + 5) or nil
    end
    if user.metronome_item then
      local a = label(x, "metronome_item")
      for i = 0, 8 do
        if b(x, bank, a + i) == 0x06 then user.metronome_item.base = b(x, bank, a + i + 1) break end
      end
    end
    for k, v in pairs(user) do
      if not (v.mod or v.base) then user[k] = nil end
    end
    if next(user) then out.user = user end
  end
  -- the target's item
  local da = label(x, "done_attacker_item")
  local sd = x:symbol("ApplySpecialDefenseDamageMod")
  if da and b(x, bank, da) == 0xCD and b(x, bank, da + 3) == 0x78 and b(x, bank, da + 4) == 0xFE
     and b(x, bank, da + 6) == 0x20 and b(x, bank, da + 8) == 0x3E and sd
     and b(x, bank, da + 10) == 0xCD and w(x, bank, da + 11) == sd.address then
    local skip
    for i = 0, 10 do
      if b(x, sd.bank, sd.address + i) == 0xFE then skip = b(x, sd.bank, sd.address + i + 1) break end
    end
    out.target = { effect = b(x, bank, da + 5), mod = b(x, bank, da + 9), special = true, skipEffect = skip }
  end
  -- type names for the boost's parameter
  local types = {}
  for i = 0, 31 do
    local ok, n = pcall(x.gen2TypeName, x, i)
    if ok and type(n) == "string" then types[i] = n end
  end
  if next(types) then out.types = types end
  -- Neutralizing Gas
  local ng, sup = x:symbol("CheckNeutralizingGas"), x:symbol("AbilityCanBeSuppressed")
  if ng and sup and b(x, ng.bank, ng.address) == 0xFA and b(x, ng.bank, ng.address + 3) == 0xFE
     and b(x, sup.bank, sup.address) == 0x21 then
    local list, at = {}, w(x, sup.bank, sup.address + 1)
    for i = 0, 15 do
      local v = b(x, sup.bank, at + i)
      if not v or v == 0xFF then break end
      list[#list + 1] = v
    end
    out.gas = { id = b(x, ng.bank, ng.address + 4), keep = list }
  end
  return next(out) and out or nil
end
M.extend = extend

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    local ok, v = pcall(extend, x)
    if ok and v then return "held118", v end
  end
end

return M
