-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DISC HUNT round 1 (user 2026-12-17: "use things like the UFO, the SLIDERS and TUNNELS from REALGAM TOWER
-- and its assets etc to create NEW AREAS and NEW QUESTS"; COLOSSEUM_PLUS.md 17.21).
--
-- THE DISC'S ANIMATED SETS, PLACED BY REFERENCE. A disc room's small model sets (rec.props: the importer's skinned
-- prop models with their own clips - FORMATS "ROOM PROPS") are the game's moving machines: the Under's UFO platform
-- (M4_out set 8), Realgam Tower's capsule lift in its glass tube (D4_tower_1F_1 set 3), the colosseum's ceiling capsule
-- (D4_casino_colo set 1), the subway's glass-railed lift (M4_subway_B2_1 set 3), the dome doors and turning shutters
-- (D4_dome_9 sets 2-8), the lab's glass cylinder doors (D1_labo_B1 set 8), terminals with live screens (D1_garage_1F
-- set 3), the windmill's gears (M2_windmill_1F)... This module stands any of them in a + room (or, through a quest's
-- `discSets` list, in a disc room) as a FieldProps actor and plays its OWN clips (the player's cache file; nothing of
-- the disc is in the repo):
--
--   discSets = { {
--     id, room = "<disc room>", set = n,            -- the prop set (rec.props[*].set) of that disc room
--     x, y, z, f?,                                  -- where its anchor stands, turned by f degrees
--     anchor = { x, y, z }?,                        -- the anchor in the set's own units (default: the bottom centre of
--                                                   --   its rest bounds; a ride's default: its rider joint's x / z)
--     mode = "loop" | "still" | "near" | "ride",    -- loop a clip / hold one frame / open when Wes comes near / a ride
--     clip = n?, frame = n?, rate = fps?,           -- (1-based clip; the game plays set clips at 0.5 a tick = 30 fps)
--     near = { r = u, open = clip, close = clip }?, -- mode "near"
--     when = cond?,                                 -- shown only while it holds (PlusCond)
--     inRoom = "<room>"?                            -- (in a QUEST's discSets list: the room it stands in)
--     row = n?,                                     -- polish6: instead of `set`, the disc room's CHARACTER ROW n (its REL
--                                                   --   npc n: the Under's UFO saucer is M4_out row 16), its model + clips
--     own = true?,                                  -- polish6 (with `row`, in that disc room itself): no copy - the room's
--                                                   --   own actor rides; idle, the disc's script keeps it (clip, place)
--     ride.idleLoop = true?                         -- polish6: a copy's rest clip loops while idle (the saucer's hover)
--     ride.depart.sound / ride.arrive.sound = id?   -- polish6: a disc sound id played as the ride starts
--     ride = {                                      -- mode "ride": the set CARRIES WES (models/Ride9's rule: rider
--       var = "ns.name",                            --   world = carrier world x carrier joint x local)
--       joint = k, deck = u?,                       --   the rider joint (0-based) and Wes's height over the anchor
--       rest = { clip, frame },                     --   its pose when idle
--       depart = { value = v, clip = c, fly = { dx, dy, dz, s }? },   -- var == v: Wes is put aboard, clip c plays,
--                                                   --   then the set flies off by (dx, dy, dz) over s seconds; var -> 0
--       arrive = { value = v, clip = c, from = { dx, dy, dz, s }? },  -- var == v (set before the warp): the set comes in
--                                                   --   from (dx, dy, dz) with Wes aboard, plays clip c, he steps off
--       step = { x, z },                            --   where Wes stands after arriving (room units)
--     } } }
--
-- The scripts (sandboxed) only set the var (p.setVar) and wait for it to fall back to 0; this module does the rest, so a
-- quest writes `board` / `arrive` as plain flag steps. Called from hm/HmGround.tick (one "-- dischunt1" line: every
-- room, disc or +). Original code; the clips, models and joints are the disc's, read at run time.

local M = {}
M.RATE = 30          -- set clips: 0.5 a tick (models/PropAnim)
M.stats = { built = 0, placed = 0, missing = 0, departs = 0, arrivals = 0, loops = 0, nears = 0 }
M.state = nil
M.log = {}
local function note(s) if #M.log > 60 then table.remove(M.log, 1) end; M.log[#M.log + 1] = s end
local function num(v, d) return type(v) == "number" and v or (d or 0) end

-- ---- pure -----------------------------------------------------------------------------------------------------
-- the actor origin for a set whose anchor c (own units) should stand at t, turned by deg (as hm/HmDoor.origin)
function M.origin(c, t, deg)
  local r = math.rad(deg or 0)
  local cs, sn = math.cos(r), math.sin(r)
  return t[1] - (cs * c[1] + sn * c[3]), t[2] - c[2], t[3] - (-sn * c[1] + cs * c[3])
end

function M.smooth(t) t = math.max(0, math.min(1, t)); return t * t * (3 - 2 * t) end

-- the default anchor: the rest bounds' bottom centre
function M.anchorOf(pr, def)
  if type(def.anchor) == "table" then return { def.anchor[1], def.anchor[2], def.anchor[3] } end
  if pr and pr.bmin and pr.bmax then return { (pr.bmin[1] + pr.bmax[1]) / 2, pr.bmin[2], (pr.bmin[3] + pr.bmax[3]) / 2 } end
  return { 0, 0, 0 }
end

-- a clip's frame after t seconds at rate (held at the end unless loop)
function M.frameAt(frames, t, rate, loop)
  local last = math.max(0, (frames or 1) - 1)
  local fr = t * (rate or M.RATE)
  if loop then return last > 0 and (fr % (last + 1)) or 0 end
  return math.min(last, fr)
end

-- the ride's phase machine, one step (pure: r = { phase, t, ... }, the def, the clip lengths): returns the pose
-- { clip, frame, off = { dx, dy, dz }, attached, done }
--   idle -> (depart) lift -> fly -> gone      idle -> (arrive) approach -> land -> idle
function M.rideStep(r, d, dt, lens)
  r.t = (r.t or 0) + dt
  local rd = d.ride or {}
  local pose = { clip = rd.rest and rd.rest[1], frame = rd.rest and rd.rest[2] or 0, off = { 0, 0, 0 }, attached = false }
  if r.phase == "lift" then
    local c = rd.depart.clip
    pose.clip, pose.attached = c, true
    pose.frame = M.frameAt(lens[c], r.t, d.rate)
    if pose.frame >= math.max(0, (lens[c] or 1) - 1) then r.phase, r.t = (rd.depart.fly and "fly" or "gone"), 0 end
  elseif r.phase == "fly" or r.phase == "gone" then
    local c = rd.depart.clip
    pose.clip, pose.frame, pose.attached = c, math.max(0, (lens[c] or 1) - 1), true
    local fl = rd.depart.fly or { 0, 0, 0, 0.01 }
    local k = r.phase == "gone" and 1 or M.smooth(r.t / math.max(0.01, fl[4] or 1))
    pose.off = { fl[1] * k, fl[2] * k, fl[3] * k }
    if r.phase == "fly" and r.t >= (fl[4] or 1) then r.phase, r.t = "gone", 0; pose.done = "depart" end
  elseif r.phase == "approach" then
    local c = rd.arrive.clip
    pose.clip, pose.frame, pose.attached = c, 0, true
    local fr = rd.arrive.from or { 0, 0, 0, 0.01 }
    local k = 1 - M.smooth(r.t / math.max(0.01, fr[4] or 1))
    pose.off = { fr[1] * k, fr[2] * k, fr[3] * k }
    if r.t >= (fr[4] or 1) then r.phase, r.t = "land", 0 end
  elseif r.phase == "land" then
    local c = rd.arrive.clip
    pose.clip, pose.attached = c, true
    pose.frame = M.frameAt(lens[c], r.t, d.rate)
    if pose.frame >= math.max(0, (lens[c] or 1) - 1) then r.phase, r.t = "idle", 0; pose.done = "arrive"; pose.attached = false
      r.restClip, r.restFrame = c, math.max(0, (lens[c] or 1) - 1) end
  end
  if r.phase == "idle" and r.restClip then pose.clip, pose.frame = r.restClip, r.restFrame end
  return pose
end

-- the entries for a room: a + room's own list, and every quest's entries for it (disc rooms)
function M.entriesFor(content, rec)
  local out = {}
  if not rec then return out end
  local def = rec.plusRoom
  if content and content.rooms and rec.name and content.rooms[rec.name] then def = content.rooms[rec.name] end
  for _, e in ipairs(type(def) == "table" and type(def.discSets) == "table" and def.discSets or {}) do out[#out + 1] = e end
  local ids = {}
  for id, q in pairs(content and content.quests or {}) do if type(q.discSets) == "table" then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do
    for _, e in ipairs(content.quests[id].discSets) do if e.inRoom == rec.name then out[#out + 1] = e end end
  end
  return out
end

-- validation (tests / PlusContent-free): a list of error strings
function M.validate(list)
  local errs = {}
  for i, e in ipairs(list or {}) do
    local p = ("discSets[%d]"):format(i)
    if type(e) ~= "table" then errs[#errs + 1] = p .. ": a table" else
      if type(e.id) ~= "string" then errs[#errs + 1] = p .. ": id" end
      if type(e.room) ~= "string" then errs[#errs + 1] = p .. ": room (a disc room name)" end
      if type(e.set) ~= "number" and type(e.row) ~= "number" then errs[#errs + 1] = p .. ": set (a number) or row (a character row)" end
      if e.own and type(e.row) ~= "number" then errs[#errs + 1] = p .. ": own needs row" end
      for _, k in ipairs({ "x", "z" }) do if type(e[k]) ~= "number" then errs[#errs + 1] = p .. ": " .. k end end
      local mode = e.mode or "loop"
      if mode ~= "loop" and mode ~= "still" and mode ~= "near" and mode ~= "ride" then errs[#errs + 1] = p .. ": mode" end
      if mode == "ride" then
        local r = e.ride
        if type(r) ~= "table" or type(r.var) ~= "string" or not r.var:match("^[%a_][%w_]*%.[%a_][%w_]*$") then errs[#errs + 1] = p .. ": ride.var \"ns.name\""
        else
          if type(r.joint) ~= "number" then errs[#errs + 1] = p .. ": ride.joint" end
          if not (r.depart or r.arrive) then errs[#errs + 1] = p .. ": ride.depart or ride.arrive" end
          if r.depart and (type(r.depart.clip) ~= "number" or r.depart.value == nil) then errs[#errs + 1] = p .. ": ride.depart { value, clip }" end
          if r.arrive and (type(r.arrive.clip) ~= "number" or r.arrive.value == nil) then errs[#errs + 1] = p .. ": ride.arrive { value, clip }" end
          if r.arrive and type(r.step) ~= "table" then errs[#errs + 1] = p .. ": ride.step { x, z } (where Wes steps off)" end
        end
      end
    end
  end
  return errs
end

-- ---- field ----------------------------------------------------------------------------------------------------
local function propRec(f, room, set)
  for _, r in ipairs(f.rooms or {}) do
    if r.name == room and not r.plusRoom then
      for _, p in ipairs(r.props or {}) do if p.set == set and p.file and p.anim then return p end end
    end
  end
end
M.propRec = propRec

-- polish6: a disc room's CHARACTER ROW model (its REL npc `row`: the room record's field.npcs[row].id -> the character
-- table's model name -> the room archive's model record), and the actor standing for it when that room is shown
local function rowRec(f, room, row)
  for _, r in ipairs(f.rooms or {}) do
    if r.name == room and not r.plusRoom then
      local n = r.field and r.field.npcs and r.field.npcs[row]
      local ch = n and f.character and f:character(n.id)
      local rec = ch and f.modelRec and f:modelRec(ch.name, r.archive)
      if rec and rec.anim then return rec end
    end
  end
end
M.rowRec = rowRec
local function rowActor(f, room, row)
  if not (f.rec and f.rec.name == room) then return nil end
  for _, a in ipairs(f.npcs or {}) do if a.row == row and not a.plus then return a end end
end
M.rowActor = rowActor

local function clipLens(m)
  local lens = {}
  local Actor = require("src.colosseum.field.FieldActor")
  for i = 1, (m.anims and #m.anims.clips or 0) do local c = Actor.clip(m, i); lens[i] = c and c.frames or 1 end
  return lens
end

local function jointRest(m, clipIx, frame, k)
  local sk = m.mesh and m.mesh.skin and m.mesh.skin.skeleton
  if not sk then return { 0, 0, 0 } end
  local Actor = require("src.colosseum.field.FieldActor")
  sk:pose(clipIx and Actor.clip(m, clipIx) or nil, frame or 0)
  local w = sk.world[math.max(1, math.min(sk.n, (k or 0) + 1))]
  local p = { w[4], w[8], w[12] }
  sk:pose(nil, 0)
  return p
end

local function condOk(session, f, c)
  if c == nil then return true end
  local pf = session and session.field
  if not (pf and pf.cond) then return true end
  local ok, v = pcall(pf.cond, pf, c, f)
  return ok and v and true or false
end

local function store(session) return session and session.store end
local function getVar(session, k) local s = store(session); if not s then return nil end; local ok, v = pcall(s.var, s, k); return ok and v or nil end
local function setVar(session, k, v) local s = store(session); if s then pcall(s.setVar, s, k, v) end end

function M.build(session, f)
  local P = f.props
  if not (P and P.list) then return nil end
  local c = session and session.watcher and session.watcher.content
  local list = M.entriesFor(c, f.rec)
  local st = { rec = f.rec, listRef = P.list, items = {}, session = session }
  if #list == 0 then return st end
  pcall(function() require("src.colosseum.models.Ride9").install() end)
  local Actor = require("src.colosseum.field.FieldActor")
  for _, d in ipairs(list) do
    local pr, m
    local own = d.own and d.row and rowActor(f, d.room, d.row) or nil -- polish6
    if own then m = own.m
    elseif d.row then local rr = rowRec(f, d.room, d.row); m = rr and Actor.model(f, rr) -- polish6
    else pr = propRec(f, d.room, d.set); m = pr and Actor.model(f, pr) end
    if own and m and m.mesh and m.mesh.skin and m.anims then
      -- polish6: the room's own actor (the Under's saucer): nothing new in the list; idle, the disc's script drives it
      local it = { a = own, d = d, m = m, own = true, t = 0, lens = clipLens(m), r = { phase = "idle", t = 0 } }
      it.ox, it.oy, it.oz = own.x or 0, own.y or 0, own.z or 0
      local draw = own.draw
      own.draw = function(self, ...)
        if it.active then self.clip = self.dhClip or self.clip; self.frame = self.dhFrame or self.frame end
        return draw(self, ...)
      end
      st.items[#st.items + 1] = it
      M.stats.placed = M.stats.placed + 1
    elseif m and m.mesh and m.mesh.skin and m.anims then
      local a = Actor.new(m, nil, 0, 0, 0, d.f or 0)
      a.clip, a.clipIx, a.frame, a.role = false, nil, 0, "prop"
      a.prop, a.state, a.after, a.discSet = pr, "dh", "dh", d.id
      local it = { a = a, d = d, m = m, pr = pr, t = 0, lens = clipLens(m), r = { phase = "idle", t = 0 } }
      local anc = M.anchorOf(pr, d)
      if d.mode == "ride" and type(d.anchor) ~= "table" then
        local rd = d.ride
        local rc = rd.rest and rd.rest[1] or (rd.depart and rd.depart.clip) or (rd.arrive and rd.arrive.clip)
        local J = jointRest(m, rc, rd.rest and rd.rest[2] or 0, rd.joint)
        anc = { J[1], d.row and J[2] or anc[2], J[3] } -- (polish6: a character row's deck joint stands AT the spot)
        it.jrest = J
      end
      it.anchor = anc
      it.ox, it.oy, it.oz = M.origin(anc, { d.x, d.y or 0, d.z }, d.f or 0)
      a.x, a.y, a.z = it.ox, it.oy, it.oz
      if d.mode == "ride" and not it.jrest then
        it.jrest = jointRest(m, d.ride.rest and d.ride.rest[1], d.ride.rest and d.ride.rest[2] or 0, d.ride.joint)
      end
      local draw = a.draw
      a.draw = function(self, ...)
        if self.dhHidden then return 0 end
        self.clip = self.dhClip or false
        self.frame = self.dhFrame or 0
        return draw(self, ...)
      end
      P.list[#P.list + 1] = a
      st.items[#st.items + 1] = it
      M.stats.placed = M.stats.placed + 1
    else
      M.stats.missing = M.stats.missing + 1
      note(("missing set %s %s:%s"):format(tostring(d.id), tostring(d.room), tostring(d.set)))
    end
  end
  M.stats.built = M.stats.built + 1
  return st
end

-- put an actor aboard: Ride9's rider record with Wes's local place on the joint (the anchor + deck height)
local function board(it, actor, dx, dz)
  local R = require("src.colosseum.models.Ride9")
  if not R.attach(nil, actor, it.a, it.d.ride.joint) then return false end
  if it.own then -- polish6: as the disc's own ride (native 70 + 59): Wes at the joint, the partner behind him
    actor.ride9.x, actor.ride9.y, actor.ride9.z = 0, it.d.ride.deck or 0, dz and dz < 0 and dz or 0
    actor.ride9.f = (actor.facing or 0)
    return true
  end
  local J = it.jrest or { 0, 0, 0 }
  local anc = it.anchor
  actor.ride9.x = anc[1] - J[1] + (dx or 0)
  actor.ride9.y = anc[2] + (it.d.ride.deck or 0) - J[2]
  actor.ride9.z = anc[3] - J[3] + (dz or 0)
  actor.ride9.f = (actor.facing or 0) - (it.d.f or 0)
  return true
end
local function unboard(actor)
  if actor and actor.ride9 then pcall(require("src.colosseum.models.Ride9").detach, actor) end
end

local function partnerOf(f)
  local pa = f.partner
  local cut = f.scripts and f.scripts.cut
  if pa and cut and cut.partnerShown and cut:partnerShown() then return pa end
  return nil
end

-- the room is up: no warp fade running and (an assembled room) its ground entered - the field spawns Wes again then
function M.settled(f)
  if f.events and f.events.phase then return false end
  local pr = f.rec and f.rec.plusRoom
  if pr and type(pr.ground) == "table" then
    local okG, HG = pcall(require, "src.colosseum.plus.hm.HmGround")
    if not (okG and HG.state and HG.state.f == f and HG.state.rec == f.rec) then return false end
  end
  return true
end

function M.update(st, session, f, dt)
  for _, it in ipairs(st.items) do
    local d, a = it.d, it.a
    if not it.own then a.dhHidden = not condOk(session, f, d.when) end
    local mode = d.mode or "loop"
    if mode == "loop" then
      it.t = it.t + dt
      local ci = d.clip or 1
      a.dhClip = require("src.colosseum.field.FieldActor").clip(it.m, ci)
      a.dhFrame = M.frameAt(it.lens[ci], it.t, d.rate, true)
    elseif mode == "still" then
      local ci = d.clip or 1
      a.dhClip = require("src.colosseum.field.FieldActor").clip(it.m, ci)
      a.dhFrame = d.frame or 0
    elseif mode == "near" then
      local p = f.player
      local nr = d.near or {}
      local want = "closed"
      if p then
        local dx, dz = p.x - d.x, p.z - d.z
        if dx * dx + dz * dz <= (nr.r or 30) ^ 2 then want = "open" end
      end
      if want ~= it.want then
        it.t = (it.want == nil and want == "closed") and 1e6 or 0 -- models r15: a door set starts SHUT (its close clip held at the end, as the floor load's native 96 state 3), not playing its close from the open pose
        it.want = want; M.stats.nears = M.stats.nears + 1
      end
      it.t = it.t + dt
      local ci = want == "open" and (nr.open or 1) or (nr.close or 2)
      a.dhClip = require("src.colosseum.field.FieldActor").clip(it.m, ci)
      a.dhFrame = M.frameAt(it.lens[ci], it.t, d.rate, false)
    elseif mode == "ride" then
      local rd, r = d.ride, it.r
      local v = getVar(session, rd.var)
      if r.phase == "idle" and v ~= nil and v ~= 0 then
        if rd.depart and v == rd.depart.value then
          r.phase, r.t = "lift", 0
          if rd.depart.sound then pcall(function() require("src.colosseum.ColosseumAudio").play(rd.depart.sound, f.cache) end) end -- polish6
          M.stats.departs = M.stats.departs + 1
          note("depart " .. d.id)
        elseif rd.arrive and v == rd.arrive.value and M.settled(f) then
          r.phase, r.t = "approach", 0
          if rd.arrive.sound then pcall(function() require("src.colosseum.ColosseumAudio").play(rd.arrive.sound, f.cache) end) end -- polish6
          M.stats.arrivals = M.stats.arrivals + 1
          note("arrive " .. d.id)
        end
      end
      local pose = M.rideStep(r, d, dt, it.lens)
      if it.own then
        -- polish6: the room's own actor is ours only while a ride runs; idle it stays the disc's (its script, its clip)
        it.active = r.phase ~= "idle"
        if it.active then
          a.dhClip = pose.clip and require("src.colosseum.field.FieldActor").clip(it.m, pose.clip) or false
          a.dhFrame = pose.frame or 0
          a.clip, a.frame = a.dhClip or a.clip, a.dhFrame
          a.x, a.y, a.z = it.ox + pose.off[1], it.oy + pose.off[2], it.oz + pose.off[3]
        elseif it.wasActive then a.x, a.y, a.z = it.ox, it.oy, it.oz end
        it.wasActive = it.active
      else
        if r.phase == "idle" and rd.idleLoop and pose.clip then -- polish6: the rest clip loops (the saucer's hover)
          it.t = it.t + dt
          pose.frame = M.frameAt(it.lens[pose.clip], it.t, d.rate, true)
        end
        a.dhClip = pose.clip and require("src.colosseum.field.FieldActor").clip(it.m, pose.clip) or false
        a.dhFrame = pose.frame or 0
        a.x, a.y, a.z = it.ox + pose.off[1], it.oy + pose.off[2], it.oz + pose.off[3]
      end
      local p, pa = f.player, partnerOf(f)
      if pose.attached then
        if p and not p.ride9 then board(it, p, 0, 3); a.dhHidden = false; note(("board %s Wes %.0f %.0f %.0f phase %s"):format(d.id, p.x, p.y, p.z, tostring(r.phase))) end
        if pa and not pa.ride9 then board(it, pa, 0, -5) end
      end
      if pose.done == "depart" then
        setVar(session, rd.var, 0)
      elseif pose.done == "arrive" then
        unboard(p); unboard(pa)
        if p and rd.step then
          p.x, p.z = rd.step[1], rd.step[2]
          local y
          if f.coll and f.coll.floorAt then local okY, fy = pcall(f.coll.floorAt, f.coll, p.x, p.z, (d.y or 0) + 60, 200); if okY then y = fy end end
          p.y = y or (d.y or 0)
          if pa then pa.x, pa.y, pa.z = p.x, p.y, p.z + 8 end
          note(("step off %s Wes %.0f %.0f %.0f"):format(d.id, p.x, p.y, p.z))
        end
        setVar(session, rd.var, 0)
      end
      it.pose = pose
    end
  end
end

-- per frame (hm/HmGround.tick): (re)build for the room shown, then step
function M.tick(session, f, dt)
  if M.OFF or not f then return end
  pcall(function() require("src.colosseum.plus.dischunt.DiskUfo").tick(session, f, dt) end) -- polish6: the A-DISK at the Under's UFO
  local st = M.state
  local P = f.props
  if st and (st.rec ~= f.rec or not P or st.listRef ~= P.list) then
    -- a room change: riders let go (the next room's arrival boards them again)
    -- (no world update: the old room's carrier must not move Wes in the new room)
    if f.player and f.player.ride9 then f.player.ride9 = nil; note("room change: Wes let go") end
    if f.partner and f.partner.ride9 then f.partner.ride9 = nil end
    M.state, st = nil, nil
  end
  if not st and f.rec and P and P.list then
    local ok, made = pcall(M.build, session, f)
    if ok then st = made; M.state = made else M.lastError = tostring(made); M.state = { rec = f.rec, listRef = P.list, items = {} }; st = M.state end
  end
  if st and #st.items > 0 then
    local ok, err = pcall(M.update, st, session, f, dt or 0)
    if not ok then M.lastError = tostring(err) end
  end
end

-- for harnesses / the HUD
function M.find(id)
  for _, it in ipairs(M.state and M.state.items or {}) do if it.d.id == id then return it end end
end
function M.hudLine()
  local s = M.stats
  return ("discsets placed %d missing %d departs %d arrivals %d%s"):format(s.placed, s.missing, s.departs, s.arrivals, M.lastError and (" ERR " .. M.lastError) or "")
end

return M
