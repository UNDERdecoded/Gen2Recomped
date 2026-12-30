-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ KYOGRE round 9: WHIRLPOOLS (LQ08 "Silver in the Storm", the Whirl Shoals). ORIGINAL rules and geometry.
--
--   ocean.whirls = { { id, x, z, r, core?, pull?, spin?, out = { x, z, face? }, line? } }, ocean.wind = { dx, dz, speed }?
--
--   * SURFING inside a whirlpool's reach r, Wes is DRAWN in (pull, u/s - stronger toward the middle) and SPUN round it
--     (spin, rad/s at the core - his heading turns with the water). Out past ~0.55 r a SURFING POKeMON swims clear; deeper
--     in it can't;
--   * at the core (core, u) the whirlpool takes him round and throws him out at `out` (where he came in) with a splash and
--     a line (`line`, "ns.key"; once, then the short "_again" line) - never a soft-lock, never a fall;
--   * drawn: a dark funnel sunk into the sea, spiral foam arms turning, a rim of spray (additive, per frame).
-- Pure helpers (M.flow, M.verts) for the tests; OceanField.tick calls M.tick ("-- kyogre9"), OceanLook draws M.verts.

local M = {}
local sin, cos, sqrt, atan2, min, max, pi = math.sin, math.cos, math.sqrt, math.atan2, math.min, math.max, math.pi
M.stats = { pulled = 0, thrown = 0 }

-- the water's move at (x, z) for dt: new x, z and the turn (rad), or nil outside every whirlpool
function M.flow(w, x, z, dt)
  local dx, dz = x - w.x, z - w.z
  local d = sqrt(dx * dx + dz * dz)
  if d >= w.r or d < 1e-6 then return nil end
  local k = 1 - d / w.r
  local pull = (w.pull or 70) * k ^ 0.7
  local ang = (w.spin or 1.6) * k * k * dt
  -- spin about the middle, then in toward it
  local ca, sa = cos(ang), sin(ang)
  local rx, rz = dx * ca - dz * sa, dx * sa + dz * ca
  local nd = max(0, d - pull * dt)
  return w.x + rx / d * nd, w.z + rz / d * nd, ang, d
end

-- open water at (x, z): the sea's tier (0), away from the raster's edge (the water's moves never push Wes into a hull / rock)
function M.open(oc, x, z)
  local g = oc._grid
  if not g then return true end
  if not (x > g.x0 + 24 and x < g.x0 + g.nx * g.c - 24 and z > g.z0 + 24 and z < g.z0 + g.nz * g.c - 24) then return false end
  local Shape = require("src.colosseum.plus.ocean.OceanShape")
  for _, q in ipairs({ { 0, 0 }, { 8, 0 }, { -8, 0 }, { 0, 8 }, { 0, -8 } }) do if Shape.tierAt(g, x + q[1], z + q[2]) ~= 0 then return false end end
  return true
end

function M.tick(session, f, s, oc, dt, busy, say, sound, place)
  if not (oc.whirls and f and f.player) then return end
  local okS, HS = pcall(require, "src.colosseum.plus.hm.HmSurf")
  if not (okS and HS.surfing(f)) or busy then return end
  local p = f.player
  -- the storm's WIND (oc.wind = { dx, dz, speed }): a steady drift on the water (gusting), a SURFer always outswims it
  if oc.wind then
    local wd = oc.wind
    local gust = 0.7 + 0.3 * math.sin((s.t or 0) * 0.9) + 0.15 * math.sin((s.t or 0) * 3.1)
    local l = math.sqrt(wd[1] * wd[1] + wd[2] * wd[2])
    if l > 0 then
      local nx, nz = p.x + wd[1] / l * (wd.speed or 12) * gust * dt, p.z + wd[2] / l * (wd.speed or 12) * gust * dt
      if M.open(oc, nx, nz) then p.x, p.z = nx, nz end
    end
  end
  s.whirlT = s.whirlT or {}
  for _, w in ipairs(oc.whirls) do
    local nx, nz, ang, d = M.flow(w, p.x, p.z, dt)
    if nx then
      if d < (w.core or 26) then
        if (s.t - (s.whirlT[w.id] or -10)) > 1.0 then
          s.whirlT[w.id] = s.t
          M.stats.thrown = M.stats.thrown + 1
          place(f, w.out[1], w.out[2], w.out[3])
          s.flash = 0.5
          sound(f, 0x47)
          local key = w.line or "lq08.whirl_thrown"
          s.seen = s.seen or {}
          say(session, f, s.seen[key] and (key .. "_again") or key)
          s.seen[key] = true
        end
      else
        if M.open(oc, nx, nz) then p.x, p.z = nx, nz end
        p.facing = (p.facing or 0) + math.deg(ang)
        if not s.inWhirl then M.stats.pulled = M.stats.pulled + 1 end
        s.inWhirl = w.id
        return
      end
    end
  end
  s.inWhirl = nil
end

-- the whirlpools drawn (verts for OceanLook's solid pass: the funnel; and the additive foam): built per frame
local function quad(v, a, b, c, d) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c; v[#v + 1] = a; v[#v + 1] = c; v[#v + 1] = d end
-- cpfxp3: the foam and the whitecaps keep their vertex tables from frame to frame (WHIRL SHOALS made 1.4 MB of new ones a frame: a
-- collector's stop every second on a phone) and work each corner's angle out once. Same corners, same order, same light.
local function kept() return { v = {}, q = {}, n = 0, had = 0 } end -- cpfxp3
local FOAM, CAPS = kept(), kept()
local function start(B) B.n = 0 end
local function put(p, x, y, z, r, g, b) p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9] = x, y, z, 0, 0, r, g, b, 1 end
local function four(B) -- the next quad's corners a, b, c, d (in the list as a b c a c d)
  local n = B.n + 1
  B.n = n
  local q = B.q[n]
  if not q then q = { {}, {}, {}, {} }; B.q[n] = q end
  if n > B.had then
    local v, i = B.v, (n - 1) * 6
    v[i + 1], v[i + 2], v[i + 3], v[i + 4], v[i + 5], v[i + 6] = q[1], q[2], q[3], q[1], q[3], q[4]
    B.had = n
  end
  return q
end
local function done(B) for i = B.had * 6, B.n * 6 + 1, -1 do B.v[i] = nil end; B.had = B.n; return B.v end
function M.verts(oc, t, y0, noSolid)
  local solid = {} -- cpfxp3 (foam: kept)
  start(FOAM) -- cpfxp3
  y0 = y0 or 0.9
  for wi, w in ipairs(oc.whirls or {}) do
    local R, N = w.r, 40
    local rot = t * (w.spin or 1.6) * 0.8
    -- the funnel: rings darker and darker toward the middle (drawn on the lake; static - built once, `noSolid` skips it)
    local rings = { 1.0, 0.75, 0.52, 0.34, 0.2, 0.08 }
    for k = 1, noSolid and 0 or (#rings - 1) do
      local r0, r1 = rings[k] * R, rings[k + 1] * R
      local y0k = y0 + 0.2 + k * 0.01  -- (flat over the lake: the lake's surface would hide a sunk funnel)
      local y1k = y0 + 0.2 + k * 0.01
      local c0 = 0.75 - 0.12 * k
      local c1 = 0.75 - 0.12 * (k + 1)
      for i = 0, N - 1 do
        local a0, a1 = i / N * 2 * pi, (i + 1) / N * 2 * pi
        local function P(r, a, y, c) return { w.x + cos(a) * r, y, w.z + sin(a) * r, 0, 0, 0.1 * c, 0.26 * c, 0.36 * c, 1 } end
        quad(solid, P(r0, a0, y0k, c0), P(r0, a1, y0k, c0), P(r1, a1, y1k, c1), P(r1, a0, y1k, c1))
      end
    end
    -- the foam: spiral arms turning in, and the spray ring at the rim
    for arm = 0, 4 do
      local base = arm / 5 * 2 * pi + rot
      local steps = 16
      local ca, sa = cos(base), sin(base) -- cpfxp3 (to the end of this loop)
      for i = 0, steps - 1 do
        local u0, u1 = i / steps, (i + 1) / steps
        local r0, r1 = R * (1 - u0 * 0.9), R * (1 - u1 * 0.9)
        local a1 = base + u1 * 3.4
        local cb, sb = cos(a1), sin(a1)
        local y = y0 + 0.3 + 0.3
        local wdt = 5 * (1 - u0 * 0.6)
        local k = 0.32 * (1 - u0 * 0.7)
        local q = four(FOAM)
        put(q[1], w.x + ca * (r0 - wdt), y, w.z + sa * (r0 - wdt), k, k * 1.05, k * 1.08)
        put(q[2], w.x + cb * (r1 - wdt * 0.8), y, w.z + sb * (r1 - wdt * 0.8), k, k * 1.05, k * 1.08)
        put(q[3], w.x + cb * (r1 + wdt * 0.8), y, w.z + sb * (r1 + wdt * 0.8), 0, 0, 0)
        put(q[4], w.x + ca * (r0 + wdt), y, w.z + sa * (r0 + wdt), 0, 0, 0)
        ca, sa = cb, sb
      end
    end
    local ca, sa = 1, 0 -- cpfxp3 (to the end of this loop)
    for i = 0, N - 1 do
      local a1 = (i + 1) / N * 2 * pi
      local cb, sb = cos(a1), sin(a1)
      local k = 0.2 + 0.1 * sin(t * 3 + i * 0.7 + wi)
      local q = four(FOAM)
      put(q[1], w.x + ca * R * 0.92, y0 + 0.5, w.z + sa * R * 0.92, k, k * 1.05, k * 1.1)
      put(q[2], w.x + cb * R * 0.92, y0 + 0.5, w.z + sb * R * 0.92, k, k * 1.05, k * 1.1)
      put(q[3], w.x + cb * R * 1.06, y0 + 0.5, w.z + sb * R * 1.06, 0, 0, 0)
      put(q[4], w.x + ca * R * 1.06, y0 + 0.5, w.z + sa * R * 1.06, 0, 0, 0)
      ca, sa = cb, sb
    end
  end
  return solid, done(FOAM) -- cpfxp3 (the list is the caller's until the next call)
end

-- the storm's sea: whitecaps (short foam streaks) rolling with the wind over the whole room (additive, per frame)
function M.swell(oc, t, y0, after) -- cpfxp3: after = true: put behind the foam of the last M.verts (one list, one draw)
  local sw = oc.swell
  local CAPS = after and FOAM or CAPS -- cpfxp3
  if not after then start(CAPS) end -- cpfxp3
  if not sw then return done(CAPS) end -- cpfxp3
  local g = oc._grid
  local x0, z0 = g and g.x0 or -500, g and g.z0 or -500
  local x1, z1 = g and (g.x0 + g.nx * g.c) or 500, g and (g.z0 + g.nz * g.c) or 500
  local dir = sw.dir or { 0.6, 0.8 }
  local dl = sqrt(dir[1] ^ 2 + dir[2] ^ 2); local ux, uz = dir[1] / dl, dir[2] / dl
  local px, pz = -uz, ux
  local n = sw.n or 220
  local speed = sw.speed or 40
  local W, H = x1 - x0, z1 - z0
  for i = 1, n do
    local h1 = (sin(i * 12.9898) * 43758.5453) % 1
    local h2 = (sin(i * 78.233) * 43758.5453) % 1
    local life = 3 + h2 * 2
    local ph = ((t + h1 * 17) / life) % 1
    local bx = x0 + ((h1 * W + ux * speed * t) % W)
    local bz = z0 + ((h2 * H + uz * speed * t) % H)
    local k = 0.34 * sin(ph * pi)
    local len, wid = 7 + h1 * 9, 0.8 + h2 * 0.8
    local y = (y0 or 0.9) + 0.35
    local q = four(CAPS) -- cpfxp3 (to the end of this loop)
    local ax, az, wx, wz = px * len, pz * len, ux * wid, uz * wid
    put(q[1], bx - ax - wx, y, bz - az - wz, 0, 0, 0)
    put(q[2], bx + ax - wx, y, bz + az - wz, 0, 0, 0)
    put(q[3], bx + ax * 0.6 + wx, y, bz + az * 0.6 + wz, k, k * 1.04, k * 1.08)
    put(q[4], bx - ax * 0.6 + wx, y, bz - az * 0.6 + wz, k, k * 1.04, k * 1.08)
  end
  return done(CAPS) -- cpfxp3
end

return M
