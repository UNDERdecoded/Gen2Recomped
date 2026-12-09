-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 131: RECOIL BY THE CARTRIDGE, AND THE HACKS' LAST EFFECTS.
--
-- RECOIL.  MoveEffects' RECOIL_EFFECT was Gen 1's: Struggle paid HALF the
-- damage, and both it and Double-Edge divided the RAW damage, overkill and
-- all -- a level-50 lead that Struggled into a level-3 wild took half of a
-- hit worth ten times the wild's HP and fainted.  On Gold / Silver / Crystal
-- BattleCommand_Recoil divides wCurDamage by four (Struggle is an ordinary
-- EFFECT_RECOIL_HIT there), and wCurDamage is what DoEnemyDamage left in it:
-- the target's old HP when the hit overkilled, the full figure only when a
-- substitute took it.  Polished and Prism send Struggle to GetQuarterMaxHP
-- (a quarter of the USER's max HP, at least 1) and a few moves to a third.
-- All of that is field.gen2RomTables.recoil131 (src/import/Gen2Effects131.lua);
-- `M.recoil(ctx, old)` answers for the two places the port pays recoil.
--
-- THE EFFECTS (Polished: ConditionalBoostHit, SwitchHit, SuckerPunch,
-- ToxicSpikes, BugBite, GyroBall, LowKick, TrickRoom; Prism: FinalChance,
-- PrismSpray, LavaPool, NaturePower) run here off the same import, merged
-- into Gen3MoveEffects' tables the way round 130's are.  Nothing here holds
-- cartridge data.
local Strings = require("src.core.Strings")

local M = { primary = {}, secondary = {}, full = {}, accuracyChecked = {} }

local GEN2 = { gold = true, silver = true, crystal = true, polishedcrystal = true, prism = true }

local function version()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get() or nil
end

local function tables(battle, name)
  local data = battle and battle.data
  if not data then
    local G = package.loaded["src.core.Game"]
    data = type(G) == "table" and G.data or nil
  end
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  return type(t) == "table" and t[name] or nil
end
M.tables = tables

local function displayName(b)
  return b.isPlayer and b.name or ("Enemy " .. b.name)
end

-- a ROM battle text with its {USER} / {TARGET} / buffer filled
local function fill(text, user, target, buf)
  if type(text) ~= "string" then return nil end
  local s = text:gsub("{USER}", user and displayName(user) or "")
  s = s:gsub("{TARGET}", target and displayName(target) or "")
  s = s:gsub("{RAM:wStringBuffer1}", buf or "")
  return s
end
M.fill = fill

local function failed() return Strings("But, it failed!") end

-- ------------------------------------------------------------------ recoil
-- `old` is what the caller would have paid; the cartridge's figure when this
-- is a Gen 2 cartridge whose recoil routine was read, else `old` unchanged
function M.recoil(ctx, old)
  if not GEN2[version() or ""] then return old end
  local R = tables(ctx and ctx.battle, "recoil131")
  if not (R and ctx and ctx.user) then return old end
  local user, move = ctx.user, ctx.move
  local idx = move and tonumber(move.index)
  if ctx.moveInst and ctx.moveInst.struggle and R.struggle and R.struggle.maxHpDivisor then
    local max = (user.mon.stats and user.mon.stats.hp) or user.mon.hp or 1
    return math.max(1, math.floor(max / R.struggle.maxHpDivisor))
  end
  -- wCurDamage after the hit: the HP taken (the old HP on an overkill), the
  -- raw figure when a substitute absorbed it (applyDamage returns both)
  local dealt = tonumber(ctx.totalDealt) or tonumber(ctx.rawDamage) or 0
  local div = (idx and R.thirds and (R.thirds[idx] or R.thirds[tostring(idx)])) or R.divisor or 4
  return math.max(1, math.floor(dealt / div))
end

-- ------------------------------------------------------- conditional boost
local STATUS_BITS = { PSN = 0x08, TOX = 0x88, BRN = 0x10, FRZ = 0x20, PAR = 0x40 }
local function statusByte(b)
  local s = b and b.mon and b.mon.status
  if not s then return 0 end
  if s == "SLP" then return tonumber(b.mon.sleepTurns or b.sleepTurns) or 1 end
  local v = STATUS_BITS[s] or 0
  if s == "PSN" and (b.toxicCounter or b.mon.toxic) then v = STATUS_BITS.TOX end
  return v
end
local function band(a, b)
  local r, bit = 0, 1
  a, b = math.floor(a), math.floor(b)
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then r = r + bit end
    a, b, bit = math.floor(a / 2), math.floor(b / 2), bit * 2
  end
  return r
end

function M.boostHolds(battle, user, target, move)
  local B = tables(battle, "boost131")
  local rec = B and B.moves and move and (B.moves[tonumber(move.index)] or B.moves[tostring(move.index)])
  if not rec then return false, nil end
  if rec.kind == "status" then
    -- BATTLE_VARS_STATUS ($0A) is the user's, _STATUS_OPP ($0B) the target's
    local who = (rec.var == 0x0A) and user or target
    return band(statusByte(who), rec.mask or 0xFF) ~= 0, rec
  elseif rec.kind == "noItem" then
    local m = user.mon
    return not (m.item or m.heldItem), rec
  elseif rec.kind == "hurtFirst" then
    -- HasOpponentDamagedUs: a damaging hit taken this turn from the foe,
    -- which therefore moved first
    return user.g4HitTurn == battle.turnCount and (user.g4HitBy == nil or user.g4HitBy == target)
           and target.actedTurn == battle.turnCount, rec
  elseif rec.kind == "switching" then
    return target.switchingOut and true or false, rec
  end
  return false, rec
end

M.full.CONDITIONAL_BOOST131_EFFECT = {
  powerMultiplier = function(ctx)
    local ok = M.boostHolds(ctx.battle, ctx.user, ctx.target, ctx.move)
    return ok and 2 or 1
  end,
}

-- ------------------------------------------------------- U-turn / Volt Switch
M.full.SWITCH_HIT131_EFFECT = {
  afterDamage = function(ctx, dealt)
    if (dealt or 0) <= 0 or ctx.user.mon.hp <= 0 then return end
    -- a wild foe that fainted ends the battle before the deferred switch
    if ctx.target.mon.hp <= 0 and ctx.battle.kind == "wild" then return end
    local G5 = require("src.battle.Gen5MoveEffects")
    if #G5.benchOf(ctx.battle, ctx.user) == 0 then return end
    G5.switchOut(ctx, false)
  end,
}

-- --------------------------------------------------------------- Sucker Punch
M.full.SUCKER_PUNCH131_EFFECT = {
  gate = function(ctx)
    local battle, target = ctx.battle, ctx.target
    -- CheckOpponentWentFirst
    if target.actedTurn == battle.turnCount then return false, failed() end
    local act = battle.turnActions and battle.turnActions.turn == battle.turnCount and battle.turnActions[target]
    if not act or act.special or not act.id then return false, failed() end
    if act.struggle then return true end
    local d = battle.data.moves[act.id]
    local cat = d and d.category and tostring(d.category):lower()
    if not d or cat == "status" or (cat == nil and (d.power or 0) == 0) then return false, failed() end
    return true
  end,
}

-- --------------------------------------------------------------- Toxic Spikes
M.primary.TOXIC_SPIKES131_EFFECT = function(battle, user, target)
  local T = tables(battle, "toxicSpikes131")
  local side = battle:sideOf(target)
  local layers = tonumber(side.toxicSpikes131) or 0
  if layers >= ((T and T.maxLayers) or 2) then return { failed() } end
  side.toxicSpikes131 = layers + 1
  return { fill(T and T.text, user, target) or Strings("%s side is\nspiked with poison!", displayName(target)) }
end

local function grounded(battle, b)
  -- round 135: Polished's CheckAirborne (Air Balloon, Iron Ball; src/battle/Gen2PolishedItems135.lua)
  local okP, pc = pcall(require("src.battle.Gen2PolishedItems135").grounded, battle, b)
  if okP and pc ~= nil then return pc end
  for _, t in ipairs(b.curTypes or {}) do if t == "FLYING" then return false end end
  local okA, A = pcall(require, "src.battle.Abilities")
  if okA and A.of and A.of(b) == "LEVITATE" then return false end
  return true
end

-- switch-in (BattleState:abilitySwitchIn): Toxic Spikes, Lava Pool
function M.onSwitchIn(battle, b)
  if not (b and b.mon and b.mon.hp > 0) then return end
  local side = battle:sideOf(b)
  if not side then return end
  -- POLISHED SpikesDamage_GotAbility.ToxicSpikes: airborne untouched; a
  -- Poison type soaks them up; else poisoned (two layers: badly)
  local layers = tonumber(side.toxicSpikes131) or 0
  if layers > 0 and grounded(battle, b) then
    local T = tables(battle, "toxicSpikes131")
    local poisonType = false
    for _, t in ipairs(b.curTypes or {}) do if t == "POISON" then poisonType = true end end
    if poisonType then
      side.toxicSpikes131 = nil
    elseif not b.mon.status then
      local SR = require("src.battle.StatusRegistry")
      local msgs = SR.inflict(battle, b, "PSN", { toxic = layers >= 2 or nil })
      if #msgs > 0 then
        local line = fill(T and (layers >= 2 and T.badly or T.poisoned), b, b)
        if line then battle:sayNext(line) else for _, m in ipairs(msgs) do battle:sayNext(m) end end
      end
    end
  end
  -- PRISM Lava Pool: not Fire / Flying, not the immune held effect, no
  -- Safeguard, not already statused -> burned
  if side.lavaPool131 and b.mon.hp > 0 and not b.mon.status then
    local L = tables(battle, "lavaPool131") or {}
    local immune = false
    for _, t in ipairs(b.curTypes or {}) do
      for _, n in ipairs(L.immuneTypes or {}) do if t == n then immune = true end end
    end
    local id = b.mon.item or b.mon.heldItem
    local def = id and battle.data.items and battle.data.items[id]
    if L.immuneHeld and def and tonumber(def.heldEffect) == L.immuneHeld then immune = true end
    if b.safeguardTurns then immune = true end
    if not immune then
      b.mon.status = "BRN"
      battle:sayNext(fill(L.burnText, b, b) or Strings("%s was burned!", displayName(b)))
    end
  end
end

-- ------------------------------------------------------------------- Bug Bite
M.full.BUG_BITE131_EFFECT = {
  afterDamage = function(ctx, dealt)
    if (dealt or 0) <= 0 then return end
    local battle, user, target = ctx.battle, ctx.user, ctx.target
    local T = tables(battle, "bugBite131")
    if not (T and T.items) or user.mon.hp <= 0 then return end
    local id = target.mon.item or target.mon.heldItem
    local def = id and battle.data.items and battle.data.items[id]
    local n = tonumber(def and def.index)
    if not (n and (T.items[n] or T.items[tostring(n)])) then return end
    -- the target's ability that keeps it (Sticky Hold)
    if T.blockAbility and version() == "polishedcrystal" then
      local okH, H = pcall(require, "src.battle.Gen2PolishedAbilityHooks")
      local okA, ab = false, nil
      if okH then okA, ab = pcall(H.abilityId, battle.data, target.mon) end
      if okA and tonumber(ab) == T.blockAbility then return end
    end
    -- the user eats it: the berry's own held effect (Gen2Berries125)
    local Bz = require("src.inventory.Gen2Berries125")
    local kind, amount = Bz.held(battle.data, def, user.mon)
    target.mon.item, target.mon.heldItem = nil, nil
    battle:sayNext(fill(T.text, user, target, def.name) or Strings("%s eats\n%s!", displayName(user), tostring(def.name)))
    local mon = user.mon
    if kind == "RESTORE_HP" then
      local max = (mon.stats and mon.stats.hp) or mon.hp
      local before = mon.hp
      mon.hp = math.min(max, mon.hp + (tonumber(amount) or 0))
      if mon.hp ~= before then battle:drainNext(user, mon.hp) end
    elseif kind == "CURE_STATUS" then
      mon.status = nil user.confusedTurns = nil
    elseif kind and kind:match("^CURE_") then
      local s = kind:sub(6)
      if s == "CONFUSION" then user.confusedTurns = nil
      elseif mon.status == s or (s == "PSN" and mon.status == "TOX") then mon.status = nil end
    elseif kind and user.stages and user.stages[kind:lower()] ~= nil then
      for _, line in ipairs(require("src.battle.MoveEffects").changeStage(battle, user, kind:lower(), 1, false)) do
        battle:sayNext(line)
      end
    end
  end,
}

-- --------------------------------------------------------------- Gyro Ball
local function speedOf(b, battle)
  return math.max(0, math.floor(require("src.battle.TurnOrder").effectiveSpeed(b, battle) or 0))
end

function M.gyroPower(battle, user, target)
  local G = tables(battle, "gyro131")
  if not G then return nil end
  local u, o = speedOf(user, battle), speedOf(target, battle)
  if u == 0 then return G.min or 1 end
  -- .scaledown_loop: both halved until the user's fits a byte
  while u > 255 do u, o = math.floor(u / 2), math.floor(o / 2) end
  if u == 0 then return G.min or 1 end
  local q = math.floor(o * G.mult / u)
  if q > 255 then return G.cap end
  if q == 0 then return G.min or 1 end
  if q >= (G.capCmp or (G.cap + 1)) then return G.cap end
  return q
end

local function withPower(ctx, power)
  local copy = {}
  for k, v in pairs(ctx.move) do copy[k] = v end
  copy.power = power
  return copy
end

M.full.GYRO_BALL131_EFFECT = {
  chooseDamage = function(ctx)
    local p = M.gyroPower(ctx.battle, ctx.user, ctx.target)
    local mv = p and withPower(ctx, p) or ctx.move
    return ctx.battle:computeDamage(ctx.user, ctx.target, mv, { rng = ctx.battle.rng })
  end,
}

-- ---------------------------------------------------------------- Low Kick
function M.weightOf(battle, mon)
  local L = tables(battle, "lowkick131")
  if not (L and mon) then return nil end
  local s = tonumber(tostring(mon.species or ""):match("(%d+)$"))
  if not s then return nil end
  local form = tonumber(mon.form)
  local w
  if form and L.forms and L.forms[s] then w = L.forms[s][form] end
  return w or (L.weight and L.weight[s])
end

function M.lowKickPower(battle, target)
  local L = tables(battle, "lowkick131")
  local w = L and M.weightOf(battle, target.mon)
  if not w then return nil end
  if L.halveAbility and version() == "polishedcrystal" then
    local okH, H = pcall(require, "src.battle.Gen2PolishedAbilityHooks")
    local okA, ab = false, nil
    if okH then okA, ab = pcall(H.abilityId, battle.data, target.mon) end
    if okA and tonumber(ab) == L.halveAbility then w = math.floor(w / 2) end
  end
  -- .loop2: walk while the row's weight is still >= the target's
  local power
  for _, r in ipairs(L.rows) do
    power = r.power
    if not (r.weight >= w) then return r.power end
  end
  return power
end

M.full.LOW_KICK131_EFFECT = {
  chooseDamage = function(ctx)
    local p = M.lowKickPower(ctx.battle, ctx.target)
    local mv = p and withPower(ctx, p) or ctx.move
    return ctx.battle:computeDamage(ctx.user, ctx.target, mv, { rng = ctx.battle.rng })
  end,
}

-- --------------------------------------------------------------- Trick Room
M.primary.TRICK_ROOM131_EFFECT = function(battle, user, target)
  local T = tables(battle, "trickRoom131") or {}
  battle.field = battle.field or {}
  if (battle.field.trickRoom or 0) > 0 then
    battle.field.trickRoom = 0
    return { fill(T.ended, user, target) or Strings("TRICK ROOM\nwore off.") }
  end
  battle.field.trickRoom = T.turns or 5
  return { fill(T.set, user, target) or Strings("%s set up\nTRICK ROOM!", displayName(user)) }
end

-- ------------------------------------------------------------- Final Chance
M.primary.FINAL_CHANCE131_EFFECT = function(battle, user, target)
  local F = tables(battle, "finalChance131") or {}
  -- fails while the user's perish count runs or it already can't escape
  if user.perishTurns or user.trapped then return { failed() } end
  user.perishTurns = F.count or 4
  user.trapped = true
  return { fill(F.text, user, target) or Strings("%s staked\neverything!", displayName(user)) }
end

-- ---------------------------------------------------------------- Lava Pool
M.primary.LAVA_POOL131_EFFECT = function(battle, user, target)
  local L = tables(battle, "lavaPool131") or {}
  local side = battle:sideOf(target)
  if side.lavaPool131 then return { Strings("It didn't affect\n%s!", displayName(target)) } end
  side.lavaPool131 = true
  return { fill(L.setText, user, target) or Strings("%s side is\ncovered in lava!", displayName(target)) }
end

-- --------------------------------------------------------------- Prism Spray
M.full.PRISM_SPRAY131_EFFECT = {
  chooseDamage = function(ctx)
    local S = tables(ctx.battle, "prismSpray131")
    local mv = ctx.move
    if S and S.types and #S.types > 0 then
      local t = S.types[ctx.battle.rng(1, #S.types)]
      mv = withPower(ctx, ctx.move.power)
      mv.type = t
      if S.category then mv.category = S.category end
      ctx.battle:sayNext(fill(S.text, ctx.user, ctx.target, t) or Strings("Now %s\ntype!", t))
    end
    return ctx.battle:computeDamage(ctx.user, ctx.target, mv, { rng = ctx.battle.rng })
  end,
}

-- ------------------------------------------------------------- Nature Power
function M.naturePowerMove(battle)
  local N = tables(battle, "naturePower131")
  if not N then return nil end
  local ow = battle.game and battle.game.overworld
  local def = ow and ow.map and ow.map.def
  local idx = def and def.tileset and N.byTileset and N.byTileset[def.tileset]
  if not idx then
    local g = def and tonumber(def.group)
    idx = (g and N.byGroup and (N.byGroup[g] or N.byGroup[tostring(g)])) or N.default
  end
  for id, m in pairs(battle.data.moves or {}) do
    if tonumber(m.index) == idx then return id, m end
  end
  return nil
end

M.full.NATURE_POWER131_EFFECT = {
  chooseDamage = function(ctx)
    local N = tables(ctx.battle, "naturePower131")
    local id, m = M.naturePowerMove(ctx.battle)
    local mv = ctx.move
    if m then
      mv = {}
      for k, v in pairs(m) do mv[k] = v end
      ctx.battle:sayNext(fill(N and N.text, ctx.user, ctx.target, m.name or id) or Strings("It became\n%s!", tostring(m.name or id)))
      ctx.battle.naturePower131 = id
    end
    return ctx.battle:computeDamage(ctx.user, ctx.target, mv, { rng = ctx.battle.rng })
  end,
}

-- into Gen3MoveEffects' tables, which MoveEffects merges (non-destructive)
function M.mergeInto(G3)
  for _, kind in ipairs({ "primary", "secondary", "full" }) do
    G3[kind] = G3[kind] or {}
    for id, v in pairs(M[kind]) do if G3[kind][id] == nil then G3[kind][id] = v end end
  end
  G3.accuracyChecked = G3.accuracyChecked or {}
  for id in pairs(M.accuracyChecked) do G3.accuracyChecked[id] = true end
end

return M
