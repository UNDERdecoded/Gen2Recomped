-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ NIGHT LIGHTS (lights round 1): at night, windows, lamp posts, lanterns, fires, neon, screens and
-- vehicle lights GIVE LIGHT, sized by the object (COLOSSEUM_PLUS.md 20).
--
-- WHERE night exists in the port: the open road and its outposts / deep desert (road/RoadPatch: the real clock,
-- colosseum_plus/dev/clock.txt with the editor on) and the assembled outdoor + areas (hm/HmGround kind "canyon":
-- Cinderstep, Driftwood, Saltwind Cove, the oasis, the market / canal, the LQ areas - the same clock). Caves keep
-- their lamps lit (a fixed dark-room factor). The disc's own rooms (towns, interiors) have no clock: untouched.
--
-- WHAT it does, per frame (all runtime wrappers installed once by PlusBoot - one "-- lights1" line):
--   Gfx.bind   (start of a field frame): the night factor; the room's emitters (lights/LightTable over the
--              room's + props, the road's decor, kit buildings' lit panes; cached per room); nearest-first
--              selection under the preset's BUDGET;
--   GfxLights.locals: the selected point lights join the room record's point lights (the per-pixel room-light
--              path: surfaces drawn without a light set of their own, e.g. the game's door models);
--   FieldActor.draw: a person / piece / building within a light's reach gets that light as an extra directional
--              light toward the lamp (the classic lit path: up to 3 lights), its strength by distance - Wes
--              walking under a lamp turns warm on the lamp's side;
--   Gfx.finish (before the post chain): the GLOW - additive, depth-tested sprites: the pool of light on the
--              ground (draped on the terrain), the window panes / neon / screen faces, the halo at each light
--              (an outer soft halo for bloom-less presets), flames flicker. Two draw calls.
-- Nothing in vanilla: every wrapper checks that a + room of this session is the one drawn.

local LT = require("src.colosseum.plus.lights.LightTable")

local M = {}
M.OFF = false
M.cur = nil
M.stats = { frames = 0, builds = 0, emitters = 0, sel = 0, pts = 0, sprites = 0, lit = 0, prepMs = 0, drawMs = 0 }
-- per preset: point lights (actor lights + room lights), sprites (glow quads), ground pools, reach (u)
M.BUDGET = {
  low = { pts = 2, sprites = 48, pools = 12, far = 1100, outer = true },
  medium = { pts = 4, sprites = 110, pools = 28, far = 1600, outer = true },
  high = { pts = 6, sprites = 200, pools = 48, far = 2200, outer = false },
}
M.CAVE_K = 0.85 -- caves: their lamps are lit all day
M.REBUILD_S = 2.0

-- ---- the clock: how much "night" a minute of the day is (0 day .. 1 night) --------------------------
-- lamps come on through dusk (17:10 -> 19:10) and go off through dawn (05:00 -> 06:40), road/RoadPatch's phases
function M.nightOf(minute)
  minute = (minute or 720) % 1440
  if minute < 300 then return 1 end
  if minute < 400 then return 1 - (minute - 300) / 100 end
  if minute < 1030 then return 0 end
  if minute < 1150 then return (minute - 1030) / 120 end
  return 1
end

local function clockK()
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  if not (RP and RP.clockMinutes) then return 0 end
  local ok, m = pcall(RP.clockMinutes)
  return M.nightOf(ok and m or 720)
end

-- the night factor of the room f shows -> k, where ("road" | "area" | "cave" | nil)
function M.roomNight(f)
  if not f or not f.rec then return 0 end
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and st.rec == f.rec then return clockK(), "road" end
  local G = package.loaded["src.colosseum.plus.hm.HmGround"]
  local gs = G and G.state
  if gs and gs.f == f and gs.rec == f.rec and gs.def then
    local kind = gs.def.kind
    local ph = gs.light and gs.light.phase
    if kind == "canyon" and ph ~= "indoor" then return clockK(), "area" end
    if kind == "cave" then return M.CAVE_K, "cave" end
  end
  return 0
end

-- ---- the room's emitters --------------------------------------------------------------------------------
local localCache = setmetatable({}, { __mode = "k" }) -- model -> model-space emitter list

local function modelEmitters(a)
  local m = a and a.m
  if not (m and m.rec) then return nil end
  local hit = localCache[m]
  if hit ~= nil then return hit or nil end
  local list = {}
  local pc = m.piece
  local ref = a.pieceRef or (a.plus and a.plus.piece) or m.rec.piece
  local def = pc and pc.def
  local info = pc and pc.info
  local bmin = (info and info.bmin) or m.rec.bmin
  local bmax = (info and info.bmax) or m.rec.bmax
  if m.lightPanes and #m.lightPanes > 0 then
    for _, e in ipairs(LT.windowEmitters(m.lightPanes, bmin, bmax)) do e.ref = ref; list[#list + 1] = e end
  end
  if ref or def then
    local rec = LT.recordFor(ref, def)
    if rec and bmin and bmax then
      for _, e in ipairs(LT.emitters(rec, bmin, bmax)) do e.ref = ref; list[#list + 1] = e end
    end
  end
  localCache[m] = (#list > 0) and list or false
  return #list > 0 and list or nil
end
M._modelEmitters = modelEmitters

-- model space -> world (FieldActor.world: T(x, y, z) * Ry(facing))
local function toWorld(a, x, y, z)
  local r = math.rad(a.facing or 0)
  local c, s = math.cos(r), math.sin(r)
  return a.x + c * x + s * z, a.y + y, a.z - s * x + c * z
end

local function heightFn(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and st.coll and st.coll.sample then
    return function(x, z, y0) local ok, y = pcall(st.coll.sample, st.coll, x, z); return ok and y or y0 end
  end
  local c = f.coll
  if c and c.floorAt then
    return function(x, z, y0) local ok, y = pcall(c.floorAt, c, x, z, y0 + 30, 80); return (ok and y) or y0 end
  end
  return function(_, _, y0) return y0 end
end

-- a pool of light draped on the ground: (n+1)^2 heights around (x, z), radius r
local POOL_N = 3
M.DRAPES_PER_FRAME = 6
M.POOL_A = 0.5 -- the ground pool's strength (x the light's intensity x night)
M.POOL_BIAS = 0.0002 -- clip-space depth bias of the ground pools (~1 u at 150 u, ~4 u at 300 u)
local function drape(hf, x, z, r, y0)
  local g = {}
  for j = 0, POOL_N do
    for i = 0, POOL_N do
      local px, pz = x + (i / POOL_N * 2 - 1) * r, z + (j / POOL_N * 2 - 1) * r
      -- (never under the piece's own floor: an outpost's flat pad stands over the terrain the road samples)
      g[#g + 1] = { px, math.max(hf(px, pz, y0) or y0, y0) + 0.8, pz }
    end
  end
  return g
end

local function actorsOf(f)
  local list = {}
  for _, a in ipairs(f.npcs or {}) do list[#list + 1] = a end
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f then for _, a in ipairs(st.decor or {}) do list[#list + 1] = a end end
  return list
end

local function extraRoom(f)
  local okR, R = pcall(require, "src.colosseum.plus.lights.LightRooms")
  local id = f.rec and f.rec.name
  return okR and type(R) == "table" and id and R[id] or nil
end

-- every emitter of the room in world space
local function now() return love and love.timer and love.timer.getTime() or os.clock() end
M.NO_OFF = {}
local placed = setmetatable({}, { __mode = "k" }) -- actor -> { x, y, z, facing, m, list } (an unmoved actor's lights are kept)
function M.build(f)
  local t0 = now()
  local all = {}
  local hf = heightFn(f)
  local seen = 0
  local extra = extraRoom(f)
  local off = extra and extra.off or M.NO_OFF
  for _, a in ipairs(actorsOf(f)) do
    local list = a.m and a.m.piece and modelEmitters(a)
    seen = seen + 1
    local pc = placed[a]
    if list and pc and pc.x == a.x and pc.y == a.y and pc.z == a.z and pc.facing == a.facing and pc.m == a.m and pc.off == off then
      for _, w in ipairs(pc.list) do all[#all + 1] = w end
      list = nil
    end
    if list and not off[a.pieceRef or (a.plus and a.plus.piece) or ""] and not (a.plus and off[a.plus.id or ""]) then
      local mine = {}
      placed[a] = { x = a.x, y = a.y, z = a.z, facing = a.facing, m = a.m, off = off, list = mine }
      for _, e in ipairs(list) do
        local wx, wy, wz = toWorld(a, e.x, e.y, e.z)
        local w = { kind = e.kind, ref = e.ref, actor = a, wx = wx, wy = wy, wz = wz, r = e.r, i = e.i, col = e.col, halo = e.halo,
          flick = e.flick, ph = (wx * 0.013 + wz * 0.029) % 6.283, gy = a.y }
        if e.pool and e.pool > 0 then w.pool = e.pool; w.drape = { hf, wx, wz, e.pool, a.y } end -- (draped when first drawn: M.DRAPES_PER_FRAME)
        if e.panel then
          w.panel = {}
          for k, p in ipairs(e.panel) do w.panel[k] = { toWorld(a, p[1], p[2], p[3]) } end
        end
        if e.panes then
          w.panes = {}
          for _, q in ipairs(e.panes) do
            local n = q.n or { 0, 0, 1 }
            local wq = {}
            for k = 1, 4 do wq[k] = { toWorld(a, q[k][1] + n[1] * 0.35, q[k][2], q[k][3] + n[3] * 0.35) } end
            w.panes[#w.panes + 1] = wq
          end
        end
        if e.fwd then
          local r = math.rad(a.facing or 0)
          local c, s = math.cos(r), math.sin(r)
          local fx, fz = c * e.fwd[1] + s * e.fwd[2], -s * e.fwd[1] + c * e.fwd[2]
          w.fwd = { fx, fz }
          if w.drape then w.drape = { hf, wx + fx * e.pool * 0.8, wz + fz * e.pool * 0.8, e.pool, a.y } end
        end
        all[#all + 1] = w
        mine[#mine + 1] = w
      end
    end
  end
  -- the room's own extra lights (lights/LightRooms: { add = { { x, y, z, kind, r?, col? } } })
  for _, x in ipairs(extra and extra.add or {}) do
    local K = LT.KINDS[x.kind or "lamp"] or LT.KINDS.lamp
    local r = x.r or K.rMin * 1.5
    local w = { kind = x.kind or "lamp", ref = "room", wx = x[1], wy = x[2], wz = x[3], r = r, i = x.i or K.i, col = x.col or K.col,
      halo = x.halo or K.haloMin * 1.4, flick = x.flick or K.flick, ph = (x[1] * 0.013) % 6.283, gy = x.gy or (x[2] - 20) }
    w.pool = r * K.poolK; w.drape = { hf, x[1], x[3], w.pool, w.gy }
    all[#all + 1] = w
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.emitters = #all
  M.stats.buildMs = (now() - t0) * 1000
  M.stats.buildMax = math.max(M.stats.buildMax or 0, M.stats.buildMs)
  return all, seen
end

-- ---- per frame -----------------------------------------------------------------------------------------
local function budget()
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  local eff = okG and Gfx.eff and Gfx.eff() or {}
  local p = eff.preset
  local b = M.BUDGET[p] or (p == "custom" and M.BUDGET.medium) or M.BUDGET.medium
  local phone = okG and Gfx.caps and Gfx.caps().phone
  if phone then b = M.BUDGET.low end
  return b, p
end
M.budget = budget


-- start of a field frame (Gfx.bind wrapper)
function M.prepare(f)
  M.cur = nil
  if M.OFF or not M.session then return end
  local k, where = M.roomNight(f)
  if k <= 0.01 or not where then
    if M.cache and M.cache.f == f then M.cache.k = 0 end
    return
  end
  local t0 = now()
  local c = M.cache
  local na = #(f.npcs or {})
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  local nd = (st and st.f == f and st.decor) and #st.decor or 0
  if not c or c.f ~= f or c.rec ~= f.rec or c.na ~= na or c.nd ~= nd or (t0 - c.t) > M.REBUILD_S then
    local all = M.build(f)
    c = { f = f, rec = f.rec, na = na, nd = nd, t = t0, all = all }
    M.cache = c
  end
  local b = budget()
  local cur = { f = f, k = k, where = where, all = c.all, b = b, t = now(), litActors = {}, frame = M.stats.frames }
  if where == "road" and st and st.light and st.light.lights then
    cur.propSet = M.nightSet(st.light.lights, k)
    cur.propSetO = M.nightSet(st.light.lights, k, M.PROP_LIFT * 1.25)
  end
  -- nearest first around the camera's target
  local fx = f.camTarget and f.camTarget[1] or (f.player and f.player.x) or 0
  local fz = f.camTarget and f.camTarget[3] or (f.player and f.player.z) or 0
  local far2 = b.far * b.far
  local sel = {}
  for _, e in ipairs(c.all) do
    if not (e.actor and e.actor.hidden) then
      local d2 = (e.wx - fx) ^ 2 + (e.wz - fz) ^ 2
      if d2 < far2 then e.d2 = d2; sel[#sel + 1] = e end
    end
  end
  table.sort(sel, function(a, b2) return a.d2 < b2.d2 end)
  cur.sel = sel
  -- flicker
  local tt = cur.t
  for _, e in ipairs(sel) do e.fl = LT.flicker(e.flick, tt, e.ph) end
  -- the point lights: the strongest at the focus (intensity x reach / distance), the preset's count
  local cand = {}
  for i = 1, math.min(#sel, 24) do
    local e = sel[i]
    local d = math.sqrt(e.d2)
    if d < e.r * 1.6 then cand[#cand + 1] = { e = e, w = e.i * e.r / math.max(20, d) } end
  end
  table.sort(cand, function(a, b2) return a.w > b2.w end)
  local pts = {}
  for i = 1, math.min(b.pts, #cand) do
    local e = cand[i].e
    local s = e.i * k * (e.fl or 1)
    pts[#pts + 1] = { e.wx, e.wy, e.wz, e.col[1] * s, e.col[2] * s, e.col[3] * s, k = { 1, 0, 9 / (e.r * e.r) }, plusNight = true, e = e }
  end
  cur.pts = pts
  -- the actors in reach of a point light: up to two extra lights each (FieldActor.draw wrapper)
  local nLit = 0
  if #pts > 0 then
    local list = actorsOf(f)
    if f.player then list[#list + 1] = f.player end
    if f.partner then list[#list + 1] = f.partner end
    for _, a in ipairs(list) do
      if a.x and not a.hidden and not a.merged then
        local best
        for _, p in ipairs(pts) do
          local e = p.e
          if e.actor ~= a then
            local ay = (a.y or 0) + math.max(4, (a.height or 12) * 0.5)
            local dx, dy, dz = e.wx - a.x, e.wy - ay, e.wz - a.z
            local d = math.sqrt(dx * dx + dy * dy + dz * dz)
            if d < e.r then
              local att = (1 - d / e.r) ^ 2 * e.i * k * (e.fl or 1)
              if att > 0.03 then
                local n = math.max(1e-3, d)
                local L = { dx / n, dy / n, dz / n, e.col[1] * att, e.col[2] * att, e.col[3] * att, w = att }
                if not best then best = { L } else best[#best + 1] = L end
              end
            end
          end
        end
        if best then
          table.sort(best, function(x, y) return x.w > y.w end)
          cur.litActors[a] = best
          nLit = nLit + 1
        end
      end
    end
  end
  cur.nLitActors = nLit
  M.cur = cur
  M.stats.frames = M.stats.frames + 1
  M.stats.sel, M.stats.pts, M.stats.lit = #sel, #pts, nLit
  M.stats.prepMs = (now() - t0) * 1000
end

-- ---- the night LOOK of what has no clock light of its own ---------------------------------------------
-- The road lights its terrain and decor with the clock (road/RoadDecor.light), but the road's + PROPS and kit
-- BUILDINGS (f.npcs, mostly baked by road/RoadMerge) draw unlit - their daylight vertex colours at midnight -
-- and the PEOPLE keep the disc's character light sets: at night both read as day. Tonight (k > 0) only:
--   * unlit road props: the clock's set, lifted (PROP_LIFT) so a street stays readable, blended from "unlit"
--     (ambient 1) at k = 0 to the clock's set at k = 1 - no pop at dusk;
--   * people (FieldActor with a character row / a skinned mesh): their own set dimmed and cooled (CHAR_DIM).
M.PROP_LIFT = 1.55
M.CHAR_DIM = { 0.70, 0.74, 0.86 } -- r, g, b multipliers at k = 1
M.LAMP_AMB = 0.55 -- a lamp's share on a lit actor's ambient
M.LAMP_DIR = 1.4  -- and on its light nearest the lamp's direction
local function lerp(a, b, u) return a + (b - a) * u end
function M.nightSet(clock, k, lift)
  lift = lift or M.PROP_LIFT
  local amb = clock and clock.amb or { 0.16, 0.17, 0.24 }
  local sun = clock and clock.inf and clock.inf[1]
  local out = { amb = { lerp(1, math.min(1, amb[1] * lift), k), lerp(1, math.min(1, amb[2] * lift), k), lerp(1, math.min(1, amb[3] * lift), k) }, inf = {} }
  if sun then out.inf[1] = { sun[1], sun[2], sun[3], sun[4] * lift * k, sun[5] * lift * k, sun[6] * lift * k } end
  return out
end
function M.dimSet(base, k)
  local d = M.CHAR_DIM
  local m1, m2, m3 = lerp(1, d[1], k), lerp(1, d[2], k), lerp(1, d[3], k)
  local amb = base.amb or { 0.3, 0.3, 0.3 }
  local out = { amb = { amb[1] * m1, amb[2] * m2, amb[3] * m3 }, inf = {} }
  for i, l in ipairs(base.inf or {}) do out.inf[i] = { l[1], l[2], l[3], l[4] * m1, l[5] * m2, l[6] * m3, spec = l.spec } end
  return out
end
local function isPerson(a) return a.row ~= nil or (a.m and a.m.mesh and a.m.mesh.skin ~= nil) end
M._isPerson = isPerson

-- the lights an actor draws with tonight (base = its own set, nil = drawn unlit) -> lights | nil (unchanged)
local liftCache = setmetatable({}, { __mode = "k" })
function M.actorLights(a, base)
  local cur = M.cur
  if not cur then return nil end
  local add = cur.litActors[a]
  local person = isPerson(a)
  local b2 = base
  if person and base and base.inf then
    b2 = M.dimSet(base, cur.k)
  elseif not base and cur.propSet and a.m and a.m.piece then
    b2 = (a.m.piece.original and cur.propSetO) or cur.propSet
  end
  if not (b2 and b2.inf) then return nil end
  if not add and b2 == base then return nil end
  local hit = liftCache[a]
  if hit and hit.frame == cur.frame and hit.base == base then return hit.l end
  local l = b2
  if add then
    -- the lamps' light joins WITHOUT taking a slot (the disc's character sets use all three, the key often the
    -- third): a warm share on the ambient, the rest on the light whose direction is nearest the lamp's
    local r = math.rad(a.facing or 0)
    local c, s = math.cos(r), math.sin(r)
    local amb = { b2.amb and b2.amb[1] or 0, b2.amb and b2.amb[2] or 0, b2.amb and b2.amb[3] or 0 }
    local inf = {}
    for i, x in ipairs(b2.inf) do inf[i] = { x[1], x[2], x[3], x[4], x[5], x[6], spec = x.spec } end
    for i = 1, math.min(2, #add) do
      local L = add[i]
      -- world -> model space (inverse of Ry(facing))
      local mx, mz = c * L[1] - s * L[3], s * L[1] + c * L[3]
      amb[1], amb[2], amb[3] = amb[1] + L[4] * M.LAMP_AMB, amb[2] + L[5] * M.LAMP_AMB, amb[3] + L[6] * M.LAMP_AMB
      local best, bd = nil, -2
      for _, x in ipairs(inf) do
        local d = x[1] * mx + x[2] * L[2] + x[3] * mz
        if d > bd then best, bd = x, d end
      end
      if best then
        local w = M.LAMP_DIR * math.max(0.25, bd)
        best[4], best[5], best[6] = best[4] + L[4] * w, best[5] + L[5] * w, best[6] + L[6] * w
      elseif #inf < 3 then
        inf[#inf + 1] = { mx, L[2], mz, L[4], L[5], L[6] }
      end
    end
    l = { amb = { math.min(1, amb[1]), math.min(1, amb[2]), math.min(1, amb[3]) }, inf = inf }
  end
  liftCache[a] = { frame = cur.frame, base = base, l = l }
  return l
end

-- ---- the glow (sprites) --------------------------------------------------------------------------------
local SH_SRC = [[
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
uniform float zBias;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    p.z -= zBias * p.w; // the ground pools: a small depth bias wins over the floor they lie on
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 t = Texel(tex, uv);
    return vec4(color.rgb * t.a * color.a, 1.0);
}
#endif
]]
local shader, atlas
local function getShader()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, SH_SRC)
    shader = ok and sh or false
    if not ok then M.shaderError = tostring(sh) end
  end
  return shader or nil
end
-- an ORIGINAL 128 x 64 atlas: left a round soft falloff, right a soft-edged rectangle
local function getAtlas()
  if atlas then return atlas end
  local d = love.image.newImageData(128, 64)
  d:mapPixel(function(x, y)
    if x < 64 then
      local dx, dy = (x + 0.5) / 32 - 1, (y + 0.5) / 32 - 1
      local r = math.sqrt(dx * dx + dy * dy)
      local a = math.max(0, 1 - r)
      return 1, 1, 1, a * a * (0.6 + 0.4 * a)
    end
    local u, v = (x - 64 + 0.5) / 64, (y + 0.5) / 64
    local e = math.min(u, 1 - u, v, 1 - v) * 2
    local a = math.min(1, e / 0.35)
    return 1, 1, 1, a * a * (3 - 2 * a)
  end)
  atlas = love.graphics.newImage(d)
  atlas:setFilter("linear", "linear")
  return atlas
end

local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
local meshes = {}
local function streamDraw(key, verts)
  if #verts == 0 then return end
  local m = meshes[key]
  if not m or m.cap < #verts then
    if m and m.mesh then m.mesh:release() end
    local cap = math.max(256, #verts * 2)
    local okM, mesh = pcall(love.graphics.newMesh, FMT, cap, "triangles", "stream")
    if not okM then return end
    m = { mesh = mesh, cap = cap }
    meshes[key] = m
  end
  m.mesh:setVertices(verts)
  m.mesh:setDrawRange(1, #verts)
  m.mesh:setTexture(getAtlas())
  love.graphics.draw(m.mesh)
end

local function quad(v, a, b, c, d, u0, u1, r, g, bl, al)
  local A = { a[1], a[2], a[3], u0, 1, r, g, bl, al }
  local B = { b[1], b[2], b[3], u1, 1, r, g, bl, al }
  local C = { c[1], c[2], c[3], u1, 0, r, g, bl, al }
  local D = { d[1], d[2], d[3], u0, 0, r, g, bl, al }
  v[#v + 1] = A; v[#v + 1] = B; v[#v + 1] = C
  v[#v + 1] = A; v[#v + 1] = C; v[#v + 1] = D
end
local FX9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp1
local function bill(v, x, y, z, rx, ry, rz, ux, uy, uz, s, r, g, b, a)
  a = (a or 1) * FX9.nearK(x, y, z, s) -- cpfxp1: never over the whole picture when the camera is close
  if a <= 0 then return end -- cpfxp1
  quad(v, { x - (rx + ux) * s, y - (ry + uy) * s, z - (rz + uz) * s }, { x + (rx - ux) * s, y + (ry - uy) * s, z + (rz - uz) * s },
    { x + (rx + ux) * s, y + (ry + uy) * s, z + (rz + uz) * s }, { x - (rx - ux) * s, y - (ry - uy) * s, z - (rz - uz) * s }, 0, 0.5, r, g, b, a)
end

-- the glow of the selected lights (Gfx.finish wrapper, before the post chain)
function M.draw(cur, vp, view)
  if not (cur and vp and view and cur.sel) then return end
  local sh = getShader()
  if not sh then return end
  local t0 = now()
  local b, k = cur.b, cur.k
  local g = love.graphics
  -- camera right / up / eye (view rows; eye = -R^T t)
  local rx, ry, rz = view[1], view[2], view[3]
  local ux, uy, uz = view[5], view[6], view[7]
  local fx, fy, fz = view[9], view[10], view[11]
  local ex = -(view[1] * view[4] + view[5] * view[8] + view[9] * view[12])
  local ey = -(view[2] * view[4] + view[6] * view[8] + view[10] * view[12])
  local ez = -(view[3] * view[4] + view[7] * view[8] + view[11] * view[12])
  local pools, glow = {}, {}
  local nS, nP, drapes = 0, 0, 0
  for _, e in ipairs(cur.sel) do
    if nS >= b.sprites then break end
    local s = k * (e.fl or 1)
    local cr, cg, cb = e.col[1], e.col[2], e.col[3]
    -- the pool on the ground (pools budget; nearest first)
    -- a pool's ground heights are read the first time it is drawn, a few a frame (no arrival spike)
    if e.drape and not e.grid and nP < b.pools and drapes < M.DRAPES_PER_FRAME then
      local d = e.drape
      e.grid = drape(d[1], d[2], d[3], d[4], d[5])
      drapes = drapes + 1
    end
    if e.grid and nP < b.pools then
      nP = nP + 1
      local G = e.grid
      local N = POOL_N + 1
      local a = M.POOL_A * e.i * s
      for j = 0, POOL_N - 1 do
        for i = 0, POOL_N - 1 do
          local p1, p2, p3, p4 = G[j * N + i + 1], G[j * N + i + 2], G[(j + 1) * N + i + 2], G[(j + 1) * N + i + 1]
          -- uv on the left (round) cell of the atlas
          local u0, u1 = i / POOL_N * 0.5, (i + 1) / POOL_N * 0.5
          local v0, v1 = j / POOL_N, (j + 1) / POOL_N
          local A = { p1[1], p1[2], p1[3], u0, v0, cr, cg, cb, a }
          local B = { p2[1], p2[2], p2[3], u1, v0, cr, cg, cb, a }
          local C = { p3[1], p3[2], p3[3], u1, v1, cr, cg, cb, a }
          local D = { p4[1], p4[2], p4[3], u0, v1, cr, cg, cb, a }
          pools[#pools + 1] = A; pools[#pools + 1] = B; pools[#pools + 1] = C
          pools[#pools + 1] = A; pools[#pools + 1] = C; pools[#pools + 1] = D
        end
      end
    end
    -- window panes / neon / screen faces (the right, rect cell)
    if e.panes then
      for _, q in ipairs(e.panes) do
        quad(glow, q[1], q[2], q[3], q[4], 0.5, 1.0, cr, cg, cb, 0.85 * s)
        -- the soft spill around the pane, on the wall
        local cx, cy, cz = (q[1][1] + q[3][1]) / 2, (q[1][2] + q[3][2]) / 2, (q[1][3] + q[3][3]) / 2
        local function out(p, m) return { cx + (p[1] - cx) * m, cy + (p[2] - cy) * m, cz + (p[3] - cz) * m } end
        quad(glow, out(q[1], 2.4), out(q[2], 2.4), out(q[3], 2.4), out(q[4], 2.4), 0.5, 1.0, cr, cg, cb, 0.16 * s)
        nS = nS + 2
      end
    end
    if e.panel then
      local q = e.panel
      quad(glow, q[1], q[2], q[3], q[4], 0.5, 1.0, cr, cg, cb, 0.7 * s)
      nS = nS + 1
    end
    -- the halo at the light (pulled toward the camera so the lamp's own head does not cut it)
    if e.halo and e.halo > 0 then
      -- each sprite is pulled toward the camera by ~1.6 x its own size: a camera-facing quad that would reach into
      -- the ground (a campfire's, a lantern's on the floor) is lifted clear of it - no straight cut along the floor
      local dx, dy, dz = ex - e.wx, ey - e.wy, ez - e.wz
      local dl = math.max(1e-3, math.sqrt(dx * dx + dy * dy + dz * dz))
      local function at(size)
        local pull = math.min(size * 1.6, dl * 0.6) / dl
        return e.wx + dx * pull, e.wy + dy * pull, e.wz + dz * pull
      end
      -- a light near the floor (a campfire, a lantern on a barrel) keeps its sprites small enough not to reach into
      -- the ground; the wide outer glow only for lights up on posts / walls (low ones have their ground pool)
      local above = (e.wy or 0) - (e.gy or e.wy or 0)
      local hs = math.min(e.halo, 3 + math.max(0, above) * 1.5)
      local x, y, z = at(hs * 0.45)
      bill(glow, x, y, z, rx, ry, rz, ux, uy, uz, hs * 0.45, 1, 1, 1, 0.55 * s)          -- the hot core
      x, y, z = at(hs)
      bill(glow, x, y, z, rx, ry, rz, ux, uy, uz, hs, cr, cg, cb, 0.75 * s)              -- the halo
      if b.outer and above > e.halo * 2.6 then x, y, z = at(e.halo * 3.2); bill(glow, x, y, z, rx, ry, rz, ux, uy, uz, e.halo * 3.2, cr, cg, cb, 0.16 * s) end -- the soft outer glow
      nS = nS + (b.outer and 3 or 2)
      if e.fwd then
        -- a headlight's beam: a long soft quad ahead along the ground
        local fx2, fz2 = e.fwd[1], e.fwd[2]
        local L2 = e.r * 0.9
        local wdt = e.halo * 2.5
        local sx, sz = -fz2 * wdt, fx2 * wdt
        local y0 = (e.gy or e.wy) + 1
        quad(glow, { e.wx - sx, y0, e.wz - sz }, { e.wx + sx, y0, e.wz + sz }, { e.wx + fx2 * L2 + sx * 3, y0, e.wz + fz2 * L2 + sz * 3 },
          { e.wx + fx2 * L2 - sx * 3, y0, e.wz + fz2 * L2 - sz * 3 }, 0.5, 1.0, cr, cg, cb, 0.06 * s)
        nS = nS + 1
      end
    end
  end
  g.push("all")
  g.setShader(sh)
  pcall(sh.send, sh, "viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  pcall(sh.send, sh, "flipY", -1)
  g.setMeshCullMode("none")
  g.setDepthMode("lequal", false)
  g.setBlendMode("add", "alphamultiply")
  g.setColor(1, 1, 1, 1)
  local okD, eD = pcall(function()
    pcall(sh.send, sh, "zBias", M.POOL_BIAS)
    streamDraw("pools", pools)
    pcall(sh.send, sh, "zBias", 0)
    streamDraw("glow", glow)
  end)
  g.pop() -- (always balanced: an error inside must not leave this state pushed - the field's canvas would stay bound)
  if not okD then M.error = tostring(eD) end
  cur.nSprites = nS + nP
  M.stats.sprites = nS + nP
  M.stats.drawMs = (now() - t0) * 1000
end

-- ---- install (PlusBoot, one "-- lights1" line) ----------------------------------------------------------
function M.install(session)
  M.session = session
  if M._installed then return end
  M._installed = true
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  local okL, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
  local okA, A = pcall(require, "src.colosseum.field.FieldActor")
  if not (okG and okL and okA) then return end
  local oBind, oFinish, oLocals, oDraw = Gfx.bind, Gfx.finish, GL.locals, A.draw
  function Gfx.bind(owner, kind, ...)
    if kind == "field" then
      local ok, e = pcall(M.prepare, owner)
      if not ok then M.cur = nil; M.error = tostring(e) end
    else
      M.cur = nil
    end
    return oBind(owner, kind, ...)
  end
  function Gfx.finish(owner, vp, view, ...)
    local cur = M.cur
    if cur and cur.f == owner and not M.OFF then
      local ok, e = pcall(M.draw, cur, vp, view)
      if not ok then M.error = tostring(e) end
    end
    return oFinish(owner, vp, view, ...)
  end
  function GL.locals(rec, view, focus, n, ...)
    local cur = M.cur
    local fr = Gfx.frame
    if cur and rec and #cur.pts > 0 and fr and fr.owner == cur.f then
      local r2 = {}
      for k2, v in pairs(rec) do r2[k2] = v end
      local pts = {}
      for _, p in ipairs(rec.pts or {}) do pts[#pts + 1] = p end
      for _, p in ipairs(cur.pts) do pts[#pts + 1] = p end
      r2.pts = pts
      return oLocals(r2, view, focus, n, ...)
    end
    return oLocals(rec, view, focus, n, ...)
  end
  -- the road's baked + props (road/RoadMerge "props" groups): the night set for the unlit ones, for this draw only
  local okRM, RM = pcall(require, "src.colosseum.plus.road.RoadMerge")
  if okRM and type(RM) == "table" and RM.draw then
    local oRM = RM.draw
    RM.draw = function(st, f, vp, view, opts, which, ...)
      local cur = M.cur
      local mg = st and st.mergeProps
      if not (cur and cur.propSet and which == "props" and f == cur.f and mg and mg.groups) then return oRM(st, f, vp, view, opts, which, ...) end
      local recs, parts = {}, {}
      for _, g in ipairs(mg.groups) do
        local rec = g.m and g.m.rec
        if rec and rec.lights == nil then
          recs[#recs + 1] = rec
          rec.lights = (g.m.piece and g.m.piece.original) and cur.propSetO or cur.propSet
        end
        for _, p in ipairs(g.obj and g.obj.parts or {}) do
          local sp = p.src
          if sp and not sp.diffuseLit and not sp.keepUnlit then parts[#parts + 1] = sp; sp.diffuseLit = true end
        end
      end
      local ok, r = pcall(oRM, st, f, vp, view, opts, which, ...)
      for _, rec in ipairs(recs) do rec.lights = nil end
      for _, sp in ipairs(parts) do sp.diffuseLit = false end
      if not ok then error(r, 0) end
      return r
    end
  end
  function A.draw(self, vp, view, opts, ...)
    local cur = M.cur
    if cur and Gfx.frame and Gfx.frame.owner == cur.f then
      local rec = self.m and self.m.rec
      local base = rec and rec.lights
      local l = rec and M.actorLights(self, base)
      if l then
        rec.lights = l
        -- an unlit prop lit for this draw only: its parts take the light set (the panes kept unlit still glow)
        local flipped
        if base == nil and self.m.mesh and self.m.mesh.parts then
          flipped = {}
          for _, pt in ipairs(self.m.mesh.parts) do if not pt.diffuseLit and not pt.keepUnlit then pt.diffuseLit = true; flipped[#flipped + 1] = pt end end
        end
        local ok, r = pcall(oDraw, self, vp, view, opts, ...)
        rec.lights = base
        if flipped then for _, pt in ipairs(flipped) do pt.diffuseLit = false end end
        if not ok then error(r, 0) end
        return r
      end
    end
    return oDraw(self, vp, view, opts, ...)
  end
end

return M
