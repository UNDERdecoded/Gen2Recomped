-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-HOMECOMING-3 (-- cphome3): THE BIRDS' ECHO AT THE THREE CROWNS (CPLUS-PLACES-2's item 3).
-- THE THREE CROWNS (plus:three_crowns, quests/crowns.lua) is where the AERIE's hunters took ARTICUNO, ZAPDOS and MOLTRES.
-- The birds' HOMECOMINGS (legends/LegendGems, home1) stay in their Orre rooms (lq01-03); this is a short echo of that:
-- a PURIFIED bird in the party, Wes at its own crown's capture site -> it steps out, looks up at its old perch, its cry,
-- the screen dims in its gem's colour (GemView.dimTo), the camera climbs to the perch, a few lines. Once per bird
-- (home3.echo_lq01..03); no item (the crown's site already gives one); the home1 homecoming not yet done -> one more line
-- that its heart still pulls toward Orre (A DISTANT CALL's riddle, legends/Homecoming2). All three heard -> a closing line.
-- One "-- cphome3" line in Homecoming2.tick calls M.tick. Original code and words; no disc data (species numbers are references).

local M = {}
M.OFF = false
M.ROOM = "plus:three_crowns"
M.R = 46                 -- u around the capture site: the echo starts
M.stats = { echoes = 0, err = nil }

-- the crowns (rooms/three_crowns.lua: SITE(...) and the perch props)
M.CROWNS = {
  { lq = "lq01", crown = "rime", site = { -235, 40, -192 }, perch = { -235, 40, -232 } },
  { lq = "lq02", crown = "thunder", site = { 0, 64, -214 }, perch = { 0, 64, -252 } },
  { lq = "lq03", crown = "ember", site = { 235, 40, -192 }, perch = { 235, 40, -232 } },
}

local LG = require("src.colosseum.plus.legends.LegendGems")
local function fl(store, k) local ok, v = pcall(store.flag, store, k); return ok and v and true or false end

-- pure: the crown whose echo should play now - Wes within M.R of its site, its bird purified in the party, not heard yet
-- -> crown, member | nil
function M.pending(store, party, px, pz)
  local pure = LG.purifiedIn(party)
  for _, c in ipairs(M.CROWNS) do
    local m = pure[c.lq]
    if m and not fl(store, "home3.echo_" .. c.lq) then
      local dx, dz = px - c.site[1], pz - c.site[3]
      if dx * dx + dz * dz <= M.R * M.R then return c, m end
    end
  end
  return nil
end
function M.allHeard(store)
  for _, c in ipairs(M.CROWNS) do if not fl(store, "home3.echo_" .. c.lq) then return false end end
  return true
end

local function party(f)
  local ok, LF = pcall(require, "src.colosseum.plus.light.LightField")
  return ok and LF.partyOf and LF.partyOf(f) or {}
end
local function cam(p, eye, at, secs) if p.sceneCam then pcall(p.sceneCam, { eye = eye, at = at, secs = secs or 0 }) end end

function M.play(session, f, c, m)
  local store = session.store
  local g = LG.BY_LQ[c.lq]
  local GV = require("src.colosseum.plus.legends.GemView")
  local pl = f.player
  local px, py, pz = pl.x, pl.y or c.site[2], pl.z
  local tx, tz = c.perch[1], c.perch[3]
  local dx, dz = tx - px, tz - pz
  local l = math.max(1, math.sqrt(dx * dx + dz * dz))
  local ax, az = px + dx / l * 22 + dz / l * 14, pz + dz / l * 22 - dx / l * 14   -- a step ahead of Wes, a little aside
  local face = math.deg(math.atan2(tx - ax, tz - az))
  M.stats.echoes = M.stats.echoes + 1
  store:setFlag("home3.echo_" .. c.lq, true)   -- (set first: a broken scene never loops)
  store.dirty = true
  session.runner:start("home3.echo_" .. c.lq, { interactive = true, fn = function(p)
    p.lock()
    p.wait(0.2)
    if p.sceneBars then pcall(p.sceneBars, true) end
    local okA, a = pcall(LG.spawn, f, g.species, ax, py, az, face)
    a = okA and a or nil
    cam(p, { px - dx / l * 60 + 30, py + 28, pz - dz / l * 60 }, { ax, py + 14, az }, 0)
    p.wait(0.4)
    local v = { mon = g.name }
    p.speaker(nil)
    p.say("home3.echo_out", v)
    pcall(function() require("src.colosseum.field.Evo31").cry(f, g.species) end)
    GV.dimTo(0.7, GV.KEY[c.lq])
    cam(p, { ax - dx / l * 40, py + 20, az - dz / l * 40 }, { tx, c.perch[2] + 30, tz }, 2.4)
    p.wait(2.6)
    p.say("home3.echo_" .. c.crown, v)
    if p.sceneShake then pcall(p.sceneShake, 0.25, 0.6) end
    p.say("home3.echo_answer_" .. c.crown, v)
    GV.dimTo(0)
    if not fl(store, "home1." .. c.lq) then
      p.say("home3.echo_orre", v)
      p.say("home2.call_" .. c.lq, v)
    else
      p.say("home3.echo_home", v)
    end
    if M.allHeard(store) then p.say("home3.echo_all") end
    if a and f.npcs then for i, b in ipairs(f.npcs) do if b == a then table.remove(f.npcs, i); break end end end
    if p.sceneEnd then pcall(p.sceneEnd, 0.6); p.wait(0.7) end
    if p.sceneBars then pcall(p.sceneBars, false) end
    p.unlock()
  end })
  return true
end

-- per frame (Homecoming2.tick's "-- cphome3" line)
function M.tick(session, f, dt)
  if M.OFF or not (session and session.store and session.runner and f and f.player and f.rec and f.rec.plusRoom) then return end
  M._t = (M._t or 0) + (dt or 0)
  if M._t < 0.4 then return end
  M._t = 0
  local pf = session.field
  local def = pf and pf.roomSet and pf:roomSet(f)
  if not (def and def.id == M.ROOM) then return end
  if not (pf.idle and pf:idle(f)) or (f.events and f.events.phase) then return end
  if session.runner.busy and session.runner:busy() then return end
  local c, m = M.pending(session.store, party(f), f.player.x, f.player.z)
  if not c then return end
  local ok, err = pcall(M.play, session, f, c, m)
  if not ok then M.stats.err = tostring(err) end
end

return M
