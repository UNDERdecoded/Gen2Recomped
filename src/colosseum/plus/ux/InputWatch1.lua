-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- cpflow1 (CPLUS-STORYFLOW-1, user 2026-12-28: "when I get to phenac I can't move the cutscene doesn't start like normal
-- ... check for more bugs like this"): THE FROZEN-INPUT SAFETY NET.
-- The Phenac freeze was a field whose pad stayed shut with NOTHING running: no fade, no box, no scene wait, no + script -
-- the floor's scripts were simply never stepped (a stale field/Black67 hold after the road's hand-off; fixed there). This
-- watch catches that whole class next time: when Wes's input has been locked for M.SECS seconds while no scene / script
-- / fade / box / menu / battle is running, it LOGS one line with the reasons and the state (once per episode), and in the
-- developer view (ux/ContentSafety.devView) shows a toast. It never changes the game's state: a real cutscene always has
-- something running (a scene wait, a box, a fade, a + script) and is never reported.
-- Pure decision in M.decide(snapshot) (tests drive it); M.snapshot(session, f) reads the live field.

local M = {}
M.ON = true
M.SECS = 8
M.stats = { reports = 0, episodes = 0, checks = 0 }
M.last = nil       -- the last report { room, reasons, state }
M.lockedFor = 0
M.reported = false

-- the live state, as plain fields
function M.snapshot(session, f)
  local s = {}
  if not f then return s end
  local ev = f.events
  local sc = f.scripts
  local cut = sc and sc.cut
  s.room = f.rec and f.rec.name
  -- what shuts the pad (Field.update: events:blocksMove, cut:padOpen, scripts:busy; Black67 skips the scripts)
  s.blocksMove = ev and ev.blocksMove and select(2, pcall(ev.blocksMove, ev)) == true or false
  s.padShut = cut and cut.padOpen and select(2, pcall(cut.padOpen, cut)) == false or false
  s.sceneLock = cut and cut.locked == true or false
  s.black67 = ev and ev.black67 ~= nil or false
  -- what counts as running
  s.fade = ev and ev.phase ~= nil or false
  s.box = ev and (ev.box ~= nil or ev.choiceBox ~= nil or ev.map ~= nil) or false
  s.battle = f.battle ~= nil
  s.waits = cut and cut.waits and #cut.waits or 0
  s.evcam = cut and cut.evcam ~= nil or false
  s.menu = (sc and sc.shop and sc.shop.ui ~= nil) or (f.bag and f.bag.ui ~= nil) or false
  s.talk = sc and sc.talk ~= nil and sc.talk.state ~= "done" or false
  s.autoMove = f.autoMove ~= nil
  s.plusScript = session and session.runner and select(2, pcall(session.runner.busy, session.runner)) == true or false
  do local RG = package.loaded["src.colosseum.plus.road.RoadGate"]; s.handoff = RG and RG.handoff ~= nil or false end
  do local okH, HA = pcall(require, "src.colosseum.plus.hm.HmAnim"); s.hm = okH and type(HA) == "table" and HA.busy and select(2, pcall(HA.busy)) == true or false end
  local th = cut and cut.mainTh
  s.mainState = th and th.state or "-"
  s.n31 = cut and cut.n31Clock
  s.clock = cut and cut.clock60
  return s
end

-- locked? running? -> the reasons it is locked, and whether anything runs
function M.decide(s)
  local why = {}
  if s.blocksMove then why[#why + 1] = "events" end
  if s.padShut then why[#why + 1] = "pad (room loop not polling native 31)" end
  if s.sceneLock then why[#why + 1] = "scene lock (native 32 without 33)" end
  if s.black67 then why[#why + 1] = "black67 hold" end
  local running = s.fade or s.box or s.battle or (s.waits or 0) > 0 or s.evcam or s.menu or s.talk or s.autoMove
    or s.plusScript or s.handoff or s.hm
  return #why > 0, running and true or false, why
end

local function stateLine(s)
  return ("room %s main %s n31 %s clock %s fade %s box %s waits %d scene %s plusScript %s"):format(tostring(s.room), tostring(s.mainState),
    s.n31 and ("%.1f"):format(s.n31) or "-", s.clock and ("%.1f"):format(s.clock) or "-", tostring(s.fade), tostring(s.box), s.waits or 0,
    tostring(s.sceneLock), tostring(s.plusScript))
end

-- one step; returns the report table when it fires (once per episode)
function M.step(s, dt)
  M.stats.checks = M.stats.checks + 1
  local locked, running, why = M.decide(s)
  if not locked or running then
    M.lockedFor, M.reported = 0, false
    return nil
  end
  if M.lockedFor == 0 then M.stats.episodes = M.stats.episodes + 1 end
  M.lockedFor = M.lockedFor + (tonumber(dt) or 0)
  if M.lockedFor < M.SECS or M.reported then return nil end
  M.reported = true
  M.stats.reports = M.stats.reports + 1
  M.last = { room = s.room, reasons = table.concat(why, ", "), state = stateLine(s), secs = M.lockedFor }
  return M.last
end

function M.tick(session, f, dt)
  if not M.ON or not f or not f.player then return end
  local r = M.step(M.snapshot(session, f), dt)
  if not r then return end
  pcall(function() require("src.core.Logger").warn("colosseum+ input locked %.0f s with nothing running: %s | %s", r.secs, r.reasons, r.state) end)
  local okC, CS = pcall(require, "src.colosseum.plus.ux.ContentSafety")
  if okC and CS.devView and CS.devView() and session and session.toast then
    pcall(session.toast, session, ("INPUT LOCKED %d s, nothing running (%s) - logged"):format(math.floor(r.secs), r.reasons), 6)
  end
end

return M
