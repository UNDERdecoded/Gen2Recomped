-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MODELS+ round 3: THE SPAN's deck sections and the core's DISCHARGE GRATES rebuilt (LQ04, plus/lava/LavaLook -
-- COLOSSEUM_PLUS.md 30.2 "lava span sections, discharge grates", R5). LavaLook draws a section as a deck slab, two rail
-- slabs and a square stilt, and a grate as one dark slab under its glowing bars. Here:
--   SECTION  a deck of bar grating between two edge channels, cross treads, a toe board; handrails of round posts on
--            flanges with two tube rails and a kick plate (rust red, LavaLook's rail colour); a round stilt with a flange
--            and two diagonal braces under the deck. Built once per section in its own frame and APPENDED by reference
--            while it stands (dy = 0: no new tables per frame); a dropping section is copied with its offset.
--   GRATE    a sunk channel frame with corner gussets and bolts, two cross beams under the bars, a hazard rim on the
--            camera edge (the glowing bars over it stay LavaLook's: they flash in turn).
-- Hooked by "-- modelsplus3" lines in LavaLook (GROUDON / REGISTEEL's file; owners idle this round). MpKit.OFF /
-- LavaLook.MP3_OFF = the originals.
local K = require("src.colosseum.plus.modelsplus.MpKit")
local M = {}
M.stats = { sectionBuilds = 0, grateBuilds = 0 }
local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local bbox, tube, torus = K.bbox, K.tube, K.torus

local DECK, DECK_D, RAIL, RAIL_D = { 0.3, 0.28, 0.27, 1 }, { 0.17, 0.16, 0.16, 1 }, { 0.42, 0.2, 0.12, 1 }, { 0.3, 0.14, 0.09, 1 }
local STEEL_L = { 0.5, 0.48, 0.46, 1 }

function M.on()
  if K.OFF then return false end
  local LL = package.loaded["src.colosseum.plus.lava.LavaLook"]
  return not (LL and LL.MP3_OFF)
end

-- ---- pure builders ----------------------------------------------------------------------------------------------------------------
-- a section over rect r = { x0, z0, x1, z1 } (dy = 0)
function M.sectionVerts(v, r)
  local n0 = #v
  local x0, z0, x1, z1 = min(r[1], r[3]), min(r[2], r[4]), max(r[1], r[3]), max(r[2], r[4])
  local long = (x1 - x0) < (z1 - z0) and "z" or "x"
  K.begin(-24, { seed = floor(x0 * 3 + z0), grime = 0.14, aoH = 30, aoK = 0.25 })
  -- the deck: edge channels on the long sides, bar grating between, cross treads
  if long == "z" then
    for _, s in ipairs({ { x0 + 0.5, x0 + 2.6 }, { x1 - 2.6, x1 - 0.5 } }) do bbox(v, s[1], -3, z0 + 0.5, s[2], 0.25, z1 - 0.5, DECK_D, 0.35) end
    bbox(v, x0 + 2.6, -2.2, z0 + 0.5, x1 - 2.6, -1.4, z1 - 0.5, DECK_D, 0) -- the dark gap under the bars
    local nb = max(3, floor((x1 - x0 - 5.2) / (K.LOW and 4.4 or 2.4)))
    for i = 0, nb - 1 do
      local xx = x0 + 2.6 + (i + 0.5) * (x1 - x0 - 5.2) / nb
      bbox(v, xx - 0.45, -1.4, z0 + 0.6, xx + 0.45, 0.2, z1 - 0.6, DECK, 0)
    end
    for z = z0 + 3, z1 - 2, K.LOW and 12 or 6 do bbox(v, x0 + 2.6, -0.4, z - 0.5, x1 - 2.6, 0.25, z + 0.5, K.sh(DECK, 1.15), 0) end
  else
    for _, s in ipairs({ { z0 + 0.5, z0 + 2.6 }, { z1 - 2.6, z1 - 0.5 } }) do bbox(v, x0 + 0.5, -3, s[1], x1 - 0.5, 0.25, s[2], DECK_D, 0.35) end
    bbox(v, x0 + 0.5, -2.2, z0 + 2.6, x1 - 0.5, -1.4, z1 - 2.6, DECK_D, 0)
    local nb = max(3, floor((z1 - z0 - 5.2) / (K.LOW and 4.4 or 2.4)))
    for i = 0, nb - 1 do
      local zz = z0 + 2.6 + (i + 0.5) * (z1 - z0 - 5.2) / nb
      bbox(v, x0 + 0.6, -1.4, zz - 0.45, x1 - 0.6, 0.2, zz + 0.45, DECK, 0)
    end
    for x = x0 + 3, x1 - 2, K.LOW and 12 or 6 do bbox(v, x - 0.5, -0.4, z0 + 2.6, x + 0.5, 0.25, z1 - 2.6, K.sh(DECK, 1.15), 0) end
  end
  -- the handrails: posts on flanges every ~10 u, two tube rails, a kick plate
  local function railRun(ax, a0, a1, c)   -- ax "z": a run along z at x = c; "x": along x at z = c
    local n = max(1, floor((a1 - a0) / 13 + 0.5))
    for i = 0, n do
      local a = a0 + 1 + (a1 - a0 - 2) * i / n
      local px, pz = (ax == "z") and c or a, (ax == "z") and a or c
      bbox(v, px - 0.9, 0.25, pz - 0.9, px + 0.9, 0.7, pz + 0.9, RAIL_D, 0)
      tube(v, { { px, 0.7, pz }, { px, 9, pz } }, 0.38, 4, RAIL)
    end
    for _, y in ipairs({ 4.8, 9 }) do
      if ax == "z" then tube(v, { { c, y, a0 + 0.6 }, { c, y, a1 - 0.6 } }, 0.42, 4, RAIL) else tube(v, { { a0 + 0.6, y, c }, { a1 - 0.6, y, c } }, 0.42, 4, RAIL) end
    end
    if ax == "z" then bbox(v, c - 0.2, 0.25, a0 + 0.5, c + 0.2, 1.6, a1 - 0.5, RAIL_D, 0) else bbox(v, a0 + 0.5, 0.25, c - 0.2, a1 - 0.5, 1.6, c + 0.2, RAIL_D, 0) end
  end
  if long == "z" then railRun("z", z0, z1, x0 + 1.25); railRun("z", z0, z1, x1 - 1.25)
  else railRun("x", x0, x1, z0 + 1.25); railRun("x", x0, x1, z1 - 1.25) end
  -- the stilt: a round column with a cap flange, two braces up to the channels
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  tube(v, { { cx, -24, cz }, { cx, -3.2, cz } }, 1.6, 8, DECK_D)
  torus(v, cx, -3.6, cz, 1.9, 0.45, "y", 8, 3, STEEL_L)
  if long == "z" then
    tube(v, { { cx, -14, cz }, { x0 + 1.6, -3, cz - 4 } }, 0.5, 4, DECK_D); tube(v, { { cx, -14, cz }, { x1 - 1.6, -3, cz + 4 } }, 0.5, 4, DECK_D)
  else
    tube(v, { { cx, -14, cz }, { cx - 4, -3, z0 + 1.6 } }, 0.5, 4, DECK_D); tube(v, { { cx, -14, cz }, { cx + 4, -3, z1 - 1.6 } }, 0.5, 4, DECK_D)
  end
  K.note("lava_span", v, n0)
  return v
end
-- a grate's frame under its bars over rect r (the bars from r[1] + 4 every 8 u, y 1.1 .. 1.7)
function M.grateVerts(v, r)
  local n0 = #v
  local x0, z0, x1, z1 = min(r[1], r[3]), min(r[2], r[4]), max(r[1], r[3]), max(r[2], r[4])
  K.begin(0, { seed = floor(x0 + z0 * 3), grime = 0.12, aoH = 2, aoK = 0.25 })
  local F, FD = { 0.24, 0.22, 0.24, 1 }, { 0.1, 0.09, 0.1, 1 }
  bbox(v, x0 + 1.4, -0.2, z0 + 1.4, x1 - 1.4, 0.3, z1 - 1.4, FD, 0) -- the sunk channel's floor
  for _, s in ipairs({ { x0, z0, x1, z0 + 1.6 }, { x0, z1 - 1.6, x1, z1 }, { x0, z0, x0 + 1.6, z1 }, { x1 - 1.6, z0, x1, z1 } }) do
    bbox(v, s[1], 0, s[2], s[3], 1.25, s[4], F, 0.3)
  end
  for _, zz in ipairs({ z0 + (z1 - z0) * 0.33, z0 + (z1 - z0) * 0.67 }) do bbox(v, x0 + 1.4, 0.3, zz - 0.8, x1 - 1.4, 1.05, zz + 0.8, K.sh(F, 0.85), 0.2) end
  for _, q in ipairs({ { x0, z0, 1, 1 }, { x1, z0, -1, 1 }, { x1, z1, -1, -1 }, { x0, z1, 1, -1 } }) do
    bbox(v, min(q[1], q[1] + q[3] * 4), 1.25, min(q[2], q[2] + q[4] * 4), max(q[1], q[1] + q[3] * 4), 1.5, max(q[2], q[2] + q[4] * 4), K.sh(F, 1.2), 0.15)
    K.bolt(v, q[1] + q[3] * 2.2, 1.5, q[2] + q[4] * 2.2, "y", 0.45, STEEL_L)
  end
  K.hazard(v, x0 + 2, 0.05, x1 - 2, 1.2, z1 + 0.02, 2.6)
  K.note("lava_grate", v, n0)
  return v
end

-- ---- LavaLook's hooks -------------------------------------------------------------------------------------------------------------
local secCache = setmetatable({}, { __mode = "k" })
local grCache = setmetatable({}, { __mode = "k" })
local function cached(cache, key, r, fn)
  local low = K.lowGfx()
  local e = cache[key]
  if not e or e.low ~= low or e.r1 ~= r[1] or e.r2 ~= r[2] or e.r3 ~= r[3] or e.r4 ~= r[4] then
    K.LOW = low
    local ok, v = pcall(fn, {}, r)
    K.LOW = false
    if not ok then M.lastError = tostring(v); e = { bad = true, low = low, r1 = r[1], r2 = r[2], r3 = r[3], r4 = r[4] }
    else e = { v = v, low = low, r1 = r[1], r2 = r[2], r3 = r[3], r4 = r[4] } end
    cache[key] = e
  end
  return e
end
-- LavaLook's pass: a STANDING section (dy = 0) and every grate join one static mesh per visible set (drawStatic, after the
-- pass's own verts); a DROPPING section is copied into the pass's verts with its offset. false = draw the original.
M.frame = { list = {}, keys = {} }
local function mark(kind, c, e)
  local F = M.frame
  if #F.list > 600 then F.list, F.keys = {}, {} end -- (a pass that never reached drawStatic)
  F.list[#F.list + 1] = e
  F.keys[#F.keys + 1] = kind .. tostring(c)
end
function M.span(v, c, r, dy)
  if not M.on() then return false end
  local e = cached(secCache, c, r, M.sectionVerts)
  if e.bad then return false end
  if not e.n then M.stats.sectionBuilds = M.stats.sectionBuilds + 1; e.n = true end
  if dy == 0 then mark("s", c, e); return true end
  local src, n, seen = e.v, #v, {}
  for i = 1, #src do
    local q = src[i]
    local w = seen[q]
    if not w then w = { q[1], q[2] + dy, q[3], q[4], q[5], q[6], q[7], q[8], q[9] }; seen[q] = w end
    v[n + i] = w
  end
  return true
end
function M.grate(v, c, r)
  if not M.on() then return false end
  local e = cached(grCache, c, r, M.grateVerts)
  if e.bad then return false end
  if not e.n then M.stats.grateBuilds = M.stats.grateBuilds + 1; e.n = true end
  mark("g", c, e)
  return true
end
-- one static mesh per section / grate (built once; a dropped section is simply not drawn from here - no rebuilds while the
-- chase drops them one by one)
M.stats.meshBuilds = 0
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
function M.drawStatic(ss, sendVP, vp, amb)
  local F = M.frame
  M.frame = { list = {}, keys = {} }
  if #F.list == 0 then return false end
  local g = love.graphics
  g.setShader(ss); sendVP(ss, vp); ss:send("amb", amb)
  g.setDepthMode("lequal", true); g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  local n = 0
  for _, e in ipairs(F.list) do
    if e.mesh == nil then
      local ok, m = pcall(love.graphics.newMesh, FMT, e.v, "triangles", "static")
      e.mesh = ok and m or false
      M.stats.meshBuilds = M.stats.meshBuilds + 1
    end
    if e.mesh then g.draw(e.mesh); n = n + #e.v end
  end
  M.stats.staticTris = floor(n / 3)
  return true
end
return M
