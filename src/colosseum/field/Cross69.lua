-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A WALK-INTO ROW FIRES WHEN WES'S MOVE CROSSES ITS PLANE (story round 69, start.dol USA).
--
-- User-visible bug (round 67): The Under's M4_out_2 world-map plane opened the map in 1 run of 3 after the lift -
-- Wes walked straight onto it at SPEED 4 and stood there; the port's "armed" rule (round 5: the planes re-arm once
-- Wes stands on none) never armed, because he had not stood clear of every plane since the room's load.
-- FROM CODE: there is no "armed" state in the game. Native 31 (0x8012EBD4) runs each touched row by method from the
-- three lists the character mover 0x8018E9B4 fills on every move (0x8012BAF0): METHOD 1 (walk into) gets a plane only
-- from 0x801101B4 (from, to) - the move's segment, both ends raised 8.5 (sda2 -0x5E10), CROSSING one of the plane's
-- trigger triangles (hit t in [0, 1], inside the triangle) from its front (normal . (to - from) < 0). Standing on a
-- plane, or walking out of it, lists nothing; the next crossing lists it again. (field/Walk68 ports the same test for
-- the walk-on after a house door; this module uses it for every method-1 row: warps, the world map, lifts, scripts.)
-- Method 2 (come near: the swept sphere) keeps the port's sphere touch and its arm rule (not changed here).
-- PORT: FieldEvents.afterMove calls M.frame (every frame: the move's segment from the last position) and, where the
-- room's pass runs, M.pass before the old touch loop; with KEEP_ARM off the old loop skips the method-1 rows M.owns.
-- RECONSTRUCTED: a method-1 row whose plane has no trigger triangle in the room keeps the round-5 rule (touch + arm);
-- KEEP_ARM (below, on) keeps that rule for every row as a fallback beside the crossing test.
-- No game data here.

local W68 = require("src.colosseum.field.Walk68")

local M = {}
M.ON = true
-- RECONSTRUCTED fallback (r69g, Pyrite's windmill): the port spawns Rui 12 units behind Wes on arrival - in the windmill
-- that is the exit corridor, past the exit plane (z -42.5); the character push stops Wes 0.2 short of the plane, so a
-- crossing-only exit never fires (the game's arrival / partner placement is not ported the same way). While KEEP_ARM is
-- on, the round-5 rule (touch once re-armed) still runs after the crossing test: a walk-into row fires on whichever
-- comes first. Off = the game's crossing-only rule.
-- story r70: STAYS ON. With Rui placed as the game places her (field/Place70: 9.0 behind, 0x8012F610) and her step
-- back inside 9.0 from code (Partner44.MIN_GAP), she is 9.4 away when Wes reaches the windmill's exit - and Wes still
-- stops at z -42.7..-43.2, short of the plane (r70d): round 69's "her push" was not the cause; his own wall test
-- (slot 2, pushWalls) holds him there. Until that is read, the fallback stays.
-- story r72: OFF. Read: the game's walls (0x8018E9B4 flag 0x100 -> 0x8010F320) are ONE sphere of the character row's
-- radius (+0x18, 4.0 for Wes; 3.0 without a row) at the move's end raised 8.5, sub-stepped along the move - the same
-- stop as the port's for a doorway's full-height frame. The "0.2 short" was the test driver steering at a plane
-- triangle's centroid (windmill x 3.33) inside the frame's radius band (5.52 - 4): Wes pressed into the frame. Walked
-- across (r72a-r72b, s72*): 22 exits + 22 entries in Pyrite, Phenac, Agate, the Under, Outskirt Stand fire by the
-- crossing alone. The fallback also let Wes walk into a LOCKED door's room (Pyrite's building, door 15: needed flag
-- 1034 clear, native 96 keeps it shut, its collision object 7 stands on plane 5).
M.KEEP_ARM = false
M.stats = { segs = 0, crossed = 0, fired = 0, owned = 0, kept = 0 }

-- story r72 (coordinator's cross-owner note): KEEP_ARM off is read from the COLOSSEUM disc's code, so the crossing
-- alone decides only on a vanilla Colosseum floor. A COLOSSEUM+ room (rec.plusRoom: planes made by the + tools) and an
-- XD floor (rec.xd: XD's walk-into test not read - the HQ Lab's exit plane sits above the raised move) keep the
-- round-5 touch + arm rule as before (XD's Xd6Field override stays on top of this).
function M.discFloor(rec)
  if not rec then return true end
  return not (rec.plusRoom or rec.xd)
end

-- the room's per-plane answer: does the crossing test decide this plane? (triangles present)
local function planeTris(ev, plane)
  local f = ev.f
  local cache = ev._c69tris
  if not cache or cache.coll ~= f.coll then cache = { coll = f.coll, has = {} }; ev._c69tris = cache end
  local v = cache.has[plane]
  if v == nil then v = W68.tris(f.coll, plane) ~= nil; cache.has[plane] = v end
  return v
end

-- is this link decided by the crossing test ONLY? (false while KEEP_ARM: the round-5 touch + arm rule still runs too)
function M.owns(ev, k)
  if not M.ON or M.KEEP_ARM or not k or k.m ~= 1 or not (ev and ev.f and ev.f.coll) then return false end
  if not M.discFloor(ev.f.rec) then M.stats.kept = M.stats.kept + 1; return false end -- story72: see M.discFloor
  if k.near42 then M.stats.near = (M.stats.near or 0) + 1; return false end -- r84: Realgam's come-near door rows (common fn 12, METHOD 2: the swept sphere) that field/Round42 hands on as warps are not walk-into rows: the crossing-only rule never fired on the tower 2F cabin (its plane stands on a wall, z -32.1) - the ending's way in
  return planeTris(ev, k.t)
end

-- every frame (FieldEvents.afterMove's first line): the move's segment since the last frame in the same room
function M.frame(ev)
  local f = ev and ev.f
  local p = f and f.player
  if not p then ev._c69 = nil; return end
  local last = ev._c69
  if last and last.rec == f.rec and last.p == p then
    ev._c69seg = { last.x, last.y, last.z, p.x, p.y, p.z }
  else
    ev._c69seg = nil -- a room load (or a new player actor): no segment on the first frame
  end
  ev._c69 = { rec = f.rec, p = p, x = p.x, y = p.y, z = p.z }
end

-- the pass's method-1 rows by the crossing test; true when a row ran (the old loop is not run this frame)
function M.pass(ev)
  if not M.ON then return false end
  local s = ev._c69seg
  if not s then return false end
  if s[1] == s[4] and s[2] == s[5] and s[3] == s[6] then return false end
  local f = ev.f
  local links = ev:links(f.rec)
  M.stats.segs = M.stats.segs + 1
  local done = {}
  for _, k in ipairs(links) do
    if k.m == 1 and not done[k.t] and planeTris(ev, k.t) then
      done[k.t] = true
      if W68.crossed(f.coll, k.t, s[1], s[2], s[3], s[4], s[5], s[6]) then
        M.stats.crossed = M.stats.crossed + 1
        if M.run(ev, k.t, links) then M.stats.fired = M.stats.fired + 1; return true end
      end
    end
  end
  return false
end

-- the method-1 rows of a crossed plane, in the table's order (FieldEvents.afterMove's actions for them)
function M.run(ev, plane, links)
  for _, k in ipairs(links) do
    if k.t == plane and k.m == 1 then
      if k.k == "warp" and k.to then ev:startWarp(k); return true end
      if k.k == "map" then ev.armed = false; ev:openMap(); return true end
      if k.k == "warp" then ev.armed = false; ev:say({ "This way leads to a room not matched yet." }); return true end
      if k.k == "lift" then
        ev.armed = false
        if k.to then ev:startWarp(k); return true end
        ev:say({ "This lift goes to a room not matched yet." })
        return true
      end
      if k.k == "script" and ev.f.scripts and ev.f.scripts:runFunction(k.fn, "walk", k.p) then ev.armed = false; return true end
    end
  end
  return false
end

return M
