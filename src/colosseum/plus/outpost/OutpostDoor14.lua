-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 14 (COLOSSEUM_PLUS.md 43.49, tag "-- build14"): WARP DOORS, OPEN DOORS AND THE ROOMS INSIDE.
--   * OPEN DOOR (round 4's leaf, outpost/OutpostDoor): its leaf now COLLIDES where it stands (an oriented box that follows the
--     swing: M.leafBoxes + the OutpostWalk.push wrap), so a shut door blocks and an open one is walked past, never through.
--   * WARP DOOR (OutpostData14: the m_door_w piece and the house kits' front doors): walking into it STOPS Wes, plays the door
--     sound, fades to black, and he stands just inside the door of the room behind it; walking back into the room's shut
--     inner door takes him out to the spot in front of the door he came in by. Fades 0.3 s each way; Wes is held meanwhile.
--   * THE ROOM stands in the base's POCKET (high above the plot, OutpostData14.POCKET): its floor + walls (models outbuild14
--     lib_i14_<room>_*) are drawn only while someone is inside, inside an inward black box (the game's interiors float in
--     black); the walls between the camera and Wes are lowered (the game's cut-wall rule) and the camera comes in close.
--     Its collision is the base's own walk index (OutpostWalk.index is wrapped to add each room's floor + wall / furnishing
--     boxes), so it works the same in a VISITED base (outpost/OutpostVisitSolid1 indexes it through the same function).
--   * FURNITURE: placing a piece while inside puts it on the room's floor (dy = the pocket height: OutpostPlace's "-- build14"
--     lines); picking up while inside picks only the room's pieces; outside, the pocket pieces are never picked or drawn.
--     They are ordinary base pieces: saved with the base, and sent to visitors with it (OB2 carries dy).

local D = require("src.colosseum.plus.outpost.OutpostData")
local D14 = require("src.colosseum.plus.outpost.OutpostData14")

local M = {}
M.ON = true
M.FADE = 0.3
M.CAM = { pitch = 0.82, dist = 190, maxDist = 260 }
M.VOID = 420              -- the black box's half-size round a room
M.inside = nil            -- { room, base, datum, floorY, back = { x, y, z, facing } (world), actors, walls, own }
M.fade = nil              -- { t, phase = "out" | "in", mid = fn }
M.stats = { enters = 0, exits = 0, leafPushes = 0, pocketHidden = 0, shells = 0, placedInside = 0 }
local abs, sin, cos, rad, deg, sqrt, max, min = math.abs, math.sin, math.cos, math.rad, math.deg, math.sqrt, math.max, math.min
local atan2 = math.atan2 or math.atan

local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function Wk() return require("src.colosseum.plus.outpost.OutpostWalk") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

function M.isPocket(dy) return type(dy) == "number" and dy >= D14.POCKET - 50 end

-- ---- the walk index: each room's floor and walls join the base it belongs to ----------------------------------------------
function M.shellsOf(base)
  local out = {}
  for _, p in ipairs(base and base.pieces or {}) do
    local room = (not p.i14) and D14.roomOf(p, base)
    if room then for _, q in ipairs(D14.shellPieces(room)) do out[#out + 1] = q end end
  end
  return out
end

M.leafBoxes = {}
function M.installIndex()
  local W = Wk()
  if W._b14 then return end
  W._b14 = true
  local oIndex, oPush = W.index, W.push
  -- obase2: a grown room may reach past the plot (+40 u: the collision wraps' gate) - tier III is ~235 u deep behind its door,
  -- so Wes fell through its back half (own and visited bases alike). While he is INSIDE a room, its box (+ the walls) counts
  -- as that base's plot (only then: out on the land nothing changes).
  local oIn = W.inPlot
  W.inPlot = function(base, x, z, pad)
    if oIn(base, x, z, pad) then return true end
    local I = M.inside
    return (I and I.base == base and I.room and D14.inRoom(I.room, x, z, nil, -(D14.T + (pad or 0)))) or false
  end
  W.index = function(base)
    local extra = M.shellsOf(base)
    if #extra == 0 then return oIndex(base) end
    local pieces = {}
    for i, p in ipairs(base.pieces or {}) do pieces[i] = p end
    for _, q in ipairs(extra) do pieces[#pieces + 1] = q end
    M.stats.shells = #extra
    return oIndex(setmetatable({ pieces = pieces }, { __index = base }))
  end
  -- the OPEN DOOR's leaf collides where it stands (own base: the leaves Outpost spawned)
  W.push = function(idx, x, y, z, r, h)
    x, z = oPush(idx, x, y, z, r, h)
    local c = W.cur
    local boxes = (c and c.idx == idx and #M.leafBoxes > 0) and M.leafBoxes or nil
    if not boxes then for _, v in ipairs(M.vrecs) do if v.idx == idx and v.boxes and #v.boxes > 0 then boxes = v.boxes; break end end end -- obase2: a VISITED base's open-door leaves collide too (OutpostVisitSolid1 pushes through its own index)
    if not boxes then return x, z end
    r = r or 4
    for _, b in ipairs(boxes) do -- obase2
      if b.y1 > y + 2 and b.y0 < y + (h or 17) then
        local dx, dz = x - b.x, z - b.z
        local u, v = dx * b.c - dz * b.s, dx * b.s + dz * b.c
        local cu, cv = max(-b.hx, min(b.hx, u)), max(-b.hz, min(b.hz, v))
        local du, dv = u - cu, v - cv
        local d2 = du * du + dv * dv
        if d2 < r * r and d2 > 1e-8 then
          local d = sqrt(d2)
          u, v = cu + du / d * r, cv + dv / d * r
          x, z = b.x + u * b.c + v * b.s, b.z - u * b.s + v * b.c
          M.stats.leafPushes = M.stats.leafPushes + 1
        end
      end
    end
    return x, z
  end
end

-- the leaf's box (road-local, datum-relative): the leaf runs +X from the hinge, 11 u long, 1.4 thick, 20 tall (OutpostDoor's
-- matrix: the piece's turn, the hinge, the swing about Y)
function M.leafBox(p, hinge, angDeg, seatY)
  local ry = p.ry or ((p.r or 0) * 90)
  local a = rad(ry)
  local c, s = cos(a), sin(a)
  local hx, hz = hinge[1], hinge[3]
  local px, pz = p.x + c * hx + s * hz, p.z - s * hx + c * hz
  local b = rad(ry + (angDeg or 0))
  local cb, sb = cos(b), sin(b)
  return { x = px + cb * 5.5, z = pz - sb * 5.5, c = cb, s = sb, hx = 5.5, hz = 0.7, y0 = seatY, y1 = seatY + 20 }
end

function M.boxesOf(pieces) -- obase2: (was the body of updateLeaves) own recs or a visited base's leaf recs -> leaf boxes
  local out = {}
  local OD = require("src.colosseum.plus.outpost.OutpostDoor")
  for _, rec in pairs(pieces or {}) do
    if rec.leaf and rec.door and rec.p and rec.bd then
      local seat = rec.p.dy or (Wk().seat[rec.p.n] or 0)
      out[#out + 1] = M.leafBox(rec.p, rec.bd.hinge or D.DOOR.hinge, OD.angle(rec.door.k, rec.door.side), seat)
    end
  end
  return out
end
function M.updateLeaves(pieces) M.leafBoxes = M.boxesOf(pieces) end -- obase2

-- ---- pocket pieces: drawn only inside their room --------------------------------------------------------------------------
function M.showAt(st, wx, wy, wz)
  local I = M.inside
  if not (I and st and st.frame) then return false end
  local lx, lz = st.frame:toLocal(wx, wz)
  return D14.inRoom(I.room, lx, lz, (wy or 0) - I.datum, -6)
end

local function hideUnlessInside(st, a)
  if not a or a._b14 then return end
  a._b14 = true
  local d0 = a.draw
  rawset(a, "draw", function(self, ...)
    if not M.showAt(st, self.x, self.y, self.z) then M.stats.pocketHidden = M.stats.pocketHidden + 1; return 0 end
    return d0(self, ...)
  end)
end

-- Outpost.spawnPiece's "-- build14" line: a pocket piece (furniture in a room) draws only inside its room, never batches
function M.spawned(st, f, base, rec)
  M.installIndex()
  if not (rec and rec.p and M.isPocket(rec.p.dy)) then return end
  rec.pocket14 = true
  if rec.p.b == D14.SIZE_ID then rec.size14 = true; if rec.actor then rawset(rec.actor, "draw", function() return 0 end); rec.actor._b14 = true end; return end -- (the size marker: never drawn)
  hideUnlessInside(st, rec.actor)
  hideUnlessInside(st, rec.leaf)
end

-- OutpostVisit.M.build's "-- build14" line: a visited base's pocket pieces likewise
M.vrecs = {}
M.VISIT_LEAVES = true -- obase2: a visited base's OPEN / WARP door leaves are built, swing for the walkers near them and collide
-- obase2: drop entries of bases that are gone (OutpostVisit.build clears and rebuilds every base: a fresh g each time)
function M.pruneVisits(st)
  local VS = package.loaded["src.colosseum.plus.outpost.OutpostVisitSolid1"]
  local V = package.loaded["src.colosseum.plus.outpost.OutpostVisit"]
  for i = #M.vrecs, 1, -1 do
    local v, keep = M.vrecs[i], false
    if v.st == st then
      if v.idx then for _, e in ipairs(VS and VS.st == st and VS.list or {}) do if e.idx == v.idx then keep = true; break end end
      else for _, g in ipairs(V and V.ghosts or {}) do if g == v.g then keep = true; break end end end
    end
    if not keep then table.remove(M.vrecs, i) end
  end
end
local function visitLeaf(st, f, g, v, r, bid) -- obase2: OutpostDoor.attach on a pseudo rec (the visited piece's actor as the frame)
  local bd = D.BUILD[bid]
  if not (bd and bd.leaf and r.a and r.p) then return end
  local rec = { actor = r.a, bd = bd, p = { b = bid, x = r.p.x, z = r.p.z, r = r.p.r, ry = r.p.ry, dy = (r.a.y or g.y) - g.y } }
  require("src.colosseum.plus.outpost.OutpostDoor").attach(st, f, rec)
  if rec.leaf then g.actors[#g.actors + 1] = rec.leaf; v.leaves[#v.leaves + 1] = rec end -- (in g.actors: OutpostVisit.clear drops it with the base)
end
-- obase2 (M.tick, which has the field): build the leaves of a visited base once, then swing them and keep their boxes
function M.visitLeaves(f, dt, st)
  if not M.VISIT_LEAVES then return end
  local OD = require("src.colosseum.plus.outpost.OutpostDoor")
  for _, v in ipairs(M.vrecs) do
    if v.st == st and v.g and v.g.solid then
      if not v.leafDone then
        v.leafDone = true
        for _, r in ipairs(v.recs or {}) do
          local bid = r.b or (r.p and r.p.b)
          if r.a and v.g.y and not M.isPocket((r.a.y or 0) - v.g.y) then pcall(visitLeaf, st, f, v.g, v, r, bid) end
        end
        M.stats.visitLeaves = (M.stats.visitLeaves or 0) + #v.leaves
      end
      if #v.leaves > 0 then
        OD.tick(f, dt, v.leaves, false)
        v.boxes = M.boxesOf(v.leaves)
      end
    end
  end
end
function M.visited(st, g, recs)
  M.installIndex()
  for i = #M.vrecs, 1, -1 do if M.vrecs[i].g == g or M.vrecs[i].st ~= st then table.remove(M.vrecs, i) end end
  pcall(M.pruneVisits, st) -- obase2
  local v = { st = st, g = g, recs = recs, leaves = {} } -- (OutpostIndoor14: a visited base's built house cuts away too)
  do local VS = package.loaded["src.colosseum.plus.outpost.OutpostVisitSolid1"]; local e = VS and VS.st == st and VS.list[#VS.list]; if e and g and e.base.x == g.cx and e.base.z == g.cz then v.idx = e.idx end end -- obase2: its walk index (leaf collision)
  M.vrecs[#M.vrecs + 1] = v
  for _, r in ipairs(recs or {}) do
    local bid = r.b or (r.p and r.p.b) -- obase2: the visited rec's piece carries no build id (it rides beside as r.b)
    if r.a and g and g.y and M.isPocket((r.a.y or 0) - g.y) then
      if bid == D14.SIZE_ID then rawset(r.a, "draw", function() return 0 end); r.a._b14 = true else hideUnlessInside(st, r.a) end
    end
  end -- (obase2: the leaves are built by M.visitLeaves from M.tick)
end

-- OutpostPlace's pick filter: inside, only the room's pieces; outside, never a pocket piece
function M.pickable(rec)
  if rec.size14 then return false end
  if M.inside and not M.inside.own then return false end -- obase2: nothing of yours to pick inside a visited room
  if M.inside then return (rec.pocket14 and M.showAt(OP().st, rec.x or 0, rec.y or 0, rec.z or 0)) or false end
  return not rec.pocket14
end

-- OutpostPlace.update's "-- build14" line: inside a room the ghost stands on its floor; only furniture-sized things, inside
function M.placeHook(P, st, bd)
  local I = M.inside
  if not (I and P and bd and P.mode ~= "pick") then return end
  P.wy = I.floorY
  P.plot = nil
  if not I.own then P.ok, P.why = false, "indoors"; return end -- obase2: a visited room is read-only (your piece would land in your own base's pocket)
  if bd.id == "claim" or D14.HOUSES[bd.id] or bd.house or D14.isWarp(bd.id) or bd.i14 or bd.layer == "roof" then P.ok, P.why = false, "indoors"; return end
  local S = require("src.colosseum.plus.outpost.OutpostState")
  local fp = S.footprint(bd, P.lx, P.lz, P.r)
  local ok = true
  for _, c in ipairs({ { fp[1], fp[2] }, { fp[3], fp[2] }, { fp[1], fp[4] }, { fp[3], fp[4] } }) do
    if not D14.inRoom(I.room, c[1], c[2], nil, 0.5) then ok = false end
  end
  local o = OP().state()
  if ok and o and (o.kits[bd.id] or 0) < 1 then P.ok, P.why = false, "kit"; return end
  P.ok, P.why = ok, (not ok) and "room" or nil
end
function M.placeOpts()
  if not M.inside then return nil end
  M.stats.placedInside = M.stats.placedInside + 1
  return { dy = M.inside.room.dy }
end

-- ---- the doors on this road (own base + visited bases) -> { p, bd, room, base, datum, own } ---------------------------------
function M.doors(st)
  local list = {}
  local function scan(base, datum, own)
    for _, p in ipairs(base and base.pieces or {}) do
      local room = (not p.i14) and D14.roomOf(p, base)
      if room and not M.isPocket(p.dy) then list[#list + 1] = { p = p, bd = D.BUILD[p.b], room = room, base = base, datum = datum, own = own } end
    end
  end
  local c = Wk().cur
  if c and c.st == st then scan(c.base, c.datum, true) end
  local VS = package.loaded["src.colosseum.plus.outpost.OutpostVisitSolid1"]
  if VS and VS.st == st then for _, e in ipairs(VS.list) do scan(e.base, e.datum, false) end end
  return list
end

local function seatOf(d)
  if d.p.dy then return d.p.dy end
  if d.own and d.p.n then return Wk().seat[d.p.n] or 0 end
  return 0
end

-- pure: is Wes (road-local x, z; facing deg road-local) in a door's way in? px / pz = his last spot (the WARP DOOR's crossing)
function M.entering(d, x, z, faceDeg, px, pz)
  local tr = D14.trigger(d.p, d.bd)
  if not tr then return false end
  local ry = d.p.ry or ((d.p.r or 0) * 90)
  local a = rad(ry)
  local c, s = cos(a), sin(a)
  local function loc(X, Z) local dx, dz = X - d.p.x, Z - d.p.z; return dx * c - dz * s, dx * s + dz * c end
  local u, v = loc(x, z)
  if u < tr.x0 or u > tr.x1 then return false end
  if tr.cross then
    if not px then return false end
    local _, v0 = loc(px, pz)
    return (v0 > 0.05 and v <= 0) or (v0 < -0.05 and v >= 0)
  end
  if v < tr.z0 or v > tr.z1 then return false end
  local fl = rad((faceDeg or 0) - ry)              -- his facing in the piece's frame: into the door = toward -Z
  return cos(fl) < -0.5
end

-- ---- entering / leaving ------------------------------------------------------------------------------------------------------
local function worldDirOf(st, room)
  local x0, z0 = st.frame:toWorld(D14.toRoad(room, 0, 0))
  local x1, z1 = st.frame:toWorld(D14.toRoad(room, 0, 1))
  return x1 - x0, z1 - z0
end

local function placeModel(st, f, ref, W)
  local RD = require("src.colosseum.plus.road.RoadDecor")
  local s = OP().session()
  local content = s and s.watcher and s.watcher.content
  local lx, lz = st.frame:toLocal(W[4], W[12])
  local a = RD.place(st, f, content, ref, lx, lz, 0, 1, false)
  if not a then return nil end
  a.noMerge, a.outpost, a.lodKeep, a.drawFar = true, true, true, 2000
  pcall(OP().tagKinds, f, a.m)
  a.x, a.y, a.z = W[4], W[8], W[12]
  a._W = W
  a.world = function(self) return (self and self._W) or W end
  return a
end

local function dropAll(st, list)
  for _, a in ipairs(list or {}) do
    for i = #(st.decor or {}), 1, -1 do if st.decor[i] == a then table.remove(st.decor, i) end end
  end
end

function M.buildRoom(st, f, I)
  local S = require("src.colosseum.plus.outpost.OutpostState")
  local room, R = I.room, D14.ROOMS[I.room.kind]
  local dir = deg(st.frame.dir or 0)
  local acts, walls = {}, {}
  local ox, oz = st.frame:toWorld(D14.toRoad(room, 0, 0))
  local function put(ref, u, v, turn, y, nrm, sx, sz)
    local lx, lz = D14.toRoad(room, u, v)
    local wx, wz = st.frame:toWorld(lx, lz)
    local W = S.matrix({ ry = (room.ry or 0) + turn, sx = sx, sz = sz }, wx, y, wz, dir)
    local a = placeModel(st, f, ref, W)
    if a then
      acts[#acts + 1] = a
      M.lift(a.m)
      if nrm then
        local nx, nz = st.frame:toWorld(D14.toRoad(room, nrm[1], nrm[2]))
        walls[#walls + 1] = { a = a, W = W, nx = nx - ox, nz = nz - oz, k = 1 }
      end
    end
  end
  local fy, k, T, STEP = I.floorY, room.kind, D14.T, D14.STEP
  local gw, gd = room.gw or 0, room.gd or 0
  local W0, D0 = R.W, R.D
  local W2, v0, v1 = room.W2 or W0, room.v0 or -D0 / 2, room.v1 or D0 / 2
  local pre = "outbuild14." .. k
  -- floor: the furnished floor where it always stood + 32 u tiles round it (side bays the whole depth, the back bay)
  put(pre .. "_floor", 0, 0, 0, fy)
  if gw > 0 then
    local nrow = math.ceil((v1 - v0) / STEP)
    local szr = (v1 - v0) / (nrow * STEP)
    for _, sd in ipairs({ -1, 1 }) do for i = 1, gw do for j = 1, nrow do
      put(pre .. "_tile", sd * (W0 / 2 + STEP * (i - 0.5)), v1 - (j - 0.5) * STEP * szr, 0, fy, nil, 1, szr)
    end end end
  end
  if gd > 0 then
    local ncol = math.ceil(W0 / STEP)
    local sxc = W0 / (ncol * STEP)
    for i = 1, ncol do for j = 1, gd do
      put(pre .. "_tile", -W0 / 2 + (i - 0.5) * STEP * sxc, -D0 / 2 - (j - 0.5) * STEP, 0, fy, nil, sxc, 1)
    end end
  end
  -- walls: the front (with the door) and the back keep their kit walls in the middle, 32 u bays to the sides (the outermost
  -- bay a wall's thickness longer: the corner); the side walls stand out at the new width, their kit wall at the front
  local function bays(v, turn, nrm)
    for _, sd in ipairs({ -1, 1 }) do for i = 1, gw do
      local last = i == gw
      put(pre .. "_seg", sd * (W0 / 2 + STEP * (i - 0.5) + (last and T / 2 or 0)), v, turn, fy, nrm, last and (STEP + T) / STEP or 1, 1)
    end end
  end
  put(pre .. "_back", 0, v0 - T / 2, 0, fy, { 0, -1 }); bays(v0 - T / 2, 0, { 0, -1 })
  put(pre .. "_front", 0, v1 + T / 2, 180, fy, { 0, 1 }); bays(v1 + T / 2, 180, { 0, 1 })
  for _, sd in ipairs({ -1, 1 }) do
    local u, turn = sd * (W2 / 2 + T / 2), sd < 0 and 90 or 270
    put(pre .. "_side", u, 0, turn, fy, { sd, 0 })
    for j = 1, gd do put(pre .. "_seg", u, -D0 / 2 - (j - 0.5) * STEP, turn, fy, { sd, 0 }) end
  end
  -- the void: an inward black box round the room (the land, the sky and the plot far below are never seen from inside)
  local V = { M.VOID, 0, 0, ox, 0, M.VOID, 0, fy + 60, 0, 0, M.VOID, oz, 0, 0, 0, 1 }
  local va = placeModel(st, f, "outbuild14.void", V)
  if va then acts[#acts + 1] = va; I.void = va end
  I.actors, I.walls = acts, walls
  M.stats.roomActors = #acts
end

-- ---- RESIZE + TIER UPGRADE (the owner, inside his own room) ------------------------------------------------------------------
-- the room's door piece in the own base (the one whose room this is) | nil
local function doorPiece(I)
  local d = I and I.door
  return d and d.p
end
-- resize the room Wes stands in to (gw, gd): the marker moves (or is placed), placed pieces outside the new walls are moved in,
-- the room is rebuilt round him -> ok, why
function M.resize(f, st, gw, gd)
  local I = M.inside
  if not (I and I.own and st) then return false, "own" end
  local o = OP().state()
  local base = I.base
  local p = doorPiece(I)
  local room = D14.roomOf(p, base)
  if not room then return false, "room" end
  if room.gw == gw and room.gd == gd then return false, "same" end
  local ok, why = D14.canGrow(base, room, gw, gd)
  if not ok then return false, why end
  local new = D14.grow({ kind = room.kind, cx = room.cx, cz = room.cz, ry = room.ry, dy = room.dy, maxW = room.maxW, maxD = room.maxD }, gw, gd)
  -- the room's pieces outside the new walls step in (shrinking); none are lost
  local moved = 0
  for _, q in ipairs(base.pieces) do
    if q.b ~= D14.SIZE_ID and q.dy and math.abs(q.dy - room.dy) < 60 and D14.inRoom(room, q.x, q.z, nil, -2) and not D14.inRoom(new, q.x, q.z, nil, 6) then
      local u, v = D14.toRoom(new, q.x, q.z)
      u = math.max(-new.W2 / 2 + 8, math.min(new.W2 / 2 - 8, u))
      v = math.max(new.v0 + 8, math.min(new.v1 - 8, v))
      pcall(OP().removePiece, st, q.n)
      q.x, q.z = D14.toRoad(new, u, v)
      pcall(OP().spawnPiece, st, f, base, q)
      moved = moved + 1
    end
  end
  local mk = D14.marker(base, room)
  local S = require("src.colosseum.plus.outpost.OutpostState")
  if gw == 0 and gd == 0 then
    if mk then pcall(OP().removePiece, st, mk.n); for i = #base.pieces, 1, -1 do if base.pieces[i] == mk then table.remove(base.pieces, i) end end end
  elseif mk then
    mk.x, mk.z = room.cx + gw, room.cz + gd
  else
    local q = S.place(o, base, D.BUILD[D14.SIZE_ID], room.cx + gw, room.cz + gd, 0, { free = true, dy = room.dy })
    if q then q.x, q.z = room.cx + gw, room.cz + gd; pcall(OP().spawnPiece, st, f, base, q) end
  end
  local s = OP().session(); if s and s.store then s.store.dirty = true end
  -- the room round him again (he keeps his spot unless the walls came in past him; the front never moves)
  local mine = D14.roomOf(p, base)
  do
    local pl = f.player
    local lx, lz = st.frame:toLocal(pl.x, pl.z)
    if not D14.inRoom(mine, lx, lz, nil, 6) then
      local u, v = D14.toRoom(mine, lx, lz)
      u = math.max(-mine.W2 / 2 + 8, math.min(mine.W2 / 2 - 8, u))
      v = math.max(mine.v0 + 8, math.min(mine.v1 - 8, v))
      local wx, wz = st.frame:toWorld(D14.toRoad(mine, u, v))
      M._moveWes(f, wx, I.floorY + 0.2, wz)
    end
  end
  dropAll(st, I.actors)
  I.room = mine
  I.door.room = mine
  M.buildRoom(st, f, I)
  pcall(Wk().dirty)
  M.stats.resizes = (M.stats.resizes or 0) + 1
  return true, moved
end
-- swap the door for the next WARP DOOR tier (same spot: the room, its size and its pieces stay) -> ok, why, newId
function M.upgrade(f, st)
  local I = M.inside
  if not (I and I.own) then return false, "own" end
  local p = doorPiece(I)
  local t = p and D14.TIERS[p.b]
  if not t then return false, "house" end
  local nextId = D14.TIER_ORDER[t.tier + 1]
  if not nextId then return false, "top" end
  local o = OP().state()
  local S = require("src.colosseum.plus.outpost.OutpostState")
  if o and not D14.open(o, nextId) then return false, "level" end
  local bd = D.BUILD[nextId]
  for m, n in pairs(bd.cost or {}) do if (o.bag[m] or 0) < n then return false, "cost" end end
  for m, n in pairs(bd.cost or {}) do S.add(o, m, -n) end
  pcall(OP().removePiece, st, p.n)
  p.b = nextId
  pcall(OP().spawnPiece, st, f, I.base, p)
  local s = OP().session(); if s and s.store then s.store.dirty = true end
  local mine = D14.roomOf(p, I.base)
  I.room, I.door.room, I.door.bd = mine, mine, bd
  M.stats.upgrades = (M.stats.upgrades or 0) + 1
  return true, nil, nextId
end

-- the walls between the camera and Wes go low (eased), the others stand
function M.cutWalls(f, dt)
  local I = M.inside
  if not (I and I.walls) then return end
  local cy = f.camYaw or 0
  local cx, cz = sin(cy), cos(cy)
  for _, w in ipairs(I.walls) do
    local l = sqrt(w.nx * w.nx + w.nz * w.nz)
    local dot = l > 0 and (w.nx * cx + w.nz * cz) / l or 0
    local want = dot > 0.3 and 0.16 or 1
    do local FP = package.loaded["src.colosseum.plus.outpost.OutpostFirst16"]; if FP and FP.shown() then want = 1 end end -- build16: first person - every wall stands full height (the eye is inside)
    w.k = w.k + (want - w.k) * min(1, dt * 8)
    local W = w.W
    w.a._W = { W[1], W[2] * w.k, W[3], W[4], W[5], W[6] * w.k, W[7], W[8], W[9], W[10] * w.k, W[11], W[12], 0, 0, 0, 1 }
  end
end

local function holdWes(f, on)
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  if on then if Pl and Pl.lock then pcall(Pl.lock, f) end
  elseif Pl and Pl.unlock and not (Pl.active and Pl.active()) then pcall(Pl.unlock) end
end

local function moveWes(f, x, y, z, facing)
  local p = f.player
  p.x, p.y, p.z = x, y, z
  if facing then p.facing = facing end
  if p.vx then p.vx, p.vz = 0, 0 end
  local FW = package.loaded["src.colosseum.follow.Follow"]
  if FW and FW.state and FW.state.fo then FW.state.fo.trail = {}; FW.state.fo.x = nil end -- (the follower comes back behind him)
  local WJ = package.loaded["src.colosseum.plus.jump.WesJump"]
  if WJ then WJ.lastY, WJ.fall = nil, nil end -- (a 2600 u step down a few u sideways is a door, not a fall: no fall animation)
end
M._moveWes = moveWes

-- roomlit1 (user 2026-12-31: "yes make them a bit brighter"): the rooms were lit by the road's clock (dim by day, dark at night); inside, the
-- lamps and the hearth light them: warm and even, day and night. The clock's sky and phase stay for whoever asks.
M.ROOM_LIGHT = {
  default = { amb = { 1.08, 0.97, 0.80 }, dir = { 0.25, 0.80, 0.55, 0.80, 0.68, 0.48 } },
  greenhouse = { amb = { 1.00, 1.05, 0.94 }, dir = { 0.20, 0.88, 0.44, 0.78, 0.80, 0.64 } },
  garage = { amb = { 1.05, 1.02, 0.95 }, dir = { 0.25, 0.82, 0.52, 0.76, 0.73, 0.64 } },
}
function M.roomLight(light, room)
  if type(light) ~= "table" then return light end
  local r = M.ROOM_LIGHT[room and room.kind or ""] or M.ROOM_LIGHT.default
  local o = {}
  for k, v in pairs(light) do o[k] = v end
  local d = r.dir
  o.lights = { amb = { r.amb[1], r.amb[2], r.amb[3] }, inf = { { d[1], d[2], d[3], d[4], d[5], d[6] } } }
  o.fog = { 4000, 9000, 0, 0, 0 }
  return o
end

-- roomlit1: the light alone is at its limit (the rooms' wood is dark in itself): the room kits' own colour factor is raised, once per model
-- (these models stand nowhere but in the rooms)
M.LIFT = 1.5
function M.lift(m)
  if not (m and m.mesh and m.mesh.parts) or m._lift14 then return end
  m._lift14 = true
  for _, p in ipairs(m.mesh.parts) do
    local d = p.diffuse
    if type(d) == "table" and d[1] then p.diffuse = { d[1] * M.LIFT, (d[2] or 1) * M.LIFT, (d[3] or 1) * M.LIFT, d[4] or 1 } end
  end
end

-- infollow1 (seen 2026-12-31): "behind Wes" at the door of a room is outside its front wall: the POKeMON behind him starts BESIDE him,
-- on free floor inside; it walks behind him again from there
function M.seatFollower(f, st, room, u, v, y, facing, ix, iz)
  local FW = package.loaded["src.colosseum.follow.Follow"]
  local fo = FW and FW.state and FW.state.fo
  if not (fo and FW.freeSpot) then return false end
  local half = (room.W2 or (D14.ROOMS[room.kind] and D14.ROOMS[room.kind].W) or 40) * 0.5
  for _, side in ipairs({ 1, -1 }) do
    local x, z = st.frame:toWorld(D14.toRoad(room, u + side * math.min(14, half * 0.5), v))
    local px, pz, py, how = FW.freeSpot(f, x, z, y, FW.radiusOf(fo.body), 10, ix, iz)
    if how == "spot" or side == -1 then fo.x, fo.z, fo.y, fo.facing, fo.trail = px, pz, py or y, facing, {}; return true, how end
  end
end

function M.enter(f, st, d)
  local room = d.room
  local floorY = d.datum + room.dy
  local I = { room = room, base = d.base, datum = d.datum, floorY = floorY, own = d.own, door = d, st = st }
  local ox, oz = D14.outSpot(d.p, d.bd)
  local ry = d.p.ry or ((d.p.r or 0) * 90)
  local a = rad(ry)
  local lx, lz = d.p.x + cos(a) * ox + sin(a) * oz, d.p.z - sin(a) * ox + cos(a) * oz
  local bx, bz = st.frame:toWorld(lx, lz)
  local by = st.coll and st.coll.sample and st.coll:sample(bx, bz)
  I.back = { x = bx, y = (by or f.player.y) + 0.5, z = bz, facing = st.frame:facingToWorld(ry) }
  M.inside = I
  M.buildRoom(st, f, I)
  local u, v = D14.inSpot(room.kind)
  local ix, iz = st.frame:toWorld(D14.toRoad(room, u, v))
  local dx, dz = worldDirOf(st, room)
  moveWes(f, ix, floorY + 0.2, iz, deg(atan2(-dx, -dz)))
  M.seatFollower(f, st, room, u, v, floorY + 0.2, deg(atan2(-dx, -dz)), ix, iz)
  M.prev = nil
  I.cam = { pitch = f.camPitch, dist = f.camDist, yaw = f.camYaw }
  f.camYaw = atan2(dx, dz)
  f.camPitch, f.camDist = M.CAM.pitch, M.CAM.dist + 0.5 * math.max((room.W2 or 0) - D14.ROOMS[room.kind].W, (room.D2 or 0) - D14.ROOMS[room.kind].D, 0)
  pcall(Wk().dirty)
  M.stats.enters = M.stats.enters + 1
end

function M.leave(f, st)
  local I = M.inside
  if not I then return end
  dropAll(st, I.actors)
  M.inside = nil
  local b = I.back
  local fy = st.coll and st.coll.floorAt and st.coll:floorAt(b.x, b.z, b.y + 40, 80) -- (the land / a deck in front of the door)
  if fy and fy < I.floorY - 200 then b.y = fy end
  moveWes(f, b.x, b.y, b.z, b.facing)
  M.prev, M.cool = nil, 0.6 -- (no crossing measured from the room's spot; a moment before any door takes him again)
  M.dbg = ("leave back %.1f,%.1f,%.1f -> player y %.1f"):format(b.x, b.y, b.z, f.player.y)
  if I.cam then f.camPitch, f.camDist = I.cam.pitch, I.cam.dist; f.camYaw = rad(b.facing) + math.pi end
  M.stats.exits = M.stats.exits + 1
end

function M.transit(f, mid)
  M.fade = { t = 0, phase = "out", mid = mid }
  holdWes(f, true)
  sound(f, 0x44)
end

-- obase2: a VISITOR inside an owner's room - the owner's base arrives again (a resize, a door upgrade, furniture moved): the
-- room is found again in the new copy of the base (the same door spot) and rebuilt round him when its shape changed; the door
-- gone (the owner took it away / left) for LOST s -> out to the spot in front of it
M.LOST = 2
function M.refreshVisit(f, st, dt)
  local I = M.inside
  if not (I and not I.own and I.door and I.door.p) then return end
  local VS = package.loaded["src.colosseum.plus.outpost.OutpostVisitSolid1"]
  local d0 = I.door.p
  local found
  for _, e in ipairs(VS and VS.st == st and VS.list or {}) do
    for _, p in ipairs(e.base.pieces or {}) do
      if not p.i14 and not M.isPocket(p.dy) and abs(p.x - d0.x) < 0.6 and abs(p.z - d0.z) < 0.6
        and (p.b == d0.b or (D14.isWarp(p.b) and D14.isWarp(d0.b))) then
        local room = D14.roomOf(p, e.base)
        if room then found = { p = p, bd = D.BUILD[p.b], room = room, base = e.base, datum = e.datum, own = false } end
      end
    end
  end
  if not found then
    I.lost = (I.lost or 0) + (dt or 0)
    if I.lost > M.LOST and not M.fade then M.stats.lostRooms = (M.stats.lostRooms or 0) + 1; M.transit(f, function() M.leave(f, st) end) end
    return
  end
  I.lost = nil
  if found.base == I.base then return end
  local r0, r1 = I.room, found.room
  I.base, I.door, I.datum = found.base, found, found.datum
  local fy = found.datum + r1.dy
  if r1.gw == r0.gw and r1.gd == r0.gd and r1.kind == r0.kind and abs(fy - I.floorY) < 0.5 then I.room = r1; return end
  dropAll(st, I.actors)
  I.room, I.floorY = r1, fy
  local pl = f.player
  local lx, lz = st.frame:toLocal(pl.x, pl.z)
  if not D14.inRoom(r1, lx, lz, nil, 6) then -- (the owner shrank it past him: in from the walls, as for the owner)
    local u, v = D14.toRoom(r1, lx, lz)
    u = max(-r1.W2 / 2 + 8, min(r1.W2 / 2 - 8, u))
    v = max(r1.v0 + 8, min(r1.v1 - 8, v))
    local wx, wz = st.frame:toWorld(D14.toRoad(r1, u, v))
    moveWes(f, wx, fy + 0.2, wz)
  end
  M.buildRoom(st, f, I)
  pcall(Wk().dirty)
  M.stats.visitResyncs = (M.stats.visitResyncs or 0) + 1
end

-- ---- per frame (Outpost.tick's "-- build14" line, after the doors swing) ---------------------------------------------------
M.prev = nil
function M.tick(f, dt, st)
  pcall(function() require("src.colosseum.plus.outpost.OutpostIndoor14").tick(f, dt, st) end)
  do local okF, eF = pcall(function() require("src.colosseum.plus.outpost.OutpostFirst16").tick(f, dt, st) end); if not okF then M.lastError = "first16 " .. tostring(eF) end end -- build16: the camera kept inside built houses + FIRST PERSON when zoomed all the way in (outpost/OutpostFirst16)
  if not M.ON or not (f and f.player and st and st.frame) then return end
  M.installIndex()
  local c = Wk().cur
  if c and c.st == st then pcall(M.updateLeaves, OP().pieces) else M.leafBoxes = {} end
  M.f = f -- obase2
  do local okV, eV = pcall(M.visitLeaves, f, dt, st); if not okV then M.lastError = "visit leaves " .. tostring(eV) end end -- obase2: visited bases' door leaves
  local F = M.fade
  if F then
    F.t = F.t + dt
    if F.phase == "out" and F.t >= M.FADE then
      local ok, e = pcall(F.mid); if not ok then M.lastError = tostring(e) end
      F.phase, F.t = "in", 0
    elseif F.phase == "in" and F.t >= M.FADE then
      M.fade = nil; holdWes(f, false)
    end
    return
  end
  if M.inside and M.inside.st ~= st then dropAll(M.inside.st, M.inside.actors); M.inside = nil end
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  local Ed = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
  local busy = (Pl and Pl.active()) or (Ed and Ed.active()) or M.panel
  if M.panel and not M.inside then M.closePanel(f) end
  local p = f.player
  local lx, lz = st.frame:toLocal(p.x, p.z)
  local face = (p.facing or 0) - deg(st.frame.dir or 0)
  local pv = M.prev
  M.prev = { lx, lz }
  if M.inside then
    local I = M.inside
    if not I.own then local okR, eR = pcall(M.refreshVisit, f, st, dt); if not okR then M.lastError = "visit room " .. tostring(eR) end; if M.fade or not M.inside then return end; I = M.inside end -- obase2: the owner's changes reach the visitor inside
    pcall(M.cutWalls, f, dt)
    local grow = math.max((I.room.W2 or 0) - D14.ROOMS[I.room.kind].W, (I.room.D2 or 0) - D14.ROOMS[I.room.kind].D, 0)
    if f.camDist and f.camDist > M.CAM.maxDist + grow * 0.6 then f.camDist = M.CAM.maxDist + grow * 0.6 end
    if abs(p.y - I.floorY) > 120 then dropAll(st, I.actors); M.inside = nil; return end -- (fell out somehow: leave cleanly)
    if not busy then
      local u, v = D14.toRoom(I.room, lx, lz)
      local ex = D14.exitBox(I.room.kind)
      local fl = rad(face - (I.room.ry or 0))
      if u >= ex.u0 and u <= ex.u1 and v >= ex.v0 and v <= ex.v1 and cos(fl) > 0.5 then
        M.transit(f, function() M.leave(f, st) end)
      end
    end
    return
  end
  do local okH, eH = pcall(function() require("src.colosseum.plus.outpost.OutpostDoorHall1").tick(f, dt, st, busy and {} or M.doorList) end); if not okH then M.lastError = "door hall " .. tostring(eH) end end -- cpdoor1: the house kits' front doors really open (outpost/OutpostDoorHall1)
  if busy then return end
  if M.cool and M.cool > 0 then M.cool = M.cool - dt; return end
  M.doorsT = (M.doorsT or 0) - dt
  if M.doorsT <= 0 or not M.doorList then M.doorsT = 0.25; M.doorList = M.doors(st) end
  for _, d in ipairs(M.doorList) do
    if abs(lx - d.p.x) < 40 and abs(lz - d.p.z) < 40 and abs((p.y - d.datum) - seatOf(d)) < 14 then
      if M.entering(d, lx, lz, face, pv and pv[1], pv and pv[2]) then
        do local DH1 = package.loaded["src.colosseum.plus.outpost.OutpostDoorHall1"]; if DH1 and DH1.waits(d) then break end end -- cpdoor1: once the door stands open
        M.transit(f, function() M.enter(f, st, d) end)
        break
      end
    end
  end
end

-- the black fade (Outpost.draw's "-- build14" line, 2D over the field)
-- ---- the ROOM SIZE panel (inside your own room: a chip "ROOM SIZE"; key R / pad Y / tap the chip) ---------------------------
-- rows: WIDTH (left / right), DEPTH (up / down), UPGRADE DOOR (the next tier: X / U / tap), DONE (A / B / ENTER / ESC / tap)
M.WHY = { max = "THIS DOOR'S TIER IS AT ITS MAX SIZE", room = "ANOTHER ROOM IS IN THE WAY", same = "", own = "ONLY THE OWNER CAN RESIZE",
  top = "ALREADY THE TOP TIER", level = "NEEDS A HIGHER BUILDER LEVEL", cost = "NOT ENOUGH MATERIALS", house = "HOUSE ROOMS GROW UP TO THEIR MAX" }
function M.canPanel(f)
  if not (M.inside and M.inside.own and not M.fade) then return false end
  local HB = package.loaded["src.colosseum.plus.ux.HudBlock"] -- (hud2: never under the pause menu / a full-screen menu)
  if f and HB and HB.up and not M.panel then local ok, up = pcall(HB.up, f); if ok and up then return false end end
  return true
end
function M.openPanel(f) if not M.canPanel(f) then return false end; M.panel = { t = 0, msg = nil }; holdWes(f, true); return true end
function M.closePanel(f) if M.panel then M.panel = nil; holdWes(f, false) end end
local function step(f, dw, dd)
  local I = M.inside
  local r = I.room
  local ok, why = M.resize(f, I.st, (r.gw or 0) + dw, (r.gd or 0) + dd)
  if M.panel then
    if ok then M.panel.msg = (type(why) == "number" and why > 0) and ("%d PIECE(S) MOVED IN"):format(why) or nil
    else M.panel.msg = M.WHY[why] or tostring(why) end
  end
  sound(f, ok and 0x44 or 0x3)
  return ok
end
local function upgradeNow(f)
  local ok, why, id = M.upgrade(f, M.inside.st)
  if M.panel then M.panel.msg = ok and ("DOOR UPGRADED: " .. (D14.cardInfo(id) or "")) or M.WHY[why] or tostring(why) end
  sound(f, ok and 0x44 or 0x3)
end
-- input: kind "key" | "pad" | "touch"; returns true when it took it
function M.input(f, kind, a, x, y)
  if not M.panel then
    if not M.canPanel(f) then return false end
    if (kind == "key" and a == "r") or (kind == "pad" and a == "y") then return M.openPanel(f) end
    if kind == "touch" and M.chip and x and x >= M.chip[1] and y >= M.chip[2] and x <= M.chip[1] + M.chip[3] and y <= M.chip[2] + M.chip[4] then return M.openPanel(f) end
    return false
  end
  if not M.inside then M.panel = nil; return false end
  local map = kind == "key" and { left = "w-", a = "w-", right = "w+", d = "w+", up = "d+", w = "d+", down = "d-", s = "d-", u = "up", ["return"] = "done", escape = "done", r = "done" }
    or kind == "pad" and { dpleft = "w-", dpright = "w+", dpup = "d+", dpdown = "d-", x = "up", a = "done", b = "done", y = "done" } or {}
  local act = map[a]
  if kind == "touch" then for _, h in ipairs(M.panel.hits or {}) do if x >= h[1] and y >= h[2] and x <= h[1] + h[3] and y <= h[2] + h[4] then act = h.act end end end
  if act == "w-" then step(f, -1, 0) elseif act == "w+" then step(f, 1, 0) elseif act == "d-" then step(f, 0, -1) elseif act == "d+" then step(f, 0, 1)
  elseif act == "up" then upgradeNow(f) elseif act == "done" then M.closePanel(f) end
  return true
end
function M.drawPanel(f)
  local G = love.graphics
  local Sk = require("src.colosseum.plus.outpost.OutpostSkin")
  local w, h = G.getDimensions()
  local x0, y0, sw, sh = Sk.safe({ view = { x = 0, y = 0, w = w, h = h } }, 8)
  local sc = math.max(0.75, math.min(1.25, sh / 560))
  local I = M.inside
  if not M.panel then
    if not M.canPanel(f) then M.chip = nil; return end
    local cw, chh = 150 * sc, 34 * sc
    M.chip = Sk.button(f, x0 + sw - cw, y0 + sh * 0.38, cw, chh, "ROOM SIZE  [R/Y]", sc * 0.8)
    return
  end
  local P = M.panel
  local r, R = I.room, D14.ROOMS[I.room.kind]
  local p = I.door and I.door.p
  local t = p and D14.TIERS[p.b]
  local pw, ph = math.min(sw, 420 * sc), math.min(sh, 322 * sc)
  local px, py = x0 + (sw - pw) / 2, y0 + (sh - ph) / 2
  Sk.window(f, px, py, pw, ph, P.t)
  Sk.header(f, px + 6, py + 6, pw - 12, 30 * sc, "ROOM SIZE", sc * 0.9)
  local lh = Sk.lineH(f, sc * 0.85)
  local yy = py + 44 * sc
  local tierS = t and ("WARP DOOR " .. t.roman) or "HOUSE"
  Sk.text(f, ("%s  -  %d x %d   (MAX %d x %d)"):format(tierS, r.W2, r.D2, R.W + 2 * D14.STEP * (r.maxW or 0), R.D + D14.STEP * (r.maxD or 0)), px + 14 * sc, yy, { scale = sc * 0.8, w = pw - 28 * sc, fit = true })
  yy = yy + lh + 8 * sc
  local hits = {}
  local bw, bh = (pw - 28 * sc - 12 * sc) / 2, 34 * sc
  local function row(label, minus, plus, v, vmax)
    local sbw = 46 * sc
    local xr = px + pw - 14 * sc
    Sk.text(f, label, px + 14 * sc, yy + (bh - lh) / 2, { scale = sc * 0.85, w = xr - 2 * sbw - 70 * sc - px - 14 * sc, fit = true })
    local b1 = Sk.button(f, xr - 2 * sbw - 70 * sc, yy, sbw, bh, "-", sc, false, v <= 0); b1.act = minus
    Sk.text(f, ("%d / %d"):format(v, vmax), xr - sbw - 70 * sc, yy + (bh - lh) / 2, { scale = sc * 0.85, align = "center", w = 70 * sc })
    local b2 = Sk.button(f, xr - sbw, yy, sbw, bh, "+", sc, false, v >= vmax); b2.act = plus
    hits[#hits + 1] = b1; hits[#hits + 1] = b2
    yy = yy + bh + 8 * sc
  end
  row("WIDTH", "w-", "w+", r.gw or 0, r.maxW or 0)
  row("DEPTH", "d-", "d+", r.gd or 0, r.maxD or 0)
  Sk.text(f, "LEFT / RIGHT = WIDTH   UP / DOWN = DEPTH", px + 14 * sc, yy - 4 * sc, { scale = sc * 0.6, w = pw - 28 * sc, fit = true, color = { 0.75, 0.85, 0.9, 1 } })
  yy = yy + lh * 0.7
  local nextId = t and D14.TIER_ORDER[t.tier + 1]
  local upLabel = nextId and ("UPGRADE DOOR -> " .. D14.TIERS[nextId].roman .. "  [X/U]") or (t and "TOP TIER" or "HOUSE ROOM")
  local cost = ""
  if nextId then for m, n in pairs(D.BUILD[nextId].cost or {}) do cost = cost .. ("%s %d  "):format(OP().matName and OP().matName(m) or m, n) end end
  local bu = Sk.button(f, px + 14 * sc, yy, pw - 28 * sc, bh, upLabel, sc * 0.85, false, not nextId); bu.act = "up"
  hits[#hits + 1] = bu
  yy = yy + bh + 2 * sc
  if nextId then Sk.text(f, cost .. ("(LV %d)"):format(D14.TIERS[nextId].lvl), px + 14 * sc, yy, { scale = sc * 0.65, w = pw - 28 * sc, fit = true }); yy = yy + lh end
  if P.msg and P.msg ~= "" then Sk.text(f, P.msg, px + 14 * sc, yy + 2 * sc, { scale = sc * 0.7, w = pw - 28 * sc, fit = true, color = { 1, 0.85, 0.4, 1 } }) end
  local bd = Sk.button(f, px + pw - 14 * sc - bw * 0.7, py + ph - bh - 10 * sc, bw * 0.7, bh, "DONE  [A]", sc * 0.85); bd.act = "done"
  hits[#hits + 1] = bd
  P.hits = hits
end

function M.draw2d(f)
  if M.inside and not M.fade then pcall(M.drawPanel, f) end
  if M.panel then M.panel.t = (M.panel.t or 0) + (love.timer and love.timer.getDelta() or 0) end
  local F = M.fade
  if not F then return end
  local k = F.phase == "out" and min(1, F.t / M.FADE) or max(0, 1 - F.t / M.FADE)
  local G = love.graphics
  local w, h = G.getDimensions()
  G.push("all")
  G.setColor(0, 0, 0, k)
  G.rectangle("fill", 0, 0, w, h)
  G.pop()
end

function M.reset() M.inside, M.fade, M.prev, M.doorList, M.panel, M.chip = nil, nil, nil, nil, nil, nil; M.leafBoxes = {} end

return M
