-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- water2 (2026-12-31; user: "when surfing leave ripples that match the size of the pokemon"): THE MOVED WATER. One small picture of the
-- water round Wes, laid out flat over the world (r = how high the water is pushed up, g = foam, b = churned, bubbly water), drawn new every
-- frame before the scene; water/SeaGlsl1 reads it for every water that wears the new look (sea, lakes, pools, rivers): its slope bends the
-- waves' normals - a raised wake with a light and a dark side - its foam breaks up in the sea's own grain. So wakes, bow waves, rings,
-- splashes and lapping water of ANY number of swimmers cost the water one lookup and never lie on it like a sticker.
--   M.body(key, x, z, w, l, facing, now)  a body w wide / l long (halves, u) at (x, z): call it every frame, the trail keeps itself
--   M.ring(x, z, s0, s1, life, a, now)    one wave that widens from s0 to s1 u and dies
--   M.lap(x, z, rx, rz, yaw, a, foam)     standing water round something (this frame only)
-- Fixed pools: M.BODIES trails, M.RINGS rings. LOW: a picture of half the size, fewer bodies.
local M = {}
M.OFF = false
M.SPAN, M.N, M.N_LOW = 520, 512, 256
M.BODIES, M.BODIES_LOW, M.RINGS = 10, 5, 48
M.HIGH = 2.3 -- u: the height of a full crest
M.STEP = 0.09
M.stats = { bodies = 0, rings = 0, quads = 0, draws = 0 }
local min, max, sqrt, floor, sin, cos = math.min, math.max, math.sqrt, math.floor, math.sin, math.cos
local pi = math.pi

M.SHADER = [[
varying LOVE_HIGHP_OR_MEDIUMP vec2 vUv;
varying LOVE_HIGHP_OR_MEDIUMP vec4 vC;
varying LOVE_HIGHP_OR_MEDIUMP vec4 vK;
#ifdef VERTEX
attribute vec4 Kind; // x = 0 arm, 1 ring, 2 lane, 3 hump; y, z = the ring's radius and width (of the quad's half)
vec4 position(mat4 tp, vec4 vp) { vUv = VertexTexCoord.xy; vC = VertexColor; vK = Kind; return tp * vp; }
#endif
#ifdef PIXEL
#if defined(GL_ES) && (__VERSION__ > 100 || defined(GL_FRAGMENT_PRECISION_HIGH))
precision highp float;
#endif
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float h = 0.0; float f = 0.0; float l = 0.0;
    if (vK.x < 0.5) {            // an arm: one crest with small ones beside it
        float x = vUv.x;
        float e = 1.0 - x * x; e *= e;
        h = vC.r * e * (0.45 + 0.55 * cos(x * 6.6));
        f = vC.g * exp(-x * x * 9.0);
        l = vC.b * e;
    } else if (vK.x < 1.5) {     // a ring
        float x = (length(vUv) - vK.y) / max(vK.z, 0.001);
        if (abs(x) >= 1.0) discard;
        float e = 1.0 - x * x; e *= e;
        h = vC.r * e * (0.45 + 0.55 * cos(x * 6.6));
        f = vC.g * e;
        l = vC.b * e;
    } else if (vK.x < 2.5) {     // the lane behind the body: churned water with small waves across it
        float x = vUv.x;
        float e = 1.0 - x * x;
        h = vC.r * e * (0.5 + 0.5 * cos(vUv.y * 6.2832 + x * x * 1.6));
        f = vC.g * e;
        l = vC.b * e * e;
    } else {                     // the water a chest pushes up: high in front, open behind
        float r = length(vUv);
        if (r >= 1.0) discard;
        float e = 1.0 - r * r; e *= e;
        float front = smoothstep(-0.35, 0.45, vUv.y);
        h = vC.r * e * front;
        f = vC.g * smoothstep(0.30, 0.55, r) * (1.0 - smoothstep(0.62, 0.95, r)) * front;
    }
    return vec4(h, f, l, 1.0);
}
#endif
]]
local FMT = { { "VertexPosition", "float", 2 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 }, { "Kind", "float", 4 } }

local V, n = {}, 0
local function put(x, z, u, v, r, g, b, k, k1, k2)
  n = n + 1
  local q = V[n]; if not q then q = {}; V[n] = q end
  q[1], q[2], q[3], q[4], q[5], q[6], q[7], q[8], q[9], q[10], q[11], q[12] = x, z, u, v, r, g, b, 1, k, k1 or 0, k2 or 0, 0
end
-- a quad round (x, z), half sizes hx, hz, turned by yaw (its +v end looks the way of `facing`)
local function box(x, z, hx, hz, yaw, r, g, b, k, k1, k2)
  local c, s = cos(yaw), sin(yaw)
  local ax, az, bx, bz = c * hx, -s * hx, s * hz, c * hz
  put(x - ax - bx, z - az - bz, -1, -1, r, g, b, k, k1, k2); put(x + ax - bx, z + az - bz, 1, -1, r, g, b, k, k1, k2); put(x + ax + bx, z + az + bz, 1, 1, r, g, b, k, k1, k2)
  put(x - ax - bx, z - az - bz, -1, -1, r, g, b, k, k1, k2); put(x + ax + bx, z + az + bz, 1, 1, r, g, b, k, k1, k2); put(x - ax + bx, z - az + bz, -1, 1, r, g, b, k, k1, k2)
end

-- ---- rings ---------------------------------------------------------------------------------------------------------
local rings, ringN = {}, 0
for i = 1, M.RINGS do rings[i] = { t = -1e9, life = 1 } end
function M.ring(x, z, s0, s1, life, a, now, foam)
  ringN = ringN % M.RINGS + 1
  local q = rings[ringN]
  q.x, q.z, q.t, q.s0, q.s1, q.life, q.a, q.foam = x, z, now or love.timer.getTime(), s0, s1, life, a or 0.7, foam or 0
  return q
end
-- waterspeed: laps that stand still are only written down (M.still); the picture is drawn again only when one of them, a body, a ring or the
-- square itself changed: water with nothing moving in it costs no canvas switch
local st, stN, stN0, stX, stZ, stLow, drawnLive = {}, 0, -1, nil, nil, nil, true
local stNew = false
function M.still(x, z, rx, rz, yaw, a, foam)
  local i = stN * 7
  stN = stN + 1
  if st[i + 1] ~= x or st[i + 2] ~= z or st[i + 3] ~= rx or st[i + 4] ~= rz or st[i + 5] ~= yaw or st[i + 6] ~= a or st[i + 7] ~= foam then
    st[i + 1], st[i + 2], st[i + 3], st[i + 4], st[i + 5], st[i + 6], st[i + 7] = x, z, rx, rz, yaw, a, foam
    stNew = true
  end
end
function M.lap(x, z, rx, rz, yaw, a, foam)
  -- a ring whose middle lies a little outside the body, breathing
  local w = 0.34
  box(x, z, rx * 1.5, rz * 1.5, yaw or 0, a, foam or 0, a * 0.35, 1, 0.66, w)
end

-- ---- bodies --------------------------------------------------------------------------------------------------------
-- pure: how much water a body moves: 1 = LAPRAS as the game draws her (10 x 14 u, halves)
function M.mass(w, l) return max(0.25, min(2.6, sqrt(max(1, w) * max(1, l)) / 11.8)) end
-- pure: the wake's measures for a body w wide, l long (halves) at speed v (u / s)
function M.wakeOf(w, l, v)
  local m = M.mass(w, l)
  local k = max(0, min(1, (v or 0) / 80))
  return { m = m, k = k, keep = (0.7 + 1.35 * m) * (0.6 + 0.4 * k), arm = w * 0.85, open = (6 + 7 * m) * (0.6 + 0.4 * k), wide = 1.5 + 2.8 * m, grow = 2.0 + 2.8 * m,
    high = min(1, 0.26 + 0.40 * m) * k, foam = min(1, 0.42 + 0.34 * m) * k, foamKeep = 0.30 + 0.12 * m, wave = 7 + 7 * m, mid = w * 0.62 }
end
local bodies = {}
M._bodies = bodies
function M.clear() for i = #bodies, 1, -1 do bodies[i] = nil end; for i = 1, #rings do rings[i].t = -1e9 end end
local function find(key, now)
  for _, b in ipairs(bodies) do if b.key == key then return b end end
  local b
  if #bodies < (M.low and M.BODIES_LOW or M.BODIES) then b = { trail = {} }; bodies[#bodies + 1] = b
  else -- the one not seen for the longest time gives its place up
    for _, q in ipairs(bodies) do if now - q.seen > 0.5 and (not b or q.seen < b.seen) then b = q end end
    if not b then return nil end
    b.trail = {}
  end
  b.key, b.idle, b.seen = key, 0, now
  return b
end
-- pure: the trail: points { x, z, dx, dz, t, v, s }, newest last
function M.track(tr, x, z, now, keep)
  local l = tr[#tr]
  if l and ((x - l.x) ^ 2 + (z - l.z) ^ 2 > 200 ^ 2 or now < l.t) then for i = #tr, 1, -1 do tr[i] = nil end; l = nil end
  if not l then tr[1] = { x = x, z = z, dx = 0, dz = 1, t = now, v = 0, s = 0 }; return tr end
  if now - l.t < M.STEP then return tr end
  local dx, dz = x - l.x, z - l.z
  local d = sqrt(dx * dx + dz * dz)
  tr[#tr + 1] = { x = x, z = z, dx = d > 0.05 and dx / d or l.dx, dz = d > 0.05 and dz / d or l.dz, t = now, v = d / (now - l.t), s = l.s + d }
  while tr[1] and now - tr[1].t > keep do table.remove(tr, 1) end
  return tr
end
function M.body(key, x, z, w, l, facing, now)
  now = now or love.timer.getTime()
  local b = find(key, now)
  if not b then return end
  b.x, b.z, b.w, b.l, b.yaw, b.seen = x, z, w, l, math.rad(facing or 0), now
  local top = M.wakeOf(w, l, 80)
  M.track(b.trail, x, z, now, top.keep)
  return b
end
local function drawBody(b, now)
  local w, l = b.w, b.l
  local tr = b.trail
  local n0 = #tr
  local gone = now - b.seen > 0.25
  local top = M.wakeOf(w, l, 80)
  while tr[1] and now - tr[1].t > top.keep do table.remove(tr, 1) end
  n0 = #tr
  local v = (not gone and tr[n0]) and tr[n0].v or 0
  if not gone and now - (tr[n0] and tr[n0].t or 0) > 0.4 then v = 0 end
  -- the way he goes, from the trail; the last piece runs on to the body itself
  for i = 1, n0 do
    local a = tr[i]
    local c = tr[i + 1] or (not gone and i == n0 and v > 4 and { x = b.x, z = b.z, dx = a.dx, dz = a.dz, t = now, v = v, s = a.s + sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2) }) or nil
    if c then
      local A, B = M.wakeOf(w, l, a.v), M.wakeOf(w, l, c.v)
      if A.k + B.k > 0.06 then
        local ta, tc = now - a.t, now - c.t
        local fa, fc = max(0, 1 - ta / A.keep), max(0, 1 - tc / B.keep)
        local ga, gc = max(0, 1 - ta / A.foamKeep), max(0, 1 - tc / B.foamKeep)
        for side = -1, 1 do
          local oa, oc, ha, hc, r0, r1, f0, f1, l0, l1, kind
          if side == 0 then
            oa, oc, ha, hc, kind = 0, 0, A.mid + ta * A.grow * 2.2, B.mid + tc * B.grow * 2.2, 2
            r0, r1, f0, f1, l0, l1 = A.high * 0.34 * fa * fa, B.high * 0.34 * fc * fc, A.foam * ga * 0.95, B.foam * gc * 0.95, 0.85 * A.k * fa, 0.85 * B.k * fc
          else
            oa, oc, ha, hc, kind = side * (A.arm + ta * A.open), side * (B.arm + tc * B.open), A.wide + ta * A.grow, B.wide + tc * B.grow, 0
            r0, r1, f0, f1, l0, l1 = A.high * fa, B.high * fc, A.foam * ga * ga, B.foam * gc * gc, 0.25 * A.k * fa * fa, 0.25 * B.k * fc * fc
          end
          -- (the arms start at the shoulders, the lane behind the body)
          local ba, bc = side == 0 and l * 0.55 or -l * 0.15, side == 0 and l * 0.55 or -l * 0.15
          local ax, az, cx, cz = a.x - a.dx * ba, a.z - a.dz * ba, c.x - c.dx * bc, c.z - c.dz * bc
          local x0, z0, x1, z1 = ax - a.dz * (oa - ha), az + a.dx * (oa - ha), ax - a.dz * (oa + ha), az + a.dx * (oa + ha)
          local x2, z2, x3, z3 = cx - c.dz * (oc - hc), cz + c.dx * (oc - hc), cx - c.dz * (oc + hc), cz + c.dx * (oc + hc)
          local va, vc = a.s / A.wave, c.s / A.wave
          put(x0, z0, -1, va, r0, f0, l0, kind); put(x1, z1, 1, va, r0, f0, l0, kind); put(x3, z3, 1, vc, r1, f1, l1, kind)
          put(x0, z0, -1, va, r0, f0, l0, kind); put(x3, z3, 1, vc, r1, f1, l1, kind); put(x2, z2, -1, vc, r1, f1, l1, kind)
        end
      end
    end
  end
  if gone then return end
  local W = M.wakeOf(w, l, v)
  local br = 1 + 0.06 * sin(now * 1.7 + b.x * 0.02)
  M.lap(b.x, b.z, w * br, l * br, b.yaw, 0.16 + 0.10 * W.m, 0.10 + 0.20 * W.k)
  if W.k > 0.12 then
    local r = w * 1.45 + 2
    box(b.x + sin(b.yaw) * l * 0.62, b.z + cos(b.yaw) * l * 0.62, r, r * 0.95, b.yaw, W.high * 1.1, W.foam * 1.15, 0.3 * W.k, 3)
  elseif now - b.idle > 1.35 + 0.25 * W.m then
    b.idle = now
    M.ring(b.x, b.z, w * 1.05, w * 2.4 + 10 * W.m, 2.2 + 0.8 * W.m, min(0.8, 0.36 + 0.24 * W.m), now, 0.10)
  end
end

-- ---- the picture ------------------------------------------------------------------------------------------------------
local shader, cv, mesh, cap
local rect
local cvLive
M.GRID, M.HALF = 8, true -- waterspeed: the square follows Wes in steps of 8 u (texels: 1 u, LOW 2 u)
local function ready(low)
  if shader == nil then
    local ok, s = pcall(love.graphics.newShader, M.SHADER)
    shader = ok and s or false
    if not ok then M.stats.err = tostring(s) end
  end
  if not shader then return false end
  local N = low and M.N_LOW or M.N
  if not cv or cv:getWidth() ~= N then
    if cv then pcall(cv.release, cv) end
    cv = love.graphics.newCanvas(N, N, { dpiscale = 1 }); cv:setFilter("linear", "linear"); cv:setWrap("clamp", "clamp")
  end
  return true
end
-- waterspeed: is it the LOW preset? Asked anew four times a second (each question made 3 KB of garbage, five parts of the water asked every frame)
local lowT, lowV = -1e9, false
function M.isLow()
  local now = love and love.timer and love.timer.getTime() or 0
  if now - lowT > 0.25 or now < lowT then
    lowT = now
    local ok, low = pcall(function() return require("src.colosseum.plus.road.RoadVista").low() end)
    lowV = ok and low or false
  end
  return lowV
end
M.sources = {} -- functions (f, now, wx, wz, low) that hand bodies / laps in, called every frame
-- before the scene is drawn (hm/HmGround.draw3d, road/RoadPatch.draw3d)
function M.prepare(f)
  rect = nil
  do local SG = require("src.colosseum.plus.water.SeaGlsl1"); SG.frame = SG.frame + 1 end
  if M.OFF or not (f and f.player and love and love.graphics) or require("src.colosseum.plus.water.SeaGlsl1").OFF then return end
  M.low = M.isLow()
  if M.f ~= f or M.rec ~= f.rec then M.f, M.rec = f, f.rec; M.clear(); stX = nil end
  local now = love.timer.getTime()
  n = 0
  stN, stNew = 0, false
  local p = f.player
  for k, fn in pairs(M.sources) do local okS, e = pcall(fn, f, now, p.x, p.z, M.low); if not okS then M.stats.err = k .. ": " .. tostring(e) end end
  for _, b in ipairs(bodies) do if b.x then drawBody(b, now) end end
  local nr = 0
  for i = 1, M.RINGS do
    local q = rings[i]
    local u = (now - q.t) / q.life
    if u > 0 and u < 1 then
      nr = nr + 1
      local r = q.s0 + (q.s1 - q.s0) * (1 - (1 - u) * (1 - u))
      local wd = 1.8 + r * 0.24
      local R = r + wd
      local a = q.a * (1 - u) * min(1, u * 7)
      box(q.x, q.z, R, R, 0, a, q.foam * (1 - u) * (1 - u), a * 0.25, 1, r / R, wd / R)
    end
  end
  local live = n > 0
  M.stats.bodies, M.stats.rings, M.stats.quads = #bodies, nr, n / 6 + stN
  if n == 0 and stN == 0 then drawnLive = true; return end
  if not ready(M.low) then return end
  local g = love.graphics
  local N = cv:getWidth()
  local tx = M.SPAN / N
  local G = M.GRID -- (whole texels: a still ring does not crawl)
  local x0, z0 = floor((p.x - M.SPAN / 2) / G + 0.5) * G, floor((p.z - M.SPAN / 2) / G + 0.5) * G
  local same = x0 == stX and z0 == stZ and stLow == N and cvLive == cv
  M.odd = not M.odd
  if same and (not live and not drawnLive and not stNew and stN == stN0 or live and M.low and M.odd and drawnLive and M.HALF) then -- (LOW: a moving wake every second frame: it lies in the world, not on the screen)
    M._r = M._r or {}; rect = M._r; M.stats.kept = (M.stats.kept or 0) + 1
    return
  end
  stX, stZ, stLow, stN0, drawnLive, cvLive = x0, z0, N, stN, live, cv
  for i = 0, stN - 1 do local k = i * 7; M.lap(st[k + 1], st[k + 2], st[k + 3], st[k + 4], st[k + 5], st[k + 6], st[k + 7]) end
  if not mesh or cap < n then
    if mesh then pcall(mesh.release, mesh) end
    cap = max(1200, floor(n * 1.4)); mesh = g.newMesh(FMT, cap, "triangles", "stream")
  end
  mesh:setVertices(V, 1, n); mesh:setDrawRange(1, n)
  local d0 = g.getStackDepth()
  g.push("all")
  local okD, e = pcall(function()
    g.reset(); g.setCanvas(cv); g.clear(0, 0, 0, 0)
    g.origin(); g.scale(N / M.SPAN, N / M.SPAN); g.translate(-x0, -z0)
    g.setShader(shader); g.setBlendMode("add", "premultiplied"); g.setMeshCullMode("none"); g.setDepthMode(); g.setColor(1, 1, 1, 1)
    g.draw(mesh)
  end)
  while g.getStackDepth() > d0 do g.pop() end
  if not okD then M.stats.err = tostring(e); stX = nil; return end
  M._r = M._r or {}; rect = M._r
  rect[1], rect[2], rect[3], rect[4] = x0, z0, 1 / M.SPAN, tx
  M.stats.draws = M.stats.draws + 1
end
-- the water shaders' uniforms (water/SeaGlsl1.sendLight)
local NONE = { 0, 0, 0, 1 }
function M.send(sh)
  if not sh:hasUniform("wakeRect") then return end
  if rect and cv and not M.OFF then
    sh:send("wakeRect", rect); if sh:hasUniform("wakeTex") then sh:send("wakeTex", cv) end
  else sh:send("wakeRect", NONE) end
end

return M
