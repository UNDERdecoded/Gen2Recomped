-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS (BUILD round 1, COLOSSEUM_PLUS.md 43; user 2026-12-22: "a building mechanic where they can collect
-- resources from certain rocks, trees, craft, build into buildable and craftable items etc, should be able to build bases
-- and place items, have your pokemon do work for you ... they should only be able to build in the routes and others should
-- be able to see their bases online" + "some of the things you place for your base need power which requires an electric
-- pokemon powering it").
--
-- THE FIELD SIDE, on the + ROAD SEGMENTS only (road/RoadPatch's state; on foot):
--   * GATHERING NODES (OutpostData.GROUNDS): library pieces seated on the land beside the road, A at one = a hit (the node
--     shakes, chips fly, a sound, "+2 TIMBER" rises; a party POKeMON of a helping type adds one; spent = the stump / rubble
--     until it regrows);
--   * the BASE of this road (OutpostState): every placed piece as an actor in the road's decor (never merged), its own
--     colliders, the machines' effects (fire, smoke, water, sparks, leaves) and their WORKERS (the party POKeMON drawn at
--     the machine through follow/Follow's builder, hopping as they work); POWER: lamps / screens / the radio / the cooler lit
--     only while a dynamo's Electric worker supplies them (OutpostWork.power);
--   * the MENU (outpost/OutpostMenu: BAG / CRAFT / BUILD / BASE, machine and worker panels) and PLACEMENT (outpost/
--     OutpostPlace: the ghost, grid snap, turn, red / green, undo, pick up).
-- Every machine of every base runs on REAL time (os.time) whether Wes is on that road or not, capped (the base works while
-- the game is closed: OutpostWork.catchUp's cap).
-- Hooks (one "-- build1" line each): PlusBoot S:update / S:draw / S:keypressed / S:gamepadpressed / S:touchpressed,
-- PlusField:pressA, RoadPatch.draw3d, ux/ObjectPrompts collect / aTarget.

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")
local W = require("src.colosseum.plus.outpost.OutpostWork")

local M = {}
M.ON = true
M.stats = { nodes = 0, pieces = 0, hits = 0, crafts = 0, placed = 0, workers = 0, draws = 0, errors = 0, power = "-" }
M.st = nil          -- the road segment state we built for
M.nodes = {}        -- live nodes: { id, kind, lx, lz, x, y, z, actor, spentActor, entry }
M.pieces = {}       -- [n] = { p, bd, actor, circles, entry, x, y, z }
M.workers = {}      -- [n] = { fo, key, member }
M.fx = {}           -- floating texts / particles { kind, x, y, z, t, life, text, vx, vy, vz, col }
M.REACH = 18
M.FACE_DEG = 60
M.STEP_EVERY = 1.0  -- s between machine steps

local floor, max, min, abs, sqrt, sin, cos, rad, deg, atan2 = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.deg, math.atan2

local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ outpost: %s", s) end) end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end
M.SOUNDS = { chop = 0x2C, rock = 0x2C, leaf = 1136, dig = 1136, craft = 0x3CA, place = 0x44, zap = 0x41, collect = 0x3CA, refuse = 0x47 }

function M.session() local B = package.loaded["src.colosseum.plus.PlusBoot"]; return B and B.active end
function M.store() local s = M.session(); return s and s.store end
function M.state() local st = M.store(); return st and S.of(st) end
function M.now() local st = M.store(); return st and st.doc and st.doc.time or 0 end

-- the road segment state when Wes is on a buildable road in the field (on foot or riding)
function M.road(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if not (st and st.isSegment and f and st.f == f and st.frame and st.seg) then return nil end
  return st
end
function M.roomName(st) return st and st.rec and st.rec.name end
function M.buildable(st) local n = M.roomName(st); return n and D.RULES.rooms[n] and true or false end

-- ---- land tests (field side, road units) --------------------------------------------------------------------------------
local function hash(i, seed)
  local h = (i * 73856093 + seed * 19349663) % 2147483647
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end

-- build2: a road with BUILDABLE LOTS (POSTGAME r15 / r16: segment.buildable = { { id, x, z, r } }, each a levelled flat)
-- -> the lot (x, z) lies in (margin u inside its edge), else nil
function M.lotAt(def, lx, lz, margin)
  for _, l in ipairs(def and def.buildable or {}) do
    if type(l.x) == "number" and type(l.z) == "number" and (lx - l.x) ^ 2 + (lz - l.z) ^ 2 <= math.max(0, (l.r or 140) - (margin or 0)) ^ 2 then return l end
  end
  return nil
end

function M.landFree(st, lx, lz, pad)
  local seg, def = st.seg, st.segDef
  local okB, RB = pcall(require, "src.colosseum.plus.road.RoadBiomeDecor")
  local onLot = M.lotAt(def, lx, lz, 0) ~= nil -- (a lot is a flat: the decor test refuses flats, the lot is the place to build)
  local B11 = package.loaded["src.colosseum.plus.road.RoadBore11"]; if B11 then B11.nodeOk = true end -- build11: RoadBiomeDecor.free keeps decor out of the tunnels / caves, not this test's nodes (road/RoadBore11.blocks)
  local freeOk = not (okB and RB.free and not onLot) or RB.free(seg, def, lx, lz, pad or 30)
  if B11 then B11.nodeOk = false end
  if not freeOk then return false, "decor" end
  for _, k in ipairs(def.offroadKeep or {}) do
    local r = k.bore11 and 0 or ((k[3] or 240) - 240 + (pad or 30) + 40) -- build11: a tunnel / cave footprint keeps the dressing off, not its own gathering nodes (road/RoadBore11)
    if (lx - k[1]) ^ 2 + (lz - k[2]) ^ 2 < r * r then return false, "keep" end
  end
  return true
end

-- build3: a node keeps off the road's buildable LOTS, its JUMP sites and any ENEMY CAMP (OutpostData3.nodeClear)
function M.nodeClearAt(st, room, lx, lz)
  if not D.nodeClear then return true end
  local jumps, camps = {}, {}
  pcall(function()
    local JS = require("src.colosseum.plus.jump.JumpSites")
    for _, j in ipairs(JS.ROADS or {}) do if j.road == room and j.z then jumps[#jumps + 1] = { z = j.z, off = j.off or 0 } end end
    for _, j in ipairs(JS.ROOMS or {}) do if j.road == room and j.z then jumps[#jumps + 1] = { z = j.z, off = j.off or 0 } end end
  end)
  pcall(function()
    for _, c in ipairs(require("src.colosseum.plus.enemycamp.CampData").CAMPS or {}) do if c.road == room and c.z then camps[#camps + 1] = { z = c.z, off = c.off } end end
  end)
  return D.nodeClear(st.segDef, lx, lz, st.seg and st.seg.roadX, jumps, camps)
end

-- the node spots of a road (pure but for the land test): list of { id, kind, lx, lz }
function M.nodeSpots(st, room)
  local out = {}
  local seg = st.seg
  for _, g in ipairs(D.GROUNDS[room] or {}) do
    local cz = g.z
    local cx = seg.roadX(cz) + g.side * g.off
    local n = #g.kinds
    for i, kind in ipairs(g.kinds) do
      local a = (i - 1) / n * math.pi * 2 + hash(i, #g.id) * 0.5
      local r = D.GROUND_R * (0.55 + 0.45 * hash(i * 3, 7))
      local lx, lz = cx + cos(a) * r, cz + sin(a) * r
      local tries = 0
      while not M.landFree(st, lx, lz, 24) and tries < 6 do
        tries = tries + 1
        lx, lz = lx + g.side * 40, lz + (hash(i + tries, 11) - 0.5) * 60
      end
      if M.landFree(st, lx, lz, 24) and abs(lx - seg.roadX(lz)) >= 200 and M.nodeClearAt(st, room, lx, lz) then -- build3: + off lots, jump sites, enemy camps
        out[#out + 1] = { id = room .. ":" .. g.id .. ":" .. i, kind = kind, lx = lx, lz = lz, f = floor(hash(i * 5, 3) * 360) }
      end
    end
  end
  do local okN, N17 = pcall(require, "src.colosseum.plus.outpost.OutpostNodes17"); if okN and N17.ON then local okM, o2 = pcall(N17.more, M, st, room, out); if okM and o2 then out = o2 elseif not okM then M.lastError = "field17 " .. tostring(o2) end end end -- build17: THE RESOURCE FIELD - nodes in three bands each side, by the land (outpost/OutpostNodes17)
  return out
end

-- can a base claim stand at (lx, lz)? -> ok, why
function M.claimOk(st, lx, lz, plot)
  do local okC, CR = pcall(require, "src.colosseum.plus.outpost.ClaimRule8"); if okC and CR.ON then return CR.claimOk(M, st, lx, lz, plot) end end -- build8: claim anywhere a short way off the road / stops / camps (outpost/ClaimRule8)
  local R = D.RULES
  local seg = st.seg
  if not D.RULES.rooms[M.roomName(st) or ""] then return false, "noroad" end -- build3: a gather-only road (R13) takes no base
  -- build2: a road with buildable LOTS: the claim stands on a lot (its centre within half the lot's radius), the lot's own
  -- rules (POSTGAME placed and levelled it clear of the road, people, finds, stops and the crawler parking)
  if st.segDef and st.segDef.buildable and #st.segDef.buildable > 0 then
    local lot = M.lotAt(st.segDef, lx, lz, 0)
    if not lot or (lx - lot.x) ^ 2 + (lz - lot.z) ^ 2 > ((lot.r or 140) * 0.5) ^ 2 then return false, "lot" end
    return true
  end
  local off = abs(lx - seg.roadX(lz))
  if off < R.minOff + R.plot * 0.5 then return false, "road" end
  if off > R.maxOff then return false, "far" end
  if lz < R.gateClear or lz > seg.length - R.gateClear then return false, "gate" end
  for _, c in ipairs({ { 0, 0 }, { -R.plot, -R.plot }, { R.plot, -R.plot }, { -R.plot, R.plot }, { R.plot, R.plot } }) do
    local ok, why = M.landFree(st, lx + c[1], lz + c[2], R.keepPad * 0.5)
    if not ok then return false, why end
  end
  -- near-flat plot
  local ys = {}
  for _, c in ipairs({ { -R.plot, -R.plot }, { R.plot, -R.plot }, { -R.plot, R.plot }, { R.plot, R.plot }, { 0, 0 } }) do
    local wx, wz = st.frame:toWorld(lx + c[1], lz + c[2])
    ys[#ys + 1] = st.coll:sample(wx, wz) or 0
  end
  local lo, hi = math.huge, -math.huge
  for _, y in ipairs(ys) do lo, hi = min(lo, y), max(hi, y) end
  if hi - lo > R.slopeMax then return false, "steep" end
  for _, n in ipairs(M.nodes) do if abs(n.lx - lx) < R.plot + 20 and abs(n.lz - lz) < R.plot + 20 then return false, "node" end end
  return true
end

-- the land under a piece's footprint (local box) refuses? (water / steep / keep)
function M.landBlocked(st, x0, z0, x1, z1)
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  local ok = M.landFree(st, cx, cz, 4)
  if not ok then return true end
  local ys = {}
  for _, c in ipairs({ { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } }) do
    local wx, wz = st.frame:toWorld(c[1], c[2])
    ys[#ys + 1] = st.coll:sample(wx, wz) or 0
  end
  local lo, hi = math.huge, -math.huge
  for _, y in ipairs(ys) do lo, hi = min(lo, y), max(hi, y) end
  return hi - lo > 16
end

-- ---- building the road's actors ------------------------------------------------------------------------------------------
local function content() local s = M.session(); return s and s.watcher and s.watcher.content end

-- build2: each part of an outpost model names its GFX-PBR kind from its texture's name (ob2_wood / ob2_stone* / ob2_metal*;
-- a crystal head's material: glass) - render/gfx/GfxMatClass's "-- build2" line reads part.ngKind
M.KIND_OF_TEX = { { "metal", "metal" }, { "wood", "wood" }, { "stone", "stone" }, { "glass", "glass" } }
-- (the import names a texture by its bytes' hash; the painted maps are the same bytes in every model, so their hashes are
-- read once from a few of the library's own files: hash -> the image's name in the .glb)
M.KIND_SOURCES = { "lib_workbench_ob1_op1.glb", "lib_furnace_ob1_op1.glb", "lib_roof_tin_ob1_op1.glb", "lib_wall_adobe_ob1_op1.glb", "lib_kiln_ob1_op1.glb", "lib_crusher_ob1_op1.glb", "lib_wall_frame_ob3_op1.glb", "lib_roof_panel_ob3_op1.glb", "lib_cot_ob1_op1.glb" } -- build3: + the plaster / shingle maps
function M.hashNames()
  if M._hashNames then return M._hashNames end
  local out = {}
  local MI = require("src.colosseum.plus.PlusModelImport")
  for _, fn in ipairs(M.KIND_SOURCES) do
    pcall(function()
      local bytes = love.filesystem.read("src/colosseum/plus/data/models/" .. fn)
      local conv = bytes and MI.convert(bytes, { id = fn })
      for _, t in ipairs(conv and conv.textures or {}) do out[t.name] = t.image end
    end)
  end
  M._hashNames = out
  return out
end
function M.tagKinds(f, m)
  if not (m and m.mesh and m.mesh.parts) or m._ngTagged then return end
  m._ngTagged = true
  local names = {}
  local tc = f and f.texCache
  local hn = M.hashNames()
  for name, img in pairs(tc and tc.images or {}) do if img and hn[name] then names[img] = hn[name] end end
  for _, p in ipairs(m.mesh.parts) do
    local nm = p.image and names[p.image]
    if nm then for _, k in ipairs(M.KIND_OF_TEX) do if tostring(nm):find(k[1], 1, true) then p.ngKind = k[2]; break end end end
  end
end

local function placeActor(st, f, ref, lx, lz, fdeg, scale, lift)
  local RD = require("src.colosseum.plus.road.RoadDecor")
  local a, why = RD.place(st, f, content(), ref, lx, lz, fdeg or 0, scale or 1, false)
  if not a then M.stats.errors = M.stats.errors + 1; M.lastError = tostring(ref) .. ": " .. tostring(why); return nil end
  a.noMerge, a.outpost = true, true
  pcall(M.tagKinds, f, a.m)
  a.lodKeep, a.drawFar = true, 2600
  if lift then a.y = a.y + lift end
  return a
end

local function dropActor(st, a)
  if not (st and a) then return end
  for i = #st.decor, 1, -1 do if st.decor[i] == a then table.remove(st.decor, i) end end
end

local function addCircle(st, lx, lz, r)
  local wx, wz = st.frame:toWorld(lx, lz)
  st.coll:addCircle(wx, wz, r)
  return st.coll.circles[#st.coll.circles]
end
local function parkCircle(c) if c then c.r = 0; c.x, c.z = c.x + 1e6, c.z + 1e6 end end

function M.buildNodes(st, f)
  local room = M.roomName(st)
  local o = M.state()
  local now = M.now()
  for _, sp in ipairs(M.nodeSpots(st, room)) do
    local def = D.NODES[sp.kind]
    local _, spent = S.nodeState(o, sp.id, sp.kind, now)
    local n = { id = sp.id, kind = sp.kind, lx = sp.lx, lz = sp.lz, f = sp.f }
    -- build3: the road's own trees (a broadleaf, every third a conifer) with a felling ribbon drawn with them
    local look = def
    if def.alt and hash(#sp.id, 13) < 0.34 then look = def.alt end
    n.actor = placeActor(st, f, look.piece or def.piece, sp.lx, sp.lz, sp.f, def.scale or 1)
    if look.mark and n.actor then n.mark = placeActor(st, f, look.mark, sp.lx, sp.lz, sp.f, def.scale or 1) end
    if def.spent then n.spentActor = placeActor(st, f, def.spent, sp.lx, sp.lz, sp.f, def.scale or 1) end
    if n.actor then
      n.x, n.y, n.z = n.actor.x, n.actor.y, n.actor.z
      n.baseY = n.actor.y
      if def.solid ~= false then n.circle = addCircle(st, sp.lx, sp.lz, def.r * 0.7) end
      n.entry = { id = "ob_node_" .. sp.id, x = n.x, z = n.z, y = n.y, uxHint = { icon = "hand", verb = def.verb, y = 22 }, node = n }
      n.entry.canA = function() return M.target == n.entry end
      M.nodes[#M.nodes + 1] = n
      M.showNode(n, spent)
    end
  end
  M.stats.nodes = #M.nodes
  do local okDN, DN = pcall(require, "src.colosseum.plus.outpost.DecorNodes1"); if okDN and DN.ON then local okB, eB = pcall(DN.build, M, st, f); if not okB then M.lastError = "decor nodes " .. tostring(eB) end end end -- cpres1: the road's own rocks / trees / shrubs are nodes too (outpost/DecorNodes1)
end

function M.showNode(n, spent)
  if n.dec then local DN = package.loaded["src.colosseum.plus.outpost.DecorNodes1"]; if DN and DN.show(M, n, spent) then return end end -- cpres1: a decor node (outpost/DecorNodes1)
  n.spent = spent
  if n.actor then n.actor.hidden = spent and "outpost" or nil; n.actor.obHide = spent end
  if n.mark then n.mark.hidden = spent and "outpost" or nil; n.mark.obHide = spent end -- build3: the ribbon goes with the tree
  if n.spentActor then n.spentActor.obHide = not spent end
  if n.circle then n.circle.r = spent and 0 or D.NODES[n.kind].r * 0.7 end
end

-- build3: the base's DATUM - the land's height at the claim's centre (world y); editor pieces stand at datum + dy
function M.datum(st, base)
  if not (st and base) then return 0 end
  st.obDatum = st.obDatum or {}
  local k = base.x .. "," .. base.z
  if not st.obDatum[k] then local wx, wz = st.frame:toWorld(base.x, base.z); st.obDatum[k] = st.coll:sample(wx, wz) or 0
    do local okS, Seat = pcall(require, "src.colosseum.plus.outpost.OutpostSeat1"); if okS and Seat.ON and type(base.pieces) == "table" then local okY, y = pcall(Seat.seat, base, function(lx, lz) local x2, z2 = st.frame:toWorld(lx, lz); return st.coll:sample(x2, z2) end, st.obDatum[k], base.seatDx, base.seatDz); if okY and y then st.obDatum[k] = y end end end -- cpres1: the datum seats the base's lowest storey on the land (not the centre's height alone: bases floated over cliffs / rises; outpost/OutpostSeat1)
  end
  return st.obDatum[k]
end

-- the lift of a piece standing on a floor piece (foundation / plank floor)
local function liftAt(base, p, bd)
  if bd.layer == "floor" then return 0 end
  if bd.layer == "roof" then return bd.y or 26 end
  local best = 0
  for _, q in ipairs(base.pieces) do
    local qd = D.BUILD[q.b]
    if qd and qd.layer == "floor" and q ~= p then
      local fp = S.footprint(qd, q.x, q.z, q.r)
      if p.x >= fp[1] and p.x <= fp[3] and p.z >= fp[2] and p.z <= fp[4] then best = max(best, qd.h * 0.4) end
    end
  end
  return best
end
M.liftAt = liftAt -- obuild2 (OutpostPlace.snapLevel)
M.SEAT2 = true    -- obuild2: a placed piece's p.seatY (its level above the datum, OutpostPlace.SNAP2) seats it (false = the land, as before)

-- build12 (BUILD-9's after-run: Wes rose only 4.6 u on a stair flight): a placement-mode flight sits at the land under its
-- MIDDLE, so on land falling toward its foot the bottom step floated above the ground - higher than a step - and
-- OutpostWalk's SIDES7 (rightly) refused it as a riser: Wes stood at the foot. The flight now drops to the land at its foot
-- (the low end, local -Z, 2 u in) when that is lower; land rising toward the foot is left alone (the bottom steps go into
-- the slope and Wes steps from the land onto the treads where they come out). -> the actor's y
M.RAMP_FOOT12 = true
function M.rampFootY(st, p, bd, y)
  local hz = (bd.d or 0) / 2 - 2
  local a = math.rad(p.ry or ((p.r or 0) * 90)) -- (OutpostState.T's turn, as the walk index reads it)
  local fx, fz = p.x - hz * math.sin(a), p.z - hz * math.cos(a)
  local wx, wz = st.frame:toWorld(fx, fz)
  local land = st.coll and st.coll.sample and st.coll:sample(wx, wz)
  if land and land - 0.3 < y then M.stats.rampFoot = (M.stats.rampFoot or 0) + 1; return land - 0.3 end
  return y
end

function M.spawnPiece(st, f, base, p)
  local bd = D.BUILD[p.b]
  if not bd then return nil end
  if bd.game then local B13 = require("src.colosseum.plus.outpost.OutpostB13"); if not B13.available(f, bd) then return nil end; pcall(B13.measure, f, bd) end -- build13: a game prop: hidden when its model is missing, real bounds first
  local a = placeActor(st, f, bd.piece, p.x, p.z, (p.r or 0) * 90, bd.scale or 1, liftAt(base, p, bd))
  if a and p.seatY and not p.dy and M.SEAT2 then a.y = M.datum(st, base) + p.seatY + liftAt(base, p, bd); M.stats.seat2 = (M.stats.seat2 or 0) + 1 -- obuild2: a snapped piece stands at its neighbours' level (OutpostPlace.SNAP2), not the land at its middle
  elseif a and not p.dy and bd.walk == "ramp" and M.RAMP_FOOT12 and liftAt(base, p, bd) == 0 then a.y = M.rampFootY(st, p, bd, a.y) end -- build12: a stair flight's foot meets the land
  local rec = { p = p, bd = bd, actor = a, circles = {} }
  if a then rec.x, rec.y, rec.z = a.x, a.y, a.z end
  -- the piece model (doc 43.10): a free transform (lift, 3-axis turn, size per axis) -> its own world matrix; a colour /
  -- material -> a tint (round 1; textures and PBR in the materials round)
  if a and p.dy then
    -- build3: an editor piece stands at its own height above the base's DATUM (storeys line up whatever the land does)
    a.y = M.datum(st, base) + p.dy; rec.y = a.y
    local W0 = S.matrix(p, a.x, a.y, a.z, math.deg(st.frame.dir or 0))
    a.world = function() return W0 end
  elseif a and not S.plainT(p) then
    if p.y then a.y = a.y + p.y; rec.y = a.y end
    local W0 = S.matrix(p, a.x, a.y, a.z, math.deg(st.frame.dir or 0))
    a.world = function() return W0 end
  end
  if a then
    local r, g, b = D.tintOf(p)
    if r then
      local orig = a.draw
      rawset(a, "draw", function(self, ...) love.graphics.setColor(r, g, b, 1); local ok, e = pcall(orig, self, ...); love.graphics.setColor(1, 1, 1, 1); if not ok then error(e, 0) end end)
    end
  end
  if a then
    -- build3: a CUT piece (the editor's levels above, the indoors cutaway in play) draws nothing (`hidden` is the road's
    -- own visibility flag, which its streaming resets)
    local d0 = a.draw
    rawset(a, "draw", function(self, ...) if rec.cut then return 0 end return d0(self, ...) end)
  end
  pcall(function() require("src.colosseum.plus.outpost.OutpostChunks").markAt(p.x, p.z) end)
  pcall(function() require("src.colosseum.plus.outpost.OutpostWalk").dirty() end) -- build3: the walk / collision index
  if a then pcall(require("src.colosseum.plus.outpost.OutpostDoor").attach, st, f, rec); pcall(require("src.colosseum.plus.outpost.OutpostPerf").wrap, rec) end -- build4: the door's hinged leaf; per-piece culling / LOD (outpost/OutpostDoor, OutpostPerf)
  if a then pcall(require("src.colosseum.plus.outpost.OutpostDoor14").spawned, st, f, base, rec) end -- build14: a room's furniture (pocket piece) draws only inside its room; the rooms join the walk index (outpost/OutpostDoor14)
  local Wk7 = require("src.colosseum.plus.outpost.OutpostWalk")
  if a and not p.dy and p.n then Wk7.seat[p.n] = a.y - M.datum(st, base); Wk7.dirty() end -- build7: a land-seated piece walks / collides as boxes at its seat (OutpostWalk.PLAIN7)
  if bd.solid and a and not p.dy and not Wk7.PLAIN7 then -- (build3: an editor piece collides as oriented boxes with heights: outpost/OutpostWalk; build7: so does a plain one)
    local fp = S.footprint(bd, p.x, p.z, p.r)
    local w, d = fp[3] - fp[1], fp[4] - fp[2]
    local r = min(w, d) / 2
    local long = max(w, d)
    local nC = max(1, floor(long / max(6, r * 2) + 0.5))
    for i = 1, nC do
      local t = (i - 0.5) / nC
      local cx = (w >= d) and (fp[1] + w * t) or (fp[1] + fp[3]) / 2
      local cz = (w >= d) and (fp[2] + fp[4]) / 2 or (fp[2] + d * t)
      rec.circles[#rec.circles + 1] = addCircle(st, cx, cz, max(2.5, r))
    end
  end
  if bd.act and a then
    local icon = (bd.machine and "gear") or (bd.act == "bench" and "gear") or (bd.act == "pc" and "gear") or "hand"
    rec.entry = { id = "ob_piece_" .. p.n, x = a.x, z = a.z, y = a.y, uxHint = { icon = icon, y = (bd.h or 14) + 6 }, piece = rec }
    rec.entry.canA = function() return M.target == rec.entry end
  end
  if a and bd.statue then pcall(function() require("src.colosseum.plus.statue.StatueDecor").attach(st, f, rec) end) end -- cpstat2: the POKeMON statue on a placed pedestal (plus/statue/StatueDecor)
  M.pieces[p.n] = rec
  M.stats.pieces = M.stats.pieces + 1
  return rec
end

function M.removePiece(st, n)
  local rec = M.pieces[n]
  if not rec then return end
  dropActor(st, rec.actor)
  if rec.leaf then dropActor(st, rec.leaf) end -- build4: the door's leaf
  if rec.statue then dropActor(st, rec.statue) end -- cpstat2: the pedestal's statue
  pcall(function() require("src.colosseum.plus.outpost.OutpostChunks").markAt(rec.p.x, rec.p.z) end)
  for _, c in ipairs(rec.circles) do parkCircle(c) end
  pcall(function() require("src.colosseum.plus.outpost.OutpostWalk").seat[n] = nil end) -- build7
  pcall(function() require("src.colosseum.plus.outpost.OutpostWalk").dirty() end) -- build3
  M.pieces[n] = nil
  M.workers[n] = nil
end

function M.buildBase(st, f)
  local o = M.state()
  local base = o and S.base(o, M.roomName(st))
  if not base then return end
  for _, p in ipairs(base.pieces) do M.spawnPiece(st, f, base, p) end
end

function M.reset()
  pcall(function() require("src.colosseum.plus.outpost.OutpostChunks").reset() end)
  M.st, M.nodes, M.pieces, M.workers, M.fx, M.target = nil, {}, {}, {}, {}, nil
  do local Wk7 = package.loaded["src.colosseum.plus.outpost.OutpostWalk"]; if Wk7 then Wk7.seat = {} end end -- build7: the seats belong to this road's pieces
  local Menu = package.loaded["src.colosseum.plus.outpost.OutpostMenu"]
  if Menu then Menu.close() end
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  if Pl then Pl.stop() end
end

-- ---- interaction -----------------------------------------------------------------------------------------------------------
local function facingOk(p, x, z, reach)
  local dx, dz = x - p.x, z - p.z
  local d = sqrt(dx * dx + dz * dz)
  if d > reach then return false, d end
  if d < 6 then return true, d end
  local diff = abs((deg(atan2(dx, dz)) - (p.facing or 0) + 540) % 360 - 180)
  return diff <= M.FACE_DEG, d
end

-- the entry A would take now (a node or an acting piece in front of Wes) -> entry | nil
function M.pick(f)
  local st = M.road(f)
  if not st or st.mode == "ride" then return nil end
  local p = f.player
  local best, bd
  for _, n in ipairs(M.nodes) do
    if not n.spent and n.x then
      local ok, d = facingOk(p, n.x, n.z, M.REACH + D.NODES[n.kind].r)
      if ok and (not bd or d < bd) then best, bd = n.entry, d end
    end
  end
  for _, rec in pairs(M.pieces) do
    if rec.entry and rec.x then
      local half = max(rec.bd.w, rec.bd.d) / 2
      local ok, d = facingOk(p, rec.x, rec.z, M.REACH + half)
      if ok and (not bd or d - half < bd) then best, bd = rec.entry, d - half end
    end
  end
  do local V = package.loaded["src.colosseum.plus.outpost.OutpostVisit"]; if V then best, bd = V.pick(f, facingOk, best, bd) end end -- build5: a visited base's marker
  return best
end

-- ObjectPrompts' seam (ux/ObjectPrompts "-- build1" lines)
function M.interactables(f)
  if not M.st or not M.road(f) then return {} end
  -- build2 (the sheets' clutter): a node / piece shows its icon only NEAR Wes (ICON_NEAR) or when it is the target, or
  -- when it NEEDS ATTENTION (a machine with no worker / out of fuel / output ready, a powered piece without power)
  local out = {}
  local p = f.player
  -- build3 (r2 sheets: gear / hand icons still crowded a base): only the TARGET's icon and the NEEDS-ATTENTION ones show
  -- in play; every piece's icon shows only inside the editor
  local Ed = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
  local editing = Ed and Ed.active and Ed.active()
  local function near(x, z) return editing and p and (x - p.x) ^ 2 + (z - p.z) ^ 2 <= M.ICON_NEAR * M.ICON_NEAR end
  for _, n in ipairs(M.nodes) do if not n.spent and n.entry and (near(n.x, n.z) or M.target == n.entry) then out[#out + 1] = n.entry end end
  local o = M.state()
  local base = o and S.base(o, M.roomName(M.st))
  local pw = M.powerNow
  for nn, rec in pairs(M.pieces) do
    if rec.entry then
      local mm = base and base.machines[nn]
      local attention = false
      if mm then
        local ready = 0
        for _, k in pairs(mm.out or {}) do ready = ready + k end
        attention = (not mm.worker) or mm.status == "fuel" or ready > 0
      elseif D.POWER.use[rec.bd.id] then attention = not (pw and pw.on[nn]) end
      if near(rec.x, rec.z) or M.target == rec.entry or attention then out[#out + 1] = rec.entry end
    end
  end
  M.stats.icons = #out
  return out
end
M.ICON_NEAR = 110
function M.aTarget(f) return M.target end
-- build2 (the A priority agreed with JUMP r2: the field's own A actions, then BUILD's pieces / nodes, then the jump): would
-- BUILD take this A press now? (a node to work - with or without a tool - or an acting outpost piece in front, Wes on foot,
-- the menu / placement not open). JUMP asks before it jumps on A.
function M.wantsA(f)
  if not (M.ON and M.st and f and M.road(f) == M.st and M.st.mode ~= "ride") then return false end
  local Menu = package.loaded["src.colosseum.plus.outpost.OutpostMenu"]
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  if (Menu and Menu.isOpen()) or (Pl and Pl.active()) then return true end
  do local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]; if Ed3 and Ed3.active() then return true end end -- build3: the editor takes A
  return M.target ~= nil
end

function M.helperFor(f, kind)
  local def = D.NODES[kind]
  local TP = require("src.colosseum.plus.puzzle.TypePuzzle")
  local shop = f.scripts and f.scripts.shop
  for _, m in ipairs(shop and shop.st and shop.st.party or {}) do
    if (m.hp or 1) > 0 and not m.egg then
      local types = TP.speciesTypes(f, m.species)
      for _, t in ipairs(def.help and def.help.types or {}) do
        if types and (types[1] == W.TYPE_ID[t] or types[2] == W.TYPE_ID[t]) then return m end
      end
    end
  end
  return nil
end

function M.matName(id)
  if id:sub(1, 2) == "t:" then local t = D.TOOL[id:sub(3)]; return t and t.name or id end
  if id:sub(1, 2) == "b:" then local b = D.BUILD[id:sub(3)]; return b and b.name or id end
  local m = D.MAT[id]
  return m and m.name or id
end

function M.float(x, y, z, text, col)
  M.fx[#M.fx + 1] = { kind = "text", x = x, y = y, z = z, t = 0, life = 1.6, text = text, col = col or { 1, 0.9, 0.5 } }
end
function M.burst(x, y, z, col, n, spd, add)
  for i = 1, n or 6 do
    local a = math.random() * math.pi * 2
    local s = (spd or 30) * (0.5 + math.random())
    M.fx[#M.fx + 1] = { kind = "chip", x = x, y = y, z = z, vx = cos(a) * s, vy = 25 + math.random() * 25, vz = sin(a) * s, t = 0, life = 0.7, col = col or { 0.8, 0.6, 0.4 }, size = 2.2, add = add }
  end
end

M.CHIP = { tree = { 0.75, 0.55, 0.35 }, ore = { 0.75, 0.4, 0.25 }, boulders = { 0.65, 0.6, 0.55 }, scrub = { 0.7, 0.65, 0.4 }, clay = { 0.65, 0.35, 0.28 }, sand = { 0.9, 0.78, 0.55 } }

-- one hit on node n (the shared harvest path: the swing's hit, a thrown POKeMON's work); opts = { tool = a TOOL_TIERS row,
-- thrown = { name } (no tier, its own type help), quiet }
function M.gather(f, n, opts)
  -- (opts also ride in M.pendingOpts: a wrapper of M.gather that forwards only (f, n) - summon/SummonField's - keeps them)
  opts = opts or M.pendingOpts or {}
  M.pendingOpts = nil
  M.lastOpts = opts
  local o = M.state()
  local s = M.session()
  local def = D.NODES[n.kind]
  local helper = M.helperFor(f, n.kind)
  local hm = false
  if def.help and def.help.hm then
    local okU, u = pcall(function() return require("src.colosseum.plus.hm.HmObstacles").canUse(s, f, def.help.hm) end)
    hm = okU and type(u) == "table" and u.ok and true or false
  end
  local tier = opts.tool and nil or 0
  local seed = floor((M.now() * 1000) % 100000) + #n.id
  local k = 0
  local hopts = { helper = (helper ~= nil) or (opts.thrown ~= nil), hm = hm and not opts.thrown, tier = tier, tool = opts.tool, thrown = opts.thrown }
  local gains, spentOrWhy = S.hit(o, n.id, n.kind, M.now(), function() k = k + 1; return hash(seed + k, 17) end, hopts)
  opts.rareHit = hopts.rareHit
  local p = f.player
  if not opts.thrown then p.facing = deg(atan2(n.x - p.x, n.z - p.z)) end
  if not gains then
    sound(f, M.SOUNDS.refuse)
    if tostring(spentOrWhy):sub(1, 5) == "tool:" then s:toast(("This %s needs a better PICKAXE."):format(def.title), 3) end
    return true
  end
  s.store.dirty = true
  M.stats.hits = M.stats.hits + 1
  sound(f, M.SOUNDS[def.sound] or 0x2C)
  n.shake = 0.35
  M.burst(n.x, n.y + 10, n.z, M.CHIP[n.kind] or { 0.8, 0.7, 0.6 }, 8, 30)
  local parts = {}
  for mat, c in pairs(gains) do parts[#parts + 1] = ("+%d %s"):format(c, M.matName(mat)) end
  table.sort(parts)
  M.float(n.x, n.y + 26, n.z, table.concat(parts, "  "))
  if helper and not opts.thrown then M.float(n.x, n.y + 36, n.z, (tostring(helper.name or "POKeMON")):upper() .. " HELPED!", { 0.6, 1, 0.6 }) end
  if opts.rareHit then M.float(n.x, n.y + 46, n.z, "RARE! " .. M.matName(opts.rareHit), { 0.7, 0.95, 1 }) end
  if spentOrWhy == true then M.showNode(n, true); M.burst(n.x, n.y + 6, n.z, M.CHIP[n.kind], 12, 45) end
  M.lastGather = { node = n.id, gains = gains, helper = helper and helper.species, hm = hm, tier = tier }
  return true
end

-- PlusField.pressA's "-- build1" line
function M.pressA(session, f)
  if not M.ON or not M.st then return false end
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  if Pl and Pl.active() then return true end
  do local V = package.loaded["src.colosseum.plus.outpost.OutpostVisit"]; if V and V.menu then return V.input(f, "pad", "a") end end -- build5: A in the visited base's window
  local e = M.pick(f)
  if not e or M.quietField(f) then return false end
  -- build2: A keeps its old meaning first - a person in front talks (the node waits for RB / the mouse / USE)
  do local okN, n = pcall(function() return f.events and f.events.facingNpc and f.events:facingNpc() end); if okN and n then return false end end
  if e.node then return require("src.colosseum.plus.outpost.OutpostTools").request(f, "keyA") end
  if e.visit then return require("src.colosseum.plus.outpost.OutpostVisit").act(f, e) end -- build5
  local rec = e.piece
  if rec then return M.act(f, rec) end
  return false
end

function M.powerOf(st)
  local o = M.state()
  local base = o and st and S.base(o, M.roomName(st))
  return W.power(base), base
end

function M.act(f, rec)
  local s = M.session()
  local Menu = require("src.colosseum.plus.outpost.OutpostMenu")
  local bd, p = rec.bd, rec.p
  local pw = M.powerOf(M.st)
  local powered = D.POWER.use[bd.id] ~= nil
  local on = pw.on[p.n]
  f.player.facing = deg(atan2(rec.x - f.player.x, rec.z - f.player.z))
  if powered and not on then
    sound(f, M.SOUNDS.refuse)
    s:toast(("The %s has no power. A SPARK DYNAMO with an ELECTRIC POKeMON in range (%d u) powers it."):format(bd.name, D.POWER.RANGE), 4)
    return true
  end
  if bd.act == "bench" then Menu.open(f, { tab = "CRAFT", bench = true })
  elseif bd.act == "machine" then Menu.open(f, { panel = "machine", n = p.n })
  elseif bd.act == "chest" then Menu.open(f, { tab = "BAG" })
  elseif bd.act == "pc" then Menu.open(f, { tab = "BASE", pc = true })
  elseif bd.act == "claim" then Menu.open(f, { tab = "BASE" })
  elseif bd.act == "nest" or bd.act == "rest" then
    local o = M.state()
    local base = S.base(o, M.roomName(M.st))
    for _, m in pairs(base and base.machines or {}) do if m.worker then m.worker.shift = 0 end end
    s:toast(bd.act == "nest" and "The working POKeMON curl up in the bed and wake rested." or "You rest on the cot a while. Your workers rest too.", 3)
  elseif bd.act == "radio" then
    rec.radio = not rec.radio
    s:toast(rec.radio and "The radio crackles: a far station plays an old Orre tune." or "The radio clicks off.", 3)
  elseif bd.act == "cooler" then
    local o = M.state()
    local base = S.base(o, M.roomName(M.st))
    base.cooler = base.cooler or 0
    local b = o.bag.berry or 0
    if b > 0 then S.add(o, "berry", -b); base.cooler = base.cooler + b; s:toast(("You store %d WILD BERRY in the cooler (%d inside). It keeps them while it has power."):format(b, base.cooler), 4)
    elseif base.cooler > 0 then S.add(o, "berry", base.cooler); s:toast(("You take %d WILD BERRY out of the cooler."):format(base.cooler), 3); base.cooler = 0
    else s:toast("The cooler hums. It is empty.", 3) end
    s.store.dirty = true
  elseif bd.act == "sign" then s:toast("OUTPOST - " .. tostring(M.st.segDef.title or M.roomName(M.st)):upper(), 3)
  elseif bd.act == "statue" then return require("src.colosseum.plus.statue.StatueDecor").act(f, rec) -- cpstat2: the pedestal's plaque + the POKeMON choice
  elseif bd.act == "gear" then return require("src.colosseum.plus.outpost.OutpostGear1").act(f, rec) -- outunlock1
  elseif bd.act == "door" then return false end
  return true
end

-- ---- per frame -----------------------------------------------------------------------------------------------------------
function M.stepMachines(dtHint)
  local o = M.state()
  if not o then return end
  local nowR = os.time()
  do local Ge = require("src.colosseum.plus.outpost.OutpostGear1"); S.regrowK = Ge.regrowK(Ge.here(o)) end -- outunlock1: this road's gathering spots
  for room, base in pairs(o.bases) do
    for n, m in pairs(base.machines or {}) do
      local p = S.pieceAt(base, n)
      local bd = p and D.BUILD[p.b]
      if bd and bd.machine then
        local last = tonumber(m.real) or nowR
        local dt = max(0, min(D.WORK.awayCap_real, nowR - last))
        if M.SPEEDUP then dt = dt * M.SPEEDUP end
        m.real = nowR
        local hand = m.hand and M.st and M.roomName(M.st) == room and M.pieces[n] and M.nearPiece(M.pieces[n], 40)
        if dt > 0 then
          local tireless
          m.boost, tireless = require("src.colosseum.plus.outpost.OutpostGear1").boost(base, bd.machine) -- outunlock1
          local made = W.step(o, bd.machine, m, dt, hand)
          if tireless and m.worker then m.worker.shift = 0 end
          if made > 0 then
            local rec = M.pieces[n]
            if rec then M.float(rec.x, rec.y + bd.h + 8, rec.z, ("%s ready!"):format(bd.name), { 0.6, 1, 0.9 }) end
            M.store().dirty = true
          end
        end
      end
    end
    -- the cooler spoils berries while it has no power (one a minute)
    if (base.cooler or 0) > 0 then
      local pw = W.power(base)
      local coolerOn = false
      for _, p in ipairs(base.pieces) do if p.b == "cooler" and pw.on[p.n] then coolerOn = true end end
      base.coolT = (base.coolT or nowR)
      if coolerOn then base.coolT = nowR
      elseif nowR - base.coolT >= 60 then base.cooler = max(0, base.cooler - floor((nowR - base.coolT) / 60)); base.coolT = nowR end
    end
  end
end

function M.nearPiece(rec, r)
  local s = M.session()
  local f = s and s.field and s.field:field()
  local p = f and f.player
  if not (p and rec and rec.x) then return false end
  return (p.x - rec.x) ^ 2 + (p.z - rec.z) ^ 2 <= (r + max(rec.bd.w, rec.bd.d) / 2) ^ 2
end

-- the worker bodies (follow/Follow's builder) at their machines
function M.tickWorkers(f, dt)
  local o = M.state()
  local base = o and M.st and S.base(o, M.roomName(M.st))
  local F = require("src.colosseum.follow.Follow")
  local seen = {}
  for n, m in pairs(base and base.machines or {}) do
    local rec = M.pieces[n]
    if rec and rec.x and m.worker then
      seen[n] = true
      local w = M.workers[n]
      local key = tostring(m.worker.species) .. ":" .. tostring(m.worker.pid)
      if not w or w.key ~= key then
        w = { key = key, fo = { trail = {}, visible = true, appear = 0 }, fake = { species = m.worker.species, pid = m.worker.pid or 0, name = m.worker.name } }
        M.workers[n] = w
      end
      if not w.fo.body and w.fake and not w.failed then
        local Load = require("src.colosseum.follow.FollowLoad")
        local okR, frec = pcall(F.recFor, f, w.fake)
        if okR and frec and not Load.ready(f, frec) then pcall(Load.request, f, frec)
        else
          local okB, body = pcall(F.build, f, w.fake)
          if okB and body then w.fo.body = body; M.stats.workers = M.stats.workers + 1 else w.failed = true; M.lastError = "worker " .. tostring(body) end
          w.fake = nil
        end
      end
      local fo = w.fo
      if fo.body then
        local mc = D.MACHINES[rec.bd.machine]
        local sx, sz = (mc.spot or { 0, -16 })[1], (mc.spot or { 0, -16 })[2]
        local r = rad((rec.p.r or 0) * 90)
        local lx, lz = rec.p.x + sx * cos(r) + sz * sin(r), rec.p.z - sx * sin(r) + sz * cos(r)
        local wx, wz = M.st.frame:toWorld(lx, lz)
        fo.x, fo.z = wx, wz
        fo.y = M.st.coll:sample(wx, wz) or rec.y
        fo.facing = deg(atan2(rec.x - wx, rec.z - wz))
        fo.speedS = 0
        fo.appear = min(1, (fo.appear or 0) + dt / 0.4)
        local working = m.status == "work"
        w.t = (w.t or 0) + dt
        if working and w.t > 1.3 then w.t = 0; fo.hop = 0.45 end
        fo.mode = "land"
        pcall(F.animate, fo, dt, 0)
      end
    end
  end
  for n in pairs(M.workers) do if not seen[n] then M.workers[n] = nil end end
end

function M.tickFx(dt)
  local keep = {}
  for _, e in ipairs(M.fx) do
    e.t = e.t + dt
    if e.kind == "chip" then e.x, e.y, e.z = e.x + e.vx * dt, e.y + e.vy * dt, e.z + e.vz * dt; e.vy = e.vy - 120 * dt
    elseif e.kind == "puff" then e.x, e.y, e.z = e.x + (e.vx or 0) * dt, e.y + (e.vy or 10) * dt, e.z + (e.vz or 0) * dt end
    if e.t < e.life then keep[#keep + 1] = e end
  end
  M.fx = keep
end

M.MOUTH = 13.5 -- cpfxp3: the furnace's and the kiln's fire doors stand this far out of the middle, on the models' +z side (the fire burned at -9: at the back, inside the stone)
-- machine / power effects spawned each frame (fire, smoke, sparks, splashes)
function M.machineFx(dt)
  local o = M.state()
  local base = o and M.st and S.base(o, M.roomName(M.st))
  if not base then return end
  local pw = W.power(base)
  M.powerNow = pw
  M.stats.power = ("%d/%d"):format(pw.supply, pw.demand)
  M.fxT = (M.fxT or 0) + dt
  if M.fxT < 0.12 then return end
  M.fxT = 0
  for n, rec in pairs(M.pieces) do
    local m = base.machines[n]
    if m and rec.x and m.status == "work" and #M.fx < 220 then
      local mc = D.MACHINES[rec.bd.machine]
      local r = rad((rec.p.r or 0) * 90)
      local function at(sx, sz, sy)
        local lx, lz = rec.p.x + sx * cos(r) + sz * sin(r), rec.p.z - sx * sin(r) + sz * cos(r)
        local wx, wz = M.st.frame:toWorld(lx, lz)
        return wx, rec.y + sy, wz
      end
      if mc.fx == "fire" then
        local new = require("src.colosseum.plus.fx.FieldFx").on() -- cpfxp3: the flames lick out of the MOUTH (they burned inside the stone, where nobody saw them)
        local x, y, z = at((math.random() - 0.5) * 4, new and M.MOUTH or -9, new and 3 or 4) -- cpfxp3
        M.fx[#M.fx + 1] = { kind = "puff", x = x, y = y, z = z, vy = new and 7 or 14, t = 0, life = 0.6, col = { 1, 0.55, 0.15 }, size = new and 2.3 or 4.5, add = true } -- cpfxp3
        if new and math.random() < 0.3 then M.fx[#M.fx + 1] = { kind = "chip", x = x, y = y + 2, z = z, vx = (math.random() - 0.5) * 14, vy = 26 + math.random() * 16, vz = (math.random() - 0.5) * 14, t = 0, life = 0.55, col = { 1, 0.7, 0.3 }, size = 0.8, add = true } end -- cpfxp3: a spark
        local cx, cy, cz = at(0, 2, rec.bd.h + 2)
        M.fx[#M.fx + 1] = { kind = "puff", x = cx, y = cy, z = cz, vy = 16, vx = 3, t = 0, life = 2.2, col = { 0.35, 0.33, 0.32 }, size = 7, grow = 1.8 }
      elseif mc.fx == "water" then
        local x, y, z = at(-24 + (math.random() - 0.5) * 18, (math.random() - 0.5) * 6, 4 + math.random() * 18)
        M.fx[#M.fx + 1] = { kind = "chip", x = x, y = y, z = z, vx = (math.random() - 0.5) * 20, vy = 20, vz = (math.random() - 0.5) * 20, t = 0, life = 0.6, col = { 0.6, 0.8, 1 }, size = 2.6, add = true }
        if require("src.colosseum.plus.fx.FieldFx").on() then -- cpfxp3: more, smaller drops off the paddles and a breath of spray at the trough (one large drop at a time)
          M.fx[#M.fx].size = 1.5
          for _ = 1, 3 do
            local x2, y2, z2 = at(-24 + (math.random() - 0.5) * 18, (math.random() - 0.5) * 6, 4 + math.random() * 18)
            M.fx[#M.fx + 1] = { kind = "chip", x = x2, y = y2, z = z2, vx = (math.random() - 0.5) * 24, vy = 12 + math.random() * 16, vz = (math.random() - 0.5) * 24, t = 0, life = 0.55, col = { 0.6, 0.8, 1 }, size = 0.8 + math.random() * 0.7, add = true }
          end
          local x3, y3, z3 = at(-24 + (math.random() - 0.5) * 16, (math.random() - 0.5) * 6, 3)
          M.fx[#M.fx + 1] = { kind = "puff", x = x3, y = y3, z = z3, vy = 5, t = 0, life = 0.9, col = { 0.85, 0.93, 1 }, size = 6 }
        end -- cpfxp3
      elseif mc.fx == "spark" then
        for _, sgn in ipairs({ -1, 1 }) do
          local x, y, z = at(-9, sgn * 4, 17)
          M.fx[#M.fx + 1] = { kind = "puff", x = x, y = y, z = z, vy = 0, t = 0, life = 0.18, col = { 1, 0.95, 0.4 }, size = 5 + math.random() * 4, add = true }
        end
        local x, y, z = at(-9, (math.random() - 0.5) * 8, 17)
        M.fx[#M.fx + 1] = { kind = "chip", x = x, y = y, z = z, vx = (math.random() - 0.5) * 40, vy = 30, vz = (math.random() - 0.5) * 40, t = 0, life = 0.4, col = { 1, 1, 0.6 }, size = 1.6, add = true }
      elseif mc.fx == "dust" then
        local x, y, z = at(0, -6, 10)
        M.fx[#M.fx + 1] = { kind = "puff", x = x, y = y, z = z, vy = 6, t = 0, life = 1, col = { 0.85, 0.75, 0.55 }, size = 4 }
      elseif mc.fx == "leaf" and math.random() < 0.3 then
        local x, y, z = at((math.random() - 0.5) * 18, (math.random() - 0.5) * 10, 6)
        M.fx[#M.fx + 1] = { kind = "chip", x = x, y = y, z = z, vx = 0, vy = 12, vz = 0, t = 0, life = 0.8, col = { 0.5, 0.85, 0.4 }, size = 2 }
      end
    end
    -- powered pieces: the radio's notes
    if rec.bd.id == "radio" and rec.radio and pw.on[n] and math.random() < 0.25 then
      M.fx[#M.fx + 1] = { kind = "text", x = rec.x + (math.random() - 0.5) * 6, y = rec.y + 14, z = rec.z, t = 0, life = 1.4, text = "~", col = { 0.6, 0.9, 1 } }
    end
  end
end

function M.tick(session, f, dt)
  if not M.ON then return end
  pcall(M.install2, session)
  do local okV, eV = pcall(function() require("src.colosseum.plus.outpost.OutpostVisit").tick(f, dt) end); if not okV then M.lastError = "visit " .. tostring(eV) end end -- build5: online - other players' bases on this road, your base to the hub, the hub queue
  pcall(function() require("src.colosseum.plus.outpost.OutpostProgress").tick(dt) end)
  local st = M.road(f)
  if st ~= M.st then
    M.reset()
    local DNw = package.loaded["src.colosseum.plus.outpost.DecorNodes1"] or select(2, pcall(require, "src.colosseum.plus.outpost.DecorNodes1")) -- cpres1: every land road grows decor nodes
    if st and (M.buildable(st) or (D.NODE_ROOMS and D.NODE_ROOMS[M.roomName(st) or ""]) or (type(DNw) == "table" and DNw.wants(st))) and st.decor then -- build3: + gather-only roads (R13)
      M.st = st
      local ok, err = pcall(function() M.buildNodes(st, f); M.buildBase(st, f) end)
      if not ok then M.stats.errors = M.stats.errors + 1; M.lastError = tostring(err); log("build: " .. tostring(err)) end
      log(("road %s: %d nodes, %d pieces"):format(tostring(M.roomName(st)), #M.nodes, M.stats.pieces))
    end
  end
  M.stepT = (M.stepT or 0) + dt
  if M.stepT >= M.STEP_EVERY then M.stepT = 0; pcall(M.stepMachines) end
  if not M.st then -- build3: a throw out on a road without an outpost field (a throw target: CAMP r2) keeps flying
    local Th = package.loaded["src.colosseum.plus.outpost.OutpostThrow"]
    if Th and Th.out then pcall(Th.tick, f, dt); pcall(M.tickFx, dt) end
    pcall(M.rmbTick, f)
    return
  end
  -- regrow
  M.regrowT = (M.regrowT or 0) + dt
  if M.regrowT > 2 then
    M.regrowT = 0
    local o, now = M.state(), M.now()
    for _, n in ipairs(M.nodes) do if n.spent then local _, sp = S.nodeState(o, n.id, n.kind, now); if not sp then M.showNode(n, false) end end end
  end
  do local DN = package.loaded["src.colosseum.plus.outpost.DecorNodes1"]; if DN then local okT, eT = pcall(DN.tick, M, f, dt); if not okT then M.lastError = "decor nodes " .. tostring(eT) end end end -- cpres1: worked decor pieces shake / shrink (outpost/DecorNodes1)
  local oN, nowN = M.state(), M.now()
  for _, n in ipairs(M.nodes) do
    if n.actor then
      n.actor.hidden = n.actor.obHide and "outpost" or nil
      local sx = 0
      if n.shake then
        n.shake = n.shake - dt
        sx = sin(n.shake * 70) * 1.2 * max(0, n.shake) * 3
        if n.shake <= 0 then n.shake = nil; sx = 0 end
      end
      -- user 2026-12-22: a node SHRINKS as it is worked (100 % -> 35 % at its last hit, a squash on each hit) and grows
      -- back when it regrows; its size follows the saved hits (the same after a reload)
      local def = D.NODES[n.kind]
      local left = S.nodeState(oN, n.id, n.kind, nowN)
      local want = 0.35 + 0.65 * (left / def.hits)
      n.sc = n.sc or want
      n.sc = n.sc + (want - n.sc) * min(1, dt * (want > n.sc and 1.5 or 10))
      local k = max(0, n.shake or 0) / 0.35
      local sy, sxz = n.sc * (1 - 0.22 * k), n.sc * (1 + 0.12 * k)
      local a = n.actor
      -- droid602: a node at rest keeps its matrix (four tables a node a frame were made: 88 KB a frame on ROAD R1)
      local k6, x6, y6, r6 = n.w602, n.x + sx, n.baseY or a.y, a.facing or 0
      if not (k6 and k6[1] == sxz and k6[2] == sy and k6[3] == x6 and k6[4] == y6 and k6[5] == n.z and k6[6] == r6) then
        local W0 = S.matrix({ sx = sxz, sy = sy, sz = sxz }, x6, y6, n.z, r6)
        k6 = { sxz, sy, x6, y6, n.z, r6, function() return W0 end }
        n.w602 = k6
      end
      a.world = k6[7]
      if n.mark then n.mark.world = a.world; n.mark.hidden = n.mark.obHide and "outpost" or nil end -- build3: the ribbon shrinks / shakes with its tree
      n.scale = n.sc
    end
    if n.spentActor then n.spentActor.hidden = n.spentActor.obHide and "outpost" or nil end
    do local N17 = package.loaded["src.colosseum.plus.outpost.OutpostNodes17"]; local cf = f and f.camTarget; if N17 and N17.CULL and cf and n.x then local R = N17.reach(M.st); if (n.x - cf[1]) ^ 2 + (n.z - cf[3]) ^ 2 > R * R then if n.actor then n.actor.hidden = "far" end; if n.mark then n.mark.hidden = "far" end; if n.spentActor then n.spentActor.hidden = "far" end end end end -- build17: nodes past their reach are not drawn (the line above re-showed them every frame over RoadDecor.update's own cull; outpost/OutpostNodes17.reach)
  end
  pcall(function() require("src.colosseum.plus.outpost.OutpostChunks").update(M.pieces) end)
  do local okT, eT = pcall(require("src.colosseum.plus.outpost.OutpostTools").tick, f, dt); if not okT then M.lastError = "tools " .. tostring(eT) end end
  do local okT, eT = pcall(require("src.colosseum.plus.outpost.OutpostThrow").tick, f, dt); if not okT then M.lastError = "throw " .. tostring(eT) end end
  pcall(M.tickPower)
  pcall(M.tickWorkers, f, dt)
  pcall(M.machineFx, dt)
  M.tickFx(dt)
  local Menu = package.loaded["src.colosseum.plus.outpost.OutpostMenu"]
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  if Pl and Pl.active() then pcall(Pl.tick, f, dt) end
  pcall(M.tick3, f, dt) -- build3: the editor, the multi-storey walk, the right-drag camera, the basement view
  if not package.loaded["src.colosseum.plus.outpost.OutpostPit"] then pcall(require, "src.colosseum.plus.outpost.OutpostPit") end -- build4: (RoadPatch draws it once loaded)
  do local okD, eD = pcall(require("src.colosseum.plus.outpost.OutpostDoor").tick, f, dt, M.pieces, package.loaded["src.colosseum.plus.outpost.OutpostEditor"] and package.loaded["src.colosseum.plus.outpost.OutpostEditor"].active()); if not okD then M.lastError = "door " .. tostring(eD) end end -- build4: the doors swing
  do local okW, eW = pcall(require("src.colosseum.plus.outpost.OutpostDoor14").tick, f, dt, M.st); if not okW then M.lastError = "door14 " .. tostring(eW) end end -- build14: the leaves collide; WARP doors take Wes into their rooms and out (outpost/OutpostDoor14)
  local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
  local busy = (Menu and Menu.isOpen()) or (Pl and Pl.active()) or M.quietField(f) or (Ed3 and Ed3.active())
  M.target = (not busy) and M.pick(f) or nil
end

-- ---- drawing ----------------------------------------------------------------------------------------------------------------
-- (RoadPatch.draw3d's "-- build1" line, inside the field's 3D pass)
function M.draw3d(st, f, vp, view, opts)
  if not M.st or st ~= M.st then -- build3: the ball / the thrown POKeMON on any road (throw targets)
    local Th = package.loaded["src.colosseum.plus.outpost.OutpostThrow"]
    if Th and Th.out then pcall(Th.draw3d, f, vp, view, opts) end
    return
  end
  pcall(function() require("src.colosseum.plus.outpost.OutpostChunks").draw(f, vp, view, opts) end)
  local F = require("src.colosseum.follow.Follow")
  for _, w in pairs(M.workers) do if w.fo.body and w.fo.x then pcall(F.drawFollower, f, w.fo, vp, view, opts) end end
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  if Pl and Pl.active() then pcall(Pl.draw3d, f, vp, view, opts) end
  do local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]; if Ed3 and Ed3.active() then pcall(Ed3.draw3d, f, vp, view, opts) end end -- build3: the editor's ghosts / previews
  pcall(require("src.colosseum.plus.outpost.OutpostTools").draw3d, f, vp, view, opts) -- build2: the tool in hand
  pcall(require("src.colosseum.plus.outpost.OutpostThrow").draw3d, f, vp, view, opts) -- build2: the ball, the thrown POKeMON
  do local V = package.loaded["src.colosseum.plus.outpost.OutpostVisit"]; if V and V.draw3d then local okG, eG = pcall(V.draw3d, f, vp, view, opts); if not okG then M.lastError = "ghost " .. tostring(eG) end end end -- build6: other players' bases as ghosts (outpost/OutpostGhost) (obase3: + opts, the solid bases' batches)
  -- billboards: power glows, fire, smoke, chips
  local G = love.graphics
  G.push("all")
  G.setDepthMode("lequal", false)
  local pw = M.powerNow
  local night = 0
  do local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; local okC, mins = pcall(RP.clockMinutes); if okC and mins then local h = mins / 60; night = (h < 6 or h > 19) and 1 or ((h < 7.5 or h > 17.5) and 0.5 or 0) end end
  for n, rec in pairs(M.pieces) do
    if rec.x and pw and pw.on[n] then
      local r = rad((rec.p.r or 0) * 90)
      local function at(sx, sz, sy)
        local lx, lz = rec.p.x + sx * cos(r) + sz * sin(r), rec.p.z - sx * sin(r) + sz * cos(r)
        local wx, wz = M.st.frame:toWorld(lx, lz)
        return wx, rec.y + sy, wz
      end
      local id = rec.bd.id
      local fl = 0.9 + 0.1 * sin(love.timer.getTime() * 7 + n)
      if id == "lamp" then local x, y, z = at(6, 0, 17.4); F.billboard(vp, x, y, z, 9 + night * 16, 1, 0.85, 0.5, 0.75 * fl, true); F.billboard(vp, x, y, z, 3.5, 1, 1, 0.85, 1, true)
      elseif id == "pc" then local x, y, z = at(0, -5.2, 13.2); F.billboard(vp, x, y, z, 7, 0.35, 0.9, 1, 0.65 * fl, true)
      elseif id == "cooler" then local x, y, z = at(-6, -6.8, 18.5); F.billboard(vp, x, y, z, 3.5, 0.4, 1, 0.5, 0.9, true)
      elseif id == "sign" then local x, y, z = at(0, -2, 15.3); F.billboard(vp, x, y, z, 6 + night * 6, 1, 0.9, 0.6, 0.7, true)
      elseif id == "radio" and rec.radio then local x, y, z = at(0, -3, 10.2); F.billboard(vp, x, y, z, 3, 1, 0.7, 0.3, 0.9, true) end
    end
  end
  local FX9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp2: machines' fire, smoke, sparks, drops, dust, hits: real pictures, one draw (each was a dot with its own draw)
  if FX9.on() then FX9.list(M.fx) end -- cpfxp2
  for _, e in ipairs(FX9.on() and FX9.NONE or M.fx) do -- cpfxp2 (was ipairs(M.fx))
    if e.kind == "chip" or e.kind == "puff" then
      local k = e.t / e.life
      local a = (e.kind == "puff") and (1 - k) * 0.8 or (1 - k)
      local size = (e.size or 3) * (1 + (e.grow or 0) * k)
      F.billboard(vp, e.x, e.y, e.z, size, e.col[1], e.col[2], e.col[3], a, e.add)
    end
  end
  G.pop()
  M.vp = vp -- (build3: before the basement view - the editor's rays need this frame's camera)
  pcall(M.basementView, f, vp, view, opts) -- build3: the X-RAY of a basement (the editor on a basement level, Wes below ground)
  M.stats.draws = M.stats.draws + 1
  M.vp = vp
end

local function project(f, x, y, z)
  local vp = M.vp
  if not vp then return nil end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 0.05 then return nil end
  local L = f:layout()
  return L.view.x + (cx / cw * 0.5 + 0.5) * L.view.w, L.view.y + (0.5 - cy / cw * 0.5) * L.view.h
end
M.project = project

M.font = nil
function M.uiFont(size)
  M.fonts = M.fonts or {}
  local k = floor(size)
  if not M.fonts[k] then local ok, ft = pcall(love.graphics.newFont, k); M.fonts[k] = ok and ft or love.graphics.getFont() end
  return M.fonts[k]
end

-- the HUD (PlusBoot S:draw's "-- build1" line): floating texts, the OUTPOST chip, the menu / placement overlays
function M.draw(session)
  if not M.ON then return end
  local f = session and session.field and session.field:field()
  if not (f and M.st and M.road(f) == M.st) then return end
  pcall(function() require("src.colosseum.plus.outpost.OutpostDoor14").draw2d(f) end) -- build14: the warp doors' fade to black
  if f.battle or (f.events and f.events.phase) then return end -- (nothing of the outpost over a battle or a fade)
  local G = love.graphics
  local L = f:layout()
  local sc = max(0.8, min(2, L.view.h / 600))
  G.push("all")
  local ft = M.uiFont(15 * sc)
  G.setFont(ft)
  for _, e in ipairs(M.fx) do
    if e.kind == "text" then
      local sx, sy = project(f, e.x, e.y + e.t * 12, e.z)
      if sx then
        local a = min(1, (e.life - e.t) / 0.4)
        local tw = ft:getWidth(e.text)
        G.setColor(0, 0, 0, 0.6 * a); G.print(e.text, sx - tw / 2 + 1.5, sy + 1.5)
        G.setColor(e.col[1], e.col[2], e.col[3], a); G.print(e.text, sx - tw / 2, sy)
      end
    end
  end
  -- machine status tags over machines near Wes
  local o = M.state()
  local base = o and S.base(o, M.roomName(M.st))
  local p = f.player
  for n, rec in pairs(M.pieces) do
    local m = base and base.machines[n]
    if m and rec.x and (rec.x - p.x) ^ 2 + (rec.z - p.z) ^ 2 < 160 * 160 then
      local sx, sy = project(f, rec.x, rec.y + rec.bd.h + 14, rec.z)
      if sx then
        local Menu = require("src.colosseum.plus.outpost.OutpostMenu")
        Menu.machineTag(G, sx, sy, sc, rec, m, base)
      end
    end
  end
  G.pop()
  do local V = package.loaded["src.colosseum.plus.outpost.OutpostVisit"]; if V then local okV, eV = pcall(V.draw, f, L, sc); if not okV then M.lastError = "visit " .. tostring(eV) end end end -- build5: the visited bases' markers + window
  local Menu = require("src.colosseum.plus.outpost.OutpostMenu")
  do local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]; if Ed3 and Ed3.active() then local okE, eE = pcall(Ed3.draw, f, L, sc); if not okE then M.lastError = "editor " .. tostring(eE) end; pcall(M.drawPopups, f, L, sc); pcall(require("src.colosseum.plus.outpost.OutpostMade1").draw, f, L, sc); do local K = package.loaded["src.colosseum.plus.outpost.OutpostOsk"]; if K and K.active() then pcall(K.draw, f, L, sc) end end; return end end -- build3: the editor's own HUD -- build5: + the on-screen keyboard -- cpopux1: + the BUILT toasts
  local hudMenu = require("src.colosseum.plus.ux.HudBlock").up(f) -- hud2: a full-screen menu (the BACK pause menu, bag, shop, + panels) is up
  if hudMenu then Menu.chipRect = nil else pcall(Menu.drawChip, f, L, sc) end -- hud2
  do -- build2: the tool / POKeMON chips, USE / THROW, the XP / level / mission popups
    local Plq = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
    if not hudMenu and not Menu.isOpen() and not (Plq and Plq.active()) and M.st.mode ~= "ride" and not (f.events and (f.events.box or f.events.choiceBox)) then -- csys4: not over a message / choice box (the camp's "...sent to the PC." line was half under the POKeMON chip) -- hud2: nor under a full-screen menu
      pcall(require("src.colosseum.plus.outpost.OutpostTools").draw, f, L, sc)
      pcall(require("src.colosseum.plus.outpost.OutpostThrow").draw, f, L, sc)
    else -- hud2: hidden = no tap targets left behind (a tap on the menu never throws / swings)
      local T0, Th0 = require("src.colosseum.plus.outpost.OutpostTools"), require("src.colosseum.plus.outpost.OutpostThrow")
      T0.useRect, T0.chipRect, Th0.throwRect, Th0.chipRect = nil, nil, nil, nil
    end
    pcall(M.drawPopups, f, L, sc)
  end
  local Pl = package.loaded["src.colosseum.plus.outpost.OutpostPlace"]
  if Pl and Pl.active() then local ok, err = pcall(Pl.draw, f, L, sc); if not ok then M.lastError = tostring(err) end end
  if Menu.isOpen() then local ok, err = pcall(Menu.draw, f, L, sc); if not ok then M.lastError = tostring(err) end end
  pcall(require("src.colosseum.plus.outpost.OutpostMade1").draw, f, L, sc) -- cpopux1: the MADE / BUILT toasts, over the menu
end

-- build2: the popups (OutpostProgress.popups): "+n XP" over Wes's head, LEVEL UP and MISSION COMPLETE banners
function M.drawPopups(f, L, sc)
  local P = require("src.colosseum.plus.outpost.OutpostProgress")
  if P.levelSound then P.levelSound = nil; sound(f, 0x3CA) end
  local G = love.graphics
  local banner = 0
  G.push("all")
  for _, p in ipairs(P.popups) do
    local a = math.min(1, (p.life - p.t) / 0.4, p.t / 0.12)
    if p.kind == "xp" then
      local pl = f.player
      local sx, sy = M.project(f, pl.x, pl.y + 30 + p.t * 10, pl.z)
      if sx then
        local ft = M.uiFont(16 * sc); G.setFont(ft)
        local tw = ft:getWidth(p.text)
        G.setColor(0, 0, 0, 0.6 * a); G.print(p.text, sx - tw / 2 + 1.5, sy + 1.5)
        G.setColor(0.65, 0.85, 1, a); G.print(p.text, sx - tw / 2, sy)
      end
    else
      local ft = M.uiFont((p.kind == "level" and 26 or 19) * sc); G.setFont(ft)
      local w = math.min(L.view.w - 40, ft:getWidth(p.text) + 60 * sc)
      local x, y = L.view.x + (L.view.w - w) / 2, L.view.y + L.view.h * 0.22 + banner * 54 * sc
      local pop = 1 + 0.15 * math.max(0, 1 - p.t / 0.25)
      do -- build3: the banner in the game's window and font
        local Sk = require("src.colosseum.plus.outpost.OutpostSkin")
        G.setColor(1, 1, 1, a)
        Sk.window(f, x - (pop - 1) * w / 2, y, w * pop, 44 * sc)
        Sk.text(f, p.text, x, y + (44 * sc - Sk.lineH(f, sc)) / 2, { scale = sc, align = "center", w = w, color = p.kind == "level" and { 1, 0.86, 0.35, a } or { 0.55, 1, 0.7, a } })
      end
      banner = banner + 1
    end
  end
  G.pop()
end

-- ---- input (PlusBoot's "-- build1" lines; true = taken) ----------------------------------------------------------------------
local function fieldOf(session) return session and session.field and session.field:field() end
local function quietField(f)
  local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]
  if SC and SC.holds then local okH, h = pcall(SC.holds, f); if okH and h then return true end end -- (a scene / a road tour holds the field)
  do local okB, HB = pcall(require, "src.colosseum.plus.ux.HudBlock"); if okB and HB.foreign(f) then return true end end -- hud2: the pause (BACK) menu / bag / shop / a + panel is up: no THROW / USE / keys under it
  return (f.battle or (f.events and (f.events.phase or f.events.box or f.events.choiceBox))) and true or false
end
M.quietField = quietField
-- build7: Wes on foot within the bike's get-on reach (RoadPatch.GET_ON_DIST, plus a little slack so a press at the edge
-- never opens the menu instead) on a road that has a bike
M.BIKE_SLACK = 6
function M.nearBike(f)
  local st = M.st
  if not (st and f and st.f == f and st.mode ~= "ride" and st.x and st.z and f.player) then return false end
  if st.segDef and st.segDef.bike == false then return false end
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local reach = ((RP and RP.GET_ON_DIST) or 24) + M.BIKE_SLACK
  local dx, dz = f.player.x - st.x, f.player.z - st.z
  return dx * dx + dz * dz <= reach * reach
end

function M.keypressed(session, key)
  if M.ON and not M.st and key == "b" then local f0 = fieldOf(session); if f0 and M.road(f0) and not quietField(f0) then return require("src.colosseum.plus.outpost.OutpostThrow").request(f0, "key") end end -- build3: throw targets on any road
  if not (M.ON and M.st) then return false end
  local f = fieldOf(session)
  if not (f and M.road(f) == M.st) then return false end
  local Menu = require("src.colosseum.plus.outpost.OutpostMenu")
  local Pl = require("src.colosseum.plus.outpost.OutpostPlace")
  do local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]; if Ed3 and Ed3.active() then return Ed3.key(f, key) end end -- build3
  do local V = package.loaded["src.colosseum.plus.outpost.OutpostVisit"]; if V and V.menu then return V.input(f, "key", key) end end -- build5
  do local R14 = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"]; if R14 and R14.input and (R14.panel or (R14.canPanel(f) and not Menu.isOpen() and not Pl.active())) and R14.input(f, "key", key) then return true end end -- build14: the ROOM SIZE panel inside your own room
  if Menu.isOpen() then return Menu.key(f, key) end
  if Pl.active() then return Pl.key(f, key) end
  if key == "u" and not quietField(f) and M.st.mode ~= "ride" then Menu.open(f, {}); return true end
  if quietField(f) or M.st.mode == "ride" then return false end
  if key == "t" then require("src.colosseum.plus.outpost.OutpostTools").cycle(f); return true end -- build2: the tool pick
  if key == "g" then require("src.colosseum.plus.outpost.OutpostThrow").cycle(f); return true end -- build2: the POKeMON to throw
  if key == "b" then return require("src.colosseum.plus.outpost.OutpostThrow").request(f, "key") end -- build2: throw / recall
  return false
end

function M.gamepadpressed(session, b)
  if M.ON and not M.st and b == "leftshoulder" then local f0 = fieldOf(session); if f0 and M.road(f0) and not quietField(f0) then return require("src.colosseum.plus.outpost.OutpostThrow").request(f0, "pad") end end -- build3: throw targets on any road
  if not (M.ON and M.st) then return false end
  local f = fieldOf(session)
  if not (f and M.road(f) == M.st) then return false end
  local Menu = require("src.colosseum.plus.outpost.OutpostMenu")
  local Pl = require("src.colosseum.plus.outpost.OutpostPlace")
  do local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]; if Ed3 and Ed3.active() then return Ed3.padPress(f, b) end end -- build3
  do local V = package.loaded["src.colosseum.plus.outpost.OutpostVisit"]; if V and V.menu then return V.input(f, "pad", b) end end -- build5
  do local R14 = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"]; if R14 and R14.input and (R14.panel or (R14.canPanel(f) and not Menu.isOpen() and not Pl.active())) and R14.input(f, "pad", b) then return true end end -- build14: the ROOM SIZE panel inside your own room
  if Menu.isOpen() then return Menu.pad(f, b) end
  if Pl.active() then return Pl.pad(f, b) end
  local okB, Field = pcall(require, "src.colosseum.field.Field")
  local bar = okB and Field and Field.barShown
  if b == "x" and M.nearBike(f) then return false end -- build7: X next to the parked bike = get on (RoadPatch polls X), never the build menu
  if b == "x" and not bar and not quietField(f) and M.st.mode ~= "ride" then Menu.open(f, {}); return true end
  if bar or quietField(f) or M.st.mode == "ride" then return false end
  if b == "rightshoulder" then return require("src.colosseum.plus.outpost.OutpostTools").request(f, "pad") end -- build2: RB swings
  if b == "leftshoulder" then return require("src.colosseum.plus.outpost.OutpostThrow").request(f, "pad") end -- build2: LB throws / recalls
  if b == "rightstick" then require("src.colosseum.plus.outpost.OutpostTools").cycle(f); return true end
  return false
end

function M.touchpressed(session, id, x, y)
  if not (M.ON and M.st) then return false end
  local f = fieldOf(session)
  if not (f and M.road(f) == M.st) then return false end
  local Menu = require("src.colosseum.plus.outpost.OutpostMenu")
  local Pl = require("src.colosseum.plus.outpost.OutpostPlace")
  do local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]; if Ed3 and Ed3.active() then return Ed3.press(f, id, x, y) end end -- build3
  do local V = package.loaded["src.colosseum.plus.outpost.OutpostVisit"]; if V and V.menu then return V.input(f, "touch", id, x, y) end end -- build5
  do local R14 = package.loaded["src.colosseum.plus.outpost.OutpostDoor14"]; if R14 and R14.input and (R14.panel or (R14.canPanel(f) and not Menu.isOpen() and not Pl.active())) and R14.input(f, "touch", id, x, y) then return true end end -- build14: the ROOM SIZE panel inside your own room
  if Menu.isOpen() then return Menu.touch(f, x, y) end
  if Pl.active() then return Pl.touch(f, x, y) end
  if Menu.chipRect and M.st.mode ~= "ride" and not quietField(f) then
    local r = Menu.chipRect
    if x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] then Menu.open(f, {}); return true end
  end
  if M.st.mode == "ride" or quietField(f) then return false end
  -- build2: the USE / THROW buttons and the two chips (touch or a left click on them), then a LEFT CLICK on the field
  -- with a node in front = a swing (the mouse arrives here as id "mouse")
  local T, Th = require("src.colosseum.plus.outpost.OutpostTools"), require("src.colosseum.plus.outpost.OutpostThrow")
  local function inR(r) return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] end
  if inR(T.useRect) then return T.request(f, id == "mouse" and "mouse" or "touch") end
  if inR(Th.throwRect) then return Th.request(f, id == "mouse" and "mouse" or "touch") end
  if inR(T.chipRect) then T.cycle(f); return true end
  if inR(Th.chipRect) then Th.cycle(f); return true end
  if id == "mouse" and T.nodeTarget() then return T.request(f, "mouse") end
  return false
end

-- build2: the right mouse button (main.lua hands mouse buttons to the host's mouseButton: the + field had none) = THROW /
-- RECALL; the session's modules installed once (the progress callbacks, the skeleton pose wrap)
function M.install2(session)
  if M._inst2 == session then return end
  M._inst2 = session
  require("src.colosseum.plus.outpost.OutpostProgress").install()
  require("src.colosseum.plus.outpost.OutpostRig").install()
  local h = session and session.host
  if h and not h._outpost2 then
    h._outpost2 = true
    local orig = h.mouseButton
    -- build3 (r2 review e): a RIGHT CLICK throws / recalls on RELEASE, a right-button DRAG turns the camera (M.tick3); in
    -- the editor the buttons are the editor's
    h.mouseButton = function(self, button, down, ...)
      if self.plus == session then
        local f = fieldOf(session)
        local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
        if f and Ed3 and Ed3.active() then local okE, took = pcall(Ed3.mouseButton, f, button, down); if okE and took then return end end
        if button == 2 and f and M.road(f) and (M.road(f) == M.st or not M.st) and M.road(f).mode ~= "ride" and not quietField(f) then -- build3: (+ roads without an outpost field: throw targets)
          local Menu = require("src.colosseum.plus.outpost.OutpostMenu")
          local Pl = require("src.colosseum.plus.outpost.OutpostPlace")
          if not (Menu.isOpen() or Pl.active()) then
            if down then
              local okP, mx, my = pcall(love.mouse.getPosition)
              M.rmb = { x = okP and mx or 0, y = okP and my or 0, lx = okP and mx or 0, ly = okP and my or 0, moved = 0, t = love.timer.getTime() }
              return
            elseif M.rmb then
              local r = M.rmb
              M.rmb = nil
              M.stats.rmbDrag = (M.stats.rmbDrag or 0) + (r.moved >= M.RMB_DRAG and 1 or 0)
              if r.moved < M.RMB_DRAG then
                local ok, took = pcall(require("src.colosseum.plus.outpost.OutpostThrow").request, f, "mouse")
                M.stats.rmbClick = (M.stats.rmbClick or 0) + 1
                if ok and took then return end
              else return end
            end
          end
        end
      end
      if orig then return orig(self, button, down, ...) end
    end
    -- build3: the editor's drags (a finger / the left button), the wheel and the releases
    for _, nm in ipairs({ "touchmoved", "touchreleased", "wheelmoved" }) do
      local o2 = h[nm]
      h[nm] = function(self, a, b, c2, ...)
        local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
        if self.plus == session and Ed3 and Ed3.active() then
          local f = fieldOf(session)
          local okE, took
          if nm == "touchmoved" then okE, took = pcall(Ed3.moved, f, a, b, c2)
          elseif nm == "touchreleased" then okE, took = pcall(Ed3.released, f, a, b, c2)
          else okE, took = pcall(Ed3.wheel, f, b) end
          if okE and took then return end
        end
        local Mn = package.loaded["src.colosseum.plus.outpost.OutpostMenu"]
        if self.plus == session and Mn and Mn.isOpen() then -- build3: the card grids scroll by drag / wheel
          local f = fieldOf(session)
          local okM, took
          if nm == "touchmoved" then okM, took = pcall(Mn.moved, f, a, b, c2) elseif nm == "touchreleased" then okM, took = pcall(Mn.released, f, a, b, c2) else okM, took = pcall(Mn.wheel, f, b) end
          if okM and took and nm ~= "touchreleased" then return end
        end
        if o2 then return o2(self, a, b, c2, ...) end
      end
    end
  end
end
M.RMB_DRAG = 6

-- build3: per frame - the walk index for this road's base, the editor, the right-drag camera, Wes in a basement
function M.tick3(f, dt)
  local st = M.st
  local o = M.state()
  local base = st and o and S.base(o, M.roomName(st))
  local Wk = require("src.colosseum.plus.outpost.OutpostWalk")
  if base then
    if not (Wk.cur and Wk.cur.base == base and Wk.cur.st == st) then Wk.set(st, base, M.datum(st, base)) end
  elseif Wk.cur then Wk.cur = nil end
  if st and st.coll then pcall(function() Wk.install(st); local VS = package.loaded["src.colosseum.plus.outpost.OutpostVisitSolid1"]; if VS and VS.st == st and VS.list and #VS.list > 0 then VS.install(st) end end) end -- build14: re-wrap when another module (JumpBlocks) replaced the collision wrap (BUILD-13's find); no-op when intact
  if st then local okC, eC = pcall(function() require("src.colosseum.plus.outpost.OutpostClear").apply(st, base) end); if not okC then M.lastError = "clear " .. tostring(eC) end end -- build7: a claim clears its plot's grass / shrubs (outpost/OutpostClear)
  local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
  if Ed3 and Ed3.active() then Ed3.tick(f, dt) end
  pcall(function() require("src.colosseum.plus.outpost.OutpostMade1").tick(dt); require("src.colosseum.plus.outpost.OutpostMenu").tick(f, dt) end) -- cpopux1: the MADE toasts; the menu's trigger tabs + still camera
  -- the menus / editor take letter keys (the search box, WASD, hotkeys): the online layer's L / Y / T shortcuts wait
  -- (ColoOnline.fieldFree's f._plusTyping seam)
  do
    local Mn = package.loaded["src.colosseum.plus.outpost.OutpostMenu"]
    local typing = (Mn and Mn.isOpen()) or (Ed3 and Ed3.active())
    if typing then f._plusTyping = true; M._typing = true elseif M._typing then f._plusTyping = nil; M._typing = nil end
  end
  pcall(M.rmbTick, f)
  pcall(M.playCut, f, st, base, Ed3 and Ed3.active())
  -- Wes below ground inside the plot: the basement view
  M.inBasement = false
  if base and f.player then
    local lx, lz = st.frame:toLocal(f.player.x, f.player.z)
    if Wk.inPlot(base, lx, lz, 0) and f.player.y < M.datum(st, base) - 8 then M.inBasement = true end
  end
end
-- build3: INDOORS CUTAWAY in play - Wes inside his building (a piece above his storey covers him): the storeys and roof
-- above his are hidden (and kept out of the chunk bakes) so the camera sees him; checked 4 times a second
function M.playCut(f, st, base, editing)
  if editing then M.cutY = "editor"; return end
  M.cutT = (M.cutT or 0) + 1
  if M.cutT % 15 ~= 0 and M.cutY ~= "editor" then return end
  local E = require("src.colosseum.plus.outpost.OutpostEdit")
  local want
  if base and f.player then
    local lx, lz = st.frame:toLocal(f.player.x, f.player.z)
    local PP = tonumber(base.plot) or D.RULES.plot -- build7 (for build8's bigger claim: base.plot)
    if math.abs(lx - base.x) <= PP and math.abs(lz - base.z) <= PP then
      local wy = f.player.y - M.datum(st, base)
      local L = E.levelOf(base, wy + 8) -- build14: (was wy + 1) the land inside a house a few u under the datum put Wes on the storey BELOW, so the whole house was cut away round him
      local top = E.levelY(base, L) + E.levelDef(base, L) + 0.5
      for _, p in ipairs(base.pieces) do
        if p.dy and p.dy >= top - 3 and not (p.dy >= 2550 and wy < 2400) then -- build14: a room's furniture high in the base's pocket is no storey over Wes outside
          local b = E.bounds(base, { p.n })
          if lx >= b[1] and lx <= b[4] and lz >= b[3] and lz <= b[6] then want = top - 3; break end
        end
      end
    end
  end
  if want == M.cutY then return end
  M.cutY = want
  local CH = require("src.colosseum.plus.outpost.OutpostChunks")
  for _, rec in pairs(M.pieces) do
    local cut = want ~= nil and rec.p.dy ~= nil and rec.p.dy >= want
    if (rec.cut or false) ~= cut then
      rec.cut = cut or nil
      if rec.actor then rec.actor.hidden = cut and "cut" or nil end
      CH.markAt(rec.p.x, rec.p.z)
    end
  end
  M.stats.cut = want
end

-- the right-button drag turns the field camera (r2 review e) - on every road
function M.rmbTick(f)
  local r = M.rmb
  if r then
    local okD, held = pcall(love.mouse.isDown, 2)
    local okP, mx, my = pcall(love.mouse.getPosition)
    if okD and held and okP then
      local dx, dy = mx - r.lx, my - r.ly
      r.moved = r.moved + math.abs(dx) + math.abs(dy)
      if r.moved >= M.RMB_DRAG then
        f.camYaw = (f.camYaw or 0) - dx * 0.008
        f.camPitch = math.max(0.12, math.min(1.35, (f.camPitch or 0.6) + dy * 0.006))
      end
      r.lx, r.ly = mx, my
    elseif love.timer.getTime() - r.t > 2 then M.rmb = nil end
  end
end

-- build3: the BASEMENT X-RAY - with the editor on a basement level, or Wes below ground in his plot, the scene so far is
-- dimmed, the depth cleared, and the base's below-ground pieces drawn again on top (Wes and the people are drawn after this
-- pass by the field, so they stand in it)
function M.basementView(f, vp, view, opts)
  local Ed3 = package.loaded["src.colosseum.plus.outpost.OutpostEditor"]
  local editing = Ed3 and Ed3.active() and Ed3.ed and Ed3.ed.level < 0
  if not (editing or M.inBasement) then return end
  do local Pit = package.loaded["src.colosseum.plus.outpost.OutpostPit"]; if Pit and Pit.drewNow() then M.stats.xray = 0; return end end -- build4: the land is cut (outpost/OutpostPit): the pit is seen as it is, no X-ray
  local G = love.graphics
  G.push("all")
  G.setShader()
  G.origin()
  G.setDepthMode("always", false)
  local cv = G.getCanvas()
  local w, h = G.getDimensions()
  if type(cv) == "userdata" and cv.getWidth then w, h = cv:getWidth(), cv:getHeight() end
  G.setColor(0.05, 0.04, 0.03, 0.62)
  G.rectangle("fill", 0, 0, w, h)
  G.pop()
  G.clear(false, false, true)
  local n = 0
  -- (only what is below the viewer's storey: the floor over the basement would hide Wes)
  local top = math.huge
  local E3 = require("src.colosseum.plus.outpost.OutpostEdit")
  local o3 = M.state()
  local base = o3 and M.st and S.base(o3, M.roomName(M.st))
  if editing and base then local L = Ed3.ed.level; top = E3.levelY(base, L) + E3.levelDef(base, L) - 0.5
  elseif base and f.player then top = f.player.y - M.datum(M.st, base) + 12 end
  for _, rec in pairs(M.pieces) do
    if rec.actor and rec.p.dy and rec.p.dy < -1 and rec.p.dy < top then pcall(rec.actor.draw, rec.actor, vp, view, opts); n = n + 1 end
  end
  if editing then pcall(Ed3.draw3d, f, vp, view, opts) end
  M.stats.xray = n
end
-- build2: the power state each frame for the missions (a lamp lit)
function M.tickPower()
  local pw = M.powerNow
  if not (pw and M.st) then return end
  local lit = 0
  for n, rec in pairs(M.pieces) do if rec.bd.id == "lamp" and pw.on[n] then lit = lit + 1 end end
  if lit > 0 and lit ~= M.litSeen then M.litSeen = lit; require("src.colosseum.plus.outpost.OutpostProgress").event(M.state(), "power", "lamp", lit) end
end

return M
