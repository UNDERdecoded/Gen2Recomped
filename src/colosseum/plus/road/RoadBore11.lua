-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, BUILD round 11 (2026-12-23, tag "-- build11"; user: "add tunnels through the tall walls, caves
-- that don't require warp"): TUNNELS and WALK-IN CAVES bored into a road's canyon walls, seamless (no warp, no room
-- change: the same streamed terrain, collision and camera).
--
--   TUNNEL: a straight bore from the canyon floor through the wall into a HIDDEN HOLLOW behind it (an open-sky bowl
--           at road level, walled in by the plateau, with gathering nodes). Wide enough for the bike (M.HW).
--   CAVE:   a shorter bore ending in a domed dead-end CHAMBER with gathering nodes.
--
-- How (four parts, all original code, no disc data, no .glb):
--   1. PLAN (main thread, RoadPatch.enterSegment's "-- build11" line): M.plan(room) picks the bores of a road
--      deterministically (inside each canyon's interior, alternating sides, clear of stops / flats / pools / rivers /
--      falls / the room's placements / camps / jump sites / ROAD-HM sites / gathering grounds) and writes them to
--      room.segment.bores11 (plain data: the terrain worker gets it with the serialised segment). It also adds their
--      gathering grounds (ids "b11_*") to OutpostData.GROUNDS.
--   2. TERRAIN (pure, Terrain.segment's "-- build11" line; also in the RoadWorker thread): M.install wraps s.offroad
--      to CARVE the slot / hollow / chamber to the road's grade (the slot's sides rise steeper than the field's walkable
--      slope, so they are walls for Wes and the bike), s.offroadKind (a crust floor under the roof) and s.colourVar
--      (the floor darkens under the roof: light falls off from each mouth).
--   3. THE ROCK SHELL (main thread, RoadPatch.draw3d's "-- build11" line): per bore one procedural mesh swept along the
--      bore under the roofed span - rough rock walls + an arched ceiling inside, a LID matching the uncut plateau on
--      top (so from the road the wall reads unbroken), and MOUTH faces filling the wall round the arch at each open end.
--      Rock detail map = the terrain's own (TerrainTex kind 4), tinted with the segment's rock colour.
--   4. CUTAWAY: while Wes is under a roof the ceiling + lid sections near him draw as a faint ghost (no depth write),
--      the low walls stay solid, so the default camera always sees him and the tunnel still reads as a tunnel.
-- Phone budget: one static mesh per bore (~1.5k triangles), drawn only within M.DRAW_R of Wes; no colliders added.

local M = {}
M.ON = true
M.HW = 64          -- slot half width (u): road 56, the bike fits with room
M.CEIL = 96        -- tunnel ceiling over the floor (u)
M.FLOOR = 3        -- floor height over the road's base (relative relief)
M.EDGE = 38        -- flat floor reaches this far past the shell's wall (roadkit1: was 14: the land's 32 u grid rose inside the wall in big green / sand spikes)
M.WALL = 40        -- the slot's side rises over this (u): steeper than FieldCollision's walkable 60 deg
M.HOLLOW_R = 300   -- a tunnel's hidden hollow (radius u)
M.CHAMBER_R = 190  -- a cave's chamber (radius u)
M.DRAW_R = 4200    -- shell draw reach from Wes (u)
M.GHOST_R = 230    -- cutaway reach along the bore round Wes (u)
M.EVERY = 2400     -- bore spacing inside a canyon (u)
M.MAX = 5          -- bores per road
M.stats = { planned = 0, tunnels = 0, caves = 0, meshes = 0, tris = 0, draws = 0, ghost = 0, err = nil, planMs = 0 }

local floor, sqrt, abs, min, max, sin, cos, pi = math.floor, math.sqrt, math.abs, math.min, math.max, math.sin, math.cos, math.pi
local function sstep(e0, e1, x) local t = (x - e0) / (e1 - e0); if t < 0 then t = 0 elseif t > 1 then t = 1 end; return t * t * (3 - 2 * t) end
local function hash(i, seed)
  local h = (i * 73856093 + seed * 19349663) % 2147483647
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
M.hash = hash

-- ---- bore geometry (pure; road-local units) -------------------------------------------------------------------------
-- b = { id, kind, z, side, d0, len, hw, ceil, hr | cr, seed }; s along the bore (0 = the slot's mouth at the wall foot),
-- u across it (road-local z)
function M.su(b, rx0, lx, lz) return (lx - rx0) * b.side - b.d0, lz - b.z end
function M.at(b, rx0, s, u) return rx0 + b.side * (b.d0 + s), b.z + (u or 0) end
-- the hollow's / chamber's centre along s
function M.centreS(b)
  if b.kind == "cave" then return b.len + b.cr * 0.85 end
  return b.len + b.hr * 0.7
end
-- the slot's end along s (a cave's chamber back wall; a tunnel's slot runs into its hollow)
function M.endS(b)
  if b.kind == "cave" then return M.centreS(b) + b.cr end
  return b.len
end
-- the half width at s (the cave's chamber widens round its centre)
function M.width(b, s)
  if s < 0 then return b.hw end
  if b.kind == "cave" then
    local sc = M.centreS(b)
    local w = 0
    local d = s - sc
    if abs(d) < b.cr then w = sqrt(b.cr * b.cr - d * d) end
    if s < sc then w = max(w, b.hw) end
    return w
  end
  return b.hw
end
-- the ceiling over the floor at s (a cave's dome rises with its width)
function M.ceil(b, s)
  if b.kind == "cave" then
    local w = M.width(b, s)
    local k = (w - b.hw) / max(1, b.cr - b.hw)
    if k < 0 then k = 0 end
    return b.ceil * (1 + 0.45 * k)
  end
  return b.ceil
end

-- the carved relief at a road point (h = the land's relative relief there, before the road's base is added)
function M.carve(b, rx0, lx, lz, h)
  local s, u = M.su(b, rx0, lx, lz)
  local sE = M.endS(b)
  local out = h
  if s > -90 and s < sE + 70 then
    local w = (s <= sE) and M.width(b, s) or 0
    local edge = w + M.EDGE
    local t = sstep(edge, edge + M.WALL, abs(u))
    if b.kind == "cave" and s > sE - 4 then t = 1 end
    local ws = sstep(-90, -15, s)
    local tt = max(t, 1 - ws)
    local fm = b.fm or M.FLOOR
    local F = fm + (M.FLOOR - fm) * sstep(20, 260, s) -- (the floor leaves the canyon floor's own height at the mouth and eases to the grade)
    local c = F + (h - F) * tt
    if c < out then out = c end
  end
  if b.kind == "tunnel" then
    local sc = M.centreS(b)
    local ds, du = s - sc, u
    local r = sqrt(ds * ds + du * du)
    local reach = b.hr + 120
    if r < reach then
      local a = math.atan2(du, ds)
      local jag = 18 * sin(a * 3 + b.seed) + 10 * sin(a * 7 + b.seed * 1.7)
      local t = sstep(b.hr + jag, reach + jag, r)
      local F = M.FLOOR + 1 + 3 * sin(ds / 70 + b.seed) * cos(du / 90)
      local c = F + (h - F) * t
      if c < out then out = c end
    end
  end
  return out
end

-- is (lx, lz) on the bore's floor under its roof? -> s, u, w (nil when not)
function M.under(b, rx0, lx, lz, pad)
  local s, u = M.su(b, rx0, lx, lz)
  if not b.r0 then return nil end
  pad = pad or 0
  if s < b.r0 - pad or s > b.r1 + pad then return nil end
  local w = M.width(b, max(0, min(s, M.endS(b))))
  if abs(u) > w + M.EDGE + pad then return nil end
  return s, u, w
end

-- the roofed span [r0, r1] along s: from where the UNCUT land stands a ceiling + 14 over the floor; to the hollow's edge
-- (tunnel) or the back wall (cave). uncutRel(s) = the uncut relative height on the axis at s.
function M.roofSpan(b, uncutRel)
  local need = b.ceil + 14
  local r0 = nil
  for s = 0, M.endS(b), 8 do
    if uncutRel(s) >= need then r0 = s; break end
  end
  if not r0 then return nil end
  local r1 = (b.kind == "cave") and M.endS(b) or (M.centreS(b) - b.hr * 0.98)
  if r1 <= r0 + 60 then return nil end
  return r0, r1
end

-- ---- 1. PLAN ----------------------------------------------------------------------------------------------------------
local function roomKey(seg) return "plus:road_" .. tostring(seg.id or ""):lower() end
M.roomKey = roomKey

-- the keep circles of a road (road-local x, z, r), roadX(z) = the road centre's local x
local function keeps(room, seg, roadX)
  local C = {}
  local function add(x, z, r) if type(x) == "number" and type(z) == "number" then C[#C + 1] = { x, z, r or 200 } end end
  local function addOff(z, off, r) if type(z) == "number" and type(off) == "number" then add(roadX(z) + off, z, r) end end
  -- small placements (people, finds, props, triggers): just their own spot + a stride; doors / obstacles: a wide berth;
  -- wild zones are not kept (a bore inside a zone's area is harmless)
  for _, k in ipairs({ "npcs", "finds", "props", "triggers" }) do
    for _, e in ipairs(room[k] or {}) do add(e.x, e.z, 50 + math.min(120, tonumber(e.r) or 0)) end
  end
  for _, k in ipairs({ "obstacles", "doors" }) do
    for _, e in ipairs(room[k] or {}) do add(e.x, e.z, 220 + (tonumber(e.r) or 0)) end
  end
  for _, e in ipairs(room.buildings or {}) do add(e.x, e.z, 360) end
  for _, e in ipairs(room.entries or {}) do if type(e) == "table" then add(e[1], e[3], 120) end end
  for _, L in ipairs({ room.stops or {}, seg.stops or {} }) do for _, e in ipairs(L) do add(e.x, e.z, (e.r or 200) + 80) end end
  for _, e in ipairs(seg.flats or {}) do add(e.x, e.z, (e.r or 300) + (e.ramp or 400) + 150) end
  for _, e in ipairs(seg.pools or {}) do add(e.x, e.z, (e.r or 150) + (e.flat or 150) + 250) end
  for _, e in ipairs(seg.falls or {}) do add(e.x, e.z, 800) end
  for _, e in ipairs(seg.buildable or {}) do if type(e) == "table" then add(e.x, e.z, (e.r or 200) + 200) end end
  for _, rv in ipairs(seg.rivers or {}) do
    local r = (rv.width or 120) / 2 + (rv.bank or 50) + (rv.valley or 200) + 200
    local P = rv.pts or {}
    for i = 1, #P do
      add(P[i][1], P[i][2], r)
      if P[i + 1] then add((P[i][1] + P[i + 1][1]) / 2, (P[i][2] + P[i + 1][2]) / 2, r) end
    end
  end
  local key = roomKey(seg)
  pcall(function() for _, c in ipairs(require("src.colosseum.plus.enemycamp.CampData").CAMPS or {}) do if c.road == key then addOff(c.z, c.off, 900) end end end)
  pcall(function() local J = require("src.colosseum.plus.jump.JumpSites"); for _, j in ipairs(J.ROADS or {}) do if j.road == key then addOff(j.z, j.off or 0, 500) end end end)
  pcall(function() for _, g in ipairs(require("src.colosseum.plus.road.RoadHm1Sites").GATES or {}) do if g.road == key then addOff(g.z, g.off, 450) end end end)
  -- (gathering grounds are not kept: their nodes find free flat land at run time)
  return C
end
M.keeps = keeps

-- distance from point p to the segment a-b (2D)
local function segDist(px, pz, ax, az, bx, bz)
  local vx, vz = bx - ax, bz - az
  local L2 = vx * vx + vz * vz
  local t = L2 > 0 and ((px - ax) * vx + (pz - az) * vz) / L2 or 0
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  local dx, dz = px - (ax + vx * t), pz - (az + vz * t)
  return sqrt(dx * dx + dz * dz)
end

-- the bores of one road (pure given roadX) -> list
M.why = {}
function M.choose(room, seg, roadX, probeRel)
  local out = {}
  M.why = {}
  local canyons = type(seg.canyons) == "table" and seg.canyons or {}
  local okH16, H16 = pcall(require, "src.colosseum.plus.road.RoadBoreHill16") -- roads16: bores into hills / outcrops too
  if #canyons == 0 and not (okH16 and H16.ON and probeRel) then return out end -- roads16 (was: no canyon, no bores)
  local C = keeps(room, seg, roadX)
  local seed = 0
  for ch in tostring(seg.id or "road"):gmatch(".") do seed = (seed * 31 + ch:byte()) % 100003 end
  local n = 0
  local limX = ((seg.chunks and seg.chunks.x1 or 1) + 1) * 2048 - 400
  local limXn = (seg.chunks and seg.chunks.x0 or -2) * 2048 + 400
  for ci, c in ipairs(canyons) do
    local z0, z1 = tonumber(c[1] or c.z0) or 0, tonumber(c[2] or c.z1) or 0
    local half = tonumber(c.half) or 230
    local margin = (z1 - z0 > 2400) and 700 or 520
    local a, bnd = z0 + margin, z1 - margin
    local z = a + ((bnd - a) % M.EVERY) / 2
    if bnd < a then z, bnd = (z0 + z1) / 2, (z0 + z1) / 2 end
    local i = 0
    while z <= bnd + 1 and n < M.MAX do
      i = i + 1
      local idx = ci * 10 + i
      local kind = ((idx + seed) % 2 == 0) and "tunnel" or "cave"
      if bnd - a < 900 then kind = "cave" end
      local side = (hash(idx, seed) < 0.5) and -1 or 1
      local placed = false
      for _, dz in ipairs({ 0, 260, -260, 520, -520 }) do
        for _, sd in ipairs({ side, -side }) do
          if not placed then
            local zz = z + dz
            if zz >= z0 + margin - 200 and zz <= z1 - margin + 200 then
              local b = { id = "b11_" .. tostring(seg.id or "r"):lower() .. "_" .. idx, kind = kind, z = floor(zz), side = sd,
                d0 = half - 30, hw = M.HW, ceil = M.CEIL, seed = (idx * 7 + seed) % 97 + 1 }
              if kind == "tunnel" then b.len = 170 + 150 + 120; b.hr = M.HOLLOW_R else b.len = 170 + 140; b.cr = M.CHAMBER_R; b.hw = M.HW - 8 end
              local R = (kind == "tunnel") and (b.hr + 120) or (b.cr + 50)
              local sc = M.centreS(b)
              local rx = roadX(zz)
              local ax, az = M.at(b, rx, 0, 0)
              local bx, bz = M.at(b, rx, sc, 0)
              local ok = true
              local fx = rx + sd * (b.d0 + sc + R)
              if fx > limX or fx < limXn then ok = false; M.why[#M.why + 1] = b.id .. " edge" end
              for _, k in ipairs(C) do
                if ok and (segDist(k[1], k[2], ax, az, bx, bz) < k[3] + b.hw or ((k[1] - bx) ^ 2 + (k[2] - bz) ^ 2) < (k[3] + R) ^ 2) then
                  ok = false; M.why[#M.why + 1] = ("%s z%d side%d keep %.0f,%.0f r%.0f"):format(b.id, b.z, sd, k[1], k[2], k[3])
                end
              end
              if ok and probeRel then
                -- the floor's start: the lowest canyon floor between the wall's foot and the slot (a gully there stays walkable)
                local hm = M.FLOOR
                for sv = -30, 140, 10 do hm = math.min(hm, probeRel(M.at(b, rx, sv, 0))) end
                b.fm = floor(math.max(-60, hm))
                -- the wall must really stand there: tall over the slot, beside it, and behind the hollow / chamber
                local top = -1e9
                for sv = 60, 260, 20 do top = math.max(top, probeRel(M.at(b, rx, sv, 0))) end
                local side = math.min(probeRel(M.at(b, rx, 200, b.hw + 110)), probeRel(M.at(b, rx, 200, -(b.hw + 110))))
                local back = probeRel(M.at(b, rx, sc + R + 60, 0))
                local need = b.ceil + 50
                if top < need or side < need or back < 140 then ok = false; M.why[#M.why + 1] = ("%s z%d side%d low wall %.0f/%.0f/%.0f"):format(b.id, b.z, sd, top, side, back) end
              end
              for _, o in ipairs(out) do
                if ok and abs(o.z - b.z) < 900 then ok = false end
              end
              if ok then out[#out + 1] = b; placed = true; n = n + 1 end
            end
          end
        end
      end
      z = z + M.EVERY
    end
  end
  if okH16 and H16.ON and probeRel then pcall(H16.choose, M, room, seg, roadX, probeRel, out, C, seed) end -- roads16: hillside / outcrop bores (road/RoadBoreHill16)
  return out
end

-- the gathering grounds of the bores (OutpostData.GROUNDS rows: z, side, off = the centre's lateral offset)
M.KINDS = { tunnel = { { "ore", "boulders" }, { "clay", "ore" } }, cave = { { "ore", "ore" } } }
function M.grounds(bores)
  local out = {}
  for _, b in ipairs(bores) do
    local sc = M.centreS(b)
    local off = b.d0 + sc
    local rows = M.KINDS[b.kind]
    for i, ks in ipairs(rows) do
      local dz = (#rows > 1) and ((i == 1) and -70 or 70) or 0
      out[#out + 1] = { id = b.id .. "_" .. i, z = b.z + dz, side = b.side, off = floor(off + ((i == 2) and 40 or 0)), kinds = ks, ring = 60, bore11 = b.id }
    end
  end
  return out
end

-- RoadPatch.enterSegment (before Terrain.segment): room = the road room record
function M.plan(room)
  if not M.ON or type(room) ~= "table" or type(room.segment) ~= "table" then return nil end
  local seg = room.segment
  if seg.bores11 then M.keepOut(seg); return seg.bores11 end
  local t0 = os.clock()
  local T = require("src.colosseum.plus.road.Terrain")
  local probe = T.segment(seg) -- (no frame: road units; bores11 not set yet, so nothing is carved)
  local list = M.choose(room, seg, probe.roadX, function(x, z) return probe.heightL(x, z) - probe.base(z) end)
  seg.bores11 = list
  M.stats.planned = #list
  M.stats.tunnels, M.stats.caves = 0, 0
  for _, b in ipairs(list) do if b.kind == "tunnel" then M.stats.tunnels = M.stats.tunnels + 1 else M.stats.caves = M.stats.caves + 1 end end
  pcall(function()
    local D = require("src.colosseum.plus.outpost.OutpostData")
    local key = roomKey(seg)
    if D.GROUNDS then
      D.GROUNDS[key] = D.GROUNDS[key] or {}
      local have = {}
      for _, g in ipairs(D.GROUNDS[key]) do have[g.id] = true end
      for _, g in ipairs(M.grounds(list)) do if not have[g.id] then D.GROUNDS[key][#D.GROUNDS[key] + 1] = g end end
    end
  end)
  M.stats.planMs = floor((os.clock() - t0) * 1000)
  M.keepOut(seg, probe.roadX)
  return list
end

-- the bores' footprints join the segment's keep circles (offroad dressing / shaping keeps off the slot, hollow, chamber).
-- RoadOffroad1.keep rewrites seg.offroadKeep on every enter, so this runs on every plan call.
function M.keepOut(seg, roadX)
  local list = seg.bores11
  if type(list) ~= "table" or #list == 0 then return end
  seg.offroadKeep = seg.offroadKeep or {}
  if seg.offroadKeep.bores11 then return end
  seg.offroadKeep.bores11 = true
  if not roadX then
    local okP, probe = pcall(require("src.colosseum.plus.road.Terrain").segment, seg)
    if not okP then return end
    roadX = probe.roadX
  end
  for _, b in ipairs(list) do
    local rx0 = roadX(b.z)
    local sE = (b.kind == "tunnel") and (M.centreS(b) - b.hr) or M.endS(b)
    for sv = -60, sE, 110 do
      local x, z = M.at(b, rx0, sv, 0)
      seg.offroadKeep[#seg.offroadKeep + 1] = { x, z, M.width(b, max(0, sv)) + 90, bore11 = true }
    end
    if b.kind == "tunnel" then
      local x, z = M.at(b, rx0, M.centreS(b), 0)
      seg.offroadKeep[#seg.offroadKeep + 1] = { x, z, b.hr + 60, bore11 = true }
    end
    if b.k16 then local x, z = M.at(b, rx0, b.k16.cs, 0); seg.offroadKeep[#seg.offroadKeep + 1] = { x, z, max(b.k16.hs, b.k16.W) + 60, bore11 = true } end -- roads16: no dressing on / in the outcrop
  end
end

-- is a road point (local) inside a bore's footprint for DECOR? (RoadBiomeDecor.free / RoadDecor.scatterSpots "-- build11"):
-- the slot + its walls, a cave's whole chamber, a hollow's rim band; a hollow's open floor takes small dressing. The
-- gathering nodes' own test (Outpost.landFree) sets M.nodeOk so they may stand on the floors.
M.nodeOk = false
M.LANE_OUT, M.LANE_W = 460, 20
function M.blocks(seg, x, z, pad)
  if M.nodeOk then return false end
  local list = seg and seg.bores11
  if not list then return false end
  pad = pad or 40
  for _, b in ipairs(list) do
    if abs(z - b.z) < 900 then
      local rx0 = b.rx0 or seg.roadX(b.z)
      local s, u = M.su(b, rx0, x, z)
      local sE = M.endS(b)
      if b.k16 and require("src.colosseum.plus.road.RoadBoreHill16").radius(b, s, u) < 1.08 + pad / max(1, b.k16.hs) then return true end -- roads16: nothing set into the outcrop
      -- roaddress1: the straight way in and out stays free of anything solid (a rock cluster stood in the middle of it before R1's cave at z 5910)
      if s > -M.LANE_OUT and s <= 0 and abs(u) < M.LANE_W + pad then return true end
      if b.kind == "tunnel" and s >= sE and s < sE + M.LANE_OUT and abs(u) < M.LANE_W + pad then return true end
      if s > -100 - pad and s < sE + 40 + pad then
        local w = M.width(b, max(0, min(s, sE)))
        if abs(u) < w + M.EDGE + M.WALL + pad + 20 then return true end
      end
      if b.kind == "tunnel" then
        local ds = s - M.centreS(b)
        local r = sqrt(ds * ds + u * u)
        if r < b.hr + 140 + pad and r > b.hr - 70 - pad then return true end
      end
    end
  end
  return false
end

-- build15: GROUND COVER (RoadOffroad1.coverInstall's per-instance test, terrain worker): no grass / stalk / scrub tufts on
-- a roofed floor (a slot under its roof, a cave's whole chamber) - nothing grows in the dark. A tunnel's open-sky hollow
-- keeps its cover. s = the segment (s.bores11), lx, lz road-local, pad = the tuft's size. -> true = leave it out
function M.coverOff(s, lx, lz, pad)
  local list = s and s.bores11
  if not list then return false end
  if s.bores11Spans0 then pcall(s.bores11Spans0) end
  for _, b in ipairs(list) do
    if b.r0 and abs(lz - b.z) < 900 then
      local rx0 = b.rx0 or (s.roadX and s.roadX(b.z))
      if rx0 then
        if M.under(b, rx0, lx, lz, (pad or 0) + 16) then M.stats.coverOff = (M.stats.coverOff or 0) + 1; return true end
        if b.kind == "cave" then -- (the chamber's whole floor to its back wall, the shell's feet included)
          local sv, u = M.su(b, rx0, lx, lz)
          if sv >= b.r0 - 10 and sv <= M.endS(b) + 30 and abs(u) <= M.width(b, max(0, min(sv, M.endS(b) - 1))) + M.EDGE + M.WALL then M.stats.coverOff = (M.stats.coverOff or 0) + 1; return true end
        end
      end
    end
  end
  return false
end

-- hold a body (local x, z, radius r) inside the bore's walkable floor where the walls stand: the slot under its roof, a
-- cave's chamber, a tunnel's hollow (its rim all round but where the slot comes in) -> x, z, pushed. Bands only (a body
-- far outside, up on the plateau, is never pulled in).
M.HOLD_BAND = 140
function M.hold(b, rx0, x, z, r)
  if not b.r0 then return x, z, false end
  local s, u = M.su(b, rx0, x, z)
  local sE = M.endS(b)
  local lim = function(w) return w + M.EDGE - 4 - (r or 4) end
  -- the hollow first (its rim is a circle)
  if b.kind == "tunnel" then
    local sc = M.centreS(b)
    local ds = s - sc
    local d = sqrt(ds * ds + u * u)
    local R = b.hr - 6 - (r or 4)
    if d > R and d < R + M.HOLD_BAND then
      local inSlot = (s < sc) and abs(u) <= lim(b.hw) and s >= b.r0 - 10
      if not inSlot then
        local k = R / d
        local ns, nu = sc + ds * k, u * k
        -- (a point in the slot's mouth into the hollow stays: the slot's own walls take over there)
        if not (ns < sc and abs(nu) <= lim(b.hw)) then
          local nx, nz = M.at(b, rx0, ns, nu)
          return nx, nz, true
        end
      end
    end
    if d <= R then return x, z, false end
  end
  if s >= b.r0 - 10 and s <= sE then
    local w = M.width(b, max(0, s))
    local L = lim(w)
    if b.kind == "cave" and L < 4 then L = 4 end
    if abs(u) > L and abs(u) < L + M.HOLD_BAND then
      local nx, nz = M.at(b, rx0, s, (u > 0) and L or -L)
      return nx, nz, true
    end
    -- a cave's back wall
    if b.kind == "cave" and s > sE - 10 - (r or 4) and abs(u) < L + M.HOLD_BAND then
      local nx, nz = M.at(b, rx0, sE - 10 - (r or 4), u)
      return nx, nz, true
    end
  elseif b.kind == "cave" and s > sE and s < sE + M.HOLD_BAND and abs(u) < M.width(b, sE - 20) + M.EDGE then
    local nx, nz = M.at(b, rx0, sE - 10 - (r or 4), u)
    return nx, nz, true
  end
  return x, z, false
end

-- build15: the BIKE against a wall (RoadPatch.update's bump line, any wall: a hollow's rim, a rock, a cliff). The old rule
-- halved the speed every frame of contact, so a bike grinding round a tunnel hollow's rim crawled at ~3 u/s for ever and,
-- the turn rate scaling with speed, could not steer away (the BUILD-11 return-trip stall). Now: the speed keeps the share
-- of the move the wall let through (a glancing scrape keeps most of it, head-on still halves it per frame), and a bike
-- pinned at low speed pivots on the steer (as a rider would walk the bars round). -> v
M.PIVOT = 0.7
M.BUMP15 = true -- (false: the old halving, for before / after)
function M.bump(st, ox, oz, tx, tz, px, pz, v, dt, steer, turn)
  if not M.BUMP15 then return v * 0.5 end
  local wx, wz = tx - ox, tz - oz
  local gx, gz = px - ox, pz - oz
  local w2 = wx * wx + wz * wz
  local k = 0
  if w2 > 1e-9 then k = (gx * wx + gz * wz) / w2 end
  if k < 0.5 then k = 0.5 elseif k > 1 then k = 1 end
  v = v * k
  local av = abs(v)
  if steer and steer ~= 0 and av < 60 and turn then
    st.heading = st.heading + steer * turn * (dt or 1 / 60) * M.PIVOT * (1 - av / 60) * (v >= 0 and 1 or -1)
  end
  M.stats.bumps = (M.stats.bumps or 0) + 1
  return v
end

-- ---- 2. TERRAIN (pure; also in the terrain worker) ---------------------------------------------------------------------
M.bypass = false -- (true: the land as if never carved - the shell's lid samples it)
function M.install(s, def, T, fr)
  local list = type(def.bores11) == "table" and def.bores11 or nil
  if not M.ON or not list or #list == 0 then return false end
  s.bores11 = list
  local function rx(b) if not b.rx0 then b.rx0 = s.roadX(b.z) end return b.rx0 end
  local H16 = nil; for _, b in ipairs(list) do if b.k16 then local okH, mod = pcall(require, "src.colosseum.plus.road.RoadBoreHill16"); H16 = okH and mod or nil; break end end -- roads16
  if H16 then s.boreMask = function(x, z) local m = 1; for _, b in ipairs(list) do if b.k16 and abs(z - b.z) < 760 then m = m * H16.mask(M, b, rx(b), x, z) end end; return m end end -- roads16: (RoadBiome's relief)
  local oOff = s.offroad
  s.offroad = function(x, z, h, d, wx, wz)
    if oOff then h = oOff(x, z, h, d, wx, wz) end
    if H16 then for _, b in ipairs(list) do if b.k16 and abs(z - b.z) < 760 then h = H16.raise(b, rx(b), x, z, h) end end end -- roads16: the outcrop round a hillside bore (uncut land)
    if M.bypass then return h end
    for _, b in ipairs(list) do
      if abs(z - b.z) < 700 then h = M.carve(b, rx(b), x, z, h) end
    end
    return h
  end
  -- the roofed spans (lazily: they need the finished land function)
  local function spans()
    if s.bores11Spans then return end
    s.bores11Spans = true
    for _, b in ipairs(list) do
      local r0x = rx(b)
      local function uncut(sv)
        local lx, lz = M.at(b, r0x, sv, 0)
        M.bypass = true
        local ok, h = pcall(s.landL, lx, lz)
        M.bypass = false
        if not ok or not h then return 0 end
        return h - s.base(lz)
      end
      b.r0, b.r1 = M.roofSpan(b, uncut)
    end
  end
  s.bores11Spans0 = spans
  local oKind = s.offroadKind
  s.offroadKind = function(x, z)
    spans()
    for _, b in ipairs(list) do
      if abs(z - b.z) < 700 and M.under(b, rx(b), x, z, 0) then return T.KIND.hardpan end
    end
    if H16 then for _, b in ipairs(list) do if b.k16 and abs(z - b.z) < 760 and H16.rock(b, rx(b), x, z, M) then return T.KIND.rock end end end -- roads16: the outcrop's top is rock
    if oKind then return oKind(x, z) end
    return nil
  end
  -- SOLID WALLS (TerrainCollision.pushWalls' seg.biomePush hook): the slot's sides under the roof, a cave's chamber and a
  -- hollow's rim hold Wes AND the bike (the bike has no slope limit of its own: it would crawl up a rim at full throttle)
  local oPush = s.biomePush
  s.biomePush = function(wx, wz, r)
    local px, pz, pushed = wx, wz, false
    if oPush then local a, b2, c2 = oPush(wx, wz, r); if c2 then px, pz, pushed = a, b2, true end end
    spans()
    local x, z = px, pz
    if fr and fr.toLocal then x, z = fr:toLocal(px, pz) end
    for _, b in ipairs(list) do
      if b.r0 and abs(z - b.z) < 900 then
        local nx, nz, hit = M.hold(b, rx(b), x, z, r or 4)
        if hit then -- (not someone up on the plateau over the walls: only a body on the lower slope is held)
          local okH, hh = pcall(s.heightL, x, z)
          if okH and hh and hh - s.base(z) > M.FLOOR + b.ceil + 20 then hit = false end
        end
        if hit then
          x, z, pushed = nx, nz, true
          M.stats.holds = (M.stats.holds or 0) + 1
        end
      end
    end
    if pushed and fr and fr.toWorld then px, pz = fr:toWorld(x, z) elseif pushed then px, pz = x, z end
    return px, pz, pushed
  end
  local oCol = s.colourVar
  s.colourVar = function(c, wx, wz, here)
    if oCol then c = oCol(c, wx, wz, here) end
    spans()
    local x, z = wx, wz
    if fr and fr.toLocal then x, z = fr:toLocal(wx, wz) end
    for _, b in ipairs(list) do
      if abs(z - b.z) < 700 then
        local sv = M.under(b, rx(b), x, z, 24)
        if sv then
          local dm = min(sv - b.r0, b.r1 - sv)
          if b.kind == "cave" then dm = sv - b.r0 end
          local k = 1 - 0.55 * sstep(-10, 110, dm)
          c = { c[1] * k, c[2] * k, c[3] * k * 1.04, c[4] }
        end
      end
    end
    return c
  end
  return true
end

-- ---- 3. THE ROCK SHELL (main thread) -----------------------------------------------------------------------------------
M.SHADER = [[
varying vec3 vN;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
attribute vec3 VertexNormal;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vN = VertexNormal;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform vec3 sunDir;
uniform float amb;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 t = Texel(tex, uv);
    float l = amb + (1.0 - amb) * max(0.0, dot(normalize(vN), sunDir));
    return vec4(t.rgb * color.rgb * l, color.a * t.a);
}
#endif
]]
local FORMAT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 }, { "VertexNormal", "float", 3 } }
local shader
local function sh()
  if shader == nil then
    local ok, sd = pcall(love.graphics.newShader, M.SHADER)
    shader = ok and sd or false
    if not ok then M.stats.err = "shader: " .. tostring(sd) end
  end
  return shader or nil
end

-- the ring (cross-section) at half width w, ceiling c: { u, y, part } from the left foot over the arch to the right foot;
-- part "wall" for the low edges (stay solid in the cutaway), "roof" for the arch
-- build15: smoother arch (10 arc steps), the tall side walls split in three (one long flat quad read as a slab), and the
-- rock relief a CONTINUOUS noise along s and round the perimeter (the old per-section hash wobble jumped from ring to
-- ring: hard creases + flat slabs). Relief pushes mostly outward (never into the walkable floor; the feet stay put).
-- P[k] = { u, y, n } (n = the relief value -1..1: crevices shade darker)
M.ARC = 10
M.WALL_SPLIT = { 0.14, 0.28 }
M.HAUNCH16 = 3 -- roads16: arch steps each side drawn solid in the cutaway (0 = build15's walls-only cut)
M.RELIEF = 0.16
function M.relief(b, sv, t)
  local sd = (b.seed or 1)
  return 0.55 * sin(sv / 57 + t * 7.1 + sd) + 0.3 * sin(sv / 23 - t * 13.3 + sd * 1.7) + 0.15 * sin(sv / 9.5 + t * 29 + sd * 2.3)
end
function M.ring(w, c, b, si, sv)
  local cw = c * 0.42
  local P = { { -w - 6, -26 } }
  for _, h in ipairs(M.WALL_SPLIT) do P[#P + 1] = { -w, c * h } end
  P[#P + 1] = { -w, cw }
  for j = 1, M.ARC - 1 do
    local th = pi - j * pi / M.ARC
    P[#P + 1] = { w * cos(th), cw + c * 0.58 * sin(th) }
  end
  P[#P + 1] = { w, cw }
  for j = #M.WALL_SPLIT, 1, -1 do P[#P + 1] = { w, c * M.WALL_SPLIT[j] } end
  P[#P + 1] = { w + 6, -26 } -- roadkit1: the wall's foot runs on under the floor (a line of green showed under its edge)
  P[1][3], P[#P][3] = 0, 0
  sv = sv or (si or 0) * 24
  local amp = min(w, c) * M.RELIEF
  for k = 2, #P - 1 do
    local t = (k - 1) / (#P - 1)
    local n = M.relief(b, sv, t)
    local dx, dy = P[k][1], max(0, P[k][2] - cw)
    local l = sqrt(dx * dx + dy * dy)
    if l < 1e-6 then dx, dy, l = 1, 0, 1 end
    local foot = min(1, P[k][2] / max(1, c * 0.2)) -- (eases in up from the floor)
    if foot < 0 then foot = 0 end
    local d = amp * (0.75 * n + 0.3) * foot
    if P[k][2] <= cw and d < 0 then d = 0.15 * d end -- (the walls barely dent inward: the floor keeps its width)
    P[k][1] = P[k][1] + dx / l * d
    P[k][2] = P[k][2] + dy / l * d
    P[k][3] = n
  end
  return P
end

-- build one bore's mesh data (pure but for the samplers): landY(lx, lz) = the carved land (world y), uncutY = uncut,
-- toWorld(lx, lz) -> wx, wz. Returns { verts, sections = { { first, wallN, roofN } }, mouths = { first, n } }
function M.shellData(b, rx0, landY, uncutY, toWorld, tint)
  local verts = {}
  local secs = {}
  local STEP = M.STEP15 or 28 -- build15: 24 -> 28 (the finer ring keeps the shell ~700 tris)
  local r0, r1 = b.r0, b.r1
  local nS = math.max(2, math.min(M.MAXSEC15 or 15, math.ceil((r1 - r0) / STEP))) -- build15: capped (a long cave ~700 tris)
  local base = tint or { 178, 112, 82 }
  local function col(k) return { base[1] / 255 * k, base[2] / 255 * k, base[3] / 255 * k } end
  local rings, lids, ss, fy = {}, {}, {}, {}
  local LIDN = 6
  for i = 0, nS do
    local sv = r0 + (r1 - r0) * i / nS
    ss[i] = sv
    local w = max(6, M.width(b, min(sv, M.endS(b) - 1)))
    if b.kind == "cave" and i == nS then w = 6 end
    local c = M.ceil(b, sv)
    if b.kind == "cave" and i == nS then c = c * 0.6 end
    local ax, az = M.at(b, rx0, sv, 0)
    local f = landY(ax, az)
    fy[i] = f
    rings[i] = M.ring(w, c, b, i, sv)
    local L = {}
    local wo = w + M.EDGE + M.WALL + 18
    for k = 0, LIDN do
      local u = -wo + 2 * wo * k / LIDN
      local lx, lz = M.at(b, rx0, sv, u)
      local y = uncutY(lx, lz)
      local inner = (k > 0 and k < LIDN)
      y = inner and max(y + 3, f + c + 10) or (y - 4)
      L[k] = { u, y }
    end
    lids[i] = L
  end
  local function V(sv, u, y, uvU, uvV, k, nx, ny, nz)
    local lx, lz = M.at(b, rx0, sv, u)
    local wx, wz = toWorld(lx, lz)
    local cc = col(k)
    verts[#verts + 1] = { wx, y, wz, uvU, uvV, cc[1], cc[2], cc[3], 1, nx, ny, nz }
  end
  -- (the bore's axis in world: its local +s / +u turned by the frame - normals in local terms are turned the same way)
  local ax0, az0 = toWorld(M.at(b, rx0, 0, 0))
  local ax1, az1 = toWorld(M.at(b, rx0, 1, 0))
  local sx, sz = ax1 - ax0, az1 - az0 -- world dir of +s
  local ux, uz = toWorld(M.at(b, rx0, 0, 1)); ux, uz = ux - ax0, uz - az0 -- world dir of +u
  local function nrm(ns, nu, ny) local x, z = sx * ns + ux * nu, sz * ns + uz * nu; local l = sqrt(x * x + ny * ny + z * z); if l < 1e-6 then return 0, 1, 0 end; return x / l, ny / l, z / l end
  local function shadeAt(sv)
    local dm = min(sv - r0, r1 - sv)
    if b.kind == "cave" then dm = sv - r0 end
    return 0.95 - 0.5 * sstep(0, 140, dm)
  end
  local RN = #rings[0]
  -- build15: SMOOTH normals from the shell's own surface (world grid, central differences, turned to face the bore's
  -- axis) - the old radial normals ignored the relief, so it lit flat; the perimeter UV runs on arc length
  local GP, GN, GU = {}, {}, {}
  local ROCK_U = 44 -- cpfloor2: u per rock picture; the wide picture holds MULT old ones
  do local F2 = require("src.colosseum.plus.polish.FloorTex2"); if F2.ON then ROCK_U = 44 * F2.MULT[4] end end
  for i = 0, nS do
    local row, uvr, acc = {}, {}, 0
    for k = 1, RN do
      local P = rings[i][k]
      local lx, lz = M.at(b, rx0, ss[i], P[1])
      local wx, wz = toWorld(lx, lz)
      row[k] = { wx, fy[i] + P[2], wz }
      if k > 1 then local Q = rings[i][k - 1]; acc = acc + sqrt((P[1] - Q[1]) ^ 2 + (P[2] - Q[2]) ^ 2) end
      uvr[k] = acc
    end
    GP[i], GU[i] = row, uvr
  end
  for i = 0, nS do
    local nr = {}
    local i0, i1 = max(0, i - 1), min(nS, i + 1)
    local cx, cz = toWorld(M.at(b, rx0, ss[i], 0))
    local cy = fy[i] + M.ceil(b, ss[i]) * 0.45
    for k = 1, RN do
      local k0, k1 = max(1, k - 1), min(RN, k + 1)
      local a, c2 = GP[i1][k], GP[i0][k]
      local d1x, d1y, d1z = a[1] - c2[1], a[2] - c2[2], a[3] - c2[3]
      local e, g = GP[i][k1], GP[i][k0]
      local d2x, d2y, d2z = e[1] - g[1], e[2] - g[2], e[3] - g[3]
      local nx, ny, nz = d1y * d2z - d1z * d2y, d1z * d2x - d1x * d2z, d1x * d2y - d1y * d2x
      local l = sqrt(nx * nx + ny * ny + nz * nz)
      local p = GP[i][k]
      if l < 1e-6 then nx, ny, nz, l = cx - p[1], cy - p[2], cz - p[3], 1 end
      nx, ny, nz = nx / l, ny / l, nz / l
      if nx * (cx - p[1]) + ny * (cy - p[2]) + nz * (cz - p[3]) < 0 then nx, ny, nz = -nx, -ny, -nz end
      nr[k] = { nx, ny, nz }
    end
    GN[i] = nr
  end
  for i = 0, nS - 1 do
    local first = #verts + 1
    local A, B = rings[i], rings[i + 1]
    local sa, sb = ss[i], ss[i + 1]
    local ka, kb = shadeAt(sa), shadeAt(sb)
    local function quad(k, part)
      local cA, cB = M.ceil(b, sa) * 0.5, M.ceil(b, sb) * 0.5
      local function vtx(ii, sv, P, kk, cmid, kq)
        local lift = 1
        if P[2] > cmid then lift = 0.9 end
        local det = 0.88 + 0.2 * (P[3] or 0) -- (relief: crevices darker, bulges lighter)
        local q, n = GP[ii][kq], GN[ii][kq]
        local cc = col(kk * lift * det)
        verts[#verts + 1] = { q[1], q[2], q[3], sv / ROCK_U, GU[ii][kq] / ROCK_U, cc[1], cc[2], cc[3], 1, n[1], n[2], n[3] }
      end
      local p, q = A[k], A[k + 1]
      local p2, q2 = B[k], B[k + 1]
      vtx(i, sa, p, ka, cA, k); vtx(i + 1, sb, p2, kb, cB, k); vtx(i + 1, sb, q2, kb, cB, k + 1)
      vtx(i, sa, p, ka, cA, k); vtx(i + 1, sb, q2, kb, cB, k + 1); vtx(i, sa, q, ka, cA, k + 1)
    end
    -- walls: the lowest edges each side (the foot, the split wall, the wall top into the arch)
    local WN = #M.WALL_SPLIT + 2
    WN = WN + math.max(0, math.min(M.HAUNCH16 or 0, math.floor(M.ARC / 2) - 2)) -- roads16: the arch's haunches stay solid in the cutaway too (only the crown ghosts): the carved terrain wall behind no longer shows over the shell wall as a flat slab
    for k = 1, WN do quad(k, "wall") end
    for k = RN - WN, RN - 1 do quad(k, "wall") end
    local wallN = #verts + 1 - first
    for k = WN + 1, RN - WN - 1 do quad(k, "roof") end
    -- the lid
    local La, Lb = lids[i], lids[i + 1]
    for k = 0, LIDN - 1 do
      local function lv(sv, P) V(sv, P[1], P[2], sv / 96, P[1] / 96, 1.0, nrm(0, 0, 1)) end
      lv(sa, La[k]); lv(sa, La[k + 1]); lv(sb, Lb[k + 1])
      lv(sa, La[k]); lv(sb, Lb[k + 1]); lv(sb, Lb[k])
    end
    secs[#secs + 1] = { first = first, wallN = wallN, roofN = #verts + 1 - first - wallN, s0 = sa, s1 = sb }
  end
  -- MOUTH faces: the wall round the arch at each open end (outer outline = the lid's edge down to the floor both sides)
  local mouthFirst = #verts + 1
  local function mouth(i, dirS)
    local R, L = rings[i], lids[i]
    local sv = ss[i] - dirS * 2
    local O = {}
    local wo = abs(L[0][1])
    O[#O + 1] = { -wo, R[1][2] }
    for k = 0, LIDN do O[#O + 1] = { L[k][1], L[k][2] - fy[i] } end
    O[#O + 1] = { wo, R[#R][2] }
    -- resample O to #R points by perimeter
    local function resample(P, n)
      local acc, tot = { 0 }, 0
      for k = 2, #P do local dx, dy = P[k][1] - P[k - 1][1], P[k][2] - P[k - 1][2]; tot = tot + sqrt(dx * dx + dy * dy); acc[k] = tot end
      local out, j = {}, 2
      for m = 0, n - 1 do
        local t = tot * m / (n - 1)
        while j < #P and acc[j] < t do j = j + 1 end
        local a0, a1 = acc[j - 1], acc[j]
        local f = (a1 > a0) and (t - a0) / (a1 - a0) or 0
        out[#out + 1] = { P[j - 1][1] + (P[j][1] - P[j - 1][1]) * f, P[j - 1][2] + (P[j][2] - P[j - 1][2]) * f }
      end
      return out
    end
    local Q = resample(O, #R)
    local nx, ny, nz = nrm(-dirS, 0, 0.25)
    local k0 = 0.9
    for k = 1, #R - 1 do
      local a, bq, c2, d2 = R[k], R[k + 1], Q[k + 1], Q[k]
      local function mv(P) V(sv, P[1], fy[i] + P[2], P[1] / 64, P[2] / 64, k0, nx, ny, nz) end
      mv(a); mv(bq); mv(c2); mv(a); mv(c2); mv(d2)
    end
  end
  mouth(0, 1)
  if b.kind == "tunnel" then mouth(nS, -1) end
  return { verts = verts, sections = secs, mouths = { first = mouthFirst, n = #verts + 1 - mouthFirst } }
end

-- roadleak1: kept on the road's own state. It was a weak table keyed by it, but a shell's data names the state again through its closures:
-- Lua 5.1 never lets such a pair go, so every road ever visited stayed in memory with all its models (70 MB each)
local function shellFor(st, b)
  local c = st._shells11
  if not c then c = {}; st._shells11 = c end
  if c[b.id] ~= nil then return c[b.id] or nil end
  c[b.id] = false
  local seg, fr = st.seg, st.frame
  if not b.r0 and seg.bores11Spans0 then seg.bores11Spans0() end
  if not b.r0 then return nil end
  local rx0 = b.rx0 or seg.roadX(b.z)
  local function landY(lx, lz) local wx, wz = fr:toWorld(lx, lz); return st.coll:sample(wx, wz) or 0 end
  local function uncutY(lx, lz)
    M.bypass = true
    local ok, h = pcall(seg.heightL, lx, lz)
    M.bypass = false
    return ok and h or landY(lx, lz)
  end
  local function toWorld(lx, lz) return fr:toWorld(lx, lz) end
  local tint = (seg.tint and seg.tint[4]) or require("src.colosseum.plus.road.Terrain").COLOURS[4]
  local ok, d = pcall(M.shellData, b, rx0, landY, uncutY, toWorld, tint)
  if not ok then M.stats.err = tostring(d); return nil end
  local okM, mesh = pcall(love.graphics.newMesh, FORMAT, d.verts, "triangles", "static")
  if not okM then M.stats.err = tostring(mesh); return nil end
  local okT, TT = pcall(require, "src.colosseum.plus.road.TerrainTex")
  if okT and TT.image then local okI, im = pcall(TT.image, 4); if okI and im then pcall(function() im:setWrap("repeat", "repeat") end); mesh:setTexture(im) end end
  local wx, wz = fr:toWorld(M.at(b, rx0, (b.r0 + b.r1) / 2, 0))
  local e = { mesh = mesh, d = d, wx = wx, wz = wz, rx0 = rx0 }
  c[b.id] = e
  M.stats.meshes = M.stats.meshes + 1
  M.stats.tris = M.stats.tris + floor(#d.verts / 3)
  return e
end
M._shellFor = shellFor

-- where Wes is: the bore he stands under (b, s) or nil
function M.underWes(st)
  local seg = st and st.seg
  local list = seg and seg.bores11
  local p = st and st.f and st.f.player
  if not (list and p and st.frame) then return nil end
  local lx, lz = st.frame:toLocal(p.x, p.z)
  for _, b in ipairs(list) do
    if b.r0 and abs(lz - b.z) < 700 then
      local sv = M.under(b, b.rx0 or seg.roadX(b.z), lx, lz, 30)
      if sv then return b, sv end
    end
  end
  return nil
end

-- the CAMERA under a roof: eased low and close so it stays inside the shell (the default chase / foot camera would sit
-- inside the rock over the slot); the player's own camera comes back on leaving. (Called from M.draw once a frame.)
M.CAM = { pitch = 0.24, dist = 230, ease = 4 }
local camSaved = nil
function M.camera(f, st, inB, dt)
  if not (f and f.camPitch and f.camDist) then return end
  if st.mode == "ride" then camSaved = nil; return end -- (the bike's chase camera has its own terrain clamp)
  local C = M.CAM
  local k = math.min(1, (dt or 1 / 60) * C.ease)
  if inB then
    if not camSaved then camSaved = { pitch = f.camPitch, dist = f.camDist } end
    if f.camPitch > C.pitch then f.camPitch = f.camPitch + (C.pitch - f.camPitch) * k end
    if f.camDist > C.dist then f.camDist = f.camDist + (C.dist - f.camDist) * k end
    M.stats.cam = (M.stats.cam or 0) + 1
    -- build15: the eye stays inside the shell (a camera turned to face a chamber's back wall sat in the rock: an all-brown
    -- frame): pull it in along its ray until it stands over the floor under the roof (or in a tunnel's open hollow)
    local tg = f.camTarget
    if tg and st.frame and f.camYaw then
      local rx0 = inB.rx0 or st.seg.roadX(inB.z)
      local function inside(d)
        local cp = math.cos(f.camPitch)
        local ex, ez = tg[1] + math.sin(f.camYaw) * cp * d, tg[3] + math.cos(f.camYaw) * cp * d
        local lx, lz = st.frame:toLocal(ex, ez)
        local sv, u = M.su(inB, rx0, lx, lz)
        if inB.kind == "tunnel" then
          local ds = sv - M.centreS(inB)
          if ds * ds + u * u < (inB.hr - 30) ^ 2 then return true end
        else
          if sv > M.endS(inB) - 24 then return false end
        end
        if sv < inB.r0 - 40 then return true end -- (out past the mouth: open air)
        return abs(u) < M.width(inB, max(0, min(sv, M.endS(inB) - 1))) + M.EDGE - 10
      end
      local d = f.camDist
      if d < C.dist and inside(math.min(C.dist, d * 1.04 + 1)) then d = math.min(C.dist, d * 1.04 + 1); f.camDist = d end -- (eases back out once clear)
      local n = 0
      while d > 40 and not inside(d) and n < 14 do d = d * 0.86; n = n + 1 end
      if n > 0 then f.camDist = max(40, d); M.stats.camIn = (M.stats.camIn or 0) + 1 end
    end
  elseif camSaved then
    f.camPitch = f.camPitch + (camSaved.pitch - f.camPitch) * k
    f.camDist = f.camDist + (camSaved.dist - f.camDist) * k
    if math.abs(f.camPitch - camSaved.pitch) < 0.01 and math.abs(f.camDist - camSaved.dist) < 2 then camSaved = nil end
  end
end

local lastT = nil
function M.draw(f, st, vp, view)
  if not M.ON or not (st and st.seg and st.seg.bores11 and #st.seg.bores11 > 0 and st.coll) then return end
  local s = sh()
  if not s then return end
  local p = f and f.player
  if not p then return end
  local G = love.graphics
  local inB, inS = M.underWes(st)
  do local now = love.timer and love.timer.getTime() or 0; local dt = lastT and math.min(0.1, now - lastT) or 1 / 60; lastT = now; pcall(M.camera, f, st, inB, dt) end
  G.push("all")
  G.setShader(s)
  s:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  s:send("flipY", -1)
  s:send("sunDir", { 0.42, 0.82, 0.38 })
  s:send("amb", 0.62)
  G.setMeshCullMode("none")
  G.setDepthMode("lequal", true)
  G.setColor(1, 1, 1, 1)
  local ghosts = {}
  for _, b in ipairs(st.seg.bores11) do
    local e = shellFor(st, b)
    if e and (e.wx - p.x) ^ 2 + (e.wz - p.z) ^ 2 < M.DRAW_R * M.DRAW_R then
      local m = e.mesh
      if b == inB then
        for _, sc in ipairs(e.d.sections) do
          local near = (sc.s1 > inS - M.GHOST_R) and (sc.s0 < inS + M.GHOST_R)
          if near then
            m:setDrawRange(sc.first, sc.wallN); G.draw(m)
            ghosts[#ghosts + 1] = { m, sc.first + sc.wallN, sc.roofN }
          else
            m:setDrawRange(sc.first, sc.wallN + sc.roofN); G.draw(m)
          end
        end
        if e.d.mouths.n > 0 then m:setDrawRange(e.d.mouths.first, e.d.mouths.n); G.draw(m) end
      else
        m:setDrawRange(); G.draw(m)
      end
      M.stats.draws = M.stats.draws + 1
    end
  end
  if #ghosts > 0 then
    G.setDepthMode("lequal", false)
    G.setColor(1, 1, 1, 0.2)
    for _, gq in ipairs(ghosts) do gq[1]:setDrawRange(gq[2], gq[3]); G.draw(gq[1]) end
    M.stats.ghost = M.stats.ghost + 1
  end
  G.pop()
end

return M
