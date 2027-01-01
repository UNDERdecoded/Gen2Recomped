-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 14: the GYM MECHANICS of the redesigned gyms (COLOSSEUM_PLUS.md 16.19; user 2026-12-16: "a lot of the
-- GYMS use the SAME MECHANIC of a SWITCH - we need more VARIETY"). New obstacle kinds for hm/HmObstacles (a room's
-- `obstacles` list, original data), each the core of one gym:
--
--   rider    { path = { { x, y, z } ... }, ride = "cart" | "raft" | "gust" | "updraft", speed?, auto?, back?, power?,
--              tide = { id, level }?, rails?, exits = { { x, z }, { x, z } }? }
--            a vehicle that carries Wes along a path: a MINE CART on rails (A: ride; at the far end A rides back), a RAFT on
--            a current (only while its tide stands at `level`), a WIND TUNNEL / UPDRAFT (auto: stepping onto its start
--            carries him - one way unless `back`)
--   crumble  { x0, z0, x1, z1, cell?, y?, tile = "rock" | "ice" | "sand", fallTo = { x, y, z, f }, solid = { { i, j } }?, broken? }
--            COLLAPSING FLOOR / THIN ICE: a tile cracks under Wes and gives way when he steps off it; stepping onto a hole
--            drops him to `fallTo` and the field resets (never a soft-lock). fos1: twice = true (the first step cracks a tile,
--            the second breaks it under him), fallRoom = { room, entry, spots = { { x, z } } } (he lands on the floor below)
--   belt     { x, z, y?, f, len, w, speed? }  a CONVEYOR BELT that carries Wes along f (stronger than his walk);
--            act lists `belts = { ids }` reverse belts
--   crane    { stops = { { x, z, y?, f?, name = "text key", gap = { x0, z0, x1, z1 } } }, at?, girder = { w, d }?, rail? }
--   console  { crane = "<id>", x, z, f }  a MAGNET CRANE: A at any of its consoles picks a stop; the crane lifts its steel
--            GIRDER over there and lowers it into that stop's GAP (a pit that blocks until a girder lies in it)
--   beam     { x, z, y?, f, power? }      a LIGHT BEAM (a signal lamp) that runs straight along f ...
--   mirror   { x, z, y?, state = 0 | 1, fixed? }  ... turned by MIRRORS (A: turn; "/" or "\") ...
--   receiver { x, z, y?, flag?, act?, opens? }   ... to CRYSTAL RECEIVERS that act once lit (a flag latches them);
--            in a dark room the beam lights its own path (pools along it)
--   tide     { x0, z0, x1, z1, levels = { 0, 12, 24 }, level?, wade = { { x0, z0, x1, z1, above? } }? }  a WATER LEVEL in a
--            basin (a wade box blocks while the water stands higher than `above`, default 1) ...
--   pump     { tide = "<id>", x, z, f, power?, names = { "text keys" }? }  ... set by PUMP consoles (when powered) ...
--   float    { tide = "<id>", x, z, w, d }  ... floating crates that ride the water (a walkable surface at its height)
--   statue   { trial = "<id>", order = n, of = count, x, z, f, flag?, act?, opens? }  a TRIAL: touch the statues in the
--            order a tablet tells; a wrong one resets the trial; the last lights all and acts (a flag latches it)
-- Models are original, built from code (HmModels' builder); the water skin is the disc's water material BY REFERENCE
-- (as hm/HmModels' pools). Nothing here reads or writes disc data.

local Models = require("src.colosseum.plus.hm.HmModels")
local K = Models.KINDS

local M = {}
M.KINDS = { rider = true, crumble = true, belt = true, crane = true, console = true, beam = true, mirror = true, receiver = true,
  tide = true, pump = true, float = true, statue = true }
-- how A finds them (HmObstacles.facing): A-able kinds get a footprint (`p14box`); the floor kinds are never "in front"
M.R = { rider = -1, console = -1, beam = -1, mirror = -1, receiver = -1, pump = -1, statue = -1, crane = -1000, crumble = -1000,
  belt = -1000, tide = -1000, float = -1000 }
M.RIDE_SPEED = 60
M.BELT_SPEED = 74
M.TIDE_SPEED = 9
M.CRANE_SPEED = 70
M.stats = { rides = 0, falls = 0, cracks = 0, breaks = 0, belts = 0, craneMoves = 0, mirrors = 0, beamHits = 0, tides = 0, trials = 0, trialResets = 0 }

local sin, cos, rad, deg, sqrt, abs, floor = math.sin, math.cos, math.rad, math.deg, math.sqrt, math.abs, math.floor
local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ g14: %s", s) end) end
-- a puff of dust at a spot (hm/HmAnim's short push effect, no POKeMON)
local function dust(f, at)
  pcall(function()
    local Anim = require("src.colosseum.plus.hm.HmAnim")
    if Anim.busy() then return end
    local a2 = Anim.start(f, nil, at, "push")
    a2.t, a2.short = Anim.HIT_AT, true
  end)
end
M.dust = dust
local function sound(st, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id or 0x44, st.f and st.f.cache) end) end

-- ---- pure helpers (tested) -----------------------------------------------------------------------------------
-- a polyline's length and the point at distance s (clamped): x, y, z, heading (deg, 0 = +z)
function M.pathLen(path)
  local L = 0
  for i = 1, #path - 1 do
    local a, b = path[i], path[i + 1]
    L = L + sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2 + ((b[2] or 0) - (a[2] or 0)) ^ 2)
  end
  return L
end
function M.pathAt(path, s)
  if #path == 1 then local a = path[1]; return a[1], a[2] or 0, a[3], 0 end
  s = math.max(0, s)
  for i = 1, #path - 1 do
    local a, b = path[i], path[i + 1]
    local dx, dy, dz = b[1] - a[1], (b[2] or 0) - (a[2] or 0), b[3] - a[3]
    local l = sqrt(dx * dx + dy * dy + dz * dz)
    if s <= l or i == #path - 1 then
      local t = l > 0 and math.min(1, s / l) or 1
      return a[1] + dx * t, (a[2] or 0) + dy * t, a[3] + dz * t, deg(math.atan2(dx, dz))
    end
    s = s - l
  end
end
-- crumble tiles: the tile (i, j) of a point, or nil
function M.tileOf(o, x, z)
  local d = o.def
  local c = d.cell or 24
  if x < d.x0 or x >= d.x1 or z < d.z0 or z >= d.z1 then return nil end
  return floor((x - d.x0) / c) + 1, floor((z - d.z0) / c) + 1
end
function M.tileCount(def) local c = def.cell or 24; return floor((def.x1 - def.x0) / c + 0.5), floor((def.z1 - def.z0) / c + 0.5) end
-- fos1: the landing spot { x, z } nearest to a fall
function M.landing(spots, x, z)
  local best, bd
  for _, s in ipairs(spots or {}) do local d2 = (s[1] - x) ^ 2 + (s[2] - z) ^ 2; if not bd or d2 < bd then best, bd = s, d2 end end
  return best
end
-- a mirror's reflection: state 1 = a mirror line along (1, 1) ("\" seen from the south camera), state 0 along (1, -1)
function M.reflect(state, dx, dz)
  if state == 1 then return dz, dx end
  return -dz, -dx
end
-- the unit axis direction of a facing in degrees (0 = +z)
function M.dirOf(f)
  local a = rad(f or 0)
  local dx, dz = sin(a), cos(a)
  if abs(dx) > abs(dz) then return dx > 0 and 1 or -1, 0 end
  return 0, dz > 0 and 1 or -1
end
-- ray vs an axis box { x0, z0, x1, z1 } from (x, z) along an axis direction: the entry distance or nil
function M.rayBox(x, z, dx, dz, b, pad)
  pad = pad or 0
  local x0, z0, x1, z1 = b[1] - pad, b[2] - pad, b[3] + pad, b[4] + pad
  if dx ~= 0 then
    if z < z0 or z > z1 then return nil end
    local t = dx > 0 and (x0 - x) or (x - x1)
    if t < 0 then if x >= x0 and x <= x1 then return 0 end return nil end
    return t
  else
    if x < x0 or x > x1 then return nil end
    local t = dz > 0 and (z0 - z) or (z - z1)
    if t < 0 then if z >= z0 and z <= z1 then return 0 end return nil end
    return t
  end
end
-- trace a beam: from (x, z) along (dx, dz) over mirrors / receivers / blockers. items = list of { kind, x, z, state,
-- id } ; blockers = list of boxes; returns segments { { x0, z0, x1, z1 } }, the receiver ids hit (in order)
function M.trace(x, z, dx, dz, items, blockers, maxLen)
  local segs, hits = {}, {}
  maxLen = maxLen or 900
  local used = {}
  for _ = 1, 24 do
    local best, bt, bwhat
    for _, it in ipairs(items) do
      local ox, oz = it.x - x, it.z - z
      local along = ox * dx + oz * dz
      local across = abs(ox * dz - oz * dx)
      local tol = it.kind == "mirror" and 5 or 8
      if along > 1 and across <= tol and (not best or along < bt) then best, bt, bwhat = it, along, "item" end
    end
    for _, b in ipairs(blockers) do
      local t = M.rayBox(x, z, dx, dz, b, 0)
      if t and t > 0.5 and (not bt or t < bt) then best, bt, bwhat = b, t, "wall" end
    end
    local len = bt or maxLen
    if len > maxLen then len = maxLen end
    local ex, ez = x + dx * len, z + dz * len
    segs[#segs + 1] = { x, z, ex, ez }
    if bwhat ~= "item" then break end
    if best.kind == "receiver" then hits[#hits + 1] = best.id; break end
    if best.kind == "mirror" then
      local key = best.id .. ":" .. dx .. ":" .. dz
      if used[key] then break end
      used[key] = true
      x, z = best.x, best.z
      segs[#segs][3], segs[#segs][4] = x, z
      dx, dz = M.reflect(best.state or 0, dx, dz)
    else break end
  end
  return segs, hits
end

-- ---- models (original geometry) --------------------------------------------------------------------------------
M.PAL = {
  rail = { 96, 92, 88 }, tie = { 110, 82, 58 }, cart = { 128, 72, 46 }, cartDark = { 84, 50, 34 }, iron = { 72, 74, 80 }, ironHi = { 150, 154, 160 },
  ore = { 168, 140, 96 }, stone = { 178, 158, 128 }, stoneCrack = { 98, 80, 64 }, hole = { 20, 16, 14 }, ice = { 196, 226, 240 }, iceCrack = { 120, 170, 200 },
  water = { 50, 110, 150 }, belt = { 44, 44, 48 }, beltEdge = { 200, 160, 40 }, chevron = { 230, 200, 60 }, steel = { 150, 158, 168 },
  crane = { 210, 170, 40 }, mirror = { 210, 230, 240 }, mirrorBack = { 90, 96, 110 }, lamp = { 255, 236, 160 }, crystal = { 150, 120, 220 },
  crystalLit = { 255, 240, 170 }, raft = { 140, 104, 66 }, float = { 120, 90, 60 }, pump = { 70, 120, 140 }, statue = { 150, 140, 128 },
  statueLit = { 120, 220, 210 }, wind = { 236, 246, 255, 70 }, beam = { 255, 244, 180, 150 }, waterT = { 70, 140, 180, 150 },
}
local P = M.PAL
local box, prism = Models.box, Models.prism

K.g14_cart = function(B) -- polish3: a timbered ore cart (was one plain box): a tapered planked body with seams, iron corner
  -- straps and rim, an iron chassis with axle boxes and wheels, a heap of ore lumps
  box(B, 0, 0, 2.0, 3.4, 6.2, 9.0, P.iron)
  box(B, 0, 0, 3.4, 6.0, 6.6, 9.4, P.cart)
  box(B, 0, 0, 6.0, 11.0, 7.4, 10.4, P.cart)
  for _, y in ipairs({ 5.8, 8.4 }) do box(B, 0, 0, y, y + 0.4, 7.5, 10.5, P.cartDark, 0, false) end
  for _, x in ipairs({ -7.2, 7.2 }) do for _, z in ipairs({ -10.2, 10.2 }) do box(B, x, z, 3.4, 11.6, 0.7, 0.7, P.iron) end end
  box(B, 0, -10.4, 11.0, 11.8, 7.8, 0.6, P.iron); box(B, 0, 10.4, 11.0, 11.8, 7.8, 0.6, P.iron)
  box(B, -7.4, 0, 11.0, 11.8, 0.6, 10.4, P.iron); box(B, 7.4, 0, 11.0, 11.8, 0.6, 10.4, P.iron)
  box(B, 0, 0, 10.6, 11.0, 6.8, 9.8, P.cartDark, 0, false)
  prism(B, 0, 0, 10.8, 14.6, 6.6, 1.6, P.ore, 7, 0.3)
  for i, q in ipairs({ { -3, -5 }, { 3.5, -2 }, { -2, 4 }, { 3, 5.5 } }) do prism(B, q[1], q[2], 11, 12.6 + (i % 2), 1.8, 0.6, i % 2 == 0 and P.stone or P.ore, 5, i) end
  for _, x in ipairs({ -6.9, 6.9 }) do
    for _, z in ipairs({ -6, 6 }) do
      box(B, x, z, 0, 4.8, 0.7, 2.4, P.iron)
      box(B, x * 1.06, z, 1.9, 2.9, 0.4, 0.6, P.ironHi)
    end
    box(B, x * 0.95, 0, 1.9, 2.9, 0.5, 6.6, P.iron)
  end
end
K.g14_raft = function(B)
  for i = -2, 2 do box(B, i * 4.2, 0, 0, 2.6, 2, 13, (i % 2 == 0) and P.raft or P.cartDark) end
  box(B, 0, -9, 2.6, 3.4, 11, 1, P.cartDark); box(B, 0, 9, 2.6, 3.4, 11, 1, P.cartDark)
  prism(B, 8, 9, 3.4, 12, 0.7, 0.6, P.cartDark, 5)
end
K.g14_gust = function(B)
  prism(B, 0, 0, 0, 1, 14, 14, P.iron, 12)
  for i = 0, 5 do local a = i / 6 * 2 * math.pi; box(B, sin(a) * 8, cos(a) * 8, 1, 1.4, 1, 6, P.ironHi, a, false) end
end
K.g14_updraft = K.g14_gust
-- a crumble tile (intact / cracked / broken) for rock or ice: a bevelled slab with hairline cracks; cracked = split
-- and sunk a little; broken = a dark hole with a jagged rim (water for ice)
local SLAB = { rock = { base = { 128, 102, 82 }, edge = { 92, 72, 58 }, crack = { 206, 176, 136 }, hole = { 24, 17, 13 }, rim = { 84, 64, 50 } },
  sand = { base = { 206, 172, 122 }, edge = { 158, 126, 84 }, crack = { 84, 58, 34 }, hole = { 26, 18, 11 }, rim = { 140, 110, 72 } }, -- fos1: sandstone flags, dark cracks
  ice = { base = { 178, 214, 232 }, edge = { 132, 180, 206 }, crack = { 240, 250, 255 }, hole = { 38, 92, 128 }, rim = { 150, 196, 220 } } }
local function tile(B, c, look, state)
  local S = SLAB[look] or SLAB.rock
  local h = c / 2 - 0.5
  if state == 2 then
    box(B, 0, 0, -0.6, 0.15, h, h, S.hole, 0, false)
    for k = 0, 7 do
      local a = k / 8 * 2 * math.pi
      box(B, sin(a) * h * 0.86, cos(a) * h * 0.86, 0, 0.9 + (k % 3) * 0.3, 2.6, 1.4, S.rim, a, false)
    end
    return
  end
  local sink = state == 1 and -0.35 or 0
  box(B, 0, 0, 0, 1.2 + sink, h, h, S.edge, 0, false)
  box(B, 0, 0, 1.2 + sink, 1.5 + sink, h - 1.4, h - 1.4, S.base, 0, false)
  local y = 1.52 + sink
  box(B, -h * 0.25, h * 0.15, y, y + 0.05, h * 0.45, 0.3, S.crack, 0.6, false)
  if state == 1 then
    box(B, h * 0.15, -h * 0.25, y, y + 0.06, h * 0.75, 0.45, S.crack, -0.75, false)
    box(B, 0.5, h * 0.3, y, y + 0.06, 0.45, h * 0.6, S.crack, 0.3, false)
    box(B, -h * 0.45, -h * 0.45, y, y + 0.06, h * 0.4, 0.4, S.crack, 1.2, false)
    box(B, h * 0.5, h * 0.55, y, y + 0.06, h * 0.35, 0.35, S.crack, -1.1, false)
  end
end
for _, look in ipairs({ "rock", "ice", "sand" }) do
  for s = 0, 2 do K["g14_tile_" .. look .. s] = function(B, a) tile(B, (type(a) == "number" and a) or 24, look, s) end end
end
K.g14_belt = function(B, a)
  local len, w = (type(a) == "table" and a[1]) or 100, (type(a) == "table" and a[2]) or 30
  box(B, 0, len / 2, 0, 1.6, w / 2, len / 2, P.belt, 0, false)
  for s = -1, 1, 2 do box(B, s * (w / 2 + 1.2), len / 2, 0, 3.2, 1.2, len / 2, P.beltEdge) end
  for z = 6, len - 6, 12 do box(B, 0, z, 1.6, 1.8, w / 2, 0.5, { 30, 30, 32 }, 0, false) end
end
K.g14_console = function(B) -- polish3: a control desk (was a plain box): plinth with feet, a sloped yellow desk, a screen
  -- hood with a lit screen, a lever, the button row, a vent grille
  box(B, 0, 0, 0, 1.2, 7.4, 5.4, P.iron)
  box(B, 0, 0, 1.2, 11, 6.2, 4.2, P.iron)
  box(B, 0, 4.25, 2.5, 8.5, 4.6, 0.15, { 48, 50, 56 }, 0, false)
  for y = 3.5, 7.5, 1.3 do box(B, 0, 4.42, y, y + 0.35, 4.2, 0.1, { 110, 114, 122 }, 0, false) end
  box(B, 0, 0.8, 11, 13, 7.0, 5.0, P.crane)
  box(B, 0, -2.6, 13, 19.5, 6.6, 1.6, P.iron)
  box(B, 0, -1.0, 14, 18.6, 5.2, 0.1, { 70, 190, 150 }, 0, false)
  box(B, 0, -1.0, 16.2, 16.5, 5.2, 0.12, { 150, 240, 200 }, 0, false)
  for i = -2, 2 do box(B, i * 2.2, 3.6, 13, 13.6, 0.7, 0.7, i == 0 and { 220, 60, 40 } or { 70, 200, 90 }, 0, false) end
  box(B, 5.4, 3.0, 13, 17.5, 0.35, 0.35, P.ironHi)
  prism(B, 5.4, 3.0, 17.5, 18.8, 0.9, 0.9, { 200, 40, 30 }, 6)
end
K.g14_pump = function(B)
  prism(B, 0, 0, 0, 20, 7, 6, P.pump, 10)
  box(B, 0, 6.2, 8, 16, 4, 0.5, P.ironHi, 0, false)
  prism(B, 0, 0, 20, 22, 8, 8, P.iron, 10)
end
K.g14_lamp = function(B)
  box(B, 0, 0, 0, 14, 3, 3, P.iron)
  box(B, 0, 0, 14, 22, 5, 5, P.ironHi)
  box(B, 0, 5.2, 15, 21, 3.5, 0.4, P.lamp, 0, false)
end
local function mirror(B, s)
  local y = s == 1 and -math.pi / 4 or math.pi / 4
  prism(B, 0, 0, 0, 3, 5, 4, P.iron, 8)
  prism(B, 0, 0, 3, 10, 1.2, 1.2, P.ironHi, 6)
  box(B, 0, 0, 10, 26, 8, 0.8, P.mirror, y)
  box(B, 0, 0, 9, 27, 8.8, 0.6, P.mirrorBack, y)
end
K.g14_mirror0 = function(B) mirror(B, 0) end
K.g14_mirror1 = function(B) mirror(B, 1) end
local function crystal(B, lit)
  prism(B, 0, 0, 0, 6, 7, 6, P.iron, 8)
  prism(B, 0, 0, 6, 18, 4.5, 1.2, lit and P.crystalLit or P.crystal, 6)
  prism(B, 0, 0, 6, 12, 5.5, 4.5, lit and P.crystalLit or P.crystal, 6, 0.5)
end
K.g14_receiver = function(B) crystal(B, false) end
K.g14_receiver_on = function(B) crystal(B, true) end
K.g14_float = function(B, a)
  local w, d = (type(a) == "table" and a[1]) or 30, (type(a) == "table" and a[2]) or 30
  box(B, 0, 0, -6, 0, w / 2, d / 2, P.float)
  -- polish3: a planked crate (was a plain box): deck boards with gaps, corner battens, side boards and rope handles
  for x = -w / 2 + 2.5, w / 2 - 2.5, 5 do box(B, x, 0, 0, 0.5, 2.2, d / 2 - 0.6, P.raft) end
  for i = -1, 1 do box(B, i * w / 3, 0, 0.5, 0.9, 1, d / 2, P.cartDark, 0, false) end
  for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do box(B, sx * (w / 2 - 0.6), sz * (d / 2 - 0.6), -6, 0.9, 1.0, 1.0, P.cartDark) end end
  for _, y in ipairs({ -4.6, -2.2 }) do box(B, 0, 0, y, y + 0.5, w / 2 + 0.15, d / 2 + 0.15, P.cartDark, 0, false) end
  box(B, 0, -d / 2 - 0.5, -2.5, -1.6, 3, 0.4, { 196, 170, 120 }); box(B, 0, d / 2 + 0.5, -2.5, -1.6, 3, 0.4, { 196, 170, 120 })
  box(B, 0, 0, -6, -4, w / 2 + 0.5, d / 2 + 0.5, P.iron)
end
local function statue(B, lit)
  box(B, 0, 0, 0, 6, 9, 9, P.statue)
  prism(B, 0, 0, 6, 26, 5, 3.5, lit and P.statueLit or P.statue, 7)
  prism(B, 0, 2, 22, 30, 4, 2, lit and P.statueLit or P.statue, 6, 0.3) -- the dragon's head
  box(B, 0, 5, 26, 28, 1.2, 4, lit and P.statueLit or P.statue, 0)
end
K.g14_statue = function(B) statue(B, false) end
K.g14_statue_on = function(B) statue(B, true) end
K.g14_girder = function(B, a)
  local w, d = (type(a) == "table" and a[1]) or 32, (type(a) == "table" and a[2]) or 40
  box(B, 0, 0, -1, 1.2, w / 2, d / 2, P.steel)
  for s = -1, 1, 2 do box(B, s * (w / 2 - 1), 0, 1.2, 4, 0.9, d / 2, P.crane) end
  for z = -d / 2 + 4, d / 2 - 4, 8 do box(B, 0, z, 1.2, 1.5, w / 2 - 1, 0.5, P.iron, 0, false) end
end

-- translucent / per-geometry models (their own records, as HmGym11's)
local function ownModel(field, key, build, translucent)
  if field.hmModelsRoom ~= field.room then field.hmModels = nil; field.hmModelsRoom = field.room end
  field.hmModels = field.hmModels or {}
  local m = field.hmModels[key]
  if m then return m end
  local B = Models.buf()
  build(B)
  if B.n == 0 then return nil end
  local lo, hi = Models.bounds(B)
  if not translucent then pcall(function() require("src.colosseum.plus.zfight.ZFlat").apply({ { surface = key, verts = B.v } }) end) end -- cpzf2
  local mesh, why = Models.mesh(B, translucent)
  m = { rec = { file = "plus_hm:" .. key, name = "plus_hm:" .. key, archive = "plus", plus = true, bmin = lo, bmax = hi, lights = Models.LIGHTS },
    mesh = mesh, err = why, clips = {}, speeds = {}, tris = B.n / 36 }
  field.hmModels[key] = m
  pcall(require("src.colosseum.plus.zfight.ZBias").prop, m.mesh) -- cpzf2
  return m
end
M.ownModel = ownModel
-- a water rectangle wearing the disc's water material (by reference) - the tide's surface
local function waterModel(field, w, d)
  local key = ("g14_water/%d/%d@%s"):format(w, d, tostring(field.texCache))
  if field.hmModelsRoom ~= field.room then field.hmModels = nil; field.hmModelsRoom = field.room end
  field.hmModels = field.hmModels or {}
  if field.hmModels[key] then return field.hmModels[key] end
  local B = Models.buf()
  box(B, 0, 0, -0.3, 0, w / 2, d / 2, P.waterT, 0, false)
  local mesh
  pcall(function()
    local D = require("src.colosseum.plus.hm.HmDress")
    local S = Models.WATER_SKIN
    local tex
    for _, m2 in ipairs(D.materials(field, S.room, true) or {}) do if m2.index == S.mat then tex = m2.tex end end
    if not tex then return end
    local W = Models.buf()
    W.uv = function(p) return p[1] / S.tile, p[3] / S.tile end
    Models.quad(W, { -w / 2, 0.2, d / 2 }, { w / 2, 0.2, d / 2 }, { w / 2, 0.2, -d / 2 }, { -w / 2, 0.2, -d / 2 }, 0, 1, 0, { 220, 240, 255, 170 })
    local Cmdl = require("src.colosseum.CmdlFormat")
    local bytes = Cmdl.build({ meshes = {
      { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, translucent = true },
      { verts = W.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, translucent = true, texture = { name = tex, wrapS = 1, wrapT = 1 } },
    } }, function(t) return t and t.name or nil end)
    mesh = require("src.colosseum.render.CmdlMesh").fromBytes(bytes, field.texCache)
  end)
  do local okB, cmB = pcall(function() return require("src.colosseum.plus.polish.WaterB").tide(field, B, w, d) end); if okB and cmB then mesh = cmB end end -- polishB: the tide's water animated (polish/WaterB: the disc's pool tracks)
  if not mesh then mesh = Models.mesh(B, true) end
  local lo, hi = Models.bounds(B)
  local m = { rec = { file = "plus_hm:" .. key, name = "plus_hm:" .. key, archive = "plus", plus = true, bmin = lo, bmax = hi, lights = Models.LIGHTS },
    mesh = mesh, clips = {}, speeds = {}, tris = B.n / 36 }
  field.hmModels[key] = m
  pcall(require("src.colosseum.plus.zfight.ZBias").prop, m.mesh) -- cpzf2
  return m
end

-- Field.lua pushes Wes out of every actor's circle (his radius + the actor's): floor pieces (slabs, belts, rails, water,
-- pits, beams) must never push - a radius of minus his own makes the sum 0
function M.NO_PUSH(f) return -((f and f.player and f.player.radius) or 4) end
-- cprail1: stretch i of a cart's path { { x, y, z }, ... }: the way across the track (x, z; 1 u of rail offset) at its two ends,
-- halved between neighbouring stretches so both rails run on through the bend. Pure (tests)
function M.railEnds(path, i)
  local function n(k)
    local a, b = path[k], path[k + 1]
    if not (a and b) then return nil end
    local dx, dz = b[1] - a[1], b[3] - a[3]
    local l = sqrt(dx * dx + dz * dz)
    if l < 1e-6 then return nil end
    return dz / l, -dx / l
  end
  local hx, hz = n(i)
  if not hx then hx, hz = 1, 0 end
  local function join(k)
    local ox, oz = n(k)
    if not ox then return hx, hz end
    local mx, mz = ox + hx, oz + hz
    local d = (mx * hx + mz * hz)
    if d < 0.4 then return hx, hz end -- (a turn back on itself: square ends)
    return mx / d, mz / d
  end
  local ax, az = join(i - 1)
  local bx, bz = join(i + 1)
  return ax, az, bx, bz
end
-- the actors we add besides the obstacle's own (rails, chevrons, beams, the water, tiles)
local function listActor(st, a)
  local f = st.f
  for _, x in ipairs(f.npcs) do if x == a then return end end
  f.npcs[#f.npcs + 1] = a
end
local function newActor(st, o, model, x, y, z, yaw)
  if not (model and model.mesh) then return nil end
  local FA = require("src.colosseum.field.FieldActor")
  local a = FA.new(model, nil, x, y, z, yaw or 0)
  a.radius = M.NO_PUSH(st.f)
  a.hmObstacle = o
  a.g14 = true
  st.g14actors = st.g14actors or {}
  st.g14actors[#st.g14actors + 1] = a
  listActor(st, a)
  return a
end
local function setModel(st, a, kind, arg)
  if not a then return end
  local m = Models.model(st.f, kind, arg)
  if m and m.mesh then a.m = m end
end

-- ---- HmObstacles hooks --------------------------------------------------------------------------------------------
function M.modelKind(o)
  local k = o.kind
  if not M.KINDS[k] then return nil end
  if k == "rider" then return "g14_" .. (o.def.ride or "cart") end
  if k == "console" then return "g14_console" end
  if k == "pump" then return "g14_pump" end
  if k == "beam" then return "g14_lamp" end
  if k == "mirror" then return "g14_mirror" .. ((o.state or 0) == 1 and 1 or 0) end
  if k == "receiver" then return o.lit and "g14_receiver_on" or "g14_receiver" end
  if k == "statue" then return o.lit and "g14_statue_on" or "g14_statue" end
  if k == "belt" then return "g14_belt" end
  if k == "float" then return "g14_float" end
  return "g14_none"
end
function M.actorArg(o)
  if o.kind == "belt" then return { o.def.len or 100, o.def.w or 30 } end
  if o.kind == "float" then return { o.def.w or 30, o.def.d or 30 } end
  return nil
end
K.g14_none = function(B) box(B, 0, 0, -3, -2.9, 0.2, 0.2, P.hole, 0, false) end -- (an empty buffer makes no mesh: a speck under the floor)

local function boxAround(x, z, r) return { x - r, z - r, x + r, z + r } end
local function setDyn(st, id, shape) if st.coll and st.coll.setDyn then st.coll:setDyn("g14_" .. id, shape) end end

function M.build(st, session, f)
  st.g14 = { trials = {}, tides = {}, cranes = {}, fallT = 0 }
  local any = false
  for _, o in ipairs(st.list) do
    if M.KINDS[o.kind] then
      any = true
      local d = o.def
      if o.actor then o.actor.radius = (o.kind == "crumble" or o.kind == "belt" or o.kind == "tide" or o.kind == "float" or o.kind == "crane") and M.NO_PUSH(st.f) or 0 end
      if o.kind == "rider" then
        o.s, o.at = 0, 1
        o.len = M.pathLen(d.path or { { o.x, o.y, o.z } })
        local x, y, z, h = M.pathAt(d.path or { { o.x, o.y, o.z } }, 0)
        o.x, o.y, o.z = x, y, z
        if o.actor then o.actor.x, o.actor.y, o.actor.z, o.actor.facing = x, y, z, h end
        o.p14box = boxAround(x, z, d.r or 12)
        if d.ride == "updraft" or d.ride == "gust" then
          local hh = d.ride == "updraft" and math.max(30, (d.path[#d.path][2] or 0) - y + 20) or 24
          local m = ownModel(st.f, ("g14_swirl/%d/%d"):format(d.r or 12, hh), function(B)
            local r = d.r or 12
            for i = 0, 11 do
              local a = i / 12 * 2 * math.pi
              local yy = 2 + (i % 4) * hh / 4
              box(B, sin(a) * r * 0.8, cos(a) * r * 0.8, yy, yy + hh * 0.3, 0.6, r * 0.45, P.wind, a + 0.6, false)
            end
          end, true)
          o.wind = newActor(st, o, m, x, y, z, 0)
        end
        if d.rails ~= false and (d.ride or "cart") == "cart" then
          local key = "g14_rails/" .. o.id .. "/" .. tostring(st.f.rec and st.f.rec.name)
          local m = ownModel(st.f, key, function(B)
            local path = d.path
            for i = 1, #path - 1 do
              local a, b = path[i], path[i + 1]
              local dx, dz = b[1] - a[1], b[3] - a[3]
              local l = sqrt(dx * dx + dz * dz)
              local yaw = math.atan2(dx, dz)
              local n = math.max(1, floor(l / 8))
              for k = 0, i < #path - 1 and n - 1 or n do -- cprail1: one sleeper at a bend, not two through each other
                local t = k / n
                local x2, y2, z2 = a[1] + dx * t, (a[2] or 0) + ((b[2] or 0) - (a[2] or 0)) * t, a[3] + dz * t
                box(B, x2, z2, y2 - 0.2, y2 + 0.5, 6.5, 1.2, P.tie, yaw) -- cprail1: square to the rails (was -yaw: mirrored, slanted on every stretch that isn't straight north / east)
                -- trestle legs under a raised stretch
                if y2 > 3 and k % 2 == 0 then box(B, x2, z2, 0, y2 - 0.2, 1, 1, P.tie, yaw) end -- cprail1
              end
              -- cprail1: the rails MITRED at the path's bends (each stretch ended square: a gap on the outside of a bend, two
              -- rails crossing on the inside)
              local ax0, az0, ax1, az1 = M.railEnds(path, i)
              for s = -1, 1, 2 do
                local steps = math.max(1, floor(l / 6))
                local function at(t, off)
                  local mx, mz = ax0 + (ax1 - ax0) * t, az0 + (az1 - az0) * t
                  return { a[1] + dx * t + mx * off, (a[2] or 0) + ((b[2] or 0) - (a[2] or 0)) * t + 1.5, a[3] + dz * t + mz * off }
                end
                for k = 0, steps - 1 do
                  local t0, t1 = k / steps, (k + 1) / steps
                  Models.quad(B, at(t0, 4.2 * s - 0.6), at(t1, 4.2 * s - 0.6), at(t1, 4.2 * s + 0.6), at(t0, 4.2 * s + 0.6), 0, 1, 0, P.rail)
                end
              end
            end
          end)
          newActor(st, o, m, 0, 0, 0, 0)
        end
      elseif o.kind == "crumble" then
        local nx, nz = M.tileCount(d)
        o.nx, o.nz, o.tiles, o.tileA = nx, nz, {}, {}
        local c = d.cell or 24
        for i = 1, nx do
          o.tiles[i], o.tileA[i] = {}, {}
          for j = 1, nz do
            o.tiles[i][j] = 0
            local out = d.round and (d.x0 + (i - 0.5) * c) ^ 2 + (d.z0 + (j - 0.5) * c) ^ 2 > d.round ^ 2 -- fos1: a round room: no tile beyond its wall
            if not out then o.tileA[i][j] = newActor(st, o, Models.model(st.f, "g14_tile_" .. (d.tile or "rock") .. "0", c), d.x0 + (i - 0.5) * c, (d.y or 0) + 0.05, d.z0 + (j - 0.5) * c, 0) end
          end
        end
        M.resetCrumble(st, o)
      elseif o.kind == "belt" then
        o.f = d.f or 0
        o.p14box = nil
        local len, w = d.len or 100, d.w or 30
        local m = ownModel(st.f, ("g14_chev/%d/%d"):format(len, w), function(B)
          for z = 10, len - 24, 20 do
            for s = -1, 1, 2 do box(B, s * w * 0.18, z + 4, 1.7, 2.0, w * 0.2, 1.1, P.chevron, s * 0.6, false) end -- cpzf2: 2.0 (was 1.95 = the belt's own top)
          end
        end)
        o.chev = newActor(st, o, m, o.x, (o.y or 0), o.z, o.f)
      elseif o.kind == "crane" then
        o.at = d.at or 1
        st.g14.cranes[o.id] = o
        local g = d.girder or { 32, 44 }
        o.girder = newActor(st, o, Models.model(st.f, "g14_girder", { g[1], g[2] }), 0, 0, 0, 0)
        -- the stops' pits (drawn) and their colliders
        local m = ownModel(st.f, "g14_pits/" .. o.id .. "/" .. tostring(st.f.rec and st.f.rec.name), function(B)
          for _, sp in ipairs(d.stops) do
            local gp = sp.gap
            if gp then
              local w2, d2 = (gp[3] - gp[1]) / 2, (gp[4] - gp[2]) / 2
              local cx, cz = (gp[1] + gp[3]) / 2, (gp[2] + gp[4]) / 2
              box(B, cx, cz, (sp.y or 0) - 0.4, (sp.y or 0) + 0.15, w2, d2, P.hole, 0, false)
              for s = -1, 1, 2 do box(B, cx + s * (w2 + 1), cz, (sp.y or 0), (sp.y or 0) + 1.2, 1, d2 + 2, P.crane) end
              for s = -1, 1, 2 do box(B, cx, cz + s * (d2 + 1), (sp.y or 0), (sp.y or 0) + 1.2, w2 + 2, 1, P.crane) end
            end
          end
        end)
        newActor(st, o, m, 0, 0, 0, 0)
        if d.rail then
          local r = d.rail
          local mr = ownModel(st.f, "g14_crail/" .. o.id .. "/" .. tostring(st.f.rec and st.f.rec.name), function(B)
            local x0, z0, x1, z1, h = r[1], r[2], r[3], r[4], r[5] or 70
            box(B, (x0 + x1) / 2, (z0 + z1) / 2, h, h + 4, math.max(2, (x1 - x0) / 2), math.max(2, (z1 - z0) / 2), P.crane)
          end)
          newActor(st, o, mr, 0, 0, 0, 0)
        end
        o.hang = 0
        M.placeGirder(st, o)
      elseif o.kind == "console" or o.kind == "pump" or o.kind == "statue" or o.kind == "receiver" or o.kind == "beam" or o.kind == "mirror" then
        o.p14box = boxAround(o.x, o.z, d.r or 8)
        if o.kind == "mirror" then o.state = d.state or 0 end
        if o.kind == "receiver" and d.flag then
          local ok, v = pcall(session.store.flag, session.store, d.flag)
          if ok and v then o.lit = true; o.latched = true end
        end
        if o.kind == "statue" then
          local tr = st.g14.trials[d.trial] or { next = 1, of = 0, list = {} }
          st.g14.trials[d.trial] = tr
          tr.list[#tr.list + 1] = o
          tr.of = math.max(tr.of, d.of or 0, d.order or 0)
          if d.flag then tr.flag = d.flag end
        end
      elseif o.kind == "tide" then
        local lv = d.levels or { 0, 12, 24 }
        o.level = d.level or 1
        o.h = lv[o.level]
        o.to = nil
        st.g14.tides[o.id] = o
        local w, dd = d.x1 - d.x0, d.z1 - d.z0
        o.water = newActor(st, o, waterModel(st.f, w, dd), (d.x0 + d.x1) / 2, o.h, (d.z0 + d.z1) / 2, 0)
        if o.water then o.water.hidden = o.h < 0.5 end
      end
    end
  end
  -- trials already done (a latched flag): every statue lit
  for _, tr in pairs(st.g14.trials) do
    if tr.flag then
      local ok, v = pcall(session.store.flag, session.store, tr.flag)
      if ok and v then tr.done = true; for _, s in ipairs(tr.list) do s.lit = true end end
    end
  end
  st.g14.any = any
  if any then
    local Obst = require("src.colosseum.plus.hm.HmObstacles")
    for _, o in ipairs(st.list) do if o.kind == "statue" or o.kind == "receiver" or o.kind == "mirror" then Obst.refreshModel(st, o) end end
    M.applyColliders(st)
    -- latched receivers act again (their gates open as left)
    for _, o in ipairs(st.list) do if o.kind == "receiver" and o.latched then M.receiverAct(st, o, true) end end
    for _, tr in pairs(st.g14.trials) do if tr.done then local last = tr.list[#tr.list]; for _, s in ipairs(tr.list) do if (s.def.order or 0) == tr.of then last = s end end; M.trialAct(st, last, true) end end
  end
  st.g14coll = st.coll
end

-- every collider we own (after a build / a new collision object)
function M.applyColliders(st)
  for _, o in ipairs(st.list) do
    if o.kind == "crane" then
      for i, sp in ipairs(o.def.stops) do
        if sp.gap then
          local bridged = (i == o.at) and not o.moving
          setDyn(st, o.id .. "_gap" .. i, (not bridged) and { sp.gap[1], sp.gap[2], sp.gap[3], sp.gap[4] } or nil)
        end
      end
    elseif o.kind == "tide" then
      for i, b in ipairs(o.def.wade or {}) do setDyn(st, o.id .. "_wade" .. i, (o.h or 0) > (b.above or 1) and { b[1], b[2], b[3], b[4] } or nil) end
    elseif o.kind == "float" then
      M.floatSurface(st, o)
    elseif o.kind == "console" or o.kind == "pump" or o.kind == "beam" or o.kind == "receiver" or o.kind == "statue" then
      setDyn(st, o.id, { x = o.x, z = o.z, r = o.def.solidR or 6 })
    elseif o.kind == "mirror" then
      setDyn(st, o.id, { x = o.x, z = o.z, r = 5 })
    end
  end
end

-- ---- crumble ----------------------------------------------------------------------------------------------------
function M.resetCrumble(st, o)
  local d = o.def
  local Obst = require("src.colosseum.plus.hm.HmObstacles")
  for i = 1, o.nx do for j = 1, o.nz do o.tiles[i][j] = 0 end end
  for _, b in ipairs(d.broken or {}) do if o.tiles[b[1]] then o.tiles[b[1]][b[2]] = 2 end end
  o.solid = {}
  for _, s in ipairs(d.solid or {}) do o.solid[s[1] .. ":" .. s[2]] = true end
  for i = 1, o.nx do for j = 1, o.nz do M.tileModel(st, o, i, j) end end
  o.cur = nil
end
function M.tileModel(st, o, i, j)
  local a = o.tileA[i] and o.tileA[i][j]
  if not a then return end
  local s = o.tiles[i][j]
  if o.solid and o.solid[i .. ":" .. j] then s = 0 end
  setModel(st, a, "g14_tile_" .. (o.def.tile or "rock") .. s, o.def.cell or 24)
end
local function updateCrumble(st, o, p, dt)
  local d = o.def
  if abs((p.y or 0) - (d.y or 0)) > 4 then o.cur = nil; return end
  local i, j = M.tileOf(o, p.x, p.z)
  local key = i and (i .. ":" .. j)
  if key == o.cur then return end
  -- stepped OFF the last tile: it gives way
  if o.cur then
    local a, b = o.cur:match("(%d+):(%d+)")
    a, b = tonumber(a), tonumber(b)
    if o.tiles[a][b] == 1 and not o.solid[o.cur] and not d.twice then
      o.tiles[a][b] = 2
      M.tileModel(st, o, a, b)
      M.stats.breaks = M.stats.breaks + 1
      sound(st, d.breakSound or 0x2C)
      dust(st.f, { d.x0 + (a - 0.5) * (d.cell or 24), d.y or 0, d.z0 + (b - 0.5) * (d.cell or 24) })
    end
  end
  o.cur = key
  if not i then return end
  if d.twice and o.tiles[i][j] == 1 and not o.solid[key] then -- fos1: the SECOND step on a cracked tile breaks it under him
    o.tiles[i][j] = 2
    M.tileModel(st, o, i, j)
    M.stats.breaks = M.stats.breaks + 1
    sound(st, d.breakSound or 0x2C)
    dust(st.f, { d.x0 + (i - 0.5) * (d.cell or 24), d.y or 0, d.z0 + (j - 0.5) * (d.cell or 24) })
  end
  if o.tiles[i][j] == 2 and not o.solid[key] then
    -- onto a hole: the fall
    M.stats.falls = M.stats.falls + 1
    st.g14.fall = { o = o, t = 0, x = p.x, y = p.y or 0, z = p.z }
    log(("fell through %s tile %d,%d"):format(o.id, i, j))
  elseif o.tiles[i][j] == 0 and not o.solid[key] then
    o.tiles[i][j] = 1
    M.tileModel(st, o, i, j)
    M.stats.cracks = M.stats.cracks + 1
  end
end

-- ---- riders ----------------------------------------------------------------------------------------------------
local function lockRide(st, on)
  local f = st.f
  local coll = st.coll
  if on then
    st.g14.lock = st.g14.lock or { 0, 0, 0, false }
    f.autoMove = st.g14.lock
    if coll and not st.g14.collSaved then
      st.g14.collSaved = { push = rawget(coll, "pushWalls"), floor = rawget(coll, "floorAt") }
      coll.pushWalls = function(_, x, y, z) return x, z end
      coll.floorAt = function() return st.g14.rideY or 0, { nx = 0, ny = 1, nz = 0, attr = 0 } end
    end
  else
    if f.autoMove == st.g14.lock then f.autoMove = nil end
    if coll and st.g14.collSaved then
      coll.pushWalls = st.g14.collSaved.push
      coll.floorAt = st.g14.collSaved.floor
      st.g14.collSaved = nil
    end
  end
end
M.lockRide = lockRide

function M.riderPower(session, f, st, o)
  local d = o.def
  if d.power and not session.field:cond(d.power, f) then return false, "power" end
  if d.tide then
    local t = st.g14.tides[d.tide.id or d.tide[1]]
    if not t or t.to or (t.level ~= (d.tide.level or d.tide[2])) then return false, "tide" end
  end
  return true
end

function M.startRide(st, o, dir)
  local d = o.def
  st.g14.ride = { o = o, dir = dir, s = 0, len = o.len, speed = d.speed or M.RIDE_SPEED }
  lockRide(st, true)
  M.stats.rides = M.stats.rides + 1
  sound(st, d.sound or 0x44)
  log(("ride %s %s"):format(o.id, dir > 0 and "out" or "back"))
end

local function rideStep(st, dt)
  local r = st.g14.ride
  local o, d, f, p = r.o, r.o.def, st.f, st.f.player
  r.s = math.min(r.len, r.s + r.speed * dt)
  local s = r.dir > 0 and r.s or (r.len - r.s)
  local x, y, z, h = M.pathAt(d.path, s)
  if r.dir < 0 then h = (h + 180) % 360 end
  -- a raft rides on its tide's water
  if d.tide then local t = st.g14.tides[d.tide.id or d.tide[1]]; if t then y = t.h end end
  local look = d.ride or "cart"
  local seat = (look == "cart" and 5) or (look == "raft" and 2.6) or 0
  local lift = 0
  if look == "gust" or look == "updraft" then lift = 6 * sin(math.pi * r.s / math.max(1, r.len)) end
  o.x, o.y, o.z = x, y, z
  if o.actor and (look == "cart" or look == "raft") then o.actor.x, o.actor.y, o.actor.z, o.actor.facing = x, y, z, h end
  st.g14.rideY = y + seat + lift
  p.x, p.z, p.y, p.facing = x, z, y + seat + lift, h
  f.camTarget = { p.x, p.y + 9, p.z }
  if d.cam then pcall(require("src.colosseum.plus.legends.LegendRide").step, f, d, h, r, dt) end -- legends r7: the ride camera
  if f.partner then f.partner.x, f.partner.z, f.partner.y = x - sin(rad(h)) * 6, z - cos(rad(h)) * 6, y + seat + lift end
  if r.s >= r.len then
    st.g14.ride = nil
    if d.cam then pcall(require("src.colosseum.plus.legends.LegendRide").finish, f, r) end -- legends r7: the room's camera back
    o.at = (r.dir > 0) and #d.path or 1
    -- step off beside the vehicle (the exits), or stay where the path ends
    local ex = d.exits and d.exits[o.at == 1 and 1 or 2]
    if ex then p.x, p.z = ex[1], ex[2]; p.y = ex[3] or y; if f.partner then f.partner.x, f.partner.z, f.partner.y = ex[1], ex[2] + 6, ex[3] or y end end
    st.g14.rideY = nil
    lockRide(st, false)
    if (look == "gust" or look == "updraft") and o.actor then
      -- a wind pad stays where it blows from
      local x0, y0, z0 = M.pathAt(d.path, 0)
      o.x, o.y, o.z = x0, y0, z0
      o.at = 1
      o.actor.x, o.actor.y, o.actor.z = x0, y0, z0
    end
    o.p14box = boxAround(o.x, o.z, d.r or 12)
    o.cool = 0.8
    sound(st, d.sound or 0x44)
  end
end

-- ---- crane -------------------------------------------------------------------------------------------------------
function M.placeGirder(st, o)
  local sp = o.def.stops[o.at]
  if not sp then return end
  local gx, gz = sp.x, sp.z
  if sp.gap then gx, gz = (sp.gap[1] + sp.gap[3]) / 2, (sp.gap[2] + sp.gap[4]) / 2 end
  o.gx, o.gz, o.gy = gx, gz, (sp.y or 0)
  if not o.girder then return end
  o.girder.x, o.girder.y, o.girder.z, o.girder.facing = gx, (sp.y or 0) + o.hang, gz, sp.f or 0
end
function M.moveCrane(st, o, to)
  if o.moving or to == o.at then return false end
  local sp = o.def.stops[to]
  local tx, tz = sp.x, sp.z
  if sp.gap then tx, tz = (sp.gap[1] + sp.gap[3]) / 2, (sp.gap[2] + sp.gap[4]) / 2 end
  o.moving = { to = to, phase = "up", fx = o.gx, fz = o.gz, tx = tx, tz = tz, t = 0, ty = sp.y or 0, f = sp.f or 0 }
  M.applyColliders(st) -- (its old gap opens as the girder lifts out)
  M.stats.craneMoves = M.stats.craneMoves + 1
  sound(st, 0x44)
  log(("crane %s -> stop %d"):format(o.id, to))
  return true
end
local function craneStep(st, o, dt)
  local mv = o.moving
  if not mv then return end
  mv.t = mv.t + dt
  local LIFT = 30
  if mv.phase == "up" then
    o.hang = math.min(LIFT, mv.t / 0.7 * LIFT)
    if mv.t >= 0.7 then mv.phase, mv.t = "move", 0; mv.dist = sqrt((mv.tx - mv.fx) ^ 2 + (mv.tz - mv.fz) ^ 2) end
  elseif mv.phase == "move" then
    local u = mv.dist > 0 and math.min(1, mv.t * M.CRANE_SPEED / mv.dist) or 1
    local e = u * u * (3 - 2 * u)
    o.gx, o.gz = mv.fx + (mv.tx - mv.fx) * e, mv.fz + (mv.tz - mv.fz) * e
    if u >= 1 then mv.phase, mv.t = "down", 0; o.gy = mv.ty end
  else
    o.hang = math.max(0, LIFT - mv.t / 0.7 * LIFT)
    if mv.t >= 0.7 then o.hang = 0; o.at = mv.to; o.moving = nil; M.applyColliders(st); sound(st, 0x44) end
  end
  if o.girder then o.girder.x, o.girder.y, o.girder.z, o.girder.facing = o.gx, (o.gy or 0) + o.hang, o.gz, mv.f end
end

-- ---- tide / floats ------------------------------------------------------------------------------------------------
function M.floatSurface(st, o)
  local t = st.g14 and st.g14.tides[o.def.tide]
  local h = t and t.h or 0
  local w, d = (o.def.w or 30) / 2, (o.def.d or 30) / 2
  if st.coll and st.coll.setLift then st.coll:setLift("g14_" .. o.id, { o.x - w, o.z - d, o.x + w, o.z + d, h }) end
  if o.actor then o.actor.y = h end
end
function M.setTide(st, t, level)
  local lv = t.def.levels or { 0, 12, 24 }
  if not lv[level] or level == t.level then return false end
  t.level, t.to = level, lv[level]
  M.stats.tides = M.stats.tides + 1
  -- the basin's way in shuts the moment water comes
  for i, b in ipairs(t.def.wade or {}) do if t.to > (b.above or 1) then setDyn(st, t.id .. "_wade" .. i, { b[1], b[2], b[3], b[4] }) end end
  sound(st, 0x44)
  log(("tide %s -> level %d (%.0f)"):format(t.id, level, t.to))
  return true
end
local function tideStep(st, t, dt)
  if not t.to then return end
  local p = st.f.player
  local step = M.TIDE_SPEED * dt
  local nh = t.h + math.max(-step, math.min(step, t.to - t.h))
  -- floats carry anyone standing on them
  for _, o in ipairs(st.list) do
    if o.kind == "float" and o.def.tide == t.id then
      local w, d = (o.def.w or 30) / 2, (o.def.d or 30) / 2
      if p and abs(p.x - o.x) <= w and abs(p.z - o.z) <= d and abs((p.y or 0) - t.h) <= 3 then p.y = nh end
    end
  end
  t.h = nh
  if abs(t.to - t.h) < 0.01 then
    t.h = t.to; t.to = nil
    for i, b in ipairs(t.def.wade or {}) do setDyn(st, t.id .. "_wade" .. i, t.h > (b.above or 1) and { b[1], b[2], b[3], b[4] } or nil) end
  end
  if t.water then t.water.y = t.h; t.water.hidden = t.h < 0.5 end
  for _, o in ipairs(st.list) do if o.kind == "float" and o.def.tide == t.id then M.floatSurface(st, o) end end
end

-- ---- the beam ------------------------------------------------------------------------------------------------------
local function beamModel(st, segs, y)
  local parts = {}
  for _, s in ipairs(segs) do parts[#parts + 1] = ("%.0f,%.0f,%.0f,%.0f"):format(s[1], s[2], s[3], s[4]) end
  local key = "g14_beam/" .. table.concat(parts, ";") .. "/" .. tostring(y)
  return ownModel(st.f, key, function(B)
    for _, s in ipairs(segs) do
      local cx, cz = (s[1] + s[3]) / 2, (s[2] + s[4]) / 2
      local hw, hd = math.max(1.2, abs(s[3] - s[1]) / 2), math.max(1.2, abs(s[4] - s[2]) / 2)
      box(B, cx, cz, y - 1.4, y + 1.4, hw, hd, P.beam, 0, false)
      box(B, cx, cz, y - 3, y + 3, hw + 1.5, hd + 1.5, { 255, 236, 160, 60 }, 0, false)
    end
  end, true)
end
function M.updateBeams(session, st, f)
  local items, blockers = {}, {}
  for _, o in ipairs(st.list) do
    if o.kind == "mirror" then items[#items + 1] = { kind = "mirror", x = o.x, z = o.z, state = o.state or 0, id = o.id }
    elseif o.kind == "receiver" and not (o.lit and o.latched) then items[#items + 1] = { kind = "receiver", x = o.x, z = o.z, id = o.id } end -- (a latched crystal lets the light pass on)
  end
  -- what stops light: the room's walls and closed gates / solid obstacles (not our own consoles)
  if st.coll then
    for _, b in ipairs(st.coll.boxes or {}) do blockers[#blockers + 1] = b end
    for id, s in pairs(st.coll.dyn or {}) do if id:find("^hm_") and s[1] then blockers[#blockers + 1] = s end end -- (closed gates; pits / puzzles let light over)
  end
  local any = false
  for _, o in ipairs(st.list) do
    if o.kind == "beam" then
      any = true
      local on = not o.def.power or session.field:cond(o.def.power, f)
      local segs, hits = {}, {}
      if on then
        local dx, dz = M.dirOf(o.def.f or 0)
        segs, hits = M.trace(o.x + dx * 6, o.z + dz * 6, dx, dz, items, blockers, o.def.len or 900)
      end
      local y = (o.y or 0) + (o.def.beamY or 18)
      local key = table.concat((function() local t = {} for _, s in ipairs(segs) do t[#t + 1] = ("%.0f %.0f %.0f %.0f"):format(s[1], s[2], s[3], s[4]) end return t end)(), "|")
      if key ~= o.beamKey then
        o.beamKey = key
        if o.beamA then o.beamA.hidden = true end
        if #segs > 0 then
          local m = beamModel(st, segs, y)
          if m and m.mesh then
            if not o.beamA then o.beamA = newActor(st, o, m, 0, 0, 0, 0) else o.beamA.m = m; o.beamA.hidden = false end
          end
        end
        -- in a dark room the beam lights its own path
        if st.dark then
          st.dark.pools = st.dark.pools or {}
          for i = #st.dark.pools, 1, -1 do if st.dark.pools[i].g14 == o.id then table.remove(st.dark.pools, i) end end
          for _, s in ipairs(segs) do
            local l = sqrt((s[3] - s[1]) ^ 2 + (s[4] - s[2]) ^ 2)
            local n = math.max(1, floor(l / 34))
            for k = 0, n do
              local t = k / n
              st.dark.pools[#st.dark.pools + 1] = { id = "g14b_" .. o.id, g14 = o.id, x = s[1] + (s[3] - s[1]) * t, z = s[2] + (s[4] - s[2]) * t, r = 26, y = 0, on = true, a = 1, forced = true }
            end
          end
        end
      end
      for _, id in ipairs(hits) do
        local r = st.byId[id]
        if r and not r.lit then
          r.lit = true
          M.stats.beamHits = M.stats.beamHits + 1
          require("src.colosseum.plus.hm.HmObstacles").refreshModel(st, r)
          if r.def.flag then pcall(session.store.setFlag, session.store, r.def.flag, true); r.latched = true end
          M.receiverAct(st, r, false)
          pcall(function() session:toast(r.def.toast or "The crystal blazes with light!", 2.5) end)
        end
      end
      -- an unlatched receiver goes dark when the beam leaves it
      for _, r in ipairs(st.list) do
        if r.kind == "receiver" and r.lit and not r.latched and r.def.beam == o.id then
          local still = false
          for _, id in ipairs(hits) do if id == r.id then still = true end end
          if not still then r.lit = false; require("src.colosseum.plus.hm.HmObstacles").refreshModel(st, r) end
        end
      end
    end
  end
  return any
end
function M.receiverAct(st, r, quiet)
  local Obst = require("src.colosseum.plus.hm.HmObstacles")
  local d = r.def
  if d.opens then local g = st.byId[d.opens]; if g and g.kind == "gate" then g.bySwitch = true; Obst.setGate(st, g, true); if quiet and g.actor then g.actor.y = g.y - 24; g.actor.hidden = true end end end
  if d.act then pcall(Obst.act, st, d.act, true, true) end -- (HmObstacles.act runs M.act by its "-- plus14" line)
end

-- ---- trials (statues) -----------------------------------------------------------------------------------------------
function M.trialAct(st, s, quiet)
  local Obst = require("src.colosseum.plus.hm.HmObstacles")
  local d = s and s.def or {}
  if d.opens then local g = st.byId[d.opens]; if g and g.kind == "gate" then g.bySwitch = true; Obst.setGate(st, g, true); if quiet and g.actor then g.actor.y = g.y - 24; g.actor.hidden = true end end end
  if d.act then pcall(Obst.act, st, d.act, true, true) end -- (HmObstacles.act runs M.act by its "-- plus14" line)
end
-- touch a statue: "next" | "done" | "wrong" | "lit"
function M.touch(session, st, s)
  local tr = st.g14.trials[s.def.trial]
  if not tr then return "wrong" end
  if tr.done or s.lit then return "lit" end
  local Obst = require("src.colosseum.plus.hm.HmObstacles")
  if (s.def.order or 0) == tr.next then
    s.lit = true
    Obst.refreshModel(st, s)
    tr.next = tr.next + 1
    sound(st, 0x44)
    if tr.next > tr.of then
      tr.done = true
      M.stats.trials = M.stats.trials + 1
      if tr.flag then pcall(session.store.setFlag, session.store, tr.flag, true) end
      M.trialAct(st, s, false)
      log("trial " .. tostring(s.def.trial) .. " done")
      return "done"
    end
    return "next"
  end
  -- the wrong statue: every statue of the trial goes dark again
  for _, q in ipairs(tr.list) do if q.lit then q.lit = false; Obst.refreshModel(st, q) end end
  tr.next = 1
  M.stats.trialResets = M.stats.trialResets + 1
  dust(st.f, { s.x, s.y or 0, s.z })
  return "wrong"
end

-- ---- act lists (levers, plates, type puzzles, receivers, trials can name these too) ----------------------------------
--   belts = { ids } (reverse), tides = { { id, level } }, cranes = { { id, stop } }, riders = { ids } (power on: nothing)
function M.act(st, def, quiet)
  local n = 0
  if not (st and st.byId) then return 0 end
  for _, id in ipairs(def.belts or {}) do
    local b = st.byId[id]
    if b and b.kind == "belt" then b.f = ((b.f or 0) + 180) % 360; if b.chev then b.chev.facing = b.f end; n = n + 1 end
  end
  for _, t in ipairs(def.tides or {}) do
    local o = st.byId[t[1] or t.id]
    if o and o.kind == "tide" and M.setTide(st, o, t[2] or t.level) then n = n + 1 end
  end
  for _, c in ipairs(def.cranes or {}) do
    local o = st.byId[c[1] or c.id]
    if o and o.kind == "crane" and M.moveCrane(st, o, c[2] or c.stop) then n = n + 1 end
  end
  return n
end

-- ---- per frame -------------------------------------------------------------------------------------------------
function M.update(session, f, st, dt)
  local g = st.g14
  if not (g and g.any) then return end
  local p = f.player
  if not p then return end
  if st.g14coll ~= st.coll then st.g14coll = st.coll; M.applyColliders(st) end
  -- a fall through a crumbling floor: sink, then back to the field's start, the tiles whole again
  if g.fall then
    local fl = g.fall
    fl.t = fl.t + dt
    lockRide(st, true)
    g.rideY = fl.y - math.min(24, fl.t * 60)
    p.x, p.z, p.y = fl.x, fl.z, g.rideY
    if fl.t >= 0.45 then
      local fr = fl.o.def.fallRoom -- fos1: he lands on the FLOOR BELOW, on the spot nearest to where he fell
      if fr and session.field and session.field.warp then
        g.fall, g.rideY = nil, nil
        lockRide(st, false)
        local at = M.landing(fr.spots, fl.x, fl.z)
        if session.field:warp(fr.room, fr.entry or 1) then
          if at and session.field.pendingWarp then session.field.pendingWarp.at = { at[1], at[2] } end -- play1: { x, z } (it was { x, 0, z }: z = 0)
          pcall(function() session:toast(fl.o.def.fallLine or "CRASH! The floor gave way - Wes lands on the floor below!", 2.5) end)
          sound(st, fl.o.def.fallSound or 0x2C)
          return
        end
      end
      local to = fl.o.def.fallTo or { fl.o.def.x0 - 20, fl.o.def.y or 0, fl.o.def.z1 + 20 }
      p.x, p.y, p.z = to[1], to[2] or 0, to[3]
      p.facing = to[4] or p.facing
      if f.partner then f.partner.x, f.partner.y, f.partner.z = to[1], to[2] or 0, to[3] + 6 end
      g.fall = nil
      g.rideY = nil
      lockRide(st, false)
      M.resetCrumble(st, fl.o)
      pcall(function() session:toast(fl.o.def.fallLine or (fl.o.def.tile == "ice" and "SPLASH! The thin ice gave way..." or "CRASH! The floor gave way..."), 2.5) end)
      sound(st, fl.o.def.fallSound or 0x2C)
    end
    return
  end
  if g.ride then rideStep(st, dt) return end
  local idle = session.field:idle(f) and not st.climb
  for _, o in ipairs(st.list) do
    local k = o.kind
    if k == "crumble" and idle then updateCrumble(st, o, p, dt)
    elseif k == "belt" then
      local u, v, dx, dz
      local r = rad(o.f or 0)
      dx, dz = sin(r), cos(r)
      local px, pz = p.x - o.x, p.z - o.z
      u, v = px * dx + pz * dz, px * dz - pz * dx
      -- (the strip runs from the belt's origin along its ORIGINAL facing; a reversed belt keeps its strip)
      local r0 = rad(o.def.f or 0)
      local ux, uz = sin(r0), cos(r0)
      local u0, v0 = px * ux + pz * uz, px * uz - pz * ux
      if idle and u0 > 0 and u0 < (o.def.len or 100) and abs(v0) < (o.def.w or 30) / 2 and abs((p.y or 0) - (o.y or 0)) <= 4 then
        local sp = o.def.speed or M.BELT_SPEED
        local coll = st.coll or f.coll
        local tx, tz = p.x + dx * sp * dt, p.z + dz * sp * dt
        if coll and coll.pushWalls then tx, tz = coll:pushWalls(tx, p.y or 0, tz, 4.5, 17) end
        p.x, p.z = tx, tz
        M.stats.belts = M.stats.belts + 1
      end
      if o.chev then
        -- the chevrons crawl along the belt (a 20 u cycle inside its length)
        o.chevT = ((o.chevT or 0) + dt * (o.def.speed or M.BELT_SPEED)) % 20
        local sgn = ((o.f or 0) - (o.def.f or 0)) % 360 == 0 and 1 or -1
        local off = sgn > 0 and o.chevT or (20 - o.chevT)
        o.chev.x, o.chev.z = o.x + ux * (off - 10 + 10), o.z + uz * (off - 10 + 10)
        o.chev.facing = o.def.f or 0
      end
    elseif k == "rider" then
      if o.cool then o.cool = o.cool - dt; if o.cool <= 0 then o.cool = nil end end
      -- auto riders (wind tunnels, updrafts): stepping onto the start pad carries Wes
      if o.def.auto and idle and not o.cool and o.at == 1 then
        local x0, y0, z0 = M.pathAt(o.def.path, 0)
        if (p.x - x0) ^ 2 + (p.z - z0) ^ 2 <= (o.def.r or 12) ^ 2 and abs((p.y or 0) - y0) <= 4 then
          local ok = M.riderPower(session, f, st, o)
          if ok then M.startRide(st, o, 1) end
        end
      end
      -- a raft floats on its tide while it waits
      if o.def.tide and o.actor then local t = g.tides[o.def.tide.id or o.def.tide[1]]; if t then o.y = t.h; o.actor.y = t.h end end
      if o.wind then o.wind.facing = (o.wind.facing or 0) + dt * 120 end
    elseif k == "crane" then craneStep(st, o, dt)
    elseif k == "tide" then tideStep(st, o, dt)
    end
  end
  g.beamT = (g.beamT or 0) + dt
  if g.beamT > 0.2 then g.beamT = 0; M.updateBeams(session, st, f) end
end

-- ---- the A press scripts (PlusScript runner, ns "hm") ---------------------------------------------------------------
local function words(session, key)
  local s = require("src.colosseum.plus.PlusContent").text(session.watcher.content, "g14", key, "en")
  if type(s) == "table" then s = table.concat(s, " ") end
  return tostring(s or key)
end
function M.script(session, f, st, o)
  if not M.KINDS[o.kind] then return nil end
  local d = o.def
  local k = o.kind
  local look = d.look and (d.look:find("%.") and d.look or nil)
  return function(p)
    if k == "rider" then
      local ok, why = M.riderPower(session, f, st, o)
      if look then p.say(look) end
      if not ok then p.say(d.dead or (why == "tide" and "g14.raft_tide" or "g14.rider_dead")); return end
      if d.auto then return end
      local back = o.at ~= 1
      if back and d.back == false then p.say("g14.rider_end"); return end
      if not p.yesno(d.ask or (back and "g14.ride_back" or "g14.ride_ask")) then return end
      M.startRide(st, o, back and -1 or 1)
      p.wait(o.len / (d.speed or M.RIDE_SPEED) + 0.2)
      return
    end
    if k == "console" then
      local c = st.byId[d.crane]
      if look then p.say(look) else p.say("g14.console_look") end
      if not (c and c.kind == "crane") then return end
      if c.moving then p.say("g14.crane_busy"); return end
      local labels = {}
      for i, sp in ipairs(c.def.stops) do labels[i] = (sp.name and words(session, sp.name:gsub("^g14%.", ""))) or ("STOP " .. i) end
      for i, sp in ipairs(c.def.stops) do if sp.name and sp.name:find("%.") then local s2 = require("src.colosseum.plus.PlusContent").text(session.watcher.content, "g14", sp.name, "en"); labels[i] = type(s2) == "table" and table.concat(s2, " ") or tostring(s2 or labels[i]) end end
      labels[#labels + 1] = words(session, "cancel")
      local i = p.choose and p.choose("g14.crane_ask", labels) or nil
      if not i or i > #c.def.stops then return end
      if i == c.at then p.say("g14.crane_there"); return end
      M.moveCrane(st, c, i)
      p.wait(2.2)
      return
    end
    if k == "pump" then
      local t = st.byId[d.tide]
      if look then p.say(look) else p.say("g14.pump_look") end
      if not (t and t.kind == "tide") then return end
      if d.power and not session.field:cond(d.power, f) then p.say(d.dead or "g14.pump_dead"); return end
      if t.to then p.say("g14.pump_busy"); return end
      local labels = {}
      for i in ipairs(t.def.levels or { 0, 12, 24 }) do labels[i] = words(session, ({ "level_low", "level_mid", "level_high", "level_4" })[i] or "level_4") end
      labels[#labels + 1] = words(session, "cancel")
      local i = p.choose and p.choose("g14.pump_ask", labels) or nil
      if not i or i > #(t.def.levels or { 0, 12, 24 }) then return end
      -- cpmine5: a SLUICE (`pair = "<tide id>"`): one watergate between two basins - the paired basin goes to the mirrored
      -- level (this one LOW = that one HIGH); "already there" only when neither basin would move
      local t2 = d.pair and st.byId[d.pair]
      if t2 and t2.kind ~= "tide" then t2 = nil end
      local i2 = t2 and (#(t2.def.levels or { 0, 12, 24 }) + 1 - i) or nil
      if i == t.level and not (t2 and i2 ~= t2.level) then p.say("g14.pump_there"); return end
      if t2 and t2.to then p.say("g14.pump_busy"); return end
      local h0 = t.h
      if i ~= t.level then M.setTide(st, t, i) end
      local far = math.abs((t.to or t.h) - h0)
      if t2 and i2 ~= t2.level then local h2 = t2.h; M.setTide(st, t2, i2); far = math.max(far, math.abs((t2.to or t2.h) - h2)) end
      if d.sound then sound(st, d.sound) end -- cpmine5: the rushing water / the gate's own sound
      if d.flag then pcall(function() session.store:setFlag(d.flag, true) end) end -- cpmine5: the first turn latches a flag (journal / text)
      p.wait(far / M.TIDE_SPEED + 0.3)
      return
    end
    if k == "mirror" then
      p.say(look or "g14.mirror_look")
      if d.fixed then return end
      if not p.yesno("g14.mirror_ask") then return end
      o.state = 1 - (o.state or 0)
      M.stats.mirrors = M.stats.mirrors + 1
      require("src.colosseum.plus.hm.HmObstacles").refreshModel(st, o)
      sound(st, 0x44)
      st.g14.beamT = 1
      p.wait(0.3)
      return
    end
    if k == "receiver" then p.say(o.lit and (d.litLook or "g14.receiver_lit") or (look or "g14.receiver_look")); return end
    if k == "beam" then p.say(look or "g14.beam_look"); return end
    if k == "statue" then
      p.say(look or "g14.statue_look")
      local tr = st.g14.trials[d.trial]
      if (tr and tr.done) or o.lit then p.say("g14.statue_lit"); return end
      if not p.yesno("g14.statue_ask") then return end
      local r = M.touch(session, st, o)
      if r == "done" then p.say(d.doneLine or "g14.trial_done")
      elseif r == "next" then p.say("g14.statue_glow")
      elseif r == "wrong" then p.say("g14.trial_wrong") end
      return
    end
    p.say(look or "g14.floor_look")
  end
end

-- the content check of one entity (PlusContent's validator)
function M.validate(e, err)
  local k = e.kind
  if not M.KINDS[k] then return end
  if k == "rider" then
    if type(e.path) ~= "table" or #e.path < 2 then err("path", "a rider needs a path of 2+ points { x, y, z }") end
    if e.ride and not ({ cart = true, raft = true, gust = true, updraft = true })[e.ride] then err("ride", "cart, raft, gust or updraft") end
  elseif k == "crumble" or k == "tide" then
    for _, f2 in ipairs({ "x0", "z0", "x1", "z1" }) do if type(e[f2]) ~= "number" then err(f2, "a number") end end
  elseif k == "crane" then
    if type(e.stops) ~= "table" or #e.stops < 2 then err("stops", "a crane needs 2+ stops") end
  elseif k == "console" then
    if type(e.crane) ~= "string" then err("crane", "the crane's id") end
  elseif k == "pump" or k == "float" then
    if type(e.tide) ~= "string" then err("tide", "the tide's id") end
  elseif k == "statue" then
    if type(e.trial) ~= "string" or type(e.order) ~= "number" then err("trial", "trial id + order") end
  elseif k == "belt" then
    if type(e.len) ~= "number" then err("len", "a number") end
  end
end

return M
