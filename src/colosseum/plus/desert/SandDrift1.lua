-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SAND-DIG round 1 (user 2026-12-22: "the sand isn't right looks like floating planes and it wasn't apparent where
-- to click to dig it up, also didn't disappear after digging it up"). -- sanddig1
--
-- DIGGABLE SAND DRIFTS: a + prop with `sandDrift = { w, d, h, lean?, seed?, wind?, shovel? }` (instead of a `piece`) is a
-- SCULPTED SAND MOUND built here from code at run time (nothing from the disc, no file):
--   * a polar grid over an irregular elliptical footprint (w along the prop's local x, d along z), a soft (1 - e^2)^2 profile
--     (zero slope at the rim: it melts into the ground), the crest pushed toward `lean` (+1 = piled against whatever stands
--     on the prop's +x side: a truck's wheels), shallow WIND RIPPLES across the windward slope, and a skirt ring sunk under
--     the ground - every vertex sits on the GROUND UNDER IT (the road's terrain sampler, or the room's floor), so it never
--     floats and never leaves a gap;
--   * on a road it wears the terrain's own SAND detail map with the same road-unit UVs and the segment's own blended sand
--     colour at each vertex (road/Terrain's palette / biome tint, / TerrainTex.MEAN), lit by the road's light set: the
--     mound reads as the ground heaped up;
--   * a SHOVEL stuck in its flank (vertex-coloured wood + steel) = "dig here"; the + object registry's hand icon, the "!"
--     and the green A ("DIG" under the glyph) come from the dig trigger (uxHint { icon = "hand", verb = "DIG" });
--   * collision: circles along the mound's long axis over its body (HmGround.proxy dyn shapes), removed with it.
-- p.dig(propId) (PlusScript, one line): Wes turns to the drift and digs (WesPush34's procedural lean, pumped in a scoop
-- rhythm), sand puffs fly (hm/HmAnim's particle list), the disc's sand gust plays (by reference) on each scoop, then the
-- mound sinks / flattens over M.SINK_S and is hidden; the quest flag the prop's `when` reads goes on in the script, PlusField
-- drops the actor and M.tick drops its colliders. Gone stays gone: the drift is only built while its `when` holds (saved flag).
-- (The TYPE PUZZLE sand things - puzzle/TypePuzzle `sand_mound` / `sand_drift` - are MODELS+ r4's surfaces, modelsplus/MpGym4.)

local M = {}
M.ON = true
M.DIG_S = 1.5          -- s of digging (scoops)
M.SCOOPS = 3
M.SINK_S = 0.75        -- s the mound takes to sink away after the last scoop
M.SOUND = 1136         -- the disc's sandstorm gust (by reference: road/desert's battle sandstorm sound)
M.RINGS, M.SEGS = 12, 44
M.SKIRT = 1.10         -- the sunk ring's radius (share of the rim)
M.SINK = 0.9           -- u the skirt ring sits under the ground
M.stats = { built = 0, digs = 0, hidden = 0, colliders = 0, fails = 0, wraps = 0, journal = 0 }
M.state = { digs = {}, gone = {} }

local sin, cos, sqrt, floor, abs, max, min, pi = math.sin, math.cos, math.sqrt, math.floor, math.abs, math.max, math.min, math.pi

local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ sanddig1: %s", s) end) end

-- ---- the shape (pure; tests) -------------------------------------------------------------------------------------------
local function hash(i, seed)
  local h = (i * 73856093 + (seed or 1) * 19349663) % 2147483647
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
-- smooth periodic noise around the outline: 0..1 over angle a (6 lobes)
local function lobe(a, seed)
  local n = 6
  local u = (a / (2 * pi)) * n
  local i = floor(u)
  local t = u - i
  t = t * t * (3 - 2 * t)
  local v0, v1 = hash(i % n, seed), hash((i + 1) % n, seed)
  return v0 + (v1 - v0) * t
end
M.lobe = lobe

-- a drift's parameters with defaults
function M.params(sd)
  sd = type(sd) == "table" and sd or {}
  return { w = tonumber(sd.w) or 30, d = tonumber(sd.d) or 18, h = tonumber(sd.h) or 6, lean = tonumber(sd.lean) or 0,
    seed = tonumber(sd.seed) or 7, wind = tonumber(sd.wind) or 35, ripple = tonumber(sd.ripple) or 0.07,
    shovel = sd.shovel ~= false }
end

-- the rim radius share at angle a (irregular outline: 0.84 .. 1.06)
function M.rim(P, a) return 0.84 + 0.22 * lobe(a, P.seed) end

-- the mound's own height (above the ground) at local (x, z); 0 outside the rim. s = the dig's sink (1 = whole, 0 = gone)
function M.height(P, x, z, s)
  s = s or 1
  local a = math.atan2(z / (P.d / 2), x / (P.w / 2))
  local rx, rz = x / (P.w / 2), z / (P.d / 2)
  local e = sqrt(rx * rx + rz * rz) / M.rim(P, a % (2 * pi))
  if e >= 1 then return 0 end
  local prof = (1 - e * e)
  prof = prof ^ 1.35 -- (a heaped drift: fuller flanks than a smooth hill, still zero slope at the rim)
  -- the crest toward the lean side (piled against something), the far side long and low
  local lean = 1 + P.lean * 0.38 * rx
  local hh = P.h * prof * max(0.35, lean)
  -- wind ripples across the windward slope (fade at crest and rim)
  local wr = math.rad(P.wind)
  local along = x * cos(wr) + z * sin(wr)
  hh = hh + P.h * P.ripple * sin(along * 1.25 + P.seed) * (e * (1 - e) * 4) * (along < 0 and 1 or 0.45)
  return max(0, hh * s)
end

-- the mound's body as collider circles in LOCAL units: { { x, z, r } } (the long axis, the part over ~0.3 h)
function M.circles(P)
  local out = {}
  local long = max(P.w, P.d)
  local short = min(P.w, P.d)
  local n = max(1, floor(long / short + 0.5))
  local r = short * 0.36
  for i = 1, n do
    local t = n == 1 and 0 or ((i - 1) / (n - 1) - 0.5)
    local c = t * (long - short * 0.8)
    if P.w >= P.d then out[#out + 1] = { c, 0, r } else out[#out + 1] = { 0, c, r } end
  end
  return out
end

-- the vertex buffer (HmModels' 12-number layout: x y z, u v, r g b a, nx ny nz) of a mound in LOCAL space.
-- env: ground(lx, lz) -> the ground's height under a local point RELATIVE to the actor's base (0 = flat), uv(lx, lz) -> u, v,
-- col(lx, lz, k) -> r, g, b (0..255; k = height share 0..1); s = sink share
function M.mound(P, env, s)
  env = env or {}
  local ground = env.ground or function() return 0 end
  local uvOf = env.uv or function(x, z) return x / 128, z / 128 end
  local colOf = env.col or function(_, _, k) local l = 0.96 + 0.06 * k; return 217 * l, 185 * l, 138 * l end
  local R, S = M.RINGS, M.SEGS
  -- ring radii shares: 0 .. 1 (rim) and the sunk skirt
  local rings = {}
  for i = 0, R do rings[#rings + 1] = (i / R) ^ 0.8 end
  rings[#rings + 1] = M.SKIRT
  local pts = {} -- [ring][seg] = { x, y, z, nx, ny, nz }
  local function hAt(x, z) return ground(x, z) + M.height(P, x, z, s) end
  for ri, t in ipairs(rings) do
    pts[ri] = {}
    for si = 0, S - 1 do
      local a = si / S * 2 * pi
      local rr = M.rim(P, a) * t
      local x, z = cos(a) * rr * P.w / 2, sin(a) * rr * P.d / 2
      local y
      if t > 1 then y = ground(x, z) - M.SINK else y = hAt(x, z) end
      local e = 0.6
      local nx, ny, nz = hAt(x - e, z) - hAt(x + e, z), 2 * e, hAt(x, z - e) - hAt(x, z + e)
      local l = sqrt(nx * nx + ny * ny + nz * nz)
      pts[ri][si] = { x, y, z, nx / l, ny / l, nz / l, t }
    end
  end
  local B = { v = {}, n = 0 }
  local v = B.v
  local hmax = max(0.001, P.h * (s or 1))
  local function put(p)
    local n = B.n
    local u, w = uvOf(p[1], p[3])
    local k = min(1, max(0, (p[2] - ground(p[1], p[3])) / hmax))
    local r, g, b = colOf(p[1], p[3], k)
    v[n + 1], v[n + 2], v[n + 3] = p[1], p[2], p[3]
    v[n + 4], v[n + 5] = u, w
    v[n + 6], v[n + 7], v[n + 8], v[n + 9] = r, g, b, 255
    v[n + 10], v[n + 11], v[n + 12] = p[4], p[5], p[6]
    B.n = n + 12
  end
  -- the cap (ring 1 is the centre point repeated)
  for ri = 1, #rings - 1 do
    for si = 0, S - 1 do
      local s2 = (si + 1) % S
      local a, b, c, d = pts[ri][si], pts[ri][s2], pts[ri + 1][si], pts[ri + 1][s2]
      if ri > 1 then put(a); put(c); put(b) end
      put(b); put(c); put(d)
    end
  end
  return B
end

-- a SHOVEL stuck in the flank (local space; vertex colours): handle (wood), grip, blade (steel) -> appended to B
function M.shovel(P, B, ground, s)
  local HM = require("src.colosseum.plus.hm.HmModels")
  -- the spot: on the long side, 55% out, where the slope is
  local a = 0.35 * pi
  local rr = 0.55 * M.rim(P, a)
  local x, z = cos(a) * rr * P.w / 2, sin(a) * rr * P.d / 2
  local y0 = ground(x, z) + M.height(P, x, z, s)
  local sub = {}
  local tmp = HM.buf()
  -- built upright at the origin, then leaned 18 deg and moved
  HM.box(tmp, 0, 0, -2.2, 0.2, 1.5, 0.18, { 168, 172, 178 }, 0)     -- blade (half in the sand)
  HM.box(tmp, 0, 0, 0.2, 0.9, 0.5, 0.3, { 120, 124, 130 }, 0)      -- socket
  HM.prism(tmp, 0, 0, 0.9, 9.5, 0.32, 0.28, { 150, 108, 66 }, 6)   -- handle
  HM.box(tmp, 0, 0, 9.5, 10.1, 1.1, 0.28, { 70, 52, 36 }, 0)       -- grip
  local lean = math.rad(18)
  local cl, sl = cos(lean), sin(lean)
  local ca, sa = cos(a + pi / 2), sin(a + pi / 2)
  local vv = tmp.v
  for i = 1, tmp.n, 12 do
    local px, py, pz = vv[i], vv[i + 1], vv[i + 2]
    local nx, ny, nz = vv[i + 9], vv[i + 10], vv[i + 11]
    -- lean about local x (tilt toward -z), then turn to the spot's tangent
    local qy, qz = py * cl - pz * sl, py * sl + pz * cl
    local my, mz = ny * cl - nz * sl, ny * sl + nz * cl
    local wx, wz = px * ca - qz * sa, px * sa + qz * ca
    local nwx, nwz = nx * ca - mz * sa, nx * sa + mz * ca
    vv[i], vv[i + 1], vv[i + 2] = x + wx, y0 + qy, z + wz
    vv[i + 9], vv[i + 10], vv[i + 11] = nwx, my, nwz
  end
  sub.v, sub.n = vv, tmp.n
  return sub
end

-- ---- the field model --------------------------------------------------------------------------------------------------
local function roadState(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and st.isSegment then return st end
  return nil
end

-- the ground under a world point: the road terrain (sampler, else the segment's own height) or the room's floor
function M.groundAt(f, x, z, yHint)
  local st = roadState(f)
  if st then
    local okS, y = pcall(function() return st.coll:sample(x, z) end)
    if okS and type(y) == "number" then return y end
    if st.seg and st.seg.height then local okH, h = pcall(st.seg.height, x, z); if okH and type(h) == "number" then return h end end
  end
  local c = f and f.coll
  if c and c.floorAt then
    local okF, y = pcall(c.floorAt, c, x, z, (yHint or 0) + 30, 60)
    if okF and type(y) == "number" then return y end
  end
  return yHint
end

-- the road's sand colour at a world point (Terrain.mesh's palette path for kind sand), 0..255 / TerrainTex.MEAN
local function sandColour(st, x, z)
  local T = require("src.colosseum.plus.road.Terrain")
  local TT = require("src.colosseum.plus.road.TerrainTex")
  local seg = st and st.seg
  local k = T.KIND.sand
  local p = (seg and seg.tint and seg.tint[k]) or T.COLOURS[k]
  if seg and seg.biomeTint then local ok, q = pcall(seg.biomeTint, k, x, z, p); if ok and type(q) == "table" then p = q end end
  -- a drift is SAND: where the biome paints the ground green (grass land) or grey, the drift keeps the desert's sand
  if not (p[1] > p[2] and p[2] > p[3] and p[1] - p[3] > 40) then p = T.COLOURS[k] end
  local inv = 1 / TT.MEAN
  return p[1] * inv, p[2] * inv, p[3] * inv
end
M.sandColour = sandColour

-- the model of one drift prop e (world record: x, z, f) for field f -> m | nil, why
function M.model(f, e, sink)
  f._sandModels = (f._sandModels and f._sandModelsRec == f.rec) and f._sandModels or {}
  f._sandModelsRec = f.rec
  local ck = tostring(e.id) .. "@" .. tostring(e.x) .. "," .. tostring(e.z) .. "/" .. tostring(sink or 1)
  if f._sandModels[ck] then return f._sandModels[ck] end
  local m, why = M.build(f, e, sink)
  if m then f._sandModels[ck] = m end
  return m, why
end

function M.build(f, e, sink)
  local P = M.params(e.sandDrift)
  local st = roadState(f)
  local base = M.groundAt(f, e.x, e.z, e.y or 0)
  if type(base) ~= "number" then return nil, "ground not ready" end
  local r = math.rad(e.f or 0)
  local c, s = cos(r), sin(r)
  local function toWorld(lx, lz) return e.x + c * lx + s * lz, e.z - s * lx + c * lz end
  local gcache = {}
  local function ground(lx, lz)
    local key = floor(lx * 4 + 0.5) .. ":" .. floor(lz * 4 + 0.5)
    local g = gcache[key]
    if g then return g end
    local wx, wz = toWorld(lx, lz)
    g = (M.groundAt(f, wx, wz, base) or base) - base
    gcache[key] = g
    return g
  end
  local TT = require("src.colosseum.plus.road.TerrainTex")
  local fr = st and st.frame
  local U = require("src.colosseum.plus.polish.FloorTex2").units(TT, 1) -- cpfloor2 (was TT.UV_UNITS_K[1]: the picture's own span)
  local function uv(lx, lz)
    local wx, wz = toWorld(lx, lz)
    if fr then wx, wz = fr:toLocal(wx, wz) end
    return wx / U, wz / U
  end
  local col
  if st then
    local cr, cg, cb = sandColour(st, e.x, e.z)
    col = function(_, _, k) local l = 0.84 + 0.22 * k; return min(255, cr * l), min(255, cg * l), min(255, cb * l) end
  else
    local TTm = 1 / TT.MEAN
    col = function(_, _, k) local l = (0.95 + 0.07 * k) * TTm; return min(255, 217 * l), min(255, 185 * l), min(255, 138 * l) end
  end
  local B = M.mound(P, { ground = ground, uv = uv, col = col }, sink or 1)
  local meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, texture = { name = TT.NAMES[1], wrapS = 1, wrapT = 1 } } }
  if P.shovel and (sink or 1) > 0.6 then
    local okS, sh = pcall(M.shovel, P, nil, ground, sink or 1)
    if okS and sh then meshes[#meshes + 1] = { verts = sh.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } end
  end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = meshes }, function(tex) return tex.name end)
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local ok, mesh = pcall(CmdlMesh.fromBytes, bytes, TT.cache())
  if not ok or not mesh then M.stats.fails = M.stats.fails + 1; return nil, "mesh: " .. tostring(mesh) end
  local HM = require("src.colosseum.plus.hm.HmModels")
  local w2, d2 = P.w / 2 * 1.1, P.d / 2 * 1.1
  local lights = (st and st.light and st.light.lights) or HM.LIGHTS
  M.stats.built = M.stats.built + 1
  return { rec = { file = "plus_sand:" .. tostring(e.id), name = "plus_sand:" .. tostring(e.id), archive = "plus", plus = true,
    bmin = { -w2, -2, -d2 }, bmax = { w2, P.h + 2, d2 }, lights = lights }, mesh = mesh, clips = {}, speeds = {}, sandDrift = true, base = base }
end

-- ---- PlusField's modelFor (wrapped once) -------------------------------------------------------------------------------
function M.install()
  if M._installed then return true end
  local okP, PF = pcall(require, "src.colosseum.plus.PlusField")
  if not (okP and type(PF) == "table" and PF.modelFor) then return false end
  M._installed = true
  local o = PF.modelFor
  M.origModelFor = o
  PF.modelFor = function(self, f, e, ...)
    if M.ON and type(e) == "table" and type(e.sandDrift) == "table" then
      local okM, m, why = pcall(M.model, f, e)
      if okM and m then return m, nil end
      return nil, nil, "sand drift: " .. tostring(okM and why or m)
    end
    return o(self, f, e, ...)
  end
  -- the journal: "Sand drifts left: N"
  pcall(M.installJournal)
  M.stats.wraps = M.stats.wraps + 1
  return true
end

-- ---- per frame (PlusBoot.update, one line) ------------------------------------------------------------------------------
local function collOf(f)
  local c = f and f.coll
  if not c then return nil end
  if c.setDyn then return c end
  local G = require("src.colosseum.plus.hm.HmGround")
  f.coll = G.proxy(c)
  return f.coll
end

function M.tick(session, f, dt)
  if not M.ON then return end
  M.install()
  if not (f and f.npcs) then return end
  dt = dt or 0
  local st = M.state
  if st.f ~= f or st.rec ~= f.rec then
    -- a new room: the old room's colliders went with its collision object
    st.f, st.rec, st.coll, st.dyn = f, f.rec, nil, {}
  end
  local want = {}
  local rs = roadState(f)
  for _, a in ipairs(f.npcs) do
    local e = a.plus
    if e and a.plusKind == "props" and type(e.sandDrift) == "table" then
      a.noMerge = true
      a.radius = 0
      if a.m and a.m.base and abs((a.y or 0) - a.m.base) > 0.01 then a.y = a.m.base end
      if rs and rs.light and rs.light.lights and a.m and a.m.rec then a.m.rec.lights = rs.light.lights end
      local d = st.digs[e.id]
      if d then
        d.t = d.t + dt
        local k = d.t <= M.DIG_S and 1 or max(0, 1 - (d.t - M.DIG_S) / M.SINK_S)
        if not rawget(a, "_sdWorld") then
          rawset(a, "_sdWorld", true)
          local w0 = a.world
          rawset(a, "world", function(self)
            local w = w0(self)
            local dd = M.state.digs[e.id]
            local kk = dd and dd.k or 1
            local sx = 1 + (1 - kk) * 0.12
            w[1], w[3], w[9], w[11] = w[1] * sx, w[3] * sx, w[9] * sx, w[11] * sx
            w[2], w[6], w[10] = w[2] * kk, w[6] * kk, w[10] * kk
            w[8] = w[8] - (1 - kk) * 0.6
            return w
          end)
        end
        d.k = k
        if k <= 0 then a.hidden = true; M.stats.hidden = M.stats.hidden + 1 end
      end
      if not a.hidden then
        local P = M.params(e.sandDrift)
        local r = math.rad(a.facing or 0)
        local c, s = cos(r), sin(r)
        local k = d and d.k or 1
        if k > 0.3 then
          for i, cc in ipairs(M.circles(P)) do
            want[("sand_%s_%d"):format(e.id, i)] = { x = a.x + c * cc[1] + s * cc[2], z = a.z - s * cc[1] + c * cc[2], r = cc[3] * k }
          end
        end
      end
    end
  end
  local coll = (next(want) or next(st.dyn or {})) and collOf(f) or nil
  if coll then
    if coll ~= st.coll then st.coll = coll; st.dyn = {} end
    for id in pairs(st.dyn) do if not want[id] then coll:setDyn(id, nil); st.dyn[id] = nil end end
    for id, sh in pairs(want) do coll:setDyn(id, sh); st.dyn[id] = sh end
    M.stats.colliders = 0
    for _ in pairs(st.dyn) do M.stats.colliders = M.stats.colliders + 1 end
  end
  -- the dig's own motion (Wes's lean pumped per scoop) and its sand puffs
  local dig = st.active
  if dig and dig.f == f then M.stepDig(dig, f, dt) elseif dig then M.endDig(dig) end
end

-- ---- the dig --------------------------------------------------------------------------------------------------------------
local function actorOf(f, id)
  for _, a in ipairs(f and f.npcs or {}) do if a.plusId == id and a.plus and a.plus.sandDrift then return a end end
  return nil
end
M.actorOf = actorOf

function M.startDig(f, id)
  local a = actorOf(f, id)
  local p = f and f.player
  M.stats.digs = M.stats.digs + 1
  local d = { f = f, id = id, t = 0, k = 1, a = a, scoop = 0 }
  M.state.digs[id] = d
  M.state.active = d
  if a and p then
    p.facing = math.deg(math.atan2(a.x - p.x, a.z - p.z))
    d.at = { a.x, (a.m and a.m.base) or a.y, a.z }
    d.P = M.params(a.plus.sandDrift)
  end
  -- Wes's lean (WesPush34: arms forward, body bent: the shovel's push)
  pcall(function()
    local WP = require("src.colosseum.plus.hm.WesPush34")
    local FA = require("src.colosseum.field.FieldActor")
    local idx = FA.roleClip(p.m, type(p.crow) == "table" and p.crow or nil, "idle")
    d.pose = WP.prepare(p, FA.clip(p.m, idx) or nil) and true or false
  end)
  -- the particle list (hm/HmAnim draws it over any room)
  pcall(function()
    local Anim = require("src.colosseum.plus.hm.HmAnim")
    local an = Anim.start(f, nil, d.at or { p.x, p.y, p.z }, "push")
    an.hit = true
    an.parts = {}
    d.anim = an
  end)
  log(("dig %s (actor %s)"):format(tostring(id), tostring(a ~= nil)))
  return d
end

local seed = 1
local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end

local function puff(d, n, big)
  local an = d.anim
  local at = d.at
  if not (an and at) then return end
  local P = d.P or M.params(nil)
  local p = d.f.player
  -- from the near flank (between Wes and the crest)
  local dx, dz = (p and p.x or at[1]) - at[1], (p and p.z or at[3]) - at[3]
  local l = sqrt(dx * dx + dz * dz)
  if l < 1e-3 then dx, dz, l = 1, 0, 1 end
  dx, dz = dx / l, dz / l
  local cx, cz = at[1] + dx * min(P.w, P.d) * 0.3, at[3] + dz * min(P.w, P.d) * 0.3
  for i = 1, n do
    local ang = rnd() * 2 * pi
    local sp = 18 + rnd() * 26
    -- grains thrown up and away from Wes, dust rolling low
    an.parts[#an.parts + 1] = { x = cx + (rnd() - 0.5) * 6, y = at[2] + 1 + rnd() * P.h * 0.5, z = cz + (rnd() - 0.5) * 6,
      vx = cos(ang) * sp * 0.5 - dx * sp * 0.6, vy = 36 + rnd() * 34, vz = sin(ang) * sp * 0.5 - dz * sp * 0.6, s = 0.9 + rnd() * 0.9,
      c = (rnd() < 0.5) and { 0.86, 0.74, 0.55 } or { 0.74, 0.6, 0.42 }, life = 0.7 + rnd() * 0.4 }
  end
  for i = 1, big and 6 or 2 do
    local ang = rnd() * 2 * pi
    an.parts[#an.parts + 1] = { x = cx + cos(ang) * 4, y = at[2] + 1.5, z = cz + sin(ang) * 4, vx = cos(ang) * (16 + rnd() * 14), vy = 5 + rnd() * 6,
      vz = sin(ang) * (16 + rnd() * 14), s = 2.6 + rnd() * 2, c = { 0.88, 0.8, 0.64 }, life = 0.7 + rnd() * 0.4, dust = true }
  end
  if #an.parts > 300 then for _ = 1, #an.parts - 300 do table.remove(an.parts, 1) end end
end

function M.stepDig(d, f, dt)
  local WP = package.loaded["src.colosseum.plus.hm.WesPush34"]
  local per = M.DIG_S / M.SCOOPS
  if d.t <= M.DIG_S then
    -- a scoop: lean in, then back (|sin|), puffs at each scoop's bottom
    local ph = (d.t % per) / per
    if WP and d.pose then WP.w = 0.35 + 0.65 * sin(ph * pi); WP.step = ph end
    local sc = floor(d.t / per)
    if sc > d.scoop - 1 and ph > 0.45 and d.scoop <= sc then
      d.scoop = sc + 1
      puff(d, 14, false)
      pcall(function() require("src.colosseum.ColosseumAudio").play(M.SOUND, f.cache) end)
    end
  else
    if WP and d.pose then WP.w = max(0, (WP.w or 0) - dt * 4) end
    if not d.collapsed then d.collapsed = true; puff(d, 22, true) end
  end
  -- keep the particle list alive while we dig (HmAnim stops at its own DURATION)
  local Anim = package.loaded["src.colosseum.plus.hm.HmAnim"]
  if Anim and d.anim then
    if Anim.cur ~= d.anim and d.t < M.DIG_S + M.SINK_S then Anim.cur = d.anim end
    d.anim.t = math.min(d.anim.t or 0, 0.2)
  end
  if d.t > M.DIG_S + M.SINK_S + 0.3 then M.endDig(d) end
end

function M.endDig(d)
  local WP = package.loaded["src.colosseum.plus.hm.WesPush34"]
  if WP and d.pose then WP.w = 0 end
  if M.state.active == d then M.state.active = nil end
  local Anim = package.loaded["src.colosseum.plus.hm.HmAnim"]
  if Anim and d.anim and Anim.cur == d.anim then d.anim.t = math.max(d.anim.t or 0, 1.2) end -- its dust fades, then it stops
end

-- ---- the script API (PlusScript, one line): p.dig(propId) - blocks for the dig + sink -----------------------------------
function M.script(p, plusScript, th)
  function p.dig(id)
    if not M.ON then return false end
    local f
    do local B = package.loaded["src.colosseum.plus.PlusBoot"]; local s = B and B.active; local okF, ff = pcall(function() return s.field:field() end); f = okF and ff or nil end
    if not f then return false end
    local d = M.startDig(f, id)
    -- (the dig's clock is stepped in M.tick; the script waits it out)
    if p.wait then p.wait(M.DIG_S + M.SINK_S + 0.15) end
    d.done = true
    return true
  end
  -- drifts still standing of a list of flags (the quest log's count): p.driftsLeft({ "van", "cart" })
  function p.driftsLeft(list)
    local n = 0
    for _, k in ipairs(list or {}) do if not p.flag(k) then n = n + 1 end end
    return n
  end
end

-- ---- the journal: "Sand drifts left: N of M" on quests that list `drifts` (wrapped once) ---------------------------------
M.QUEST_DRIFTS = {
  sq03 = { "sq03.van", "sq03.cart" },
  p2 = { "p2.dug" },
}
function M.leftLine(store, list)
  local n = 0
  for _, k in ipairs(list) do if not store:flag(k) then n = n + 1 end end
  return n, #list
end
function M.installJournal()
  local J = require("src.colosseum.plus.PlusJournal")
  if J._sandDrift1 then return end
  J._sandDrift1 = true
  local o = J.entries
  J.entries = function(c, store, tab, ctx, ...)
    local out = o(c, store, tab, ctx, ...)
    for _, q in ipairs(out or {}) do
      local list = M.QUEST_DRIFTS[q.id]
      local qd = c and c.quests and c.quests[q.id]
      if qd and type(qd.drifts) == "table" then list = qd.drifts end
      if list and q.state ~= "done" and q.state ~= "locked" and store then
        local okL, n, all = pcall(M.leftLine, store, list)
        if okL and n then
          local line = n > 0 and ("Sand drifts left to dig: %d of %d."):format(n, all) or "Every drift is dug out."
          q.hint = q.hint and (q.hint .. " " .. line) or line
          q.driftsLeft = n
          M.stats.journal = M.stats.journal + 1
        end
      end
    end
    return out
  end
end

-- a line for logs / harnesses
function M.describe(f)
  local parts = {}
  for _, a in ipairs(f and f.npcs or {}) do
    if a.plus and a.plus.sandDrift then
      parts[#parts + 1] = ("%s@%.0f,%.1f,%.0f%s%s"):format(tostring(a.plusId), a.x, a.y, a.z, a.hidden and " HIDDEN" or "", a.m and a.m.mesh and "" or " NOMESH")
    end
  end
  local nd = 0
  for _ in pairs(M.state.dyn or {}) do nd = nd + 1 end
  return ("drifts [%s] colliders %d built %d digs %d"):format(table.concat(parts, " "), nd, M.stats.built, M.stats.digs)
end

return M
