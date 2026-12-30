-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE SCENE PASS, SAME PICTURE FOR LESS GPU TIME (GFX-ANDROID60-4, tag "-- droid604"). Each saving has a switch (true = on).
--
--   CONS   PARALLAX DEPTH writes gl_FragDepth, and a shader that does so is run for every pixel of every triangle, hidden or
--          not: the GPU cannot know the depth before it has run (measured: 1/3 - 1/2 of the scene pass in the league lobby and
--          Phenac). The relief only ever pushes a pixel AWAY from the eye, so the depth is declared "never nearer than the
--          triangle" (ARB / EXT_conservative_depth): what already lies behind the picture is thrown out before the shader
--          runs, what is drawn is worked out as before. The probe asks the driver once; one that refuses keeps the old shader.

local S = { CONS = true }
S.stats = { cons = 0, refused = 0 }

S.EXT = "#extension GL_ARB_conservative_depth : enable\n"
S.REDECL = "\n#ifdef GL_ARB_conservative_depth\nlayout(depth_greater) out float gl_FragDepth;\n#endif\n"

-- pure: LOVE's finished GLSL with the extension line right after #version (it must stand before any code)
function S.withExt(code)
  if type(code) ~= "string" then return code end
  local v = code:match("^%s*#version[^\n]*\n")
  if not v then return code end
  return v .. S.EXT .. code:sub(#v + 1)
end

-- run fn with every pixel stage LOVE builds given the extension line
local function withHook(fn)
  local G = love.graphics
  local o = G._shaderCodeToGLSL
  if type(o) ~= "function" then return fn() end
  G._shaderCodeToGLSL = function(...)
    local vs, ps = o(...)
    return vs, S.withExt(ps)
  end
  local ok, a, b = pcall(fn)
  G._shaderCodeToGLSL = o
  if not ok then error(a, 0) end
  return a, b
end

local can
-- does this driver take the declaration, in the scene shader's own language? (asked once)
function S.can()
  if can == nil then
    can = false
    pcall(function()
      if type(love.graphics._shaderCodeToGLSL) ~= "function" then return end
      -- (LOVE's own GLSL checker does not know the extension's name and skips the block; the driver does not. A driver without
      -- it skips the block too: the shader is the old one then, so "true" here means "safe", not "faster")
      local src = "#ifdef PIXEL" .. S.REDECL
        .. "uniform float k604;\nvoid effect() { love_Canvases[0] = vec4(1.0); love_Canvases[1] = vec4(1.0); gl_FragDepth = clamp(gl_FragCoord.z + k604, 0.0, 1.0); }\n#endif\n"
      local ok, sh = pcall(withHook, function() return love.graphics.newShader(src) end)
      can = ok and sh and true or false
      if not can then S.why = tostring(sh):sub(1, 400) end
      if can then sh:release() end
    end)
  end
  return can
end

-- MEASURED (kit papp): NVIDIA's OpenGL driver takes the words and still runs the shader for every hidden pixel, in GLSL 1.20, 3.30
-- and 4.20. So CONS ships OFF (other drivers were not at hand) and PRE does the work instead.
S.CONS = false
function S.consOn() return S.CONS and S.can() and true or false end

-- ---- PRE: what is hidden is known before it is shaded -----------------------------------------------------
-- Just before a big standing model is drawn, its solid parts (no see-through texel, whole alpha, plain depth rule) are drawn once
-- with a tiny depth-only shader. A pixel of the scene that lies behind them is then given up before parallax, shadows and lights:
--   * scene shaders that write their depth (PARALLAX DEPTH; desktop): into a depth map of their own ("pre"), which the scene
--     shader reads first. The map holds the FARTHEST place the parallax can push that pixel to (same formulas, full depth, no
--     texture read), so a pixel is given up only where the finished picture is certain to be covered;
--   * the others (phones): into the scene's own depth, a hair farther than the model's draw will write; the GPU's own test does
--     the rest.
-- What is given up was painted over in full anyway (solid parts replace the colour, normal, motion and AO), so the picture stays.
S.PRE = true
--   QUICK  the parallax march (12 texture reads a pixel) stops at its hit instead of walking on to the end (GfxSurface)
S.QUICK = true
-- without a map (phones): OFF. Same picture, but MEASURED on the stand-in (GLES, JIT off): + 0.2 - 0.6 ms of processor time for no
-- clear GPU gain, and a phone is short of processor time. Worth a try on a real phone that turns out short of GPU time.
S.PRE_HW = false
S.EPS = 2e-6
S.MIN = 150 -- a model at least this far across (units)
S.stats.pre, S.stats.preParts, S.stats.skipCut = 0, 0, 0
S.VERT = [[
varying float vA;
varying vec4 vClip;
varying vec2 vUv;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
uniform float eps;
uniform float sway;
attribute vec4 VertexNormal;
//FOLIAGE
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vA = VertexColor.a;
    if (sway > 0.5 && VertexNormal.w > 0.03 && VertexNormal.w < 0.97) { // (road cover that moves in the wind: never solid)
        vA = -1000.0;
        if (VertexNormal.w > 0.04 && VertexNormal.w < 0.96 && windFade.y > 0.0) { vertex_position.xyz = foliageMove(vertex_position.xyz, max(VertexNormal.w - 0.06, 0.0) / 0.88); }
    }
    vUv = VertexTexCoord.xy;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    vClip = p;
    p.y *= flipY;
    p.z += eps * p.w;
    return p;
}
#endif
]]
S.PIX_HW = [[
#ifdef PIXEL
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc)
{
    if (vA < 0.999) { discard; }
    return vec4(0.0);
}
#endif
]]
S.PIX_MAP = [[
#ifdef PIXEL
uniform mat4 ngInvProj;
uniform vec4 ngProjZ;
uniform vec4 ngProjW;
uniform vec4 uvSO;       // the part's uv scale, offset
uniform vec4 uvClampBox; // as CmdlMesh
uniform vec3 surf;       // height map size, depth in its texels (0 = no parallax)
uniform float wipe;      // 1 = a soft part: nothing behind it is known hidden
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc)
{
    if (wipe < 0.5 && vA < 0.999) { discard; }
    float dz = 0.0;
    vec4 vp = ngInvProj * vClip;
    vec3 P = vp.xyz / vp.w;
    vec3 dp1 = dFdx(P);
    vec3 dp2 = dFdy(P);
    vec2 buv = vUv * uvSO.xy + uvSO.zw;
    buv = mix(buv, clamp(buv, uvClampBox.zw, vec2(1.0) - uvClampBox.zw), uvClampBox.xy);
    vec2 du1 = dFdx(buv);
    vec2 du2 = dFdy(buv);
    if (surf.z > 0.0) {
        // GfxSurface's ngSurfPrep with the ray at its full length (hitT = 1)
        vec3 V = normalize(-P);
        vec3 Nf = cross(dp1, dp2);
        float nfl = length(Nf);
        if (nfl >= 1e-12) {
            Nf /= nfl;
            if (dot(Nf, V) < 0.0) { Nf = -Nf; }
            vec3 r1 = cross(dp2, Nf);
            vec3 r2 = cross(Nf, dp1);
            float det = dot(dp1, r1);
            if (abs(det) >= 1e-24) {
                vec3 gu = (r1 * du1.x + r2 * du2.x) / det;
                vec3 gv = (r1 * du1.y + r2 * du2.y) / det;
                float tpw = 0.5 * (length(gu) * surf.x + length(gv) * surf.y);
                if (tpw >= 0.5e-8) {
                    float NdV = max(dot(Nf, V), 0.0);
                    float Dw = surf.z * smoothstep(0.04, 0.29, NdV) / tpw * 1.03;
                    vec3 P2 = P - V * (Dw / max(NdV, 0.19));
                    float z0 = dot(ngProjZ, vec4(P, 1.0)) / dot(ngProjW, vec4(P, 1.0));
                    float z1 = dot(ngProjZ, vec4(P2, 1.0)) / dot(ngProjW, vec4(P2, 1.0));
                    dz = 0.5 * max(z1 - z0, 0.0);
                }
            }
        }
    }
    gl_FragDepth = wipe > 0.5 ? 1.0 : clamp(gl_FragCoord.z + dz, 0.0, 1.0);
    return vec4(0.0);
}
#endif
]]

-- the scene shader's first question (a "|z" variant)
S.DECL = "uniform Image ngPreZ;\nuniform float ngPreOn;\nuniform vec2 ngPreSize;\n"
-- (a pixel is given up only when all four of its 2 x 2 block are: the block's pixels take their slopes - dFdx / dFdy, texture detail -
-- from each other, and a missing neighbour drew bright edges)
S.TEST = "\n    if (ngPreOn > 0.5) { // droid604\n        float seen = step(gl_FragCoord.z, Texel(ngPreZ, love_PixelCoord / ngPreSize).r);\n"
  .. "        seen += abs(dFdx(seen));\n        seen += abs(dFdy(seen));\n        if (seen < 0.5) { discard; }\n    }\n"
-- pure
function S.patchPre(src)
  local at = "uniform Image MainTex;\nvoid effect()\n{"
  local a, b = src:find(at, 1, true)
  if not a then return src, false end
  return src:sub(1, a - 1) .. S.DECL .. at .. S.TEST .. src:sub(b + 1), true
end

-- pure: the vertex stage with the model shader's own sway in it (CmdlMesh.VERTEX, "-- foliage1"); without it: no map at all
function S.vertex(cm)
  local w = type(cm) == "string" and cm:match("(uniform float windT;.-\n}\n)")
  if not (w and w:find("vec3 foliageMove", 1, true)) then return nil end
  return (S.VERT:gsub("//FOLIAGE\n", function() return w end))
end

local shHw, shMap
local function shader(map)
  local s; if map then s = shMap else s = shHw end
  if s == nil then
    local ok, r = pcall(function() return love.graphics.newShader(require("src.render.ClipSpaceCompat").shader(assert(S.vertex(require("src.colosseum.render.CmdlMesh").VERTEX), "no foliageMove") .. (map and S.PIX_MAP or S.PIX_HW))) end)
    s = ok and r or false
    if not ok then S.lastError = tostring(r) end
    if map then shMap = s else shHw = s end
  end
  return s
end

-- pure: may this part stand in the depth-only pass? (it covers every pixel it touches, writes its depth by the plain rule)
function S.solidPart(p, solid, z14, map)
  if p.translucent or p.noZUpdate or p.layers or p.mask or p.blend or p.sky23 or (p.zBias or 0) < 0 or p.diffuse[4] < 1 then return false end
  if z14 and p.zRec and (p.zFunc ~= "lequal" or not p.zWrite) then return false end
  if p.image and not (solid[p.image] or p.noTexAlpha) then return false end
  local s = p.src -- (a merged piece takes its picture and colour from its source part when it is drawn: Batch1, RoadMerge)
  if type(s) == "table" and ((s.image and not (solid[s.image] or s.noTexAlpha)) or (s.diffuse and s.diffuse[4] < 1)) then return false end
  if not p.dt604 then return false end -- (nil: its parallax depth is not known before its first draw; false: water, GfxSurface.bind)
  return true
end

-- pure: a part whose pixels may be see-through AND write their depth (leaves, grass: the edge texels blend with what was drawn
-- before them, and what comes later behind them is refused): what lies behind such a part must be there, whatever hides it later
function S.softPart(p, solid, z14)
  local zw = (not p.translucent or (z14 and p.xluZ == true)) and not p.noZUpdate
  if z14 and p.zRec then zw = p.zWrite end
  if not zw then return false end
  local s = type(p.src) == "table" and p.src or p
  return (p.translucent or p.layers or p.mask or p.blend or s.diffuse[4] < 1 or (s.image and not (solid[s.image] or s.noTexAlpha))) and true or false
end

-- does one of these actors (the room's door models) hold a soft part?
function S.anySoft(actors)
  local solid = require("src.colosseum.render.gfx.GfxDroid60").solid
  for _, a in ipairs(actors or {}) do
    local m = a.m and a.m.mesh
    if not (m and m.parts) then return true end
    for _, p in ipairs(m.parts) do if S.softPart(p, solid, true) then return true end end
  end
  return false
end

local function big(m)
  local b = m._big604
  if b == nil then
    local i = m.info
    local mn, mx = i and i.bmin, i and i.bmax
    b = mn and mx and math.max(mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3]) >= S.MIN or false
    if not (mn and mx) then local q = require("src.colosseum.render.gfx.GfxDroid60").boxOf(m); b = q and math.max(q[4] - q[1], q[5] - q[2], q[6] - q[3]) >= S.MIN or false end
    m._big604 = b
  end
  return b
end

-- Models that WILL be drawn later in this very frame, standing where they were built (the camera's own matrix): whoever draws them
-- says so before the frame's first model (Batch1's batches, a road's land, ribbon, bridges, merged rocks), and all of them go into
-- the depth-only pass at once, with the first model. fn(obj, view, list) adds the meshes; only what is certain to be drawn.
S.AHEAD = true
S.MIN_AHEAD = 24
function S.ahead(fn, obj)
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local st = Gfx and Gfx.frame
  if not (S.PRE and S.AHEAD and st and st.ng) or st.inShadow or st.preview then return end
  if not S.PRE_HW and not (st.surf and st.surf.pomz and Gfx.caps().phone ~= true) then return end -- (no map there: nothing to collect for)
  local a = st.ahead604
  if not a then a = {}; st.ahead604 = a end
  a[#a + 1] = fn; a[#a + 1] = obj
end
local list = {}
-- Gfx's CM.draw: this model, and with the first one that uses the camera's matrix the ones announced
function S.first(st, m, vp, opts)
  if st.map604 == false and not S.PRE_HW then st.ahead604 = nil; return end
  local n = #list
  for i = n, 1, -1 do list[i] = nil end
  if m._pre604 ~= st and big(m) then list[1] = m end
  local a = st.ahead604
  if a and st.drawVp == st.vp and st.view then
    st.ahead604 = nil
    for i = 1, #a, 2 do local ok, e = pcall(a[i], a[i + 1], st.view, list); if not ok then S.lastError = tostring(e) end end
    S.stats.ahead = (S.stats.ahead or 0) + #list
  end
  if #list > 0 then return S.pre(st, list, vp, opts) end
end

local preC
local UV, M4 = { 1, 1, 0, 0 }, { { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 } }
local SF, SZ = { 1, 1, 0 }, { 1, 1 }
-- models: { CmdlMesh ... } about to be drawn with this view-projection and these options, whole
function S.pre(st, models, vp, opts)
  if not (S.PRE and st and st.ng and st.mrt and st.depth and st.cam and not st.inShadow and not st.preview) then return false end
  if opts.noBlend or opts.pass == "xlu" then return false end
  local CM = require("src.colosseum.render.CmdlMesh")
  if CM.cut then S.stats.skipCut = S.stats.skipCut + 1; return false end -- (CutAway1's hole round Wes goes through solid walls)
  local CF = package.loaded["src.colosseum.plus.legends.CanopyFade"]; if CF and CF.current then return false end
  local map = st.map604
  if map == nil then map = require("src.colosseum.render.gfx.Gfx").variantOpts(true, st).pomz; st.map604 = map end
  if not map and not S.PRE_HW then return false end
  local solid, z14 = require("src.colosseum.render.gfx.GfxDroid60").solid, CM.Z14 ~= false
  local sh, G, begun = nil, love.graphics, false
  local flip = opts.flipY or 1
  local stop = false
  for _, m in ipairs(models) do
    if m.mesh and not m.skin and m._pre604 ~= st then
      local held, hd1, hd2, hd3 = nil, nil, nil, nil -- one draw for neighbours of the same kind
      local first, count, cull = 0, 0, nil
      m._pre604 = st
      local function flush()
        if count > 0 then
          m.mesh:setDrawRange(first, count)
          G.setMeshCullMode(cull); G.draw(m.mesh)
          S.stats.preParts = S.stats.preParts + 1
        end
        count = 0
      end
      if begun then sh:send("sway", m.hasSway and 1 or 0) end
      for _, p in ipairs(m.parts) do
        if not map and S.softPart(p, solid, z14) then flush(); stop = true; break end -- (no map to wipe: only what is drawn before the first soft edge)
        if S.solidPart(p, solid, z14, map) then
          if not begun then
            sh = shader(map)
            if not sh then return false end
            begun = true
            G.push("all")
            if map then
              local w, h = st.scene:getDimensions()
              if not preC or preC:getWidth() ~= w or preC:getHeight() ~= h then
                if preC then preC:release() end
                preC = G.newCanvas(w, h, { format = require("src.colosseum.render.gfx.Gfx").caps().depthFmt, readable = true, dpiscale = 1 })
                preC:setFilter("nearest", "nearest"); preC:setWrap("clamp", "clamp")
              end
              G.setCanvas({ depthstencil = preC })
              if st.preZ ~= preC then G.clear(false, false, 1); st.preZ = preC end
            else
              G.setCanvas({ st.scene, depthstencil = st.depth }); G.setColorMask(false, false, false, false)
            end
            G.setShader(sh); G.setBlendMode("replace", "premultiplied"); G.setColor(1, 1, 1, 1); G.setDepthMode("lequal", true)
            for r = 1, 4 do for c = 1, 4 do M4[r][c] = vp[(r - 1) * 4 + c] end end
            sh:send("viewProj", "row", M4); sh:send("flipY", flip); sh:send("eps", S.EPS * 2); sh:send("sway", m.hasSway and 1 or 0)
            if map then
              local ip, pr = st.invProj, st.proj
              for r = 1, 4 do for c = 1, 4 do M4[r][c] = ip[(r - 1) * 4 + c] end end
              sh:send("ngInvProj", "row", M4)
              sh:send("ngProjZ", { pr[9], pr[10], pr[11], pr[12] }); sh:send("ngProjW", { pr[13], pr[14], pr[15], pr[16] })
            end
          end
          local cm = "none"
          if p.cull ~= 0 and p.cull ~= 3 and not opts.noCull then
            local back = p.cull == 2
            if CM.cullSwap then back = not back end
            if flip == -1 then cm = back and "front" or "back" else cm = back and "back" or "front" end
          end
          local same = held and cm == cull and first + count == p.first
          if same and map then same = (p.dt604 == 0 and hd1 == 0) or (p.dt604 == hd1 and p.dw604 == hd2 and p.dh604 == hd3 and p.uvScale == held.uvScale and p.uvOffset == held.uvOffset and CM.clampBox(p) == CM.clampBox(held)) end
          if same then count = count + p.count
          else
            flush()
            first, count, cull = p.first, p.count, cm
            held = p
            if map then
              hd1, hd2, hd3 = p.dt604, p.dw604, p.dh604
              SF[1], SF[2], SF[3] = hd2 or 1, hd3 or 1, hd1
              sh:send("surf", SF)
              if hd1 > 0 then
                local tm = opts.texMatrix
                UV[1], UV[2], UV[3], UV[4] = tm and p.uvScale[1] or 1, tm and p.uvScale[2] or 1, tm and p.uvOffset[1] or 0, tm and p.uvOffset[2] or 0
                sh:send("uvSO", UV); sh:send("uvClampBox", CM.clampBox(p))
              end
            end
          end
        end
      end
      flush()
      if stop then break end
    end
  end
  -- the soft parts wipe the map where they stand (whole triangles, the wind's sway included)
  if begun and map then
    local F1 = package.loaded["src.colosseum.plus.road.Foliage1"]
    G.setDepthMode("always", true); G.setMeshCullMode("none"); sh:send("wipe", 1)
    for _, m in ipairs(models) do
      if m.mesh and not m.skin and m._pre604 == st then
        local first, count = 0, 0
        sh:send("sway", m.hasSway and 1 or 0)
        if m.hasSway and F1 then F1.send(sh) end
        for i = 1, #m.parts + 1 do
          local p = m.parts[i]
          local soft = p and S.softPart(p, solid, z14)
          if soft and first + count == p.first then count = count + p.count
          else
            if count > 0 then m.mesh:setDrawRange(first, count); G.draw(m.mesh); S.stats.wiped = (S.stats.wiped or 0) + 1 end
            if soft then first, count = p.first, p.count else count = 0 end
          end
        end
      end
    end
    sh:send("wipe", 0)
  end
  if begun then G.pop(); S.stats.pre = S.stats.pre + 1 end
  return begun
end

-- Gfx.sendDraw: whether this frame's map may be read by this shader
local has, sentOn = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
function S.sendDraw(sh, st)
  local h = has[sh]
  if h == nil then h = sh:hasUniform("ngPreOn") and true or false; has[sh] = h end
  if not h then return end
  local z = S.PRE and st.preZ or false
  if sentOn[sh] == z then return end
  sentOn[sh] = z
  if z then
    SZ[1], SZ[2] = z:getDimensions()
    sh:send("ngPreZ", z); sh:send("ngPreSize", SZ)
  end
  sh:send("ngPreOn", z and 1 or 0)
end
-- pure: a "|z" variant's source with the declaration in front of its entry -> source, done?
function S.patchCons(src)
  local a = src:find("uniform Image MainTex;\nvoid effect()", 1, true)
  if not a then return src, false end
  local out = src:sub(1, a - 1) .. S.REDECL .. src:sub(a)
  local n
  out, n = out:gsub("gl_FragDepth = clamp%(gl_FragCoord%.z %+ ngSurfDz, 0%.0, 1%.0%);", "gl_FragDepth = clamp(gl_FragCoord.z + max(ngSurfDz, 0.0), 0.0, 1.0);", 1)
  if n ~= 1 then return src, false end
  return out, true
end

-- Gfx.variant's compile of such a source: with the extension, else the source as it was
function S.compile(src, key, compile)
  local p, ok = S.patchCons(src)
  if not ok then return compile(src, key) end
  local okH, sh = pcall(withHook, function() return compile(p, key) end)
  if okH and sh then S.stats.cons = S.stats.cons + 1; return sh end
  S.stats.refused = S.stats.refused + 1
  can = false
  return compile(src, key)
end

return S
