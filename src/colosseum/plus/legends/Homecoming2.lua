-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-HOMECOMING-2 (-- cphome2), on top of CPLUS-HOMECOMING-1 (legends/LegendGems):
-- 1. A DISTANT CALL. USER (verbatim): "After purifying them it should tell you return to his home or something along them lines
--    mysterious". Right after a quest legendary (LegendGems.GEMS) is purified - the RELIC STONE or any other way; before or
--    after the credits - and only while its HOMECOMING isn't done: the screen dims, a faint glow in its gem's colour, its cry,
--    and a riddle of where it was held ("It gazes north, toward a hollow veined with frost..."; never the room's name). The
--    riddle becomes a step of the side quest home2 (shown in the journal only once heard; ticked by that homecoming). Heard
--    before DR. ISCA's HOMECOMING idea -> her mail says so (quests/home2.lua `mails`; home1's own mail steps aside).
-- 2. MEWTWO's MASTER BALL. USER: "Master ball is fine they're going to need as many as they can get", then "Returning don't give
--    another masterball actually unless maybe you raise his level by 10 each time": the first homecoming gives one (home1);
--    bringing the SAME MEWTWO (personality value) home again gives another only when its level is >= 10 above the level
--    recorded at the last claim (vars home2.mt_lv / home2.mt_pid); otherwise a short line. Level 100 ends it by itself.
-- 3. The gem models (legends/GemView.tick) ride on this tick.
-- One "-- cphome2" line in LegendField.tick. Original code and words; no disc data (species / item numbers are references).

local M = {}
M.OFF = false
M.MT_STEP = 10        -- levels above the last claim for another MASTER BALL
M.MASTER_BALL = 1     -- the disc's item row (reference)
M.stats = { calls = 0, balls = 0, notYet = 0, other = 0, synced = 0 }

local LG = require("src.colosseum.plus.legends.LegendGems")

local function fl(store, k) local ok, v = pcall(store.flag, store, k); return ok and v and true or false end

-- pure: the first legendary in the party that is purified, whose call hasn't been heard and whose homecoming isn't done
function M.pendingCall(store, party)
  local pure = LG.purifiedIn(party)
  for _, g in ipairs(LG.GEMS) do
    local m = pure[g.lq]
    if m and not fl(store, "home2.heard_" .. g.lq) and not fl(store, "home1." .. g.lq) then return g, m end
  end
  return nil
end

-- pure: MEWTWO back at the glass maze's heart after its first homecoming.
-- rec = { lv = n|nil, pid = x|nil }, m = the member -> verdict ("ball" | "not_yet" | "other" | "first"), new rec
function M.mewtwoRule(rec, m)
  local lv = tonumber(m and m.level) or 1
  local pid = m and m.pid
  if not rec or rec.lv == nil then return "first", { lv = lv, pid = pid } end
  if rec.pid ~= nil and pid ~= nil and tostring(rec.pid) ~= tostring(pid) then return "other", rec end
  if lv >= rec.lv + M.MT_STEP then return "ball", { lv = lv, pid = rec.pid or pid } end
  return "not_yet", rec
end

function M.mtRec(store)
  local lv = store:var("home2.mt_lv")
  return { lv = tonumber(lv), pid = store:var("home2.mt_pid") }
end
function M.mtSave(store, rec)
  store:setVar("home2.mt_lv", rec.lv)
  if rec.pid ~= nil then store:setVar("home2.mt_pid", rec.pid) end
  store.dirty = true
end

local function party(f)
  local ok, LF = pcall(require, "src.colosseum.plus.light.LightField")
  return ok and LF.partyOf and LF.partyOf(f) or {}
end
local function idle(session, f)
  local pf = session.field
  if not (pf and pf.idle and pf:idle(f)) then return false end
  if (f.events and f.events.phase) or not f.player then return false end
  if session.runner and session.runner.busy and session.runner:busy() then return false end
  return true
end
local function sceneOff(p)
  if p.sceneEnd then pcall(p.sceneEnd, 0.6); p.wait(0.7) end
  if p.sceneBars then pcall(p.sceneBars, false) end
end

-- the call scene
function M.call(session, f, g)
  local store = session.store
  local GV = require("src.colosseum.plus.legends.GemView")
  local key = GV.KEY[g.lq]
  local pl = f.player
  local px, py, pz = pl.x, pl.y or 0, pl.z
  M.stats.calls = M.stats.calls + 1
  session.runner:start("home2.call_" .. g.lq, { interactive = true, fn = function(p)
    p.lock()
    p.wait(0.2)
    if p.sceneBars then pcall(p.sceneBars, true) end
    GV.dimTo(1, key)
    pcall(function() require("src.colosseum.field.Evo31").cry(f, g.species) end)
    p.wait(1.2)
    local v = { mon = g.name }
    p.speaker(nil)
    p.say("dim", v)
    if p.sceneCam then pcall(p.sceneCam, { eye = { px, py + 22, pz + 70 }, at = { px, py + 140, pz - 260 }, secs = 2.6 }) end
    p.say("calm", v)
    p.say("call_" .. g.lq, v)
    store:setFlag("home2.heard_" .. g.lq, true)
    store:setFlag("home2.heard", true)
    if not store:quest("home2") then pcall(store.setQuest, store, "home2", "active") end
    store.dirty = true
    GV.dimTo(0)
    p.say("after", v)
    p.say("journal")
    sceneOff(p)
    p.unlock()
  end })
end

-- MEWTWO's return visit
function M.mewtwoVisit(session, f, g, m)
  local store = session.store
  local verdict, rec = M.mewtwoRule(M.mtRec(store), m)
  session.runner:start("home2.mewtwo", { interactive = true, fn = function(p)
    p.lock()
    p.wait(0.2)
    p.speaker(nil)
    if verdict == "ball" then
      p.say("mt_back")
      p.say("mt_ball")
      p.giveItem(M.MASTER_BALL, 1)
      M.mtSave(store, rec)
      M.stats.balls = M.stats.balls + 1
      p.say("mt_note")
    elseif verdict == "other" then
      p.say("mt_other"); M.stats.other = M.stats.other + 1
    else
      if verdict == "first" then M.mtSave(store, rec) end   -- (a save from before this rule: remember it now)
      p.say("mt_not_yet"); M.stats.notYet = M.stats.notYet + 1
    end
    p.unlock()
  end })
end

-- ---- hooks (once) ------------------------------------------------------------------------------------------------------
function M.install()
  -- the first MEWTWO homecoming records its level + personality (home1 gives that first MASTER BALL)
  if LG.homecoming and LG.homecoming ~= M._home then
    local o = LG.homecoming
    M._home = function(session, f, g, m, ...)
      if g and g.lq == "lq18" and type(m) == "table" and session and session.store then
        pcall(M.mtSave, session.store, { lv = tonumber(m.level) or 1, pid = m.pid })
        M._mtDone = true   -- (no "not yet" line straight after the first homecoming in the same visit)
      end
      return o(session, f, g, m, ...)
    end
    LG.homecoming = M._home
  end
  -- the journal: home2's steps only once heard
  local okJ, J = pcall(require, "src.colosseum.plus.PlusJournal")
  if okJ and type(J) == "table" and J.entries and J.entries ~= M._entries then
    local o = J.entries
    M._entries = function(c, store, tab, ctx, ...)
      local out = o(c, store, tab, ctx, ...)
      pcall(M.filterSteps, c, store, out)
      return out
    end
    J.entries = M._entries
  end
end

function M.filterSteps(c, store, out)
  local q = c and c.quests and c.quests.home2
  if not q then return end
  for _, e in ipairs(out or {}) do
    if e.id == "home2" then
      local keep = {}
      for k, s in ipairs(q.steps or {}) do
        if e.steps[k] and (not s.heard or fl(store, "home2." .. s.heard)) then keep[#keep + 1] = e.steps[k] end
      end
      e.steps = keep
    end
  end
end

-- ---- per frame -----------------------------------------------------------------------------------------------------------
function M.tick(session, f, dt)
  if M.OFF or not (session and session.store) then return end
  pcall(function() require("src.colosseum.plus.legends.GemView").tick(session, f, dt) end)
  pcall(function() require("src.colosseum.plus.legends.CrownEcho").tick(session, f, dt) end) -- cphome3: the birds' echo at THE THREE CROWNS
  M.install()
  if not f then return end
  local store = session.store
  M._t = (M._t or 0) + (dt or 0)
  if M._t < 0.5 then return end
  M._t = 0
  -- the steps tick with the homecomings; the quest ends with HOMECOMING
  for _, g in ipairs(LG.GEMS) do
    if fl(store, "home1." .. g.lq) and not fl(store, "home2.home_" .. g.lq) then store:setFlag("home2.home_" .. g.lq, true); store.dirty = true; M.stats.synced = M.stats.synced + 1 end
  end
  if store:quest("home2") == "active" and store:quest("home1") == "done" then pcall(store.setQuest, store, "home2", "done") end
  -- room change: MEWTWO's visit may happen once per entry
  if M._rec ~= f.rec then M._rec = f.rec; M._mtDone = false end
  if not idle(session, f) then return end
  local mem = party(f)
  local g = M.pendingCall(store, mem)
  if g and M._callRec ~= f.rec then M._callRec = f.rec; return M.call(session, f, g) end   -- (one call per room visit: an old save with many purified ones isn't flooded)
  -- MEWTWO back at the heart of the glass maze, after its first homecoming
  if M._mtDone or not fl(store, "home1.lq18") then return end
  local pf = session.field
  local def = f.rec and f.rec.plusRoom and pf.roomSet and pf:roomSet(f)
  local gm = LG.BY_LQ.lq18
  if not (def and gm and def.id == gm.room) then return end
  local x, z = LG.spotOf(def, gm)
  if not x then return end
  local dx, dz = f.player.x - x, f.player.z - z
  if dx * dx + dz * dz > LG.HOME_R * LG.HOME_R then return end
  local m = LG.purifiedIn(mem).lq18
  if not m then return end
  M._mtDone = true
  M.mewtwoVisit(session, f, gm, m)
end

return M
