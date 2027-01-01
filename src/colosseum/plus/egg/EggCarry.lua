-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EGGS (tag "-- eg1"; user 2026-12-31: "if the player has it first in his party make the player walk around holding the egg"):
-- WES CARRIES IT. The first of the party an EGG: he holds it before his chest in both arms, standing, walking, running, jumping.
--   * THE ARMS (Skeleton._palette, after the clip and everything else has posed him): the egg goes with his chest, each arm is bent
--     (two bones, its own lengths) to the egg's side and the hand laid along the shell; the legs and the body stay the game's own.
--   * PUT AWAY for whatever needs his hands (M.busy): battles, scenes, the bike, SURF, diving, climbing, the glider, pushing, tools,
--     fishing. It comes back a moment after.
--   * OTHER PLAYERS: one more part of the look's key, ":e<type>-<type>" (follow/FollowNet's way); an older version ignores it.
-- The follower stays the first POKeMON that can walk (follow/Follow.lead). Nothing here changes a save.
local M = {}
M.OFF = os.getenv("EGGCARRY") == "0"
M.stats = { posed = 0, draws = 0, ghosts = 0, err = nil, why = nil }
M.SIZE = 0.285                 -- the egg's height (of the body's)
M.UP, M.FWD = -0.035, 0.190    -- its middle from the chest joint, up and forward (of the body's height)
M.STEADY = 0.5
M.QUICK = 0.10               -- s: for a tool, a push
M.TIME, M.WAIT = 0.35, 0.30    -- s: taking it out / putting it away; the hands free this long before it comes back
local sqrt, abs, max, min, sin, cos = math.sqrt, math.abs, math.max, math.min, math.sin, math.cos
local function pack(n) return package.loaded["src.colosseum." .. n] end
local function ease(u) u = max(0, min(1, u)); return u * u * (3 - 2 * u) end

-- ---- the arms of a body, from its rest pose (pure) ----------------------------------------------------------------------------
-- pos[i] = { x, y, z }, parent[i] -> { h, chest, [1] = left (+x), [-1] = right: { s, e, w, tip, es, ee, ew } } | nil, why
function M.find(pos, parent)
  local n, y0, y1 = #pos, 1e9, -1e9
  if n < 8 then return nil, "few joints" end
  for i = 1, n do y0, y1 = min(y0, pos[i][2]), max(y1, pos[i][2]) end
  local h = y1 - y0
  if h < 1e-3 then return nil, "flat" end
  local subEnd = require("src.colosseum.plus.outpost.OutpostRig").subEnd
  local function dist(a, b) local p, q = pos[a], pos[b]; return sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2) end
  local out = { h = h }
  for sd = -1, 1, 2 do
    local best, far
    for i = 1, n do -- the farthest joint out whose chain begins at a SHOULDER (a coat's tail hangs farther out than a hand)
      local x = pos[i][1] * sd
      if x > 0.07 * h and (not far or x > far) and pos[i][2] > y0 + 0.2 * h then
        local chain, k = {}, i
        while k and k > 0 and pos[k][1] * sd > 0.03 * h do table.insert(chain, 1, k); k = parent[k] end
        if k and k > 0 and #chain >= 3 and pos[chain[1]][2] > y0 + 0.62 * h then best, far = { chain = chain, chest = k }, x end
      end
    end
    if not best then return nil, "no arm" end
    local c, bi, bl = best.chain, 1, -1
    for i = 1, #c - 2 do local l = min(dist(c[i], c[i + 1]), dist(c[i + 1], c[i + 2])); if l > bl + 1e-6 then bi, bl = i, l end end
    if bl < 0.05 * h then return nil, "short arm" end
    local w = c[bi + 2]
    out[sd] = { s = c[bi], e = c[bi + 1], w = w, tip = c[#c] ~= w and c[#c] or nil, es = subEnd(parent, c[bi]), ee = subEnd(parent, c[bi + 1]), ew = subEnd(parent, w) }
    out.chest = out.chest or best.chest
  end
  return out
end
local maps = setmetatable({}, { __mode = "k" })
function M.mapOf(sk)
  local c = maps[sk]
  if c ~= nil then return c or nil end
  local W, pos, parent = sk.restWorld or sk.world, {}, {}
  for i = 1, sk.n do local w = W[i]; if not w then maps[sk] = false; return nil end; pos[i] = { w[4], w[8], w[12] }; parent[i] = sk.joints[i].parent or 0 end
  local ok, mp, why = pcall(M.find, pos, parent)
  if not (ok and mp) then M.stats.why = tostring(ok and why or mp); maps[sk] = false; return nil end
  local r = W[mp.chest]
  mp.rest = { r[1], r[2], r[3], r[5], r[6], r[7], r[9], r[10], r[11], r[4], r[8], r[12] }
  maps[sk] = mp
  return mp
end

-- ---- the hold --------------------------------------------------------------------------------------------------------------------
local T, tmp = {}, {}
-- turn joints a..b about (px, py, pz) by the shortest turn from direction u to v
local function swing(sk, a, b, px, py, pz, ux, uy, uz, vx, vy, vz)
  local lu, lv = sqrt(ux * ux + uy * uy + uz * uz), sqrt(vx * vx + vy * vy + vz * vz)
  if lu < 1e-6 or lv < 1e-6 then return end
  ux, uy, uz, vx, vy, vz = ux / lu, uy / lu, uz / lu, vx / lv, vy / lv, vz / lv
  local c = ux * vx + uy * vy + uz * vz
  if c > 0.999999 or c < -0.999 then return end
  local x, y, z, k = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx, 1 / (1 + c)
  local r1, r2, r3 = 1 - k * (y * y + z * z), k * x * y - z, k * x * z + y
  local r4, r5, r6 = k * x * y + z, 1 - k * (x * x + z * z), k * y * z - x
  local r7, r8, r9 = k * x * z - y, k * y * z + x, 1 - k * (x * x + y * y)
  T[1], T[2], T[3], T[4] = r1, r2, r3, px - (r1 * px + r2 * py + r3 * pz)
  T[5], T[6], T[7], T[8] = r4, r5, r6, py - (r4 * px + r5 * py + r6 * pz)
  T[9], T[10], T[11], T[12] = r7, r8, r9, pz - (r7 * px + r8 * py + r9 * pz)
  local mul = require("src.colosseum.Skeleton").mul34
  for j = a, min(b, sk.n) do local w = sk.world[j]; mul(tmp, T, w); for q = 1, 12 do w[q] = tmp[q] end end
end
-- one hand's place on the shell: { out to its side, up, forward } from the egg's middle (of the egg's height), and where the hand
-- points along the shell. The left lies high on its side, the right goes under it.
M.HAND = { [1] = { 0.405, -0.04, -0.09, -0.74, -0.10, 0.66 }, [-1] = { 0.375, -0.25, -0.05, -0.76, -0.16, 0.63 } }
-- st.k = 0..1; writes st.E = the egg's matrix in the body's model space
function M.hold(sk, st)
  local mp = M.mapOf(sk)
  if not mp then return false end
  local W, r, H = sk.world, mp.rest, mp.h
  local c = W[mp.chest]
  local k = ease(st.k)
  -- the chest's turn since the rest pose: D = C * transpose(rest), its scale taken out
  local D = st.D
  if not D then D = {}; st.D = D end
  for i = 0, 2 do
    local a, b, d = c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]
    local x, y, z = a * r[1] + b * r[2] + d * r[3], a * r[4] + b * r[5] + d * r[6], a * r[7] + b * r[8] + d * r[9]
    local l = sqrt(x * x + y * y + z * z); if l < 1e-6 then return false end
    D[i * 3 + 1], D[i * 3 + 2], D[i * 3 + 3] = x / l, y / l, z / l
  end
  do -- he guards it: half of the chest's sideways turning is taken out (D's columns: side, up, forward; the lean stays)
    local g = M.STEADY
    local ax, ay, az = D[1] + (1 - D[1]) * g, D[4] * (1 - g), D[7] * (1 - g)
    local l = sqrt(ax * ax + ay * ay + az * az); if l < 1e-6 then return false end
    ax, ay, az = ax / l, ay / l, az / l
    local zx, zy, zz = D[3], D[6], D[9]
    local ux, uy, uz = zy * az - zz * ay, zz * ax - zx * az, zx * ay - zy * ax
    l = sqrt(ux * ux + uy * uy + uz * uz); if l < 1e-6 then return false end
    ux, uy, uz = ux / l, uy / l, uz / l
    D[1], D[4], D[7], D[2], D[5], D[8] = ax, ay, az, ux, uy, uz
    D[3], D[6], D[9] = ay * uz - az * uy, az * ux - ax * uz, ax * uy - ay * ux
  end
  local h = M.SIZE * H
  local ox, oy, oz = -r[10], M.UP * H, M.FWD * H -- (on his middle line)
  local ex, ey, ez = c[4] + D[1] * ox + D[2] * oy + D[3] * oz, c[8] + D[4] * ox + D[5] * oy + D[6] * oz, c[12] + D[7] * ox + D[8] * oy + D[9] * oz
  for sd = -1, 1, 2 do
    local A, q = mp[sd], M.HAND[sd]
    local s, e, w = W[A.s], W[A.e], W[A.w]
    local sx, sy, sz, wx, wy, wz = s[4], s[8], s[12], w[4], w[8], w[12]
    local l1 = sqrt((e[4] - sx) ^ 2 + (e[8] - sy) ^ 2 + (e[12] - sz) ^ 2)
    local l2 = sqrt((wx - e[4]) ^ 2 + (wy - e[8]) ^ 2 + (wz - e[12]) ^ 2)
    -- the wrist's goal, from where the clip has it
    local gx, gy, gz = sd * (q[1] * h + 0.018 * H), q[2] * h, q[3] * h
    local tx, ty, tz = ex + D[1] * gx + D[2] * gy + D[3] * gz, ey + D[4] * gx + D[5] * gy + D[6] * gz, ez + D[7] * gx + D[8] * gy + D[9] * gz
    tx, ty, tz = wx + (tx - wx) * k, wy + (ty - wy) * k, wz + (tz - wz) * k
    -- the elbow: out, down and a little back
    local hx, hy, hz = sd * 0.42, -1, -0.45
    local px, py, pz = D[1] * hx + D[2] * hy + D[3] * hz, D[4] * hx + D[5] * hy + D[6] * hz, D[7] * hx + D[8] * hy + D[9] * hz
    px, py, pz = (e[4] - sx) * (1 - k) + px * l1 * k, (e[8] - sy) * (1 - k) + py * l1 * k, (e[12] - sz) * (1 - k) + pz * l1 * k
    local dx, dy, dz = tx - sx, ty - sy, tz - sz
    local L0 = sqrt(dx * dx + dy * dy + dz * dz)
    if L0 > 1e-4 and l1 > 1e-4 and l2 > 1e-4 then
      dx, dy, dz = dx / L0, dy / L0, dz / L0
      local L = max(abs(l1 - l2) * 1.01, min(L0, (l1 + l2) * 0.998))
      local a = (l1 * l1 - l2 * l2 + L * L) / (2 * L)
      local up = sqrt(max(0, l1 * l1 - a * a))
      local f = px * dx + py * dy + pz * dz
      px, py, pz = px - dx * f, py - dy * f, pz - dz * f
      local lp = sqrt(px * px + py * py + pz * pz); if lp < 1e-5 then px, py, pz, lp = 0, 0, -1, 1 end
      swing(sk, A.s, A.es, sx, sy, sz, e[4] - sx, e[8] - sy, e[12] - sz, dx * a + px / lp * up, dy * a + py / lp * up, dz * a + pz / lp * up)
      swing(sk, A.e, A.ee, e[4], e[8], e[12], w[4] - e[4], w[8] - e[8], w[12] - e[12], sx + dx * L - e[4], sy + dy * L - e[8], sz + dz * L - e[12])
      -- the hand along the shell
      local ux, uy, uz
      if A.tip then local t = W[A.tip]; ux, uy, uz = t[4] - w[4], t[8] - w[8], t[12] - w[12] else ux, uy, uz = w[4] - e[4], w[8] - e[8], w[12] - e[12] end
      local lu = sqrt(ux * ux + uy * uy + uz * uz)
      if lu > 1e-5 then
        ux, uy, uz = ux / lu, uy / lu, uz / lu
        local vx, vy, vz = sd * q[4], q[5], q[6]
        vx, vy, vz = D[1] * vx + D[2] * vy + D[3] * vz, D[4] * vx + D[5] * vy + D[6] * vz, D[7] * vx + D[8] * vy + D[9] * vz
        swing(sk, A.w, A.ew, w[4], w[8], w[12], ux, uy, uz, ux + (vx - ux) * k, uy + (vy - uy) * k, uz + (vz - uz) * k)
      end
    end
  end
  -- the egg: leaning a little against him; it grows out of his coat as his arms come up
  local g = ease((st.k - 0.35) / 0.65)
  local E, z = st.E, h * (0.35 + 0.65 * g)
  if not E then E = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1 }; st.E = E end
  local low = (1 - g) * 0.10 * H
  local ca, sa, cb, sb = cos(-0.16), sin(-0.16), cos(0.10), sin(0.10)
  for i = 0, 2 do -- D * Rx(a) * Rz(b) * size
    local a, b, d = D[i * 3 + 1], D[i * 3 + 2], D[i * 3 + 3]
    local y1, z1 = b * ca + d * sa, d * ca - b * sa
    E[i * 4 + 1], E[i * 4 + 2], E[i * 4 + 3] = (a * cb + y1 * sb) * z, (y1 * cb - a * sb) * z, z1 * z
  end
  E[4], E[8], E[12] = ex - D[2] * low, ey - D[5] * low, ez - D[8] * low
  st.show = st.k > 0.35
  M.stats.posed = M.stats.posed + 1
  return true
end
function M.install()
  local S = require("src.colosseum.Skeleton")
  if S._eg1 then return end
  S._eg1 = true
  local o = S._palette
  S._palette = function(self, ...)
    local st = self.eggHold1
    if st then local ok, e = pcall(M.hold, self, st); if not ok then M.stats.err = tostring(e); st.show = false end end
    return o(self, ...)
  end
end

-- a body that may carry one: its draw sets the hold for this body alone (players of the same look share one skeleton)
local function skeletonOf(a) local mesh = a and a.m and a.m.mesh; return mesh and mesh.skin and mesh.skin.skeleton, mesh and mesh.skin end
local function carry(a, st)
  a.eggSt1 = st
  if rawget(a, "eggDraw1") then return end
  a.eggDraw1 = true
  local own = rawget(a, "draw") or getmetatable(a).__index.draw
  a.draw = function(self, vp, view, opts)
    local s = self.eggSt1
    local sk, skin
    if s and s.k > 0 then sk, skin = skeletonOf(self) end
    if not sk then return own(self, vp, view, opts) end
    sk.eggHold1, skin.free62 = s, false
    local ok, r = pcall(own, self, vp, view, opts)
    sk.eggHold1, skin.free62 = nil, false
    if not ok then error(r, 0) end
    return r
  end
end
M.carry = carry
local function drawEgg(f, a, st, vp, view, opts)
  local E = st.E
  if not (E and st.show and st.shell) then return false end
  local W = a:world()
  st.W = st.W or {}
  return require("src.colosseum.plus.egg.EggLook").draw(f, st.shell, require("src.colosseum.field.FieldActor")._mul4into(st.W, W, E), vp, view, opts)
end

-- ---- when his hands are needed -------------------------------------------------------------------------------------------------------
local ROLES = { idle = true, walk = true, run = true }
function M.busy(f)
  local p = f.player
  if not p then return "nobody" end
  if f.battle or f._battle then return "battle" end
  if f.playerHidden then return "hidden" end
  if f.editing then return "editor" end
  if f._ev34 then return "ride" end
  local ev = f.events
  if ev and (ev.phase or ev.black67) then return "fade" end
  local cut = f.scripts and f.scripts.cut
  if cut and cut.locked then return "scene" end
  local m = pack("plus.scene.SceneCam"); if m and m.holds then local ok, h = pcall(m.holds, f); if ok and h then return "scene" end end
  m = pack("plus.road.RoadPatch"); m = m and m.state; if m and m.f == f and m.mode == "ride" then return "bike" end
  m = pack("plus.hm.HmSurf"); if m and (m.state or m.surfing and m.surfing(f)) then return "surf" end
  m = pack("plus.hm.HmUnderwater"); if rawget(p, "plusSwimSt") or m and m.isUnder and m.isUnder(f) then return "dive" end
  m = pack("plus.hm.HmObstacles"); m = m and m.state; if m and m.climb and (m.f == nil or m.f == f) then return "climb" end
  m = pack("plus.hm.HmAnim"); if m and m.busy and m.busy() then return "hm" end
  m = pack("plus.hm.WesPush34"); if m and (m.w or 0) > 0.01 then return "push" end
  m = pack("plus.jump.WesJump"); m = m and m.st; if m and m.glide then return "glide" end
  m = pack("plus.daycare.DayCarePlus"); if m and m.scene then return "hatching" end
  local a = f._selfLook7 and f._selfLook7.active and f._selfLook7.actor or p
  local sk = skeletonOf(a)
  if sk and (sk.outpost2 and sk.outpost2.act or sk._plusFishOn or sk._plusSwimOn) then return "tool" end
  if p.role and not ROLES[p.role] then return "acting" end
  return nil
end
-- the egg he carries: the first of the party (pure)
function M.first(party)
  local m = party and party[1]
  if type(m) == "table" and m.egg == true and not m.badEgg and m.species then return m end
  return nil
end

-- ---- per frame (plus/daycare/DayCarePlus.tick) ------------------------------------------------------------------------------------------
M.st = nil
function M.tick(f, dt)
  if M.OFF or not (f and f.player) then return end
  M.install()
  pcall(M.net, f, dt)
  local party = f.scripts and f.scripts.shop and f.scripts.shop.st and f.scripts.shop.st.party
  local egg = M.first(party)
  local st = M.st
  if not egg and not (st and st.k > 0) then M.mine(nil); return end
  if not st then st = { k = 0, free = M.WAIT }; M.st = st end
  if st.f ~= f then st.f, st.k = f, egg and st.f == nil and 0 or st.k end
  local why = egg == nil and "none" or M.busy(f)
  st.why = why
  st.free = why and 0 or st.free + dt
  if why and why ~= "none" and why ~= "push" and why ~= "tool" and why ~= "acting" then st.k = why == "scene" and max(0, st.k - dt / M.TIME) or 0
  elseif why then st.k = max(0, st.k - dt / (why == "none" and M.TIME or M.QUICK))
  elseif st.free >= M.WAIT then st.k = min(1, st.k + dt / M.TIME) end
  if egg then
    local Look = require("src.colosseum.plus.egg.EggLook")
    st.shell = Look.of(f, egg)
    if not (f.battle or f.playerHidden) then Look.image(st.shell); if st.shell.a == "ghost" then Look.image(st.shell, 0, "half"); Look.image(st.shell, 0, "shut") end; Look.model(f, "whole") end -- (made here, not inside the picture)
  end
  local a = require("src.colosseum.plus.outpost.OutpostRig").bodyOf(f)
  if st.body ~= a then if st.body then st.body.eggSt1 = nil end; st.body, st.E = a, nil end
  carry(a, st)
  if st.k <= 0 then st.show = false end
  M.mine(egg and not why and st.shell or nil)
end
-- the 3D pass, after Wes (Field / RoadPatch / HmGround: the "-- eg1" lines)
function M.draw3d(f, vp, view, opts)
  local st = M.st
  if st and st.f == f and st.k > 0 and st.body and not f.playerHidden then
    if drawEgg(f, st.body, st, vp, view, opts) then M.stats.draws = M.stats.draws + 1 end
  end
  if M.others then
    for gh, s in pairs(M.others) do if s.k > 0 and not gh.onRide and drawEgg(f, gh.actor, s, vp, view, opts) then M.stats.ghosts = M.stats.ghosts + 1 end end
  end
  M.yard(f, vp, view, opts)
end

-- ---- the day-care: an egg waiting for its new home lies by ORWIN ---------------------------------------------------------------------------
M.SPOT = { 28, -49 }
function M.yard(f, vp, view, opts)
  local D = pack("plus.daycare.DayCarePlus")
  if not (D and f.rec and f.rec.name == D.ROOM) then return end
  local dc = D.store()
  local m = dc and dc.egg
  if type(m) ~= "table" then return end
  local W = M.yardW
  if not W then
    W = require("src.colosseum.plus.egg.EggLook").turned(-0.5, 0, 0.12, M.SPOT[1], 0, M.SPOT[2])
    for i = 1, 11 do if i % 4 ~= 0 then W[i] = W[i] * 5.2 end end
    M.yardW = W
  end
  local y = f.coll and f.coll.floorAt and f.coll:floorAt(W[4], W[12], 10, 10)
  W[8] = (type(y) == "number" and y or 0) + 2.55
  require("src.colosseum.plus.egg.EggLook").draw(f, require("src.colosseum.plus.egg.EggLook").of(f, m), W, vp, view, opts)
end

-- ---- online: the look's key carries ":e<type>-<type>" ------------------------------------------------------------------------------------------
local NUM
local function numOf(name) if not NUM then NUM = {}; for i, n in pairs(require("src.colosseum.plus.egg.EggLook").NAMES) do NUM[n] = i end end; return name and NUM[name] end
function M.encode(s) if not s then return nil end; return (":e%d-%d"):format(numOf(s.a) or 0, numOf(s.b) or numOf(s.a) or 0) end
function M.decode(s)
  if type(s) ~= "string" then return nil end
  local a, b = s:match(":e(%d+)%-(%d+)")
  a, b = tonumber(a), tonumber(b)
  if not (a and b) or a > 17 or b > 17 then return nil end
  return a, b
end
function M.inject(s, seg)
  if type(s) ~= "string" then return s end
  s = s:gsub(":e%d+%-%d+", "")
  if not seg then return s end
  local head, tail = s, ""
  if s:sub(-5) == ":plus" then head, tail = s:sub(1, -6), ":plus" end
  if #head + #seg + #tail > 64 then return s end
  return head .. seg .. tail
end
function M.mine(shell)
  if shell == M.sent then return end
  M.sent = shell
  local N = pack("follow.FollowNet"); if N then N.dirty = true end
end
function M.net(f, dt)
  local L = pack("online.ColoLook")
  if L and L.wire and not L._eg1 then
    L._eg1 = true
    local o = L.wire
    L.wire = function(...)
      local look = o(...)
      if type(look) == "table" and type(look.av) == "table" and type(look.av.s) == "string" and (M.sent or look.av.s:find(":e", 1, true)) then look.av.s = M.inject(look.av.s, M.encode(M.sent)) end
      return look
    end
  end
  local CW, Pr = pack("online.ColoWorld"), pack("online.ColoPresence")
  local c = CW and CW.client and CW.client()
  if not (c and c.state == "in" and Pr) then M.others = nil; return end
  local room = require("src.colosseum.online.ColoPos").roomOf(f)
  local ghosts = Pr.ghosts(f)
  local was = M.others
  local any
  for pid, m in pairs(room and CW.membersIn(room) or {}) do
    local gh = ghosts[pid]
    local av = gh and gh.actor and type(m.look) == "table" and m.look.av
    if type(av) == "table" and type(av.s) == "string" then
      local a, b = M.decode(av.s)
      local s = gh.eggSt1
      if a or s then
        if not s then s = { k = 0 }; gh.eggSt1 = s; carry(gh.actor, s) end
        if a then s.shell = require("src.colosseum.plus.egg.EggLook").byNumbers(a, b) end
        local on = a and (gh.mv == "walk" or gh.mv == "run" or gh.mv == nil)
        s.k = max(0, min(1, s.k + (on and dt or -dt) / M.TIME))
        any = any or {}
        any[gh] = s
      end
    end
  end
  M.others = any
  return was
end

return M
