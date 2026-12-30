-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 2: TERRAIN RELIEF for the assembled outdoor rooms (COLOSSEUM_PLUS.md 17.18 / 19.6).
--
-- An assembled room (hm/HmGround) has a flat floor at y 0: next to the disc's towns (Phenac's raised plazas and
-- stepped curbs, Agate's knolls, Pyrite's sunken lanes) it reads as a board. A room's `ground.polish.relief` record
-- gives the ground real height, in the drawn mesh AND in the collision (HmGround's floorAt), so Wes walks up and
-- down it:
--
--   relief = {
--     seed = n?,
--     noise = { amp = u, scale = u }?,               -- gentle rolling everywhere (peak-to-peak ~ 2 x amp)
--     mounds = { { x, z, rx, rz?, h, rot? (deg) } }?, -- smooth bumps: knolls, dunes (rz / rot: long dunes); h < 0 = a hollow
--     ridges = { { pts = { { x, z } }, w, h } }?,    -- along a polyline (dune crests; h < 0 = a sunken lane)
--     trails = u?,                                    -- sink every polish trail by u (its own width): worn, sunken paths
--     shore = { { water = "<obstacle id>" | { x, z, r }, band?, rise?, depth?, wav?, edge?, foam? } }?,
--         -- a water circle's shore: the land rises `rise` over `band` u inland; the bed falls under the water to
--         -- `depth`; the waterline wanders `wav` u out from the collision edge (a shaped shoreline, never inside
--         -- the walkable land); a FOAM strip along it, a WET SAND band above it, the bed darkening with depth
--     plazas = { { x0, z0, x1, z1, h, steps?, sw?, s?, curb?, tint? } }?, -- raised plazas with STEPPED CURBS (each
--         -- riser h / (steps + 1) <= the field's step): curb stone sides, paving top (polish / terrain surfaces)
--     flat = { { x, z, r } }?,                        -- more flat spots (the auto pads cover buildings, doors,
--                                                     -- entries, people, signs and plazas)
--     shade = { k?, dx?, dz?, palms? }?,              -- BAKED SHADE: soft ground shadows beside the buildings (offset
--                                                     -- away from the sun) and under palms / trees; warm sun, cool shade
--     tint = { r, g, b }?,                            -- a mood multiplier on the ground (1 = none)
--   }
--
-- Buildings, doors, entries, people and signs stand on FLAT PADS (the relief eases to the pad centre's own height),
-- so every door, NPC and prop keeps its place; props / people snap to the floor as before (PlusField: within a
-- step x 2). Everything is original geometry and arithmetic; the pictures stay disc atlas rectangles by reference.

local M = {}
M.stats = { binds = 0, extends = 0, tris = 0, split = 0, ms = 0, gridMs = 0, plazas = 0, foam = 0 }
local floor, min, max, abs, sqrt, cos, sin, atan2 = math.floor, math.min, math.max, math.abs, math.sqrt, math.cos, math.sin, math.atan2
local pi = math.pi
M.GRID = 5       -- collision / mesh sample spacing (u)
M.LOWY = 3       -- vertices at or below this follow the ground fully
M.FADEY = 30     -- ... fading to none LOWY + FADEY above it
M.MAXE = 12      -- ground triangles are split until their edges are about this long
M.MAXLEVEL = 2
M.WATER_Y = 0.4  -- hm/HmModels' water disc
M.SUN = { -0.46, 0.8, -0.38 } -- the baked light's direction (unit): from the back left, as the disc towns' shadows fall (toward the lower right)

local function TT() return require("src.colosseum.plus.town.TownTerrain") end

-- building footprints (half extents) by kit shell: the kits' own w / d (assets/catalog/bk_*.lua)
M.KIT = { shell_hut = { 40, 32 }, shell_house = { 64, 48 }, shell_house2 = { 64, 48 }, shell_lhouse = { 52, 44, wing = 30 },
  shell_shop = { 72, 48 }, shell_tower = { 40, 40 }, shell_hall = { 112, 72, wing = 36 }, shell_terrace = { 80, 52 },
  shell_warehouse = { 88, 56 }, shell_shack = { 40, 30 }, shell_boathouse = { 60, 44 }, shell_cottage = { 52, 40 }, shell_netloft = { 44, 34 } }

local function smooth(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end
M.smooth = smooth

-- ---- the smooth height (pure) ---------------------------------------------------------------------------------
local function segDist(px, pz, ax, az, bx, bz)
  local dx, dz = bx - ax, bz - az
  local L2 = dx * dx + dz * dz
  local t = L2 > 0 and max(0, min(1, ((px - ax) * dx + (pz - az) * dz) / L2)) or 0
  local qx, qz = ax + dx * t - px, az + dz * t - pz
  return sqrt(qx * qx + qz * qz)
end
M.segDist = segDist

-- a water circle of the room (obstacle id or literal)
local function waterOf(room, w)
  if type(w) == "table" then return { x = w.x or w[1], z = w.z or w[2], r = w.r or w[3] } end
  for _, o in ipairs((room and room.obstacles) or {}) do
    if o.id == w and o.r then return { x = o.x or 0, z = o.z or 0, r = o.r, def = o } end -- (polish12: def = a shaped pool's outline)
  end
  return nil
end

-- polish12: the shore's radius at bearing a - a shaped pool's own outline (polish/PolishWater), else its circle
local function rad(s, a)
  if s.def and s.def.shape then local okW, W = pcall(require, "src.colosseum.plus.polish.PolishWater"); if okW and W.shaped(s.def) then return W.radiusAt(s.def, a) end end
  return s.r
end
M.shoreR = rad

-- the waterline's distance into the water from the collision edge at angle a of a circle (never < 1)
function M.wander(sh, a, seed)
  local vn = TT().vnoise
  local w = sh.wav or 12
  local cx, cz = cos(a) * sh.r, sin(a) * sh.r -- (periodic round the circle: no seam)
  return (sh.edge or 1.5) + w * (0.65 * vn(cx / 31, cz / 31, seed) + 0.35 * vn(cx / 9 + 50, cz / 9, seed + 2))
end

-- the shore height at signed depth dd (> 0 inside the water circle) with the waterline at c
function M.shoreH(sh, dd, c)
  local rise, band, depth = sh.rise or 3, sh.band or 40, sh.depth or 9
  local top = M.WATER_Y + 0.9
  if dd <= 0 then return top + (rise - top) * smooth(-dd / band) end
  if dd <= c then return top - (top - M.WATER_Y) * (dd / c) end
  return max(-depth, M.WATER_Y - (dd - c) * (sh.slope or 0.32))
end

-- raw smooth height at (x, z) (no pads): R = the bound record (see M.bind)
function M.raw(R, x, z)
  local h = 0
  local rl = R.relief
  local seed = R.seed
  local vn = TT().vnoise
  local nz = rl.noise
  if nz then
    local s = nz.scale or 80
    h = h + (nz.amp or 1.5) * ((vn(x / s, z / s, seed) - 0.5) * 2 + 0.5 * (vn(x / (s * 0.43), z / (s * 0.43), seed + 7) - 0.5) * 2)
  end
  for _, m in ipairs(rl.mounds or {}) do
    local dx, dz = x - m[1], z - m[2]
    local rx, rz = m[3], m[4] or m[3]
    if m[6] then local a = math.rad(m[6]); dx, dz = dx * cos(a) + dz * sin(a), -dx * sin(a) + dz * cos(a) end
    local d2 = (dx / rx) ^ 2 + (dz / rz) ^ 2
    if d2 < 1 then h = h + m[5] * (1 - d2) ^ 2 end
  end
  for _, r in ipairs(R.ridges) do
    local w = r.w or 20
    local best = w
    for i = 1, #r.pts - 1 do
      local a, b = r.pts[i], r.pts[i + 1]
      local d = segDist(x, z, a[1], a[2], b[1], b[2])
      if d < best then best = d end
    end
    if best < w then
      local fl = r.flat or 0
      if best <= fl then h = h + (r.h or 2)
      else local t = (best - fl) / (w - fl); h = h + (r.h or 2) * (1 - t * t) ^ 2 end
    end
  end
  for _, s in ipairs(R.shores) do
    local dx, dz = x - s.x, z - s.z
    local dist = sqrt(dx * dx + dz * dz)
    local dd = rad(s, atan2(dz, dx)) - dist
    local reach = (s.band or 40) + 2
    if dd <= -reach then h = h + (s.rise or 3)
    else
      -- near the water the shore sets the height (the land's own relief eases out toward it)
      local sv = M.shoreH(s, dd, M.wander(s, atan2(dz, dx), s.seed))
      local k = smooth((dd + reach) / reach)
      h = h * (1 - k) + sv
    end
  end
  return h
end

-- the flat pads of a room: { x, z, hx, hz, blend, round = r? }
function M.pads(room, relief)
  local out = {}
  local function rect(x, z, hx, hz, blend) out[#out + 1] = { x = x, z = z, hx = hx, hz = hz, blend = blend or 18 } end
  local function circ(x, z, r, blend) out[#out + 1] = { x = x, z = z, r = r, blend = blend or 14 } end
  for _, b in ipairs(room.buildings or {}) do
    local k = M.KIT[b.kit or "shell_house"] or { 60, 44 }
    local w, d = b.w or k[1], b.d or k[2]
    local wing = (b.wing ~= false) and (type(b.wing) == "table" and (b.wing.w or 30) or k.wing) or nil
    if wing then w = w + wing * 2 end
    local f = (b.f or 0) % 180
    local hx, hz = w / 2 + 4, d / 2 + 4
    if abs(f - 90) < 45 then hx, hz = hz, hx end
    -- polish4: a building turned off the grid (user 2026-12-17) - its pad covers the turned footprint, and its door's
    -- step-out spot stays on it (the rect grows to the turned footprint's bounds)
    local fr = math.rad(((b.f or 0) % 90 + 45) % 90 - 45)
    if abs(fr) > 0.01 then
      local c, s2 = abs(cos(fr)), abs(sin(fr))
      hx, hz = c * hx + s2 * hz, s2 * hx + c * hz
    end
    rect(b.x or 0, (b.z or 0) + 4, hx, hz + 4, 14) -- (a door apron in front)
  end
  for _, d in ipairs(room.doors or {}) do if d.x and d.z then circ(d.x, d.z, (d.r or 8) + 6, 12) end end
  for _, e in ipairs(room.entries or {}) do if e[1] and e[3] then circ(e[1], e[3], 10, 12) end end
  for _, n in ipairs(room.npcs or {}) do if n.x and n.z then circ(n.x, n.z, 4, 8) end end
  for _, o in ipairs(room.obstacles or {}) do
    if o.x and o.z and o.kind ~= "water" and o.kind ~= "deep" then circ(o.x, o.z, (o.kind == "sign") and 6 or ((o.w or 12) / 2 + 4), 12) end
  end
  for _, p in ipairs(relief.plazas or {}) do
    local sw, n = p.sw or 5, p.steps or 2
    local m = sw * (n + 1) + 4
    rect((p[1] + p[3]) / 2, (p[2] + p[4]) / 2, (p[3] - p[1]) / 2 + m, (p[4] - p[2]) / 2 + m, 14)
  end
  for _, q in ipairs(relief.flat or {}) do circ(q[1], q[2], q[3], q[4] or 16) end
  return out
end

-- a pad's weight at (x, z): 1 inside, easing to 0 over its blend
local function padW(p, x, z)
  local d
  if p.r then
    local dx, dz = x - p.x, z - p.z
    d = sqrt(dx * dx + dz * dz) - p.r
  else
    local ex, ez = abs(x - p.x) - p.hx, abs(z - p.z) - p.hz
    d = (ex > 0 and ez > 0) and sqrt(ex * ex + ez * ez) or max(ex, ez)
  end
  if d <= 0 then return 1 end
  if d >= p.blend then return 0 end
  return 1 - smooth(d / p.blend)
end
M.padW = padW

-- the smooth height with the pads: the relief eases toward each pad's own centre height
-- (overlapping pads: their heights averaged by weight - continuous, never a step where one pad hands over to the next)
function M.smoothH(R, x, z)
  local h = M.raw(R, x, z)
  local bw, sw, sh = 0, 0, 0
  for _, p in ipairs(R.pads) do
    if x > p.x0 and x < p.x1 and z > p.z0 and z < p.z1 then
      local w = padW(p, x, z)
      if w > 0 then
        sw, sh = sw + w, sh + w * p.h
        if w > bw then bw = w end
      end
    end
  end
  if bw > 0 then h = h * (1 - bw) + (sh / sw) * bw end
  return h
end

-- does pad q (its centre) lie on pad p or its blend? (a door / entry / person by a building takes the building's level)
local function touches(p, q)
  if p.r then
    local dx, dz = q.x - p.x, q.z - p.z
    return dx * dx + dz * dz <= (p.r + p.blend) ^ 2
  end
  return math.abs(q.x - p.x) <= p.hx + p.blend and math.abs(q.z - p.z) <= p.hz + p.blend
end

-- the plazas' stepped height at (x, z) (0 outside): risers of h / (steps + 1)
function M.plazaH(p, x, z)
  local n, sw = p.steps or 2, p.sw or 5
  local ex, ez = max(p[1] - x, x - p[3], 0), max(p[2] - z, z - p[4], 0)
  local d = max(ex, ez)
  if d <= 0 then return p[5] end
  local ring = math.ceil(d / sw - 1e-9)
  if ring > n then return 0 end
  return p[5] * (n + 1 - ring) / (n + 1)
end

-- ---- binding a room: the grid ---------------------------------------------------------------------------------
-- room = the + room record (plusRoom), def = its ground; caches R on def._relief
function M.bind(room)
  local def = room and room.ground
  local rl = def and def.polish and def.polish.relief
  if type(rl) ~= "table" then if def then def._relief = nil end return nil end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local R = { relief = rl, seed = rl.seed or 17, ridges = {}, shores = {}, pads = {}, plazas = {} }
  for _, r in ipairs(rl.ridges or {}) do R.ridges[#R.ridges + 1] = r end
  if rl.trails and def.polish.trails then
    for _, t in ipairs(def.polish.trails) do
      local pts = {}
      for i, q in ipairs(t.pts or {}) do pts[i] = { q[1], q[2] } end
      -- a FLAT-BOTTOMED groove wider than the trail (the floor's coarse triangles stay under the trail's picture)
      local half = (t.w or 16) * 0.6 + 2
      R.ridges[#R.ridges + 1] = { pts = pts, w = half + 12, flat = half, h = -rl.trails }
    end
  end
  for i, s in ipairs(rl.shore or {}) do
    local c = waterOf(room, s.water)
    if c then
      local rec = {}
      for k, v in pairs(s) do rec[k] = v end
      rec.x, rec.z, rec.r, rec.seed, rec.def = c.x, c.z, c.r, (s.seed or (R.seed + i * 13)), c.def
      R.shores[#R.shores + 1] = rec
    end
  end
  -- the pads (each at its centre's raw height; plazas sit on theirs)
  for _, p in ipairs(M.pads(room, rl)) do
    p.h = M.raw(R, p.x, p.z)
    -- one level per group: a pad on an earlier one (a door on its building's apron, an entry by its door, a
    -- person on a square) takes that pad's height, so the group is one flat area
    for _, q in ipairs(R.pads) do if touches(q, p) then p.h = q.h; break end end
    local ex = (p.r or max(p.hx, p.hz)) + p.blend
    p.x0, p.x1, p.z0, p.z1 = p.x - ex - (p.hx or 0), p.x + ex + (p.hx or 0), p.z - ex - (p.hz or 0), p.z + ex + (p.hz or 0)
    R.pads[#R.pads + 1] = p
  end
  for _, p in ipairs(rl.plazas or {}) do
    local q = { p[1], p[2], p[3], p[4], p[5] or 4, steps = p.steps or 2, sw = p.sw or 5, s = p.s, curb = p.curb, tint = p.tint }
    q.base = M.smoothH(R, (p[1] + p[3]) / 2, (p[2] + p[4]) / 2) -- (its pad's level: the buildings / doors it touches)
    R.plazas[#R.plazas + 1] = q
  end
  -- the grid over the room's bounds (+ the porch)
  local G = M.GRID
  local x0, z0 = def.x0 - G, def.z0 - G
  local nx, nz = math.ceil((def.x1 - def.x0) / G) + 3, math.ceil((def.z1 - def.z0) / G) + 3 + math.ceil(40 / G)
  local grid = {}
  for j = 0, nz - 1 do
    local row = {}
    local z = z0 + j * G
    for i = 0, nx - 1 do row[i] = M.smoothH(R, x0 + i * G, z) end
    if rl.stairs then local S6 = require("src.colosseum.plus.polish.SunkStair6"); for i = 0, nx - 1 do row[i] = row[i] + S6.dig(rl.stairs, x0 + i * G, z) end end -- cpmap6: a stair cut into the ground (after the flat pads)
    grid[j] = row
  end
  R.grid, R.gx0, R.gz0, R.gnx, R.gnz = grid, x0, z0, nx, nz
  -- polish14: relief.sun = { x, y, z } (toward the light; default M.SUN) and relief.cast = { k = 0.55, reach = 60 }:
  -- the relief's own CAST SHADOWS (crater bowls, rims, dunes) baked per grid point by a march toward the sun
  R.sun = M.sunOf(rl)
  if type(rl.cast) == "table" then R.cast = M.castGrid(R, rl.cast) end
  def._relief = R
  M.stats.binds = M.stats.binds + 1
  M.stats.gridMs = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return R
end

-- polish14: the relief's light direction (unit, toward the sun)
function M.sunOf(rl)
  local S = type(rl) == "table" and type(rl.sun) == "table" and rl.sun or M.SUN
  local l = sqrt(S[1] * S[1] + S[2] * S[2] + S[3] * S[3])
  return { S[1] / l, S[2] / l, S[3] / l }
end
-- polish14: the cast-shadow grid (0 lit .. 1 shadowed) over the relief grid: from every grid point a march toward the
-- sun; shadowed where the ground ahead rises over the sun's ray (soft over `soft` u)
function M.castGrid(R, c)
  local S = R.sun or M.SUN
  local hl = sqrt(S[1] * S[1] + S[3] * S[3])
  if hl < 1e-4 then return nil end
  local dx, dz, tanE = S[1] / hl, S[3] / hl, c.rise or (S[2] / hl) -- (c.rise: the shadows' own slope - a lower sun than the shading)
  local G = M.GRID
  local reach, soft = c.reach or 60, c.soft or 2.5
  local out = {}
  for j = 0, R.gnz - 1 do
    local row = {}
    local z = R.gz0 + j * G
    for i = 0, R.gnx - 1 do
      local x = R.gx0 + i * G
      local h0 = R.grid[j][i]
      local sh = 0
      local t = G * 0.8
      while t <= reach do
        local over = M.gridH(R, x + dx * t, z + dz * t) - h0 - t * tanE
        if over > 0 then sh = max(sh, smooth(over / soft)); if sh >= 1 then break end end
        t = t + G * 0.8
      end
      row[i] = sh
    end
    out[j] = row
  end
  return out
end
function M.castAt(R, x, z)
  local Cg = R.cast
  if not Cg then return 0 end
  local G = M.GRID
  local fx, fz = (x - R.gx0) / G, (z - R.gz0) / G
  local i, j = floor(fx), floor(fz)
  if i < 0 or j < 0 or i >= R.gnx - 1 or j >= R.gnz - 1 then return 0 end
  local tx, tz = fx - i, fz - j
  local a, b, c, d = Cg[j][i], Cg[j][i + 1], Cg[j + 1][i], Cg[j + 1][i + 1]
  return a + (b - a) * tx + (c - a) * tz + (a - b - c + d) * tx * tz
end

-- the grid's (smooth) height at (x, z): bilinear
function M.gridH(R, x, z)
  local G = M.GRID
  local fx, fz = (x - R.gx0) / G, (z - R.gz0) / G
  local i, j = floor(fx), floor(fz)
  if i < 0 then i, fx = 0, 0 elseif i >= R.gnx - 1 then i, fx = R.gnx - 2, R.gnx - 1 end
  if j < 0 then j, fz = 0, 0 elseif j >= R.gnz - 1 then j, fz = R.gnz - 2, R.gnz - 1 end
  local tx, tz = fx - i, fz - j
  local r0, r1 = R.grid[j], R.grid[j + 1]
  local a, b, c, d = r0[i], r0[i + 1], r1[i], r1[i + 1]
  return a + (b - a) * tx + (c - a) * tz + (a - b - c + d) * tx * tz
end

-- the WALKED height (HmGround floorAt): the smooth ground + the plazas' steps
function M.floorH(R, x, z)
  local h = M.gridH(R, x, z)
  for _, p in ipairs(R.plazas) do
    local s = M.plazaH(p, x, z)
    if s > 0 then local v = p.base + s; if v > h then h = v end end
  end
  return h
end

-- ---- colour: wet sand, the bed under water, baked shade -----------------------------------------------------
-- multiplier (r, g, b) for a ground point
function M.paint(R, x, z, h)
  local r, g, b = 1, 1, 1
  for _, s in ipairs(R.shores) do
    local dx, dz = x - s.x, z - s.z
    local dd = rad(s, atan2(dz, dx)) - sqrt(dx * dx + dz * dz)
    if dd > -14 then
      local c = M.wander(s, atan2(dz, dx), s.seed)
      if dd < c then
        -- wet sand: darker and a little cooler toward the waterline
        local wet = smooth((dd + 12) / (c + 12))
        r, g, b = r * (1 - 0.32 * wet), g * (1 - 0.28 * wet), b * (1 - 0.2 * wet)
      else
        -- the bed: darker and bluer with depth
        local k = smooth((dd - c) / 30)
        r, g, b = r * (0.68 - 0.3 * k), g * (0.74 - 0.24 * k), b * (0.8 - 0.16 * k)
      end
    end
  end
  local sh = R.shadeList
  if sh then
    local k = 0
    for _, q in ipairs(sh) do
      if x > q.x0 and x < q.x1 and z > q.z0 and z < q.z1 then
        local w
        if q.r then
          local dx, dz = (x - q.x) / q.r, (z - q.z) / (q.rz or q.r)
          w = max(0, 1 - (dx * dx + dz * dz))
          w = w * w
        else
          w = padW(q, x, z)
        end
        if w * q.k > k then k = w * q.k end
      end
    end
    if k > 0 then r, g, b = r * (1 - k), g * (1 - k * 0.92), b * (1 - k * 0.7) end -- cool shade
  end
  local t = R.relief.tint
  if t then r, g, b = r * t[1], g * t[2], b * t[3] end
  return r, g, b
end

-- the baked shade list: soft shadows beside buildings (offset away from the sun) and under trees
function M.shades(R, room)
  local sd = R.relief.shade
  if not sd then return nil end
  local out = {}
  local k = sd.k or 0.36
  local dx, dz = sd.dx or 12, sd.dz or 12
  for _, b in ipairs(room.buildings or {}) do
    local kd = M.KIT[b.kit or "shell_house"] or { 60, 44 }
    local w, d = b.w or kd[1], b.d or kd[2]
    local f = (b.f or 0) % 180
    local hx, hz = w / 2, d / 2
    if abs(f - 90) < 45 then hx, hz = hz, hx end
    local q = { x = (b.x or 0) + dx, z = (b.z or 0) + dz, hx = hx, hz = hz, blend = 16, k = k }
    out[#out + 1] = q
  end
  if sd.palms ~= false then
    for _, p in ipairs(room.props or {}) do
      local piece = tostring(p.piece or "")
      if piece:find("palm") or piece:find("oak") or piece:find("pine") or piece:find("tree") then
        out[#out + 1] = { x = (p.x or 0) + dx * 0.6, z = (p.z or 0) + dz * 0.6, r = 22, rz = 16, k = k * 0.8 }
      end
    end
  end
  for _, q in ipairs(out) do
    local e = (q.r or 0) + (q.hx or 0) + (q.blend or 0) + 2
    local ez = (q.rz or q.r or 0) + (q.hz or 0) + (q.blend or 0) + 2
    q.x0, q.x1, q.z0, q.z1 = q.x - e, q.x + e, q.z - ez, q.z + ez
  end
  return out
end

-- ---- the mesh: tessellate + displace ------------------------------------------------------------------------
local function lerp12(a, b, t)
  local o = {}
  for i = 1, 12 do o[i] = a[i] + (b[i] - a[i]) * t end
  return o
end
local function get(v, k) local o = {}; for i = 1, 12 do o[i] = v[k + i] end; return o end

-- displace one vertex (a 12-list) in place: ground ones follow the height, take its normal and the ground paint
local function displace(R, q, isGround, lift)
  local x, y, z = q[1], q[2], q[3]
  local h = M.gridH(R, x, z)
  local w = 1
  if y > M.LOWY then w = max(0, 1 - (y - M.LOWY) / M.FADEY) end
  q[2] = y + h * w + (lift or 0)
  if w >= 1 and isGround then
    local e = 1.5
    local hx = M.gridH(R, x + e, z) - M.gridH(R, x - e, z)
    local hz = M.gridH(R, x, z + e) - M.gridH(R, x, z - e)
    local slope = 1
    if q[11] > 0.9 then
      local nx, ny, nz = -hx, 2 * e, -hz
      local l = sqrt(nx * nx + ny * ny + nz * nz)
      q[10], q[11], q[12] = nx / l, ny / l, nz / l
      -- BAKED SLOPE LIGHT (the disc's ground carries its light in the vertex colours): sun-facing slopes brighter,
      -- the far sides darker, exaggerated so a few units of relief read from the high field camera
      local S = R.sun or M.SUN
      local d = (q[10] * S[1] + q[11] * S[2] + q[12] * S[3]) - S[2]
      slope = max(R.relief.slopeMin or 0.55, min(R.relief.slopeMax or 1.25, 1 + d * (R.relief.relight or 2.2)))
    end
    if R.cast then slope = slope * (1 - (R.relief.cast.k or 0.55) * M.castAt(R, x, z)) end -- polish14: the relief's cast shadows
    local r, g, b = M.paint(R, x, z, h)
    r, g, b = r * slope, g * slope, b * slope
    q[6], q[7], q[8] = min(255, q[6] * r), min(255, q[7] * g), min(255, q[8] * b)
  end
end

-- does a triangle need splitting? (its ground varies across it)
local function varies(R, a, b, c)
  local lo, hi = 1e9, -1e9
  local cl, ch = 1e9, -1e9
  local pts = {}
  for i = 0, 4 do for j = 0, 4 - i do
    local u, v = i / 4, j / 4
    pts[#pts + 1] = { a[1] + (b[1] - a[1]) * u + (c[1] - a[1]) * v, 0, a[3] + (b[3] - a[3]) * u + (c[3] - a[3]) * v }
  end end
  for _, p in ipairs(pts) do
    local h = M.gridH(R, p[1], p[3])
    if h < lo then lo = h end
    if h > hi then hi = h end
    local r = M.paint(R, p[1], p[3], h) * (1 + h * 0.05)
    if r < cl then cl = r end
    if r > ch then ch = r end
  end
  return hi - lo > 0.06 or ch - cl > 0.02
end

local function edgeLen(a, b) local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]; return sqrt(dx * dx + dy * dy + dz * dz) end

-- one part's vertex list -> a new list, ground triangles split (uniform levels: shared edges split alike)
function M.tessellate(R, verts, opts)
  opts = opts or {}
  local out, n = {}, 0
  local function emit(q)
    for i = 1, 12 do out[n + i] = q[i] end
    n = n + 12
  end
  local ground = opts.ground
  local lift = opts.lift or 0
  local tris = 0
  for k = 0, #verts - 36, 36 do
    local a, b, c = get(verts, k), get(verts, k + 12), get(verts, k + 24)
    local low = min(a[2], b[2], c[2]) <= M.LOWY
    local level = 0
    if low and not opts.noSplit then
      local L = max(edgeLen(a, b), edgeLen(b, c), edgeLen(a, c))
      if L > M.MAXE and varies(R, a, b, c) then
        level = min(M.MAXLEVEL, math.ceil(math.log(L / M.MAXE) / math.log(2) - 1e-9))
      end
    end
    local function out3(p, q, r)
      local gp = ground or (p[11] > 0.9 and p[2] <= M.LOWY)
      local gq = ground or (q[11] > 0.9 and q[2] <= M.LOWY)
      local gr = ground or (r[11] > 0.9 and r[2] <= M.LOWY)
      displace(R, p, gp, lift); displace(R, q, gq, lift); displace(R, r, gr, lift)
      emit(p); emit(q); emit(r)
      tris = tris + 1
    end
    if level == 0 then out3(a, b, c)
    else
      -- uniform barycentric split into s x s sub-triangles (s = 2^level)
      local s = 2 ^ level
      M.stats.split = M.stats.split + 1
      -- rows: points on the line from (a + (b - a) i/s) to (a + (c - a) i/s), j = 0..i
      local function V(i, j)
        if i == 0 then return lerp12(a, a, 0) end
        local u, v = (i - j) / s, j / s -- weights of b and c
        local q = {}
        for m = 1, 12 do q[m] = a[m] + (b[m] - a[m]) * u + (c[m] - a[m]) * v end
        return q
      end
      for i = 0, s - 1 do
        for j = 0, i do
          out3(V(i, j), V(i + 1, j), V(i + 1, j + 1))
          if j < i then out3(V(i, j), V(i + 1, j + 1), V(i, j + 1)) end
        end
      end
    end
  end
  M.stats.tris = M.stats.tris + tris
  return out
end

-- ---- plazas: nested curb boxes (stone sides, paving tops) ------------------------------------------------------
local function put(B, p, u, v, c, n, a)
  local t, k = B.v, B.n
  t[k + 1], t[k + 2], t[k + 3] = p[1], p[2], p[3]
  t[k + 4], t[k + 5] = u, v
  t[k + 6], t[k + 7], t[k + 8], t[k + 9] = c[1], c[2], c[3], a or 255
  t[k + 10], t[k + 11], t[k + 12] = n[1], n[2], n[3]
  B.n = k + 12
end
M.put = put

-- a horizontal rectangle tiled by S (world-aligned tiles, clamp uvs per tile) at height y
local function topRect(B, S, x0, z0, x1, z1, y, c)
  local tu, tv = S.tile, S.tile / max(0.05, S.aspect)
  local r = S.rect
  local i0, i1 = floor(x0 / tu), math.ceil(x1 / tu) - 1
  local j0, j1 = floor(z0 / tv), math.ceil(z1 / tv) - 1
  for i = i0, i1 do
    local ax, bx = max(x0, i * tu), min(x1, (i + 1) * tu)
    for j = j0, j1 do
      local az, bz = max(z0, j * tv), min(z1, (j + 1) * tv)
      if bx - ax > 0.01 and bz - az > 0.01 then
        local function uv(x, z) return r[1] + (r[2] - r[1]) * ((x - i * tu) / tu), r[4] - (r[4] - r[3]) * ((z - j * tv) / tv) end
        local p1, p2, p3, p4 = { ax, y, az }, { bx, y, az }, { bx, y, bz }, { ax, y, bz }
        local u1, v1 = uv(ax, az); local u2, v2 = uv(bx, az); local u3, v3 = uv(bx, bz); local u4, v4 = uv(ax, bz)
        local n = { 0, 1, 0 }
        put(B, p1, u1, v1, c, n); put(B, p2, u2, v2, c, n); put(B, p3, u3, v3, c, n)
        put(B, p1, u1, v1, c, n); put(B, p3, u3, v3, c, n); put(B, p4, u4, v4, c, n)
      end
    end
  end
end
M.topRect = topRect

-- a vertical side from (ax, az) to (bx, bz), y0..y1 (one picture row: the curb stone), foot darker (AO)
local function side(B, S, ax, az, bx, bz, y0, y1, n, c)
  local L = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
  local tu = S.tile
  local r = S.rect
  local k = 0
  local hgt = y1 - y0
  local fv = min(1, hgt / (S.tile / max(0.05, S.aspect)))
  local cd = { floor(c[1] * 0.62), floor(c[2] * 0.62), floor(c[3] * 0.64) }
  while k < L - 0.01 do
    local s0, s1 = k, min(L, k + tu)
    local f0, f1 = s0 / L, s1 / L
    local p1 = { ax + (bx - ax) * f0, y0, az + (bz - az) * f0 }
    local p2 = { ax + (bx - ax) * f1, y0, az + (bz - az) * f1 }
    local p3 = { p2[1], y1, p2[3] }
    local p4 = { p1[1], y1, p1[3] }
    local u0, u1 = r[1], r[1] + (r[2] - r[1]) * ((s1 - s0) / tu)
    local vb, vt = r[4], r[4] - (r[4] - r[3]) * fv
    put(B, p1, u0, vb, cd, n); put(B, p2, u1, vb, cd, n); put(B, p3, u1, vt, c, n)
    put(B, p1, u0, vb, cd, n); put(B, p3, u1, vt, c, n); put(B, p4, u0, vt, c, n)
    k = s1
  end
end

function M.plazaParts(f, def, R, TS)
  local D = require("src.colosseum.plus.hm.HmDress")
  local Models = require("src.colosseum.plus.hm.HmModels")
  local out = {}
  for _, p in ipairs(R.plazas) do
    local top = TS[p.s or "paving"] or TS.paving
    local curb = TS[p.curb or "curb"] or TS.curb or top
    if top and curb then
      local BT, BC = Models.buf(), Models.buf()
      local n, sw = p.steps, p.sw
      local c = p.tint or { 236, 232, 224 }
      for lv = 1, n + 1 do
        local e = (n + 1 - lv) * sw
        local y = p.base + p[5] * lv / (n + 1)
        local x0, z0, x1, z1 = p[1] - e, p[2] - e, p[3] + e, p[4] + e
        local yb = p.base - 1.5
        local cc = lv <= n and { floor(c[1] * 0.92), floor(c[2] * 0.92), floor(c[3] * 0.92) } or c
        topRect((lv <= n) and BC or BT, (lv <= n) and curb or top, x0, z0, x1, z1, y, cc)
        side(BC, curb, x0, z1, x1, z1, yb, y, { 0, 0, 1 }, c)
        side(BC, curb, x1, z0, x0, z0, yb, y, { 0, 0, -1 }, { floor(c[1] * 0.8), floor(c[2] * 0.8), floor(c[3] * 0.8) })
        side(BC, curb, x0, z0, x0, z1, yb, y, { -1, 0, 0 }, { floor(c[1] * 0.86), floor(c[2] * 0.86), floor(c[3] * 0.86) })
        side(BC, curb, x1, z1, x1, z0, yb, y, { 1, 0, 0 }, { floor(c[1] * 0.9), floor(c[2] * 0.9), floor(c[3] * 0.9) })
      end
      if BT.n > 0 then out[#out + 1] = { verts = BT.v, tex = top.tex, surface = "relief_plaza" } end
      if BC.n > 0 then out[#out + 1] = { verts = BC.v, tex = curb.tex, surface = "relief_curb" } end
      M.stats.plazas = M.stats.plazas + 1
    end
  end
  return out
end

-- ---- foam along the shaped waterline ----------------------------------------------------------------------
-- the waterline of a shore at angle a: the distance from the circle centre where the ground meets the water
function M.waterline(R, s, a)
  local c = M.wander(s, a, s.seed)
  -- search outward from deep water: find the dist where height rises above the water
  local function hAt(d) return M.gridH(R, s.x + cos(a) * d, s.z + sin(a) * d) - M.WATER_Y - 0.08 end
  local ra = rad(s, a)
  local d0, d1 = ra - c - 8, ra + 2
  if hAt(d0) > 0 or hAt(d1) < 0 then return nil end
  for _ = 1, 18 do
    local m = (d0 + d1) / 2
    if hAt(m) > 0 then d1 = m else d0 = m end
  end
  return (d0 + d1) / 2
end

function M.foamParts(R, FS)
  if not FS then return {} end
  local Models = require("src.colosseum.plus.hm.HmModels")
  local B = Models.buf()
  local r = FS.rect
  for _, s in ipairs(R.shores) do
    if s.foam ~= false then
      local n = math.max(24, math.floor(2 * pi * s.r / 4))
      local amin, amax = -pi, pi
      if s.arc then amin, amax = math.rad(s.arc[1]), math.rad(s.arc[2]) end
      local steps = math.max(8, math.floor(n * (amax - amin) / (2 * pi)))
      local prev
      local wid = s.foamW or 6
      for i = 0, steps do
        local a = amin + (amax - amin) * i / steps
        local d = M.waterline(R, s, a)
        if d then
          local ca, sa = cos(a), sin(a)
          local p = {
            { s.x + ca * (d - wid), M.WATER_Y + 0.22, s.z + sa * (d - wid) }, -- out on the water
            { s.x + ca * (d - wid * 0.25), M.WATER_Y + 0.22, s.z + sa * (d - wid * 0.25) },
            { s.x + ca * (d + 1.2), M.WATER_Y + 0.3, s.z + sa * (d + 1.2) },  -- up the wet sand
          }
          local along = a * s.r
          if prev then
            local alph = { 0, 255, 0 }
            for k = 1, 2 do
              local q1, q2, q3, q4 = prev.p[k], p[k], p[k + 1], prev.p[k + 1]
              local v0, v1 = (prev.along / 24) % 1, (along / 24) % 1
              if v1 < v0 then v1 = v0 + abs(along - prev.along) / 24 end
              local u0, u1 = r[1] + (r[2] - r[1]) * ((k - 1) / 2), r[1] + (r[2] - r[1]) * (k / 2)
              local vv0, vv1 = r[3] + (r[4] - r[3]) * min(1, v0), r[3] + (r[4] - r[3]) * min(1, v1)
              local c = { 250, 250, 246 }
              local nn = { 0, 1, 0 }
              put(B, q1, u0, vv0, c, nn, alph[k]); put(B, q2, u0, vv1, c, nn, alph[k]); put(B, q3, u1, vv1, c, nn, alph[k + 1])
              put(B, q1, u0, vv0, c, nn, alph[k]); put(B, q3, u1, vv1, c, nn, alph[k + 1]); put(B, q4, u1, vv0, c, nn, alph[k + 1])
            end
            M.stats.foam = M.stats.foam + 1
          end
          prev = { p = p, along = along }
        else
          prev = nil
        end
      end
    end
  end
  if B.n == 0 then return {} end
  return { { verts = B.v, tex = FS.tex, surface = "relief_foam", translucent = true } }
end

-- ---- HmGround.dressParts (one "-- polish2" line): plazas, foam, then every part displaced ---------------------
function M.extend(f, def, parts)
  local R = def and def._relief
  if not R or type(parts) ~= "table" then return parts end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local D = require("src.colosseum.plus.hm.HmDress")
  local P = def.polish or {}
  local TS = {}
  for name, rec in pairs((def.terrain and def.terrain.surfaces) or {}) do TS[name] = D.resolve(f, rec) end
  for name, rec in pairs(P.surfaces or {}) do TS[name] = D.resolve(f, rec) end
  for name, rec in pairs(R.relief.surfaces or {}) do TS[name] = D.resolve(f, rec) end
  M.stats.tris = 0
  local out = {}
  for _, p in ipairs(parts) do
    local s = tostring(p.surface or "")
    local isPatch = s:find("^polish_") and s ~= "polish_rock"
    local verts = M.tessellate(R, p.verts, { lift = isPatch and 0.22 or 0, ground = (s == "floor") or isPatch or nil })
    local q = {}
    for k, v in pairs(p) do q[k] = v end
    q.verts = verts
    out[#out + 1] = q
  end
  for _, q in ipairs(M.plazaParts(f, def, R, TS)) do out[#out + 1] = q end
  -- the foam is drawn AFTER the water discs (M.draw3d): as a ground part the water's opaque colour disc, drawn later,
  -- would cover it (translucent parts write no depth)
  local foam = M.foamParts(R, TS.foam)
  if M.foamMesh then pcall(M.foamMesh.release, M.foamMesh); M.foamMesh = nil end
  if #foam > 0 then
    local ok, mesh = pcall(D.mesh, f, foam)
    if ok and mesh then M.foamMesh, M.foamRoom = mesh, def end
  end
  M.stats.extends = M.stats.extends + 1
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return out
end

-- HmGround.draw3d (one "-- polish2" line): the foam after the water, its alpha breathing with the swell
function M.draw3d(f, vp, view, light)
  local mesh = M.foamMesh
  if not (mesh and f and f.rec and f.rec.plusRoom and f.rec.plusRoom.ground == M.foamRoom) then return end
  local t = love.timer.getTime()
  local a = 0.72 + 0.28 * sin(t * 1.3)
  for _, p in ipairs(mesh.parts or {}) do p.diffuse = { 1, 1, 1, a } end
  mesh:draw(vp, { flipY = -1, texMatrix = true, view = view, lights = light and light.lights })
end

-- HmGround.enter (one "-- polish2" line): bind the room before its mesh and collision are made
function M.enter(room)
  local R = M.bind(room)
  if R then R.shadeList = M.shades(R, room) end
  return R
end

return M
