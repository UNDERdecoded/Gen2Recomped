-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 119: the steps of BattleCommand_damagecalc round
-- 118 left on Crystal's rules, and the Life Orb's recoil.  The numbers are
-- field.polished.held119 (src/import/Gen2PolishedHeld119.lua); off Polished
-- Crystal, or on an older cache, every entry point leaves things alone.
--
--   STAT STAGES  on the PRODUCT, not the stat: the user's stage, then the
--                target's (its level mirrored), each one MultiplyAndDivide by
--                DoStatChangeMod's nibble pair -- 2/(2-n) lowered, (2+n)/2
--                raised.  A critical hit drops the user's LOWERED stage and
--                the target's RAISED one, nothing else; Unaware on the other
--                side drops the stage outright.  The two stats themselves are
--                halved together until both fit a byte (TruncateHL_BC).
--                Crystal's port applied the stage to the stat with its own
--                table and threw every stage away on a crit.
--   FLASH FIRE   x mod on the product, after the burn and before the crit,
--                for a move of the ROM's type while the user's flag is lit --
--                unless the target's ability is the one the code skips.  It
--                was applied after the type matchup.
--   METRONOME    the item's count: IncreaseMetronomeCount at the top of
--                DoMove -- the same move as last time (wPlayerSelectedMove)
--                counts up to the cap, any other move starts it over; not on
--                the turn a charged move is released, not for a called move,
--                and a Pokemon coming in starts from nothing.
--   LIFE ORB     after a move that did damage: the holder loses max HP / n
--                (not with Magic Guard, nor when Sheer Force cut the move's
--                extra effect), with the ROM's own line.  It never happened.
local M = {}

local function isPolished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get() == "polishedcrystal" or false
end

local function dataOf(data)
  if data then return data end
  local D = package.loaded["src.core.Data"]
  return type(D) == "table" and D or nil
end

local function tables(data)
  if not isPolished() then return nil end
  data = dataOf(data)
  local f = data and data.field
  local p = f and type(f.polished) == "table" and f.polished
  return p and p.held119 or nil
end
M.tables = tables

local function mul(d, md)
  md = tonumber(md)
  if not md then return d end
  local n, q = math.floor(md / 16), md % 16
  if q == 0 then return d end
  return math.floor(d * n / q)
end
M.mul = mul

local function abilityId(data, battler)
  if not battler or battler._pcAbilityOff then return 0 end
  local ok, H = pcall(require, "src.battle.Gen2PolishedAbilityHooks")
  if not ok then return 0 end
  return H.abilityId(data, battler.mon) or 0
end

-- ---------------------------------------------------------------------------
-- the stages
-- the rules, when they apply to this damage computation (round 118's product
-- path must be on: Damage.compute's pc118)
function M.stageRules(data)
  local t = tables(data)
  return t and t.stages or nil
end

-- DoStatChangeMod: the MultiplyAndDivide byte for a stat level
local function statMod(s, level)
  if level < s.neutral then return (s.low - level) % 256 end
  local v = (s.high + level) % 256
  return (v % 16) * 16 + math.floor(v / 16)
end
M.statMod = statMod

-- TruncateHL_BC: both halved (each floored at 1) until both fit a byte
function M.truncate(s, atk, dfn)
  if not (s and s.halve) then return nil end
  atk, dfn = math.max(0, math.floor(atk)), math.max(0, math.floor(dfn))
  for _ = 1, 16 do
    if atk <= 255 and dfn <= 255 then break end
    dfn = math.floor(dfn / 2) if dfn == 0 then dfn = 1 end
    atk = math.floor(atk / 2) if atk == 0 then atk = 1 end
  end
  return atk, dfn
end

-- ApplyAttackBoosts / ApplyDefenseBoosts on the product.  opts: atkStage,
-- defStage (-6..6), crit
function M.stageProduct(data, attacker, defender, product, opts)
  data = dataOf(data)
  local s = M.stageRules(data)
  if not s then return product end
  opts = opts or {}
  local un = s.unaware
  -- the user's stage, unless the target is Unaware
  local level = s.neutral + math.floor(tonumber(opts.atkStage) or 0)
  if not (un and abilityId(data, defender) == un) then
    if not (opts.crit and s.critDropsUserLow and level < s.neutral) then
      product = mul(product, statMod(s, level))
    end
  end
  -- the target's, mirrored, unless the user is Unaware
  level = s.neutral + math.floor(tonumber(opts.defStage) or 0)
  if not (un and abilityId(data, attacker) == un) then
    if not (opts.crit and s.critDropsTargetHigh and level >= s.neutral) then
      product = mul(product, statMod(s, s.mirror - level))
    end
  end
  return product
end

-- ---------------------------------------------------------------------------
-- Flash Fire
function M.flashFireOnProduct(data)
  local t = tables(data)
  return t and t.flashFire or nil
end

function M.flashFire(data, attacker, defender, move, product)
  data = dataOf(data)
  local ff = M.flashFireOnProduct(data)
  if not (ff and attacker and attacker.flashFire and move) then return product end
  local A = require("src.battle.Abilities")
  if A.normalizeType(move.type) ~= A.normalizeType(ff.type) then return product end
  if ff.blockAbility and abilityId(data, defender) == ff.blockAbility then return product end
  return mul(product, ff.mod)
end

-- ---------------------------------------------------------------------------
-- the Metronome's count (performMove, before anything else happens)
function M.onMove(battle, user, move, releasing)
  local t = tables(battle and battle.data)
  local m = t and t.metronome
  if not (m and user and move) then return end
  -- a Pokemon that came in starts over (SendOutPlayerMon / the enemy's
  -- switch clear the selected move)
  if user.pcMetronomeMon ~= user.mon then
    user.pcMetronomeMon, user.pcMetronomeMove, user.pcMetronomeCount = user.mon, nil, 0
  end
  -- CheckUserIsCharging: not on the turn a two-turn move lands
  if releasing then return end
  if user.pcMetronomeMove == move.id then
    local n = math.floor(tonumber(user.pcMetronomeCount) or 0)
    if n < (tonumber(m.cap) or 0) then user.pcMetronomeCount = n + 1 end
  else
    user.pcMetronomeMove, user.pcMetronomeCount = move.id, 0
  end
end

-- ---------------------------------------------------------------------------
-- the Life Orb (after a move that dealt damage; BattleState:shellBellDrain)
function M.lifeOrb(battle, user, dealt)
  local t = tables(battle and battle.data)
  local lo = t and t.lifeOrb
  if not (lo and user and user.mon and (tonumber(dealt) or 0) > 0) then return end
  if (tonumber(user.mon.hp) or 0) <= 0 then return end
  local data = battle.data
  local def = user.mon.item and data.items and data.items[user.mon.item]
  if not (type(def) == "table" and tonumber(def.heldEffect) == lo.effect) then return end
  if lo.magicGuard and abilityId(data, user) == lo.magicGuard then return end
  -- CheckSheerForceNegation: no end-of-move effects at all
  local ok, A116 = pcall(require, "src.battle.Gen2PolishedAbilities116")
  if ok and user.lastMove and A116.negatesSecondary(user, { id = user.lastMove }) then return end
  local max = (user.mon.stats and user.mon.stats.hp) or user.mon.hp
  local loss = math.floor(max / lo.divisor)
  if loss <= 0 then return end
  local name = user.isPlayer and user.name or ("Enemy " .. tostring(user.name))
  -- SubtractHPFromUser: the HP itself (never a substitute), the bar drained
  -- (the caller's faint check follows)
  local lost = math.min(loss, user.mon.hp)
  user.mon.hp = user.mon.hp - lost
  battle:drainNext(user, user.mon.hp)
  -- the ROM's line, its {USER} slot filled (from the game's text when the
  -- battle's own dataset view does not carry the label)
  local raw = lo.text and ((data.text or {})[lo.text]
    or (battle.game and battle.game.data and battle.game.data.text and battle.game.data.text[lo.text]))
  if type(raw) == "string" and raw:find("{USER}", 1, true) then
    -- (other tokens -- the line breaks the loader names -- are the text
    -- box's to draw)
    local line = raw:gsub("{USER}", function() return name end)
    battle:sayNext(line)
  elseif type(raw) == "string" and raw ~= "" then
    -- the loaded battle text keeps the line after the user's name (the
    -- leading `<USER>` line is left to the caller)
    battle:sayNext(name .. "\n" .. raw)
  else
    battle:sayNext(battle:romText(lo.text or "", "%s lost HP.", name))
  end
end

return M
