-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 1: THE RADIANT TRIAL AND THE LIGHT RITUAL (COLOSSEUM_PLUS.md 7.2 / 7.6 / 7.7, R3 / R6).
--
-- Two + scripts (simple scenes this round: lines, the bloom, choices) that I4 "The First Glow" places at the
-- Relic Circle (and the Relic Stone after E4: LightData.ritual.relicStoneAfter):
--   * the RADIANT TRIAL: a LIGHT POKeMON whose Glow (13,500) and wins (50) are in passes it; the tier-up to
--     RADIANT follows at once (LightField's moment);
--   * the LIGHT RITUAL: ONE RADIANT or THREE LIGHT POKeMON in the party (no Glow spent); every party Shadow's
--     heart drops by 40 % of its gauge; a SEALED heart (+ roster purify "sealed") opens; GROUDON, KYOGRE,
--     RAYQUAZA and MEWTWO (R6) open only with SEVERAL RADIANT POKeMON (LightData.ritual.multiRadiant.count = 3);
--     again after 2 hours of play (+ var light.ritualAt).
-- start(session, "trial" | "ritual") runs one from anywhere (an NPC's / trigger's script calls
-- require(...).trial(p) / .ritual(p) inside its own thread instead).

local Rules = require("src.colosseum.plus.light.LightRules")

local M = {}
M.stats = { trials = 0, passed = 0, rituals = 0, drops = 0, unsealed = 0, short = 0 }

local function LF() return require("src.colosseum.plus.light.LightField") end
local function log(fmt, ...) local a = { ... }; pcall(function() require("src.core.Logger").info("colosseum+ light ritual: " .. fmt, unpack(a)) end) end

local function party(session)
  local f = session and session.field and session.field:field()
  return LF().partyOf(f), f
end

-- the trial inside a + script thread p
function M.trial(p, session)
  session = session or LF().session
  local list = party(session)
  M.stats.trials = M.stats.trials + 1
  p.say("light.trial_intro")
  local labels = {}
  for i, m in ipairs(list) do labels[i] = tostring(m.name) .. (Rules.tier(m) >= 2 and " (RADIANT)" or (Rules.tier(m) == 1 and " (LIGHT)" or "")) end
  labels[#labels + 1] = "CANCEL"
  local k = p.choose("light.trial_who", labels)
  local m = list[k or 0]
  if not m then return "cancel" end
  local v = { mon = tostring(m.name) }
  if not Rules.trialReady(m) then
    local nx = Rules.next(m) or {}
    local why
    if Rules.tier(m) >= 2 then why = "it is RADIANT already"
    elseif Rules.tier(m) < 1 then why = "it must be a LIGHT POKeMON first"
    else
      local parts = {}
      if (nx.glow or 0) > 0 then parts[#parts + 1] = ("%d more Glow"):format(nx.glow) end
      if (nx.wins or 0) > 0 then parts[#parts + 1] = ("%d more wins"):format(nx.wins) end
      why = table.concat(parts, ", ")
    end
    v.why = why
    p.say("light.trial_notready", v)
    return "notready"
  end
  m.light.trial = true
  M.stats.passed = M.stats.passed + 1
  p.say("light.trial_pass", v)
  log("%s passed the RADIANT trial", tostring(m.name))
  return "passed"
end

-- the ritual inside a + script thread p
function M.ritual(p, session)
  session = session or LF().session
  local list, f = party(session)
  local store = session.store
  local t = store.doc and store.doc.time or 0
  local ok, why = Rules.ritualOk(list, t, store:var("light.ritualAt"))
  M.stats.rituals = M.stats.rituals + 1
  if not ok then
    p.say(why == "power" and "light.ritual_nopower" or (why == "cooldown" and "light.ritual_cool" or "light.ritual_none"))
    return why
  end
  p.say("light.ritual_intro")
  LF().scene = { t = 0, tier = Rules.partyPower(list).radiant > 0 and 2 or 1 }
  p.wait(LF().SCENE_TIME)
  local power = Rules.partyPower(list)
  local okR, PS = pcall(require, "src.colosseum.plus.PlusShadow")
  local roster = okR and PS.roster() or nil
  for _, m in ipairs(list) do
    if Rules.isShadow(m) then
      local pts = LF().heartPoints(f, m)
      local r = Rules.ritualOn(m, pts, power, roster)
      m.lightHeartPrev = m.heart -- (the party boost must not multiply the ritual's own drop)
      local v = { mon = tostring(m.name), n = r.needs }
      if r.unsealed then p.say("light.ritual_unseal", v); M.stats.unsealed = M.stats.unsealed + 1 end
      if r.needs then p.say("light.ritual_short", v); M.stats.short = M.stats.short + 1 end
      if r.dropped > 0 then p.say("light.ritual_drop", v); M.stats.drops = M.stats.drops + 1 end
      log("%s: heart -%d (now %s), unsealed %s, needs %s", tostring(m.name), r.dropped, tostring(m.heart), tostring(r.unsealed), tostring(r.needs))
    end
  end
  store:setVar("light.ritualAt", t)
  store.dirty = true
  p.say("light.ritual_done")
  return "done"
end

-- ---- LIGHT r2: the IRIDESCENT trial ("the PRISM") ---------------------------------------------------------------
-- The + trainers of the gauntlet (ns "light"; LightData.iridescentTrial), put into the content like the lines
function M.installTrainers(session)
  local D = Rules.data()
  for _, c in ipairs({ session and session.watcher and session.watcher.content, session and session.runner and session.runner.content }) do
    if c then
      c.trainers = c.trainers or {}
      for i, e in ipairs(D.iridescentTrial or {}) do
        local id = "echo" .. i
        if not c.trainers["light." .. id] then
          local mons = {}
          for j, x in ipairs(e.mons) do mons[j] = { species = x.species, level = x.level } end
          c.trainers["light." .. id] = { id = id, name = id .. "_name", prize = 0, lose = "continue", mons = mons }
        end
      end
    end
  end
end

-- is E9 (the Relic Depths) done? LightData.tiers.iridescent.after (a + flag)
function M.afterOk(store)
  local a = Rules.data().tiers.iridescent.after
  if not a then return true end
  if a.flag then return store and store:flag(a.flag) and true or false end
  return true
end

-- the PRISM inside a + script thread p: choose a RADIANT POKeMON that is ready, it LEADS, three echoes in a row
function M.iridescent(p, session)
  session = session or LF().session
  local D = Rules.data()
  local store = session.store
  local list = party(session)
  M.stats.prisms = (M.stats.prisms or 0) + 1
  if not M.afterOk(store) then p.say("light.irid_after"); return "after" end
  local labels, cands = {}, {}
  for _, m in ipairs(list) do if Rules.tier(m) == 2 then cands[#cands + 1] = m; labels[#labels + 1] = tostring(m.name) end end
  if #cands == 0 then p.say("light.irid_notready", { mon = "No POKeMON", why = "it must be RADIANT" }); return "none" end
  p.say("light.irid_intro")
  labels[#labels + 1] = "CANCEL"
  local k = p.choose("light.irid_who", labels)
  local m = cands[k or 0]
  if not m then return "cancel" end
  local t = store.doc and store.doc.time or 0
  local ok, why = Rules.iridescentOk(m, t, store:var("light.iridAt"), true, D)
  local v = { mon = tostring(m.name) }
  if not ok then
    if why == "cooldown" then
      v.days = math.max(1, math.ceil((D.tiers.iridescent.cooldown - (t - (store:var("light.iridAt") or 0))) / 86400))
      p.say("light.irid_cool", v)
    else
      local nx = Rules.next(m, D) or {}
      local parts = {}
      if (nx.glow or 0) > 0 then parts[#parts + 1] = ("%d more Glow"):format(nx.glow) end
      if (nx.wins or 0) > 0 then parts[#parts + 1] = ("%d more wins"):format(nx.wins) end
      if (nx.shadows or 0) > 0 then parts[#parts + 1] = ("%d more Shadow POKeMON saved"):format(nx.shadows) end
      v.why = #parts > 0 and table.concat(parts, ", ") or "?"
      p.say("light.irid_notready", v)
    end
    return why
  end
  -- it leads (the trial's rule: the chosen POKeMON goes first)
  for i, x in ipairs(list) do if x == m and i ~= 1 then table.remove(list, i); table.insert(list, 1, m); break end end
  M.installTrainers(session)
  for i, e in ipairs(D.iridescentTrial or {}) do
    p.say("light.irid_echo", { echo = e.name })
    local r = p.trainer("echo" .. i)
    M.lastPrism = { echo = i, result = r }
    if r ~= "won" then p.say("light.irid_lost", v); return "lost" end
  end
  m.light.trial3 = true
  store:setVar("light.iridAt", t)
  store.dirty = true
  M.stats.prismPassed = (M.stats.prismPassed or 0) + 1
  p.say("light.irid_pass", v)
  log("%s passed the IRIDESCENT trial", tostring(m.name))
  return "passed"
end

-- run one as its own + script (interactive)
function M.start(session, kind)
  session = session or LF().session
  if not (session and session.runner) then return nil end
  LF().installText(session)
  return session.runner:start("light." .. kind, { interactive = true, fn = function(p)
    p.lock()
    local r
    if kind == "trial" then r = M.trial(p, session) elseif kind == "iridescent" then r = M.iridescent(p, session) else r = M.ritual(p, session) end
    M.last = r
    if (kind == "trial" or kind == "iridescent") and r == "passed" then
      -- the RADIANT moment right away (LightField sees the earned tier on its next check)
      local list = party(session)
      for _, m in ipairs(list) do if Rules.earned(m) > Rules.tier(m) then m.light.pending = Rules.earned(m) end end
    end
    p.unlock()
  end })
end

return M
