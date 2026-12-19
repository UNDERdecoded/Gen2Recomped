-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 1: THE RULES (pure: no LOVE, no game data; tests/colosseum_light1_test.lua).
--
-- A member's Light record lives ON THE MEMBER (saved with it in the + slot's party / PC / Day-Care files,
-- which only a + run writes; a vanilla run never sets it): the shape online round 9 laid down
-- (online/ColoLight9: member.light = { tier, glow, wins, swaps }) plus this round's own fields:
--   member.light = {
--     tier = 0 | 1 | 2 | 3,  none / LIGHT / RADIANT / IRIDESCENT (LIGHT r2; IRIDESCENT counts as RADIANT in every
--                            RADIANT check: callers test tier >= 2)
--     glow = n,              Glow points (never drop, except the faint loss above the tier's floor)
--     wins = n,              battles won since it turned LIGHT (the RADIANT gate)
--     trial = true,          the Radiant trial passed
--     swaps = { { slot, light, orig } },  Light moves taught (the move each replaced: 7.8's swap-back)
--     frac = x,              the Glow fraction carried between awards (multipliers)
--     dc = n,                the Day-Care step count last seen
--     relicAt / circleAt,    play time of the last Relic Stone / Relic Circle award
--     ivDone = true,         the RADIANT IV gift given
--     pending = 1 | 2 | 3,   a tier-up waiting for its scene
--     rwins = n,             battles won since it turned RADIANT (the IRIDESCENT gate; LIGHT r2)
--     sh = n,                Shadow POKeMON snagged / purified while it was in the party (counted from RADIANT on)
--     trial3 = true,         the IRIDESCENT trial passed
--     iv3Done = true,        the IRIDESCENT IV gift given
--     rib = { [1..3] = true } SQ57's ribbons it holds
--   }

local M = {}

function M.data()
  if not M._data then M._data = require("src.colosseum.plus.light.LightData") end
  return M._data
end

-- ---- the record ---------------------------------------------------------------------------------
function M.rec(m, make)
  if type(m) ~= "table" then return nil end
  if type(m.light) ~= "table" then
    if not make then return nil end
    m.light = { tier = 0, glow = 0, wins = 0, swaps = {} }
  end
  local L = m.light
  L.tier = tonumber(L.tier) or 0
  L.glow = tonumber(L.glow) or 0
  L.wins = tonumber(L.wins) or 0
  if type(L.swaps) ~= "table" then L.swaps = {} end
  return L
end

function M.tier(m) local L = M.rec(m); return L and L.tier or 0 end
function M.isShadow(m) return type(m) == "table" and m.shadow ~= nil and m.shadow ~= 0 and m.shadow ~= false end
-- who can grow Glow (R2: any POKeMON once unlocked; never a Shadow one, never an egg)
function M.eligible(m) return type(m) == "table" and m.species ~= nil and not m.egg and not M.isShadow(m) end

-- the floor a tier keeps (the faint loss never takes Glow below it)
function M.floor(tier, D)
  D = D or M.data()
  if tier >= 3 then return D.tiers.iridescent.glow end
  if tier >= 2 then return D.tiers.radiant.glow end
  if tier >= 1 then return D.tiers.light.glow end
  return 0
end

-- the party multiplier for one member: other Light / Radiant members (7.3), capped
function M.multiplier(party, self, D)
  D = D or M.data()
  local r = D.rates
  local add = 0
  for _, o in ipairs(party or {}) do
    if o ~= self and not o.egg then
      local t = M.tier(o)
      if t == 1 then add = add + r.partyLight elseif t >= 2 then add = add + r.partyRadiant end
    end
  end
  return 1 + math.min(r.partyCap, add)
end

-- add Glow (base points x the party multiplier, the fraction carried); returns the points added
function M.add(m, base, party, D)
  D = D or M.data()
  if not M.eligible(m) or not base or base <= 0 then return 0 end
  local L = M.rec(m, true)
  local x = base * M.multiplier(party, m, D) + (L.frac or 0)
  local n = math.floor(x + 1e-9)
  L.frac = x - n
  if L.frac < 1e-6 then L.frac = nil end
  local before = L.glow
  L.glow = math.min(D.maxGlow, L.glow + n)
  return L.glow - before
end

-- the faint loss (-20, never below the tier's floor)
function M.faint(m, D)
  D = D or M.data()
  local L = M.rec(m)
  if not L then return 0 end
  local fl = M.floor(L.tier, D)
  local before = L.glow
  L.glow = math.max(math.min(L.glow, fl), L.glow - D.rates.faint)
  if L.glow < fl and before >= fl then L.glow = fl end
  return before - L.glow
end

-- the tier a record has earned (gates: friendship for LIGHT; wins + trial for RADIANT). Tiers never drop.
function M.earned(m, D)
  D = D or M.data()
  local L = M.rec(m)
  if not L then return 0 end
  local t = L.tier
  if t < 1 and L.glow >= D.tiers.light.glow and (m.friendship or 0) >= D.tiers.light.friendship then t = 1 end
  if t == 1 and L.glow >= D.tiers.radiant.glow and L.wins >= D.tiers.radiant.wins and (L.trial or not D.tiers.radiant.trial) then t = 2 end
  local I = D.tiers.iridescent
  if t == 2 and I and L.glow >= I.glow and (L.rwins or 0) >= I.wins and (L.sh or 0) >= I.shadows and (L.trial3 or not I.trial) then t = 3 end
  return t
end

-- what still stands between the member and the next tier (journal / summary lines): { key = value } or nil
function M.next(m, D)
  D = D or M.data()
  local L = M.rec(m)
  local t = L and L.tier or 0
  local g = L and L.glow or 0
  if t == 0 then
    return { tier = 1, glow = math.max(0, D.tiers.light.glow - g), friendship = math.max(0, D.tiers.light.friendship - (m.friendship or 0)) }
  elseif t == 1 then
    return { tier = 2, glow = math.max(0, D.tiers.radiant.glow - g), wins = math.max(0, D.tiers.radiant.wins - (L.wins or 0)),
      trial = not L.trial }
  elseif t == 2 and D.tiers.iridescent then
    local I = D.tiers.iridescent
    return { tier = 3, glow = math.max(0, I.glow - g), wins = math.max(0, I.wins - (L.rwins or 0)),
      shadows = math.max(0, I.shadows - (L.sh or 0)), trial = not L.trial3 }
  end
  return nil
end

-- ready for the Radiant trial: LIGHT, Glow + wins reached, the trial not yet passed
function M.trialReady(m, D)
  D = D or M.data()
  local L = M.rec(m)
  return L ~= nil and L.tier == 1 and not L.trial and L.glow >= D.tiers.radiant.glow and L.wins >= D.tiers.radiant.wins
end

-- LIGHT r2: ready for the IRIDESCENT trial (RADIANT, Glow + wins + Shadows reached, not passed yet)
function M.iridescentReady(m, D)
  D = D or M.data()
  local L, I = M.rec(m), D.tiers.iridescent
  return L ~= nil and I ~= nil and L.tier == 2 and not L.trial3 and L.glow >= I.glow and (L.rwins or 0) >= I.wins
    and (L.sh or 0) >= I.shadows
end
-- the IRIDESCENT rarity rule: at most one per `cooldown` seconds of play (lastAt = + var light.iridAt); true | false, why
function M.iridescentOk(m, now, lastAt, afterOk, D)
  D = D or M.data()
  if afterOk == false then return false, "after" end
  if not M.iridescentReady(m, D) then return false, "notready" end
  if lastAt and now and now - lastAt < D.tiers.iridescent.cooldown then return false, "cooldown" end
  return true
end
-- a Shadow snagged / purified with the member in the party: counted toward IRIDESCENT from RADIANT on
function M.noteShadow(m)
  local L = M.rec(m)
  if not L or L.tier < 2 then return false end
  L.sh = (L.sh or 0) + 1
  return true
end
-- the tier's name (marks, lines)
M.NAMES = { [1] = "LIGHT", [2] = "RADIANT", [3] = "IRIDESCENT" }
function M.tierName(t) return M.NAMES[t or 0] end

-- promote: the tier becomes `t`; RADIANT gives the one-time IV gift (+5, cap 31). Returns true when it changed.
function M.promote(m, t, D)
  D = D or M.data()
  local L = M.rec(m, true)
  if t <= L.tier then return false end
  L.tier = t
  if t >= 1 and L.wins == nil then L.wins = 0 end
  if t == 1 then L.wins = 0 end -- wins count from turning LIGHT
  if t >= 2 and not L.ivDone then
    L.ivDone = true
    if type(m.ivs) == "table" then
      for i = 1, 6 do if type(m.ivs[i]) == "number" then m.ivs[i] = math.min(31, m.ivs[i] + D.radiantIv) end end
    end
  end
  if t == 2 then L.rwins = 0 end -- (wins toward IRIDESCENT count from turning RADIANT)
  if t >= 3 and not L.iv3Done then
    L.iv3Done = true
    if type(m.ivs) == "table" then
      for i = 1, 6 do if type(m.ivs[i]) == "number" then m.ivs[i] = math.min(31, m.ivs[i] + (D.iridescentIv or 0)) end end
    end
  end
  return true
end

-- the gauge: { bars (0..5 lit toward the current goal), frac (the partial bar 0..1), gold = toward RADIANT }
function M.gauge(m, D)
  D = D or M.data()
  local L = M.rec(m)
  local g = L and L.glow or 0
  local t = L and L.tier or 0
  local lo, hi, gold = 0, D.tiers.light.glow, false
  if g >= D.tiers.light.glow or t >= 1 then lo, hi, gold = D.tiers.light.glow, D.tiers.radiant.glow, true end
  local f = math.max(0, math.min(1, (g - lo) / (hi - lo)))
  local lit = math.floor(f * D.bars + 1e-9)
  return { bars = math.min(D.bars, lit), part = f * D.bars - lit, f = f, gold = gold, full = t >= 2 or (t == 0 and f >= 1),
    rainbow = t >= 3 }
end

-- ---- battle ------------------------------------------------------------------------------------
-- the stat bonus: a copy of the six stats (HP untouched) for a tier
function M.boost(stats, tier, D)
  D = D or M.data()
  local b = D.bonus[tier or 0]
  if not b or type(stats) ~= "table" then return stats end
  local out = {}
  for k, v in pairs(stats) do
    if k ~= "hp" and k ~= 1 and type(v) == "number" then out[k] = math.floor(v * (1 + b) + 1e-9) else out[k] = v end
  end
  return out
end

-- a Light move's damage against a defender: the Shadow factor, the Burst power, and the "can't KO a Shadow"
-- rule (it stops at 1 HP). Returns the new damage and the effectiveness to report.
function M.lightDamage(d, eff, def, burstRadiant, D)
  D = D or M.data()
  if not d or d <= 0 then return d, eff end
  local shadow = def and def.shadowId ~= nil and def.shadowId ~= 0
  if shadow then d = math.floor(d * D.shadowFactor); eff = D.shadowFactor else eff = 1 end
  if burstRadiant then d = math.floor(d * D.burst.radiantPower) end
  if shadow and def.hp then d = math.min(d, math.max(0, def.hp - 1)) end
  return d, eff
end

-- does a hit start a Burst? (a heavy hit on a Light / Radiant battler that has not burst yet and still stands)
function M.burstUses(tier, D) D = D or M.data(); return (D.burst.uses and D.burst.uses[tier or 0]) or 1 end
function M.burstOnHit(m, taken, D)
  D = D or M.data()
  if not m or (m.lightTier or 0) < 1 or (m.hp or 0) <= 0 or (m.lightBurst or 0) > 0 then return false end
  if m.lightBurstUsed and (m.lightBurstCount or 1) >= M.burstUses(m.lightTier, D) then return false end
  return (taken or 0) >= math.max(1, (m.max or 1) * D.burst.heavyHit)
end
function M.burstTurns(tier, D) D = D or M.data(); return D.burst.turns[tier] or 0 end

-- ---- the Light layer on a link (7.8, R7) ---------------------------------------------------------
-- peer = "plus" | "vanilla" | "gen3"; rules = the room's rules ({ classic = true } turns it off)
function M.layerOn(peer, rules, D)
  D = D or M.data()
  if peer ~= "plus" then return false end
  if type(rules) == "table" and (rules.classic or rules.light == false) then return false end
  return D.linkDefault and true or false
end

-- ---- hearts: seal, ritual, party boost ---------------------------------------------------------
-- the roster entry of a + Shadow member (nil for a disc Shadow / not a Shadow)
function M.rosterEntry(m, roster)
  local id = type(m) == "table" and m.shadow
  if type(id) ~= "number" then return nil end
  local base = 1024
  local e = roster and roster.list and roster.list[id - base]
  return e
end

-- the sealed-heart rule (7.7): "sealed" | "sealed_radiant" | nil; unsealed members are nil
function M.sealOf(m, roster)
  if not M.isShadow(m) or m.plusUnsealed then return nil end
  local e = M.rosterEntry(m, roster)
  if e and (e.purify == "sealed" or e.purify == "sealed_radiant") then return e.purify end
  return nil
end

-- how many RADIANT POKeMON a sealed heart needs (R6: GROUDON / KYOGRE / RAYQUAZA / MEWTWO need several)
function M.radiantsNeeded(m, roster, D)
  D = D or M.data()
  local e = M.rosterEntry(m, roster)
  if not e then return nil end
  local mr = D.ritual.multiRadiant
  for _, q in ipairs(mr.quests or {}) do if e.quest == q then return mr.count end end
  if e.purify == "sealed_radiant" then return mr.count end
  return nil
end

-- the seal line's counter (1 bar of a 5-bar gauge left) for a gauge of `points`
function M.sealFloor(points, D)
  D = D or M.data()
  return math.ceil((points or 0) * 100 * D.sealBars / 5)
end

-- clamp a sealed member's heart to the seal line; returns true when it changed
function M.clampSeal(m, points, roster, D)
  if not M.sealOf(m, roster) or not points then return false end
  local fl = M.sealFloor(points, D)
  local h = m.heart or points * 100
  if h < fl then m.heart = fl; return true end
  return false
end

-- the party's ritual power: { radiant = n, light = n (LIGHT or better) }
function M.partyPower(party)
  local r, l = 0, 0
  for _, m in ipairs(party or {}) do
    local t = M.tier(m)
    if t >= 2 then r = r + 1 end
    if t >= 1 then l = l + 1 end
  end
  return { radiant = r, light = l }
end

-- the ritual can run (R3: one RADIANT or three LIGHT) - true | false, why
function M.ritualOk(party, now, lastAt, D)
  D = D or M.data()
  local p = M.partyPower(party)
  if p.radiant < D.ritual.radiant and p.light < D.ritual.light then return false, "power" end
  if lastAt and now and now - lastAt < D.ritual.cooldown then return false, "cooldown" end
  local any = false
  for _, m in ipairs(party or {}) do if M.isShadow(m) then any = true end end
  if not any then return false, "no_shadow" end
  return true
end

-- the ritual on one Shadow member: the heart drop (40 % of the full gauge) and the unseal where the party has the
-- power for this heart. points = the member's gauge points. Returns { dropped, unsealed, needs (radiants still short) }
function M.ritualOn(m, points, power, roster, D)
  D = D or M.data()
  local out = { dropped = 0, unsealed = false }
  if not M.isShadow(m) or not points then return out end
  local seal = M.sealOf(m, roster)
  if seal then
    local need = M.radiantsNeeded(m, roster, D)
    if need then
      if power.radiant >= need then m.plusUnsealed = true; out.unsealed = true else out.needs = need - power.radiant end
    else
      m.plusUnsealed = true; out.unsealed = true
    end
  end
  local h = m.heart or points * 100
  local nh = math.max(0, h - math.floor(points * 100 * D.ritual.heartDrop))
  m.heart = nh
  M.clampSeal(m, points, roster, D)
  out.dropped = h - m.heart
  return out
end

-- the party boost on the heart drain (7.6): 1 + 0.15 per LIGHT + 0.30 per RADIANT, at most x2
function M.heartBoost(party, D)
  D = D or M.data()
  local pb = D.partyBoost
  local x = 1
  for _, m in ipairs(party or {}) do
    local t = M.tier(m)
    if t == 1 then x = x + pb.light elseif t >= 2 then x = x + pb.radiant end
  end
  return math.min(pb.cap, x)
end

-- the Light moves a member may know at its tier (defs)
function M.movesFor(tier, D)
  D = D or M.data()
  local out = {}
  for _, mv in ipairs(D.moves) do if (mv.tier or 1) <= (tier or 0) then out[#out + 1] = mv end end
  return out
end
function M.moveDef(num, D)
  D = D or M.data()
  for _, mv in ipairs(D.moves) do if mv.num == num or mv.id == num then return mv end end
  return nil
end
function M.isLightMove(num, D) return M.moveDef(num, D) ~= nil end

-- teach a Light move into slot k (the swap is remembered: 7.8's swap-back); a free slot has orig = nil
function M.teach(m, num, k)
  local L = M.rec(m, true)
  m.moves = m.moves or {}
  for _, id in ipairs(m.moves) do if id == num then return false, "known" end end
  if #m.moves < 4 and (not k or k > #m.moves) then
    m.moves[#m.moves + 1] = num
    return true, "free"
  end
  local orig = m.moves[k]
  if not orig then return false, "no_slot" end
  -- a slot that already held a Light move keeps the ORIGINAL move it replaced
  local prior
  for i, s in ipairs(L.swaps) do if s.slot == k then prior = s; table.remove(L.swaps, i); break end end
  m.moves[k] = num
  local o = prior and prior.orig or orig
  if not M.isLightMove(o) then L.swaps[#L.swaps + 1] = { slot = k, light = num, orig = o } end
  return true, "replaced", o
end

return M
