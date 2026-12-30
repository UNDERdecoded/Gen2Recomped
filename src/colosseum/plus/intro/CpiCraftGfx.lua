-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS (cpcraft1): THE HUNTER CRAFT'S SURFACES AND LAMPS. USER 2026-12-26: "Add more detail to all the
-- vehicles textures, refelectiosn, real time lighting lamps from their vehicles, bumpmaps etc more detail".
-- CpiCraft's .glb parts are vertex-coloured (the livery + baked light, no UVs). This module re-bakes each craft into
-- per-material meshes with BOX-MAPPED UVs + tangents (the triangle's dominant axis picks the projection; model units /
-- M.TILE[family] per texture repeat) and draws them through its own shader:
--   * TEXTURES (original, python-made: tools/colosseum_plus/assets/make_craft_textures_cpcraft1.py ->
--     data/textures/craft_*.png, seamless 512 px): per family a painted-panel set (panel seams, rivets, chipped edges,
--     scratches, grime / soot / rust / salt, stencil decals) + shared metal (brushed, bolts), hazard stripes and rubber /
--     louvres. Albedo RGB = a detail multiplier on the vertex colour (x2), A = a decal that replaces it.
--   * NORMAL MAPS: tangent-space (A = a roughness offset), per-material roughness / metalness / clear coat from the vertex
--     colour class (M.classify: red livery, black satin paint, gunmetal, chrome, hazard yellow, rubber).
--   * REFLECTIONS: Schlick Fresnel on an environment = the shot's own sky gradient (zenith / horizon / ground) with a
--     horizon band, blurred by roughness; a clear-coat layer on the paint; the canopy glass (glassMode) is mostly
--     reflection with streaks, alpha rising at grazing angles.
--   * REAL-TIME LIGHTS: the shot's 4 point lights (S.env.points, as LIT) + up to M.MAX (low: M.MAX_LOW) craft lights per
--     frame - spot lamps (searchlights, headlamps; smooth cone edge, windowed inverse-square fall-off), engine glows,
--     visor glows, muzzle flashes, explosions - so craft light each other. M.commit puts the nearest lamps' lit POOLS
--     into the free S.env.points slots, so the terrain / water / the legendary (every shader reading env.points) is lit
--     too. Spot lamps with cone = true also get a VOLUMETRIC cone (an additive soft mesh, M.drawCones; not on low).
-- API:
--   CpiCraftGfx.build(ids, kind)            -> { {mesh, group}... } (nil when the textures or meshes are missing)
--   CpiCraftGfx.draw(R, S, cg, model, o)    -> true when drawn (o = { tint, family }); false -> the caller's R:lit fallback
--   CpiCraftGfx.drawGlass(R, S, mesh, model, alpha, tint) -> true when drawn
--   CpiCraftGfx.begin(S) / add(S, light) / flash(S, pos, col, range) / commit(S, o)   the frame's craft light list:
--      light = { pos, col = {r,g,b}, range, dir = unit (spot) | nil, cut = cos half-angle, cone = true, pool = world pos,
--      poolCol, pri }; commit sorts by distance to the camera (pri divides it), keeps M.MAX, injects pools
--   CpiCraftGfx.drawCones(R, S)             the volumetric cones of this frame's selected spot lamps (glass pass)
--   CpiCraftGfx.ON / LIGHTS / CONES / NORMALS   switches (ON = false: every caller falls back to the old LIT look)
-- Low / phone preset (cpcraft2, was: no normal-map fetch, 3-4 lights, no cones): normal maps one mip softer, 5 craft
-- lights, the lighter cone mesh, capped specular. GLES 2 safe (constant loop bounds,
-- uniform-only branches); a compile failure or missing texture turns ON off (the old look). Original code. -- cpcraft1

local Glb = require("src.colosseum.plus.intro.CpiGlb")
local M = {}
M.ON, M.LIGHTS, M.CONES, M.NORMALS = true, true, true, true
M.MAX, M.MAX_LOW = 8, 5 -- (low 3: the boat chase's phone frame budget) -- cpcraft2: 5 (USER: next-gen on phones too)
-- cpcraft2 (USER 2026-12-27: "Ship the game with next gen on even for phones we want the bump maps and light beams on even
-- on phones"): the low / phone preset keeps the normal maps (hq 0.5: normal-mapped, capped specular; normal maps sampled
-- one mip softer - M.NRM_BIAS_LOW), the volumetric cones + ground spots (a lighter cone mesh, M.CONE_LOW) and 5 lights.
-- Only a device that can't compile the shader falls back (ON = false).
M.NRM_BIAS_LOW = -1.0
M.CONE_SEG, M.CONE_LOW = { 20, 6 }, { 10, 3 }
M.CONE_FAR = { 45, 260, 2.2, 1.7 } -- far searchlight read: from 45 to 260 u the cone's brightness x up to 2.2, radius x up to 1.7
M.DIR = "src/colosseum/plus/data/textures/"
M.stats = { built = 0, draws = 0, glass = 0, cones = 0, lights = 0, pools = 0, fails = 0, err = nil }
M.FAMILY = { bike = "bike", gunship = "gunship", boat = "boat", sub = "sub", drone = "drone", swarm = "drone" }
M.TILE = { bike = 3.4, gunship = 7.5, boat = 5.5, sub = 6.5, drone = 4.4 } -- model units per texture repeat
M.GROUPS = { "paint", "metal", "hazard", "rubber" }
-- material classes: group, roughness, metalness, clear coat
M.MAT = {
  red = { "paint", 0.30, 0.0, 1.0 },
  black = { "paint", 0.44, 0.1, 0.55 },
  metal = { "metal", 0.36, 0.85, 0.0 },
  chrome = { "metal", 0.14, 1.0, 0.0 },
  hazard = { "hazard", 0.55, 0.0, 0.25 },
  rubber = { "rubber", 0.86, 0.0, 0.0 },
}
M.FORMAT = { { "VertexPosition", "float", 3 }, { "VertexNormal", "float", 3 }, { "VertexColor", "float", 4 }, { "VertexTexCoord", "float", 2 },
  { "VertexTangent", "float", 3 }, { "VertexMat", "float", 3 } }

-- (pure) the material class of a baked vertex colour (sRGB 0..1)
function M.classify(r, g, b)
  local mx, mn = math.max(r, g, b), math.min(r, g, b)
  if mx < 0.055 then return "rubber" end
  if r > 0.3 and g > 0.24 and b < g * 0.6 and r - b > 0.18 then return "hazard" end
  if r > g * 1.8 and r > 0.18 then return "red" end
  if mx < 0.17 then return "black" end
  if mx > 0.48 and mx - mn < 0.15 then return "chrome" end
  return "metal"
end

-- (pure) box-mapping frame for a face normal: the tangent (u axis) and bitangent (v axis) in model space
function M.frame(nx, ny, nz)
  local ax, ay, az = math.abs(nx), math.abs(ny), math.abs(nz)
  local t
  if ax >= ay and ax >= az then t = { 0, 0, nx >= 0 and -1 or 1 }
  elseif ay >= az then t = { 1, 0, 0 }
  else t = { nz >= 0 and 1 or -1, 0, 0 } end
  local n = (ax >= ay and ax >= az) and { nx >= 0 and 1 or -1, 0, 0 } or (ay >= az) and { 0, ny >= 0 and 1 or -1, 0 } or { 0, 0, nz >= 0 and 1 or -1 }
  local b = { n[2] * t[3] - n[3] * t[2], n[3] * t[1] - n[1] * t[3], n[1] * t[2] - n[2] * t[1] }
  return t, b
end

-- (pure) the vertex rows of the given glb triangle lists, split by material group: { paint = {rows}, ... }
function M.rows(trisLists, kind, li0)
  local fam = M.FAMILY[kind] or "gunship"
  local s = 1 / (M.TILE[fam] or 6)
  local out = { paint = {}, metal = {}, hazard = {}, rubber = {} }
  for li1, tris in ipairs(trisLists) do
    local li = li1 + (li0 or 0)
    local ou, ov = (li * 0.37) % 1, (li * 0.61) % 1 -- (each part's own offset: the decals don't line up part to part)
    for _, t in ipairs(tris) do
      local a, b, c = t[1], t[2], t[3]
      local cr, cg, cb = (a[7] + b[7] + c[7]) / 3, (a[8] + b[8] + c[8]) / 3, (a[9] + b[9] + c[9]) / 3
      local mat = M.MAT[M.classify(cr, cg, cb)]
      local e1 = { b[1] - a[1], b[2] - a[2], b[3] - a[3] }
      local e2 = { c[1] - a[1], c[2] - a[2], c[3] - a[3] }
      local fx, fy, fz = e1[2] * e2[3] - e1[3] * e2[2], e1[3] * e2[1] - e1[1] * e2[3], e1[1] * e2[2] - e1[2] * e2[1]
      if fx * fx + fy * fy + fz * fz < 1e-12 then fx, fy, fz = a[4] + b[4] + c[4], a[5] + b[5] + c[5], a[6] + b[6] + c[6] end
      local tg, bt = M.frame(fx, fy, fz)
      local rows = out[mat[1]]
      for _, p in ipairs({ a, b, c }) do
        local u = (p[1] * tg[1] + p[2] * tg[2] + p[3] * tg[3]) * s + ou
        local v = (p[1] * bt[1] + p[2] * bt[2] + p[3] * bt[3]) * s + ov
        rows[#rows + 1] = { p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], 0, u, v, tg[1], tg[2], tg[3], mat[2], mat[3], mat[4] }
      end
    end
  end
  return out
end

-- ---- textures ----------------------------------------------------------------------------------------------------------
local texCache = {}
local texData = {} -- cpcraft2: decoded ImageData waiting for its upload (the warm-up's split: decode one frame, upload the next)
local nrmLow -- cpcraft2: the mip bias state applied to the normal maps
function M.nrmBias(low)
  local want = low and true or false
  if nrmLow == want then return end
  nrmLow = want
  for name, im in pairs(texCache) do
    if im and name:find("_nrm", 1, true) then pcall(im.setMipmapFilter, im, "linear", want and M.NRM_BIAS_LOW or 0) end
  end
end
local function tex(name)
  if texCache[name] ~= nil then return texCache[name] or nil end
  local ok, img = pcall(function()
    local src = texData[name] or (M.DIR .. name .. ".png") -- cpcraft2: (already decoded by warmStep)
    texData[name] = nil
    local im = love.graphics.newImage(src, { mipmaps = true })
    im:setWrap("repeat", "repeat")
    local aniso = 1
    pcall(function() local lim = love.graphics.getSystemLimits(); aniso = math.min(4, lim.anisotropy or 1) end)
    im:setFilter("linear", "linear", aniso)
    pcall(im.setMipmapFilter, im, "linear", (nrmLow and name:find("_nrm", 1, true)) and M.NRM_BIAS_LOW or 0) -- (cpcraft2: low bias)
    return im
  end)
  texCache[name] = ok and img or false
  if not ok then M.stats.err = "tex " .. name .. ": " .. tostring(img) end
  return texCache[name] or nil
end
function M.texPair(group, fam)
  local base = (group == "paint") and ("craft_paint_" .. fam) or ("craft_" .. group)
  return tex(base .. "_alb"), tex(base .. "_nrm")
end

-- one warm-up step a call (a texture decode + mipmaps, a shader compile, the cone / disc meshes): the open card's frame
-- budget instead of the first chase frame. Returns true when everything is ready (or can't be: no graphics).
M.WARM = { "paint_bike", "paint_gunship", "paint_boat", "paint_sub", "paint_drone", "metal", "hazard", "rubber" }
-- cpcraft2: each texture in two steps (PNG decode -> ImageData; then the upload + mipmaps), the shader compile alone, the
-- cone meshes alone; M.stats.warmMax / warmWorst = the slowest step (ms, which) for the timing check (< 33 ms a frame)
function M.warmStep()
  if not (M.ON and love and love.graphics and love.graphics.newImage) then return true end
  M._warm = M._warm or 1
  local i = M._warm
  M._warm = i + 1
  local nT = #M.WARM * 2
  local tm = love.timer and love.timer.getTime
  local t0 = tm and tm()
  local what, done = nil, false
  if i <= nT * 2 then
    local j = math.ceil(i / 2)
    local b = M.WARM[math.ceil(j / 2)]
    local name = "craft_" .. b .. ((j % 2 == 1) and "_alb" or "_nrm")
    if i % 2 == 1 then -- decode only
      if texCache[name] == nil and not texData[name] and love.image and love.image.newImageData then
        local okD, d = pcall(love.image.newImageData, M.DIR .. name .. ".png")
        if okD then texData[name] = d end
      end
      what = "decode " .. name
    else tex(name); what = "upload " .. name end
  elseif i == nT * 2 + 1 then M.shader(); what = "shader"
  elseif i == nT * 2 + 2 then M.coneWarm(); what = "cones"
  else done = true end
  if t0 and what then
    local ms = (tm() - t0) * 1000
    if ms > (M.stats.warmMax or -1) then M.stats.warmMax, M.stats.warmWorst = ms, what end
  end
  return done
end

-- incremental build: one glb part's rows per call, then the meshes; st = { ids, kind } -> returns (cg | nil, done)
function M.buildStep(st)
  if not M.ON then return nil, true end
  st.i = st.i or 1
  st.acc = st.acc or { paint = {}, metal = {}, hazard = {}, rubber = {} }
  if st.i <= #st.ids then
    local m = Glb.load(st.ids[st.i])
    if m then
      st.n = (st.n or 0) + 1
      local r = M.rows({ m.tris }, st.kind, st.i - 1)
      for g, list in pairs(r) do local a = st.acc[g]; for _, row in ipairs(list) do a[#a + 1] = row end end
    end
    st.i = st.i + 1
    return nil, false
  end
  if not st.n then return nil, true end
  return M.meshes(st.acc, st.kind), true
end
function M.build(ids, kind)
  local st = { ids = ids, kind = kind }
  for _ = 1, #ids + 1 do local cg, done = M.buildStep(st); if done then return cg end end
  return nil
end
function M.meshes(rows, kind)
  local fam = M.FAMILY[kind] or "gunship"
  local out = { family = fam }
  for _, g in ipairs(M.GROUPS) do
    if #rows[g] > 0 then
      local alb, nrm = M.texPair(g, fam)
      if not (alb and nrm) then return nil end
      local ok, mesh = pcall(love.graphics.newMesh, M.FORMAT, rows[g], "triangles", "static")
      if not ok then M.stats.err = tostring(mesh); return nil end
      out[#out + 1] = { mesh = mesh, group = g, alb = alb, nrm = nrm, n = #rows[g] }
    end
  end
  M.stats.built = M.stats.built + 1
  return out
end

-- ---- the shader --------------------------------------------------------------------------------------------------------
M.SRC = [[
varying vec3 vN; varying vec3 vW; varying vec4 vC; varying vec2 vUV; varying vec3 vT; varying vec3 vMat;
#ifdef VERTEX
uniform mat4 viewProj; uniform mat4 model; uniform float flipY;
attribute vec3 VertexNormal; attribute vec3 VertexTangent; attribute vec3 VertexMat;
vec4 position(mat4 tp, vec4 vp) {
  vec4 w = model * vec4(vp.xyz, 1.0);
  vW = w.xyz; vN = (model * vec4(VertexNormal, 0.0)).xyz; vT = (model * vec4(VertexTangent, 0.0)).xyz;
  vC = VertexColor; vUV = VertexTexCoord.xy; vMat = VertexMat;
  vec4 p = viewProj * w; p.y *= flipY; return p;
}
#endif
#ifdef PIXEL
uniform Image albTex; uniform Image nrmTex;
uniform vec3 sunDir; uniform vec3 sunCol; uniform vec3 ambTop; uniform vec3 ambBot; uniform vec3 eye;
uniform vec3 fogCol; uniform float fogDen; uniform float alphaMul; uniform float emitMul; uniform vec3 tint;
uniform vec3 pPos[4]; uniform vec3 pCol[4];
uniform vec3 lPos[8]; uniform vec4 lCol[8]; uniform vec4 lDir[8]; uniform float nL;
uniform vec3 zenith; uniform vec3 horizon; uniform float hq; uniform float glassMode; uniform float time;
vec3 envAt(vec3 r, float rough) {
  vec3 sky = mix(horizon, zenith, pow(clamp(r.y, 0.0, 1.0), 0.55));
  vec3 gnd = mix(horizon * 0.6, ambBot * 0.75, clamp(-r.y * 3.0, 0.0, 1.0));
  vec3 e = r.y > 0.0 ? sky : gnd;
  e += horizon * exp(-abs(r.y) * mix(36.0, 4.0, rough)) * 0.4 * (1.0 - rough); // the bright horizon line chrome shows
  vec3 avg = (zenith + horizon + ambBot) * 0.3333;
  return mix(e, avg, rough * rough);
}
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  vec3 n0 = normalize(vN);
  vec3 v = normalize(eye - vW);
  if (dot(n0, v) < 0.0) n0 = -n0;
  vec3 n = n0;
  float rough = vMat.x; float metal = vMat.y; float coat = vMat.z;
  vec3 base = vC.rgb * tint;
  float em = vC.a * emitMul;
  float a = alphaMul;
  if (glassMode < 0.5) {
    vec4 al = Texel(albTex, vUV);
    base = mix(base * al.rgb * 2.0, al.rgb * 0.75 * tint, al.a);
    if (hq > 0.25) { // cpcraft2: the low preset (hq 0.5) keeps the normal map
      vec4 nm = Texel(nrmTex, vUV);
      vec3 tn = nm.xyz * 2.0 - 1.0;
      vec3 T = vT - n0 * dot(n0, vT);
      float tl = dot(T, T);
      if (tl > 1e-8) {
        T *= inversesqrt(tl);
        vec3 B = cross(n0, T);
        n = normalize(T * tn.x + B * tn.y + n0 * max(tn.z, 0.2));
      }
      rough = clamp(rough + (nm.a - 0.5) * 0.6, 0.05, 1.0);
    }
  } else {
    rough = 0.06; metal = 0.0; coat = 0.0; // (the glass keeps LIT's tinted body colour; the reflection goes on top)
  }
  float nv = max(dot(n, v), 0.001);
  float r4 = max(rough * rough * rough * rough, 0.0004);
  float shin = min(2.0 / r4 - 2.0, hq > 0.75 ? 2048.0 : 256.0); // cpcraft2: (0.75: low's hq 0.5 keeps the capped highlight)
  float specN = (shin + 8.0) * 0.04;
  vec3 F0 = mix(vec3(0.04), clamp(base * 1.8, 0.0, 1.0), metal);
  vec3 L = -sunDir;
  float nl = max(dot(n, L), 0.0);
  vec3 amb = mix(ambBot, ambTop, n.y * 0.5 + 0.5);
  vec3 dif = amb + sunCol * nl;
  vec3 spc = sunCol * pow(max(dot(n, normalize(v + L)), 0.0), shin) * specN * nl;
  for (int i = 0; i < 4; i++) {
    vec3 dl = pPos[i] - vW; float dd = dot(dl, dl);
    vec3 ln = dl * inversesqrt(max(dd, 0.0001));
    float att = 1.0 / (1.0 + dd * 0.00035);
    float d2 = max(dot(n, ln), 0.0);
    dif += pCol[i] * d2 * att;
    spc += pCol[i] * pow(max(dot(n, normalize(v + ln)), 0.0), shin) * specN * d2 * att;
  }
  for (int i = 0; i < 8; i++) {
    if (float(i) >= nL) break;
    vec3 dl = lPos[i] - vW; float dd = dot(dl, dl);
    float r2 = lCol[i].w * lCol[i].w;
    float win = clamp(1.0 - dd / r2, 0.0, 1.0);
    float att = win * win / (1.0 + 25.0 * dd / r2);
    vec3 ln = dl * inversesqrt(max(dd, 0.0001));
    if (lDir[i].w > -1.5) att *= smoothstep(lDir[i].w, lDir[i].w + 0.07, dot(-ln, lDir[i].xyz));
    float d2 = max(dot(n, ln), 0.0);
    dif += lCol[i].rgb * d2 * att;
    spc += lCol[i].rgb * pow(max(dot(n, normalize(v + ln)), 0.0), shin) * specN * d2 * att;
  }
  float fv = pow(1.0 - nv, 5.0);
  vec3 F = F0 + (max(vec3(1.0 - rough), F0) - F0) * fv;
  vec3 r = reflect(-v, n);
  vec3 env = envAt(r, rough);
  vec3 kd = (vec3(1.0) - F) * (1.0 - metal * 0.85);
  vec3 col = base * dif * kd + spc * mix(vec3(1.0), clamp(base * 2.2, 0.0, 1.0), metal) * mix(F0, vec3(1.0), 0.5) + env * F * (1.0 - rough * 0.5);
  if (coat > 0.0) { // the livery's clear coat: a sharp second reflection on the paint (the unbumped normal)
    vec3 rc = reflect(-v, n0);
    float fc = 0.04 + 0.96 * pow(1.0 - max(dot(n0, v), 0.0), 5.0);
    col += coat * fc * (envAt(rc, 0.08) * 0.55 + sunCol * pow(max(dot(rc, L), 0.0), hq > 0.75 ? 900.0 : 180.0) * 2.0); // cpcraft2: 0.75
  }
  if (glassMode > 0.5) { // the canopy: reflection streaks + Fresnel opacity
    float st = pow(max(sin(r.x * 7.0 + r.y * 3.0 + r.z * 2.0), 0.0), 14.0) * 0.35 + pow(max(sin(r.x * 2.3 - r.y * 5.0 + 1.3), 0.0), 30.0) * 0.25;
    col += (env + horizon * st) * (0.25 + 0.75 * fv) * 0.9;
    a = clamp(alphaMul + fv * 0.75 + st * 0.3, 0.0, 1.0);
  }
  col = mix(col, base * 2.4, clamp(em, 0.0, 1.0));
  float f = 1.0 - exp(-fogDen * length(eye - vW));
  col = mix(col, fogCol, clamp(f, 0.0, 1.0));
  return vec4(col, a);
}
#endif
]]

local sh
local function shader()
  if sh == nil then
    local ok, s = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(M.SRC))
    if not ok then M.stats.fails = M.stats.fails + 1; M.stats.err = tostring(s); print("cpcraft1 shader: " .. tostring(s)); s = false; M.ON = false end
    sh = s
  end
  return sh or nil
end
M.shader = shader
local function send(s, k, ...) pcall(s.send, s, k, ...) end
local function sendMat(s, name, m)
  pcall(s.send, s, name, "row", { { m[1], m[2], m[3], m[4] }, { m[5], m[6], m[7], m[8] }, { m[9], m[10], m[11], m[12] }, { m[13], m[14], m[15], m[16] } })
end
local IDENT = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
local NOWHERE = { 0, -99999, 0 }

-- the frame's uniforms (env, sky, lights), sent once per frame (env.vp is a new table every frame) and light selection
local lastVp, lastSel, lastLow
local function frameUniforms(s, R, S)
  local env = S.env
  local low = (R and R.low) or S.low
  if lastVp == env.vp and lastSel == S._clSel and lastLow == low then return end
  lastVp, lastSel, lastLow = env.vp, S._clSel, low
  sendMat(s, "viewProj", env.vp)
  send(s, "flipY", env.flipY or -1)
  send(s, "sunDir", env.sunDir or { 0, -1, 0 }); send(s, "sunCol", env.sunCol or { 1, 1, 1 })
  send(s, "ambTop", env.ambTop or { 0.3, 0.3, 0.3 }); send(s, "ambBot", env.ambBot or { 0.1, 0.1, 0.1 })
  send(s, "eye", env.eye or { 0, 0, 0 }); send(s, "fogCol", env.fogCol or { 0, 0, 0 }); send(s, "fogDen", env.fogDen or 0)
  local pp, pc = {}, {}
  local pts = (S._clEnv == env and S._clPts0) or env.points -- (the craft get the lamps themselves: not their ground pools as well)
  for i = 1, 4 do local p = pts and pts[i]; pp[i] = p and p[1] or NOWHERE; pc[i] = p and p[2] or { 0, 0, 0 } end
  send(s, "pPos", unpack(pp)); send(s, "pCol", unpack(pc))
  local sky = S.sky or {}
  send(s, "zenith", sky.zenith or env.ambTop or { 0.3, 0.4, 0.6 }); send(s, "horizon", sky.horizon or env.fogCol or { 0.6, 0.65, 0.7 })
  send(s, "hq", (not M.NORMALS) and 0 or (((R and R.low) or S.low) and 0.5 or 1)) -- cpcraft2: low = 0.5 (normal maps kept)
  M.nrmBias(low)
  send(s, "time", S.T or 0)
  local sel = (M.LIGHTS and S._clEnv == env and S._clSel) or {}
  local lp, lc, ld = {}, {}, {}
  for i = 1, 8 do
    local l = sel[i]
    if l then
      lp[i] = l.pos; lc[i] = { l.col[1], l.col[2], l.col[3], l.range or 20 }
      ld[i] = l.dir and { l.dir[1], l.dir[2], l.dir[3], l.cut or 0.9 } or { 0, -1, 0, -2 }
    else lp[i] = NOWHERE; lc[i] = { 0, 0, 0, 1 }; ld[i] = { 0, -1, 0, -2 } end
  end
  send(s, "lPos", unpack(lp)); send(s, "lCol", unpack(lc)); send(s, "lDir", unpack(ld))
  send(s, "nL", #sel)
end

function M.draw(R, S, cg, model, o)
  if not (M.ON and cg and S and S.env and S.env.vp and love and love.graphics) then return false end
  local s = shader()
  if not s then return false end
  local g = love.graphics
  local ok, e = pcall(function()
    g.setShader(s)
    frameUniforms(s, R, S)
    sendMat(s, "model", model or IDENT)
    send(s, "tint", (o and o.tint) or { 1, 1, 1 }); send(s, "alphaMul", 1); send(s, "emitMul", 1); send(s, "glassMode", 0)
    for _, part in ipairs(cg) do
      send(s, "albTex", part.alb); send(s, "nrmTex", part.nrm)
      g.draw(part.mesh)
    end
  end)
  if R and R.litSh then g.setShader(R.litSh) else g.setShader() end
  if not ok then M.stats.err = tostring(e); M.ON = false; return false end
  M.stats.draws = M.stats.draws + 1
  return true
end

function M.drawGlass(R, S, mesh, model, alpha, tint)
  if not (M.ON and mesh and S and S.env and S.env.vp) then return false end
  local s = shader()
  local alb, nrm = M.texPair("metal")
  if not (s and alb) then return false end
  local g = love.graphics
  local ok, e = pcall(function()
    g.setShader(s)
    frameUniforms(s, R, S)
    sendMat(s, "model", model or IDENT)
    send(s, "tint", tint or { 1, 1, 1 }); send(s, "alphaMul", alpha or 0.3); send(s, "emitMul", 0); send(s, "glassMode", 1)
    send(s, "albTex", alb); send(s, "nrmTex", nrm)
    g.draw(mesh)
  end)
  if R and R.litSh then g.setShader(R.litSh) else g.setShader() end
  if not ok then M.stats.err = tostring(e); return false end
  M.stats.glass = M.stats.glass + 1
  return true
end

-- ---- the frame's craft lights --------------------------------------------------------------------------------------------
function M.begin(S) if S then S._cl = {} end end
function M.add(S, l)
  if not (S and l and l.pos and l.col) then return end
  S._cl = S._cl or {}
  S._cl[#S._cl + 1] = l
end
function M.flash(S, pos, col, range, pri)
  M.add(S, { pos = pos, col = col or { 2.4, 1.6, 0.8 }, range = range or 40, pri = pri or 3, pool = pos, poolCol = { (col or { 2.4, 1.6, 0.8 })[1] * 0.5, (col or { 2.4, 1.6, 0.8 })[2] * 0.5, (col or { 2.4, 1.6, 0.8 })[3] * 0.5 } })
end
-- (pure-ish) sort + select; injects pools into a COPY of S.env (its points table copied too: shot tables stay untouched)
function M.select(list, eye, maxN)
  local sc = {}
  for i, l in ipairs(list) do
    local d = eye and math.sqrt((l.pos[1] - eye[1]) ^ 2 + (l.pos[2] - eye[2]) ^ 2 + (l.pos[3] - eye[3]) ^ 2) or 0
    sc[i] = { l = l, k = math.max(0, d - (l.range or 20) * 0.5) / (l.pri or 1) }
  end
  table.sort(sc, function(a, b) return a.k < b.k end)
  local out = {}
  for i = 1, math.min(maxN, #sc) do out[i] = sc[i].l end
  return out
end
function M.commit(S, o)
  if not S then return 0 end
  local list = S._cl or {}
  S._cl = nil
  local env = S.env
  if not (M.ON and M.LIGHTS and env) then S._clSel, S._clEnv = nil, nil; return 0 end
  local sel = M.select(list, S.cam and S.cam.eye, S.low and M.MAX_LOW or M.MAX)
  local e2 = {}
  for k, v in pairs(env) do e2[k] = v end
  local pts = {}
  for i, p in ipairs(env.points or {}) do pts[i] = p end
  local np = 0
  for _, l in ipairs(sel) do
    if #pts >= 4 then break end
    if l.pool and l.poolCol then pts[#pts + 1] = { l.pool, l.poolCol }; np = np + 1 end
  end
  e2.points = pts
  S.env = e2
  S._clSel, S._clEnv, S._clPts0 = sel, e2, env.points
  M.stats.lights, M.stats.pools = #sel, np
  return #sel
end

-- ---- volumetric cones --------------------------------------------------------------------------------------------------
M.CONE = [[
varying vec3 vN; varying vec3 vW; varying float vU; varying float vR;
#ifdef VERTEX
uniform mat4 viewProj; uniform mat4 model; uniform float flipY;
attribute vec3 VertexNormal;
vec4 position(mat4 tp, vec4 vp) {
  vec4 w = model * vec4(vp.xyz, 1.0);
  vW = w.xyz; vN = (model * vec4(VertexNormal, 0.0)).xyz; vU = vp.z; vR = length(vp.xy);
  vec4 p = viewProj * w; p.y *= flipY; return p;
}
#endif
#ifdef PIXEL
uniform vec3 eye; uniform vec3 col; uniform float amt; uniform float time; uniform float discMode;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc) {
  if (discMode > 0.5) { // the lamp's lit spot on the ground: a soft ellipse, hot in the middle
    float q = clamp(1.0 - vR * vR, 0.0, 1.0);
    return vec4(col * (q * q * 0.7 + q * q * q * q * 0.6) * amt, 1.0);
  }
  vec3 v = normalize(eye - vW);
  float edge = pow(abs(dot(normalize(vN), v)), 1.6);          // soft rim: the cone's sides fade where seen edge-on
  float along = pow(1.0 - clamp(vU, 0.0, 1.0), 1.5) * smoothstep(0.0, 0.06, vU);
  float dust = 0.85 + 0.15 * sin(vW.x * 0.21 + vW.y * 0.17 + time * 1.3) * sin(vW.z * 0.19 - time * 0.9);
  float near = smoothstep(3.0, 40.0, length(eye - vW));          // (the lens inside / at a beam: no screen-filling wash)
  return vec4(col * edge * along * amt * dust * near, 1.0);
}
#endif
]]
local coneSh, coneMesh, discMesh
local coneMeshLo -- cpcraft2: the low preset's lighter cone (M.CONE_LOW)
-- (pure) how dark the shot is: 0 = full daylight (cones / pools faint), 1 = night (they read strongly)
function M.nightK(env)
  if not env then return 0.5 end
  local sc, at = env.sunCol or { 1, 1, 1 }, env.ambTop or { 0.3, 0.3, 0.3 }
  local lum = (sc[1] + sc[2] + sc[3]) / 3 + (at[1] + at[2] + at[3]) / 3
  return math.max(0.1, math.min(1, (1.35 - lum) / 0.9))
end
local function coneShader()
  if coneSh == nil then
    local ok, s = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(M.CONE))
    if not ok then M.stats.err = "cone: " .. tostring(s); s = false; M.CONES = false end
    coneSh = s
  end
  return coneSh or nil
end
-- a unit cone: apex at the origin, radius 1 at z = 1 (open), smooth side normals
function M.coneRows(seg, rings)
  local v = {}
  for i = 0, seg - 1 do
    local a0, a1 = i / seg * 2 * math.pi, (i + 1) / seg * 2 * math.pi
    for j = 0, rings - 1 do
      local z0, z1 = j / rings, (j + 1) / rings
      local function P(a, z) local c, s = math.cos(a), math.sin(a); local k = 1 / math.sqrt(2); return { c * z, s * z, z, c * k, s * k, -k } end
      local p1, p2, p3, p4 = P(a0, z0), P(a1, z0), P(a1, z1), P(a0, z1)
      for _, q in ipairs({ p1, p4, p3, p1, p3, p2 }) do v[#v + 1] = q end
    end
  end
  return v
end
local function lookBasis(d)
  local up = math.abs(d[2]) < 0.95 and { 0, 1, 0 } or { 1, 0, 0 }
  local x = { up[2] * d[3] - up[3] * d[2], up[3] * d[1] - up[1] * d[3], up[1] * d[2] - up[2] * d[1] }
  local l = math.sqrt(x[1] ^ 2 + x[2] ^ 2 + x[3] ^ 2); x = { x[1] / l, x[2] / l, x[3] / l }
  local y = { d[2] * x[3] - d[3] * x[2], d[3] * x[1] - d[1] * x[3], d[1] * x[2] - d[2] * x[1] }
  return x, y
end
-- the cone shader + the cone / disc meshes (warmStep calls it on the open card; drawCones on first use)
function M.coneWarm()
  local s = coneShader()
  if not s then return nil end
  if not coneMesh then
    local ok, m = pcall(love.graphics.newMesh, { { "VertexPosition", "float", 3 }, { "VertexNormal", "float", 3 } }, M.coneRows(M.CONE_SEG[1], M.CONE_SEG[2]), "triangles", "static") -- (cpcraft2: M.CONE_SEG)
    if not ok then M.CONES = false; return nil end
    coneMesh = m
  end
  if not coneMeshLo then -- cpcraft2
    local ok, m = pcall(love.graphics.newMesh, { { "VertexPosition", "float", 3 }, { "VertexNormal", "float", 3 } }, M.coneRows(M.CONE_LOW[1], M.CONE_LOW[2]), "triangles", "static")
    coneMeshLo = ok and m or coneMesh
  end
  if not discMesh then
    local v = {}
    for i = 0, 23 do
      local a0, a1 = i / 24 * 2 * math.pi, (i + 1) / 24 * 2 * math.pi
      v[#v + 1] = { 0, 0, 0, 0, 0, 1 }; v[#v + 1] = { math.cos(a0), math.sin(a0), 0, 0, 0, 1 }; v[#v + 1] = { math.cos(a1), math.sin(a1), 0, 0, 0, 1 }
    end
    local ok, m = pcall(love.graphics.newMesh, { { "VertexPosition", "float", 3 }, { "VertexNormal", "float", 3 } }, v, "triangles", "static")
    discMesh = ok and m or false
  end
  return s
end
function M.drawCones(R, S)
  if not (M.ON and M.CONES and S and S.env and S.env.vp and S._clEnv == S.env and S._clSel) then return 0 end -- cpcraft2: low too
  local s = M.coneWarm()
  if not (s and coneMesh) then return 0 end
  local cm = ((S.low or (R and R.low)) and coneMeshLo) or coneMesh -- cpcraft2
  local eyeC = S.env.eye or { 0, 0, 0 }
  local CF = M.CONE_FAR
  local g = love.graphics
  local night = M.nightK(S.env)
  local n = 0
  g.push("all")
  local ok, e = pcall(function()
    g.setShader(s); g.setBlendMode("add"); g.setDepthMode("lequal", false); g.setMeshCullMode("none")
    sendMat(s, "viewProj", S.env.vp); send(s, "flipY", S.env.flipY or -1); send(s, "eye", S.env.eye or { 0, 0, 0 }); send(s, "time", S.T or 0)
    for _, l in ipairs(S._clSel) do
      if l.cone and l.dir then
        local len = l.coneLen or (l.range or 40) * 0.8
        local tanA = math.sqrt(math.max(0, 1 - (l.cut or 0.9) ^ 2)) / math.max(0.05, l.cut or 0.9)
        local rr = len * tanA
        local x, y = lookBasis(l.dir)
        local d, p = l.dir, l.pos
        -- cpcraft2 (the Lugia storm's gunship beam vanished at distance): far from the camera the cone is a few pixels wide
        -- and fog-dimmed - brighten it and widen it a little with the distance to its middle (searchlights: pri >= 2 more)
        local mx, my, mz = p[1] + d[1] * len * 0.5 - eyeC[1], p[2] + d[2] * len * 0.5 - eyeC[2], p[3] + d[3] * len * 0.5 - eyeC[3]
        local far = math.max(0, math.min(1, (math.sqrt(mx * mx + my * my + mz * mz) - CF[1]) / (CF[2] - CF[1])))
        local sp = (l.pri or 1) >= 2 and 1 or 0.6
        local fogK = 1 + math.min(1.5, (S.env.fogDen or 0) * 60) * far
        rr = rr * (1 + (CF[4] - 1) * far * sp)
        send(s, "discMode", 0)
        sendMat(s, "model", { x[1] * rr, y[1] * rr, d[1] * len, p[1], x[2] * rr, y[2] * rr, d[2] * len, p[2], x[3] * rr, y[3] * rr, d[3] * len, p[3], 0, 0, 0, 1 })
        local k = (l.coneA or 0.05) * (0.4 + 1.3 * night) * (1 + (CF[3] - 1) * far * sp) * fogK
        send(s, "col", { l.col[1], l.col[2], l.col[3] }); send(s, "amt", k)
        g.draw(cm)
        n = n + 1
        if l.hit and discMesh and night > 0.2 then -- its lit spot on the ground (an ellipse stretched along the beam)
          local hd = { d[1], 0, d[3] }
          local hl = math.sqrt(hd[1] * hd[1] + hd[3] * hd[3])
          if hl < 1e-3 then hd = { 1, 0, 0 } else hd = { hd[1] / hl, 0, hd[3] / hl } end
          local ra = math.min(rr * 3, rr / math.max(0.35, math.abs(d[2])))
          local h = l.hit
          send(s, "discMode", 1)
          sendMat(s, "model", { hd[1] * ra, -hd[3] * rr, 0, h[1], 0, 0, 1, h[2] + 0.35, hd[3] * ra, hd[1] * rr, 0, h[3], 0, 0, 0, 1 })
          send(s, "amt", (l.poolA or 0.22) * night * (l.hitW or 1))
          g.draw(discMesh)
        end
      end
    end
  end)
  g.pop()
  if R and R.litSh then g.setShader(R.litSh) end
  if not ok then M.stats.err = tostring(e); M.CONES = false end
  M.stats.cones = n
  return n
end

return M
