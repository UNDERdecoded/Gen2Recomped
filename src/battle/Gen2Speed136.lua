-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GETSPEED'S ARMS IN THE TWO HACKS, ROUND 136 (tables from
-- src/import/Gen2Parity136.lua: field.gen2RomTables.prism136.speed and
-- polished136.speed).
--
-- PRISM.  GetSpeed takes the battle speed (stages, paralysis and badges are
-- already in it) into b (high) / c (low) and then, in the ROM's order:
--   the battle-var bit (Unburden's)   `sla b / rl c`
--   the held item (the Iron Ball)     `srl b / rr c`
--   one ability row                   `sla b / rl c` in its weather (Swift
--                                     Swim, Chlorophyll), or `hl = bc + bc/2`
--                                     with a status (Quick Feet)
-- `srl b / rr c` and the add are a true halving and a true x3/2; `sla b / rl
-- c` is not a 16-bit doubling: it shifts the HIGH byte and carries its top
-- bit into the low one, so a speed of 128..255 doubles to (2 x speed) mod 256.
-- That is what the cartridge does, so it is what this does, byte for byte.
-- The Gen 3 weather-speed rows (Abilities.speedMultiplier) stand aside for
-- Prism once the table is there.
--
-- POLISHED.  GetSpeed's ApplySpeedAbilities rows (Unburden, the four weather
-- ones, Quick Feet -- each a MultiplyAndDivide nibble pair) take the place of
-- the Gen 3 table, and the item arm gains Quick Powder (`.quick_powder`:
-- UserValidBattleItem's rows, item and species, then x2).
local M = {}

local WEATHER_ID = { RAIN = 1, SUN = 2, SANDSTORM = 3, HAIL = 4 } -- GetWeatherAfterAbilities' values (code constants)

local function version()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() or nil
end

local function dataOf(battle)
  if battle and battle.data then return battle.data end
  local G45 = package.loaded["src.battle.Gen45Abilities"]
  local b = G45 and G45.battle
  if b and b.data then return b.data end
  local D = package.loaded["src.core.Data"]
  if type(D) == "table" and D.field then return D end
  local G = package.loaded["src.core.Game"]
  return type(G) == "table" and G.data or nil
end

local function tables(battle, key)
  local data = dataOf(battle)
  local f = data and data.field
  local t = f and f.gen2RomTables and f.gen2RomTables[key]
  return type(t) == "table" and t.speed or nil
end

function M.prismTables(battle)
  if version() ~= "prism" then return nil end
  return tables(battle, "prism136")
end

function M.polishedTables(battle)
  if version() ~= "polishedcrystal" then return nil end
  return tables(battle, "polished136")
end

local function index(data, kind, key)
  local def = key and data and data[kind] and data[kind][key]
  return def and tonumber(def.index) or nil
end

local function weatherOf(battle)
  local W = require("src.battle.Weather")
  return WEATHER_ID[(W.current(battle or require("src.battle.Gen45Abilities").battle)) or ""]
end

-- the byte operations (b = high, c = low)
local function sla_rl(v)
  local b, c = math.floor(v / 256) % 256, v % 256
  local carry = math.floor(b / 128)
  b = (b * 2) % 256
  c = (c * 2 + carry) % 256
  return b * 256 + c
end
local function srl_rr(v) return math.floor(v / 2) end
local function halfAdd(v) return (v + math.floor(v / 2)) % 65536 end
M._sla_rl, M._srl_rr, M._halfAdd = sla_rl, srl_rr, halfAdd

function M.prismSpeed(battler, battle, spd)
  local S = M.prismTables(battle)
  if not (S and battler and battler.mon) then return nil end
  local data = dataOf(battle)
  local v = math.max(0, math.min(65535, math.floor(tonumber(spd) or 0)))
  local mon = battler.mon
  for _, op in ipairs(S.ops or {}) do
    if op.kind == "varBit" and battler.prismUnburden135 then v = sla_rl(v)
    elseif op.kind == "item" and index(data, "items", mon.item or mon.heldItem) == op.item then v = srl_rr(v) end
  end
  local id = S.abilities and #S.abilities > 0 and require("src.battle.Gen2PrismAbilities133").idOf(battler) or nil
  for _, row in ipairs(S.abilities or {}) do
    if row.ability == id then
      if row.kind == "weather" and weatherOf(battle) == row.weather then v = sla_rl(v)
      elseif row.kind == "status" and mon.status and mon.status ~= "" then v = halfAdd(v) end
      break
    end
  end
  return v
end

-- MultiplyAndDivide's nibbles
local function nd(mod) return math.floor(mod / 16), mod % 16 end

local function polishedAbility(battler)
  local okA, id = pcall(require("src.battle.Gen2PolishedItems135").abilityOf, dataOf(nil), battler)
  return okA and id or 0
end

-- the ability row's factor for Polished, or nil for none
function M.polishedAbility(battler, battle)
  local S = M.polishedTables(battle)
  if not (S and S.abilities and battler and battler.mon) then return nil end
  local id = polishedAbility(battler)
  for _, row in ipairs(S.abilities) do
    if row.ability == id then
      local n, d = nd(row.mod or 0x11)
      if row.kind == "weather" and weatherOf(battle) == row.weather then return n, d end
      if row.kind == "status" and battler.mon.status and battler.mon.status ~= "" then return n, d end
      if row.kind == "varBit" and battler.polishedUnburden136 then return n, d end
      return 1, 1
    end
  end
  return 1, 1
end

-- Quick Powder (and any other UserValidBattleItem row the item arm asks)
function M.polishedItem(battler, battle, spd)
  local S = M.polishedTables(battle)
  local V = S and S.validItem
  if not (V and V.rows and battler and battler.mon) then return spd end
  local data = dataOf(battle)
  local P135 = require("src.battle.Gen2PolishedItems135")
  local he = P135.heldOf(data, battler)
  if he ~= V.effect then return spd end
  local item = index(data, "items", battler.mon.item or battler.mon.heldItem)
  -- the battle mon's species: a transformed Ditto is the species it copied
  local sp = index(data, "pokemon", battler.species or battler.mon.species)
  for _, r in ipairs(V.rows) do
    if r.item == item and r.species == sp then
      local n, d = nd(V.mod or 0x11)
      return math.min(65535, math.max(1, math.floor(spd * n / d)))
    end
  end
  return spd
end

local installed = false
function M.install()
  if installed then return end
  installed = true
  local A = require("src.battle.Abilities")
  local baseMul = A.speedMultiplier
  A.speedMultiplier = function(battler, weather)
    if M.prismTables() then return 1, 1 end
    if M.polishedTables() then
      local n, d = M.polishedAbility(battler)
      if n then return n, d end
    end
    return baseMul(battler, weather)
  end
  local P135 = require("src.battle.Gen2PolishedItems135")
  local baseSpeed = P135.speed
  P135.speed = function(battler, battle, spd)
    if M.prismTables(battle) then
      local v = M.prismSpeed(battler, battle, spd)
      if v then return v end
    end
    local out = baseSpeed(battler, battle, spd)
    if M.polishedTables(battle) then out = M.polishedItem(battler, battle, tonumber(out) or spd) end
    return out
  end
  -- Polished's Unburden: the item going sets the bit
  local HI = require("src.battle.HeldItems")
  local baseConsume = HI.onConsume135
  HI.onConsume135 = function(holder)
    if baseConsume then pcall(baseConsume, holder) end
    local S = M.polishedTables()
    if S and S.abilities and type(holder) == "table" and holder.mon and (holder.mon.item or holder.mon.heldItem) then
      local id = polishedAbility(holder)
      for _, row in ipairs(S.abilities) do
        if row.kind == "varBit" and row.ability == id then holder.polishedUnburden136 = true end
      end
    end
  end
end

return M
