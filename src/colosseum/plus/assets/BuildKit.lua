-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ASSET LIBRARY (assets round 2): the BUILDING KIT (COLOSSEUM_PLUS.md 17.9).
--
-- Modular building pieces - walls, corners, roofs, awnings, door frames, windows, stairs, balconies,
-- chimneys / pipes, sign boards, foundations, gate arches and whole building SHELLS - in the look of each
-- of Orre's towns. A kit piece is a catalog entry of a `bk_<style>` theme (assets/catalog) with
--
--   { id = "wall_m", kit = { shape = "wall", w = 48, h = 32 }, tags = { ... }, coll = ... }
--
-- Nothing of the disc is stored: the geometry is ORIGINAL (made here from boxes and slopes, GameCube-era
-- counts), and every surface wears ONE sub-texture of a disc room's own atlas BY REFERENCE, exactly as
-- hm/HmDress dresses the assembled rooms - the theme record's `style.surfaces` name, per surface, the disc
-- room, its material number and the texel rectangle (room name + four numbers are the only data):
--
--   style = { surfaces = { wall = { room = "M1_out", mat = 1, px = { x, y, w, h }, tile = u }, band = ..., trim = ...,
--             roof = ..., floor = ..., door = ..., window = ..., sign = ..., accent = ... },
--             door = { room = "<disc room>", set = n, f0 = deg } }   -- the game's own door panel (hm/HmDoor)
--
-- Surfaces fall back (roof -> trim -> wall, window -> door -> trim ...) so a style needs only wall + trim.
-- The light is BAKED into the vertex colours like the disc rooms' (a top face light, sides a step darker,
-- the foot shaded), so a kit piece drawn unlit in a disc town sits with the town; in an assembled room
-- (hm/HmGround) it is lit by the room's light set like every library piece (assets/PiecesField.light).
--
-- Shapes (local frame: origin = base centre, front = +z = the camera side, y up; units = field units,
-- Wes ~17.5 u): wall, wall_door, wall_window, corner, foundation, roof_flat, roof_gable, roof_shed, awning,
-- door_frame, window, stairs, balcony, chimney, pipe, sign, arch, fence, shell (a whole building body:
-- walls + band + cornice + roof + door frame + windows per floor, one mesh).

local Models = require("src.colosseum.plus.hm.HmModels")
local Dress = require("src.colosseum.plus.hm.HmDress")

local K = {}
K.VERSION = 1
K.stats = { builds = 0, hits = 0, missing = 0, tris = 0 }
K.SURFACES = { "wall", "band", "trim", "roof", "floor", "door", "window", "sign", "accent", "wall2", "wall3", "lit" }
-- a missing surface borrows another
K.FALLBACK = { band = "trim", roof = "trim", floor = "trim", door = "trim", window = "door", sign = "accent", accent = "trim", trim = "wall",
  wall2 = "wall", wall3 = "wall2", lit = "window" } -- round 2b: wall variants (panels), lit window panes
K.SHAPES = { wall = true, wall_door = true, wall_window = true, corner = true, foundation = true, roof_flat = true, roof_gable = true,
  roof_shed = true, awning = true, door_frame = true, window = true, stairs = true, balcony = true, chimney = true, pipe = true,
  sign = true, arch = true, fence = true, shell = true }
K.FLOOR_H = 28        -- one storey
K.DOOR = { w = 14, h = 23 }

-- baked light (vertex colour value per face orientation): the disc's rooms carry a soft top light
K.SHADE = { top = 236, front = 226, side = 204, back = 190, under = 150, foot = 0.78 }

-- ---- surface resolving -----------------------------------------------------------------------------
-- resolve a style's surfaces against the player's cache (HmDress.resolve) -> { [surface] = r }, why
function K.resolveStyle(f, style)
  local S, why = {}, {}
  local src = style and style.surfaces or {}
  for _, k in ipairs(K.SURFACES) do
    if src[k] then
      local r, w = Dress.resolve(f, src[k])
      if r then S[k] = r else why[#why + 1] = k .. ": " .. tostring(w) end
    end
  end
  if not S.lit and S.window then S.lit = S.window end -- round 2b: lit panes keep their own (unlit) part
  return S, (#why > 0) and table.concat(why, "; ") or nil
end

-- the surface actually used for name k (fallback chain)
function K.pick(S, k)
  local seen = 0
  while k and seen < 8 do
    if S[k] then return S[k], k end
    k = K.FALLBACK[k]
    seen = seen + 1
  end
  return S.wall, "wall"
end

-- ---- geometry helpers --------------------------------------------------------------------------------
local function shadeFor(n)
  if n[2] > 0.6 then return K.SHADE.top end
  if n[2] < -0.6 then return K.SHADE.under end
  if n[3] > 0.6 then return K.SHADE.front end
  if n[3] < -0.6 then return K.SHADE.back end
  return K.SHADE.side
end
local function col(v, k) v = math.floor(math.max(0, math.min(255, v * (k or 1)))); return { v, v, v } end

-- the builder: one buffer per surface name; G.face(surface, origin, U, V, lu, lv, n, k?)
local Gb = {}
Gb.__index = Gb
function K.builder(S)
  return setmetatable({ S = S, bufs = {}, tris = 0 }, Gb)
end
function Gb:buf(k)
  local s, real = K.pick(self.S, k)
  if not s then return nil end
  local B = self.bufs[real]
  if not B then B = Models.buf(); self.bufs[real] = B end
  return B, s
end
-- a tiled textured face (HmDress.face): the rectangle shown once per tile, aspect kept
function Gb:face(k, o, U, V, lu, lv, n, shadeK)
  if lu <= 0.01 or lv <= 0.01 then return end
  local B, s = self:buf(k)
  if not B then return end
  local tu = s.tile
  local tv = s.tile / math.max(0.05, s.aspect) -- the rectangle's own texel aspect
  Dress.face(B, o, U, V, lu, lv, tu, tv, s.rect, n, col(shadeFor(n), shadeK))
  self.tris = self.tris + 2 * math.max(1, math.ceil(lu / tu - 1e-6)) * math.max(1, math.ceil(lv / tv - 1e-6))
end
-- an axis box x0..x1, y0..y1, z0..z1: sides in surface k, top in `top` (default k), bottom skipped
function Gb:box(k, x0, y0, z0, x1, y1, z1, top, opts)
  opts = opts or {}
  local foot = (y0 < 0.5) and K.SHADE.foot or 1
  local h = y1 - y0
  if not opts.noFront then self:face(k, { x0, y0, z1 }, { 1, 0, 0 }, { 0, 1, 0 }, x1 - x0, h, { 0, 0, 1 }, foot) end
  if not opts.noBack then self:face(k, { x1, y0, z0 }, { -1, 0, 0 }, { 0, 1, 0 }, x1 - x0, h, { 0, 0, -1 }, foot) end
  if not opts.noSides then
    self:face(k, { x1, y0, z1 }, { 0, 0, -1 }, { 0, 1, 0 }, z1 - z0, h, { 1, 0, 0 }, foot)
    self:face(k, { x0, y0, z0 }, { 0, 0, 1 }, { 0, 1, 0 }, z1 - z0, h, { -1, 0, 0 }, foot)
  end
  if not opts.noTop then self:face(top or k, { x0, y1, z1 }, { 1, 0, 0 }, { 0, 0, -1 }, x1 - x0, z1 - z0, { 0, 1, 0 }) end
end
-- a planar triangle textured by projection on (U, V) in tile units
function Gb:tri(k, a, b, c, U, V, n)
  local B, s = self:buf(k)
  if not B then return end
  local r = s.rect
  local tu, tv = s.tile, s.tile / math.max(0.05, s.aspect)
  local shade = col(shadeFor(n))
  local function uvOf(p)
    local pu = (p[1] * U[1] + p[2] * U[2] + p[3] * U[3]) / tu
    local pv = (p[1] * V[1] + p[2] * V[2] + p[3] * V[3]) / tv
    pu, pv = pu - math.floor(pu), pv - math.floor(pv)
    return r[1] + (r[2] - r[1]) * pu, r[4] - (r[4] - r[3]) * pv
  end
  -- (a triangle may straddle a tile seam: small gables only, the wrap shows at most one seam)
  for _, p in ipairs({ a, b, c }) do
    local v, nn = B.v, B.n
    local u1, v1 = uvOf(p)
    v[nn + 1], v[nn + 2], v[nn + 3] = p[1], p[2], p[3]
    v[nn + 4], v[nn + 5] = u1, v1
    v[nn + 6], v[nn + 7], v[nn + 8], v[nn + 9] = shade[1], shade[2], shade[3], 255
    v[nn + 10], v[nn + 11], v[nn + 12] = n[1], n[2], n[3]
    B.n = nn + 12
  end
  self.tris = self.tris + 1
end
-- a sloped quad from p0 along U (length lu) and up the slope S (length ls), normal n
function Gb:slope(k, p0, U, Sv, lu, ls, n) self:face(k, p0, U, Sv, lu, ls, n) end
-- round 2b: a lit window pane (surface "lit": the window's texture, a warm vertex colour, kept UNLIT under a room's
-- light set by assets/PiecesField - so it glows at dusk / night)
K.LIT = { 255, 214, 150 }
function Gb:litFace(o, w, h)
  local B, s = self:buf("lit")
  if not B then return end
  -- (a fallback to "window" shares that buffer: then it is simply a window)
  Dress.face(B, o, { 1, 0, 0 }, { 0, 1, 0 }, w, h, s.tile, s.tile / math.max(0.05, s.aspect), s.rect, { 0, 0, 1 }, K.LIT)
  self.tris = self.tris + 2
end
-- round 2b: a wall run cut into PANELS (texture variants wall / wall2 / wall3 in a pattern, a pilaster strip between
-- panels): breaks the one-rectangle repeat of long walls. o = start corner, U = unit along, len, y0..y1, n = normal
function Gb:panelRun(o, U, len, y0, y1, n, panel, seed, hole) -- cpdoor1: hole = { from, to (along), top }
  panel = panel or 26
  local cnt = math.max(1, math.floor(len / panel + 0.5))
  local pw = len / cnt
  local pattern = { "wall", "wall2", "wall", "wall3" }
  for i = 0, cnt - 1 do
    local k = pattern[((i + (seed or 0)) % #pattern) + 1]
    local a = { o[1] + U[1] * pw * i, y0, o[3] + U[3] * pw * i }
    local s0, s1 = pw * i, pw * (i + 1)
    local cut = hole and hole[1] < s1 and hole[2] > s0 and hole[3] > y0 -- cpdoor1
    if not cut then self:face(k, a, U, { 0, 1, 0 }, pw, y1 - y0, n, y0 < 0.5 and K.SHADE.foot or 1)
    else -- cpdoor1: the panel left of, right of and over the doorway
      local h0, h1, top = math.max(s0, hole[1]), math.min(s1, hole[2]), math.min(y1, hole[3])
      local function part(u0, u1, v0, v1) self:face(k, { o[1] + U[1] * u0, v0, o[3] + U[3] * u0 }, U, { 0, 1, 0 }, u1 - u0, v1 - v0, n, 1) end
      part(s0, h0, y0, y1); part(h1, s1, y0, y1); part(h0, h1, top, y1)
    end
    local py0 = y0 -- cpdoor1: the strip at a joint over the doorway starts at its lintel
    if hole and i > 0 and s0 > hole[1] - 2.6 and s0 < hole[2] + 2.6 then py0 = math.max(y0, math.min(y1 - 0.1, hole[3] + 2.6)) end
    if i > 0 then
      -- a pilaster strip (trim) proud of the wall at the panel joint
      local cx, cz = a[1] + n[1] * 0.5, a[3] + n[3] * 0.5
      local hx, hz = math.abs(U[1]) * 0.9 + math.abs(n[1]) * 0.5, math.abs(U[3]) * 0.9 + math.abs(n[3]) * 0.5
      self:box("trim", cx - hx, py0, cz - hz, cx + hx, y1, cz + hz, nil, { noTop = true })
    end
  end
end
-- the four sides of a block x0..x1, z0..z1 as panel runs, y0..y1 (front = +z)
function Gb:panelBlock(x0, z0, x1, z1, y0, y1, panel, seed, hole)
  self:panelRun({ x0, y0, z1 }, { 1, 0, 0 }, x1 - x0, y0, y1, { 0, 0, 1 }, panel, seed, hole and { hole[1] - x0, hole[2] - x0, hole[3] }) -- cpdoor1: hole
  self:panelRun({ x1, y0, z0 }, { -1, 0, 0 }, x1 - x0, y0, y1, { 0, 0, -1 }, panel, (seed or 0) + 1)
  self:panelRun({ x1, y0, z1 }, { 0, 0, -1 }, z1 - z0, y0, y1, { 1, 0, 0 }, panel, (seed or 0) + 2)
  self:panelRun({ x0, y0, z0 }, { 0, 0, 1 }, z1 - z0, y0, y1, { -1, 0, 0 }, panel, (seed or 0) + 3)
end

-- ---- shapes ------------------------------------------------------------------------------------------
local SH = {}
K.SH = SH -- modelsplus3: the shape table, exported (plus/modelsplus/MpBuild3 swaps the fence run)
K.SH = SH
local T = 3 -- wall thickness

-- a plain wall slab (front = +z face at z = 0, back at -T), band at the foot
function SH.wall(G, p)
  local w, h = p.w or 48, p.h or K.FLOOR_H
  local bh = p.band or 6
  G:box("band", -w / 2, 0, -T, w / 2, bh, 0, "trim", { noTop = true })
  G:box("wall", -w / 2, bh, -T, w / 2, h, 0, "trim")
  G:box("trim", -w / 2 - 0.6, h, -T - 0.6, w / 2 + 0.6, h + 1.4, 0.6)
end
-- a wall with a doorway frame and a door leaf (surface `door`)
function SH.door_frame(G, p)
  local dw, dh = p.dw or K.DOOR.w, p.dh or K.DOOR.h
  local x = p.at or 0
  local fr = 1.6
  G:box("trim", x - dw / 2 - fr, 0, 0, x - dw / 2, dh + fr, 1.4)
  G:box("trim", x + dw / 2, 0, 0, x + dw / 2 + fr, dh + fr, 1.4)
  G:box("trim", x - dw / 2 - fr, dh, 0, x + dw / 2 + fr, dh + fr + 1, 1.6)
  if p.hole then -- cpdoor1: no picture of a doorway: a dark box behind the hole in the wall (just outside polish/DoorHall's hall, which covers it near by)
    local bx, by, bz = dw / 2 + 4.3, dh + 4.3, p.hole + 0.3
    G:face("door", { x - bx, 0, -bz }, { 1, 0, 0 }, { 0, 1, 0 }, 2 * bx, by, { 0, 0, 1 }, 0.16)
    G:face("door", { x - bx, 0, -0.05 }, { 0, 0, -1 }, { 0, 1, 0 }, bz, by, { 1, 0, 0 }, 0.14)
    G:face("door", { x + bx, 0, -bz }, { 0, 0, 1 }, { 0, 1, 0 }, bz, by, { -1, 0, 0 }, 0.14)
    G:face("door", { x - bx, by, -bz }, { 1, 0, 0 }, { 0, 0, 1 }, 2 * bx, bz, { 0, -1, 0 }, 0.1)
    G:face("door", { x - bx, -0.3, -0.05 }, { 1, 0, 0 }, { 0, 0, -1 }, 2 * bx, bz, { 0, 1, 0 }, 0.16)
  elseif not p.open then G:face("door", { x - dw / 2, 0, 0.35 }, { 1, 0, 0 }, { 0, 1, 0 }, dw, dh, { 0, 0, 1 })
  else G:face("door", { x - dw / 2, 0, 0.12 }, { 1, 0, 0 }, { 0, 1, 0 }, dw, dh, { 0, 0, 1 }, 0.16) end -- a dark doorway (the game's door panel stands in it)
  -- a step
  G:box("floor", x - dw / 2 - fr, 0, 0, x + dw / 2 + fr, 1.2, 4)
end
function SH.wall_door(G, p)
  SH.wall(G, p)
  SH.door_frame(G, { at = p.at or 0, open = p.open })
end
-- a framed window panel (surface `window`) standing proud of a wall at z = 0
function SH.window(G, p)
  local ww, wh, y, x = p.ww or 10, p.wh or 10, p.y or 12, p.at or 0
  local fr = 1.2
  if p.lit then G:litFace({ x - ww / 2, y, 0.3 }, ww, wh) -- round 2b: a lit pane (warm, drawn unlit: glows at night)
  else G:face("window", { x - ww / 2, y, 0.3 }, { 1, 0, 0 }, { 0, 1, 0 }, ww, wh, { 0, 0, 1 }) end
  G:box("trim", x - ww / 2 - fr, y - fr, 0, x + ww / 2 + fr, y, 1.6)          -- sill
  G:box("trim", x - ww / 2 - fr, y + wh, 0, x + ww / 2 + fr, y + wh + fr, 1.0) -- lintel
  G:box("trim", x - ww / 2 - fr, y, 0, x - ww / 2, y + wh, 0.9)
  G:box("trim", x + ww / 2, y, 0, x + ww / 2 + fr, y + wh, 0.9)
end
function SH.wall_window(G, p)
  SH.wall(G, p)
  local n = p.n or 2
  local w = p.w or 48
  for i = 1, n do SH.window(G, { at = -w / 2 + w * (i - 0.5) / n, y = p.y or 11, ww = p.ww, wh = p.wh }) end
end
-- a corner pillar (trim)
function SH.corner(G, p)
  local s, h = (p.s or 6) / 2, p.h or K.FLOOR_H
  G:box("trim", -s, 0, -s, s, h, s)
  G:box("trim", -s - 0.8, h, -s - 0.8, s + 0.8, h + 1.6, s + 0.8)
end
-- a foundation / plinth
function SH.foundation(G, p)
  local w, d, h = p.w or 64, p.d or 48, p.h or 3
  G:box("band", -w / 2, 0, -d / 2, w / 2, h, d / 2, "floor")
end
-- a flat roof with a parapet
function SH.roof_flat(G, p)
  local w, d, y = p.w or 64, p.d or 48, p.y or 0
  local ph = p.parapet or 3
  G:face("roof", { -w / 2, y + 0.2, d / 2 }, { 1, 0, 0 }, { 0, 0, -1 }, w, d, { 0, 1, 0 })
  G:box("trim", -w / 2 - 0.8, y, d / 2 - 1.6, w / 2 + 0.8, y + ph, d / 2 + 0.8)
  G:box("trim", -w / 2 - 0.8, y, -d / 2 - 0.8, w / 2 + 0.8, y + ph, -d / 2 + 1.6)
  G:box("trim", -w / 2 - 0.8, y, -d / 2 + 1.6, -w / 2 + 1.6, y + ph, d / 2 - 1.6)
  G:box("trim", w / 2 - 1.6, y, -d / 2 + 1.6, w / 2 + 0.8, y + ph, d / 2 - 1.6)
end
-- a gable roof: ridge along x; eaves overhang `o`
function SH.roof_gable(G, p)
  local w, d, y, rise = p.w or 64, p.d or 48, p.y or 0, p.rise or 14
  local o = p.over or 3
  local hd = d / 2 + o
  local slopeL = math.sqrt(hd * hd + rise * rise)
  local sz, sy = hd / slopeL, rise / slopeL
  local x0, x1 = -w / 2 - o, w / 2 + o
  -- front slope (faces +z, up)
  G:slope("roof", { x0, y, hd }, { 1, 0, 0 }, { 0, sy, -sz }, x1 - x0, slopeL, { 0, sz, sy })
  -- back slope
  G:slope("roof", { x1, y, -hd }, { -1, 0, 0 }, { 0, sy, sz }, x1 - x0, slopeL, { 0, sz, -sy })
  -- gables (wall surface)
  local gy = y
  G:tri("wall", { w / 2, gy, d / 2 }, { w / 2, gy, -d / 2 }, { w / 2, gy + rise * (d / 2) / hd, 0 }, { 0, 0, -1 }, { 0, 1, 0 }, { 1, 0, 0 })
  G:tri("wall", { -w / 2, gy, -d / 2 }, { -w / 2, gy, d / 2 }, { -w / 2, gy + rise * (d / 2) / hd, 0 }, { 0, 0, 1 }, { 0, 1, 0 }, { -1, 0, 0 })
  -- ridge cap
  G:box("trim", x0, y + rise - 0.4, -1.2, x1, y + rise + 1.4, 1.2)
end
-- a single slope (shed roof): high at the back
function SH.roof_shed(G, p)
  local w, d, y, rise = p.w or 64, p.d or 48, p.y or 0, p.rise or 8
  local o = p.over or 3
  local dd = d + 2 * o
  local L = math.sqrt(dd * dd + rise * rise)
  local sz, sy = dd / L, rise / L
  G:slope("roof", { -w / 2 - o, y, d / 2 + o }, { 1, 0, 0 }, { 0, sy, -sz }, w + 2 * o, L, { 0, sz, sy })
  G:tri("wall", { w / 2, y, d / 2 }, { w / 2, y, -d / 2 }, { w / 2, y + rise * (d / dd), -d / 2 }, { 0, 0, -1 }, { 0, 1, 0 }, { 1, 0, 0 })
  G:tri("wall", { -w / 2, y, -d / 2 }, { -w / 2, y, d / 2 }, { -w / 2, y + rise * (d / dd), -d / 2 }, { 0, 0, 1 }, { 0, 1, 0 }, { -1, 0, 0 })
end
-- an awning: a sloped canopy on two posts (front at +z)
function SH.awning(G, p)
  local w, dpt, y = p.w or 40, p.d or 14, p.y or 20
  local drop = p.drop or 5
  local L = math.sqrt(dpt * dpt + drop * drop)
  G:slope("accent", { -w / 2, y - drop, dpt }, { 1, 0, 0 }, { 0, drop / L, -dpt / L }, w, L, { 0, dpt / L, drop / L })
  G:box("trim", -w / 2, y - drop - 1.6, dpt - 0.6, w / 2, y - drop, dpt + 0.6, nil, { noTop = true })
  if p.posts ~= false then
    G:box("trim", -w / 2 + 0.2, 0, dpt - 1.2, -w / 2 + 1.6, y - drop, dpt + 0.2)
    G:box("trim", w / 2 - 1.6, 0, dpt - 1.2, w / 2 - 0.2, y - drop, dpt + 0.2)
  end
end
-- a flight of stairs going up towards -z
function SH.stairs(G, p)
  local w, n, rise, run = p.w or 20, p.n or 6, p.rise or 3, p.run or 5
  for i = 0, n - 1 do
    local z1 = n * run / 2 - i * run
    G:box("band", -w / 2, 0, z1 - run, w / 2, (i + 1) * rise, z1, "floor", { noBack = i < n - 1 })
  end
  if p.rails ~= false then
    G:box("trim", -w / 2 - 1.2, 0, -n * run / 2, -w / 2, n * rise + 4, n * run / 2)
    G:box("trim", w / 2, 0, -n * run / 2, w / 2 + 1.2, n * rise + 4, n * run / 2)
  end
end
-- a balcony: a slab out from the wall at height y with a rail
function SH.balcony(G, p)
  local w, d, y = p.w or 30, p.d or 10, p.y or K.FLOOR_H
  G:box("trim", -w / 2, y - 1.6, 0, w / 2, y, d, "floor")
  local rh = 6
  G:box("accent", -w / 2, y, d - 1, w / 2, y + rh, d, "trim")
  G:box("accent", -w / 2, y, 0, -w / 2 + 1, y + rh, d - 1, "trim")
  G:box("accent", w / 2 - 1, y, 0, w / 2, y + rh, d - 1, "trim")
  -- brackets
  G:box("trim", -w / 2 + 2, y - 5, 0, -w / 2 + 3.5, y - 1.6, d * 0.6, nil, { noTop = true })
  G:box("trim", w / 2 - 3.5, y - 5, 0, w / 2 - 2, y - 1.6, d * 0.6, nil, { noTop = true })
end
-- a chimney stack
function SH.chimney(G, p)
  local s, h = (p.s or 6) / 2, p.h or 14
  G:box("trim", -s, 0, -s, s, h, s)
  G:box("accent", -s - 0.8, h, -s - 0.8, s + 0.8, h + 1.4, s + 0.8)
end
-- an octagonal pipe (vertical; `len` along y) with collars
function SH.pipe(G, p)
  local r, len = p.r or 2.4, p.len or 30
  local n = 8
  for i = 0, n - 1 do
    local a0, a1 = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
    local c = (a0 + a1) / 2
    local x0, z0, x1, z1 = math.cos(a0) * r, math.sin(a0) * r, math.cos(a1) * r, math.sin(a1) * r
    local seg = 2 * r * math.sin(math.pi / n)
    G:face("accent", { x1, 0, z1 }, { (x0 - x1) / seg, 0, (z0 - z1) / seg }, { 0, 1, 0 }, seg, len, { math.cos(c), 0, math.sin(c) })
  end
  for _, y in ipairs({ 0, len - 2 }) do G:box("trim", -r - 0.6, y, -r - 0.6, r + 0.6, y + 2, r + 0.6) end
end
-- a sign board on two posts (surface `sign` on its face)
function SH.sign(G, p)
  local w, h, y = p.w or 24, p.h or 8, p.y or 14
  G:face("sign", { -w / 2, y, 0.9 }, { 1, 0, 0 }, { 0, 1, 0 }, w, h, { 0, 0, 1 })
  G:box("trim", -w / 2 - 1, y - 1, -0.8, w / 2 + 1, y + h + 1, 0.8, nil, { noFront = true })
  if p.posts ~= false then
    G:box("trim", -w / 2 + 1, 0, -0.8, -w / 2 + 2.6, y, 0.8)
    G:box("trim", w / 2 - 2.6, 0, -0.8, w / 2 - 1, y, 0.8)
  end
end
-- a gate arch: two piers, a lintel, an inscribed band (walk-through between the piers)
function SH.arch(G, p)
  local w, h, s = p.w or 36, p.h or 30, p.s or 8
  G:box("trim", -w / 2 - s, 0, -s / 2, -w / 2, h, s / 2)
  G:box("trim", w / 2, 0, -s / 2, w / 2 + s, h, s / 2)
  G:box("wall", -w / 2 - s, h, -s / 2 - 0.5, w / 2 + s, h + 8, s / 2 + 0.5, "trim")
  G:face("sign", { -w / 2, h + 1.5, s / 2 + 0.6 }, { 1, 0, 0 }, { 0, 1, 0 }, w, 5, { 0, 0, 1 })
  G:box("band", -w / 2 - s - 1, 0, -s / 2 - 1, -w / 2 + 1, 4, s / 2 + 1, "floor")
  G:box("band", w / 2 - 1, 0, -s / 2 - 1, w / 2 + s + 1, 4, s / 2 + 1, "floor")
end
-- a fence / railing run along x
function SH.fence(G, p)
  local w, h = p.w or 40, p.h or 9
  local n = math.max(1, math.floor(w / 10))
  for i = 0, n do local x = -w / 2 + w * i / n; G:box("trim", x - 0.8, 0, -0.8, x + 0.8, h, 0.8) end
  G:box("accent", -w / 2, h - 3, -0.5, w / 2, h - 1, 0.5, "trim")
  G:box("accent", -w / 2, 2.5, -0.5, w / 2, 4, 0.5, "trim")
end
-- a whole building body: w x d, floors x FLOOR_H, roof flat / gable / shed / none, a door on the front,
-- windows per floor on the front (and the sides when wide), a foot band, a cornice per floor
function SH.shell(G, p)
  -- polish2: STILTS (a doorless shed / boathouse / net loft raised on posts over the sand or the water, a plank
  -- deck under it) and a PORCH (a plank deck before the door: posts, side rails, its own little roof)
  if (p.stilts or 0) > 0 and p.door == false and not p._lifted then
    local h, w, d = p.stilts, p.w or 64, p.d or 48
    local q = {}
    for k, v in pairs(p) do q[k] = v end
    q._lifted = true
    local xs = { -w / 2 + 2, 0, w / 2 - 2 }
    if w > 70 then xs = { -w / 2 + 2, -w / 6, w / 6, w / 2 - 2 } end
    for _, x in ipairs(xs) do for _, z in ipairs({ -d / 2 + 2, 0, d / 2 - 2 }) do
      G:box("trim", x - 1.3, -3, z - 1.3, x + 1.3, h, z + 1.3, nil, { noTop = true })
    end end
    for _, z in ipairs({ -d / 2 + 2, d / 2 - 2 }) do G:box("trim", -w / 2 + 1, h * 0.42, z - 0.5, w / 2 - 1, h * 0.42 + 1, z + 0.5) end -- ties
    G:box("floor", -w / 2 - 2, h - 1.4, -d / 2 - 2, w / 2 + 2, h, d / 2 + 6, "floor")
    G:box("accent", -w / 2 - 2, h, d / 2 + 5, w / 2 + 2, h + 4, d / 2 + 6, "trim") -- the deck's front rail
    G:translate(0, h, 0, function() SH.shell(G, q) end)
    return
  end
  if (p.porch or 0) > 0 and p.door ~= false and not p._porched then
    local w, d = p.w or 64, p.d or 48
    local pd, pw = p.porch, math.min((p.w or 64) - 6, p.porchW or 34)
    local fh = p.fh or K.FLOOR_H
    local at = (type(p.door) == "table" and p.door.at) or 0
    G:box("trim", at - pw / 2, 0, d / 2, at + pw / 2, 1.3, d / 2 + pd, "floor")
    for _, sx in ipairs({ -1, 1 }) do
      local x = at + sx * (pw / 2 - 1)
      G:box("trim", x - 0.9, 1.3, d / 2 + pd - 1.8, x + 0.9, fh - 3, d / 2 + pd)               -- a post
      G:box("accent", x - 0.5, 4.6, d / 2 + 0.5, x + 0.5, 5.6, d / 2 + pd - 1.8, "trim")       -- a side rail
    end
    G:translate(at, 0, d / 2, function() SH.awning(G, { w = pw + 4, d = pd + 1, y = fh, drop = 3, posts = false }) end)
    p = setmetatable({ _porched = true, canopy = false }, { __index = p })
  end
  local w, d = p.w or 64, p.d or 48
  local floors = p.floors or 1
  local fh = p.fh or K.FLOOR_H
  local bh = p.band or 6
  local setback = p.setback or 0          -- round 2b: upper floors inset all round (a terrace on each setback)
  local front = p.terrace or 0            -- round 2b: upper floors inset at the front only (a front terrace)
  local over = p.overhang or 0            -- round 2b: upper floors jut out at the front, on brackets
  local panel = p.panel or 26
  local litEvery = p.lit or 2             -- round 2b: every n-th window pane lit (0 = none)
  local winN = 0
  -- the rectangle of floor k (1 = ground)
  local function rectOf(k)
    if k == 1 then return -w / 2, -d / 2, w / 2, d / 2 end
    local s = setback * (k - 1)
    local fz = d / 2 - s - front + over
    return -w / 2 + s, -d / 2 + s, w / 2 - s, fz
  end
  -- foot band of the ground floor
  -- cpdoor1: a door that really opens stands in a real HOLE of the ground floor's front (band, wall and pilaster strips cut)
  local hole
  if type(p.door) == "table" and p.door.open and p.door.hole then
    local at, hw = p.door.at or 0, (p.door.w or K.DOOR.w) / 2
    hole = { at - hw, at + hw, p.door.h or K.DOOR.h }
  end
  G:box("band", -w / 2, 0, -d / 2, w / 2, bh, d / 2, "trim", { noTop = true, noFront = hole ~= nil })
  if hole then
    G:face("band", { -w / 2, 0, d / 2 }, { 1, 0, 0 }, { 0, 1, 0 }, hole[1] + w / 2, bh, { 0, 0, 1 }, K.SHADE.foot)
    G:face("band", { hole[2], 0, d / 2 }, { 1, 0, 0 }, { 0, 1, 0 }, w / 2 - hole[2], bh, { 0, 0, 1 }, K.SHADE.foot)
  end
  for k = 1, floors do
    local x0, z0, x1, z1 = rectOf(k)
    local y0, y1 = (k == 1) and bh or (k - 1) * fh + 1.4, k * fh
    G:panelBlock(x0, z0, x1, z1, y0, y1, panel, k, k == 1 and hole or nil)
    -- the cornice of this floor; a ledge / terrace where the next floor steps in or out
    local nx0, nz0, nx1, nz1
    if k < floors then nx0, nz0, nx1, nz1 = rectOf(k + 1) end
    G:box("trim", x0 - 0.8, k * fh, z0 - 0.8, x1 + 0.8, k * fh + 1.4, z1 + 0.8, k < floors and "floor" or nil, { noTop = (k == floors) and (p.roof ~= "flat" and p.roof ~= "none") })
    if k < floors and nz1 > z1 + 0.5 then
      -- an overhang: brackets under the jutting floor
      for _, bx in ipairs({ x0 + 3, (x0 + x1) / 2, x1 - 3 }) do G:box("trim", bx - 0.8, k * fh - 5, z1, bx + 0.8, k * fh, nz1, nil, { noTop = true }) end
    end
    if k < floors and (nz1 < z1 - 0.5 or nx0 > x0 + 0.5) then
      -- a terrace rail along the front edge of the setback
      G:box("accent", x0, k * fh + 1.4, z1 - 1, x1, k * fh + 5.4, z1, "trim")
    end
    -- corner pilasters
    if p.corners ~= false then
      for _, cx in ipairs({ x0, x1 }) do for _, cz in ipairs({ z0, z1 }) do
        G:box("trim", cx - 1.6, (k == 1) and 0 or y0, cz - 1.6, cx + 1.6, k * fh, cz + 1.6, nil, { noTop = true })
      end end
    end
    -- windows: front per floor (skipping the door's span on the ground floor), sides when deep enough
    local fw = x1 - x0
    local wn = p.windows or math.max(1, math.floor(fw / 26))
    if wn > 0 then
      local doorAt = (type(p.door) == "table" and p.door.at) or 0
      local wy = (k - 1) * fh + (p.wy or 11)
      for i = 1, wn do
        local x = x0 + fw * (i - 0.5) / wn
        if not (k == 1 and p.door ~= false and math.abs(x - doorAt) < (K.DOOR.w / 2 + 8)) then
          winN = winN + 1
          local lit = litEvery > 0 and (winN % litEvery == 0)
          G:translate(0, 0, z1, function() SH.window(G, { at = x, y = wy, ww = p.ww, wh = p.wh, lit = lit }) end)
        end
      end
      if p.sideWindows ~= false and (z1 - z0) >= 40 then
        local sn = math.max(1, math.floor((z1 - z0) / 30))
        for i = 1, sn do
          local z = z0 + (z1 - z0) * (i - 0.5) / sn
          winN = winN + 1
          G:turnY(90, x1, 0, z, function() SH.window(G, { at = 0, y = wy, ww = p.ww, wh = p.wh, lit = litEvery > 0 and winN % (litEvery + 1) == 0 }) end)
          G:turnY(-90, x0, 0, z, function() SH.window(G, { at = 0, y = wy, ww = p.ww, wh = p.wh }) end)
        end
      end
    end
  end
  -- door (front, ground floor)
  local door = p.door
  if door ~= false then
    door = type(door) == "table" and door or {}
    G:translate(0, 0, d / 2, function() SH.door_frame(G, { at = door.at or 0, open = door.open, dw = door.w, dh = door.h, hole = door.open and door.hole or nil }) end)
    -- a little canopy over the door
    if p.canopy ~= false then G:translate(door.at or 0, 0, d / 2, function() SH.awning(G, { w = (door.w or K.DOOR.w) + 8, d = 6, y = math.min(fh - 1, (door.h or K.DOOR.h) + 6), drop = 2, posts = false }) end) end
  end
  -- roof on the top floor's rectangle, with detail
  local x0, z0, x1, z1 = rectOf(floors)
  local tw, td, cz = x1 - x0, z1 - z0, (z0 + z1) / 2
  local cx = (x0 + x1) / 2
  local roof = p.roof or "flat"
  local ry = floors * fh + 1.4
  G:translate(cx, 0, cz, function()
    if roof == "flat" then
      SH.roof_flat(G, { w = tw, d = td, y = ry, parapet = p.parapet or 2.6 })
      -- roof detail: a hatch, vents, an access box
      G:box("trim", -tw * 0.3 - 3, ry, -td * 0.25 - 3, -tw * 0.3 + 3, ry + 2.5, -td * 0.25 + 3, "roof")
      for i = 0, 1 do G:box("accent", tw * 0.18 + i * 6 - 1.5, ry, td * 0.1 - 1.5, tw * 0.18 + i * 6 + 1.5, ry + 4, td * 0.1 + 1.5) end
      if tw >= 50 then G:box("wall2", tw * 0.25 - 7, ry, -td * 0.3 - 5, tw * 0.25 + 7, ry + 9, -td * 0.3 + 5, "roof") end
    elseif roof == "gable" then
      SH.roof_gable(G, { w = tw, d = td, y = ry, rise = p.rise or math.min(18, td * 0.32), over = 3 })
      -- fascia boards along the eaves and a dormer-like vent on the ridge
      local hd = td / 2 + 3
      G:box("trim", -tw / 2 - 3, ry - 1.4, hd - 0.6, tw / 2 + 3, ry, hd + 0.6, nil, { noTop = true })
      G:box("trim", -tw / 2 - 3, ry - 1.4, -hd - 0.6, tw / 2 + 3, ry, -hd + 0.6, nil, { noTop = true })
    elseif roof == "shed" then
      SH.roof_shed(G, { w = tw, d = td, y = ry, rise = p.rise or 8, over = 2 })
      G:box("trim", -tw / 2 - 2, ry - 1.4, td / 2 + 1.4, tw / 2 + 2, ry, td / 2 + 2.6, nil, { noTop = true })
    end
  end)
  if p.chimney then G:translate(cx + (p.chimney[1] or tw * 0.3), ry, cz + (p.chimney[2] or -td * 0.2), function() SH.chimney(G, { h = p.chimneyH or 12 }) end) end
  if p.awning then
    local a = type(p.awning) == "table" and p.awning or {}
    G:translate(a.at or 0, 0, d / 2, function() SH.awning(G, { w = a.w or math.min(w - 8, 36), d = a.d or 12, y = a.y or fh - 2, posts = a.posts }) end)
  end
  if p.sign then
    local sg = type(p.sign) == "table" and p.sign or {}
    G:translate(sg.at or 0, 0, d / 2 + 0.2, function() SH.sign(G, { w = sg.w or math.min(w - 12, 30), h = sg.h or 7, y = sg.y or (fh - 8), posts = false }) end)
  end
  if p.blade then
    -- a hanging blade sign at a front corner, perpendicular to the wall
    local bx = (p.blade == "left") and (-w / 2 + 4) or (w / 2 - 4)
    G:turnY(90, bx, 0, d / 2 + 5, function() SH.sign(G, { w = 9, h = 7, y = fh * 0.55, posts = false }) end)
    G:box("trim", bx - 0.4, fh * 0.55 + 7, d / 2, bx + 0.4, fh * 0.55 + 8, d / 2 + 9)
  end
  -- a WING (an L-shape): a lower block on one side, its own roof, flush with the back
  if type(p.wing) == "table" then
    local wg = p.wing
    local ww, wd = wg.w or w * 0.5, wg.d or d * 0.6
    local sx = (wg.side == "w") and (-w / 2 - ww / 2) or (w / 2 + ww / 2)
    G:translate(sx, 0, -d / 2 + wd / 2 + (wg.z or 0), function()
      SH.shell(G, { w = ww, d = wd, floors = wg.floors or math.max(1, floors - 1), roof = wg.roof or roof, door = false, windows = wg.windows or 1,
        panel = panel, lit = litEvery, corners = true, canopy = false, sideWindows = false })
    end)
  end
end

-- transforms: a sub-shape drawn translated / turned (applied to the vertices it adds)
function Gb:xform(fn, body)
  local marks = {}
  for k, B in pairs(self.bufs) do marks[k] = B.n end
  body()
  for k, B in pairs(self.bufs) do
    local from = marks[k] or 0
    local v = B.v
    for i = from + 1, B.n, 12 do
      local x, y, z = fn(v[i], v[i + 1], v[i + 2])
      v[i], v[i + 1], v[i + 2] = x, y, z
      local nx, ny, nz = fn(v[i + 9], v[i + 10], v[i + 11], true)
      v[i + 9], v[i + 10], v[i + 11] = nx, ny, nz
    end
  end
end
function Gb:translate(tx, ty, tz, body)
  self:xform(function(x, y, z, isN) if isN then return x, y, z end return x + tx, y + ty, z + tz end, body)
end
-- turn by deg about y (FieldActor convention: x' = c x + s z, z' = -s x + c z), then move to (tx, ty, tz)
function Gb:turnY(deg, tx, ty, tz, body)
  local r = math.rad(deg)
  local c, s = math.cos(r), math.sin(r)
  self:xform(function(x, y, z, isN)
    local nx, nz = c * x + s * z, -s * x + c * z
    if isN then return nx, y, nz end
    return nx + tx, y + ty, nz + tz
  end, body)
end

-- ---- build -------------------------------------------------------------------------------------------
-- pure: build a kit def's geometry against resolved surfaces S -> builder (bufs per surface), bounds
function K.build(S, kit)
  local G = K.builder(S)
  local fn = SH[kit.shape]
  if not fn then return nil, "unknown kit shape " .. tostring(kit.shape) end
  fn(G, kit)
  local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
  for _, B in pairs(G.bufs) do
    local v = B.v
    for i = 1, B.n, 12 do
      for a = 1, 3 do
        local q = v[i + a - 1]
        if q < lo[a] then lo[a] = q end
        if q > hi[a] then hi[a] = q end
      end
    end
  end
  if lo[1] == math.huge then lo, hi = { -1, 0, -1 }, { 1, 1, 1 } end
  return G, { bmin = lo, bmax = hi, tris = G.tris }
end

-- the parameters of a placement: the catalog's kit merged with the prop's own `kit` overrides
function K.params(def, e)
  local p = {}
  for k, v in pairs(def.kit or {}) do p[k] = v end
  if e and type(e.kit) == "table" then for k, v in pairs(e.kit) do p[k] = v end end
  return p
end

-- a stable key for a parameter set
function K.key(p)
  local keys = {}
  for k in pairs(p) do keys[#keys + 1] = tostring(k) end
  table.sort(keys)
  local out = {}
  local function ser(v)
    if type(v) == "table" then
      local ks = {}
      for k in pairs(v) do ks[#ks + 1] = tostring(k) end
      table.sort(ks)
      local o = {}
      for _, k in ipairs(ks) do o[#o + 1] = k .. "=" .. ser(v[k] ~= nil and v[k] or v[tonumber(k)]) end
      return "{" .. table.concat(o, ",") .. "}"
    end
    return tostring(v)
  end
  for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. ser(p[k]) end
  return table.concat(out, ";")
end

-- the collision of a kit piece: shells / walls / pillars are boxes of their footprint; awnings, signs
-- (posts only), fences and arches block with their solid parts kept simple (arch: none, the piers by props)
function K.collision(def, info, p, scale)
  if def.coll ~= nil then return nil end -- the catalog's own coll wins (Pieces.collision)
  scale = scale or 1
  local sh = p.shape
  local h = info.bmax[2] - info.bmin[2]
  if sh == "awning" or sh == "sign" or sh == "arch" or sh == "roof_flat" or sh == "roof_gable" or sh == "roof_shed" or sh == "window" or sh == "balcony" then
    return { kind = "none", h = h }
  end
  if sh == "shell" then
    local w, d = p.w or 64, p.d or 48
    local x0, x1 = -w / 2, w / 2
    if type(p.wing) == "table" then -- round 2b: an L-shape: the box covers the wing too
      local ww = p.wing.w or w * 0.5
      if p.wing.side == "w" then x0 = x0 - ww else x1 = x1 + ww end
    end
    return { kind = "box", w = (x1 - x0) / 2 * scale, d = d / 2 * scale, h = h, cx = (x0 + x1) / 2 * scale, cz = 0 }
  end
  if sh == "pipe" then return { kind = "cyl", r = (p.r or 2.4) * scale + 0.5, h = h } end
  -- (info is the placed, scaled bounds)
  return { kind = "box", w = math.max(1, (info.bmax[1] - info.bmin[1]) / 2 * 0.95), d = math.max(1, (info.bmax[3] - info.bmin[3]) / 2 * 0.95), h = h,
    cx = (info.bmax[1] + info.bmin[1]) / 2, cz = (info.bmax[3] + info.bmin[3]) / 2 }
end

-- the field model of a kit piece (Pieces.fieldModel's shape) -> m | nil, why
function K.fieldModel(field, ref, def, theme, scale, e)
  scale = scale or 1
  local p = K.params(def, e)
  local key = ("kit:%s@%g/v%d/%s"):format(ref, scale, K.VERSION, K.key(p))
  field.models = field.models or {}
  local hit = field.models[key]
  if hit and hit.tc == field.texCache then K.stats.hits = K.stats.hits + 1; return hit end
  local style = theme and theme.style
  if not style then return nil, "theme " .. tostring(theme and theme.theme) .. " has no style" end
  local S, why = K.resolveStyle(field, style)
  if not S.wall then K.stats.missing = K.stats.missing + 1; return nil, "style " .. tostring(theme.theme) .. ": " .. tostring(why or "no wall surface") end
  local G, info = K.build(S, p)
  if not G then return nil, info end
  -- scale the vertices (a placement's scale)
  if scale ~= 1 then
    for _, B in pairs(G.bufs) do local v = B.v; for i = 1, B.n, 12 do v[i], v[i + 1], v[i + 2] = v[i] * scale, v[i + 1] * scale, v[i + 2] * scale end end
    for a = 1, 3 do info.bmin[a], info.bmax[a] = info.bmin[a] * scale, info.bmax[a] * scale end
  end
  local parts = {}
  for _, k in ipairs(K.SURFACES) do
    local B = G.bufs[k]
    if B and B.n > 0 then parts[#parts + 1] = { verts = B.v, tex = S[k].tex, surface = k } end
  end
  local okM, mesh = pcall(Dress.mesh, field, parts)
  if not okM or not mesh then return nil, "kit mesh: " .. tostring(mesh) end
  -- round 2b: the lit window panes stay unlit under a room's light set (assets/PiecesField.light)
  for i, pt in ipairs(parts) do if pt.surface == "lit" and mesh.parts and mesh.parts[i] then mesh.parts[i].keepUnlit = true end end
  local Pieces = require("src.colosseum.plus.assets.Pieces")
  local coll = K.collision(def, info, p, scale) or Pieces.collision(def, info, 1)
  local rec = { file = key, name = key, archive = "kit", piece = ref, bmin = info.bmin, bmax = info.bmax }
  local m = { rec = rec, mesh = mesh, clips = {}, speeds = {}, tc = field.texCache, piece = { def = def, info = info, coll = coll, kit = true } }
  field.models[key] = m
  pcall(function() m.lightPanes = require("src.colosseum.plus.lights.LightTable").panesOf(parts) end) -- lights1: the lit panes glow at night (plus/lights)
  K.stats.builds = K.stats.builds + 1
  K.stats.tris = K.stats.tris + info.tris
  return m
end

-- validate a kit record (Catalog.validate) -> list of messages
function K.validate(kit)
  local errs = {}
  if type(kit) ~= "table" then return { "kit: a table" } end
  if not K.SHAPES[kit.shape] then errs[#errs + 1] = "kit.shape: one of the kit shapes (wall, shell, roof_gable, ...)" end
  for _, k in ipairs({ "w", "d", "h", "y", "floors", "rise", "n" }) do
    local v = kit[k]
    if v ~= nil and (type(v) ~= "number" or v ~= v or v < 0 or v > 2000) then errs[#errs + 1] = "kit." .. k .. ": a number 0..2000" end
  end
  if kit.roof ~= nil and kit.roof ~= "flat" and kit.roof ~= "gable" and kit.roof ~= "shed" and kit.roof ~= "none" then errs[#errs + 1] = "kit.roof: flat, gable, shed or none" end
  return errs
end

-- validate a theme's style record -> list of messages
function K.validateStyle(style)
  local errs = {}
  if type(style) ~= "table" or type(style.surfaces) ~= "table" then return { "style.surfaces: a table" } end
  if not style.surfaces.wall then errs[#errs + 1] = "style.surfaces.wall is needed" end
  for k, s in pairs(style.surfaces) do
    local known = false
    for _, n in ipairs(K.SURFACES) do if n == k then known = true end end
    if not known then errs[#errs + 1] = "style.surfaces." .. tostring(k) .. ": unknown surface"
    elseif type(s) ~= "table" or type(s.room) ~= "string" or type(s.mat) ~= "number" then errs[#errs + 1] = "style.surfaces." .. k .. ": { room, mat, px, tile }"
    else
      if s.room:sub(1, 5) == "plus:" then errs[#errs + 1] = "style.surfaces." .. k .. ".room: a disc room" end
      local px = s.px
      if type(px) ~= "table" or #px ~= 4 or (px[3] or 0) <= 0 or (px[4] or 0) <= 0 then errs[#errs + 1] = "style.surfaces." .. k .. ".px: { x, y, w, h } texels" end
      if s.tile ~= nil and (type(s.tile) ~= "number" or s.tile <= 0) then errs[#errs + 1] = "style.surfaces." .. k .. ".tile: > 0" end
    end
  end
  if style.door ~= nil and (type(style.door) ~= "table" or type(style.door.room) ~= "string" or type(style.door.set) ~= "number") then
    errs[#errs + 1] = "style.door: { room, set, f0 }"
  end
  return errs
end

return K
