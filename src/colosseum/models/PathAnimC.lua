-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- HSD PATH ANIMATION (POLISH C round 2, 2026-12-22). No disc data here.
--
-- FOUND (disc probe, read only: Cipher Lab's outside, D1_out sets 2 / 3 / 8 - the panels behind the + Realgam / Snagem
-- building doors - and 8 more prop models): these doors' AnimJoint carries ONE FObj of type 4 (HSD_A_J_PATH), no
-- rotation / translation FObj. The importer's channel map (HsdAnim.CHANNEL) had no entry for 4, so the clips were cached
-- with ZERO tracks: the clip "played" 39 / 40 frames and nothing moved, in the + buildings and in the vanilla room alike.
-- A PATH FObj animates a PARAMETER t (0..1) along a spline held by another JObj - the AObj's object (+0x0C) - whose flags
-- carry JOBJ_SPLINE (0x4000) and whose union (+0x10) is the HSD_Spline:
--   +0x00 u16 type (0 linear, 3 cardinal), +0x02 u16 control-point count, +0x04 f32 tension, +0x08 Vec3* points,
--   +0x0C f32 total length, +0x10 f32* the points' parameters (0, 0.5, 1 for three points)
-- and the animated JObj's TRANSLATION is the spline's point at t (the doors: three points on one line - slid one way,
-- the rest spot, slid the other way; shutters: up / rest / down).
-- The cache's track format is unchanged: M.tracks turns a PATH FObj into three translation tracks (channels 4 / 5 / 6)
-- sampled every frame (linear keys, f32 values) - the key stream CanmFormat / HsdAnim.decodeKeys already read.

local M = {}
M.stats = { paths = 0, tracks = 0, missing = 0 }

local floor = math.floor

local function f32le(v)
  if v == 0 then return "\0\0\0\0" end
  local sign = 0
  if v < 0 then sign = 1; v = -v end
  local m, e = math.frexp(v)
  e = e + 126
  if e <= 0 then return "\0\0\0\0" end
  local mant = floor((m * 2 - 1) * 8388608 + 0.5)
  if mant >= 8388608 then mant = 0; e = e + 1 end
  local w = sign * 2147483648 + e * 8388608 + mant
  return string.char(w % 256, floor(w / 256) % 256, floor(w / 65536) % 256, floor(w / 16777216) % 256)
end
M.f32le = f32le

-- pure: the point of a spline { type, tension, pts = { {x,y,z} }, knots = { t } } at parameter t
function M.point(sp, t)
  local P, K = sp.pts, sp.knots
  local n = #P
  if n == 0 then return 0, 0, 0 end
  if n == 1 then return P[1][1], P[1][2], P[1][3] end
  t = math.max(K[1] or 0, math.min(K[n] or 1, t))
  local i = 1
  while i < n - 1 and t > (K[i + 1] or 1) do i = i + 1 end
  local k0, k1 = K[i] or 0, K[i + 1] or 1
  local u = (k1 > k0) and (t - k0) / (k1 - k0) or 0
  local a, b = P[i], P[i + 1]
  if sp.type == 0 then return a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u end
  -- cardinal (HSD type 3): tangents from the neighbours, scaled by the tension; the ends clamped
  local pm, pn = P[i - 1] or a, P[i + 2] or b
  local c = sp.tension or 0.5
  local u2, u3 = u * u, u * u * u
  local h1, h2, h3, h4 = 2 * u3 - 3 * u2 + 1, -2 * u3 + 3 * u2, u3 - 2 * u2 + u, u3 - u2
  local out = {}
  for k = 1, 3 do
    local m0, m1 = c * (b[k] - pm[k]), c * (pn[k] - a[k])
    out[k] = h1 * a[k] + h2 * b[k] + h3 * m0 + h4 * m1
  end
  return out[1], out[2], out[3]
end

-- RECONSTRUCTED (seen in the port, D1_out's doors filmed at each pose, kit polish_C2 PART DOORV; to be checked against
-- the game in Dolphin): a three-point door path (parameters 0 / 0.5 / 1) has its leaf CLOSED at the middle point - the
-- JObj's own rest translation - and fully OPEN at the first point (slid into the wall / the shutter raised); the rows'
-- open clip runs t 0 -> 0.5 and the close clip 0.5 -> 1. Read as a there-and-back travel (closed -> open -> closed) the
-- two clips are the open and the close the rows name, as every door with translation keys does (M4_out's: open = away
-- from the rest spot, close = back); read straight they jump. Other paths use t as it is.
function M.param(sp, t)
  local K = sp.knots
  if #sp.pts == 3 and math.abs((K[1] or 0) - 0) < 1e-3 and math.abs((K[2] or 0) - 0.5) < 1e-3 and math.abs((K[3] or 0) - 1) < 1e-3 then
    return 0.5 * math.abs(1 - 2 * math.max(0, math.min(1, t)))
  end
  return t
end

-- the spline of a path JObj (nil when it is not one)
function M.spline(dat, jobj)
  if not jobj then return nil end
  local fl = dat:u32(jobj + 4)
  if fl % 0x8000 < 0x4000 then return nil end
  local sp = dat:ptr(jobj + 0x10)
  if not sp then return nil end
  local ty, n, ten, cv, kn = dat:u16(sp), dat:u16(sp + 2), dat:f32(sp + 4), dat:ptr(sp + 8), dat:ptr(sp + 0x10)
  if not cv or n < 1 or n > 64 then return nil end
  local s = { type = (ty >= 256) and floor(ty / 256) or ty, tension = ten, pts = {}, knots = {} }
  for k = 0, n - 1 do
    s.pts[k + 1] = { dat:f32(cv + k * 12), dat:f32(cv + k * 12 + 4), dat:f32(cv + k * 12 + 8) }
    s.knots[k + 1] = kn and dat:f32(kn + k * 4) or (n > 1 and k / (n - 1) or 0)
  end
  return s
end

-- a linear-key f32 stream of per-frame values (HSD op 2 = LIN, value format 0x00 = f32, wait 1 frame each)
function M.stream(values)
  local out = {}
  local n = #values
  local i = 1
  while i <= n do
    local cnt = math.min(n - i + 1, 1000)
    local c1 = cnt - 1
    local head = 2 + (c1 % 8) * 16
    if c1 >= 8 then
      head = head + 128
      out[#out + 1] = string.char(head)
      local rest = floor(c1 / 8)
      repeat
        local b = rest % 128
        rest = floor(rest / 128)
        out[#out + 1] = string.char(b + (rest > 0 and 128 or 0))
      until rest == 0
    else
      out[#out + 1] = string.char(head)
    end
    for k = i, i + cnt - 1 do out[#out + 1] = f32le(values[k]) .. string.char(1) end
    i = i + cnt
  end
  out[#out + 1] = "\0" -- OP_NONE
  return table.concat(out)
end

-- colift1 (NEXT CACHE candidate, switch off until the coordinator's re-import round): the spline's control points are
-- in the SPLINE JObj's frame - M2_building_3F set 1's spline joint stands 70 u along z from the root and its points read
-- (-0.2, y, -70): baked raw, the lift car sat 70 u behind the wall in every clip. With the switch on, the point goes
-- through the spline joint's local T * Rz * Ry * Rx * S (the animated joint and the spline joint are siblings in every
-- set probed). models/LiftPath1 corrects the cached bake at run time meanwhile (and measures 0 after a re-import).
M.SPLINE_LOCAL = false
function M.splineMatrix(dat, jobj)
  local r = { dat:f32(jobj + 0x14), dat:f32(jobj + 0x18), dat:f32(jobj + 0x1C) }
  local s = { dat:f32(jobj + 0x20), dat:f32(jobj + 0x24), dat:f32(jobj + 0x28) }
  local t = { dat:f32(jobj + 0x2C), dat:f32(jobj + 0x30), dat:f32(jobj + 0x34) }
  local o = {}
  require("src.colosseum.Skeleton").trs(o, r[1], r[2], r[3], s[1], s[2], s[3], t[1], t[2], t[3])
  return o
end

-- the translation tracks of one PATH FObj (`f`) under AObj `aobj` for walk joint `index`; nil when not resolvable
function M.tracks(dat, aobj, f, index, A)
  local path = dat:ptr(aobj + 0x0C)
  local sp = M.spline(dat, path)
  if not sp then M.stats.missing = M.stats.missing + 1; return nil end
  local data, len = dat:ptr(f + 0x10), dat:u32(f + 4)
  if not data then return nil end
  local okK, keys = pcall(A.decodeKeys, dat.raw, 0x20 + data, len, dat:u8(f + 0x0D), dat:u8(f + 0x0E))
  if not okK or not keys or #keys == 0 then return nil end
  local ef = dat:f32(aobj + 4)
  local frames = math.max(1, floor((ef == ef and ef or 1) + 0.5))
  local xs, ys, zs = {}, {}, {}
  local L = M.SPLINE_LOCAL and M.splineMatrix(dat, path) or nil -- colift1: NEXT CACHE candidate (off: the bake as cached)
  for fr = 0, frames do
    local t = A.evaluate(keys, fr) or 0
    local x, y, z = M.point(sp, M.param(sp, t))
    if L then x, y, z = L[1] * x + L[2] * y + L[3] * z + L[4], L[5] * x + L[6] * y + L[7] * z + L[8], L[9] * x + L[10] * y + L[11] * z + L[12] end -- colift1
    xs[#xs + 1], ys[#ys + 1], zs[#zs + 1] = x, y, z
  end
  M.stats.paths = M.stats.paths + 1
  M.stats.tracks = M.stats.tracks + 3
  local start = dat:f32(f + 8)
  return {
    { joint = index, channel = 4, vfmt = 0, sfmt = 0, start = start, bytes = M.stream(xs), path13 = true },
    { joint = index, channel = 5, vfmt = 0, sfmt = 0, start = start, bytes = M.stream(ys), path13 = true },
    { joint = index, channel = 6, vfmt = 0, sfmt = 0, start = start, bytes = M.stream(zs), path13 = true },
  }
end

return M
