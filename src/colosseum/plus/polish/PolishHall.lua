-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 3: the GYM HALLS' architecture (COLOSSEUM_PLUS.md 17.19).
--
-- Round 14's gym halls play well but read as boxes next to the disc's rooms (the Pyrite colosseum hall, the Under's
-- platforms, Realgam's domes): flat straight walls, wall tops that end in black, a black void below the open south
-- side, a leader standing in front of a bare wall. A hall's `ground.polish.hall` record adds, at build time, to the
-- same dressed mesh (hm/HmGround.dressParts, one "-- polish3" line; the field's light set lights it):
--
--   hall = {
--     surfaces = { name = <dress record> }?,   -- extra pictures; names also look in ground.dress / terrain.surfaces
--     pilasters = { every, w, d, s, sides = "nwe"?, base = { h, d, s? }?, cap = { h, d, s? }?, skip = { box }?,
--                   from = y?, to = y?, inner = bool? },   -- engaged piers along the walls (visual, no collision)
--     cornice  = { h, d, s, y?, sides? },      -- a moulding band along the wall tops
--     skirting = { h, d, s, sides? },          -- a plinth band along the wall feet
--     ledges   = { { y, h, d, s, sides? } }?,  -- more horizontal bands (string courses, pipe runs, catwalk edges)
--     boxes    = { { x0, y0, z0, x1, y1, z1, s, tint? } }?,   -- any textured box (risers, frames, crates in the dark)
--     posts    = { { x, z, y?, w, h, s, base = s2?, cap = s3? } }?,   -- free-standing piers / columns
--     beams    = { { x0, z0, x1, z1, y, w, h, s } }?,          -- horizontal beams / girders (axis from the longer span)
--     backdrop = { x, z, y, w, h, d?, s, frame?, tint? }?,     -- the leader's backdrop: a framed panel on the north
--                                                              -- wall with columns, a lintel and a step
--     rim      = { w, s?, tint? }?,            -- the wall tops carried outward (roofs / the quarry's lip): no void past them
--     apron    = { depth, s?, tint?, hold? }?, -- the floor beyond the open south side, fading into the room's dark
--                                              -- (polish4: `hold` = the share of the depth it keeps its full tone first)
--     floor    = {                             -- polish4: FLOOR VARIETY AND RELIEF (visual only, low enough to walk over)
--       inlays     = { { x0, z0, x1, z1, s, y?, tint?, tile?, frame = { w, h, s, tint? }? } }?,  -- flush picture panels
--                                              -- (tiles, plates, mosaics) in a raised frame
--       grates     = { { x0, z0, x1, z1, s, y?, axis = "x" | "z"?, every?, bar?, h?, well = { r, g, b }?, frame? } }?,
--                                              -- a dark well under raised bars in a frame (drains, vents, pit covers)
--       medallions = { { x, z, r, s, y?, tint?, ring = { w, h, s, tint? }? } }?,  -- round inlays with a raised ring
--                                              -- (polish7: `disc = false` = the ring alone; ring.inner = its inner face
--                                              -- too, ring.y0 = its foot: a BASIN's curb with the water sunk inside)
--       nosing     = { s, h?, d?, tint?, skip = { box }? }?,  -- a moulded lip along every level's exposed edge (tiers,
--                                              -- daises): the edge reads as a step with depth, not a cut
--       ao         = { w?, a?, walls?, levels? }?, -- contact shade: dark falloff strips at the wall feet and at the foot
--                                              -- of every level's faces (the floor meets the walls / risers in shadow)
--     }?
--   }
-- `s` names a surface; every picture is a disc atlas sub-rectangle BY REFERENCE (hm/HmDress.resolve) - nothing from
-- the disc is stored. All geometry is original and visual only (the collision is the room's own). Pure helpers
-- (`spots`, `bands`) are exported for the tests.

local M = {}
M.stats = { builds = 0, boxes = 0, tris = 0, ms = 0, missing = 0 }
local floor, min, max, abs, ceil = math.floor, math.min, math.max, math.abs, math.ceil
local EPS = 0.01

local function lerp(a, b, t) return a + (b - a) * t end

-- one tiled face from origin o along unit U (lu) and V (lv), each tile showing the rectangle once; col = { r, g, b, a }
-- or fn(a, b) -> { r, g, b, a } (per vertex: the fades)
local function face(B, S, o, U, V, lu, lv, n, col, tu, tv)
  if lu <= EPS or lv <= EPS then return 0 end
  tu = tu or S.tile
  tv = tv or (S.tile / max(0.05, S.aspect or 1))
  local nu, nv = max(1, ceil(lu / tu - 1e-6)), max(1, ceil(lv / tv - 1e-6))
  local r = S.rect
  local tris = 0
  local fn = type(col) == "function" and col or nil
  for i = 0, nu - 1 do
    local a0, a1 = i * tu, min(lu, (i + 1) * tu)
    local fu = (a1 - a0) / tu
    for j = 0, nv - 1 do
      local b0, b1 = j * tv, min(lv, (j + 1) * tv)
      local fv = (b1 - b0) / tv
      local u0, u1 = r[1], r[1] + (r[2] - r[1]) * fu
      local vb, vt = r[4], r[4] - (r[4] - r[3]) * fv
      local corners = { { a0, b0, u0, vb }, { a1, b0, u1, vb }, { a1, b1, u1, vt }, { a0, b1, u0, vt } }
      for _, k in ipairs({ 1, 2, 3, 1, 3, 4 }) do
        local q = corners[k]
        local c = fn and fn(q[1], q[2]) or col
        local v, m = B.v, B.n
        v[m + 1], v[m + 2], v[m + 3] = o[1] + U[1] * q[1] + V[1] * q[2], o[2] + U[2] * q[1] + V[2] * q[2], o[3] + U[3] * q[1] + V[3] * q[2]
        v[m + 4], v[m + 5] = q[3], q[4]
        v[m + 6], v[m + 7], v[m + 8], v[m + 9] = c[1], c[2], c[3], c[4] or 255
        v[m + 10], v[m + 11], v[m + 12] = n[1], n[2], n[3]
        B.n = m + 12
      end
      tris = tris + 2
    end
  end
  return tris
end
M.face = face

local function shade(c, k) return { min(255, c[1] * k), min(255, c[2] * k), min(255, c[3] * k), c[4] or 255 } end

-- a textured box (top + four sides; the bottom is never seen): the sides take the disc's baked light (south brightest,
-- north darkest), the top the full tint
function M.box(B, S, x0, y0, z0, x1, y1, z1, tint, opts)
  if x1 < x0 then x0, x1 = x1, x0 end
  if y1 < y0 then y0, y1 = y1, y0 end
  if z1 < z0 then z0, z1 = z1, z0 end
  local c = tint or { 232, 232, 232 }
  local w, h, d = x1 - x0, y1 - y0, z1 - z0
  local t = 0
  opts = opts or {}
  local tu = opts.tile
  if not opts.noTop then t = t + face(B, S, { x0, y1, z0 }, { 1, 0, 0 }, { 0, 0, 1 }, w, d, { 0, 1, 0 }, c, tu, tu and tu / max(0.05, S.aspect or 1)) end
  -- sides: the picture runs along the long direction, up the height
  t = t + face(B, S, { x0, y0, z1 }, { 1, 0, 0 }, { 0, 1, 0 }, w, h, { 0, 0, 1 }, shade(c, 1.0), tu)       -- south (+z)
  t = t + face(B, S, { x1, y0, z0 }, { -1, 0, 0 }, { 0, 1, 0 }, w, h, { 0, 0, -1 }, shade(c, 0.7), tu)     -- north
  t = t + face(B, S, { x0, y0, z0 }, { 0, 0, 1 }, { 0, 1, 0 }, d, h, { -1, 0, 0 }, shade(c, 0.82), tu)     -- west
  t = t + face(B, S, { x1, y0, z1 }, { 0, 0, -1 }, { 0, 1, 0 }, d, h, { 1, 0, 0 }, shade(c, 0.9), tu)      -- east
  M.stats.boxes = M.stats.boxes + 1
  return t
end

-- ---- pure helpers (tests) -------------------------------------------------------------------------------------------
-- the perimeter's inner faces to dress: { axis, c, a0, a1, h, out, side = "n" | "w" | "e" } (south: never - it is the
-- camera side), with `skip` boxes cut out
function M.bands(def, sides, skip)
  local G = require("src.colosseum.plus.hm.HmGround")
  local h = def.wallH or G.WALL_H[def.kind or "hall"] or 34
  sides = sides or "nwe"
  local out = {}
  local x0, z0, x1, z1 = def.x0, def.z0, def.x1, def.z1
  if sides:find("n", 1, true) then out[#out + 1] = { axis = "z", c = z0, a0 = x0, a1 = x1, h = h, out = 1, side = "n" } end
  if sides:find("w", 1, true) then out[#out + 1] = { axis = "x", c = x0, a0 = z0, a1 = z1, h = h, out = 1, side = "w" } end
  if sides:find("e", 1, true) then out[#out + 1] = { axis = "x", c = x1, a0 = z0, a1 = z1, h = h, out = -1, side = "e" } end
  if skip and #skip > 0 then
    local TT = require("src.colosseum.plus.town.TownTerrain")
    local cut = {}
    for _, sg in ipairs(out) do
      local list = {}
      for _, s in ipairs(skip) do
        if sg.axis == "z" and sg.c >= s[2] - EPS and sg.c <= s[4] + EPS then list[#list + 1] = { s[1], s[3] } end
        if sg.axis == "x" and sg.c >= s[1] - EPS and sg.c <= s[3] + EPS then list[#list + 1] = { s[2], s[4] } end
      end
      for _, piece in ipairs(TT.subtract(sg.a0, sg.a1, list, 6)) do
        local n = {}
        for k, v in pairs(sg) do n[k] = v end
        n.a0, n.a1 = piece[1], piece[2]
        cut[#cut + 1] = n
      end
    end
    out = cut
  end
  return out
end

-- pier positions along a band: every `every` u, centred in the band, none closer than w to an end
function M.spots(a0, a1, every, w)
  local L = a1 - a0
  local list = {}
  if L < w * 2 then return list end
  local n = max(1, floor(L / every + 0.5))
  local step = L / n
  for i = 0, n do
    local a = a0 + i * step
    if a - w / 2 >= a0 - EPS and a + w / 2 <= a1 + EPS then list[#list + 1] = a end
  end
  return list
end

-- the box of a band's strip: along [a, b], out from the face by d, from y0 to y1
local function bandBox(sg, a, b, d, y0, y1)
  if sg.axis == "z" then
    local zA, zB = sg.c, sg.c + sg.out * d
    return min(a, b), y0, min(zA, zB), max(a, b), y1, max(zA, zB)
  end
  local xA, xB = sg.c, sg.c + sg.out * d
  return min(xA, xB), y0, min(a, b), max(xA, xB), y1, max(a, b)
end
M.bandBox = bandBox

-- ---- polish4: floor helpers (pure) -------------------------------------------------------------------------------
-- the ground height of a hall at (x, z): its levels / plates (the highest holding the point), 0 elsewhere
function M.groundAt(def, x, z)
  local h = 0
  for _, list in ipairs({ def.levels or {}, def.plates or {} }) do
    for _, l in ipairs(list) do
      if x >= min(l[1], l[3]) and x <= max(l[1], l[3]) and z >= min(l[2], l[4]) and z <= max(l[2], l[4]) and (l[5] or 0) > h then h = l[5] or 0 end
    end
  end
  return h
end
-- the exposed edges of a hall's levels: { axis, c, a0, a1, y, out, low } - each side of each level, cut where it runs
-- along the room's perimeter or where the ground beyond is as high (a neighbour tier); sampled every `step` u
function M.levelEdges(def, step)
  step = step or 6
  local out = {}
  for _, l in ipairs(def.levels or {}) do
    local x0, z0, x1, z1, y = min(l[1], l[3]), min(l[2], l[4]), max(l[1], l[3]), max(l[2], l[4]), l[5] or 0
    local sides = {
      { axis = "z", c = z1, a0 = x0, a1 = x1, out = 1 }, { axis = "z", c = z0, a0 = x0, a1 = x1, out = -1 },
      { axis = "x", c = x0, a0 = z0, a1 = z1, out = -1 }, { axis = "x", c = x1, a0 = z0, a1 = z1, out = 1 },
    }
    for _, sd in ipairs(sides) do
      local onPerim = (sd.axis == "z" and (abs(sd.c - def.z0) < EPS or abs(sd.c - def.z1) < EPS)) or (sd.axis == "x" and (abs(sd.c - def.x0) < EPS or abs(sd.c - def.x1) < EPS))
      if not onPerim then
        local run
        local a = sd.a0
        while a < sd.a1 - EPS do
          local b = min(sd.a1, a + step)
          local m = (a + b) / 2
          local px, pz
          if sd.axis == "z" then px, pz = m, sd.c + sd.out * 1.5 else px, pz = sd.c + sd.out * 1.5, m end
          local low = M.groundAt(def, px, pz)
          local onRamp = false
          for _, r in ipairs(def.ramps or {}) do
            if px >= min(r[1], r[3]) - 1 and px <= max(r[1], r[3]) + 1 and pz >= min(r[2], r[4]) - 1 and pz <= max(r[2], r[4]) + 1 then onRamp = true end
          end
          if low < y - 0.5 and not onRamp then
            if run and abs(run.low - low) < 0.5 then run.a1 = b
            else run = { axis = sd.axis, c = sd.c, a0 = a, a1 = b, y = y, out = sd.out, low = low }; out[#out + 1] = run end
          else run = nil end
          a = b
        end
      end
    end
  end
  return out
end

-- ---- build --------------------------------------------------------------------------------------------------------
function M.extend(f, def, parts)
  local P = def and def.polish and def.polish.hall
  if type(P) ~= "table" or type(parts) ~= "table" then return parts end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local D = require("src.colosseum.plus.hm.HmDress")
  local Models = require("src.colosseum.plus.hm.HmModels")
  local recs = {}
  for k, v in pairs(def.dress or {}) do recs[k] = v end
  for k, v in pairs((def.terrain and def.terrain.surfaces) or {}) do recs[k] = v end
  for k, v in pairs(P.surfaces or {}) do recs[k] = v end
  local S, BUF, ORDER = {}, {}, {}
  local function buf(name, translucent)
    name = name or "wall"
    local key = name .. (translucent and "#t" or "")
    if BUF[key] then return BUF[key], S[name] end
    if S[name] == nil then
      local r = recs[name] and D.resolve(f, recs[name])
      S[name] = r or false
      if not r then M.stats.missing = M.stats.missing + 1 end
    end
    if not S[name] then return nil end
    BUF[key] = Models.buf()
    ORDER[#ORDER + 1] = { key = key, name = name, translucent = translucent }
    return BUF[key], S[name]
  end
  local tris = 0
  local nBox = 0
  local function box(s, x0, y0, z0, x1, y1, z1, tint, o)
    local B, Sf = buf(s)
    nBox = nBox + 1
    do local g = require("src.colosseum.plus.zfight.ZGeom").grow(nBox); x0, y0, z0, x1, y1, z1 = min(x0, x1) - g, min(y0, y1) - g, min(z0, z1) - g, max(x0, x1) + g, max(y0, y1) + g, max(z0, z1) + g end -- zfight1: boxes sharing a face (bands at a corner, a base on the skirting) stand a step apart (plus/zfight/ZGeom)
    if B then tris = tris + M.box(B, Sf, x0, y0, z0, x1, y1, z1, tint, o) end
  end
  local G = require("src.colosseum.plus.hm.HmGround")
  local H = def.wallH or G.WALL_H[def.kind or "hall"] or 34
  -- bands along the walls
  local function alongBands(spec, fn)
    for _, sg in ipairs(M.bands(def, spec.sides, spec.skip)) do fn(sg) end
  end
  if P.skirting then
    local k = P.skirting
    alongBands(k, function(sg) box(k.s or "band", bandBox(sg, sg.a0, sg.a1, k.d or 2, 0, k.h or 6)) end)
  end
  for _, k in ipairs(P.ledges or {}) do
    alongBands(k, function(sg) box(k.s or "trim", bandBox(sg, sg.a0, sg.a1, k.d or 2, k.y, k.y + (k.h or 4))) end)
  end
  if P.cornice then
    local k = P.cornice
    local y = k.y or H
    alongBands(k, function(sg) box(k.s or "trim", bandBox(sg, sg.a0, sg.a1, k.d or 4, y - (k.h or 6), y)) end)
  end
  if P.pilasters then
    local k = P.pilasters
    local w, d = k.w or 10, k.d or 4
    alongBands(k, function(sg)
      local y0, y1 = k.from or 0, min(k.to or sg.h, sg.h)
      for _, a in ipairs(M.spots(sg.a0, sg.a1, k.every or 60, w)) do
        box(k.s or "trim", bandBox(sg, a - w / 2, a + w / 2, d, y0, y1))
        if k.base then box(k.base.s or k.s or "trim", bandBox(sg, a - w / 2 - 1.5, a + w / 2 + 1.5, d + (k.base.d or 2), y0, y0 + (k.base.h or 8))) end
        if k.cap then box(k.cap.s or k.s or "trim", bandBox(sg, a - w / 2 - 1.5, a + w / 2 + 1.5, d + (k.cap.d or 2), y1 - (k.cap.h or 6), y1)) end
      end
    end)
  end
  for _, b in ipairs(P.boxes or {}) do box(b[7] or b.s or "trim", b[1], b[2], b[3], b[4], b[5], b[6], b.tint) end
  for _, p in ipairs(P.posts or {}) do
    local y, w, h = p.y or 0, p.w or 10, p.h or 40
    local hw = w / 2
    if p.base then box(p.base, p.x - hw - 2, y, p.z - hw - 2, p.x + hw + 2, y + 6, p.z + hw + 2, p.tint) end
    box(p.s or "trim", p.x - hw, y, p.z - hw, p.x + hw, y + h, p.z + hw, p.tint)
    if p.cap then box(p.cap, p.x - hw - 2, y + h - 5, p.z - hw - 2, p.x + hw + 2, y + h, p.z + hw + 2, p.tint) end
  end
  for _, b in ipairs(P.beams or {}) do
    local x0, z0, x1, z1, y, w, h = b[1], b[2], b[3], b[4], b[5], b[6] or 6, b[7] or 6
    if abs(x1 - x0) >= abs(z1 - z0) then box(b.s or b[8] or "trim", min(x0, x1), y - h, (z0 + z1) / 2 - w / 2, max(x0, x1), y, (z0 + z1) / 2 + w / 2, b.tint)
    else box(b.s or b[8] or "trim", (x0 + x1) / 2 - w / 2, y - h, min(z0, z1), (x0 + x1) / 2 + w / 2, y, max(z0, z1), b.tint) end
  end
  -- the leader's backdrop
  if P.backdrop then
    local k = P.backdrop
    local x, z, y, w, h, d = k.x or 0, k.z or def.z0, k.y or 0, k.w or 80, k.h or 50, k.d or 2.5
    local fr = k.frame or "trim"
    box(k.s or "plate", x - w / 2, y, z, x + w / 2, y + h, z + d, k.tint)
    box(fr, x - w / 2 - 5, y + h, z, x + w / 2 + 5, y + h + 5, z + d + 3, k.frameTint)                 -- lintel
    box(fr, x - w / 2 - 8, y + h + 5, z, x + w / 2 + 8, y + h + 7, z + d + 4.5, k.frameTint)           -- its cornice
    for _, s in ipairs({ -1, 1 }) do
      local cx = x + s * (w / 2 + 2.5)
      box(fr, cx - 3.5, y, z, cx + 3.5, y + h, z + d + 4, k.frameTint)                                  -- the side columns
      box(fr, cx - 5, y, z, cx + 5, y + 4, z + d + 6, k.frameTint)                                      -- their bases
    end
    box(fr, x - w / 2, y, z + d, x + w / 2, y + 1.6, z + d + 5, k.frameTint)                            -- the step
  end
  -- the rim: the wall tops carried outward, fading into the room's dark (no void past them)
  local clear = def.clear or { 0.02, 0.02, 0.02 }
  local cl = { clear[1] * 255, clear[2] * 255, clear[3] * 255 }
  if P.rim then
    local k = P.rim
    local B, Sf = buf(k.s or "trim", true)
    if B then
      local W = k.w or 90
      local yv = (k.y or H) + 0.2
      local base = k.tint or { 200, 196, 190 }
      local function fade(dist) local t = min(1, max(0, dist / W)); return { lerp(base[1], cl[1], t), lerp(base[2], cl[2], t), lerp(base[3], cl[3], t), 255 * (1 - t * t) } end
      if k.solid then fade = function(dist) local t = min(1, max(0, dist / W)) * 0.3; return { base[1] * (1 - t), base[2] * (1 - t), base[3] * (1 - t), 255 } end end -- polish9: real land to the frame edge (no fade into the clear colour: zoomed out it read as a pale void)
      local x0, z0, x1, z1 = def.x0, def.z0, def.x1, def.z1
      -- north band (x0-W .. x1+W, z0-W .. z0), west / east bands (z0 .. z1)
      tris = tris + face(B, Sf, { x0 - W, yv, z0 - W }, { 1, 0, 0 }, { 0, 0, 1 }, x1 - x0 + 2 * W, W, { 0, 1, 0 }, function(a, b)
        local px, pz = x0 - W + a, z0 - W + b
        local dx = max(0, x0 - px, px - x1)
        return fade(max(dx, z0 - pz))
      end)
      tris = tris + face(B, Sf, { x0 - W, yv, z0 }, { 1, 0, 0 }, { 0, 0, 1 }, W, z1 - z0, { 0, 1, 0 }, function(a) return fade(W - a) end)
      tris = tris + face(B, Sf, { x1, yv, z0 }, { 1, 0, 0 }, { 0, 0, 1 }, W, z1 - z0, { 0, 1, 0 }, function(a) return fade(a) end)
      -- the outer walls' south end faces (the side walls carried out, seen past the open south side)
      local Bw, Sw = buf(k.face or "wall", true)
      if Bw then
        local yb = k.solid and P.apron and min(0, P.apron.y or 0) or 0 -- polish9: down to the land below (no gap under the cliff end)
        local function endFace(xa, xb, far)
          return face(Bw, Sw, { xa, yb, z1 }, { 1, 0, 0 }, { 0, 1, 0 }, xb - xa, yv - yb, { 0, 0, 1 }, function(a)
            local dist = far and (xb - xa - a) or a
            local c = fade(dist)
            return { c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, c[4] }
          end)
        end
        tris = tris + endFace(x0 - W, x0 - (def.perim or G.PERIM), false) -- (fades west: dist from x0 grows to the left)
        tris = tris + endFace(x1 + (def.perim or G.PERIM), x1 + W, true)
      end
    end
  end
  -- the apron: the floor beyond the open south side, fading into the dark
  if P.apron then
    local k = P.apron
    local B, Sf = buf(k.s or "floor", true)
    if B then
      local Dp = k.depth or 160
      local W = (P.rim and P.rim.w) or (k.side or 60)
      local base = k.tint or { 190, 186, 180 }
      local x0, x1, z1 = def.x0 - W, def.x1 + W, def.z1
      local y = k.y or -0.4
      local hold = k.hold or 0 -- polish4
      tris = tris + face(B, Sf, { x0, y, z1 }, { 1, 0, 0 }, { 0, 0, 1 }, x1 - x0, Dp, { 0, 1, 0 }, function(a, b)
        local t = max(0, min(1, (b / Dp - hold) / max(0.05, 1 - hold)))
        local side = max(0, (def.x0 - (x0 + a)) / W, ((x0 + a) - def.x1) / W)
        t = min(1, max(t, side * 0.85))
        if k.solid then t = t * 0.3; return { base[1] * (1 - t), base[2] * (1 - t), base[3] * (1 - t), 255 } end -- polish9: solid land, a little darker far off
        return { lerp(base[1], cl[1], t), lerp(base[2], cl[2], t), lerp(base[3], cl[3], t), 255 * (1 - t) ^ 1.5 }
      end)
    end
  end
  -- polish4: the floor's variety and relief
  if type(P.floor) == "table" then tris = tris + M.floorParts(def, P.floor, buf, box) end
  for _, o in ipairs(ORDER) do
    local B = BUF[o.key]
    if B.n > 0 then parts[#parts + 1] = { verts = B.v, tex = S[o.name].tex, surface = "polish_hall_" .. o.name, translucent = o.translucent or nil } end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = tris
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return parts
end

-- polish4: the floor record (see the header) into the hall's buffers; buf(name, translucent) / box(...) as in extend
function M.floorParts(def, F, buf, box)
  local tris = 0
  local function quadUp(B, Sf, x0, z0, x1, z1, y, col, tile)
    return face(B, Sf, { x0, y, z0 }, { 1, 0, 0 }, { 0, 0, 1 }, x1 - x0, z1 - z0, { 0, 1, 0 }, col, tile, tile and tile / max(0.05, Sf.aspect or 1))
  end
  local function frame(fr, x0, z0, x1, z1, y)
    if not fr then return end
    local w, h = fr.w or 2.5, fr.h or 0.8
    box(fr.s or "trim", x0 - w, y, z0 - w, x1 + w, y + h, z0, fr.tint)
    box(fr.s or "trim", x0 - w, y, z1, x1 + w, y + h, z1 + w, fr.tint)
    box(fr.s or "trim", x0 - w, y, z0, x0, y + h, z1, fr.tint)
    box(fr.s or "trim", x1, y, z0, x1 + w, y + h, z1, fr.tint)
  end
  for _, k in ipairs(F.inlays or {}) do
    local x0, z0, x1, z1 = min(k[1], k[3]), min(k[2], k[4]), max(k[1], k[3]), max(k[2], k[4])
    local y = (k.y or M.groundAt(def, (x0 + x1) / 2, (z0 + z1) / 2)) + 0.14
    local B, Sf = buf(k[5] or k.s or "plate")
    if B then
      local c = k.tint or { 232, 232, 232 }
      tris = tris + quadUp(B, Sf, x0, z0, x1, z1, y, { c[1], c[2], c[3], 255 }, k.tile)
    end
    frame(k.frame, x0, z0, x1, z1, y - 0.14)
  end
  for _, k in ipairs(F.grates or {}) do
    local x0, z0, x1, z1 = min(k[1], k[3]), min(k[2], k[4]), max(k[1], k[3]), max(k[2], k[4])
    local y = k.y or M.groundAt(def, (x0 + x1) / 2, (z0 + z1) / 2)
    -- the dark well: the floor's own picture near black (the bars stand over it)
    local Bw, Sw = buf(k.wellS or "floor")
    if Bw then
      local w = k.well or { 26, 22, 20 }
      tris = tris + quadUp(Bw, Sw, x0, z0, x1, z1, y + 0.12, { w[1], w[2], w[3], 255 })
    end
    local every, bw, bh = k.every or 4, k.bar or 1.4, k.h or 0.7
    if (k.axis or "z") == "z" then
      local x = x0 + every / 2
      while x < x1 - 0.5 do box(k[5] or k.s or "trim", x - bw / 2, y, z0, x + bw / 2, y + bh, z1, k.tint); x = x + every end
    else
      local z = z0 + every / 2
      while z < z1 - 0.5 do box(k[5] or k.s or "trim", x0, y, z - bw / 2, x1, y + bh, z + bw / 2, k.tint); z = z + every end
    end
    frame(k.frame or { w = 2, h = bh + 0.3, s = k[5] or k.s or "trim", tint = k.tint }, x0, z0, x1, z1, y)
  end
  for _, k in ipairs(F.medallions or {}) do
    local B, Sf = buf(k[4] or k.s or "plate")
    if k.disc == false then B = nil end -- polish7: the ring alone (a basin's curb / coping)
    local x, z, r = k[1] or k.x, k[2] or k.z, k[3] or k.r or 20
    local y = (k.y or M.groundAt(def, x, z)) + 0.16
    local n = max(12, floor(r * 1.2))
    if B then
      local c = k.tint or { 232, 232, 232 }
      local rc = Sf.rect
      local function uv(px, pz) return rc[1] + (rc[2] - rc[1]) * ((px - x) / (2 * r) + 0.5), rc[4] - (rc[4] - rc[3]) * ((pz - z) / (2 * r) + 0.5) end
      local v = B.v
      for i = 0, n - 1 do
        local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
        for _, pt in ipairs({ { x, z }, { x + math.cos(a0) * r, z + math.sin(a0) * r }, { x + math.cos(a1) * r, z + math.sin(a1) * r } }) do
          local m = B.n
          local u, vv = uv(pt[1], pt[2])
          v[m + 1], v[m + 2], v[m + 3] = pt[1], y, pt[2]
          v[m + 4], v[m + 5] = u, vv
          v[m + 6], v[m + 7], v[m + 8], v[m + 9] = c[1], c[2], c[3], 255
          v[m + 10], v[m + 11], v[m + 12] = 0, 1, 0
          B.n = m + 12
        end
        tris = tris + 1
      end
    end
    local ring = k.ring
    if ring then
      local Br, Sr = buf(ring.s or "trim")
      if Br then
        local w, h = ring.w or 3, ring.h or 0.8
        local c = ring.tint or { 220, 220, 220 }
        local rc = Sr.rect
        local function put(px, py, pz, u, vv, col, nx, ny, nz)
          local v, m = Br.v, Br.n
          v[m + 1], v[m + 2], v[m + 3] = px, py, pz
          v[m + 4], v[m + 5] = u, vv
          v[m + 6], v[m + 7], v[m + 8], v[m + 9] = col[1], col[2], col[3], 255
          v[m + 10], v[m + 11], v[m + 12] = nx, ny, nz
          Br.n = m + 12
        end
        local yb, yt = y - 0.16, y - 0.16 + h
        if ring.y0 then yb = ring.y0 end -- polish7: a basin's curb stands from its own foot
        local cs = shade(c, 0.8)
        local ci = shade(c, 0.62) -- polish7: the inner face in the curb's own shade
        for i = 0, n - 1 do
          local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
          local c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
          local u0 = rc[1] + (rc[2] - rc[1]) * (i % 4) / 4
          local u1 = rc[1] + (rc[2] - rc[1]) * ((i % 4) + 1) / 4
          local ri, ro = r, r + w
          -- the ring's top (inner -> outer), then its outer side (bottom -> top)
          local q = { { x + c0 * ri, yt, z + s0 * ri, u0, rc[4] }, { x + c1 * ri, yt, z + s1 * ri, u1, rc[4] }, { x + c1 * ro, yt, z + s1 * ro, u1, rc[3] }, { x + c0 * ro, yt, z + s0 * ro, u0, rc[3] } }
          for _, t in ipairs({ 1, 2, 3, 1, 3, 4 }) do local e = q[t]; put(e[1], e[2], e[3], e[4], e[5], c, 0, 1, 0) end
          local o = { { x + c0 * ro, yb, z + s0 * ro, u0, rc[4] }, { x + c1 * ro, yb, z + s1 * ro, u1, rc[4] }, { x + c1 * ro, yt, z + s1 * ro, u1, rc[3] }, { x + c0 * ro, yt, z + s0 * ro, u0, rc[3] } }
          for _, t in ipairs({ 1, 2, 3, 1, 3, 4 }) do local e = o[t]; put(e[1], e[2], e[3], e[4], e[5], cs, c0, 0, s0) end
          tris = tris + 4
          if ring.inner then -- polish7: the inner face (bottom -> top), facing the basin's middle
            local q2 = { { x + c0 * ri, yb, z + s0 * ri, u0, rc[4] }, { x + c1 * ri, yb, z + s1 * ri, u1, rc[4] }, { x + c1 * ri, yt, z + s1 * ri, u1, rc[3] }, { x + c0 * ri, yt, z + s0 * ri, u0, rc[3] } }
            for _, t in ipairs({ 1, 3, 2, 1, 4, 3 }) do local e = q2[t]; put(e[1], e[2], e[3], e[4], e[5], ci, -c0, 0, -s0) end
            tris = tris + 2
          end
        end
      end
    end
  end
  -- the nosing: a moulded lip along each level's exposed edges, standing a little proud of the face
  if F.nosing then
    local k = F.nosing
    local h, d = k.h or 2.2, k.d or 2.5
    for _, e in ipairs(M.levelEdges(def)) do
      local skip = false
      for _, sb in ipairs(k.skip or {}) do
        local mx, mz
        if e.axis == "z" then mx, mz = (e.a0 + e.a1) / 2, e.c else mx, mz = e.c, (e.a0 + e.a1) / 2 end
        if mx >= sb[1] and mx <= sb[3] and mz >= sb[2] and mz <= sb[4] then skip = true end
      end
      if not skip and e.a1 - e.a0 >= 4 then
        if e.axis == "z" then box(k.s or "trim", e.a0, e.y - h, min(e.c - e.out * 1.5, e.c + e.out * d), e.a1, e.y + 0.35, max(e.c - e.out * 1.5, e.c + e.out * d), k.tint)
        else box(k.s or "trim", min(e.c - e.out * 1.5, e.c + e.out * d), e.y - h, e.a0, max(e.c - e.out * 1.5, e.c + e.out * d), e.y + 0.35, e.a1, k.tint) end
      end
    end
  end
  -- contact shade: dark falloff strips on the floor at the wall feet and at the foot of the level faces
  if F.ao then
    local k = F.ao
    local B, Sf = buf(k.s or "floor", true)
    if B then
      local W, A = k.w or 16, k.a or 0.55
      local function strip(o, U, V, lu, lv)
        tris = tris + face(B, Sf, o, U, V, lu, lv, { 0, 1, 0 }, function(_, b) return { 0, 0, 0, 255 * A * (1 - min(1, b / lv)) ^ 2 } end)
      end
      if k.walls ~= false then
        for _, sg in ipairs(M.bands(def, "nwe")) do
          local y = 0.2
          if sg.axis == "z" then strip({ sg.a0, y, sg.c }, { 1, 0, 0 }, { 0, 0, sg.out }, sg.a1 - sg.a0, W)
          else strip({ sg.c, y, sg.a1 }, { 0, 0, -1 }, { sg.out, 0, 0 }, sg.a1 - sg.a0, W) end
        end
      end
      if k.levels ~= false then
        for _, e in ipairs(M.levelEdges(def)) do
          local y = e.low + 0.2
          local w2 = min(W, 12)
          if e.axis == "z" then strip({ e.a0, y, e.c + e.out * 0.1 }, { 1, 0, 0 }, { 0, 0, e.out }, e.a1 - e.a0, w2)
          else strip({ e.c + e.out * 0.1, y, e.a1 }, { 0, 0, -1 }, { e.out, 0, 0 }, e.a1 - e.a0, w2) end
        end
      end
    end
  end
  return tris
end

return M
