-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ UMBRAL round 1: THE ONE SEAM to the LIGHT system (COLOSSEUM_PLUS.md 7, 21). The Umbral Works' puzzles
-- (chapter E17) need to know which POKeMON are LIGHT or RADIANT; the Light system belongs to the LIGHT rounds
-- (plus/light/*). This file uses ONLY the Light system's READ functions, and falls back to reading the saved record when
-- the Light module cannot be loaded (a build without it, or while LIGHT is mid-edit):
--
--   LightRules.tier(member)          -> 0 none | 1 LIGHT | 2 RADIANT        (plus/light/LightRules.lua, LIGHT r1)
--   LightRules.rec(member)           -> member.light = { tier, glow, ... }   (read only: never called with make = true)
--   fallback: member.light.tier / member.light.glow (the record shape LightRules documents; online/ColoLight9's shape)
--
-- Nothing here writes a member, a Glow value or a tier. Pure (no love.*): tests/colosseum_umbral1_test.lua.

local M = {}
M.stats = { calls = 0, fallback = 0 }

local function rules()
  if M._rules == nil then
    local ok, R = pcall(require, "src.colosseum.plus.light.LightRules")
    M._rules = (ok and type(R) == "table" and type(R.tier) == "function") and R or false
  end
  return M._rules or nil
end
M.rules = rules

-- the tier of one member: 0 / 1 LIGHT / 2 RADIANT / 3 IRIDESCENT (LIGHT r2; every E17 check is `>=`, so IRIDESCENT counts
-- as RADIANT everywhere) - an egg or a Shadow is never Light
function M.tier(m)
  M.stats.calls = M.stats.calls + 1
  if type(m) ~= "table" or m.egg then return 0 end
  local R = rules()
  if R then
    local ok, t = pcall(R.tier, m)
    if ok and type(t) == "number" then return t end
  end
  M.stats.fallback = M.stats.fallback + 1
  local L = type(m.light) == "table" and m.light or nil
  return L and (tonumber(L.tier) or 0) or 0
end

-- the Glow points of one member (journal lines only)
function M.glow(m)
  if type(m) ~= "table" then return 0 end
  local R = rules()
  if R and type(R.rec) == "function" then
    local ok, L = pcall(R.rec, m)
    if ok and type(L) == "table" then return tonumber(L.glow) or 0 end
  end
  local L = type(m.light) == "table" and m.light or nil
  return L and (tonumber(L.glow) or 0) or 0
end

-- the party's light: { radiant = n, light = n (LIGHT or better), lead = tier of the first able member, leadIx,
-- best = index of the strongest (RADIANT first), names = { ix = name } }
function M.party(party)
  local out = { radiant = 0, light = 0, lead = 0, best = nil, bestTier = 0, iridescent = 0 } -- umbral2: + IRIDESCENT (tier 3)
  for i, m in ipairs(party or {}) do
    -- a fainted POKeMON gives no light (the puzzles need one standing; the gate's count, M.owned, takes every one)
    local t = (type(m) == "table" and m.hp ~= nil and m.hp <= 0) and 0 or M.tier(m)
    if t >= 3 then out.iridescent = out.iridescent + 1 end
    if t >= 2 then out.radiant = out.radiant + 1 end
    if t >= 1 then out.light = out.light + 1 end
    if t > out.bestTier then out.best, out.bestTier = i, t end
    if not out.leadIx and type(m) == "table" and not m.egg and (m.hp == nil or m.hp > 0) then out.leadIx, out.lead = i, t end
  end
  return out
end

-- party + PC (the chapter's GATE counts both, 21.2): { radiant, light }
function M.owned(party, boxes, side)
  local r, l = 0, 0
  local function one(m) local t = M.tier(m); if t >= 2 then r = r + 1 end; if t >= 1 then l = l + 1 end end
  for _, m in ipairs(party or {}) do one(m) end
  for _, box in pairs(boxes or {}) do if type(box) == "table" then for _, m in pairs(box) do if type(m) == "table" then one(m) end end end end
  for _, m in ipairs(side or {}) do one(m) end
  return { radiant = r, light = l }
end

-- the chapter's gate counts (21.2: ONE RADIANT and TWO more LIGHT = 3 Light-or-better, one of them RADIANT)
M.GATE = { radiant = 1, light = 3 }
function M.gateOk(power, gate)
  gate = gate or M.GATE
  return (power.radiant or 0) >= gate.radiant and (power.light or 0) >= gate.light
end

-- umbral3: P6 THE FINAL OVERRIDE (the containment core's master tank, 21.4): the RITUAL RULE as a lock - THREE lenses lit
-- at once, a RADIANT POKeMON at the crown and two more LIGHT ones at the side lenses ("together": both halves of R3, not
-- either). Asked through LIGHT's own read functions: LightRules.ritualOk (R3's floor - one RADIANT or three LIGHT - with the
-- master tank standing in as the darkened heart) and LightRules.radiantsNeeded (how many RADIANT the tank's seal needs: an
-- ordinary sealed heart = nil -> one; a `sealed_radiant` one would need LIGHT's multi-RADIANT count). Standing members
-- only (a fainted one gives no light). Returns { ok, radiant, light, need, why, crown, sides = { ix, ix } } - crown /
-- sides are party indexes (the crown = the strongest RADIANT; the sides = the next two Light-or-better).
M.TANK_SEAL = "sealed" -- the master tank's heart: an ordinary seal (one RADIANT at the crown)
function M.override(party, seal)
  local stand = {}
  local ixs = {}
  for i, m in ipairs(party or {}) do
    if type(m) == "table" and not m.egg and not (m.hp ~= nil and m.hp <= 0) then stand[#stand + 1] = m; ixs[#ixs + 1] = i end
  end
  local out = { ok = false, radiant = 0, light = 0, need = 1, sides = {} }
  -- the tiers (LightSeam.tier: LIGHT's read function, or the saved record)
  local tiers = {}
  for k, m in ipairs(stand) do
    local t = M.tier(m)
    tiers[k] = t
    if t >= 2 then out.radiant = out.radiant + 1 end
    if t >= 1 then out.light = out.light + 1 end
  end
  local R = rules()
  -- the seal: how many RADIANT the crown needs
  if R and type(R.radiantsNeeded) == "function" then
    local tank = { shadow = 1025, species = 0 }
    local roster = { list = { [1] = { purify = seal or M.TANK_SEAL } } }
    local ok, n = pcall(R.radiantsNeeded, tank, roster)
    if ok and type(n) == "number" and n > 0 then out.need = n end
  elseif (seal or M.TANK_SEAL) == "sealed_radiant" then out.need = 3 end
  -- R3's floor through LightRules.ritualOk (the tank as the darkened heart; no cooldown for a lock)
  local floorOk
  if R and type(R.ritualOk) == "function" then
    local probe = {}
    for k, m in ipairs(stand) do probe[k] = m end
    probe[#probe + 1] = { shadow = 1025, species = 0, hp = 1 }
    local ok, v = pcall(R.ritualOk, probe)
    floorOk = ok and v == true
  else
    floorOk = out.radiant >= 1 or out.light >= 3
  end
  -- "together": the crown's RADIANT(s) AND two more Light-or-better at the side lenses
  local together = out.radiant >= out.need and out.light >= out.need + 2
  out.ok = floorOk and together
  if not floorOk then out.why = "faint" elseif out.radiant < out.need then out.why = "radiant" elseif not together then out.why = "light" end
  -- who goes where: the crown = the strongest RADIANT (first), the sides = the next two Light-or-better
  local best, bt = nil, 1
  for k, t in ipairs(tiers) do if t >= 2 and t > bt then best, bt = k, t end end
  if best then out.crown = ixs[best] end
  for k, t in ipairs(tiers) do if t >= 1 and k ~= best and #out.sides < 2 then out.sides[#out.sides + 1] = ixs[k] end end
  return out
end

return M
