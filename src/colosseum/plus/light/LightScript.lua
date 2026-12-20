-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 2: THE LIGHT CALLS FOR + SCRIPTS (chapter I4 "The First Glow", SQ24-SQ29, SQ57, the board).
--
-- + data files run in the content sandbox (no require), so the Light system reaches their scripts through the script
-- api `p`: this module adds the calls below to every + script thread. It is installed WITHOUT editing PlusScript: the
-- session's runner gets an instance wrapper on `start` (LightField.install / tick) that hands each thread's function a
-- `p` with these fields added (the runner's own api is unchanged; a name already present is never replaced).
--   p.lightUnlocked()             -> the + flag light.unlocked (Glow has started)
--   p.lightUnlock()               -> sets it (I4's end beat; the ONE place the flag is set in play)
--   p.lightAward(n, why, who)     -> LightField.award: a Light quest's / board request's Glow (300..1,000, clamped);
--                                    returns the points given (0 before the unlock)
--   p.lightPower()                -> { radiant = n, light = n } of the party (RADIANT counts IRIDESCENT: tier >= 2)
--   p.lightBest()                 -> the party's highest tier (0..3)
--   p.lightStart(kind)            -> the trial / ritual / PRISM as their own "light.*" thread (call it LAST in a
--                                    script: it runs after this one ends) - kind "trial" | "ritual" | "iridescent"
--   p.lightTeach()                -> the Light-move teaching for a LIGHT+ member (own thread, as above)
--   p.purifiedAny()               -> a Shadow POKeMON has been purified in this save (the I4 gate, light.first_purify)
--   p.purifiedIn(n)               -> how many party members were Shadows once (member.purified; SQ27)
--   p.lightCircleVisits()         -> Relic Circle visits counted (+ var light.circleVisits)

local Rules = require("src.colosseum.plus.light.LightRules")

local M = {}
M.stats = { wrapped = 0, threads = 0, unlocks = 0, awards = 0, starts = 0 }

local function LF() return require("src.colosseum.plus.light.LightField") end

function M.api(p, session)
  if type(p) ~= "table" or p._light2 then return p end
  p._light2 = true
  M.stats.threads = M.stats.threads + 1
  local store = session and session.store
  local function party() local f = session and session.field and session.field:field(); return LF().partyOf(f) end
  local function put(name, fn) if p[name] == nil then p[name] = fn end end
  put("lightUnlocked", function() return LF().unlocked(store) end)
  put("lightUnlock", function()
    if not store then return false end
    local was = LF().unlocked(store)
    store:setFlag(Rules.data().unlock.flag, true)
    store.dirty = true
    if not was then M.stats.unlocks = M.stats.unlocks + 1; pcall(function() require("src.core.Logger").info("colosseum+ light: GLOW UNLOCKED (I4)") end) end
    return not was
  end)
  put("lightAward", function(n, why, who)
    M.stats.awards = M.stats.awards + 1
    local ok, v = pcall(LF().award, session, n, who, why)
    return ok and v or 0
  end)
  put("lightPower", function() return Rules.partyPower(party()) end)
  put("lightBest", function() local t = 0; for _, m in ipairs(party()) do t = math.max(t, Rules.tier(m)) end; return t end)
  put("lightStart", function(kind)
    M.stats.starts = M.stats.starts + 1
    return require("src.colosseum.plus.light.LightRitual").start(session, kind) ~= nil
  end)
  put("lightTeach", function()
    M.stats.starts = M.stats.starts + 1
    return LF().teachStart(session) ~= nil
  end)
  put("purifiedAny", function() return store and store:flag("light.first_purify") or false end)
  put("purifiedIn", function() local n = 0; for _, m in ipairs(party()) do if m.purified and not Rules.isShadow(m) then n = n + 1 end end; return n end)
  put("lightCircleVisits", function() return store and store:var("light.circleVisits") or 0 end)
  -- LIGHT r3 (SQ25 / SQ29 / the elders' board)
  put("lightNight", function() return require("src.colosseum.plus.light.LightWild").phase() == "night" end)
  put("lightCount", function(t) local n = 0; for _, m in ipairs(party()) do if Rules.tier(m) >= (tonumber(t) or 1) then n = n + 1 end end; return n end)
  put("lightLead", function() local m = party()[1]; return m and Rules.tier(m) or 0 end)
  put("lightEggs", function() local n = 0; for _, m in ipairs(party()) do if m.egg then n = n + 1 end end; return n end)
  put("lightPurifiedIds", function()
    local ids = {}
    for _, m in ipairs(party()) do if m.purified and not Rules.isShadow(m) then ids[#ids + 1] = tostring(m.pid or m.personality or m.species) end end
    table.sort(ids)
    return table.concat(ids, ",")
  end)
  put("lightPlayTime", function() return store and store.doc and store.doc.time or 0 end)
  -- LIGHT r4: chapter E9 RELIC DEPTHS (plus/light/LightDepths)
  local function LD() return require("src.colosseum.plus.light.LightDepths") end
  put("lightSealed", function() return LD().sealedCount(store) end)
  put("lightSealedWatch", function() return LD().watch(store, party()) end)
  -- turn a mirror stone (a LIGHT lead needed): returns "turned" | "cold", and whether the crystal is lit now
  put("lightTurn", function(id)
    local lead = party()[1]
    local ok = LD().turn(store, id, lead and Rules.tier(lead) or 0)
    local tr = LD().trace(LD().states(store))
    store.dirty = true
    return ok and "turned" or "cold", tr.lit, tr.why
  end)
  put("lightLeadName", function() local m = party()[1]; return m and tostring(m.nickname or m.name or "POKeMON") or "POKeMON" end)
  -- the shifting hall turns Wes back WITHIN the room (a same-room p.warp never calls its afterWarp: the thread hung, the
  -- screen stayed faded out - found in play): put him at the spot, on the floor there, facing `face` (deg)
  put("lightPlace", function(x, z, face)
    local f = session and session.field and session.field:field()
    local pl = f and f.player
    if not pl then return false end
    pl.x, pl.z = tonumber(x) or pl.x, tonumber(z) or pl.z
    local fy = f.coll and f.coll.floorAt and f.coll:floorAt(pl.x, pl.z, 60, 0)
    if fy then pl.y = fy end
    if face then pl.facing = face end
    pl.vx, pl.vz = 0, 0
    return true
  end)
  put("lightBeamLit", function() return LD().trace(LD().states(store)).lit end)
  -- the shifting hall: an arch walked through -> "right" | "wrong" | "done" (the third right one)
  put("lightArch", function(a)
    local stage = store:var("e9.stage") or 0
    if stage >= LD().SHIFT_STAGES then return "done" end
    if not store:var("e9.shift_seed") then store:setVar("e9.shift_seed", 1 + math.floor((store.doc and store.doc.time or 0) % 997)) end
    local right = LD().rightArch(store:var("e9.shift_seed"), stage)
    if a == right then
      store:setVar("e9.stage", stage + 1)
      store.dirty = true
      return stage + 1 >= LD().SHIFT_STAGES and "done" or "right"
    end
    store:setVar("e9.stage", 0)
    store:setVar("e9.shift_seed", (store:var("e9.shift_seed") or 1) + 7) -- (the hall re-rolls its way)
    store.dirty = true
    return "wrong"
  end)
  pcall(function() require("src.colosseum.plus.lava.LavaField").api(p, session) end) -- groudon1: LQ04's lava calls (p.lava*)
  pcall(function() require("src.colosseum.plus.deeplab.DeepField").api(p, session) end) -- registeel1: LQ12's deep lab calls (p.deep*)
  pcall(function() require("src.colosseum.plus.spire.SpireField").api(p, session) end) -- rayquaza1: LQ09's spire calls (p.spire*)
  return p
end

-- the runner instance wrapper (no file of the runner is edited)
function M.wrap(session)
  local r = session and session.runner
  if not r or r._light2 then return false end
  r._light2 = true
  local o = r.start
  r.start = function(self, ref, opts)
    opts = opts or {}
    local fn = opts.fn
    if not fn then
      local ns, name = tostring(ref):match("^([^%.]+)%.(.+)$")
      local q = ns and self.content and self.content.quests and self.content.quests[ns]
      fn = q and q.scripts and q.scripts[name]
    end
    if type(fn) == "function" then
      local o2 = {}
      for k, v in pairs(opts) do o2[k] = v end
      o2.fn = function(p, arg) M.api(p, session); return fn(p, arg) end
      return o(self, ref, o2)
    end
    return o(self, ref, opts)
  end
  M.stats.wrapped = M.stats.wrapped + 1
  return true
end

return M
