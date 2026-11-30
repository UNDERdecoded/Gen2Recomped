-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S STAT MODEL: SIX DVs, EFFORT VALUES, HYPER TRAINING.
--
-- The hack replaced Crystal's five stat-exp words (MON_STAT_EXP, ten bytes at
-- party offset $0B) with six one-byte EVs at the same offset, and widened the
-- two DV bytes to three -- one nibble a stat, HP included:
--
--     MON_DVS + 0   HP  << 4 | Atk
--     MON_DVS + 1   Def << 4 | Spe
--     MON_DVS + 2   SAt << 4 | SDf
--     MON_DVS + 3   personality: shiny | ability | nature (low five bits)
--
-- CalcPkmnStatC (14:$4dda), c = 1 HP .. 6 Sp.Def, b = the caller's flags
-- (bit 0 "use EVs", bits 7..2 GetHyperTraining's six stats, HP first):
--
--     DV  = 15 when wInitialOptions bit 3 (perfect stats) is on, or the
--           stat's hyper-training bit is set (`rlca` c times, carry);
--           else the nibble above
--     EV  = [MON_EVS - 1 + c] when b bit 0 and wInitialOptions2 & 3 (EV mode
--           NONE / ALL / MODERN) is not NONE; else 0
--     x   = (base + DV) * 2 + 1 + EV / 4      (`sla e / inc e / rl d`)
--     s   = x * level / 100, + level + 10 for HP, + 5 otherwise, capped 999
--     s   = s * GetNatureStatMultiplier(nature, c) / 10    (Gen2PolishedNature)
--
-- In the port a Polished mon keeps the same three blocks the cartridge does:
--   mon.dvs      all six DVs by stat key (`special` stays an alias of spatk
--                so the older Gen 2 readers still see a Special DV)
--   mon.statExp  THE EV BLOCK -- the slot the hack reused -- by the same six
--                keys, 0..255, plus `hyper`, GetHyperTraining's bits 7..2
--                (stored on the cartridge beside the nickname, here beside
--                the EVs they ride into CalcPkmnStatC with)
-- A six-key `dvs` (one carrying `spdef`) is what routes Stats.calc here, and
-- only when the running cartridge is Polished Crystal and its import carries
-- the tables below (field.polished.stats110) -- Gold, Silver, Crystal and
-- Prism mons never carry `spdef` and never reach this file.
--
-- Every table comes from the player's ROM (src/import/Gen2PolishedStatTables):
-- the option defaults, the base-data EV yields, LegendaryMons, the trainer
-- class DV/EV rows, the held-item effects GiveBattleEVs tests.  The numbers
-- left in here are the routines' own arithmetic.

local M = {}

-- c = 1..6, the hack's stat order
M.KEYS = { "hp", "attack", "defense", "speed", "spatk", "spdef" }

local floor = math.floor

local function loadedData()
  local Data = package.loaded["src.core.Data"]
  return type(Data) == "table" and Data or nil
end

-- the imported tables, or nil (an older cache, any other cartridge)
function M.tables(data)
  data = data or loadedData()
  local f = data and data.field
  local p = type(f) == "table" and f.polished or nil
  local t = type(p) == "table" and p.stats110 or nil
  return type(t) == "table" and t or nil
end

function M.active(data)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV and GV.get and GV.get() == "polishedcrystal") then return false end
  return M.tables(data) ~= nil
end

-- wInitialOptions / wInitialOptions2 as DefaultOptions sets them (the port has
-- no initial-options screen, so the cartridge's defaults are the options)
function M.options(data)
  local t = M.tables(data)
  local o = t and t.options or {}
  local one, two = tonumber(o.initial) or 0, tonumber(o.initial2) or 0
  return {
    perfect = floor(one / 8) % 2 == 1,      -- PERFECT_IVS_OPT
    evMode = two % 4,                       -- 0 none, 1 all, 2 modern
  }
end

-- MODERN EVs: a 510 total (GetEVTotal's -511 / FixEVOverflow)
function M.modern(data) return M.options(data).evMode == 2 end

function M.isSix(dvs) return type(dvs) == "table" and dvs.spdef ~= nil end

local function bit(v, n) return floor((tonumber(v) or 0) / 2 ^ n) % 2 == 1 end

-- three DV bytes -> the six-key block
function M.fromBytes(b1, b2, b3)
  b1, b2, b3 = tonumber(b1) or 0, tonumber(b2) or 0, tonumber(b3) or 0
  local d = {
    hp = floor(b1 / 16) % 16, attack = b1 % 16,
    defense = floor(b2 / 16) % 16, speed = b2 % 16,
    spatk = floor(b3 / 16) % 16, spdef = b3 % 16,
  }
  d.special = d.spatk
  return d
end

function M.toBytes(dvs)
  local d = dvs or {}
  local function n(k) return (tonumber(d[k]) or 0) % 16 end
  return n("hp") * 16 + n("attack"), n("defense") * 16 + n("speed"),
         n((d.spatk ~= nil) and "spatk" or "special") * 16 + n((d.spdef ~= nil) and "spdef" or "special")
end

function M.blankEVs()
  return { hp = 0, attack = 0, defense = 0, speed = 0, spatk = 0, spdef = 0 }
end

local function speciesIndex(def)
  if type(def) ~= "table" then return nil end
  return tonumber(def.index) or tonumber(tostring(def.id or ""):match("(%d+)%s*$"))
end

-- ApplyLegendaryDVs (0F:$661b): a species on LegendaryMons draws BattleRandom
-- until exactly three of its top six bits are set, and those three DVs become
-- 15 -- bit 7 HP .. bit 2 Sp.Def
function M.isLegendary(def, data)
  local t = M.tables(data)
  local i = speciesIndex(def)
  return t and t.legendary and i and t.legendary[i] == true or false
end

local function popTop6(r)
  local n = 0
  for b = 2, 7 do if bit(r, b) then n = n + 1 end end
  return n
end

function M.applyLegendary(dvs, rng)
  rng = rng or love.math.random
  local r
  repeat r = rng(0, 255) until popTop6(r) == 3
  for c, key in ipairs(M.KEYS) do
    if bit(r, 8 - c) then dvs[key] = 15 end
  end
  dvs.special = dvs.spatk
  return dvs
end

-- TryAddMonToParty.random_dvs: three Random bytes, then ApplyLegendaryDVs
function M.randomDVs(rng, def, data)
  rng = rng or love.math.random
  local d = M.fromBytes(rng(0, 255), rng(0, 255), rng(0, 255))
  if def and M.isLegendary(def, data) then M.applyLegendary(d, rng) end
  return d
end

-- the six DVs of a mon that may still carry the classic four (a save from
-- before this model): HP kept, Sp.Atk and Sp.Def both the old Special DV
function M.dvsOf(dvs)
  dvs = type(dvs) == "table" and dvs or {}
  if dvs.spdef ~= nil then return dvs end
  local d = {}
  for _, k in ipairs(M.KEYS) do d[k] = tonumber(dvs[k]) or 0 end
  d.spatk = tonumber(dvs.special) or 0
  d.spdef = tonumber(dvs.special) or 0
  d.special = d.spatk
  return d
end

-- FixPlayerEVs (14:$4d5a), MODERN only: over 510, every EV is first rounded
-- down to a multiple of four; still over, four comes off each non-zero EV in
-- turn, HP first, until the total fits
function M.total(evs)
  local s = 0
  for _, k in ipairs(M.KEYS) do s = s + (tonumber(evs[k]) or 0) end
  return s
end

function M.fixEVs(evs, data)
  if not (type(evs) == "table" and M.modern(data)) then return evs end
  if M.total(evs) <= 510 then return evs end
  for _, k in ipairs(M.KEYS) do evs[k] = floor((tonumber(evs[k]) or 0) / 4) * 4 end
  local guard = 0
  while M.total(evs) > 510 and guard < 1000 do
    guard = guard + 1
    for _, k in ipairs(M.KEYS) do
      if (evs[k] or 0) > 0 then evs[k] = evs[k] - 4 end
      if M.total(evs) <= 510 then break end
    end
  end
  return evs
end

-- the EV block of a mon that may still carry classic stat exp: stat exp
-- counted as ceil(sqrt) -- the quarter of which is exactly what Crystal's
-- CalcStat added -- so a mon raised before this model keeps its stats
function M.evsOf(statExp)
  statExp = type(statExp) == "table" and statExp or {}
  if statExp.spdef ~= nil then return statExp end
  local function conv(v)
    v = tonumber(v) or 0
    return math.min(252, math.ceil(math.sqrt(math.max(0, v))))
  end
  local e = {
    hp = conv(statExp.hp), attack = conv(statExp.attack), defense = conv(statExp.defense),
    speed = conv(statExp.speed), spatk = conv(statExp.special), spdef = conv(statExp.special),
  }
  return e
end

-- turns a mon's blocks into the six-key ones in place (before EVs are added
-- to it, or a hyper-training bit set)
function M.upgrade(mon, data)
  if type(mon) ~= "table" then return mon end
  if not M.isSix(mon.dvs) then mon.dvs = M.dvsOf(mon.dvs) end
  if not (type(mon.statExp) == "table" and mon.statExp.spdef ~= nil) then
    mon.statExp = M.fixEVs(M.evsOf(mon.statExp), data)
  end
  return mon
end

function M.multiplier(nature, c)
  return require("src.pokemon.Gen2PolishedNature").multiplier(nature, c)
end

-- CalcPkmnStats with b = hyper | 1, the whole block
function M.calc(def, level, dvs, evs, nature, data)
  local o = M.options(data)
  local base = (type(def) == "table" and def.baseStats) or {}
  dvs = M.dvsOf(dvs)
  evs = type(evs) == "table" and evs or {}
  local hyper = tonumber(evs.hyper) or 0
  level = tonumber(level) or 1
  local useEVs = o.evMode ~= 0
  local out = {}
  for c, key in ipairs(M.KEYS) do
    local dv
    if o.perfect or bit(hyper, 8 - c) then
      dv = 15
    else
      dv = (tonumber(dvs[key]) or 0) % 16
    end
    local ev = useEVs and (tonumber(evs[key]) or 0) or 0
    local x = ((tonumber(base[key]) or 0) + dv) * 2 + 1 + floor(ev / 4)
    local s = floor(x * level / 100)
    if c == 1 then s = s + level + 10 else s = s + 5 end
    if s > 999 then s = 999 end
    out[key] = floor(s * M.multiplier(nature, c) / 10)
  end
  out.special = out.spatk
  return out
end

-- UpdatePkmnStats (03:$5d89): recalculates and moves the current HP by what
-- the maximum moved; a fainted mon stays at 0, one pushed to 0 or below is 1
function M.recalc(mon, data)
  if type(mon) ~= "table" then return mon end
  data = data or loadedData()
  local def = data and data.pokemon and data.pokemon[mon.species]
  if not def then return mon end
  local okF, Forms = pcall(require, "src.pokemon.Gen4Forms")
  if okF and Forms and Forms.definition then
    local d2 = Forms.definition(data, mon)
    if d2 then def = d2 end
  end
  if M.active(data) then M.upgrade(mon, data) end
  local oldMax = mon.stats and tonumber(mon.stats.hp) or nil
  mon.stats = require("src.pokemon.Stats").calc(def, mon.level or 1, mon.dvs, mon.statExp, nil, mon.pcNature)
  local hp = tonumber(mon.hp)
  if hp == nil or oldMax == nil then
    mon.hp = mon.stats.hp
  elseif hp > 0 then
    hp = hp + (mon.stats.hp - oldMax)
    mon.hp = hp <= 0 and 1 or math.min(hp, mon.stats.hp)
  end
  return mon
end

-- ---------------------------------------------------------------------------
-- GiveBattleEVs (0F:$6bf4): every participant gets the defeated species'
-- yield in full (two bits a stat in wBaseEVYield1/2, HP first), then
--   + 8 for a power item naming that stat,
--   x 2 with Pokerus (MON_PKRUS & $0F), x 2 with Macho Brace,
-- capped at 252 a stat, and in MODERN mode trimmed so the six stay in 510
-- (FixEVOverflow: the stat just raised gives the overflow back)
-- ---------------------------------------------------------------------------
local function heldEffect(data, mon)
  local item = mon and mon.item
  local d = item and data and data.items and data.items[item]
  return d and tonumber(d.heldEffect) or nil
end

function M.yieldOf(def, data)
  local t = M.tables(data)
  local i = speciesIndex(def)
  local y = t and t.evYield and i and t.evYield[i]
  if type(y) ~= "table" then return nil end
  return y
end

function M.giveBattleEVs(data, mon, defeatedDef)
  local t = M.tables(data)
  local y = M.yieldOf(defeatedDef, data)
  if not (t and y and type(mon) == "table") then return false end
  M.upgrade(mon, data)
  local evs = mon.statExp
  local items = t.evItems or {}
  local eff = heldEffect(data, mon)
  local double = eff ~= nil and eff == items.double
  local power = eff ~= nil and items.power and items.power[eff] or nil
  local pkrs = (tonumber(mon.pokerus) or 0) % 16 ~= 0
  for c, key in ipairs(M.KEYS) do
    local a = tonumber(y[c]) or 0
    if power == c then a = a + 8 end
    if pkrs then a = a * 2 end
    if double then a = a * 2 end
    local v = (tonumber(evs[key]) or 0) + a
    if v >= 253 then v = 252 end   -- `jr c, .ev_overflow` / `cp 253`
    evs[key] = v
    if M.modern(data) then
      local over = M.total(evs) - 510
      if over > 0 then evs[key] = (evs[key] - over) % 256 end
    end
  end
  return true
end

-- CheckEVCap (03:$6795): how much of `want` the stat can still take -- 252
-- a stat, and in MODERN mode no more than 510 less the other five
function M.evRoom(mon, c, want, data)
  local evs = mon.statExp or {}
  local others = 0
  for i, k in ipairs(M.KEYS) do
    if i ~= c then others = others + (tonumber(evs[k]) or 0) end
  end
  local max = 252
  if M.modern(data) and others >= 258 then max = (252 - (others - 258) % 256) % 256 end
  local room = (max - (tonumber(evs[M.KEYS[c]]) or 0)) % 256
  if room < want then return room end
  return want
end

-- VitaminEffect (03:$6757): FixPlayerEVsAndStats, then +10 EVs (or what the
-- cap leaves) to the item's stat -- its item param, 0 HP .. 5 Sp.Def -- and
-- the stats recalculated.  Answers the amount added; 0 is "won't have any
-- effect".
function M.vitamin(data, mon, param, amount)
  local c = (tonumber(param) or -1) + 1
  if c < 1 or c > 6 or type(mon) ~= "table" then return 0 end
  M.upgrade(mon, data)
  M.fixEVs(mon.statExp, data)
  local add = M.evRoom(mon, c, tonumber(amount) or 10, data)
  if add == 0 then return 0 end
  local key = M.KEYS[c]
  mon.statExp[key] = ((tonumber(mon.statExp[key]) or 0) + add) % 256
  M.recalc(mon, data)
  return add
end

-- LowerEVBerry (03:$6720): no effect only when the EV is already 0 AND the
-- happiness is maxed; otherwise the EV drops by 10 (not below 0) and the
-- stats are recalculated (the happiness rise is the caller's)
function M.lowerEV(data, mon, param, amount)
  local c = (tonumber(param) or -1) + 1
  if c < 1 or c > 6 or type(mon) ~= "table" then return false end
  M.upgrade(mon, data)
  local key = M.KEYS[c]
  local cur = tonumber(mon.statExp[key]) or 0
  if cur == 0 and (tonumber(mon.happiness) or 0) >= 255 then return false end
  mon.statExp[key] = math.max(0, cur - (tonumber(amount) or 10))
  M.recalc(mon, data)
  return true
end

-- ---------------------------------------------------------------------------
-- HYPER TRAINING (Special_HyperTrain, 03:$5ae3).  `c` 1..6 is the stat the
-- 2D menu picked.  MODERN mode wants the mon at level 50 or more; the other
-- modes want that stat's EV maxed (252).  Answers "ok" or why not.
-- ---------------------------------------------------------------------------
function M.hyperTrain(data, mon, c)
  local t = M.tables(data) or {}
  local h = t.hyper or {}
  if type(mon) ~= "table" or not M.KEYS[c] then return "nope" end
  if mon.isEgg or mon.egg then return "egg" end
  if M.modern(data) then
    if (tonumber(mon.level) or 0) < (tonumber(h.minLevel) or 0) then return "levels" end
  else
    local evs = mon.statExp or {}
    local cur = tonumber(evs[M.KEYS[c]]) or tonumber(M.evsOf(evs)[M.KEYS[c]]) or 0
    if cur < 252 then return "effort" end
  end
  M.upgrade(mon, data)
  local mask = 2 ^ (8 - c)
  local hy = tonumber(mon.statExp.hyper) or 0
  if bit(hy, 8 - c) then return "already" end
  mon.statExp.hyper = hy + mask
  M.recalc(mon, data)
  return "ok"
end

-- ---------------------------------------------------------------------------
-- TRAINER MONS (GetTrainerEVsDVsAndPersonality 09:$6f47, ReadTrainerParty
-- 07:$4000).  The class row gives one EV for all six (a third of it in
-- MODERN mode, DivideModernEVs), three DV bytes, and the personality is
-- ability bits only -- nature 0, neutral.  A party slot may override the DVs
-- (a DVSpreads row), the personality byte, or the EVs (an EVSpreads row,
-- which outside MODERN mode becomes half its total for every stat, at most
-- 252 -- WriteTrainerEVs).
-- ---------------------------------------------------------------------------
function M.trainerMon(data, mon, classIndex, slot)
  local t = M.tables(data)
  if not (t and type(mon) == "table") then return false end
  local row = t.trainerClass and t.trainerClass[tonumber(classIndex) or -1]
  local modern = M.modern(data)
  local evs = M.blankEVs()
  local dv1, dv2, dv3 = 0, 0, 0
  if type(row) == "table" then
    local e = tonumber(row[1]) or 0
    if modern then e = floor(e / 3) end
    for _, k in ipairs(M.KEYS) do evs[k] = e end
    dv1, dv2, dv3 = row[2] or 0, row[3] or 0, row[4] or 0
  end
  slot = type(slot) == "table" and slot or {}
  if type(slot.pcDvs) == "table" then dv1, dv2, dv3 = slot.pcDvs[1], slot.pcDvs[2], slot.pcDvs[3] end
  local nature = 0
  if slot.pcPersonality then nature = (tonumber(slot.pcPersonality) or 0) % 32 end
  if type(slot.pcEvs) == "table" then
    for c, k in ipairs(M.KEYS) do evs[k] = tonumber(slot.pcEvs[c]) or 0 end
    if not modern then
      local half = floor(M.total(evs) / 2)
      if half >= 253 then half = 252 end
      for _, k in ipairs(M.KEYS) do evs[k] = half end
    end
  end
  mon.dvs = M.fromBytes(dv1, dv2, dv3)
  mon.statExp = evs
  mon.pcNature = nature < 25 and nature or nil
  if slot.pcPersonality then mon.pcPersonality = slot.pcPersonality end
  local def = data and data.pokemon and data.pokemon[mon.species]
  local okF, Forms = pcall(require, "src.pokemon.Gen4Forms")
  if okF and Forms and Forms.definition then def = Forms.definition(data, mon) or def end
  if def then
    mon.stats = M.calc(def, mon.level or slot.level or 1, mon.dvs, mon.statExp, mon.pcNature, data)
    mon.hp = mon.stats.hp
  end
  return true
end

return M
