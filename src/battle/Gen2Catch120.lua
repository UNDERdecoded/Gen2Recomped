-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 120: each cartridge's own catch.  Until now every Gen 2 ball
-- went through Gen 1's ItemUseBall (src/battle/Catching.lua) -- a different
-- formula, no Kurt balls at all, and Gen 1's four miss texts.  The rules are
-- field.gen2RomTables.catch120 (src/import/Gen2Battle120.lua); on an older
-- cache, or with a mod on the catch.rate hook, nothing here runs.
--
--   GOLD / SILVER / CRYSTAL  PokeBallEffect: the ball's routine on the catch
--     rate (Ultra x2, Great / Park x1.5, Heavy by its weight table, Lure x3
--     when fishing, Moon x4, Love x8, Fast x4, Level x2 / x4 / x8), then
--     (rate * (3 maxHP - 2 HP)) / 3 maxHP in the cartridge's byte arithmetic
--     (both HP terms quartered past 255, only the low bytes kept), +10 for
--     sleep or freeze -- and nothing for burn, poison or paralysis, the
--     `and a` that tests an already-masked byte -- then the held-item step
--     that looks the VALUE up as an item number, and `Random <= value`.  The
--     Level Ball skips the HP and status steps (`cp LEVEL_BALL / jp z,
--     .skip_hp_calc`).  The ROM's own quirks come with the routines: the
--     Moon Ball's `inc hl` x3 lands past the evolution's item (no species
--     qualifies), the Love Ball wants the SAME gender, the Fast Ball reads
--     three bytes of its list, Crystal's Heavy Ball takes three species'
--     weights from the wrong bank.  The wobbles come off GetPokeBallWobble's
--     table only when the ball failed.
--   POLISHED CRYSTAL  GetModifiedCaptureRate: (3 maxHP - 2 HP) x ball x rate
--     x status / 3, over the max HP halved below 256, in MultiplyAndDivide
--     steps; a top byte left over means caught.  CheckCriticalCapture (the
--     owned count against the thresholds, the Catch Charm), then four shake
--     checks (one after a critical capture's free wobble).
--   PRISM  CalculateModifiedCatchRate: the same shape with Prism's balls (x2,
--     x1.5, Repeat x6, Dusk x3.5, Quick x5, Timer, Fast, Dive), sleep / freeze
--     x2, the other three x1.5, the park's x1.5 LAST, caught past 255;
--     IsCriticalCapture off the caught flags; three 16-bit shake checks
--     (one when critical).
--
-- The park x3/2 of round 119 (src/battle/Gen2Prism119.lua) is the Prism
-- tail here; its rate rewrite is not used by this path.
local M = {}

local function rulesOf(data)
  local f = data and data.field
  local t = f and f.gen2RomTables
  return t and t.catch120 or nil
end
M.rulesOf = rulesOf

local floor, min = math.floor, math.min

local function speciesNumber(s)
  if type(s) == "number" then return s end
  return tonumber(tostring(s or ""):match("(%d+)$"))
end

local function inList(list, v)
  for _, x in ipairs(list or {}) do if x == v then return true end end
  return false
end

local function cap(v) return v > 255 and 255 or v end

-- ----------------------------------------------------------------- GSC
local function gscBall(rec, b, c)
  local k = rec.kind
  if k == "double" then return cap(b * 2) end
  if k == "half" then return cap(b + floor(b / 2)) end
  if k == "heavy" then
    local w = rec.weight and rec.weight[c.species]
    if not w then return b end
    if w < rec.light then
      b = b - rec.lightSub
      return b < 0 and rec.floor or b
    end
    for _, row in ipairs(rec.rows or {}) do
      if w < row[1] then return cap(b + row[2]) end
    end
    return b
  end
  if k == "lure" then return c.fishing and cap(b * (rec.num or 3)) or b end
  if k == "moon" then return inList(rec.species, c.species) and cap(b * (rec.num or 4)) or b end
  if k == "fast" then return inList(rec.species, c.species) and cap(b * (rec.num or 4)) or b end
  if k == "love" then
    if c.species ~= c.playerSpecies then return b end
    local g1, g2 = c.playerGender, c.gender
    if not (g1 and g2) or g1 == "none" or g2 == "none" then return b end
    if (g1 == g2) ~= (rec.sameGender == true) then return b end
    return cap(b * (rec.num or 8))
  end
  if k == "level" then
    local pl, el = c.playerLevel or 0, c.level or 0
    for _ = 1, 3 do
      if el >= pl then return b end
      b = b * 2
      if b > 255 then return 255 end
      pl = floor(pl / 2)
    end
    return b
  end
  return b
end

-- returns caught, wobbles shown, miss text index (0..3)
function M.gsc(R, item, c, rng)
  if R.master and item == R.master then return true, 3, nil end
  local b = c.rate or 0
  local rec = R.balls and R.balls[item]
  if rec then b = gscBall(rec, b, c) end
  local final
  if R.skipHP and item == R.skipHP then
    final = b
  else
    local bc = (c.hp * 2) % 65536
    local de = (c.maxHP * 3) % 65536
    local cl
    if floor(de / 256) ~= 0 then
      de, bc = floor(de / 4), floor(bc / 4)
      cl = bc % 256
      if cl == 0 then cl = 1 end
    else
      cl = bc % 256
    end
    local e = de % 256
    local q = e == 0 and 255 or floor(b * ((e - cl) % 256) / e)
    local a = q % 256
    if a == 0 then a = 1 end
    local hpStep = a
    local st = c.status
    if st == "SLP" or st == "FRZ" then a = cap(a + (R.statusAdd or 0)) else a = cap(a + (R.otherAdd or 0)) end
    -- the item numbered by the value so far, as GetItemHeldEffect reads it
    if R.held and c.itemByIndex then
      local it = c.itemByIndex(hpStep)
      if it and tonumber(it.heldEffect) == R.held.effect then a = cap(a + (tonumber(it.heldParam) or 0)) end
    end
    final = a
  end
  if rng(0, 255) <= final then return true, 3, nil, final end
  local n = 0
  for _ = 1, 3 do
    local chance = 255
    for _, row in ipairs(R.wobble or {}) do
      if row[1] >= final then chance = row[2] break end
    end
    if rng(0, 255) < chance then n = n + 1 else break end
  end
  return false, n, n, final
end

-- ------------------------------------------------------------- Polished
local P24 = 16777216
local function pcRate(R, item, c, rec)
  if R.tutorial and c.battleType == R.tutorial then return 255 end
  if R.master and item == R.master then return 255 end
  local P = ((c.maxHP * 3) - (c.hp * 2)) % 65536
  local rate = c.rate or 0
  local function mul(n) P = (P % P24) * n end
  local function mad(n, d) mul(n) P = floor(P / math.max(1, d)) end
  if rec then
    local k = rec.kind
    if k == "mad" then mad(rec.num, rec.den)
    elseif k == "level" then
      local pl, el = c.playerLevel or 0, c.level or 0
      for _ = 1, 3 do
        if el >= pl then break end
        mad(rec.num, rec.den)
        pl = floor(pl / 2)
      end
    elseif k == "lure" then if c.fishing then mad(rec.num, rec.den) end
    elseif k == "moon" then if inList(rec.species, c.species) then mad(rec.num, rec.den) end
    elseif k == "love" then
      if c.species == c.playerSpecies and c.oppositeGender then mad(rec.num, rec.den) end
    elseif k == "fast" then if (c.baseSpeed or 0) >= rec.baseSpeed then mad(rec.num, rec.den) end
    elseif k == "heavy" then
      local w = rec.weight and rec.weight[c.species]
      if w then
        if w < rec.light then
          rate = rate - rec.lightSub
          if rate < 0 then rate = rec.floor end
        else
          for _, row in ipairs(rec.rows or {}) do
            if row[1] >= w then rate = cap(rate + row[2]) break end
          end
        end
      end
    elseif k == "repeat" then if c.caughtBefore then mad(rec.num, rec.den) end
    elseif k == "timer" then
      local a = ((c.pcTurns or 1) - 1) % 256
      a = (a * rec.step + rec.add) % 256
      if a >= rec.cap then a = rec.cap end
      mul(a)
      mad(rec.num, rec.den)
    elseif k == "nest" then
      if (c.level or 0) < rec.below then
        mul((rec.base - (c.level or 0)) % 256)
        mad(rec.num, rec.den)
      end
    elseif k == "net" then
      if (c.type1 and rec.types[c.type1]) or (c.type2 and rec.types[c.type2]) then mad(rec.num, rec.den) end
    elseif k == "dive" then if c.surfing or c.fishing then mad(rec.num, rec.den) end
    elseif k == "quick" then if (c.pcTurns or 1) == rec.turn then mad(rec.num, rec.den) end
    elseif k == "dusk" then
      if c.environment == rec.environment or (c.timeBit and rec.timeBits[c.timeBit]) then mad(rec.num, rec.den) end
    elseif k == "dream" then if c.status == "SLP" then mad(rec.num, rec.den) end
    end
  end
  mul(rate)
  if P >= P24 then return 255 end
  local st = c.status
  local s = R.status
  if st == "FRZ" then mad(s.frz[1], s.frz[2])
  elseif st == "PAR" or st == "BRN" or st == "PSN" or st == "TOX" then mad(s.other[1], s.other[2])
  elseif st == "SLP" then mad(s.slp[1], s.slp[2]) end
  if P >= P24 then return 255 end
  mad(R.final[1], R.final[2])
  local m = c.maxHP
  while m >= 256 do
    m = floor(m / 2)
    mad(1, 2)
  end
  P = floor(P / math.max(1, m))
  if floor(P / 256) % 65536 ~= 0 then return 255 end
  local a = P % 256
  return a == 0 and 1 or a
end

function M.polished(R, item, c, rng)
  local rec = R.balls and R.balls[item]
  local final = pcRate(R, item, c, rec)
  -- CheckCriticalCapture
  local crit = false
  local C = R.critical
  if C then
    local d = 0
    for _, t in ipairs(C.thresholds or {}) do if t < (c.owned or 0) then d = d + 1 end end
    local div = c.catchCharm and C.charmDiv or C.div
    local v = floor(final * d / math.max(1, div)) % 256
    crit = rng(0, 255) < v
  end
  -- GetPokeBallWobble
  local function chance()
    local pick = 0
    for _, row in ipairs(R.wobble or {}) do
      if row[1] == final then return row[2] end
      if row[1] > final then return pick end
      pick = row[2]
    end
    return pick
  end
  local count, shown = 0, 0
  if crit then count, shown = 3, 1 end
  for _ = 1, 6 do
    if final ~= 255 and not (rng(0, 255) < chance()) then
      return false, shown, count, final, crit
    end
    count = count + 1
    if count >= 4 then return true, shown, nil, final, crit end
    shown = shown + 1
  end
  return true, shown, nil, final, crit
end

-- ---------------------------------------------------------------- Prism
function M.prism(R, item, c, rng)
  if R.master and item == R.master then return true, 3, nil, 255, false end
  local P = (((c.maxHP * 3) - (c.hp * 2)) % 65536) * (c.rate or 0)
  local function mul(n) P = (P % P24) * n end
  local function half() P = (P + floor(P / 2)) % 4294967296 end
  local function div(d) P = floor(P / math.max(1, d)) end
  local rec = R.balls and R.balls[item]
  if rec then
    local k = rec.kind
    if k == "half" then half()
    elseif k == "mul" then mul(rec.num)
    elseif k == "repeat" then if c.caughtBefore then mul(rec.num) end
    elseif k == "dusk" then
      if (c.environment and rec.environments[c.environment]) or (c.todIndex or 0) >= rec.nightFrom then
        mul(rec.num) div(rec.den)
      end
    elseif k == "timer" then
      local t = c.turns or 0
      if t >= rec.cap then mul(rec.max) else mul(t + rec.add) div(rec.den) end
    elseif k == "fast" then if (c.baseSpeed or 0) >= rec.baseSpeed then mul(rec.num) end
    elseif k == "quick" then if (c.turns or 0) == rec.turn then mul(rec.num) end
    elseif k == "dive" then if c.fishing or c.surfing then mul(rec.num) end
    end
  end
  div((c.maxHP * 3) % 65536)
  local st = c.status
  if st == "SLP" or st == "FRZ" then mul(2) end
  if st == "PSN" or st == "TOX" or st == "BRN" or st == "PAR" then half() end
  if R.parkTail and c.park then half() end
  local guaranteed = floor(P / 256) % 16777216 ~= 0
  local X = P % 256
  if X == 0 then X = 1 end
  -- IsCriticalCapture
  local crit = false
  local C = R.critical
  if C then
    local m = 0
    local n = c.caughtBits or 0
    if n >= 255 then m = C.all or 0
    else for _, t in ipairs(C.thresholds or {}) do if n >= t then m = m + 1 else break end end end
    if m > 0 then
      local v = floor(X * m / math.max(1, C.div)) % 256
      if v > 0 then crit = rng(0, 255) < v end
    end
  end
  -- GetPokeBallWobble: checks until the count reaches the limit
  local limit = crit and (R.critChecks or 2) or (R.checks or 4)
  local T = R.wobble16 and R.wobble16[X] or 65535
  local count = 0
  for _ = 1, 8 do
    count = count + 1
    if count >= limit then return true, count - 1, nil, X, crit end
    if not guaranteed then
      local r16 = rng(0, 255) * 256 + rng(0, 255)
      if r16 >= T then return false, count - 1, count - 1, X, crit end
    end
  end
  return true, count - 1, nil, X, crit
end

-- --------------------------------------------------------------- battle
local function owned(save)
  local dex = save and save.pokedex
  local n = 0
  for sp, v in pairs(dex and dex.owned or {}) do
    if v then n = n + 1 end
  end
  return n
end

local function caughtBits(save)
  local dex = save and save.pokedex
  local n = 0
  for sp, v in pairs(dex and dex.owned or {}) do
    local k = speciesNumber(sp)
    if v and k and k >= 1 and k <= 256 then n = n + 1 end
  end
  return n
end

local function typeId(data, name)
  local t = data and data.constants and data.constants.types
  return t and name and tonumber(t[name]) or nil
end

function M.context(battle, ball)
  local data, game = battle.data, battle.game
  local save = game and game.save
  local ow = game and game.overworld
  local enemy, player = battle.enemy, battle.player
  local mon, pmon = enemy.mon, player and player.mon
  local def = enemy.def or {}
  local ok, fdef = pcall(function() return require("src.pokemon.Gen4Forms").definition(data, mon) end)
  if ok and type(fdef) == "table" then def = fdef end
  local items = data.items or {}
  local byIndex
  local Pokemon = require("src.pokemon.Pokemon")
  local c = {
    rate = tonumber(def.catchRate) or tonumber((enemy.def or {}).catchRate) or 0,
    hp = math.max(0, floor(tonumber(mon.hp) or 0)),
    maxHP = math.max(1, floor(tonumber(mon.stats and mon.stats.hp) or 1)),
    status = mon.status,
    level = tonumber(mon.level) or 1,
    species = speciesNumber(mon.species),
    playerLevel = pmon and tonumber(pmon.level) or 0,
    playerSpecies = pmon and speciesNumber(pmon.species) or nil,
    gender = Pokemon.genderOf(data, mon),
    playerGender = pmon and Pokemon.genderOf(data, pmon) or nil,
    oppositeGender = pmon and Pokemon.oppositeGenders(data, mon, pmon) or false,
    baseSpeed = tonumber(def.baseStats and def.baseStats.speed),
    type1 = typeId(data, def.types and def.types[1] or def.type1),
    type2 = typeId(data, def.types and (def.types[2] or def.types[1]) or def.type2),
    fishing = battle.g2c120Fish or false,
    surfing = (ow and ow.player and ow.player.surfing) and true or false,
    environment = ow and ow.map and ow.map.def and tonumber(ow.map.def.environment) or nil,
    turns = battle.g2Turns120 or 0,
    pcTurns = (battle.g2Turns120 or 0) + 1,
    caughtBefore = (save and save.pokedex and save.pokedex.owned and save.pokedex.owned[mon.species]) and true or false,
    owned = owned(save),
    caughtBits = caughtBits(save),
    park = false,
  }
  c.itemByIndex = function(n)
    if not byIndex then
      byIndex = {}
      for _, it in pairs(items) do
        local i = tonumber(it.index)
        if i and not it.keyItem then byIndex[i] = it end
      end
    end
    return byIndex[n]
  end
  -- the clock: Prism's wTimeOfDay index, Polished's time bit
  local okT, OW = pcall(require, "src.world.OverworldController")
  if okT and OW then
    local name = OW.clockTimeOfDay and OW.clockTimeOfDay()
    c.todIndex = ({ MORNING = 0, MORN = 0, DAY = 1, NITE = 2, NIGHT = 2 })[name or "DAY"] or 1
    if OW.clockTimeOfDayBit then c.timeBit = OW.clockTimeOfDayBit() end
  end
  -- the Catch Charm (Polished's key item number)
  local R = rulesOf(data)
  local ki = R and R.critical and R.critical.charmKeyItem
  if ki and save and type(save.inventory) == "table" then
    for id, it in pairs(items) do
      if it.keyItem and tonumber(it.keyItemIndex) == ki and (tonumber(save.inventory[id]) or 0) > 0 then
        c.catchCharm = true
      end
    end
  end
  -- Prism's park game
  local okP, P119 = pcall(require, "src.battle.Gen2Prism119")
  if okP and P119 and P119.parkActive then c.park = P119.parkActive(battle) end
  return c
end

function M.itemIndex(battle, ball)
  local def = battle.itemDef and battle:itemDef(ball)
  return def and tonumber(def.index) or nil
end

-- the whole throw: caught, wobbles to animate, miss text index
function M.throw(battle, ball, rng)
  local R = rulesOf(battle.data)
  if not R then return nil end
  local item = M.itemIndex(battle, ball)
  if not item then return nil end
  local c = M.context(battle, ball)
  rng = rng or battle.rng or love.math.random
  local caught, shown, text
  if R.kind == "gsc" then caught, shown, text = M.gsc(R, item, c, rng)
  elseif R.kind == "polished" then caught, shown, text = M.polished(R, item, c, rng)
  elseif R.kind == "prism" then caught, shown, text = M.prism(R, item, c, rng)
  else return nil end
  return caught, shown, text
end

-- ------------------------------------------------------------- the hooks
local installed = false
function M.install()
  if installed then return end
  installed = true
  local BS = require("src.battle.BattleState")
  local Runtime = require("src.mods.Runtime")
  local rawCatch = BS.catchAttempt
  BS.catchAttempt = function(self, ball, rateOverride)
    if self.g2c120 and not Runtime.wantsHook("catch.rate") then
      local ok, caught, shown, text = pcall(M.throw, self, ball)
      if ok and caught ~= nil then
        self.g2c120Text = text
        return caught, shown
      end
    end
    return rawCatch(self, ball, rateOverride)
  end
  local rawMiss = BS.ballMissMessage
  BS.ballMissMessage = function(self, shakes)
    local R = self.g2c120 and rulesOf(self.data)
    if R and R.texts then
      local idx = self.g2c120Text or shakes or 0
      self.g2c120Text = nil
      local s = R.texts[math.max(0, math.min(3, idx)) + 1]
      if s then return s end
    end
    return rawMiss(self, shakes)
  end
  local rawEnd = BS.endOfTurn
  BS.endOfTurn = function(self, ...)
    if self.g2c120 then self.g2Turns120 = (self.g2Turns120 or 0) + 1 end
    return rawEnd(self, ...)
  end
  local rawStore = BS.storeCaughtMon
  BS.storeCaughtMon = function(self, ...)
    local R = self.g2c120 and rulesOf(self.data)
    local mon = self.enemy and self.enemy.mon
    if R and mon then
      local item = M.itemIndex(self, self.lastBall)
      -- the Friend Ball's happiness (party and box alike)
      local v = item and R.happiness and R.happiness[item]
      if v then mon.happiness = v end
      -- Polished's Heal Ball: HealPartyMon on the catch
      if item and R.heal == item then
        if mon.stats and mon.stats.hp then mon.hp = mon.stats.hp end
        mon.status = nil
        for _, mv in ipairs(mon.moves or {}) do
          if type(mv) == "table" and mv.maxPP then mv.pp = mv.maxPP end
        end
      end
    end
    return rawStore(self, ...)
  end
end

-- BattleState.newWild: arm the rules for this battle
function M.begin(battle, game, opts)
  local R = rulesOf(battle and battle.data)
  if not R then return false end
  M.install()
  -- round 121: Polished's form-aware Heavy / Moon, Prism's per-ball streams
  pcall(function() require("src.battle.Gen2Catch121").install() end)
  battle.g2c120 = true
  battle.g2Turns120 = 0
  battle.g2c120Fish = (opts and opts.hooked) and true or false
  return true
end

return M
