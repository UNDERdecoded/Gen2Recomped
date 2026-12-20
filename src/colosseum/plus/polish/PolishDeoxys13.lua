-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 13: THE DEOXYS PASS (LQ14 The Fallen Star, COLOSSEUM_PLUS.md 24; the user: "polish the deoxys
-- missions maps and models including the moon etc"). DEOXYS is idle: its 14 lq14 rooms get LOOK patches here, applied
-- through polish/PolishPatch (M.ROOMS[id].tweak / add / look) at content load - never doors, triggers, obstacles, people,
-- zones, the air / leap logic or the walls' collision. Pure Lua (no love.*).

local M = {}
M.ROOMS = {}
M.stats = { dressed = 0, pipes = 0, panels = 0, glows = 0, vents = 0 }

local function hash(a, b, c) local n = math.sin(a * 12.9898 + b * 78.233 + (c or 0) * 37.719) * 43758.5453; return n - math.floor(n) end

-- the keep rectangles of a room (doors, triggers, entries, people, obstacles: nothing is put in front of them)
local function keeps(rec)
  local okL, LS = pcall(require, "src.colosseum.plus.legends.LegendShape")
  if okL and LS.autoKeep then return LS.autoKeep(rec, 6) end
  return {}
end
local function inKeep(K, x, z, r)
  for _, k in ipairs(K) do if x + r > k[1] and x - r < k[3] and z + r > k[2] and z - r < k[4] then return true end end
  return false
end

-- THE STATION DRESSING (the coordinator: "the station rooms' bareness"): along every tall wall face that looks into the
-- room from the north, west or east (never the camera side), conduits at two heights with collars and drops, lit
-- panels / screens at eye height, cool wall lamps with their pools, floor vents a step in from the wall - all drawn
-- (space.cables / props solid = false / look.glows + pools): no collision, nothing in a lane, nothing at a keep.
function M.dress(rec, opt)
  opt = opt or {}
  local g = rec.ground
  if type(g) ~= "table" or not g.walls or not g.x0 then return 0 end
  rec.space = rec.space or {}
  local S = rec.space
  S.cables = S.cables or {}
  rec.props = rec.props or {}
  rec.look = rec.look or {}
  rec.look.glows = rec.look.glows or {}
  rec.look.pools = rec.look.pools or {}
  local K = keeps(rec)
  local minH = opt.minH or 40
  local n = 0
  local seed = opt.seed or 13
  local lampC = opt.lamp or { 0.75, 0.88, 1.0 }
  local faces = {}
  for i, w in ipairs(g.walls) do
    local h = w[5] or g.wallH or 60
    if h >= minH and not w.rock12 and not w.shape11cave then
      local wx, wz = w[3] - w[1], w[4] - w[2]
      -- a north wall's south face (floor south of it), a west wall's east face, an east wall's west face
      if wx >= 40 and w[4] < g.z1 - 30 then faces[#faces + 1] = { kind = "n", a = w[1], b = w[3], at = w[4], h = h, i = i } end
      if wz >= 40 and w[3] < g.x1 - 30 and w[1] <= g.x0 + 1 then faces[#faces + 1] = { kind = "w", a = w[2], b = w[4], at = w[3], h = h, i = i } end
      if wz >= 40 and w[1] > g.x0 + 30 and w[3] >= g.x1 - 1 then faces[#faces + 1] = { kind = "e", a = w[2], b = w[4], at = w[1], h = h, i = i } end
    end
  end
  -- the room's own bounds where no tall wall stands against them (HmGround's perimeter: a hall's sides are often implicit)
  local touch = { n = false, w = false, e = false }
  for _, w in ipairs(g.walls) do
    if (w[5] or g.wallH or 60) >= minH then
      if w[2] <= g.z0 + 1 and w[3] - w[1] >= (g.x1 - g.x0) * 0.5 then touch.n = true end
      if w[1] <= g.x0 + 1 and w[4] - w[2] >= (g.z1 - g.z0) * 0.5 then touch.w = true end
      if w[3] >= g.x1 - 1 and w[4] - w[2] >= (g.z1 - g.z0) * 0.5 then touch.e = true end
    end
  end
  local H0 = g.wallH or 60
  if not touch.n then faces[#faces + 1] = { kind = "n", a = g.x0, b = g.x1, at = g.z0, h = H0, i = 0 } end
  if not touch.w then faces[#faces + 1] = { kind = "w", a = g.z0, b = g.z1 - 40, at = g.x0, h = H0, i = 0 } end
  if not touch.e then faces[#faces + 1] = { kind = "e", a = g.z0, b = g.z1 - 40, at = g.x1, h = H0, i = 0 } end
  local function free(x, z, r)
    if inKeep(K, x, z, r) then return false end
    for _, w in ipairs(g.walls) do if x + r > w[1] and x - r < w[3] and z + r > w[2] and z - r < w[4] then return false end end
    for _, b in ipairs(g.blocks or {}) do if x + r > b[1] and x - r < b[3] and z + r > b[2] and z - r < b[4] then return false end end
    return true
  end
  -- the longest faces only (a built plan's stepped round wall is many short boxes: no pipe along every step)
  local keepF = {}
  for _, f in ipairs(faces) do if f.b - f.a >= (opt.minLen or 56) then keepF[#keepF + 1] = f end end
  table.sort(keepF, function(a, b) return (a.b - a.a) > (b.b - b.a) end)
  faces = {}
  for k = 1, math.min(#keepF, opt.maxFaces or 9) do faces[k] = keepF[k] end
  for fi, f in ipairs(faces) do
    local len = f.b - f.a
    local yA, yB = math.min(f.h - 8, opt.pipeY or 44), math.min(f.h - 4, (opt.pipeY or 44) + 7)
    local function P(t, y, off) -- a point on the face (t along it), off u out from it
      if f.kind == "n" then return { f.a + t, y, f.at + off } elseif f.kind == "w" then return { f.at + off, y, f.a + t } else return { f.at - off, y, f.a + t } end
    end
    -- the conduits: two runs with collars every ~48 u; a drop to the floor at each end
    local pts1, pts2 = {}, {}
    local steps = math.max(1, math.floor(len / 48))
    for k = 0, steps do pts1[#pts1 + 1] = P(4 + (len - 8) * k / steps, yA, 2.2); pts2[#pts2 + 1] = P(4 + (len - 8) * k / steps, yB, 2.0) end
    S.cables[#S.cables + 1] = { pts = pts1, pipe = true, r = 1.5 }
    S.cables[#S.cables + 1] = { pts = pts2, pipe = true, r = 1.1 }
    if len > 90 then
      local t = 10 + hash(fi, seed, 1) * 20
      S.cables[#S.cables + 1] = { pts = { P(t, yA, 2.2), P(t, 2, 2.2) }, pipe = true, r = 1.2 }
    end
    M.stats.pipes = M.stats.pipes + 2
    -- a floor cable bundle from the wall out across the deck (rubber cables laid flat: walked over, no collision)
    if len > 70 and opt.floorCables ~= false then
      local t = len * (0.3 + 0.4 * hash(fi, seed, 3))
      local a, b = P(t, 0.7, 3), P(t + 26 * (hash(fi, seed, 4) - 0.5), 0.7, 34 + 26 * hash(fi, seed, 5))
      if not inKeep(K, b[1], b[3], 4) then
        S.cables[#S.cables + 1] = { pts = { P(t, 20, 3), a, b }, n = 3, r = 0.6 }
        M.stats.floorCables = (M.stats.floorCables or 0) + 1
      end
    end
    -- lit panels / screens at eye height and lamps over them, every ~84 u (not in front of a keep)
    local m = math.max(1, math.floor(len / 84))
    for k = 1, m do
      local t = len * (k - 0.5) / m
      local q = P(t, 0, 3)
      if free(P(t, 0, 10)[1], P(t, 0, 10)[3], 6) then
        local fdeg = (f.kind == "n") and 0 or ((f.kind == "w") and 90 or 270)
        local piece = (hash(fi, k, seed) < 0.5) and "signage.lit_panel" or "signage.screen_green"
        rec.props[#rec.props + 1] = { id = "p13d_pn" .. fi .. "_" .. k, piece = piece, x = q[1], y = 12, z = q[3], f = fdeg, scale = 0.55, solid = false }
        M.stats.panels = M.stats.panels + 1
      end
      local l = P(t, math.min(f.h - 6, 58), 2)
      rec.look.glows[#rec.look.glows + 1] = { l[1], l[2], l[3], 2.4, c = lampC, a = 0.7 }
      local pl = P(t, 0, 18)
      rec.look.pools[#rec.look.pools + 1] = { pl[1], pl[3], 22, c = lampC, a = 0.1 }
      M.stats.glows = M.stats.glows + 1
    end
    n = n + 1
  end
  -- CARGO in the room's north corners (where a north face meets a west / east face): two strapped crates, solid (their
  -- box joins ground.blocks), only where the corner is free of every wall, block and keep with a 10 u margin
  if opt.crates ~= false then
    S.crates = S.crates or {}
    g.blocks = g.blocks or {}
    local nF, sF = {}, {}
    for _, f in ipairs(faces) do if f.kind == "n" then nF[#nF + 1] = f else sF[#sF + 1] = f end end
    for _, a in ipairs(nF) do
      for _, b in ipairs(sF) do
        local cx = b.at + (b.kind == "w" and 4 or -4)
        local cz = a.at + 4
        if cx >= a.a - 1 and cx <= a.b + 1 and cz >= b.a - 1 and cz <= b.b + 1 then
          local sx = b.kind == "w" and 1 or -1
          local box1 = { math.min(cx, cx + sx * 22), cz, math.max(cx, cx + sx * 22), cz + 20 }
          local box2 = { math.min(cx + sx * 24, cx + sx * 40), cz + 2, math.max(cx + sx * 24, cx + sx * 40), cz + 18 }
          local ok = true
          for _, bx in ipairs({ box1, box2 }) do
            local mx, mz = (bx[1] + bx[3]) / 2, (bx[2] + bx[4]) / 2
            if not free(mx, mz, math.max(bx[3] - bx[1], bx[4] - bx[2]) / 2 + 10) then ok = false end
          end
          if ok then
            S.crates[#S.crates + 1] = { box1[1], box1[2], box1[3], box1[4], 22 }
            S.crates[#S.crates + 1] = { box2[1], box2[2], box2[3], box2[4], 16 }
            g.blocks[#g.blocks + 1] = { box1[1], box1[2], box1[3], box1[4], p13 = true }
            g.blocks[#g.blocks + 1] = { box2[1], box2[2], box2[3], box2[4], p13 = true }
            M.stats.crates = (M.stats.crates or 0) + 2
          end
        end
      end
    end
  end
  M.stats.dressed = M.stats.dressed + 1
  return n
end

-- ---- the rooms ----------------------------------------------------------------------------------------------------------
local function copy(t) local c = {}; for k, v in pairs(t or {}) do c[k] = v end; return c end

-- the station rooms: the dressing pass (lamp colours per area: the range's cool white, the platform's frost blue, the
-- lab's violet-white)
local STATION = {
  ["plus:lq14_lobby"] = { lamp = { 0.8, 0.9, 1.0 } }, ["plus:lq14_fuel"] = { lamp = { 0.8, 0.9, 1.0 } },
  ["plus:lq14_control"] = { lamp = { 0.7, 1.0, 0.8 } }, ["plus:lq14_cockpit"] = { lamp = { 0.75, 0.85, 1.0 }, minH = 28, pipeY = 60 },
  ["plus:lq14_dock"] = { lamp = { 0.65, 0.82, 1.0 } }, ["plus:lq14_drift"] = { lamp = { 0.65, 0.82, 1.0 } },
  ["plus:lq14_spine"] = { lamp = { 0.65, 0.82, 1.0 } }, ["plus:lq14_lander"] = { lamp = { 0.65, 0.82, 1.0 }, crates = false }, -- (its corner cargo cut off a bay)
  ["plus:lq14_lab0"] = { lamp = { 0.85, 0.8, 1.0 } }, ["plus:lq14_lab1"] = { lamp = { 0.85, 0.8, 1.0 } },
  ["plus:lq14_lab2"] = { lamp = { 0.85, 0.8, 1.0 } },
}
for id, o in pairs(STATION) do
  M.ROOMS[id] = { tweak = function(rec)
    M.dress(rec, o)
    -- the camera cut's shelf at 9 u (12 u filled 20-48 % of the frame's foot: the audit's c SOUTH MED rows)
    local g = rec.ground
    if type(g) == "table" and type(g.camCut) == "table" and (g.camCut.h or 12) > 9 then g.camCut = copy(g.camCut); g.camCut.h = 9 end
  end }
end

-- MARE ORRIS (the moon): cool grey regolith (the borrowed ash tinted out of its brown, larger tiles: fewer seams), the
-- crater walls in the same grey, no parapet / cliff band at the camera edge (the land runs on at the floor's level into
-- plus/space/SpaceMoon's horizon terrain), real crater bowls with raised rims on the open floor (PolishRelief: kept off
-- the pads, the paths, the caches, the boulders, the rille and the plateau), the blocky rubble thinned, EARTH lower over
-- the far highlands (seen when the camera tilts up).
M.MOON_CRATERS = { { -62, 156, 24 }, { -122, 78, 22 }, { 148, -120, 20 }, { 34, -132, 16 }, { 124, 156, 15 } } -- (polish13 audit: the bowl at -104,126 sank Wes under the crater wall's shelf: dropped)
M.MOON_SUN = { 0.9, 0.36, -0.237 } -- polish14: toward the moon's sun (space.moon.sun { 0.95, -0.25 } at SpaceMoon's 0.36 rise)
M.ROOMS["plus:lq14_moon"] = { tweak = function(rec)
  local g = rec.ground
  if type(g) ~= "table" then return end
  if type(g.dress) == "table" and g.dress.floor then g.dress.floor = copy(g.dress.floor); g.dress.floor.tile = 72 end
  g.light = copy(g.light); g.light.amb = { 0.42, 0.42, 0.47 }
  if type(g.camCut) == "table" then g.camCut = copy(g.camCut); g.camCut.h = 9 end
  g.sculpt = type(g.sculpt) == "table" and copy(g.sculpt) or {}; g.sculpt.over = -8 -- (polish14: 2 -> -8: the audit's last HIGH, the strip west of -128,140 rising into the frame's foot)
  local P = g.polish
  if type(P) ~= "table" then return end
  P.faces = copy(P.faces); P.faces.tint = { 168, 196, 220 }
  if type(P.edge) == "table" then
    P.edge = copy(P.edge); P.edge.h = 0; P.edge.drop = 3
    P.edge.apron = copy(P.edge.apron); P.edge.apron.depth = 1400; P.edge.apron.tint = { 112, 124, 140 }
    -- polish14 (pairs13_moon: a pale band and a brown strip at the zoomed frame's foot): no cinder coping, the edge's
    -- face / rim in the regolith, the apron as dark as the lit floor (the floor carries the relief tint 0.74 / 0.9 / 1.0)
    P.edge.cap = false; P.edge.face = "floor"; P.edge.rimS = "floor"
    P.edge.faceTint = { 70, 78, 92 }; P.edge.rimTint = { 66, 74, 88 }; P.edge.apron.tint = { 74, 82, 96 }
  end
  local rl = P.relief
  if type(rl) == "table" then
    rl.tint = { 0.64, 0.84, 1.0 } -- (polish14: 0.74 -> 0.64 red: the lit slopes showed the borrowed ash's brown)
    local mounds, ridges = {}, {}
    for _, m in ipairs(rl.mounds or {}) do local c = copy(m); if (c[5] or 0) < 0 then c[5] = c[5] * 1.35 end; mounds[#mounds + 1] = c end
    for i, r in ipairs(rl.ridges or {}) do
      local c = copy(r)
      if (c.h or 0) > 0 and #(c.pts or {}) > 8 then c.h = c.h * 1.5; c.w = (c.w or 10) * 1.15 end -- (the rims; the rille stays)
      ridges[i] = c
    end
    for _, cr in ipairs(M.MOON_CRATERS) do
      local x, z, r = cr[1], cr[2], cr[3]
      mounds[#mounds + 1] = { x, z, r * 0.92, r * 0.92, -r * 0.3 }
      local pts = {}
      for k = 0, 16 do local a = k / 16 * 2 * math.pi; local rr = r * (1 + 0.06 * math.sin(a * 3 + x)); pts[#pts + 1] = { x + math.cos(a) * rr, z + math.sin(a) * rr } end
      ridges[#ridges + 1] = { pts = pts, w = r * 0.42, h = r * 0.16 }
    end
    rl.mounds, rl.ridges = mounds, ridges
    -- polish14 (pairs13_moon: the floor still read plain from above): the LOW SUN of the moon's sky (space.moon.sun,
    -- elevation ~21 deg as SpaceMoon's horizon) lights the relief - sun-facing rims bright, the far walls dark - and
    -- the relief casts its own shadows (crater bowls half in shade; PolishRelief relief.sun / relief.cast)
    rl.sun = M.MOON_SUN
    rl.cast = { k = 0.62, reach = 90, soft = 2, rise = 0.2 }
    rl.relight, rl.slopeMin, rl.slopeMax = 2.8, 0.42, 1.5
    g.sculpt.sun = M.MOON_SUN
  end
  local sp = rec.space
  if type(sp) == "table" then
    local moon = sp.moon
    if type(moon) == "table" then
      local rub = {}
      for _, r in ipairs(moon.rubble or {}) do rub[#rub + 1] = { r[1], r[2], r[3], math.max(3, math.floor((r[4] or 8) * 0.4)) } end
      moon.rubble = rub
    end
    if type(sp.sky) == "table" and type(sp.sky.earth) == "table" then sp.sky.earth = copy(sp.sky.earth); sp.sky.earth.dir = { -0.22, 0.26, -1 } end
  end
end }

-- lq14_lab3 (the crater cavern): the shelf at 9 u, a lower `over`
M.ROOMS["plus:lq14_lab3"] = { tweak = function(rec)
  local g = rec.ground
  if type(g) ~= "table" then return end
  if type(g.camCut) == "table" then g.camCut = copy(g.camCut); g.camCut.h = 9 end
  g.sculpt = type(g.sculpt) == "table" and copy(g.sculpt) or {}; g.sculpt.over = 4
end }

function M.install(Patch)
  for id, p in pairs(M.ROOMS) do
    if Patch.ROOMS[id] == nil then Patch.ROOMS[id] = p end
  end
  return true
end

return M
