-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-FALLS-2 (2026-12-24, tag "-- falls2"; user: "at the top of waterfalls ensure there's a pool of water
-- there and that it blends seamlessly with the waterfalls"): a SOURCE BASIN at the top of every ROOM waterfall drawn by
-- plus/ocean/OceanLook (`ocean.falls`: HOLLOWMERE, the CHOIR CAVE, THE CHOIR ...).
--   * Those falls hung from a wall line at y0, and in the caves y0 stood 40-120 u above the rock's crown (the walls came
--     down to 80 u in the polish rounds; the falls did not): the sheets began in the void.
--   * Now each fall's top is at most UNDER u below the crown (`srcY` overrides), and a rock BASIN juts out of the wall
--     there: a D-shaped pool (a straight LIP the width of the sheet at `d` u out, rounded sides back into the rock), a rim
--     crest round it (open across the lip), the outcrop's belly tapering back into the wall under it, a dish floor
--     (OceanRock.extend adds the rock to the room's dressing with the wall's own texture, LegendLook parts).
--   * The pool's water and the falling sheet are ONE mesh in OceanLook's fall shader: the pool's rows end in the sheet's
--     first row (the same vertices), uv.y < 0 upstream of the lip carries the distance to it, so the streaks run across
--     the pool to the brink and turn down the sheet at the same speed there (calmer and darker further back); a broken
--     white band of foam on the lip. Falls on an east / west wall now stream across their width too (axisZ).
--   * `src = false` on a fall keeps the old fall; FALLS2OFF=1 = every room fall exactly as before.

local M = {}
M.ON = os.getenv("FALLS2OFF") ~= "1"
M.UNDER = 6          -- u below the rock's crown the pool's water sits (at the highest)
M.BACK = 14          -- u the pool runs on behind the wall line (into the rock: no edge where it leaves the wall)
M.SLOW = 1.6         -- the pool's flow coordinate per u (the streaks cross it at 1 / SLOW of the sheet's speed)
M.stats = { basins = 0, rockVerts = 0, poolQuads = 0 }
local sin, cos, sqrt, max, min, abs, floor, pi = math.sin, math.cos, math.sqrt, math.max, math.min, math.abs, math.floor, math.pi

local function hash(a, b, s) local n = sin(a * 127.1 + b * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end
M.hash = hash

-- the rock's crown over the room (the crater rim's cap where there is one)
function M.crownOf(oc)
  local sh = oc and oc.shape or {}
  local face = sh.face or {}
  return (oc and type(oc.rimCap) == "table" and oc.rimCap.h) or face.h or 160
end

-- the basin record for one fall (pure; nil = no basin): T (the water), d (the lip's distance out from the wall), R (the
-- pool's half width), H (the outcrop's belly depth), fl (the fall moved to the lip / T: the sheet OceanLook draws)
function M.basin(oc, fl, i)
  if not M.ON or type(fl) ~= "table" or fl.src == false then return nil end
  local top, bot = tonumber(fl[4]), tonumber(fl[5])
  if not (top and bot) or top <= bot + 4 then return nil end
  local T = tonumber(fl.srcY) or min(top, M.crownOf(oc) - M.UNDER)
  if T < bot + 10 then T = min(top, bot + 10) end -- (a fall always keeps a drop)
  local a0, a1 = min(fl[1], fl[2]), max(fl[1], fl[2])
  local w = a1 - a0
  local d = tonumber(fl.srcD) or max(10, min(20, 0.22 * w + 7))
  local R = w * 0.5 + max(7, min(14, w * 0.22))
  local dir = fl.dir or 1
  local seed = (i or 1) * 17 + floor(w)
  -- a spring off a walkable terrace (floor behind the wall line at about T): the pool 0.6 u under that floor, so the
  -- terrace hides the pool's back (no water on the walk)
  local g = oc._grid
  if g then
    local Shape = require("src.colosseum.plus.ocean.OceanShape")
    local bx, _, bz = M.P({ axis = fl.axis, wall = fl[3], dir = dir }, (a0 + a1) * 0.5, -8, 0)
    local okH, h = pcall(Shape.tierAt, g, bx, bz)
    if okH and h and h > T - 1.5 then T = h - 0.6 end
  end
  -- the wall leans out toward its crown (face.over): the basin juts out of the rock where it stands at T
  local face = (oc.shape or {}).face or {}
  local lean = (tonumber(face.over) or 0) * max(0, min(1, T / (tonumber(face.h) or 160)))
  local wall = fl[3] + dir * lean
  local fl2 = { fl[1], fl[2], wall + dir * d, T, bot, axis = fl.axis, dir = fl.dir, reach = fl.reach, when = fl.when, foam = fl.foam }
  return { T = T, d = d, R = R, w = w, c0 = (a0 + a1) * 0.5, back = M.BACK + lean, dir = dir, wall = wall, lean = lean, axis = fl.axis,
    H = d * 0.75 + 7, seed = seed, fl = fl2, src = fl, lobe = { 0.8 + 0.4 * hash(seed, 1, 3), 0.8 + 0.4 * hash(seed, 2, 3) } }
end

-- every fall of a room with its basin (cached on the ocean table): { { fl = <the fall to draw>, B = basin or nil } }
function M.list(oc)
  if not (oc and oc.falls) then return {} end
  if oc._falls2 and oc._falls2.on == M.ON then return oc._falls2 end
  local out = { on = M.ON }
  for i, fl in ipairs(oc.falls) do
    local B = M.basin(oc, fl, i)
    out[i] = { fl = B and B.fl or fl, B = B, src = fl }
  end
  oc._falls2 = out
  return out
end

-- a point of the basin's frame in the world: c (along the wall: the fall's x0..x1 axis), a (out from the wall line), y
function M.P(B, c, a, y)
  if B.axis == "z" then return B.wall + B.dir * a, y, c end
  return c, y, B.wall + B.dir * a
end
-- the pool's half width at `a` (the lip's half width at a = d, R behind the wall line; a rounded corner between), `side`
-- -1 / 1 (each side its own lobe)
function M.halfW(B, a, side)
  local k = side and B.lobe[side < 0 and 1 or 2] or 1
  local ex = (B.R - B.w * 0.5) * k
  if a <= 0 then return B.w * 0.5 + ex end
  local q = min(1, a / B.d)
  return B.w * 0.5 + ex * (1 - q ^ 2.6) ^ (1 / 2.6)
end

-- the pool's water: rows from the lip (a = d; its row = the sheet's first row) back into the rock; vertices in OceanLook's
-- FMT { x, y, z, u, v, r, g, b, a }: u across in the fall's own 0..1 (fl[1] -> fl[2]), v = -(distance to the lip) / 100
function M.poolVerts(v, B, quad)
  local NV, NU = 5, 8
  local f1, f2 = B.src[1], B.src[2]
  local span = (f2 - f1) ~= 0 and (f2 - f1) or 1
  local function V(u, a)
    local h0, h1 = M.halfW(B, a, -1), M.halfW(B, a, 1)
    local c = B.c0 - h0 + (h0 + h1) * u
    local x, y, z = M.P(B, c, a, B.T)
    return { x, y, z, (c - f1) / span, -(B.d - a) / 100, 1, 1, 1, 1 }
  end
  for j = 0, NV - 1 do
    -- rows closer near the lip (the turn over the brink)
    local va, vb = (j / NV) ^ 1.5, ((j + 1) / NV) ^ 1.5
    local aa, ab = B.d - va * (B.d + B.back), B.d - vb * (B.d + B.back)
    for i = 0, NU - 1 do
      local ua, ub = i / NU, (i + 1) / NU
      quad(v, V(ua, aa), V(ub, aa), V(ub, ab), V(ua, ab))
      M.stats.poolQuads = M.stats.poolQuads + 1
    end
  end
end

-- the basin's ROCK (LegendLook part verts: x, y, z, u, v, r, g, b, a (bytes), nx, ny, nz) in the atlas rect of the
-- wall's picture: the rim ring round the pool (open across the lip), the belly under it back into the wall, a dish floor
function M.rockVerts(B, rect)
  local out = {}
  local T, d, H, w, c0 = B.T, B.d, B.H, B.w, B.c0
  -- the outline: the left side from behind the wall to the lip's corner, across the lip, the right side back
  local pts = {}
  local NS = 7
  for k = 0, NS do local a = -B.back + (d + B.back) * (k / NS) ^ 0.8; pts[#pts + 1] = { c0 - M.halfW(B, a, -1), a, "s", -1 } end
  for k = 1, 3 do pts[#pts + 1] = { c0 - w * 0.5 + w * k / 4, d, "l", 0 } end
  for k = NS, 0, -1 do local a = -B.back + (d + B.back) * (k / NS) ^ 0.8; pts[#pts + 1] = { c0 + M.halfW(B, a, 1), a, "s", 1 } end
  -- each outline point's rings (c, a, y) from the water's edge outward / down to the wall
  local rings = {}
  for n, p in ipairs(pts) do
    local c, a = p[1], p[2]
    local j1, j2 = hash(n, B.seed, 5), hash(n, B.seed, 9)
    local r
    if p[3] == "l" then
      r = { { c, d - 2.5, T - 2.5 }, { c, d - 0.4, T - 0.7 }, { c, d - 0.9, T - 3.2 }, { c, d * 0.7, T - H * 0.45 },
        { c0 + (c - c0) * 0.55, d * 0.25, T - H } }
    else
      -- the outward normal in the (c, a) plane: the side's own, turning to face out at the lip's corner
      local s = p[4]
      local na = max(0, a) / d
      local nx, nz = s * (1 - 0.55 * na), 0.8 * na
      local l = sqrt(nx * nx + nz * nz); nx, nz = nx / l, nz / l
      local rim = 2.4 + 2.6 * j1
      if a > d - 0.5 then rim = rim * 0.6 end
      r = { { c - nx * 2.5, a - nz * 2.5, T - 2.5 }, { c + nx * 1.0, a + nz * 1.0, T + rim }, { c + nx * (4 + 2 * j2), a + nz * (4 + 2 * j2), T - 0.6 },
        { c + nx * (2.5 + 1.5 * j1), a + nz * (2.5 + 1.5 * j1), T - H * (0.4 + 0.12 * j2) }, { c0 + (c - c0) * 0.55, a * 0.25, T - H } }
    end
    rings[n] = r
  end
  local function nrm(p, q, s, want)
    local ax, ay, az = q[1] - p[1], q[2] - p[2], q[3] - p[3]
    local bx, by, bz = s[1] - p[1], s[2] - p[2], s[3] - p[3]
    local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
    local l = sqrt(nx * nx + ny * ny + nz * nz)
    if l < 1e-9 then return 0, 1, 0 end
    nx, ny, nz = nx / l, ny / l, nz / l
    if want and nx * want[1] + ny * want[2] + nz * want[3] < 0 then nx, ny, nz = -nx, -ny, -nz end
    return nx, ny, nz
  end
  -- (u: a mirrored run along the outline every 48 u inside the rect; v: down the rings)
  local du, dv = rect[2] - rect[1], rect[4] - rect[3]
  local sAt, sAcc = {}, 0
  for n = 1, #pts do
    if n > 1 then sAcc = sAcc + sqrt((pts[n][1] - pts[n - 1][1]) ^ 2 + (pts[n][2] - pts[n - 1][2]) ^ 2) end
    sAt[n] = sAcc
  end
  local function U(n) local q = (sAt[n] / 48) % 2; if q > 1 then q = 2 - q end; return rect[1] + du * q end
  local function Vr(ri) return rect[3] + dv * ((ri - 1) / 4) end
  local shade = { 120, 205, 180, 150, 110 }
  local function put(p, u, v, c, nx, ny, nz)
    local x, y, z = M.P(B, p[1], p[2], p[3])
    out[#out + 1] = x; out[#out + 1] = y; out[#out + 1] = z; out[#out + 1] = u; out[#out + 1] = v
    out[#out + 1] = c; out[#out + 1] = c; out[#out + 1] = min(255, c + 6); out[#out + 1] = 255
    out[#out + 1] = nx; out[#out + 1] = ny; out[#out + 1] = nz
  end
  local function W(p) local x, y, z = M.P(B, p[1], p[2], p[3]); return { x, y, z } end
  local cx, cy, cz = M.P(B, c0, d * 0.3, T - H * 0.4)
  for n = 1, #pts - 1 do
    for ri = 1, 4 do
      local a, b, c, e = rings[n][ri], rings[n + 1][ri], rings[n + 1][ri + 1], rings[n][ri + 1]
      local wa, wb, we = W(a), W(b), W(e)
      local nx, ny, nz = nrm(wa, wb, we, { wa[1] - cx, ri == 1 and 1.5 or 0.3, wa[3] - cz })
      local u0, u1, v0, v1 = U(n), U(n + 1), Vr(ri), Vr(ri + 1)
      put(a, u0, v0, shade[ri], nx, ny, nz); put(b, u1, v0, shade[ri], nx, ny, nz); put(c, u1, v1, shade[ri + 1], nx, ny, nz)
      put(a, u0, v0, shade[ri], nx, ny, nz); put(c, u1, v1, shade[ri + 1], nx, ny, nz); put(e, u0, v1, shade[ri + 1], nx, ny, nz)
    end
  end
  -- the dish floor under the water (a fan from the inner ring down to the middle)
  local mid = { c0, d * 0.2 - B.back * 0.3, T - 6.5 }
  local um, vm = rect[1] + du * 0.5, rect[3] + dv * 0.5
  for n = 1, #pts - 1 do
    local a, b = rings[n][1], rings[n + 1][1]
    put(a, U(n), rect[3], 78, 0, 1, 0); put(b, U(n + 1), rect[3], 78, 0, 1, 0); put(mid, um, vm, 78, 0, 1, 0)
  end
  M.stats.rockVerts = M.stats.rockVerts + #out / 12
  return out
end

-- ---- LAVA falls (town/TownFx `fx.falls` = { x0, x1, z, y0, y1, face, reach } in the magma rooms) ----------------------
-- The same basin juts out of the cave wall (look.cave: h / over) at the fall's top, its pool a MAGMA pool (TownFx's lava
-- surface, flowing to the lip) 0.8 u under the old top (a fall off a walkable ledge: the ledge's floor hides the pool's
-- back), the lavafall hung from its lip (TownFx draws its own 5 u lip strip from there).
-- (this round: the LQ04 magma rooms; the cinder rooms / Cinderstep / gym 5's falls are judged in a later round)
M.LAVA_ROOMS = { "plus:lq04_" }
-- falls3: in every other magma room (the cinder rooms, CINDERSTEP, GYM 5) a lavafall whose top has NO lava behind it
-- (town/TownFx.fallEnds: no channel / spring running to its lip) gets the basin too - the ones fed by a channel already
-- run out of their source seamlessly (TownFx's lip strip lies 5 u back in the channel at its own height) and stay.
-- FALLS3OFF=1 = LQ04 only (round falls2).
M.LAVA_AUTO = os.getenv("FALLS3OFF") ~= "1" -- falls3
function M.lavaRoom(id) for _, p in ipairs(M.LAVA_ROOMS) do if id:sub(1, #p) == p then return true end end return false end
function M.lavaFed(def, fl) -- falls3: a channel runs to the fall's lip
  local okT, TF = pcall(require, "src.colosseum.plus.town.TownFx")
  if not (okT and TF.fallEnds and def and type(def.fx) == "table") then return false end
  local ok, top = pcall(TF.fallEnds, def.fx, fl)
  return ok and top and true or false
end
function M.lavaBasin(def, fl, i)
  if not M.ON or type(fl) ~= "table" or fl.src == false then return nil end
  if not (def and type(def.id) == "string" and (M.lavaRoom(def.id) or (M.LAVA_AUTO and (fl.src == true or not M.lavaFed(def, fl))))) then return nil end -- falls3: + the unfed falls of the other magma rooms
  local top, bot = max(fl[4], fl[5]), min(fl[4], fl[5])
  if top <= bot + 4 then return nil end
  local cave = def and def.look and def.look.cave
  local ch = cave and tonumber(cave.h) or (top + M.UNDER + 0.8)
  local T = tonumber(fl.srcY) or min(top - 0.8, ch - M.UNDER)
  local a0, a1 = min(fl[1], fl[2]), max(fl[1], fl[2])
  local w = a1 - a0
  local d = tonumber(fl.srcD) or max(10, min(20, 0.22 * w + 7))
  local R = w * 0.5 + max(7, min(14, w * 0.22))
  local dir = fl.face or 1
  local lean = (cave and tonumber(cave.over) or 0) * max(0, min(1, T / ch))
  local wall = fl[3] + dir * lean
  local seed = (i or 1) * 23 + floor(w)
  local fl2 = { fl[1], fl[2], wall + dir * d, T, bot, face = fl.face, reach = fl.reach, src = fl.src }
  return { T = T, d = d, R = R, w = w, c0 = (a0 + a1) * 0.5, back = (tonumber(fl.srcBack) or M.BACK) + lean, dir = dir, wall = wall, lean = lean, -- falls3: srcBack (a thin wall: the pool's back stays inside it)
    H = d * 0.75 + 7, seed = seed, fl = fl2, src = fl, lava = true, lobe = { 0.8 + 0.4 * hash(seed, 1, 3), 0.8 + 0.4 * hash(seed, 2, 3) } }
end
-- a room fx's falls with their basins (cached on the fx table)
function M.lavaList(def, fx)
  if not (fx and fx.falls) then return {} end
  if fx._falls2 and fx._falls2.on == M.ON then return fx._falls2 end
  local out = { on = M.ON }
  for i, fl in ipairs(fx.falls) do local B = M.lavaBasin(def, fl, i); out[i] = { fl = B and B.fl or fl, B = B, src = fl } end
  fx._falls2 = out
  return out
end
-- TownFx.build's hook: a copy of the (sunk) fx whose falls hang from their basins' lips (nil: nothing to change)
function M.lavaFx(def, sfx)
  if not (M.ON and def and sfx and sfx.falls and #sfx.falls > 0) then return nil end
  local L = M.lavaList(def, def.fx or sfx)
  local any = false
  for _, e in ipairs(L) do if e.B then any = true end end
  if not any then return nil end
  local out = setmetatable({}, { __index = sfx })
  out.falls = {}
  for i, fl in ipairs(sfx.falls) do
    local e = L[i]
    local b = e and e.B and e.B.fl
    out.falls[i] = b and { b[1], b[2], b[3], b[4], min(fl[4], fl[5]), face = b.face, reach = b.reach } or fl -- (the foot as sunk)
  end
  out._basins = L
  return out
end
-- the magma pools (TownFx's lava FMT { x, y, z, u, v, r, g, b, a }; r, g = the flow's direction 0..1, b = its speed),
-- appended to `v` at the pool's height + TownFx.LIFT
function M.lavaPoolVerts(v, sfx, lift)
  for _, e in ipairs(sfx and sfx._basins or {}) do
    local B = e.B
    if B then
      local r, g, b = 0.5, 0.5 + 0.5 * B.dir, 0.55
      if B.axis == "z" then r, g = 0.5 + 0.5 * B.dir, 0.5 end
      local NV, NU = 4, 6
      local function V(u, a)
        local h0, h1 = M.halfW(B, a, -1), M.halfW(B, a, 1)
        local c = B.c0 - h0 + (h0 + h1) * u
        local x, y, z = M.P(B, c, a, B.T + (lift or 0))
        return { x, y, z, u, (B.d - a) / (B.d + B.back), r, g, b, 1 }
      end
      for j = 0, NV - 1 do
        local aa, ab = B.d - (j / NV) * (B.d + B.back), B.d - ((j + 1) / NV) * (B.d + B.back)
        for i = 0, NU - 1 do
          local ua, ub = i / NU, (i + 1) / NU
          local p1, p2, p3, p4 = V(ua, aa), V(ub, aa), V(ub, ab), V(ua, ab)
          v[#v + 1] = p1; v[#v + 1] = p2; v[#v + 1] = p3; v[#v + 1] = p1; v[#v + 1] = p3; v[#v + 1] = p4
          M.stats.poolQuads = M.stats.poolQuads + 1
        end
      end
    end
  end
  return v
end
-- the lava basins' rock (LegendLook.extend's wrapper, OceanRock.install): the cave wall's picture
function M.lavaParts(f, def, parts)
  local pr = f and f.rec and f.rec.plusRoom
  if not (M.ON and pr and pr.fx and pr.fx.falls and type(parts) == "table") then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local cave = pr.look and pr.look.cave
  local rec = (cave and (cave.crownTex or cave.tex)) or (def and def.dress and def.dress.wall) or (pr.ground and pr.ground.dress and pr.ground.dress.wall)
  local S = rec and D.resolve(f, rec)
  if not (S and S.rect and S.tex) then return parts end
  local v = {}
  for _, e in ipairs(M.lavaList(pr, pr.fx)) do
    if e.B then for _, q in ipairs(M.rockVerts(e.B, S.rect)) do v[#v + 1] = q end; M.stats.basins = M.stats.basins + 1 end
  end
  if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "lava_fall_basins" } end
  return parts
end

-- OceanRock.extend's hook: every basin's rock as one dressing part in the wall's picture (no rect / texture: nothing)
function M.rockParts(oc, S, parts)
  if not (M.ON and oc and oc.falls and S and S.rect and S.tex) then return parts end
  local v = {}
  for _, e in ipairs(M.list(oc)) do
    if e.B then
      for _, q in ipairs(M.rockVerts(e.B, S.rect)) do v[#v + 1] = q end
      M.stats.basins = M.stats.basins + 1
    end
  end
  if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "ocean_fall_basins" } end
  return parts
end

return M
