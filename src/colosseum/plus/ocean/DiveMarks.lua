-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ KYOGRE round 2 - user bug (2026-12-19): "the dive circle is under water and not visible". Every DIVE spot (a
-- `deep` obstacle: dark water where SURF + A asks DIVE) is drawn ON the water's surface - a dark deep-water patch with a
-- shimmering rim and slow ripples running out, just above the local surface (the sea's level, a room's pool, HOLLOWMERE's
-- lake with its tide), depth-tested but not depth-written (no z-fight with the water, hidden by what stands in front).
-- Every SURFACE spot under water (a `shaft`: the light from above where A asks SURFACE) gets a lit ring on the floor and a
-- soft column of light. Sized with the spot (readable from the default and the zoomed-out phone cameras).
-- Hooked from hm/HmGround.draw3d and road/RoadPatch.draw3d ("-- kyogre2"). Original code and shader.

local M = {}
M.OFF = false
M.stats = { draws = 0, deep = 0, shafts = 0, err = nil }
M.LIFT = 1.4   -- u over the surface
local sin, cos, pi, max, floor = math.sin, math.cos, math.pi, math.max, math.floor

local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
local SH = [[
varying vec2 vLocal;
#ifdef PIXEL
uniform float t; // and2: each uniform only in its stage (both-stage = highp vs mediump: GLES refuses to link)
#endif
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vLocal = VertexTexCoord.xy * 2.0 - 1.0;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float r = length(vLocal);
    if (r > 1.0) discard;
    float a = atan(vLocal.y, vLocal.x);
    // color.a < 0.5: a DIVE patch (dark water, bright rim); else a SURFACE ring (light)
    if (color.a < 0.5) {
        float body = smoothstep(1.0, 0.78, r);
        float rim = smoothstep(0.80, 0.90, r) * smoothstep(1.0, 0.92, r);
        float sh = 0.55 + 0.45 * sin(a * 7.0 + t * 2.2) * sin(a * 3.0 - t * 1.3);
        float rip = smoothstep(0.08, 0.0, abs(fract(r * 2.2 - t * 0.35) - 0.5) - 0.42) * smoothstep(0.95, 0.4, r);
        vec3 deep = vec3(0.01, 0.05, 0.12);
        vec3 c = deep + vec3(0.25, 0.65, 0.85) * rip * 0.35;
        c = mix(c, vec3(0.55, 0.88, 1.0), rim * (0.55 + 0.45 * sh));
        float alpha = max(body * 0.72, rim * 0.95);
        return vec4(c, alpha);
    }
    float glow = smoothstep(1.0, 0.0, r);
    float ring = smoothstep(0.78, 0.9, r) * smoothstep(1.0, 0.92, r) * (0.6 + 0.4 * sin(a * 5.0 - t * 2.0));
    vec3 c = vec3(1.0, 0.97, 0.82) * (glow * 0.35 + ring);
    return vec4(c, (glow * 0.35 + ring) * 0.9 * color.g);
}
#endif
]]
local shader, mesh, meshN
local function getShader()
  if shader == nil then
    local ok, s = pcall(love.graphics.newShader, SH)
    shader = ok and s or false
    if not ok then M.stats.err = tostring(s) end
  end
  return shader or nil
end

-- pure: a flat disc of radius r at (x, y, z) as triangles (uv 0..1 over its square), colour c (alpha < 0.5 = DIVE)
function M.disc(v, x, y, z, r, c, seg)
  seg = seg or 28
  for k = 0, seg - 1 do
    local a0, a1 = k / seg * 2 * pi, (k + 1) / seg * 2 * pi
    local function P(a, rr) local cx, cz = cos(a) * rr, sin(a) * rr; return { x + cx, y, z + cz, 0.5 + cx / (2 * r), 0.5 + cz / (2 * r), c[1], c[2], c[3], c[4] } end
    v[#v + 1] = { x, y, z, 0.5, 0.5, c[1], c[2], c[3], c[4] }
    v[#v + 1] = P(a0, r)
    v[#v + 1] = P(a1, r)
  end
  return v
end

-- kyogre2 (user 2026-12-19: "not every water or dive section should be circular"): a spot's ORGANIC outline - its own
-- `poly` when it has one, else its circle wobbled by a seeded noise (a soft, lobed edge; the same every frame)
function M.outline(x, z, r, poly, seed)
  if poly and #poly >= 3 then return poly end
  local out = {}
  local n = 30
  seed = seed or (x * 0.013 + z * 0.029)
  for k = 0, n - 1 do
    local a = k / n * 2 * pi
    local w = 0.16 * sin(a * 3 + seed * 5.1) + 0.09 * sin(a * 5 + seed * 2.3) + 0.05 * sin(a * 8 - seed)
    out[#out + 1] = { x + cos(a) * r * (1 + w), z + sin(a) * r * (1 + w) }
  end
  return out
end
-- a fan over an outline (its centroid in the middle: uv 0 there, 1 on the edge - the shader's rim)
function M.fan(v, P, y, c)
  local cx, cz = 0, 0
  for _, q in ipairs(P) do cx, cz = cx + q[1], cz + q[2] end
  cx, cz = cx / #P, cz / #P
  for i = 1, #P do
    local a, b = P[i], P[i % #P + 1]
    local function E(q)
      local dx, dz = q[1] - cx, q[2] - cz
      local l = math.sqrt(dx * dx + dz * dz)
      if l < 1e-6 then l = 1 end
      return { q[1], y, q[2], 0.5 + dx / l * 0.5, 0.5 + dz / l * 0.5, c[1], c[2], c[3], c[4] }
    end
    v[#v + 1] = { cx, y, cz, 0.5, 0.5, c[1], c[2], c[3], c[4] }
    v[#v + 1] = E(a)
    v[#v + 1] = E(b)
  end
  return v
end

-- the water's surface height over a spot: the room's lake (with its tide) or the obstacle's own height
function M.surfaceY(f, o)
  local y = (o and o.y) or 0
  -- ocean1: ON A ROAD / THE OPEN SEA the obstacle was set down on the ground under it (hm/HmObstacles: the sea's bed, 30 to 60 u down), so all
  -- eight marks of SALTWIND SEA lay on the bottom and could not be seen. The water's own level there:
  if o and o.kind == "deep" then
    local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
    local st = RP and RP.state
    if st and st.f == f and st.isSegment and st.seg and st.frame then
      local W = st.seg.water
      local ok, cls, lv = pcall(function() local lx, lz = st.frame:toLocal(o.x, o.z); return require("src.colosseum.plus.road.RoadRiver").waterAt(W, lx, lz) end)
      if ok and cls and type(lv) == "number" then return lv end
      if st.seg.sea then return st.seg.sea.level or 0 end
    end
  end
  local pr = f and f.rec and f.rec.plusRoom
  local oc = pr and pr.ocean
  local lk = oc and oc.lake
  if lk then
    local OF = package.loaded["src.colosseum.plus.ocean.OceanField"]
    local s = OF and OF.state
    y = require("src.colosseum.plus.ocean.OceanLook").lakeY(oc, (s and s.f == f) and s.tideLevel or nil) -- kyogre3: the lake's one height
  end
  return y
end

-- the marks to draw in the current room: { kind, x, y, z, r }
function M.marks(f)
  local out = {}
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if not (st and st.list) then return out end
  local under = false
  pcall(function() under = require("src.colosseum.plus.hm.HmUnderwater").isUnder(f) end)
  for _, o in ipairs(st.list) do
    if o.alive ~= false and o.def then
      if o.kind == "deep" and o.actor then o.actor.hidden = true end -- (its round disc model: the patch is drawn here instead)
      if o.kind == "deep" and not under and not (not M.OLD and not (o.def.to and o.def.to.room)) then -- ocean1: no mark where the dive leads nowhere
        out[#out + 1] = { kind = "deep", x = o.x, y = M.surfaceY(f, o) + M.LIFT, z = o.z, r = o.def.r or 24, poly = o.def.poly, o = o }
      elseif o.kind == "shaft" then
        out[#out + 1] = { kind = "shaft", x = o.x, y = (o.y or 0) + 0.8, z = o.z, r = o.def.r or 14, poly = o.def.poly }
      end
    end
  end
  return out
end

function M.draw3d(f, vp, view)
  if M.OFF or not (f and vp) then return end
  do local OL1 = require("src.colosseum.plus.ocean.OceanLife1"); local okL, eL = pcall(OL1.draw3d, f, vp, view); if not okL then OL1.stats.err = tostring(eL) end end -- ocean1: the wake, foam, drift, gulls (this runs after the waters in every + room)
  -- waterspeed: a road's sea has a dozen spots and asked the river's map for each one's height every frame: now twice a second (its water
  -- stands still; a room's lake rises with the tide and has few)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st0 = RP and RP.state
  local list
  if st0 and st0.f == f and st0.isSegment then
    local now = love.timer.getTime()
    if M.kept and M.keptF == f and M.keptRec == f.rec and now - M.keptT < 0.5 and now >= M.keptT then list = M.kept
    else list = M.marks(f); M.kept, M.keptF, M.keptRec, M.keptT = list, f, f.rec, now end
  else list = M.marks(f) end
  if #list == 0 then return end
  local DL = require("src.colosseum.plus.ocean.DiveLook1") -- ocean1: the dive spots remade (ocean/DiveLook1); the shafts of light stay here
  if DL.on() then
    local deep, rest = {}, {}
    for _, m in ipairs(list) do if m.kind == "deep" then deep[#deep + 1] = m else rest[#rest + 1] = m end end
    local okD, eD = pcall(DL.draw, f, vp, view, deep)
    if okD then list = rest; M.stats.deep = #deep; if #list == 0 then M.stats.draws = M.stats.draws + 1; return end else DL.stats.err = tostring(eD) end
  end
  local sh = getShader()
  if not sh then return end
  local g = love.graphics
  local t = love.timer and love.timer.getTime() or 0
  local v = {}
  local nD, nS = 0, 0
  for _, m in ipairs(list) do
    if m.kind == "deep" then M.fan(v, M.outline(m.x, m.z, m.r * 1.08, m.poly), m.y, { 1, 1, 1, 0.25 }); nD = nD + 1
    else
      M.fan(v, M.outline(m.x, m.z, m.r * 1.25, m.poly), m.y, { 1, 1, 1, 0.9 }); nS = nS + 1
      -- the column of light (two crossed quads, bright at the floor, gone 90 u up)
      for k = 0, 1 do
        local a = k * pi / 2
        local dx, dz = cos(a) * m.r * 0.8, sin(a) * m.r * 0.8
        local lo, hi = { 1, 0.35, 1, 0.9 }, { 1, 0.35, 1, 0.9 } -- (g: the column's strength - a faint glow, not a wall)
        v[#v + 1] = { m.x - dx, m.y, m.z - dz, 0.5, 0.5, lo[1], lo[2], lo[3], lo[4] }
        v[#v + 1] = { m.x + dx, m.y, m.z + dz, 0.5, 0.5, lo[1], lo[2], lo[3], lo[4] }
        v[#v + 1] = { m.x + dx * 1.4, m.y + 90, m.z + dz * 1.4, 0.5, 0.15, hi[1], hi[2], hi[3], hi[4] }
        v[#v + 1] = { m.x - dx, m.y, m.z - dz, 0.5, 0.5, lo[1], lo[2], lo[3], lo[4] }
        v[#v + 1] = { m.x + dx * 1.4, m.y + 90, m.z + dz * 1.4, 0.5, 0.15, hi[1], hi[2], hi[3], hi[4] }
        v[#v + 1] = { m.x - dx * 1.4, m.y + 90, m.z - dz * 1.4, 0.5, 0.15, hi[1], hi[2], hi[3], hi[4] }
      end
    end
  end
  if not mesh or meshN < #v then
    if mesh then pcall(mesh.release, mesh) end
    meshN = max(#v, 1024)
    mesh = g.newMesh(FMT, meshN, "triangles", "stream")
  end
  mesh:setVertices(v, 1, #v)
  mesh:setDrawRange(1, #v)
  g.push("all")
  g.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
  sh:send("t", t)
  g.setMeshCullMode("none")
  g.setDepthMode("lequal", false)
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  g.draw(mesh)
  g.pop()
  M.stats.draws = M.stats.draws + 1
  M.stats.deep, M.stats.shafts = nD, nS
end

return M
