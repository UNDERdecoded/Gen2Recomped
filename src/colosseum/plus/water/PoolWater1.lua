-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- water2 (2026-12-31; user: "revamp the water itself"): THE SMALL WATERS - road rivers, rapids and pools (road/RoadRiver.meshes) and the hm
-- rooms' round / shaped pools (the oases) - in the same water as the sea and the lakes (water/SeaGlsl1), not the disc's busy ripple tiles.
-- A river runs: its waves are laid out along the ribbon and move with it. M.OFF = true, or no shader: the disc's water as before.
--   M.build(f, verts, look, tile)  RoadRiver's 12-float vertices (its u, v say where along / across, or where in the world) -> an object with
--                                  :draw(vp, opts) / :release() like a CmdlMesh
--   M.drawHm(f, vp)                the hm pools of the room (their colour disc and bank stay HmModels'; water/DiscWater.hmWater marks them)
local SG = require("src.colosseum.plus.water.SeaGlsl1")
local M = {}
M.OFF = false
M.stats = { builds = 0, draws = 0, hm = 0 }
local min, max, sqrt, abs, floor = math.min, math.max, math.sqrt, math.abs, math.floor
-- depth in the middle (u), clear, wind share, speed (u / s, rivers)
M.LOOK = { pool = { 20, 0.86, 0.55, 0 }, river = { 12, 0.78, 0.75, 15 }, rapids = { 12, 0.7, 1, 40 } }

M.SHADER = [[
varying LOVE_HIGHP_OR_MEDIUMP vec3 vWorld;
varying LOVE_HIGHP_OR_MEDIUMP vec2 vQ;
varying LOVE_HIGHP_OR_MEDIUMP vec4 vI;
varying LOVE_HIGHP_OR_MEDIUMP vec2 vL;
#ifdef VERTEX
attribute vec2 Extra; // x = the land beside it (0 green .. 1 sand), y = u the bank is moved out where another water meets it
uniform mat4 viewProj;
uniform float flipY;
uniform vec4 place; // x y z of the pool, w = 1 when the vertices are its own
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz + place.xyz; vQ = VertexTexCoord.xy; vI = VertexColor; vL = Extra;
    vec4 p = viewProj * vec4(vWorld, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
#define SEA_FLOW 1
]] .. SG.PRECISION .. [[
vec2 gW; vec2 gQ; float gFlow; float gRiver; float gLand;
]] .. SG.GLSL .. [[
uniform vec3 eye;
uniform vec3 fogCol;
uniform vec3 fogK; // start, 1 / length, on
uniform vec4 look; // depth in the middle, clear, foam, speed
uniform float rapid;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec2 p = vWorld.xz;
    vec3 toEye = eye - vWorld;
    float dist = length(toEye / 1024.0) * 1024.0;
    vec3 V = toEye / max(dist, 0.001);
    float run = look.w > 0.0 ? vI.r - abs(vQ.y) : vI.r;
    gW = vI.ba; gQ = vQ; gFlow = look.w; gRiver = look.w > 0.0 ? 1.0 : 0.0; gLand = vL.x;
    float fg = clamp((dist - fogK.x) * fogK.y, 0.0, 1.0) * fogK.z;
    if (rapid > 0.5) { // white water over the river: long torn streaks
        float s1 = Texel(waveTex, vec2((vQ.x - t * look.w) / 210.0, vQ.y / 44.0)).a;
        float s2 = Texel(waveTex, vec2((vQ.x - t * look.w * 1.35) / 118.0, vQ.y / 31.0 + 0.37)).a;
        float f = smoothstep(0.56, 0.82, s1 * 0.55 + s2 * 0.5) * smoothstep(1.0, 9.0, run);
        f *= 1.0 - smoothstep(0.1, 0.9, vI.g);
        return vec4(mix(vec3(0.90, 0.97, 0.98) * (amb * 1.05 + sunCol * 0.75), fogCol, fg), f * 0.78);
    }
    // the bank winds in and out (never a ruled line, never the mesh's corners)
    float big = Texel(waveTex, p / 330.0 + vec2(0.13, 0.41)).b - 0.5;
    float small = Texel(waveTex, p / 97.0).b - 0.5;
    float wind0 = gRiver > 0.5 ? min(1.0, vI.r / 60.0) * (7.0 + 34.0 * big + 12.0 * small) : 3.5 + 16.0 * big + 6.0 * small;
    float raw = run - vL.y;
    float bank = run - max(0.0, wind0);
    float wash = 1.2 * (Texel(waveTex, p / 53.0).b - 0.5) + 0.4 * sin(t * 0.9 + p.x * 0.05 + p.y * 0.037);
    float e = bank + wash;
    float mouth = mix(1.0, smoothstep(1.0, 30.0, raw), clamp(vL.y / 22.0, 0.0, 1.0)) * (1.0 - smoothstep(0.15, 0.95, vI.g));
    vec3 lt = amb + sunCol * 0.5;
    if (e < 0.0) { // wet mud between the land and the water
        float m = smoothstep(-15.0, 0.0, e + 4.0 * small) * smoothstep(1.5, 13.0, raw) * mouth; // (gone before the land comes up through it: no cut-out)
        if (m <= 0.004) discard;
        return vec4(mix(mix(vec3(0.20, 0.20, 0.11), vec3(0.34, 0.27, 0.17), gLand) * (0.8 + 0.4 * Texel(waveTex, p / 23.0).a) * lt, fogCol, fg), 0.55 * m);
    }
    float r1 = e;
    vec4 c;
    float a;
    if (gRiver > 0.5) {
        float depth = min(look.x, r1 * 0.42);
        c = seaLook(p, V, dist, depth, 400.0, look.y);
        float st = Texel(waveTex, vec2((vQ.x - t * look.w) / 310.0, vQ.y / 46.0)).b * 0.6 + Texel(waveTex, vec2((vQ.x - t * look.w * 1.3) / 150.0, vQ.y / 21.0 + 0.3)).b * 0.4;
        c.rgb *= 0.82 + 0.36 * smoothstep(0.3, 0.7, st); // the pull of the stream
        float gr = Texel(waveTex, vec2((vQ.x - t * look.w * 0.6) / 40.0, vQ.y / 19.0)).a;
        float f = (1.0 - smoothstep(0.6, 3.4, r1)) * smoothstep(0.50, 0.72, gr);
        c.rgb = mix(c.rgb, vec3(0.90, 0.95, 0.93) * (amb * 1.05 + sunCol * 0.7), f * 0.55);
        a = max(mix(0.34, 0.95, smoothstep(0.0, 9.0, depth)), max(f * 0.6, c.a - 0.45));
    } else {
        float depth = min(look.x, r1 * 0.55);
        c = seaLook(p, V, dist, depth, r1 / look.z, look.y);
        a = max(c.a, 0.88 * smoothstep(0.0, 13.0, r1));
    }
    a *= smoothstep(0.0, 2.6, e) * mouth;
    c.rgb = mix(c.rgb, mix(fogCol, horizon, 0.5), fg);
    return vec4(c.rgb, a);
}
#endif
]]
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 }, { "Extra", "float", 2 } }

local sh = {}
local function lowNow() return require("src.colosseum.plus.water.WakeMap1").isLow() end -- waterspeed
function M.shader(low)
  if M.OFF or SG.OFF then return nil end
  local k = low and 1 or 2
  if sh[k] == nil then
    local ok, s = pcall(love.graphics.newShader, (low and "#define SEA_LOW 1\n" or "") .. M.SHADER)
    sh[k] = ok and s or false
    if not ok then M.lastShaderError = "pool: " .. tostring(s) end
  end
  return sh[k] or nil
end

-- pure: RoadRiver's triangles -> { x, y, z, along, across, run or half width, 0, way x, way z }
function M.convert(verts, look, tile)
  local flow = (M.LOOK[look] or M.LOOK.pool)[4] > 0
  local out = {}
  local n = #verts / 12
  local function at(i) local k = (i - 1) * 12; return verts[k + 1], verts[k + 2], verts[k + 3], verts[k + 4], verts[k + 5] end
  if flow then
    for q = 1, n, 6 do -- (a quad: before-left, now-left, before-right | before-right, now-left, now-right; v runs down the river)
      local x0, _, z0 = at(q); local x1, _, z1 = at(q + 1)
      local dx, dz = x1 - x0, z1 - z0
      local l = sqrt(dx * dx + dz * dz); if l < 1e-6 then dx, l = 1, 1 end
      for i = q, min(n, q + 5) do
        local x, y, z, u, v = at(i)
        out[#out + 1] = { x, y, z, -v * tile, u * tile, abs(u * tile), 0, dx / l, dz / l, 0.5, 0 }
      end
    end
  else
    for q = 1, n, 3 do -- (a fan's slice: the middle, two points of the rim)
      local cx, _, cz = at(q); local ax, _, az = at(q + 1); local bx, _, bz = at(q + 2)
      local r = (sqrt((ax - cx) ^ 2 + (az - cz) ^ 2) + sqrt((bx - cx) ^ 2 + (bz - cz) ^ 2)) / 2
      for i = q, q + 2 do local x, y, z = at(i); out[#out + 1] = { x, y, z, x, z, i == q and r - 2 or -2, 0, 1, 0, 0.5, 0 } end
    end
  end
  return out
end

-- where one water runs into another: the river that comes later (or meets a pool) fades out inside the other's bed, and the other's bank has
-- no waterline across the mouth. o = convert's vertices, changed in place (7th number: 1 = inside another water)
function M.join(o, look, seg)
  local W, fr = seg and seg.water, seg and seg.frame
  if not (W and fr) then return o end
  local RR = require("src.colosseum.plus.road.RoadRiver")
  local flow = (M.LOOK[look] or M.LOOK.pool)[4] > 0
  local R = W.rivers or {}
  if #R + #(W.pools or {}) < 2 then return o end
  local function rivers(lx, lz, skip, part) -- the first river (by number) this point lies in, and the nearest one
    local near, nd, inn
    for i, rv in ipairs(R) do
      if not rv.dry then
        local d = RR.nearest(rv, lx, lz)
        if d then
          if not nd or d < nd then near, nd = i, d end
          if i ~= skip and d < rv.hw * (part or 1) - 4 and not inn then inn = i end
        end
      end
    end
    return near, inn
  end
  local function pool(lx, lz, part) for _, p in ipairs(W.pools or {}) do if p.level and RR.poolD(p, lx, lz) < p.r * (part or 1) - 6 then return true end end return false end
  local memo = {}
  if flow then
    for q = 1, #o, 6 do
      local a, b, c, d = o[q], o[q + 1], o[q + 2], o[q + 5]
      local function mid(u, w)
        local x, z = (u[1] + w[1]) / 2, (u[3] + w[3]) / 2
        local k = floor(x * 2) .. "," .. floor(z * 2)
        local m = memo[k]
        if not m then
          local lx, lz = fr:toLocal(x, z)
          local own = rivers(lx, lz)
          local _, other = rivers(lx, lz, own, 0.45) -- (well inside the other: the two flows lie over each other at the mouth and blend)
          m = { own or 0, ((other and own and other < own) or pool(lx, lz, 0.72)) and 1 or 0, 0 }
          if seg.kindL and own and R[own] then -- the land on both sides, past the banks
            local rv = R[own]
            local _, _, ux, uz = RR.nearest(rv, lx, lz)
            local n, w = 0, rv.hw + (rv.bank or 60) + 30
            if ux then for sd = -1, 1, 2 do local okK, kd = pcall(seg.kindL, lx + ux * w * sd, lz + uz * w * sd, true); if okK and kd ~= require("src.colosseum.plus.road.Terrain").KIND.green then n = n + 0.5 end end end
            m[3] = n
          end
          memo[k] = m
        end
        return m
      end
      local m0, m1 = mid(a, c), mid(b, d)
      for i = q, q + 5 do
        local v = o[i]
        if v then
          local first = v == a or v == c or i == q + 3
          v[7] = first and m0[2] or m1[2]
          v[10] = first and m0[3] or m1[3]
          local lx, lz = fr:toLocal(v[1], v[3])
          local _, other = rivers(lx, lz, first and m0[1] or m1[1])
          if other or pool(lx, lz) then v[6] = v[6] + 22; v[11] = 22 end
        end
      end
    end
  else
    for i = 1, #o do
      local v = o[i]
      if (i - 1) % 3 ~= 0 then local lx, lz = fr:toLocal(v[1], v[3]); local _, inn = rivers(lx, lz); if inn then v[6] = 12 end end
    end
  end
  return o
end

local function lightOf(f)
  local RP, HG = package.loaded["src.colosseum.plus.road.RoadPatch"], package.loaded["src.colosseum.plus.hm.HmGround"]
  local st = RP and RP.state
  if st and st.f == f and st.isSegment and st.light then return st.light, true end
  return HG and HG.state and HG.state.f == f and HG.state.light or nil, false
end
local function begin(s, f, vp, look, place)
  local g = love.graphics
  local L = M.LOOK[look] or M.LOOK.pool
  local light, road = lightOf(f)
  g.setShader(s)
  s:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  s:send("flipY", -1)
  SG.sendLight(s, light, nil, love.timer.getTime(), 0.3)
  local wx, wz, ws = SG.wind(nil)
  SG.send(s, "wind", { wx, wz, ws * L[3] })
  local ex, ey, ez = SG.eyeOf(f)
  SG.send(s, "eye", { ex or 0, ey or 300, ez or 0 })
  SG.send(s, "place", place or { 0, 0, 0, 0 })
  SG.send(s, "look", { L[1], L[2], look == "pool" and 0.55 or 0.4, L[4] })
  SG.send(s, "rapid", look == "rapids" and 1 or 0)
  local low = light and light.low or { 0.6, 0.6, 0.6 }
  local fog = road and light.fog
  if fog then SG.send(s, "fogCol", { fog[3], fog[4], fog[5] }); SG.send(s, "fogK", { fog[1], 1 / max(1, fog[2] - fog[1]), 1 })
  else SG.send(s, "fogCol", { low[1], low[2], low[3] }); SG.send(s, "fogK", { 0, 0, 0 }) end
  g.setDepthMode("lequal", false); g.setBlendMode("alpha"); g.setMeshCullMode("none"); g.setColor(1, 1, 1, 1)
end

function M.build(f, verts, look, tile, seg)
  if not (love and love.graphics) or #verts == 0 then return nil, "nothing" end
  local s = M.shader(lowNow())
  if not s then return nil, M.lastShaderError or "off" end
  local v = M.convert(verts, look, tile)
  local okJ, eJ = pcall(M.join, v, look, seg)
  if not okJ then M.lastDrawError = "join: " .. tostring(eJ) end
  local obj = { mesh = love.graphics.newMesh(FMT, v, "triangles", "static"), look = look, f = f }
  M.stats.builds = M.stats.builds + 1
  function obj:draw(vp)
    local s2 = self.mesh and M.shader(lowNow())
    if not s2 then return 0 end
    local g = love.graphics
    g.push("all")
    local ok, e = pcall(function() begin(s2, self.f, vp, self.look); g.draw(self.mesh) end)
    g.pop()
    if not ok then M.lastDrawError = tostring(e); return 0 end
    M.stats.draws = M.stats.draws + 1
    return 1
  end
  function obj:release() if self.mesh then pcall(self.mesh.release, self.mesh); self.mesh = nil end end
  return obj
end

-- the hm pools: marked by DiscWater.hmWater (mesh._pw = { r }); one mesh a shape
local hm = {}
local function hmMesh(r)
  local key = type(r) == "table" and tostring(r[2]) .. ":" .. tostring(r[1]) or tostring(r)
  if hm[key] == nil then
    local v = require("src.colosseum.plus.water.DiscWater").discVerts(r, 0.86, 1, nil, 40)
    hm[key] = #v > 0 and love.graphics.newMesh(FMT, M.convert(v, "pool", 1), "triangles", "static") or false
  end
  return hm[key]
end
function M.drawHm(f, vp)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local list = HO and HO.state and HO.state.f == f and HO.state.list
  if not list then return 0 end
  local s, n = nil, 0
  local g = love.graphics
  for _, o in ipairs(list) do
    local a = o.kind == "water" and o.actor
    local m = a and not a.hidden and a.m and a.m.mesh
    if m and m._pw then
      if not s then s = M.shader(lowNow()); if not s then return 0 end; g.push("all"); begin(s, f, vp, "pool") end
      local mesh = hmMesh(m._pw.r)
      if mesh then SG.send(s, "place", { a.x or o.x, a.y or o.y or 0, a.z or o.z, 1 }); g.draw(mesh); n = n + 1 end
    end
  end
  if s then g.pop() end
  M.stats.hm = n
  return n
end

return M
