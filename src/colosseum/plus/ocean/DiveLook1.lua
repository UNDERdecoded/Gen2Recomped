-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ocean1 (OCEAN-SURFACE, 2026-12-31; user: "ensure all dive spots are visible on the ocean"): A DIVE SPOT seen from the surface.
--   * DARK WATER: a hole of deep blue in the sea with a soft, drifting edge (no hard rim), slow light in it - the glow of the deep, so it
--     reads by night too - and a broken ring of foam round it;
--   * BUBBLES that rise in it and burst (fx/FieldFx);
--   * A FAR MARKER on the open sea: a divers' buoy (ORIGINAL model lib_dive_buoy_oc1: a rust-red float, a cage lamp, a rag flag) that rides the
--     swell at the edge of the dark water, its lamp a warm spark that never gets smaller than a couple of pixels. Small pools in caves and
--     springs have no buoy: the ring and the bubbles are plain there.
-- Only a spot that leads somewhere (`to`) is marked. Drawn from ocean/DiveMarks.draw3d after every water. M.OFF = true: the old patch.

local M = {}
M.OFF = false
M.PIECE = "ocean1.dive_buoy"
M.LIFT = 1.2
M.BUOY_R = 26       -- a pool's spot smaller than this wears no buoy
M.stats = { drawn = 0, buoys = 0, bubbles = 0, err = nil }
local sin, cos, pi, max, min, sqrt, floor = math.sin, math.cos, math.pi, math.max, math.min, math.sqrt, math.floor
local SG = require("src.colosseum.plus.water.SeaGlsl1")

M.SHADER = [[
varying LOVE_HIGHP_OR_MEDIUMP vec3 vWorld;
varying LOVE_HIGHP_OR_MEDIUMP vec2 vUv;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vUv = VertexTexCoord.xy;       // x = 0 middle .. 1 the spot's edge .. further out, y = its seed
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
]] .. SG.PRECISION .. [[
uniform Image waveTex;
uniform float t;
uniform vec3 amb;
uniform vec3 sunCol;
uniform vec3 eye;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 p = vWorld.xz;
    vec4 a = Texel(waveTex, p / 53.0 + vec2(t * 0.020, t * 0.012) + vUv.y);
    vec4 b = Texel(waveTex, p / 29.0 - vec2(t * 0.026, -t * 0.017));
    float r = vUv.x + (a.b - 0.5) * 0.20 + (b.b - 0.5) * 0.09;
    float hole = 1.0 - smoothstep(0.62, 1.12, r);
    vec3 lit = amb + sunCol * 0.45;
    vec3 c = mix(vec3(0.02, 0.13, 0.27), vec3(0.004, 0.030, 0.085), 1.0 - smoothstep(0.10, 0.85, r)) * (0.45 + 0.55 * lit);
    // light far down, turning slowly over: its own light (the deep glimmers at night as well)
    float k = 1.0 - abs(a.b - b.b) * 6.5;
    float glim = clamp(k, 0.0, 1.0) * (1.0 - smoothstep(0.25, 0.95, r));
    c += vec3(0.05, 0.26, 0.34) * glim * (0.75 + 0.25 * sin(t * 0.8 + vUv.y * 9.0));
    c += vec3(0.02, 0.10, 0.14) * (1.0 - smoothstep(0.0, 0.75, r));
    // rings of water running out, and the broken foam at the edge
    float run = fract(r * 1.25 - t * 0.13);
    float ring = smoothstep(0.90, 0.97, run) * smoothstep(1.0, 0.97, run) * smoothstep(0.15, 0.5, r) * (1.0 - smoothstep(0.75, 1.0, r));
    c += vec3(0.20, 0.42, 0.50) * ring * lit;
    float fr = smoothstep(0.90, 1.02, r) * (1.0 - smoothstep(1.06, 1.24, r));
    float foam = fr * smoothstep(0.42, 0.66, b.a * 0.6 + a.a * 0.5);
    float far = clamp(length((eye - vWorld) / 1024.0) * 1.6, 0.0, 1.0);   // from far away the ring closes up: a line that can be seen
    foam = max(foam, fr * 0.75 * far);
    c = mix(c, vec3(0.93, 0.98, 1.0) * max(lit, vec3(0.30)), foam);
    float al = max(hole * 0.93, foam * 0.92) * (1.0 - smoothstep(1.30, 1.42, vUv.x));
    return vec4(c, al * color.a);
}
#endif
]]
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }
local shader
local function getShader()
  if shader == nil then
    local ok, s = pcall(love.graphics.newShader, M.SHADER)
    shader = ok and s or false
    if not ok then M.stats.err = tostring(s) end
  end
  return shader or nil
end
function M.on() return not M.OFF and not SG.OFF and love and love.graphics and getShader() ~= nil end

-- pure: the spot's piece: its outline as a fan (u 0..1) and a skirt out to 1.42 (the foam ring)
-- `wet(x, z)`: the piece keeps inside the pool (a spot by the bank pushed its foam and dark water out over the land)
function M.verts(v, P, y, seed, wet)
  local n = #P
  local cx, cz = 0, 0
  for _, q in ipairs(P) do cx, cz = cx + q[1] / n, cz + q[2] / n end
  local E = 1.42
  local out = {}
  for i = 1, n do
    out[i] = E
    if wet then
      local q = P[i]
      while out[i] > 0.3 and not wet(cx + (q[1] - cx) * (out[i] + 0.06), cz + (q[2] - cz) * (out[i] + 0.06)) do out[i] = out[i] - 0.08 end
    end
  end
  for i = 1, n do
    local a, b = P[i], P[i % n + 1]
    local ea, eb = out[i], out[i % n + 1]
    local function at(q, u, e) local k = min(u, e); return { cx + (q[1] - cx) * k, y, cz + (q[2] - cz) * k, u, seed, 1, 1, 1, 1 } end
    v[#v + 1] = { cx, y, cz, 0, seed, 1, 1, 1, 1 }; v[#v + 1] = at(a, 1, ea); v[#v + 1] = at(b, 1, eb)
    v[#v + 1] = at(a, 1, ea); v[#v + 1] = at(a, E, ea); v[#v + 1] = at(b, 1, eb)
    v[#v + 1] = at(b, 1, eb); v[#v + 1] = at(a, E, ea); v[#v + 1] = at(b, E, eb)
  end
  return v
end

-- pure: does this spot wear a buoy? (the open sea's and the lakes' do; `buoy = false / true` in the obstacle settles it)
function M.wantsBuoy(def, open)
  if def.buoy ~= nil then return def.buoy and true or false end
  return open or (def.r or 24) >= M.BUOY_R
end
-- pure: where it floats: at the dark water's edge, the first of 12 ways round where wet(x, z) holds a little further out too
function M.buoyAt(m, wet)
  local s = floor((m.x * 0.37 + m.z * 0.11) % 12)
  for k = 0, 11 do
    local a = (s + k * 5) % 12 / 12 * 2 * pi
    local R = m.r * 1.30 + 5
    local x, z = m.x + cos(a) * R, m.z + sin(a) * R
    if not wet or (wet(x, z) and wet(m.x + cos(a) * (R + 9), m.z + sin(a) * (R + 9))) then return x, z end
  end
  return nil
end

local function openRoom(f)
  local pr = f and f.rec and f.rec.plusRoom
  if not pr then return false end
  if pr.segment and pr.segment.sea then return true end
  return pr.ocean and pr.ocean.rimCap and pr.ocean.rimCap.sea and true or false
end
local function wetFn(f)
  local HS, HO = require("src.colosseum.plus.hm.HmSurf"), package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if not (st and HS.waterDefs) then return nil end
  local defs = HS.waterDefs(st)
  return function(x, z) return HS.inWater(defs, x, z) ~= nil end
end

local actors = setmetatable({}, { __mode = "k" }) -- [obstacle] = { a, x, z } | false
local function buoy(f, m, open)
  local e = actors[m.o]
  if e and e.f ~= f then e = nil end
  if e == nil then
    e = { f = f }
    actors[m.o] = e
    if M.wantsBuoy(m.o.def, open) then
      local ok, err = pcall(function()
        local x, z = M.buoyAt(m, wetFn(f))
        if not x then return end
        local PB = package.loaded["src.colosseum.plus.PlusBoot"]
        local content = PB and PB.active and PB.active.watcher and PB.active.watcher.content
        local pm = require("src.colosseum.plus.assets.Pieces").fieldModel(f, M.PIECE, 1, content)
        if pm and pm.mesh then e.a = require("src.colosseum.field.FieldActor").new(pm, nil, x, m.y, z, (m.x + m.z) % 360); e.x, e.z = x, z; e.a.plus = { id = "dive_buoy" } end
      end)
      if not ok then M.stats.err = tostring(err) end
    end
  end
  return e
end

local mesh, meshN, meshKey
local BOPT = { flipY = -1, texMatrix = true }
function M.draw(f, vp, view, list)
  if #list == 0 then return end
  local sh = getShader()
  local g = love.graphics
  local t = love.timer and love.timer.getTime() or 0
  local DM = require("src.colosseum.plus.ocean.DiveMarks")
  -- (waterspeed: compared number by number: it was a new string of all of them every frame)
  local same = meshKey ~= nil and meshKey.n == #list
  if same then for i, m in ipairs(list) do if meshKey[i * 2 - 1] ~= m.o or math.abs(meshKey[i * 2] - m.y) > 0.05 then same = false; break end end end
  if not same then
    local key = { n = #list }
    for i, m in ipairs(list) do key[i * 2 - 1], key[i * 2] = m.o, m.y end
    local v = {}
    for i, m in ipairs(list) do M.verts(v, DM.outline(m.x, m.z, m.r, m.poly), m.y - DM.LIFT + M.LIFT, (i * 0.37) % 1, (function() local w = wetFn(f); return w end)()) end
    if mesh then pcall(mesh.release, mesh) end
    mesh, meshKey = g.newMesh(FMT, v, "triangles", "static"), key
  end
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local HG = package.loaded["src.colosseum.plus.hm.HmGround"]
  local seg = RP and RP.state and RP.state.f == f and RP.state.isSegment and RP.state
  local light = (seg and seg.light) or (HG and HG.state and HG.state.f == f and HG.state.light) or nil
  local ex, ey, ez = SG.eyeOf(f)
  local seen = require("src.colosseum.plus.ocean.OceanLife1").seen
  local see = false
  for _, m in ipairs(list) do if seen(vp, m.x, m.y, m.z, m.r * 1.7 + 10) then see = true; break end end
  if see then -- waterspeed: none of them in the picture: no draw
  g.push("all")
  g.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
  SG.sendLight(sh, light, nil, t)
  SG.send(sh, "eye", { ex or 0, ey or 300, ez or 0 })
  g.setMeshCullMode("none"); g.setDepthMode("lequal", false); g.setBlendMode("alpha"); g.setColor(1, 1, 1, 1)
  g.draw(mesh)
  g.pop()
  end
  -- the buoys, their lamps, the bubbles
  local K = require("src.colosseum.plus.fx.FieldFx")
  local open = openRoom(f)
  local nb, nn = 0, 0
  local lowp = false; lowp = require("src.colosseum.plus.water.WakeMap1").isLow()
  local far = lowp and 1400 or 5200 -- (its lamp stays to be seen past that)
  for i, m in ipairs(list) do
    local d = sqrt(((ex or m.x) - m.x) ^ 2 + ((ey or 0) - m.y) ^ 2 + ((ez or m.z) - m.z) ^ 2)
    local e = buoy(f, m, open)
    if e and e.a then
      local a = e.a
      a.y = m.y - DM.LIFT - 0.6 + sin(t * 1.3 + m.x) * 1.1
      a.facing = ((m.x + m.z) % 360) + sin(t * 0.5 + m.z) * 14
      if d < far and seen(vp, e.x, a.y + 10, e.z, 30) then pcall(a.draw, a, vp, view, BOPT); nb = nb + 1 end
      if K.on() then
        local blink = 0.62 + 0.38 * sin(t * 2.4 + i)
        K.sprite("mote", e.x, a.y + 23.5, e.z, max(2.2, d * 0.0042) * (0.85 + 0.3 * blink), 0.25, 1.0, 0.72, 0.34, 0.55 + 0.45 * blink, i, 0, 0, 0, 0)
      end
    end
    if K.on() and d < 900 and seen(vp, m.x, m.y, m.z, m.r + 12) then
      for q = 1, d < 420 and (lowp and 5 or 9) or (lowp and 2 or 4) do
        local h = (sin(i * 12.9898 + q * 78.233) * 43758.5453) % 1
        local h2 = (h * 97.13) % 1
        local life = 1.3 + h * 1.2
        local u = (t / life + h2) % 1
        local an, rr = h * 2 * pi + floor(t / life + h2) * 2.4, m.r * (0.12 + 0.62 * h2)
        local x, z = m.x + cos(an) * rr, m.z + sin(an) * rr
        local wy = m.y - DM.LIFT
        if u < 0.72 then K.sprite("bubble", x + sin(u * 14 + q) * 0.6, wy + 0.6 + u * 3.4, z, (0.7 + 1.3 * h) * (0.6 + 0.7 * u), u, 1, 1, 1, 0.95, q + i * 20)
        else K.sprite("water", x + (h - 0.5) * 5, wy + 2 + 5 * (u - 0.72), z + (h2 - 0.5) * 5, 0.45 + 0.4 * h, (u - 0.72) / 0.28, 0.9, 0.97, 1, 0.9, q + i * 20, (h - 0.5) * 20, 12, (h2 - 0.5) * 20) end
        nn = nn + 1
      end
    end
  end
  M.stats.drawn, M.stats.buoys, M.stats.bubbles = #list, nb, nn
end

return M
