-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 4 (user 2026-12-17): VISIBLE WAYS IN AND OUT (COLOSSEUM_PLUS.md 17.20).
--
-- The + interiors, gym halls and caves leave by their open south side (hm/HmGround `south`: a low cut wall with a
-- doorway and a porch running into the dark): from the default camera the way out was a gap in a 9 u kerb. And a
-- cave door in a rock wall was a bare spot on a flat face. Two records, added at build time to the dressed mesh
-- (hm/HmGround.dressParts, one "-- polish4" line), visual only (the triggers and collision are the room's own):
--
--   ground.exitMark = true | { s?, frame?, h?, light = { r, g, b }?, spill? }
--       every south doorway gets a MARKED DOORWAY (two capped gate posts on the kerb), a DOOR MAT just
--       inside, and DAYLIGHT falling in: a pale glow across the opening and a light spill on the floor fading into
--       the room - the way out reads from the default camera
--   ground.polish.mouths = { { x, z, y?, w, h, depth?, s?, tunnel? } }
--       a FRAMED CAVE MOUTH standing out of a north-facing rock face at (x, z): rock jambs and a lintel, and (tunnel
--       ~= false) a short tunnel inside the frame - side walls, ceiling and floor darkening to a black back - so the
--       door reads as a way INTO the rock
-- Every picture is a disc atlas sub-rectangle BY REFERENCE (hm/HmDress.resolve) through the room's own surfaces.

local M = {}
M.stats = { builds = 0, doorways = 0, mouths = 0, tris = 0 }
local min, max = math.min, math.max

local function lerp(a, b, t) return a + (b - a) * t end

-- pure: the doorways of a room's open south side -> { { x0, x1, z } }
function M.doorways(def)
  local G = require("src.colosseum.plus.hm.HmGround")
  local so = G.south(def)
  local out = {}
  if not so then return out end
  for _, g in ipairs(so.gaps or {}) do out[#out + 1] = { min(g[1], g[2]), max(g[1], g[2]), def.z1, porch = so.porch, h = so.h } end
  return out
end

function M.extend(f, def, parts)
  local P = def and def.polish
  local mark = def and def.exitMark
  local mouths = P and P.mouths
  if not (mark or mouths) or type(parts) ~= "table" then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local Models = require("src.colosseum.plus.hm.HmModels")
  local PH = require("src.colosseum.plus.polish.PolishHall")
  local recs = {}
  for k, v in pairs(def.dress or {}) do recs[k] = v end
  for k, v in pairs((def.terrain and def.terrain.surfaces) or {}) do recs[k] = v end
  for k, v in pairs((P and P.surfaces) or {}) do recs[k] = v end
  for k, v in pairs((P and P.hall and P.hall.surfaces) or {}) do recs[k] = v end
  local S, BUF, ORDER = {}, {}, {}
  local function buf(name, translucent)
    local key = name .. (translucent and "#t" or "")
    if BUF[key] then return BUF[key], S[name] end
    if S[name] == nil then S[name] = (recs[name] and D.resolve(f, recs[name])) or false end
    if not S[name] then return nil end
    BUF[key] = Models.buf()
    ORDER[#ORDER + 1] = { key = key, name = name, translucent = translucent }
    return BUF[key], S[name]
  end
  local tris = 0
  local function box(s, x0, y0, z0, x1, y1, z1, tint)
    local B, Sf = buf(s)
    if not B then B, Sf = buf("wall") end
    if B then tris = tris + PH.box(B, Sf, x0, y0, z0, x1, y1, z1, tint) end
  end
  local function glowFace(o, U, V, lu, lv, n, colFn)
    local B, Sf = buf("floor", true)
    if not B then B, Sf = buf("wall", true) end
    if B then tris = tris + PH.face(B, Sf, o, U, V, lu, lv, n, colFn, max(lu, 1), max(lv, 1)) end
  end
  -- 1. the south doorways
  if mark then
    local m = type(mark) == "table" and mark or {}
    local lc = m.light or { 255, 244, 214 }
    for _, dw in ipairs(M.doorways(def)) do
      local x0, x1, z = dw[1], dw[2], dw[3]
      local jw, jd = 4, 6
      local H = m.h or 16
      local fs = m.frame or "trim"
      -- two gate posts with caps on the kerb beside the gap (no lintel: the default camera stands just south of the
      -- doorway when Wes comes in - a lintel filled the view in the first tries)
      box(fs, x0 - jw, 0, z - jd / 2, x0, H, z + jd / 2, m.tint)
      box(fs, x1, 0, z - jd / 2, x1 + jw, H, z + jd / 2, m.tint)
      box(fs, x0 - jw - 1.5, H, z - jd / 2 - 1.5, x0 + 1.5, H + 2.5, z + jd / 2 + 1.5, m.tint)
      box(fs, x1 - 1.5, H, z - jd / 2 - 1.5, x1 + jw + 1.5, H + 2.5, z + jd / 2 + 1.5, m.tint)
      -- the door mat just inside
      local Bm, Sm = buf(m.s or "plate")
      if not Bm then Bm, Sm = buf("floor") end
      if Bm then
        local mc = m.matTint or { 150, 120, 96, 255 }
        tris = tris + PH.face(Bm, Sm, { x0 + 2, 0.18, z - 16 }, { 1, 0, 0 }, { 0, 0, 1 }, x1 - x0 - 4, 13, { 0, 1, 0 }, mc, x1 - x0 - 4, 13)
      end
      -- daylight: a pale sheet across the opening (brightest low), and a spill on the floor fading into the room
      glowFace({ x0, 0, z + 0.4 }, { 1, 0, 0 }, { 0, 1, 0 }, x1 - x0, H, { 0, 0, -1 }, function(_, b)
        local t = b / H
        return { lc[1], lc[2], lc[3], 255 * 0.42 * (1 - t) }
      end)
      local sp = m.spill or 46
      glowFace({ x0 - 6, 0.24, z - sp }, { 1, 0, 0 }, { 0, 0, 1 }, x1 - x0 + 12, sp, { 0, 1, 0 }, function(a, b)
        local t = b / sp                                    -- 0 deep in the room .. 1 at the doorway
        local side = math.abs((a - (x1 - x0 + 12) / 2) / ((x1 - x0 + 12) / 2))
        return { lc[1], lc[2], lc[3], 255 * 0.34 * t * t * (1 - side * side) }
      end)
      M.stats.doorways = M.stats.doorways + 1
    end
  end
  -- 2. framed cave mouths
  for _, k in ipairs(mouths or {}) do
    local x, z, y = k.x or k[1], k.z or k[2], k.y or 0
    local w, h, dp = k.w or 30, k.h or 30, k.depth or 14
    local s = k.s or "rock"
    local fw = k.frame or 7
    local zf = z + dp                                       -- the frame's face (toward the camera, +z)
    -- rock jambs and a lintel, a little irregular
    box(s, x - w / 2 - fw, y, z, x - w / 2, y + h + 2, zf, k.tint)
    box(s, x + w / 2, y, z, x + w / 2 + fw, y + h + 4, zf + 1, k.tint)
    box(s, x - w / 2 - fw - 2, y + h, z, x + w / 2 + fw + 3, y + h + 9, zf + 1.5, k.tint)
    box(s, x - w / 2 - fw - 5, y, z, x - w / 2 - fw, y + h * 0.55, zf - 3, k.tint)            -- shoulders
    box(s, x + w / 2 + fw, y, z, x + w / 2 + fw + 6, y + h * 0.7, zf - 2, k.tint)
    if k.tunnel ~= false then
      -- the tunnel inside the frame: walls / ceiling / floor from the frame's face back to z, black at the back
      local B, Sf = buf(s)
      if not B then B, Sf = buf("wall") end
      if B then
        local function dark(_, b) local t = b / dp; return { 60 * (1 - t), 50 * (1 - t), 44 * (1 - t), 255 } end
        tris = tris + PH.face(B, Sf, { x - w / 2, y, zf }, { 0, 0, -1 }, { 0, 1, 0 }, dp, h, { 1, 0, 0 }, function(a) local t = a / dp; return { 70 * (1 - t), 60 * (1 - t), 52 * (1 - t), 255 } end)
        tris = tris + PH.face(B, Sf, { x + w / 2, y, z }, { 0, 0, 1 }, { 0, 1, 0 }, dp, h, { -1, 0, 0 }, function(a) local t = 1 - a / dp; return { 70 * (1 - t), 60 * (1 - t), 52 * (1 - t), 255 } end)
        tris = tris + PH.face(B, Sf, { x - w / 2, y + h, zf }, { 1, 0, 0 }, { 0, 0, -1 }, w, dp, { 0, -1, 0 }, dark)
        tris = tris + PH.face(B, Sf, { x - w / 2, y + 0.15, zf }, { 1, 0, 0 }, { 0, 0, -1 }, w, dp, { 0, 1, 0 }, function(_, b) local t = b / dp; return { 90 * (1 - t), 80 * (1 - t), 70 * (1 - t), 255 } end)
        tris = tris + PH.face(B, Sf, { x - w / 2, y, z + 0.3 }, { 1, 0, 0 }, { 0, 1, 0 }, w, h, { 0, 0, 1 }, { 0, 0, 0, 255 })
      end
    end
    M.stats.mouths = M.stats.mouths + 1
  end
  for _, o in ipairs(ORDER) do
    local B = BUF[o.key]
    if B.n > 0 then parts[#parts + 1] = { verts = B.v, tex = S[o.name].tex, surface = "polish_exit_" .. o.name, translucent = o.translucent or nil } end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = tris
  return parts
end

return M
