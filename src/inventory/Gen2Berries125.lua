-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 125: POLISHED CRYSTAL'S HELD BERRIES, BY ITS OWN ROM.
--
-- src/inventory/PolishedBerries.lua answered "what does this berry do" from
-- a list typed by hand: Oran and Leppa 10, Sitrus a quarter, Figy a third
-- with the Gen 3 "dislikes the flavour" confusion, the pinch berries at a
-- quarter, the five cures by name.  The ROM says it through the item's own
-- held effect and param (ItemAttributes, already imported as heldEffect /
-- heldParam) and the battle routines that read them
-- (field.gen2RomTables.berries125, src/import/Gen2Parity125.lua):
--
--   HP berry     the param is the HP -- except the items _HeldHPHealingItem
--                sends to GetQuarterMaxHP / GetThirdMaxHP; it waits for
--                half HP, or for QuarterPinchOrGluttony on the item
--                HandleHPHealingItem routes there (Figy: a quarter).  No
--                confusion anywhere in that path.
--   status cure  the param is the status mask (the party status byte's
--                layout); all ones also clears confusion (Lum).
--   confusion    its own effect (Persim).
--   PP           its own effect, LeppaRestorePP's `add a, n`.
--   stat berry   param's low nibble is the stat (the battle stat order), the
--                ROM's random-stat value is Starf; the focus effect is Lansat;
--                both wait for QuarterPinchOrGluttony.
--
-- Answers are in HoldItems' vocabulary (RESTORE_HP, CURE_PAR, ...).  Not
-- Polished, or imported before berries125: nil, and PolishedBerries keeps
-- nothing of its own.  Nothing here holds cartridge data.
local M = {}

-- the party status byte (same bits as src/inventory/Gen2Cures124.lua)
local BITS = { { 7, "SLP" }, { 8, "PSN" }, { 16, "BRN" }, { 32, "FRZ" }, { 64, "PAR" } }
-- the battle stat order the stat berries' nibble counts in
local STATS = { "ATTACK_UP", "DEFENSE_UP", "SPEED_UP", "SP_ATTACK_UP", "SP_DEFENSE_UP" }

local function bitAnd(a, b)
  local r, p = 0, 1
  while a > 0 and b > 0 do
    if a % 2 == 1 and b % 2 == 1 then r = r + p end
    a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
  end
  return r
end
local function has(list, n)
  for _, v in ipairs(list or {}) do if tonumber(v) == n then return true end end
  return false
end

function M.tables(data)
  local G = package.loaded["src.core.Game"]
  data = data or (G and G.data) or package.loaded["src.core.Data"]
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and f.gen2RomTables
  return type(t) == "table" and t.berries125 or nil
end

local function param(def) return (tonumber(def.heldParam) or 0) % 256 end
local function maxHp(mon) return (mon and mon.stats and mon.stats.hp) or (mon and mon.maxHp) or 1 end

-- (effect name, param) in HoldItems' terms, or nil
function M.held(data, def, mon, R)
  R = R or M.tables(data)
  if not (R and type(def) == "table") then return nil end
  local he, n, p = tonumber(def.heldEffect), tonumber(def.index), param(def)
  if not he then return nil end
  if he == R.hpEffect then
    local max = maxHp(mon)
    if has(R.quarter, n) then return "RESTORE_HP", math.max(1, math.floor(max / 4)) end
    if has(R.third, n) then return "RESTORE_HP", math.max(1, math.floor(max / 3)) end
    return "RESTORE_HP", p
  end
  if he == R.statusEffect then
    if p == R.allMask then return "CURE_STATUS", 0 end
    for _, b in ipairs(BITS) do
      if bitAnd(p, b[1]) ~= 0 then return "CURE_" .. b[2], 0 end
    end
    return nil
  end
  if he == R.confusionEffect then return "CURE_CONFUSION", 0 end
  if he == R.ppEffect then return "RESTORE_PP", tonumber(R.ppAmount) or 0 end
  if he == R.statEffect then
    local s = p % 16
    if s == R.randomStat then return "RANDOM_STAT_UP", tonumber(R.pinch) or 0 end
    if STATS[s + 1] then return STATS[s + 1], tonumber(R.pinch) or 0 end
    return nil
  end
  if he == R.critEffect then return "CRITICAL_UP", tonumber(R.pinch) or 0 end
  return nil
end

-- the HP fraction an HP berry waits for (2 = half), by the holder's item
function M.wait(data, def, R)
  R = R or M.tables(data)
  if not (R and type(def) == "table") then return nil end
  if tonumber(def.heldEffect) ~= R.hpEffect then return nil end
  if has(R.pinchItems, tonumber(def.index)) then return tonumber(R.pinch) end
  return tonumber(R.wait)
end

-- HoldItems' RESTORE_HP hook: the divisor for this battler's item, or nil
function M.waitFor(battler)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV.get() == "polishedcrystal") then return nil end
  local mon = battler and battler.mon
  local id = mon and (mon.item or mon.heldItem)
  local def = id and battler.items and battler.items[id]
  return M.wait(nil, def)
end

-- the out-of-battle record ItemEffects reads (PolishedBerries.record)
function M.record(data, def, R)
  R = R or M.tables(data)
  if not (R and type(def) == "table") then return nil end
  local he, n, p = tonumber(def.heldEffect), tonumber(def.index), param(def)
  local F = R.field or {}
  if he == R.hpEffect then
    if has(F.quarter, n) then return { heal = true, hpDivisor = 4 } end
    if has(F.third, n) then return { heal = true, hpDivisor = 3 } end
    return { heal = true, amount = p }
  end
  if he == R.statusEffect then
    if p == R.allMask then return { cureAll = true } end
    local list = {}
    for _, b in ipairs(BITS) do if bitAnd(p, b[1]) ~= 0 then list[#list + 1] = b[2] end end
    if #list > 0 then return { cures = list } end
    return nil
  end
  if he == R.confusionEffect then return { confusion = true } end
  if he == R.ppEffect then return { pp = true, single = true, amount = tonumber(R.ppAmount) } end
  return nil
end

return M
