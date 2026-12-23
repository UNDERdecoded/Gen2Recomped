-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, round 6: the ROAD ENDS (COLOSSEUM_PLUS.md 15.3 "how
-- disc towns connect", 15.6 seam 1).
--
--   * A GATE at each end of a segment (R.GATE u from the end): two sandstone
--     pillars, a beam, pennants in the town's colour - ORIGINAL geometry built
--     here from boxes (CmdlFormat.build, vertex colours, the clean-remaster
--     palette of 15.9.2), drawn with the terrain.
--   * A town IMPOSTOR beyond the gate, on the end's flat plaza (Terrain.PLAZA):
--     original blocks in the town's SHAPE AND COLOURS (`segment.a/b.impostor =
--     { style, colours }`), never a disc render: "stand" (a diner car, a water
--     tower, a fuel canopy), "city" (a pale wall with towers, domed halls, a
--     spire), "mine" (rust sheds, chimneys, a head frame). Seen from far off
--     through the fog, it is the town on the horizon the road leads to.
--   * The HAND-OFF: crossing the gate freezes the last road frame into a
--     canvas, loads the town at the world map's arrival entry at once (no
--     black fade: the field's fade is skipped) and DISSOLVES from the road
--     frame into the town (HANDOFF_S).
--   * MUSIC: the road plays the world map's song (the world_map script's sound
--     function, native 138, WorldMap.MUSIC) - the song the disc's journey runs
--     under, since the journey is played from the map floor; after a journey
--     the map floor's post function fades the music over 2,000 ms
--     (0x800255A4, FORMATS.md "The world map screen"), so the town's own song
--     request in the HANDOFF window is given that 2,000 ms fade too.

local Cmdl = require("src.colosseum.CmdlFormat")

local M = {}
M.HANDOFF_S = 0.8
M.MODEL = "road_pola.road_gate" -- polishA round 2: the town gates are an ORIGINAL model (make_library_models_pola.py), not flat boxes (nil = round 6's boxes)
M.JOURNEY_FADE_MS = 2000      -- the map floor's post: music fade after a journey (0x800255A4)
M.MUSIC_WINDOW = 3            -- s after the hand-off in which a song request gets that fade
M.stats = { builds = 0, handoffs = 0, musicFades = 0 }

local sin, cos = math.sin, math.cos

-- ---- geometry --------------------------------------------------------------------------
-- a vertex list builder in WORLD units (local box positions turned by a frame)
local function newBuf() return { v = {}, n = 0 } end

local function quad(B, p1, p2, p3, p4, nx, ny, nz, c)
  local v = B.v
  for _, p in ipairs({ p1, p2, p3, p1, p3, p4 }) do
    local n = B.n
    v[n + 1], v[n + 2], v[n + 3] = p[1], p[2], p[3]
    v[n + 4], v[n + 5] = 0, 0
    v[n + 6], v[n + 7], v[n + 8], v[n + 9] = c[1], c[2], c[3], 255
    v[n + 10], v[n + 11], v[n + 12] = nx, ny, nz
    B.n = n + 12
  end
end

-- a box centred at (x, z) in road units, from y0 to y1, half sizes hw (across) / hd (along),
-- turned by `yaw` (radians, road frame) and the frame; shade per face (top lighter)
function M.box(B, fr, x, z, y0, y1, hw, hd, c, yaw)
  yaw = (yaw or 0) + fr.dir
  local cs, sn = cos(yaw), sin(yaw)
  local wx, wz = fr:toWorld(x, z)
  local function P(a, b, y) return { wx + a * cs + b * sn, y, wz - a * sn + b * cs } end
  local c00, c10, c11, c01 = P(-hw, -hd, 0), P(hw, -hd, 0), P(hw, hd, 0), P(-hw, hd, 0)
  local function at(p, y) return { p[1], y, p[3] } end
  -- sides (outward normals)
  local function side(pa, pb, nx, nz, k)
    local col = { c[1] * k, c[2] * k, c[3] * k }
    quad(B, at(pa, y0), at(pb, y0), at(pb, y1), at(pa, y1), nx, 0, nz, col)
  end
  side(c00, c10, -sn, -cs, 0.86) -- -d face
  side(c10, c11, cs, -sn, 0.92)  -- +w face
  side(c11, c01, sn, cs, 0.86)   -- +d face
  side(c01, c00, -cs, sn, 0.92)  -- -w face
  quad(B, at(c01, y1), at(c11, y1), at(c10, y1), at(c00, y1), 0, 1, 0, { math.min(255, c[1] * 1.04), math.min(255, c[2] * 1.04), math.min(255, c[3] * 1.04) })
end

-- an n-sided prism / taper (radius r0 at y0 -> r1 at y1), road units
function M.prism(B, fr, x, z, y0, y1, r0, r1, c, sides)
  sides = sides or 8
  local wx, wz = fr:toWorld(x, z)
  for i = 0, sides - 1 do
    local a0, a1 = i / sides * 2 * math.pi, (i + 1) / sides * 2 * math.pi
    local am = (a0 + a1) / 2
    local nx, nz = sin(am), cos(am)
    local ny = (r0 - r1) / math.max(1, y1 - y0)
    local l = math.sqrt(nx * nx + ny * ny + nz * nz)
    local k = 0.84 + 0.12 * (0.5 + 0.5 * sin(am + 0.8))
    quad(B, { wx + sin(a0) * r0, y0, wz + cos(a0) * r0 }, { wx + sin(a1) * r0, y0, wz + cos(a1) * r0 },
      { wx + sin(a1) * r1, y1, wz + cos(a1) * r1 }, { wx + sin(a0) * r1, y1, wz + cos(a0) * r1 },
      nx / l, ny / l, nz / l, { c[1] * k, c[2] * k, c[3] * k })
  end
  if r1 > 0.5 then
    for i = 0, sides - 1 do
      local a0, a1 = i / sides * 2 * math.pi, (i + 1) / sides * 2 * math.pi
      quad(B, { wx, y1, wz }, { wx, y1, wz }, { wx + sin(a1) * r1, y1, wz + cos(a1) * r1 }, { wx + sin(a0) * r1, y1, wz + cos(a0) * r1 }, 0, 1, 0, c)
    end
  end
end

-- the clean-remaster palette (15.9.2) + per-town defaults (original colour picks)
M.PAL = {
  stone = { 214, 190, 152 }, stoneDark = { 168, 140, 108 }, beam = { 120, 92, 70 },
  metal = { 150, 160, 166 }, teal = { 64, 132, 138 }, rust = { 150, 88, 60 }, white = { 232, 226, 212 },
  blue = { 86, 128, 176 }, dark = { 70, 62, 58 },
}
M.STYLES = {
  stand = { accent = { 200, 70, 52 } },
  city = { accent = { 70, 120, 190 } },
  mine = { accent = { 176, 120, 52 } },
  -- ROAD round 1: the other disc places' accents (their impostors are library pieces: road/RoadDecor)
  village = { accent = { 96, 140, 70 } }, mountain = { accent = { 120, 150, 90 } }, tower = { accent = { 150, 110, 190 } },
  lab = { accent = { 107, 63, 160 } }, hideout = { accent = { 90, 90, 96 } }, under = { accent = { 220, 170, 60 } },
}

-- the gate at road z (pillars both sides of the road)
function M.gate(B, fr, seg, z, accent)
  local P = M.PAL
  local x = seg.roadX(z)
  local half = 96
  local yaw = math.atan2(seg.roadX(z + 20) - seg.roadX(z - 20), 40)
  local base = seg.base(z)
  for _, s in ipairs({ -1, 1 }) do
    local px, pz = x + s * half * cos(yaw), z - s * half * sin(yaw)
    M.box(B, fr, px, pz, base - 6, base + 4, 20, 20, P.stoneDark, yaw)       -- footing
    M.box(B, fr, px, pz, base + 4, base + 78, 14, 14, P.stone, yaw)          -- pillar
    M.box(B, fr, px, pz, base + 78, base + 84, 17, 17, P.stoneDark, yaw)     -- cap
    M.prism(B, fr, px, pz, base + 84, base + 104, 1.2, 0.8, P.dark, 6)       -- flag pole
    M.box(B, fr, px + 6 * cos(yaw), pz - 6 * sin(yaw), base + 94, base + 103, 6, 0.6, accent, yaw) -- pennant
  end
  M.box(B, fr, x, z, base + 66, base + 76, half + 10, 6, P.beam, yaw)       -- beam
  M.box(B, fr, x, z, base + 50, base + 66, 46, 2.5, P.teal, yaw)            -- sign board
  M.box(B, fr, x, z, base + 54, base + 62, 38, 3, P.white, yaw)             -- its plate
end

-- the town impostor beyond the gate: road z from zNear (just past the gate) toward the end
function M.impostor(B, fr, seg, style, zNear, dirSign, accent)
  local P = M.PAL
  local base = seg.base(zNear)
  local function Z(d) return zNear + dirSign * d end
  if style == "stand" then
    -- a diner made of a train car, a water tower, a fuel canopy, a sign mast
    M.box(B, fr, -170, Z(300), base, base + 34, 30, 120, P.metal)
    M.box(B, fr, -170, Z(300), base + 34, base + 40, 26, 116, P.white)
    M.box(B, fr, -170, Z(300), base + 18, base + 26, 30.5, 112, accent)
    M.box(B, fr, 190, Z(260), base, base + 18, 60, 36, P.stone)
    M.box(B, fr, 190, Z(260), base + 26, base + 30, 70, 44, P.white)
    for _, q in ipairs({ { 130, 230 }, { 250, 230 }, { 130, 290 }, { 250, 290 } }) do M.box(B, fr, q[1], Z(q[2]), base, base + 26, 2, 2, P.dark) end
    for _, q in ipairs({ { -30, 560 }, { 30, 560 }, { -30, 620 }, { 30, 620 } }) do M.box(B, fr, q[1], Z(q[2]), base, base + 130, 3, 3, P.beam) end
    M.prism(B, fr, 0, Z(590), base + 130, base + 180, 42, 42, P.teal, 10)
    M.prism(B, fr, 0, Z(590), base + 180, base + 196, 42, 4, P.dark, 10)
    M.box(B, fr, 330, Z(480), base, base + 150, 3, 3, P.dark)
    M.box(B, fr, 330, Z(480), base + 120, base + 150, 4, 34, accent)
  elseif style == "city" then
    -- a pale wall with towers across the approach, domed halls and a spire behind it
    local wz = Z(380)
    M.box(B, fr, -480, wz, base, base + 70, 380, 10, P.white)
    M.box(B, fr, 480, wz, base, base + 70, 380, 10, P.white)
    for _, x in ipairs({ -840, -380, 380, 840 }) do
      M.box(B, fr, x, wz, base, base + 104, 26, 26, P.white)
      M.prism(B, fr, x, wz, base + 104, base + 132, 30, 2, P.blue, 8)
    end
    M.box(B, fr, 0, wz, base + 72, base + 96, 110, 12, P.white) -- the opening's arch
    for i, h in ipairs({ { -420, 620, 90, 110 }, { 300, 660, 120, 90 }, { -150, 760, 140, 120 }, { 520, 820, 100, 80 }, { -620, 840, 110, 90 } }) do
      M.box(B, fr, h[1], Z(h[2]), base, base + h[3], h[4], h[4] * 0.8, i % 2 == 0 and P.stone or P.white)
      M.prism(B, fr, h[1], Z(h[2]), base + h[3], base + h[3] + h[4] * 0.45, h[4] * 0.7, h[4] * 0.18, P.blue, 12)
    end
    M.prism(B, fr, 40, Z(900), base, base + 300, 22, 10, P.white, 8)
    M.prism(B, fr, 40, Z(900), base + 300, base + 340, 12, 0.5, P.blue, 8)
  else -- "mine": rust sheds, chimneys, a head frame
    for i, h in ipairs({ { -300, 420, 60, 80 }, { 260, 460, 80, 70 }, { -80, 620, 110, 100 }, { 420, 700, 70, 90 }, { -520, 720, 90, 70 } }) do
      M.box(B, fr, h[1], Z(h[2]), base, base + h[3], h[4], h[4] * 0.7, i % 2 == 0 and P.rust or P.stoneDark)
      M.box(B, fr, h[1], Z(h[2]), base + h[3], base + h[3] + 8, h[4] + 4, h[4] * 0.7 + 4, P.dark)
    end
    for _, c in ipairs({ { -60, 680 }, { 20, 700 }, { 470, 760 } }) do M.prism(B, fr, c[1], Z(c[2]), base, base + 220, 12, 9, P.dark, 8) end
    for _, q in ipairs({ { -20, 900 }, { 60, 900 } }) do M.box(B, fr, q[1], Z(q[2]), base, base + 200, 4, 30, P.beam, 0) end
    M.box(B, fr, 20, Z(900), base + 190, base + 200, 46, 34, P.beam)
    M.prism(B, fr, 20, Z(880), base + 200, base + 214, 18, 18, accent, 10)
  end
end

-- the meshes of a segment's two ends (CmdlMesh objects), built once per road visit
-- ROAD round 1: `skip` = { a = true, b = true }: that end's town impostor is made of library pieces
-- (road/RoadDecor), only its gate is built here
function M.build(seg, segDef, gateAt, skip)
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local fr = seg.frame
  local out = {}
  for _, which in ipairs({ "a", "b" }) do
    local e = segDef[which] or {}
    local imp = e.impostor or {}
    local style = imp.style or (which == "a" and "stand" or "city")
    local accent = imp.accent or (M.STYLES[style] and M.STYLES[style].accent) or { 200, 160, 80 }
    local B = newBuf()
    local zg = which == "a" and gateAt or (seg.length - gateAt)
    if not M.MODEL then M.gate(B, fr, seg, zg, accent) end -- polishA round 2: the gate is the library model (road/RoadDecor places road_pola.road_gate); M.gate stays the box builder (tests, MODELS+ wrap)
    if not (skip and skip[which]) then M.impostor(B, fr, seg, style, zg, which == "a" and -1 or 1, accent) end
    local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
    local ok, mesh = pcall(CmdlMesh.fromBytes, bytes)
    if ok and mesh then out[#out + 1] = { mesh = mesh, which = which, style = style, tris = B.n / 36 } end
    M.stats.builds = M.stats.builds + 1
  end
  return out
end

-- gate pillars as circle colliders (Wes and the bike pass through the opening only)
function M.colliders(coll, seg, gateAt)
  local fr = seg.frame
  for _, zg in ipairs({ gateAt, seg.length - gateAt }) do
    local x = seg.roadX(zg)
    local yaw = math.atan2(seg.roadX(zg + 20) - seg.roadX(zg - 20), 40)
    for _, s in ipairs({ -1, 1 }) do
      local wx, wz = fr:toWorld(x + s * 96 * cos(yaw), zg - s * 96 * sin(yaw))
      coll:addCircle(wx, wz, 18)
    end
  end
end

-- ---- the hand-off ----------------------------------------------------------------------
M.handoff = nil

-- freeze the road's last 3D frame (the field's canvas) for the dissolve
function M.begin(f, place)
  local src = f and f.canvas
  local h = { t = 0, loaded = false, place = place, startedAt = love.timer.getTime() }
  if src then
    local ok, cv = pcall(love.graphics.newCanvas, src:getWidth(), src:getHeight(), { dpiscale = 1 })
    if ok and cv then
      love.graphics.push("all")
      love.graphics.setCanvas(cv)
      love.graphics.clear(0, 0, 0, 1)
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.origin()
      love.graphics.draw(src)
      love.graphics.setCanvas()
      love.graphics.pop()
      h.canvas = cv
    end
  end
  M.handoff = h
  M.stats.handoffs = M.stats.handoffs + 1
  M.musicUntil = love.timer.getTime() + M.MUSIC_WINDOW
  M.installMusic()
  return h
end

-- per frame (RoadPatch.tick): skip the field's black fade-in, count the dissolve
function M.tick(f, dt)
  local h = M.handoff
  if not h then return end
  local ev = f and f.events
  if ev and ev.phase == "in" then ev.fade, ev.phase = 0, nil; h.loaded = true end
  if not (ev and ev.phase) then h.loaded = true end
  if h.loaded then h.t = h.t + math.min(dt, 1 / 20) end
  if h.t >= M.HANDOFF_S or love.timer.getTime() - h.startedAt > 8 then
    if h.canvas then pcall(h.canvas.release, h.canvas) end
    M.handoff = nil
  end
end

-- drawn over the field (PlusBoot), the frozen road frame fading out
function M.draw(f)
  local h = M.handoff
  if not (h and h.canvas and f and f.layout) then return end
  local L = f:layout()
  local a = h.loaded and math.max(0, 1 - h.t / M.HANDOFF_S) or 1
  a = a * a * (3 - 2 * a)
  local g = love.graphics
  g.setColor(1, 1, 1, a)
  g.draw(h.canvas, L.view.x, L.view.y, 0, L.view.w / h.canvas:getWidth(), L.view.h / h.canvas:getHeight())
  g.setColor(1, 1, 1, 1)
end

-- the town's song after a road arrives: the journey's 2,000 ms fade (once installed; + runs only)
function M.installMusic()
  local ok, Mu = pcall(require, "src.colosseum.ColosseumMusic")
  if not ok or type(Mu) ~= "table" or Mu._plusRoadFade then return end
  Mu._plusRoadFade = true
  local o = Mu.request
  function Mu.request(id, fadeMs, ...)
    if M.musicUntil and love.timer.getTime() < M.musicUntil and id ~= require("src.colosseum.worldmap.WorldMap").MUSIC then
      local B = package.loaded["src.colosseum.plus.PlusBoot"]
      if B and B.active and (tonumber(fadeMs) or 0) < M.JOURNEY_FADE_MS then
        fadeMs = M.JOURNEY_FADE_MS
        M.musicUntil = nil
        M.stats.musicFades = M.stats.musicFades + 1
      end
    end
    return o(id, fadeMs, ...)
  end
end

return M
