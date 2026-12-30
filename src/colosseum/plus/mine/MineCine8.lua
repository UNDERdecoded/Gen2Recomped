-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-MINE-8 (cpmine8): THE BRIGHTVEIN's two 3D CINEMATICS, played from the field in the style of the other
-- HEART OF ORRE cutscenes (the opening THE AERIE / the post-credits montage: CpIntro's own player - letterbox, bloom, grade,
-- skip prompt - with a shot list of its own):
--   C3 THE REFINERY (B4 THE WORKS, quests/i9.lua press_in): the press hall in red light -> gold crystal on the belt -> the
--      INVERSION PRESS slams in a violet flash (speed ramp, sparks, steam) -> a black-violet crystal drops out, red core
--      pulsing -> the concentrate surges up the pipes -> a CHIMECHO in a dosing cradle, violet creeping up it, eyes red ->
--      the dispatch board's PROJECT AERIE line -> Wes and Rui.
--   C5 COLLAPSE (B5 THE HEARTVEIN, quests/i9.lua relight): Wes, Rui and the lead POKeMON at the HEARTSTONE -> the gold wave
--      climbs the stone (the violet burns back above it) -> the six emitters overload one after another in spark cascades ->
--      the cavern cracks (falling rock, dust, timbers, flickering light, shaking) -> CAIRN runs and leaps into the laden ore
--      cart, it shoots off down the siding -> Wes and Rui run for the other cart -> (the playable ride, MineCart7).
-- The sets are the mine's own ORIGINAL library models (data/models/lib_i9_*.glb through intro/CpiGlb) plus procedural cave
-- shells, rails, pipes and debris (CpiGfx geometry); the actors are the room's live people (Wes, Rui, CAIRN: their disc
-- field models with their own idle / walk / run clips) and the POKeMON by species (CpIntro.loadActor). The scene's lines
-- are the quest's own text (i9), shown as subtitles in the lower letterbox bar. Skippable like the opening (any button,
-- then again). Script api (one "-- cpmine8" line in PlusScript): p.mineCine(id, opts) -> true when it played (or was
-- skipped), false when it could not start (the quest then plays its SceneCam fallback).
-- Pure parts (M.list, M.timeline, M.ramY, M.pages) run without LOVE (tests/colosseum_cpmine8_test.lua). Original code.
local M = {}
M.OFF = false
M.stats = { plays = 0, finished = 0, skipped = 0, err = nil, built = {}, actors = {}, frames = 0, buildMs = 0, last = nil }
M.MON_C3 = 411          -- CHIMECHO (the disc's species row; the cradle's POKeMON, the B4 gift)
M.MON_FALLBACK = 196    -- ESPEON when the party lead cannot be read
M.SLAM_PERIOD = 2.4     -- the press's stroke (s)

local sin, cos, pi, max, min, floor, abs, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.floor, math.abs, math.sqrt
local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
local function ramp(x, a, b) return clamp01((x - a) / (b - a)) end
local function smooth(t) t = clamp01(t); return t * t * (3 - 2 * t) end
local function lerp(a, b, k) return a + (b - a) * k end
local function lerp3(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
local function hash(i, j, s) local x = sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return x - floor(x) end
local function bump(x, a, b) if x <= a or x >= b then return 0 end; return sin((x - a) / (b - a) * pi) end

-- the press ram's height offset at a time within its stroke (0 = up; -1 = down on the bed). u = phase 0..1: a slow rise,
-- a hold at the top, a fast drop at SLAM (0.78-0.82), a short dwell on the bed
function M.ramY(u)
  u = u % 1
  if u < 0.55 then return -1 + smooth(u / 0.55) end
  if u < 0.78 then return 0 end
  if u < 0.82 then local k = (u - 0.78) / 0.04; return -(k * k) end
  return -1
end

-- a text entry (string or pages) -> pages
function M.pages(v)
  if type(v) == "string" then return { v } end
  if type(v) == "table" then local o = {}; for _, s in ipairs(v) do if type(s) == "string" then o[#o + 1] = s end end; return o end
  return {}
end

-- ==== geometry helpers (CpiGfx geo) ==========================================================================================
local function gfx() return require("src.colosseum.plus.intro.CpiGfx") end
local function cam() return require("src.colosseum.plus.intro.CpiCam") end
local function glb() return require("src.colosseum.plus.intro.CpiGlb") end

-- a cave shell round (cx, cz): radius R at the floor, closing in to a dome of height H; rough (hash) and faceted
local function shell(g, cx, cz, R, H, seed, lo, hi, floorCol, nA, nY)
  nA, nY = nA or 40, nY or 9
  local P = {}
  for j = 0, nY do
    P[j] = {}
    local v = j / nY
    for i = 0, nA - 1 do
      local a = i / nA * 2 * pi
      local r = R * (1 - 0.55 * v * v) * (0.88 + 0.22 * hash(i, j, seed)) * (j == nY and 0.35 or 1)
      P[j][i] = { cx + cos(a) * r, H * v + (j > 0 and (hash(i, j, seed + 3) - 0.5) * H * 0.08 or 0), cz + sin(a) * r }
    end
  end
  for j = 0, nY - 1 do
    for i = 0, nA - 1 do
      local i2 = (i + 1) % nA
      local k = (j + 0.5) / nY
      local sh = 0.72 + 0.4 * hash(i, j, seed + 7)
      local c = lerp3(lo, hi, k)
      g:quad(P[j][i], P[j + 1][i], P[j + 1][i2], P[j][i2], { c[1] * sh, c[2] * sh, c[3] * sh }, 0)
    end
  end
  local top = { cx, H * 1.02, cz }
  for i = 0, nA - 1 do local i2 = (i + 1) % nA; g:tri(P[nY][i], top, P[nY][i2], hi, 0) end
  -- the floor: rings of rough slabs
  for ring = 0, 3 do
    local r0, r1 = R * ring / 4, R * (ring + 1) / 4 * 1.02
    for i = 0, nA - 1 do
      local a0, a1 = i / nA * 2 * pi, (i + 1) / nA * 2 * pi
      local sh = 0.8 + 0.3 * hash(i, ring, seed + 11)
      local fc = { floorCol[1] * sh, floorCol[2] * sh, floorCol[3] * sh }
      local y0, y1 = (hash(i, ring, seed + 5) - 0.5) * 0.6, (hash(i + 1, ring, seed + 5) - 0.5) * 0.6
      g:quad({ cx + cos(a0) * r0, y0, cz + sin(a0) * r0 }, { cx + cos(a0) * r1, y0, cz + sin(a0) * r1 },
        { cx + cos(a1) * r1, y1, cz + sin(a1) * r1 }, { cx + cos(a1) * r0, y1, cz + sin(a1) * r0 }, fc, 0)
    end
  end
end

-- a pair of rails + sleepers from (x0, z0) to (x1, z1)
local function rails(g, x0, z0, x1, z1, gauge)
  gauge = gauge or 7
  local dx, dz = x1 - x0, z1 - z0
  local L = sqrt(dx * dx + dz * dz)
  dx, dz = dx / L, dz / L
  local rx, rz = -dz, dx
  local function seg(ax, az, bx, bz, w, y0, y1, col)
    local a1, a2 = { ax + rx * w, y0, az + rz * w }, { ax - rx * w, y0, az - rz * w }
    local b1, b2 = { bx + rx * w, y0, bz + rz * w }, { bx - rx * w, y0, bz - rz * w }
    local A1, A2, B1, B2 = { a1[1], y1, a1[3] }, { a2[1], y1, a2[3] }, { b1[1], y1, b1[3] }, { b2[1], y1, b2[3] }
    g:quad(A1, B1, B2, A2, col, 0); g:quad(a1, b1, B1, A1, col, 0); g:quad(a2, A2, B2, b2, col, 0)
  end
  for s = -1, 1, 2 do
    local ox, oz = rx * gauge * 0.5 * s, rz * gauge * 0.5 * s
    seg(x0 + ox, z0 + oz, x1 + ox, z1 + oz, 0.5, 0.8, 2.0, { 0.42, 0.4, 0.38 })
  end
  for d = 0, L, 6 do
    local cx, cz = x0 + dx * d, z0 + dz * d
    seg(cx - dx * 1.2, cz - dz * 1.2, cx + dx * 1.2, cz + dz * 1.2, gauge * 0.85, 0.0, 0.9, { 0.3, 0.2, 0.12 })
  end
end

-- a faceted boulder (local, origin at its centre)
local function boulder(g, r, seed, col)
  local seg, rings = 7, 5
  local P = {}
  for j = 0, rings do
    P[j] = {}
    local la = -pi / 2 + pi * j / rings
    for i = 0, seg - 1 do
      local lo = i / seg * 2 * pi
      local k = (j == 0 or j == rings) and 1 or (0.75 + 0.45 * hash(i, j, seed))
      P[j][i] = { cos(la) * cos(lo) * r * k, sin(la) * r * k * 0.8, cos(la) * sin(lo) * r * k }
    end
  end
  for j = 0, rings - 1 do
    for i = 0, seg - 1 do
      local i2 = (i + 1) % seg
      local sh = 0.75 + 0.35 * hash(i, j, seed + 2)
      g:quad(P[j][i], P[j][i2], P[j + 1][i2], P[j + 1][i], { col[1] * sh, col[2] * sh, col[3] * sh }, 0)
    end
  end
end

-- a gem (octahedron-ish, local)
local function gem(g, r, h, col, e)
  local top, bot = { 0, h, 0 }, { 0, -h * 0.4, 0 }
  local n = 6
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
    local p0, p1 = { cos(a0) * r, 0, sin(a0) * r }, { cos(a1) * r, 0, sin(a1) * r }
    g:tri(p0, top, p1, col, e); g:tri(p1, bot, p0, { col[1] * 0.7, col[2] * 0.7, col[3] * 0.7 }, e)
  end
end

local function meshOf(g) local m = g:mesh(); return m end
local function glbMesh(id, scale, opts)
  local G = gfx().geo()
  if not glb().add(G, id, 0, 0, 0, 0, scale or 1, opts) then return nil end
  return meshOf(G)
end

-- ==== the sets ===============================================================================================================
M.C3 = { -- the press hall (B4)
  R = 230, H = 150,
  press = { 0, 0, 0, 1.5 },
  ramBox = { -12, 0, -7, 12, 12, 7 }, ramTop = 44, ramBed = 20,
  inX0 = -106, inX1 = -34, outX0 = 34, outX1 = 106, beltY = 10.8,
  vats = { { -80, -110 }, { 0, -125 }, { 80, -110 } },
  cradles = { { -150, -40 }, { -150, 0 }, { -150, 40 }, { -150, 80 } }, cradleY = 7,
  board = { 150, 26, -60 },
  pipeY = 104,
  wes = { 62, 0, 112 }, rui = { 46, 0, 118 },
}
M.C5 = { -- the Heartvein (B5)
  R = 320, H = 240,
  stone = { 0, 0, -40, 1.25 }, stoneH = 88, stoneR = 34,
  emitR = 130, emitH = 31,
  rail0 = { 150, -160 }, rail1 = { 330, -330 },
  cartC = { 236, -250 }, cartE = { 206, -222 },
  wes = { -14, 0, 42 }, rui = { 6, 0, 38 }, mon = { 26, 0, 48 },
}

local function buildC3(low)
  local C = M.C3
  local G = gfx().geo()
  shell(G, 0, 0, C.R, C.H, 3, { 0.34, 0.24, 0.19 }, { 0.15, 0.11, 0.11 }, { 0.24, 0.19, 0.16 }, low and 28 or 40, low and 7 or 9)
  local add = function(id, x, z, rot, s, o) glb().add(G, id, x, 0, z, rot, s, o) end
  add("lib_i9_press", C.press[1], C.press[3], 0, C.press[4])
  add("lib_i9_conveyor", -70, 0, 0, 1.2); add("lib_i9_conveyor", 70, 0, 0, 1.2)
  for _, v in ipairs(C.vats) do add("lib_i9_vat", v[1], v[2], 0, 1.2) end
  for _, c in ipairs(C.cradles) do add("lib_i9_cradle", c[1], c[2], 90, 1.15) end
  add("lib_i9_crystal_m", -122, 10, 30, 1.0); add("lib_i9_crystal_s", -116, -12, 70, 1.0)
  add("lib_i9_shadow_m", 118, 12, 10, 1.0); add("lib_i9_shadow_m", 110, -16, 140, 0.8); add("lib_i9_shadow_s", 124, -2, 200, 1.0)
  add("lib_i9_timberset", 0, 205, 0, 1.3); add("lib_i9_timberset", -170, 150, 50, 1.2); add("lib_i9_timberset", 170, 150, -50, 1.2)
  add("lib_i9_lantern", -60, 150, 0, 1.0); add("lib_i9_lantern", 60, 150, 0, 1.0); add("lib_i9_lantern", 140, 40, 0, 1.0)
  add("lib_i9_scar", -190, -60, 80, 1.3); add("lib_i9_scar", 185, 70, -100, 1.2)
  -- vertical risers from the vats into the ceiling pipe, and the press's own riser
  for _, v in ipairs(C.vats) do G:box(v[1] - 2.2, 40, v[2] - 2.2, v[1] + 2.2, C.pipeY + 3, v[2] + 2.2, { 0.36, 0.34, 0.36 }, 0) end
  G:box(-2.6, 60, -10, 2.6, C.pipeY + 3, -5, { 0.36, 0.34, 0.36 }, 0)
  G:box(-2.6, C.pipeY - 2, -110, 2.6, C.pipeY + 3, -5, { 0.33, 0.31, 0.33 }, 0)
  -- the dispatch board (dark panel + frame; its lit rows are dynamic)
  local b = C.board
  G:box(b[1] - 2, b[2] - 16, b[3] - 24, b[1] + 2, b[2] + 16, b[3] + 24, { 0.08, 0.08, 0.1 }, 0)
  G:box(b[1] - 3, b[2] - 17, b[3] - 25, b[1] - 1.5, b[2] + 17, b[3] - 23.5, { 0.4, 0.38, 0.3 }, 0)
  G:box(b[1] - 3, b[2] - 17, b[3] + 23.5, b[1] - 1.5, b[2] + 17, b[3] + 25, { 0.4, 0.38, 0.3 }, 0)
  G:box(b[1] - 0.5, 0, b[3] - 2, b[1] + 1.5, b[2] - 16, b[3] + 2, { 0.3, 0.28, 0.25 }, 0)
  -- red warning lamps on the walls
  for _, l in ipairs({ { -100, 60, 150 }, { 100, 60, 150 }, { -190, 50, 0 }, { 190, 50, 0 } }) do G:box(l[1] - 2.5, l[2] - 2.5, l[3] - 2.5, l[1] + 2.5, l[2] + 2.5, l[3] + 2.5, { 1.0, 0.18, 0.12 }, 1) end
  local set = { static = meshOf(G) }
  local R = gfx().geo(); R:box(C.ramBox[1], C.ramBox[2], C.ramBox[3], C.ramBox[4], C.ramBox[5], C.ramBox[6], { 0.46, 0.44, 0.46 }, 0)
  R:box(C.ramBox[1] + 2, -1.2, C.ramBox[3] + 1.5, C.ramBox[4] - 2, 0.2, C.ramBox[6] - 1.5, { 0.75, 0.4, 0.95 }, 0.9) -- the die face (violet)
  set.ram = meshOf(R)
  local Gm = gfx().geo(); gem(Gm, 2.2, 3.2, { 1.0, 0.78, 0.3 }, 0.8); set.goldGem = meshOf(Gm)
  local Sm = gfx().geo(); gem(Sm, 2.6, 3.6, { 0.18, 0.08, 0.24 }, 0.15); gem(Sm, 0.9, 1.6, { 1.0, 0.12, 0.1 }, 1.0); set.shadowGem = meshOf(Sm)
  local Pp = gfx().geo(); Pp:box(-3.2, -3.2, -3.2, 3.2, 3.2, 3.2, { 0.7, 0.25, 1.0 }, 1.0); set.surge = meshOf(Pp)
  local Bd = gfx().geo(); Bd:box(-0.4, -1, -20, 0.4, 1, 20, { 1.0, 0.62, 0.2 }, 1.0); set.boardRow = meshOf(Bd)
  return set
end

local function buildC5(low)
  local C = M.C5
  local G = gfx().geo()
  shell(G, 0, -40, C.R, C.H, 11, { 0.46, 0.34, 0.16 }, { 0.2, 0.11, 0.28 }, { 0.26, 0.2, 0.15 }, low and 30 or 44, low and 7 or 10)
  local add = function(id, x, z, rot, s, o) glb().add(G, id, x, 0, z, rot, s, o) end
  for i = 0, 13 do
    local a = i / 14 * 2 * pi + 0.2
    local r = C.R * (0.8 + 0.08 * hash(i, 1, 5))
    local x, z = cos(a) * r, -40 + sin(a) * r
    if not (x > 120 and z < -120) then -- (the siding's corner stays clear)
      if i % 3 == 0 then add("lib_i9_shadow_m", x, z, i * 47, 1.4) elseif i % 3 == 1 then add("lib_i9_crystal_l", x, z, i * 31, 1.2) else add("lib_i9_spire", x, z, i * 53, 1.0) end
    end
  end
  add("lib_i9_crystal_m", -70, 30, 20, 1.0); add("lib_i9_crystal_s", 60, 40, 80, 1.0); add("lib_i9_crystal_m", -40, -150, 200, 1.1)
  add("lib_i9_lantern", -60, 90, 0, 1.0); add("lib_i9_lantern", 120, 20, 0, 1.0); add("lib_i9_lantern", 150, -110, 0, 1.0)
  add("lib_i9_timberset", 200, -195, -45, 1.2)
  add("lib_i9_orecart_empty", C.cartE[1], C.cartE[2], 40 + 90, 0.9)
  rails(G, C.rail0[1], C.rail0[2], C.rail1[1], C.rail1[2], 7)
  rails(G, C.rail0[1] - 30, C.rail0[2] + 28, C.rail1[1] - 30, C.rail1[2] + 28, 7)
  local set = { static = meshOf(G) }
  set.stoneV = glbMesh("lib_i9_heartstone", C.stone[4])
  set.stoneG = glbMesh("lib_i9_heartstone_gold", C.stone[4] * 0.985)
  set.emitter = glbMesh("lib_i9_emitter", 1.0)
  set.cart = glbMesh("lib_i9_orecart", 0.9)
  local Rg = gfx().geo(); Rg:torus(0, 0, 0, 1, 0.06, 28, 5, { 1.0, 0.82, 0.35 }, 1.0); set.ring = meshOf(Rg)
  local Rk = gfx().geo(); boulder(Rk, 1, 3, { 0.36, 0.3, 0.26 }); set.rock = meshOf(Rk)
  local Rk2 = gfx().geo(); boulder(Rk2, 1, 9, { 0.4, 0.33, 0.24 }); set.rock2 = meshOf(Rk2)
  local Tb = gfx().geo(); Tb:box(-1.6, -1.6, -18, 1.6, 1.6, 18, { 0.36, 0.24, 0.13 }, 0); set.timber = meshOf(Tb)
  return set
end

-- ==== env / particles helpers ================================================================================================
local function envC3(flash, flicker)
  local f = flicker or 1
  return { sunDir = { 0.25, -1, 0.3 }, sunCol = { 0.22 * f, 0.1 * f, 0.08 * f }, ambTop = { 0.17, 0.1, 0.1 }, ambBot = { 0.06, 0.03, 0.04 },
    fogCol = { 0.07, 0.02, 0.03 }, fogDen = 0.0016,
    points = { { { -100, 60, 120 }, { 1.4 * f, 0.26 * f, 0.18 * f } }, { { 100, 60, 120 }, { 1.4 * f, 0.26 * f, 0.18 * f } },
      { { 0, 28, 30 }, { 0.5 + 2.4 * flash, 0.2 + 0.8 * flash, 0.9 + 2.8 * flash } }, { { -115, 22, 10 }, { 1.1, 0.85, 0.4 } } } }
end
local function envC5(gold, flicker, pop)
  local f = flicker or 1
  local st = lerp3({ 1.1, 0.35, 1.5 }, { 1.9, 1.35, 0.5 }, gold)
  return { sunDir = { -0.2, -1, -0.3 }, sunCol = lerp3({ 0.16, 0.08, 0.22 }, { 0.3, 0.22, 0.1 }, gold), ambTop = lerp3({ 0.15, 0.08, 0.2 }, { 0.22, 0.16, 0.1 }, gold),
    ambBot = { 0.05, 0.04, 0.06 }, fogCol = lerp3({ 0.05, 0.03, 0.08 }, { 0.08, 0.06, 0.03 }, gold), fogDen = 0.0011,
    points = { { { 0, 60, -40 }, { st[1] * f, st[2] * f, st[3] * f } }, { { 0, 20, 60 }, { 0.55 * f, 0.45 * f, 0.3 * f } },
      { pop and pop[1] or { 0, -9999, 0 }, pop and pop[2] or { 0, 0, 0 } }, { { 150, 30, -110 }, { 0.9 * f, 0.7 * f, 0.35 * f } } } }
end
local function emit(S, p) return gfx().emit(S.pool, p) end
local function sparks(S, at, n, col, spd)
  for _ = 1, S.low and floor(n / 2) or n do
    local a, e = math.random() * 2 * pi, math.random() * 0.9 + 0.1
    local v = (spd or 60) * (0.5 + math.random())
    emit(S, { pos = { at[1], at[2], at[3] }, vel = { cos(a) * v * (1 - e * 0.5), v * e, sin(a) * v * (1 - e * 0.5) }, life = 0.4 + math.random() * 0.5, size = 0.5, stretch = 2.6,
      col = col or { 1.0, 0.7, 0.35, 1 }, add = true, drag = 1.5, grav = 90 })
  end
end
local function puff(S, at, n, col, size, up)
  for _ = 1, S.low and max(1, floor(n / 2)) or n do
    emit(S, { pos = { at[1] + (math.random() - 0.5) * 6, at[2], at[3] + (math.random() - 0.5) * 6 }, vel = { (math.random() - 0.5) * 18, (up or 14) * (0.5 + math.random()), (math.random() - 0.5) * 18 },
      life = 1.4 + math.random(), size = size or 6, grow = 2.2, col = col or { 0.7, 0.66, 0.66, 0.35 }, drag = 1.2, grav = -2, fadeIn = 0.2 })
  end
end
local function sub(S, key, who, t0, t1) S.say = { key = key, who = who, t0 = t0, t1 = t1 } end

-- ==== C3 THE REFINERY ========================================================================================================
-- cptrail7: the visible actions also go to CpcFx5 (the game's own synthesized effects, CpcSfx7, at the SFX volume; a
-- recorder's hook) - layered under the disc cue each one already plays. Nil-safe: nothing happens if the module is absent.
local function fx7(kind, sub, pos, size)
  local okF, F = pcall(require, "src.colosseum.plus.intro.CpcFx5")
  if okF and type(F) == "table" and F.emit and (not F.on or F.on()) then pcall(F.emit, kind, sub, pos, size or 1) end
end
M.fx7 = fx7

local function slamFx(S, lt, at, force)
  -- one slam per stroke (or the shot's own forced one): sparks, steam, sound, shake
  local idx = force and 1 or floor((S.T or lt) / M.SLAM_PERIOD + 0.18)
  local u = force and 0 or (((S.T or lt) / M.SLAM_PERIOD) % 1)
  if force or (u >= 0.82 and u < 0.9) then
    if S.mem.slam ~= idx then
      S.mem.slam = idx
      sparks(S, at, 26, { 0.85, 0.45, 1.0, 1 }, 70); sparks(S, at, 14, { 1.0, 0.75, 0.4, 1 }, 55)
      puff(S, { at[1] - 16, at[2] - 6, at[3] + 4 }, 4, { 0.8, 0.78, 0.8, 0.3 }, 7, 18); puff(S, { at[1] + 16, at[2] - 6, at[3] + 4 }, 4, { 0.8, 0.78, 0.8, 0.3 }, 7, 18)
      S.sound(0x3F, 0.9)
      fx7("mach", "press", at, 1); fx7("steam", "press", at, 1) -- cptrail7
      S.mem.slamT = S.T
    end
  end
  local since = (S.T or 0) - (S.mem.slamT or -9)
  return since >= 0 and since < 0.5 and (1 - since / 0.5) or 0
end
local function drawC3Dynamic(R, S, ramOff, opts)
  local C, set, Cm = M.C3, S.sets.mine, cam()
  local ry = C.ramBed + (C.ramTop - C.ramBed) * (1 + ramOff)
  R:lit(set.ram, Cm.model({ C.press[1], ry, C.press[3] + 2 }, { 0, 0, 1 }, { 0, 1, 0 }, 1))
  -- gold crystals on the infeed (moving +x), black-violet ones on the outfeed
  local T = S.T or 0
  for i = 0, 5 do
    local x = C.inX0 + ((T * 9 + i * 12.5) % (C.inX1 - C.inX0))
    R:lit(set.goldGem, Cm.model({ x, C.beltY + 1.2, (i % 2 == 0) and 1.5 or -1.5 }, { sin(i), 0, cos(i) }, { 0, 1, 0 }, 1), 1, 0.7 + 0.3 * sin(T * 3 + i))
  end
  for i = 0, 4 do
    local x = C.outX0 + 6 + ((T * 9 + i * 13) % (C.outX1 - C.outX0 - 6))
    R:lit(set.shadowGem, Cm.model({ x, C.beltY + 1.2, (i % 2 == 0) and -1.2 or 1.4 }, { cos(i), 0, sin(i) }, { 0, 1, 0 }, 1), 1, 0.6 + 0.4 * sin(T * 5 + i * 2))
  end
  -- the dispatch board rows (amber; the last one = PROJECT AERIE, red, blinking)
  local b = C.board
  for r = 0, 6 do
    local on = r == 6 and (0.5 + 0.5 * sin(T * 6)) or (0.55 + 0.25 * hash(r, floor(T * 2), 4))
    R:lit(set.boardRow, Cm.model({ b[1] - 2.3, b[2] + 11 - r * 3.6, b[3] }, { 0, 0, 1 }, { 0, 1, 0 }, 1), 1, on, r == 6 and { 1.4, 0.3, 0.25 } or { 1, 1, 1 }) -- cpmine8 (run m8a: rows ran along x, seen end-on): along the board (z)
  end
  -- the concentrate surging along the ceiling pipe (opts.surge = 0..1 pulse phase; nil = idle glow)
  if opts and opts.surge then
    for i = 0, 15 do
      local k = i / 15
      local x = lerp(-80, 80, k)
      local w = 0.25 + 0.75 * max(0, sin((k * 3 - opts.surge * 4) * pi))
      R:lit(set.surge, Cm.model({ x, C.pipeY, -110 }, { 0, 0, 1 }, { 0, 1, 0 }, 0.9), 1, w)
    end
  end
end
local function c3Shots()
  local C = M.C3
  local shots = {}
  local function base(S, lt, flash, actors)
    S.env = envC3(flash or 0)
    S.actors = actors or {}
  end
  local function grade(lt, dur, extra)
    local g = { bloom = 0.95, thresh = 0.62, lift = { 0.03, 0.0, 0.01 }, gain = { 1.06, 0.9, 0.9 }, sat = 1.02, vig = 0.6, grain = 0.03,
      fade = max(1 - ramp(lt, 0, 0.35), ramp(lt, dur - 0.3, dur)) }
    for k, v in pairs(extra or {}) do g[k] = v end
    return g
  end
  local function wesRui(S, face)
    local h = S.sets.mine.h
    return { { who = "wes", pos = C.wes, fwd = face or { -0.35, 0, -1 }, h = h.wes, light = { 1.05, 0.8, 0.75 } },
      { who = "rui", pos = C.rui, fwd = face or { -0.2, 0, -1 }, h = h.rui, light = { 1.05, 0.8, 0.75 }, phase = 0.4 } }
  end
  shots[1] = { id = "c3.1", name = "THE PRESS HALL", dur = 5.5, run = function(S, lt, dt)
    local k = smooth(lt / 5.5)
    S.cam = { eye = lerp3({ 105, 62, 118 }, { 72, 44, 92 }, k), at = lerp3({ 0, 24, 0 }, { 0, 20, -10 }, k), fov = 50 - 4 * k, roll = 1.5 } -- cpmine8 (run m8a: the eye started outside the dome shell: only the rock showed)
    local u = ((S.T or lt) / M.SLAM_PERIOD) % 1
    local fl = slamFx(S, lt, { 0, C.ramBed, 8 })
    base(S, lt, fl, wesRui(S))
    S.set = function(R) R:lit(S.sets.mine.static); drawC3Dynamic(R, S, M.ramY(u), { surge = (S.T or 0) * 0.5 % 1 }) end
    S.shake = fl * 0.25
    S.card = { lines = { "THE REFINERY" }, sub = "B4  -  THE WORKS", low = true, a = bump(lt, 0.4, 4.6) ^ 0.5, plate = 0.8 }
    S.grade = grade(lt, 5.5)
    sub(S, "press_in", nil, 1.6, 5.4)
  end }
  shots[2] = { id = "c3.2", name = "GOLD ON THE BELT", dur = 4.0, run = function(S, lt, dt)
    local k = smooth(lt / 4)
    S.cam = { eye = { -112 + 22 * k, 13 - 1.5 * k, 20 - 4 * k }, at = { -70 + 34 * k, 10, 0 }, fov = 32 - 4 * k, roll = -2 }
    local u = ((S.T or lt) / M.SLAM_PERIOD) % 1
    local fl = slamFx(S, lt, { 0, C.ramBed, 8 })
    base(S, lt, fl)
    S.set = function(R) R:lit(S.sets.mine.static); drawC3Dynamic(R, S, M.ramY(u)) end
    if math.random() < 0.3 then emit(S, { pos = { -90 + math.random() * 50, C.beltY + 3, (math.random() - 0.5) * 6 }, vel = { 4, 3, 0 }, life = 1.0, size = 0.6, col = { 1, 0.85, 0.45, 0.8 }, add = true }) end
    S.shake = fl * 0.15
    S.grade = grade(lt, 4.0, { gain = { 1.08, 0.96, 0.86 } })
  end }
  shots[3] = { id = "c3.3", name = "THE SLAM", dur = 3.6, run = function(S, lt, dt)
    local SL = 1.5
    local k = smooth(lt / 3.6)
    S.cam = { eye = { 6 - 8 * k, 26 + 2 * k, 64 - 14 * k }, at = { 0, 22, 0 }, fov = 40 - 6 * k, roll = 2 * sin(lt) }
    local u = lt < SL and (0.55 + (lt / SL) * 0.23) or (0.78 + min(0.22, (lt - SL) * 0.9))
    local fl = 0
    if lt >= SL + 0.04 then fl = slamFx(S, lt, { 0, C.ramBed, 8 }, true) end
    S.timeScale = (lt > SL - 0.25 and lt < SL + 0.5) and 0.35 or 1
    base(S, lt, fl)
    S.set = function(R) R:lit(S.sets.mine.static); drawC3Dynamic(R, S, M.ramY(u)) end
    S.shake = fl * 0.7
    S.grade = grade(lt, 3.6, { flash = fl * 0.55, aberr = fl * 0.006, lift = { 0.04 * fl, 0.0, 0.06 * fl } })
    sub(S, "press_slam", nil, 1.9, 3.6)
  end }
  shots[4] = { id = "c3.4", name = "BLACK CRYSTAL", dur = 3.6, run = function(S, lt, dt)
    local k = smooth(lt / 3.6)
    S.cam = { eye = { 92 - 10 * k, 21, 38 - 6 * k }, at = { 50 + 14 * k, 11, 0 }, fov = 36 - 3 * k }
    local u = ((S.T or lt) / M.SLAM_PERIOD) % 1
    local fl = slamFx(S, lt, { 0, C.ramBed, 8 })
    base(S, lt, fl)
    local drop = ramp(lt, 0.3, 1.1)
    local x = lerp(24, 70, ramp(lt, 1.1, 3.6))
    local y = lerp(C.ramBed, C.beltY + 1.5, drop * drop)
    S.set = function(R)
      R:lit(S.sets.mine.static); drawC3Dynamic(R, S, M.ramY(u))
      R:lit(S.sets.mine.shadowGem, cam().model({ x, y, 0 }, { 1, 0, 0.3 }, { 0, 1, 0 }, 1.8), 1, 0.7 + 0.3 * sin((S.T or 0) * 7))
    end
    if math.random() < 0.5 then emit(S, { pos = { x + (math.random() - 0.5) * 4, y + 2, (math.random() - 0.5) * 4 }, vel = { 0, 6, 0 }, life = 0.8, size = 0.7, col = { 0.7, 0.2, 1.0, 0.9 }, add = true }) end
    S.shake = fl * 0.15
    S.grade = grade(lt, 3.6, { gain = { 1.0, 0.86, 1.04 } })
  end }
  shots[5] = { id = "c3.5", name = "THE CONCENTRATE", dur = 3.6, run = function(S, lt, dt)
    local k = smooth(lt / 3.6)
    S.cam = { eye = { 30, 34, 40 }, at = lerp3({ 0, 44, -110 }, { 0, 100, -100 }, k), fov = 46 }
    local u = ((S.T or lt) / M.SLAM_PERIOD) % 1
    local fl = slamFx(S, lt, { 0, C.ramBed, 8 })
    base(S, lt, fl)
    S.set = function(R) R:lit(S.sets.mine.static); drawC3Dynamic(R, S, M.ramY(u), { surge = lt / 1.2 }) end
    if math.random() < 0.4 then local v = C.vats[math.random(1, 3)]; puff(S, { v[1], 42, v[2] }, 1, { 0.55, 0.3, 0.7, 0.25 }, 5, 10) end
    S.grade = grade(lt, 3.6, { gain = { 0.98, 0.88, 1.08 } })
  end }
  shots[6] = { id = "c3.6", name = "THE CRADLE", dur = 5.6, run = function(S, lt, dt)
    local cr = C.cradles[2]
    local mp = { cr[1] + 20, C.cradleY + 3, cr[2] } -- cpmine8 (run m8a: inside the cradle model's crystal it was hidden): floating in front of the cradle
    local k = smooth(lt / 5.6)
    S.cam = { eye = { mp[1] + 46 - 10 * k, 20 - 2 * k, mp[3] + 20 - 4 * k }, at = { mp[1] - 4, mp[2] + 7, mp[3] }, fov = 38 - 5 * k } -- cpmine8: framed on the POKeMON, not the crystal
    local sh = ramp(lt, 0.8, 4.6)
    -- cpcanim5: CHIMECHO was a speck under the violet: half as big again (its middle where the camera looks), it swings like the chime it
    -- is, twists away from the violet as it climbs, and hangs limp at the end; the ring closes round it instead of under it
    local on5 = require("src.colosseum.plus.intro.CpcFlight5").ON
    local hm = (S.sets.mine.h.mon or 12) * (on5 and 1.5 or 1)
    local up5
    if on5 then
      local fear = bump(lt, 0.7, 4.7)
      mp[2] = C.cradleY + 1 + 0.5 * sin(lt * 2.3) * (1 - 0.7 * sh)
      up5 = { 0.10 * sin(lt * 2.1) * (1 - 0.6 * sh) - 0.16 * fear, 1, (0.16 - 0.08 * sh) * sin(lt * 1.7 + 0.6) + 0.07 * fear * sin(lt * 17) }
    end
    base(S, lt, 0, { { who = "mon", pos = mp, fwd = { 1, 0, 0 }, up = up5, h = hm, rate = 0.6 - 0.4 * sh, --[[ cpcanim5: up, hm ]]
      light = lerp3({ 1.0, 0.95, 0.95 }, { 0.5, 0.22, 0.8 }, sh), eye = ramp(lt, 4.7, 5.1) } })
    S.set = function(R) R:lit(S.sets.mine.static); drawC3Dynamic(R, S, 0) end
    -- the violet climbing it from the feet: a ring of motes rising with the dose
    local yLow, rR = on5 and C.cradleY + 2 or C.cradleY, on5 and 7.5 or 6 -- cpcanim5
    local yTop = yLow + hm * sh -- cpcanim5 (hm)
    for _ = 1, (S.low and 1 or 2) do
      local a = math.random() * 2 * pi
      emit(S, { pos = { mp[1] + cos(a) * rR, yLow + math.random() * max(1, yTop - yLow), mp[3] + sin(a) * rR }, --[[ cpcanim5 ]] vel = { -cos(a) * 3, 5, -sin(a) * 3 }, life = 0.9, size = 0.9,
        col = { 0.6, 0.15, 0.95, 0.85 }, add = true })
    end
    if sh > 0 and math.random() < 0.15 then sparks(S, { mp[1], yTop, mp[3] }, 2, { 0.8, 0.3, 1.0, 1 }, 18) end
    S.grade = grade(lt, 5.6, { gain = lerp3({ 1.0, 0.95, 0.95 }, { 1.02, 0.84, 1.06 }, sh), vig = 0.7 })
  end }
  shots[7] = { id = "c3.7", name = "THE DISPATCH BOARD", dur = 3.2, run = function(S, lt, dt)
    local b = C.board
    local k = smooth(lt / 3.2)
    S.cam = { eye = { b[1] - 46 + 8 * k, b[2] + 2, b[3] + 10 - 6 * k }, at = { b[1], b[2], b[3] }, fov = 34 - 6 * k }
    base(S, lt, 0)
    S.set = function(R) R:lit(S.sets.mine.static); drawC3Dynamic(R, S, 0) end
    S.card = { lines = { "PROJECT AERIE" }, sub = "DISPATCH  -  DELIVERED", small = true, lowY = 0.82, a = bump(lt, 0.5, 3.2) ^ 0.4, plate = 0.9 }
    S.grade = grade(lt, 3.2, { gain = { 1.06, 0.92, 0.84 } })
  end }
  shots[8] = { id = "c3.8", name = "WHERE IT STARTS", dur = 6.0, run = function(S, lt, dt)
    local k = smooth(lt / 6)
    local mid = lerp3(C.wes, C.rui, 0.5)
    S.cam = { eye = { mid[1] - 22 - 4 * k, 17, mid[3] - 40 + 6 * k }, at = { mid[1], 14, mid[3] }, fov = 34 - 3 * k }
    local u = ((S.T or lt) / M.SLAM_PERIOD) % 1
    local fl = slamFx(S, lt, { 0, C.ramBed, 8 })
    base(S, lt, fl, wesRui(S))
    S.set = function(R) R:lit(S.sets.mine.static); drawC3Dynamic(R, S, M.ramY(u)) end
    S.shake = fl * 0.12
    S.grade = grade(lt, 6.0)
    sub(S, "press_rui", "rui", 0.4, 5.9)
  end }
  return shots
end

-- ==== C5 COLLAPSE ============================================================================================================
local function stoneDraw(R, S, wave)
  local C, set, Cm = M.C5, S.sets.mine, cam()
  local m = Cm.model({ C.stone[1], 0, C.stone[3] }, { 0, 0, 1 }, { 0, 1, 0 }, 1)
  local pulse = 0.6 + 0.4 * sin((S.T or 0) * 2.2)
  if wave > 0 and set.stoneG then R:lit(set.stoneG, m, 1, 0.5 + 0.5 * wave) end
  if wave < 1 and set.stoneV then
    local sh = R.litSh
    if sh and wave > 0 then pcall(sh.send, sh, "clipY", wave * C.stoneH) end
    R:lit(set.stoneV, m, 1, 0.35 + 0.35 * pulse)
    if sh then pcall(sh.send, sh, "clipY", -1e9) end
  end
  if wave > 0 and wave < 1 and set.ring then
    local y = wave * C.stoneH
    local r = C.stoneR * (1 - 0.8 * wave) + 4
    R:lit(set.ring, Cm.model({ C.stone[1], y, C.stone[3] }, { 0, 0, 1 }, { 0, 1, 0 }, r), 1, 1)
  end
end
local function emitterPos(i)
  local C = M.C5
  local a = (i - 1) / 6 * 2 * pi + pi / 6
  return { cos(a) * C.emitR, 0, C.stone[3] + sin(a) * C.emitR }, a
end
local function emittersDraw(R, S, dead)
  local set, Cm = S.sets.mine, cam()
  if not set.emitter then return end
  for i = 1, 6 do
    local p = emitterPos(i)
    local fwd = { -p[1], 0, M.C5.stone[3] - p[3] }
    local d = dead and dead[i] or 0
    R:lit(set.emitter, Cm.model(p, fwd, { 0, 1, 0 }, 1), 1, 1 - 0.8 * d, d > 0 and { 1 - 0.6 * d, 1 - 0.65 * d, 1 - 0.55 * d } or nil)
  end
end
local function rocksStep(S, dt, n, area, seed)
  -- falling rock (S.mem.rocks): spawn up high, fall, a dust burst + a thud on landing, then lie there
  S.mem.rocks = S.mem.rocks or {}
  local L = S.mem.rocks
  if #L < n and math.random() < (S.low and 0.12 or 0.2) then
    local a, r = math.random() * 2 * pi, math.random() * area.r
    L[#L + 1] = { x = area.x + cos(a) * r, z = area.z + sin(a) * r, y = 200 + math.random() * 40, v = 0, s = 2.5 + math.random() * 5, rot = math.random() * 6, alt = math.random() < 0.5 }
  end
  for _, q in ipairs(L) do
    if not q.down then
      q.v = q.v + 260 * dt
      q.y = q.y - q.v * dt
      q.rot = q.rot + dt * 3
      if q.y <= q.s * 0.6 then
        q.y, q.down = q.s * 0.6, true
        puff(S, { q.x, 2, q.z }, 5, { 0.55, 0.48, 0.42, 0.4 }, q.s * 1.6, 10)
        sparks(S, { q.x, 3, q.z }, 6, { 0.75, 0.62, 0.5, 1 }, 35)
        if not S.mem.thud or (S.T or 0) - S.mem.thud > 0.35 then S.mem.thud = S.T; S.sound(0x3F, 0.7); fx7("debris", "rock", { q.x, 2, q.z }, q.s / 6) end -- cptrail7
      end
    end
  end
end
local function rocksDraw(R, S)
  local set, Cm = S.sets.mine, cam()
  for _, q in ipairs(S.mem.rocks or {}) do
    R:lit(q.alt and set.rock2 or set.rock, Cm.model({ q.x, q.y, q.z }, { sin(q.rot), 0.2, cos(q.rot) }, { 0, 1, 0 }, q.s))
  end
end
local function dustFall(S, area, rate)
  if math.random() < rate then
    emit(S, { pos = { area.x + (math.random() - 0.5) * area.r * 2, 210, area.z + (math.random() - 0.5) * area.r * 2 }, vel = { 0, -60, 0 }, life = 2.4, size = 2.5, grow = 1.5,
      col = { 0.6, 0.54, 0.48, 0.35 }, drag = 0.4 })
  end
end
local function c5Shots(opts)
  local C = M.C5
  local shots = {}
  local function gradeC5(lt, dur, gold, extra)
    local g = { bloom = 1.0, thresh = 0.6, lift = lerp3({ 0.03, 0.0, 0.05 }, { 0.04, 0.02, 0.0 }, gold), gain = lerp3({ 0.98, 0.88, 1.08 }, { 1.08, 0.98, 0.84 }, gold),
      sat = 1.04, vig = 0.6, grain = 0.03, fade = max(1 - ramp(lt, 0, 0.35), ramp(lt, dur - 0.3, dur)) }
    for k, v in pairs(extra or {}) do g[k] = v end
    return g
  end
  local function trio(S, rate)
    local h = S.sets.mine.h
    return { { who = "wes", pos = C.wes, fwd = { 0.15, 0, -1 }, h = h.wes, light = { 0.95, 0.85, 1.05 } },
      { who = "rui", pos = C.rui, fwd = { -0.1, 0, -1 }, h = h.rui, light = { 0.95, 0.85, 1.05 }, phase = 0.3 },
      { who = "mon", pos = C.mon, fwd = { -0.3, 0, -1 }, h = h.mon or 13, light = { 1, 1, 1 }, rate = rate or 1 } }
  end
  shots[1] = { id = "c5.1", name = "TOGETHER", dur = 4.6, run = function(S, lt, dt)
    local k = smooth(lt / 4.6)
    S.cam = { eye = { 62 - 10 * k, 22, 96 - 12 * k }, at = { 0, 22 + 6 * k, 10 }, fov = 42 - 4 * k }
    S.env = envC5(0, 1)
    S.actors = trio(S)
    S.set = function(R) R:lit(S.sets.mine.static); stoneDraw(R, S, 0); emittersDraw(R, S) end
    if opts.light and math.random() < 0.6 then
      local m = C.mon
      emit(S, { pos = { m[1] + (math.random() - 0.5) * 8, 4 + math.random() * 10, m[3] + (math.random() - 0.5) * 8 }, vel = { -4, 8, -14 }, life = 1.2, size = 0.9, col = { 1, 0.85, 0.4, 0.9 }, add = true })
    end
    S.grade = gradeC5(lt, 4.6, 0)
    sub(S, opts.light and "relight_light" or "relight_rui", "rui", 0.4, 4.5)
  end }
  shots[2] = { id = "c5.2", name = "THE GOLD WAVE", dur = 5.2, run = function(S, lt, dt)
    local w = smooth(ramp(lt, 0.5, 4.6))
    S.cam = { eye = { 34 - 6 * lt, 7, 64 }, at = { 0, 26 + w * 52, -40 }, fov = 48 }
    S.env = envC5(w, 1)
    S.actors = {}
    S.set = function(R) R:lit(S.sets.mine.static); stoneDraw(R, S, w); emittersDraw(R, S) end
    if not S.mem.chime and lt > 0.5 then S.mem.chime = true; S.sound(0x3CA, 1.0) end
    local y = w * C.stoneH
    for _ = 1, S.low and 2 or 4 do
      local a = math.random() * 2 * pi
      local r = C.stoneR * (1 - 0.8 * w) + 4
      emit(S, { pos = { cos(a) * r, y, C.stone[3] + sin(a) * r }, vel = { cos(a) * 6, 16 + math.random() * 10, sin(a) * 6 }, life = 1.1, size = 1.0, col = { 1, 0.82, 0.38, 0.95 }, add = true, drag = 0.8 })
    end
    S.grade = gradeC5(lt, 5.2, w, { flash = bump(lt, 4.4, 5.0) * 0.25 })
    sub(S, "relight_wave", nil, 0.6, 5.1)
  end }
  shots[3] = { id = "c5.3", name = "OVERLOAD", dur = 4.2, run = function(S, lt, dt)
    local a = 0.6 + lt * 0.32
    S.cam = { eye = { cos(a) * 178, 46 + 6 * sin(lt), C.stone[3] + sin(a) * 178 }, at = { 0, 26, C.stone[3] }, fov = 50 }
    local dead, pop, fl = {}, nil, 0
    for i = 1, 6 do
      local t0 = 0.3 + (i - 1) * 0.5
      if lt >= t0 then
        dead[i] = min(1, (lt - t0) / 0.3)
        local p = emitterPos(i)
        local head = { p[1], C.emitH, p[3] }
        if not S.mem["pop" .. i] then
          S.mem["pop" .. i] = true
          sparks(S, head, 30, { 0.8, 0.35, 1.0, 1 }, 80); sparks(S, head, 16, { 1.0, 0.9, 0.6, 1 }, 60)
          puff(S, head, 4, { 0.35, 0.25, 0.4, 0.45 }, 6, 16)
          S.sound(i % 2 == 0 and 0x41 or 0x3F, 0.8)
          fx7("spark", "emitter", head, 1); if i % 2 == 1 then fx7("explode", "chain", head, 0.6) end -- cptrail7: the overload cascade
        end
        local since = lt - t0
        if since < 0.35 then pop = { head, { 2.2 * (1 - since / 0.35), 1.0 * (1 - since / 0.35), 3.0 * (1 - since / 0.35) } }; fl = max(fl, 1 - since / 0.35) end
      end
    end
    S.env = envC5(1, 1, pop)
    S.actors = {}
    S.set = function(R) R:lit(S.sets.mine.static); stoneDraw(R, S, 1); emittersDraw(R, S, dead) end
    S.shake = 0.25 + fl * 0.5
    S.grade = gradeC5(lt, 4.2, 1, { flash = fl * 0.3 })
    sub(S, "collapse_1", nil, 0.3, 4.1)
  end }
  shots[4] = { id = "c5.4", name = "THE CAVERN CRACKS", dur = 4.2, run = function(S, lt, dt)
    local k = smooth(lt / 4.2)
    S.cam = { eye = { 20, 150 - 20 * k, 230 - 30 * k }, at = { 0, 40, -40 }, fov = 56 }
    local area = { x = 0, z = -20, r = 220 }
    rocksStep(S, dt, S.low and 9 or 14, area)
    dustFall(S, area, S.low and 0.5 or 0.9)
    local flick = 0.55 + 0.45 * hash(floor((S.T or 0) * 14), 1, 2)
    S.env = envC5(1, flick)
    S.actors = {}
    local tb = ramp(lt, 1.2, 2.2)
    S.set = function(R)
      R:lit(S.sets.mine.static); stoneDraw(R, S, 1); emittersDraw(R, S, { 1, 1, 1, 1, 1, 1 }); rocksDraw(R, S)
      -- a timber cap breaks loose and falls end over end
      R:lit(S.sets.mine.timber, cam().model({ 60, 180 - 175 * tb * tb, 20 }, { sin(tb * 2.4), cos(tb * 2.4), 0.3 }, { 0, 0, 1 }, 1))
    end
    if tb >= 1 and not S.mem.tb then S.mem.tb = true; puff(S, { 60, 3, 20 }, 6, { 0.5, 0.42, 0.36, 0.45 }, 9, 12); S.sound(0x3F, 1.0); fx7("debris", "timber", { 60, 3, 20 }, 1.2); fx7("rumble", "cave", nil, 1) end -- cptrail7
    S.shake = 0.9
    S.grade = gradeC5(lt, 4.2, 1, { sat = 0.92 })
  end }
  shots[5] = { id = "c5.5", name = "CAIRN RUNS", dur = 4.6, run = function(S, lt, dt)
    local h = S.sets.mine.h
    local cc = C.cartC
    local dx, dz = C.rail1[1] - C.rail0[1], C.rail1[2] - C.rail0[2]
    local L = sqrt(dx * dx + dz * dz); dx, dz = dx / L, dz / L
    local start = { cc[1] - 52, 0, cc[2] + 30 }
    local run = ramp(lt, 0, 1.3)
    local jump = ramp(lt, 1.3, 1.8)
    local go = max(0, lt - 1.8)
    local adv = 30 * go * go
    local cartP = { cc[1] + dx * adv, 0, cc[2] + dz * adv }
    local cp, cfwd, clip, yy
    if lt < 1.3 then cp = lerp3(start, { cc[1] - 8, 0, cc[2] + 4 }, run); cfwd = { cc[1] - start[1], 0, cc[2] - start[3] }; clip = "run"; yy = 0
    else cp = lerp3({ cc[1] - 8, 0, cc[2] + 4 }, { cartP[1], 0, cartP[3] }, jump); cfwd = { dx, 0, dz }; clip = lt < 1.8 and "run" or "idle"; yy = 9 * sin(jump * pi) + 7 * jump end
    if lt >= 1.8 then cp = { cartP[1], 0, cartP[3] }; yy = 7 end
    S.cam = { eye = { cc[1] - 90 + adv * 0.3 * dx, 42, cc[2] + 80 + adv * 0.3 * dz }, at = { (cp[1] + cc[1]) / 2, 12, (cp[3] + cc[2]) / 2 }, fov = 44 }
    S.env = envC5(1, 0.65 + 0.35 * hash(floor((S.T or 0) * 12), 3, 4))
    S.actors = { { who = "cairn", pos = { cp[1], yy, cp[3] }, fwd = cfwd, h = h.cairn, clip = S.sets.mine.clips.cairn and S.sets.mine.clips.cairn[clip] or nil, light = { 1, 0.9, 1 } } }
    local area = { x = cc[1] - 40, z = cc[2] + 40, r = 110 }
    rocksStep(S, dt, S.low and 5 or 8, area)
    S.set = function(R)
      R:lit(S.sets.mine.static); rocksDraw(R, S)
      if S.sets.mine.cart then R:lit(S.sets.mine.cart, cam().model(cartP, { dz, 0, -dx }, { 0, 1, 0 }, 1)) end
    end
    if go > 0 and math.random() < 0.7 then sparks(S, { cartP[1], 1.5, cartP[3] }, 2, { 1, 0.75, 0.35, 1 }, 25) end
    if go > 0 and not S.mem.brake then S.mem.brake = true; S.sound(0x41, 0.9); fx7("mach", "cart", cartP, 1) end -- cptrail7
    S.shake = 0.5
    S.grade = gradeC5(lt, 4.6, 1)
    sub(S, "collapse_cairn", nil, 0.6, 4.5)
  end }
  shots[6] = { id = "c5.6", name = "THE OTHER CART", dur = 4.4, run = function(S, lt, dt)
    local h = S.sets.mine.h
    local ce = C.cartE
    local k = ramp(lt, 0.2, 3.0)
    local w0, w1 = { ce[1] - 80, 0, ce[2] + 70 }, { ce[1] - 10, 0, ce[2] + 10 }
    local r0, r1 = { ce[1] - 92, 0, ce[2] + 60 }, { ce[1] - 16, 0, ce[2] + 2 }
    local wp, rp = lerp3(w0, w1, k), lerp3(r0, r1, k)
    local fwd = { w1[1] - w0[1], 0, w1[3] - w0[3] }
    local cl = S.sets.mine.clips
    local running = lt < 3.0
    S.cam = { eye = { wp[1] - 40, 26, wp[3] + 54 }, at = { wp[1] + 10, 13, wp[3] - 10 }, fov = 46 }
    S.env = envC5(1, 0.6 + 0.4 * hash(floor((S.T or 0) * 12), 5, 6))
    S.actors = { { who = "wes", pos = wp, fwd = fwd, h = h.wes, clip = running and cl.wes and cl.wes.run or nil, light = { 1, 0.9, 1 } },
      { who = "rui", pos = rp, fwd = fwd, h = h.rui, clip = running and cl.rui and cl.rui.run or nil, light = { 1, 0.9, 1 } } }
    local area = { x = wp[1] + 20, z = wp[3] - 20, r = 90 }
    rocksStep(S, dt, S.low and 5 or 8, area)
    dustFall(S, area, 0.6)
    S.set = function(R) R:lit(S.sets.mine.static); rocksDraw(R, S) end
    S.shake = 0.6
    S.grade = gradeC5(lt, 4.4, 1, { fade = max(1 - ramp(lt, 0, 0.3), ramp(lt, 3.5, 4.4)) })
    sub(S, "collapse_go", "rui", 0.3, 4.0)
  end }
  return shots
end

-- the shot list for a cinematic id ("c3" | "c5")
function M.list(id, opts)
  opts = opts or {}
  if id == "c3" then return c3Shots() end
  if id == "c5" then return c5Shots(opts) end
  return nil
end
-- total seconds of a list
function M.timeline(list)
  local T = 0
  for _, sh in ipairs(list or {}) do T = T + (sh.dur or 0) end
  return T
end

-- ==== the player =============================================================================================================
-- a field actor -> a cine actor (its own disc field model, its idle / walk / run clips by the table row)
local function liveActor(n)
  local m = n and n.m
  if not (m and m.mesh) then return nil end
  local A = require("src.colosseum.field.FieldActor")
  local row = type(n.crow) == "table" and n.crow or (type(n.row) == "table" and n.row or nil)
  local rec = m.rec or {}
  local mh = (rec.bmax and rec.bmin) and (rec.bmax[2] - rec.bmin[2]) or 17
  local a = { m = m, rec = rec, frame = 0, char = true, name = "live" }
  a.roles = {}
  for _, r in ipairs({ "idle", "walk", "run" }) do local ok, c = pcall(A.roleClip, m, row, r); a.roles[r] = ok and c or nil end
  a.idle = a.roles.idle
  a.clip = a.idle and A.clip(m, a.idle) or nil
  a.k = 17 / max(1, mh)
  a.baseY = rec.bmin and rec.bmin[2] or 0
  a.hh = mh
  return a
end
local function npc(f, id)
  for _, a in ipairs(f and f.npcs or {}) do local pid = (a.plus and a.plus.id) or a.plusId; if pid == id then return a end end
end
local function leadSpecies(f)
  local ok, sp = pcall(function()
    local shop = f.scripts and f.scripts.shop
    local m = shop and shop.st and shop.st.party and shop.st.party[1]
    return m and (m.species or m.sp)
  end)
  return (ok and tonumber(sp)) or M.MON_FALLBACK
end

function M.new(f, id, opts, text)
  opts = opts or {}
  local t0 = love.timer.getTime()
  local CpIntro = require("src.colosseum.plus.intro.CpIntro")
  local Gfx = gfx()
  local list = M.list(id, opts)
  if not list then return nil, "no cinematic " .. tostring(id) end
  local low = opts.low; if low == nil then low = CpIntro.isPhone() end
  local pl = setmetatable({ pf = f, t = 0, T = 0, shotIx = 1, lt = 0, done = false }, CpIntro._P)
  pl.low = low
  pl.scale = low and 0.6 or 1.0
  pl.list = list
  pl.pool = Gfx.pool(low and 500 or 1400)
  pl.pool.field = id == "c3" and { 0.62, 0.5, 0.6 } or { 0.74, 0.56, 0.36 } -- cpfxp3: dust, steam and sparks through fx/FieldFx, in the light of the cave (they were white balls)
  local okS, set = pcall(id == "c3" and buildC3 or buildC5, low)
  if not okS then return nil, "set: " .. tostring(set) end
  set.h, set.clips = {}, {}
  pl.sets = { mine = set }
  pl.actors = {}
  -- the cast: Wes, Rui (the partner), CAIRN (C5) from the room; the POKeMON by species
  local cut = f.scripts and f.scripts.cut
  local pa = f.partner
  if not pa and cut and cut.partner then local okP, r = pcall(cut.partner, cut, true); pa = okP and r or nil end
  local cast = { wes = f.player, rui = pa }
  if id == "c5" then cast.cairn = npc(f, "ht_cairn") end
  for who, n in pairs(cast) do
    local okA, a = pcall(liveActor, n)
    if okA and a then pl.actors[who] = a; set.h[who] = a.hh; set.clips[who] = a.roles end
  end
  local sp = id == "c3" and M.MON_C3 or leadSpecies(f)
  local okM, mon = pcall(CpIntro.loadActor, f, sp, 17)
  if okM and mon then
    mon.char = true
    pl.actors.mon = mon
    local rec = mon.rec or {}
    local mh = (rec.bmax and rec.bmin) and (rec.bmax[2] - rec.bmin[2]) or 12
    set.h.mon = max(8, min(22, mh * 0.6))
  end
  M.stats.actors = {}
  for who in pairs(pl.actors) do M.stats.actors[#M.stats.actors + 1] = who end
  table.sort(M.stats.actors)
  pl.fit, pl.heads = {}, {}
  pl.sound = function(sid, gain) pcall(function() require("src.colosseum.ColosseumAudio").play(sid, f and f.cache, gain) end) end
  pl.S = { mem = {}, pool = pl.pool, low = low, sound = pl.sound, sets = pl.sets, T = 0, fit = pl.fit, heads = pl.heads }
  pl.post = {}
  pl.mineText = text or {}
  pl.mineSet = set
  -- the subtitles in the lower letterbox bar (the quest's own lines; pages split the line's window)
  local oDraw = pl.draw
  pl.draw = function(self, x, y, w, h)
    local r = oDraw(self, x, y, w, h)
    pcall(M.drawSubtitle, self, x, y, w, h)
    return r
  end
  -- the skip (any button, then again within the window) without CpIntro's music fade: the room's own song plays on
  pl.press = function(self)
    if self.out or self.done then return end
    if self.skipAsk then self.out = 0 else self.skipAsk = CpIntro.SKIP_WINDOW or 2.5 end
  end
  pl.mineTotal = M.timeline(list)
  M.stats.buildMs = (love.timer.getTime() - t0) * 1000
  M.stats.built[id] = (M.stats.built[id] or 0) + 1
  return pl
end

local fonts = {}
local function font(px) px = max(10, floor(px + 0.5)); local f = fonts[px]; if not f then f = love.graphics.newFont(px); fonts[px] = f end; return f end
M.NAMES = { rui = "RUI", cairn = "CAIRN" }
function M.drawSubtitle(pl, x, y, w, h)
  local S = pl.S
  local s = S and S.say
  if not s or not s.key then return end
  local lt = pl.lt or 0
  if lt < s.t0 or lt > s.t1 then return end
  local pages = M.pages(pl.mineText[s.key])
  if #pages == 0 then return end
  local span = (s.t1 - s.t0) / #pages
  local ix = min(#pages, floor((lt - s.t0) / span) + 1)
  local line = pages[ix]
  local a = min(1, (lt - (s.t0 + (ix - 1) * span)) / 0.25, ((s.t0 + ix * span) - lt) / 0.25)
  a = clamp01(a)
  local ph = min(h, floor(w / 2.35))
  local barH = (h - ph) / 2
  local g = love.graphics
  local px = max(14, min(barH * 0.34, h * 0.032))
  local fnt = font(px)
  g.setFont(fnt)
  local name = s.who and require("src.colosseum.PlayerName").fix(M.NAMES[s.who]) -- myname2
  local text = name and (name .. ":  " .. line) or line
  local _, wrapped = fnt:getWrap(text, w * 0.86)
  local lh = fnt:getHeight()
  local by = y + h - barH + max(4, (barH - lh * #wrapped) / 2)
  if barH < lh * #wrapped + 8 then by = y + h - lh * #wrapped - 14 end
  for i, ln in ipairs(wrapped) do
    local tw = fnt:getWidth(ln)
    local tx = x + (w - tw) / 2
    g.setColor(0, 0, 0, 0.7 * a); g.print(ln, tx + 2, by + (i - 1) * lh + 2)
    if i == 1 and name then
      local nw = fnt:getWidth(name .. ":")
      g.setColor(1, 0.8, 0.4, a); g.print(name .. ":", tx, by)
      g.setColor(1, 0.97, 0.92, a); g.print(ln:sub(#name + 2), tx + nw, by)
    else
      g.setColor(1, 0.97, 0.92, a); g.print(ln, tx, by + (i - 1) * lh)
    end
  end
  g.setColor(1, 1, 1, 1)
end

function M.release(pl)
  if not pl then return end
  pcall(pl.release, pl)
  local set = pl.mineSet
  if set then for k, v in pairs(set) do if type(v) == "userdata" and v.release then pcall(v.release, v) end end end
  pl.mineSet = nil
  pcall(function() require("src.colosseum.plus.intro.CpiGlb").clear() end)
end

-- ---- the field hook (update / draw / input go to the cinematic while it plays; wrapped once per field) ------------------
local function hookField(f)
  if f._cpmine8 then return end
  f._cpmine8 = true
  local oUpd, oDraw, oKey = f.update, f.draw, f.keypressed
  f.update = function(self, dt, ...)
    local c = self.mineCine8
    if c and not c.finished then
      pcall(function() require("src.colosseum.ColosseumAudio").update() end)
      local ok, done = pcall(c.pl.update, c.pl, dt)
      if not ok then M.stats.err = tostring(done); done = true end
      M.stats.frames = M.stats.frames + 1
      if done then M.finish(self, c, c.pl and c.pl.out and "skipped" or "finished") end
      return
    end
    return oUpd(self, dt, ...)
  end
  f.draw = function(self, ...)
    local c = self.mineCine8
    if c and not c.finished and c.pl then
      local g = love.graphics
      g.clear(0, 0, 0, 1)
      local w, h = g.getDimensions()
      local ok, e = pcall(c.pl.draw, c.pl, 0, 0, w, h)
      if not ok then M.stats.err = tostring(e) end
      return
    end
    return oDraw(self, ...)
  end
  if type(oKey) == "function" then
    f.keypressed = function(self, key, ...)
      local c = self.mineCine8
      if c and not c.finished then if c.pl then pcall(c.pl.press, c.pl, key) end; return end
      return oKey(self, key, ...)
    end
  end
  for _, nm in ipairs({ "gamepadpressed", "mousepressed", "touchpressed" }) do
    local o = f[nm]
    if type(o) == "function" then
      f[nm] = function(self, ...)
        local c = self.mineCine8
        if c and not c.finished then if c.pl then pcall(c.pl.press, c.pl, nm) end; return end
        return o(self, ...)
      end
    end
  end
end

function M.finish(f, c, how)
  if not c or c.finished then return end
  c.finished = true
  c.how = how
  if how == "skipped" then M.stats.skipped = M.stats.skipped + 1 else M.stats.finished = M.stats.finished + 1 end
  M.release(c.pl)
  c.pl = nil
end

function M.start(f, id, opts, text)
  if M.OFF or not f then return nil end
  local pl, err = M.new(f, id, opts, text)
  if not pl then M.stats.err = tostring(err); return nil end
  hookField(f)
  local c = { pl = pl, finished = false, total = pl.mineTotal, id = id }
  f.mineCine8 = c
  M.stats.plays = M.stats.plays + 1
  M.stats.last = id
  return c
end

local function sess() local ok, B = pcall(require, "src.colosseum.plus.PlusBoot"); return ok and B.active or nil end
local function field() local s = sess(); local ok, f = pcall(function() return s.field:field() end); return ok and f or nil end

-- p.mineCine(id, opts): plays the cinematic and waits for it (its end or a skip); false = could not start
function M.script(p, runner, th)
  function p.mineCine(id, opts)
    if M.OFF then return false end
    local f = field()
    if not f then return false end
    local text = {}
    pcall(function() text = require("src.colosseum.PlayerName").fix(runner.content.text.en.i9 or {}) end) -- myname2
    local ok, c = pcall(M.start, f, id, opts, text)
    if not ok or not c then if not ok then M.stats.err = tostring(c) end; return false end
    local cap = math.ceil(((c.total or 30) + 40) * 240)
    for _ = 1, cap do
      if c.finished then break end
      p.wait(0)
    end
    if not c.finished then M.finish(f, c, "capped") end
    return true
  end
end

return M
