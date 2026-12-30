-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A CACHED MODEL (.cmdl) AS ONE LÖVE MESH: one vertex buffer, one index
-- buffer, one draw call per material (setDrawRange). The bytes go to the GPU
-- through ByteData views -- no Lua table per vertex (the point of the cache
-- format, docs/colosseum/PLAN.md "Android budget").
--
-- Bind pose as baked by the importer; a v2 model with a skin stream is
-- posed by render/CmdlSkin (setPose). The uber-shader is the
-- round-1 subset: texture x vertex colour x material diffuse, alpha test,
-- optional lambert, texture-matrix scale.

local Cmdl = require("src.colosseum.CmdlFormat")

local CM = {}
CM.__index = CM

CM.FORMAT = {
  { "VertexPosition", "float", 3 },
  { "VertexTexCoord", "float", 2 },
  { "VertexColor", "byte", 4 },
  { "VertexNormal", "byte", 4 },
}

-- the vertex stage (static); render/CmdlSkin has the skinned one, both
-- share CM.PIXEL
CM.VERTEX = [[
varying vec3 vNormal;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
uniform float zBias; // zfight1: a part's depth pull toward the camera (NDC units x w; 0 = none: the vanilla draw is unchanged)
attribute vec4 VertexNormal;
uniform float windT; // foliage1: the road ground cover's wind clock / fade depths (road/Foliage1; windFade.y = 0: off)
uniform vec2 windFade;
uniform vec3 windDir; // foliage2: the weather's wind (x, z = where it blows, strength; 0 = round 1's sway)
vec3 foliageMove(vec3 q, float k)
{
    float ws = windDir.z; float on = step(0.001, ws); // foliage2
    float ph = windT * (1.6 + 1.4 * ws) + q.x * 0.011 + q.z * 0.007 - (q.x * windDir.x + q.z * windDir.y) * 0.010 * on; // foliage2: waves travel downwind
    float g = sin(ph) * 0.6 + sin(ph * 2.3 + q.z * 0.02) * 0.25;
    float amp = mix(1.0, 0.5 + 1.2 * ws, on); // foliage2
    float gust = k * k * 2.6 * ws * (0.7 + 0.3 * sin(ph * 0.37)); // foliage2: a steady downwind lean with gusts
    q.x += k * k * 1.8 * g * amp + windDir.x * gust; // foliage2: amp / lean
    q.z += k * k * 1.2 * cos(ph * 0.8 + q.x * 0.01) * amp + windDir.y * gust; // foliage2: amp / lean
    float d = (viewProj * vec4(q, 1.0)).w;
    q.y -= step(0.01, k) * 30.0 * clamp((d - windFade.x) / max(windFade.y - windFade.x, 1.0), 0.0, 1.0);
    return q;
}
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vNormal = VertexNormal.xyz * 2.0 - 1.0;
    if (VertexNormal.w > 0.04 && VertexNormal.w < 0.96 && windFade.y > 0.0) { vertex_position.xyz = foliageMove(vertex_position.xyz, max(VertexNormal.w - 0.06, 0.0) / 0.88); } // foliage1: only the cover's vertices (w byte 15..239); every other model has w 0
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    p.z -= zBias * p.w;
    return p;
}
#endif
]]
CM.PIXEL = [[
#ifdef PIXEL
uniform vec4 diffuse;
uniform vec2 uvScale;
uniform vec2 uvOffset;
uniform vec4 uvClampBox; // and1: x / y 1 = GX CLAMP on S / T (emulated in the shader), z / w the half texel (0 = off)
uniform vec3 lightDir;
uniform float useTexture;
uniform float lambert;
uniform float alphaCut;
uniform LOVE_HIGHP_OR_MEDIUMP float cutZ; // cptc1: CutAway1's hole round Wes: nearer than this depth ...
uniform LOVE_HIGHP_OR_MEDIUMP vec4 cutHole; // ... inside this ellipse (centre, 1 / radii, canvas parts)
uniform float cutLow; // ... and above his feet
uniform float rgbMask;
// round 3: sphere-mapped reflection maps (HSD TObj coord REFLECTION)
uniform mat3 viewRot;
uniform float sphereBase;
uniform float envOp;
uniform Image envTex;
// round 3: the model's own lights (scene_data LObjs) on DIFFUSE materials
uniform float lit;
uniform vec3 ambLight;
uniform vec3 lightDir0;
uniform vec3 lightDir1;
uniform vec3 lightDir2;
uniform vec3 lightCol0;
uniform vec3 lightCol1;
uniform vec3 lightCol2;
uniform vec3 lightDir3; // xd39o19: a 4th infinite light (XD battle stages carry 4; colour 0 = none, Colosseum unchanged)
uniform vec3 lightCol3;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 n = normalize(vNormal);
    vec3 vn = normalize(viewRot * n);
    vec2 suv = vec2(vn.x * 0.5 + 0.5, 0.5 - vn.y * 0.5);
    vec2 buv = sphereBase > 0.5 ? suv : uv * uvScale + uvOffset;
    buv = mix(buv, clamp(buv, uvClampBox.zw, vec2(1.0) - uvClampBox.zw), uvClampBox.xy); // and1: GX clamp without the sampler (Android showed clamp eyes repeated)
    vec4 texel = useTexture > 0.5 ? Texel(tex, buv) : vec4(1.0);
    vec4 c = texel * colour * diffuse;
    if (rgbMask > 0.5) { c = vec4(texel.rgb, max(texel.r, max(texel.g, texel.b)) * colour.a); }
    if (envOp > 0.5) {
        vec3 e = Texel(envTex, suv).rgb;
        if (envOp > 6.5) { c.rgb += e; }
        else if (envOp > 3.5 && envOp < 4.5) { c.rgb *= e; }
        else { c.rgb = mix(c.rgb, e, 0.5); }
    }
    if (c.a < alphaCut) { discard; }
    if (cutZ > 0.0 && gl_FragCoord.z < cutZ) { // cptc1: Heart of Orre only (plus/polish/CutAway1; 0 = off everywhere else)
        vec2 cq = (screen / love_ScreenSize.xy - cutHole.xy) * cutHole.zw;
        float cd = dot(cq, cq);
        if (cq.y < cutLow && (cd < 0.75 || (cd < 1.0 && mod(floor(screen.x) + floor(screen.y), 2.0) < 0.5))) { discard; }
    }
    if (lit > 0.5) {
        vec3 li = ambLight + lightCol0 * max(dot(n, lightDir0), 0.0)
            + lightCol1 * max(dot(n, lightDir1), 0.0) + lightCol2 * max(dot(n, lightDir2), 0.0)
            + lightCol3 * max(dot(n, lightDir3), 0.0); // xd39o19
        c.rgb *= min(li, vec3(1.0));
    }
    float l = mix(1.0, 0.45 + 0.55 * max(dot(n, -lightDir), 0.0), lambert);
    return vec4(c.rgb * l, c.a);
}
#endif
]]
local SHADER = CM.VERTEX .. CM.PIXEL

local shader
function CM.shader()
  if shader == nil then
    local src = require("src.render.ClipSpaceCompat").shader(SHADER)
    local ok, made = pcall(love.graphics.newShader, src)
    shader = ok and made or false
    if not ok then print("colosseum shader: " .. tostring(made)) end
  end
  return shader or nil
end

local WRAP = { [0] = "clamp", [1] = "repeat", [2] = "mirroredrepeat" }

-- GX blend factors: 0 zero, 1 one, 2 src colour, 3 1 - src colour, 4 src alpha, 5 1 - src alpha,
-- 6 dst alpha, 7 1 - dst alpha -> a LÖVE blend mode (nil: the default)
function CM.blendOf(pe)
  if not pe or pe.type ~= 1 then return nil end
  if pe.dst == 1 and (pe.src == 1 or pe.src == 4) then return "add" end
  if (pe.src == 0 and pe.dst == 2) or (pe.src == 2 and pe.dst == 0) then return "multiply" end
  return nil
end

-- xd31s: AN OPAQUE PART IGNORES ITS VERTEX ALPHA. The GX blends only XLU materials; an opaque one's alpha reaches
-- nothing (no alpha compare on it here: the cut below is the port's own texture cut-out rule). XD's D7_out (the
-- ORRE COLOSSEUM's square) has walls / pillars / cliffs whose vertex colours carry alpha 0 (render mode 0x4012:
-- ALPHA_VTX): the port's opaque alpha cut (0.3) discarded every pixel of them -> black holes where Dolphin (kit
-- xd31d, d7a) shows the stone walls. The vertices of opaque parts with alpha < the cut get alpha 255 (texture alpha
-- still cuts). Returns the count changed. Pure over the bytes except the mesh write.
CM.VERTEX_ALPHA = 23 -- byte offset of the colour's alpha in a 28-byte vertex
function CM.lowAlphaOpaque(bytes, m, parts, cut)
  cut = cut or 77
  local stride = m.stride or Cmdl.STRIDE
  local seen, out = {}, {}
  for _, p in ipairs(parts) do
    if not p.translucent then
      for k = p.first - 1, p.first + p.count - 2 do
        local o = m.indexOffset + k * m.indexSize + 1
        local v
        if m.indexSize == 2 then local a, b = bytes:byte(o, o + 1); v = a + b * 256
        else local a, b, c, d = bytes:byte(o, o + 3); v = a + b * 256 + c * 65536 + d * 16777216 end
        if not seen[v] then
          seen[v] = true
          local al = bytes:byte(m.vertexOffset + v * stride + CM.VERTEX_ALPHA + 1)
          if al and al < cut then out[#out + 1] = v end
        end
      end
    end
  end
  return out
end
function CM.opaqueVertexAlpha(self, bytes, m)
  if CM.OPAQUE_ALPHA == false or not self.mesh then return 0 end
  local list = CM.lowAlphaOpaque(bytes, m, self.parts)
  if #list == 0 then return 0 end
  local stride = m.stride or Cmdl.STRIDE
  for _, v in ipairs(list) do
    local o = m.vertexOffset + v * stride + 21 -- the colour's r, g, b
    local r, g, b = bytes:byte(o, o + 2)
    self.mesh:setVertexAttribute(v + 1, 3, r / 255, g / 255, b / 255, 1)
  end
  self.opaqueAlphaFixed = #list
  return #list
end

-- bytes: an uncompressed .cmdl (CmdlFormat.decompress first).
-- texCache: render/TexCache (or nil: untextured).
function CM.fromBytes(bytes, texCache)
  local m, err = Cmdl.parse(bytes)
  if not m then return nil, err end
  local self = setmetatable({ info = m, parts = {}, vertices = m.vertexCount, triangles = m.indexCount / 3 }, CM)
  if m.vertexCount == 0 or m.indexCount == 0 then return self end
  local all = love.data.newByteData(bytes)
  local vdata = love.data.newDataView(all, m.vertexOffset, m.vertexCount * Cmdl.STRIDE)
  local idata = love.data.newDataView(all, m.indexOffset, m.indexCount * m.indexSize)
  local mesh = love.graphics.newMesh(CM.FORMAT, m.vertexCount, "triangles", "static")
  mesh:setVertices(vdata)
  mesh:setVertexMap(idata, m.indexSize == 2 and "uint16" or "uint32")
  self.mesh = mesh
  -- version 2 skin stream: skeleton, palette, GPU/CPU skinning (CmdlSkin)
  if m.skin then
    local ok, skin = pcall(require("src.colosseum.render.CmdlSkin").new, self, all, m)
    if ok then self.skin = skin else self.skinError = skin end
  end
  all:release()
  for _, mat in ipairs(m.materials) do
    local img = mat.texture and texCache and texCache:get(m.textures[mat.texture + 1]) or nil
    local env = mat.env and texCache and texCache:get(m.textures[mat.env + 1]) or nil
    local off = mat.uvOffset or { 0, 0 }
    self.parts[#self.parts + 1] = {
      first = mat.first + 1, count = mat.count, image = img,
      wrapS = WRAP[mat.wrapS] or "repeat", wrapT = WRAP[mat.wrapT] or "repeat",
      diffuse = { mat.diffuse[1] / 255, mat.diffuse[2] / 255, mat.diffuse[3] / 255, mat.diffuse[4] / 255 },
      uvScale = mat.uvScale, translucent = mat.translucent,
      -- HSD texture matrix S * (uv - translate) (unverified order: U toggle)
      uvOffset = { -off[1] * mat.uvScale[1], -off[2] * mat.uvScale[2] },
      sphere = mat.sphere and 1 or 0, env = env, envOp = env and (mat.envOp > 0 and mat.envOp or 7) or 0,
      noZUpdate = math.floor(mat.renderMode / 2 ^ 29) % 2 == 1,
      diffuseLit = math.floor(mat.renderMode / 4) % 2 == 1,
      cull = mat.cull or 0, -- round 4: GX cull bits (1 front, 2 back)
    }
    -- round 18: the PEDesc's blend (GX_BM_BLEND = 1): additive / multiply parts the render mode
    -- does not mark XLU are blended too (CM.blendOf)
    local part = self.parts[#self.parts]
    part.blend = CM.blendOf(mat.pe)
    part.peSrc = mat.pe and mat.pe.src or nil -- xd39s: the GX source factor (1 ONE: the colour adds unscaled by its alpha; CM.ADD_ONE39)
    part.colormap40 = mat.pe and mat.pe.colormap or nil -- xd40b5: the base TObj's colour op kept on the part (an env-only material's REFLECTION op: Xd40Bfx's armour rule)
    if CM.partRule40 then pcall(CM.partRule40, part) end -- xd40b5: set by XD's newGame only (src/xd/init.lua; Colosseum's clears it)
    if part.blend then part.translucent = true end
    -- the base map's colour op RGB_MASK (2): the texel's colour is drawn with its brightness as
    -- the coverage (black = see-through)
    part.mask = mat.pe and mat.pe.colormap == 2 and img ~= nil or false
    if part.mask then part.translucent = true end
    pcall(require("src.colosseum.models.ZMode14").apply, part, mat) -- models r14: the game's z mode + alpha test (0x801B29E4)
  end
  pcall(CM.opaqueVertexAlpha, self, bytes, m) -- xd31s
  self:_centroids(bytes, m)
  table.sort(self.parts, function(a, b)
    if a.translucent ~= b.translucent then return not a.translucent end
    return a.first < b.first
  end)
  return self
end

-- Translucent parts: the centroid of their vertices (a sample), for the
-- back-to-front sort in draw (round 3).
function CM:_centroids(bytes, m)
  local ok, ffi = pcall(require, "ffi")
  if not ok then return end
  local base = ffi.cast("const uint8_t*", bytes)
  local vf = ffi.cast("const float*", base + m.vertexOffset)
  local i16 = ffi.cast("const uint16_t*", base + m.indexOffset)
  local i32 = ffi.cast("const uint32_t*", base + m.indexOffset)
  for _, p in ipairs(self.parts) do
    if p.translucent then
      local step = math.max(1, math.floor(p.count / 64))
      local sx, sy, sz, n = 0, 0, 0, 0
      for k = p.first - 1, p.first - 2 + p.count, step do
        local v = m.indexSize == 2 and i16[k] or i32[k]
        if v < m.vertexCount then
          sx, sy, sz, n = sx + vf[v * 7], sy + vf[v * 7 + 1], sz + vf[v * 7 + 2], n + 1
        end
      end
      if n > 0 then p.centroid = { sx / n, sy / n, sz / n } end
    end
  end
  self._bb60mesh = self.mesh -- droid60: the mesh the parts' boxes (bb60, GfxPbr3.measure) belong to
  pcall(require("src.colosseum.models.Sky23").measure, self.parts, function(k) local v = m.indexSize == 2 and i16[k] or i32[k]; if v < m.vertexCount then return vf[v * 7], vf[v * 7 + 1], vf[v * 7 + 2] end end) -- xd23 sky: every part's centre / reach / shell (models/Sky23)
  pcall(require("src.colosseum.render.gfx.GfxPbr3").measure, self.parts, function(k) local v = m.indexSize == 2 and i16[k] or i32[k]; if v < m.vertexCount then return vf[v * 7], vf[v * 7 + 1], vf[v * 7 + 2] end end) -- pbr3: every part's exact reach from its centre (per-part light culling, render/gfx/GfxPbr3)
end

-- Read + build from the cache. Returns obj or nil, err.
function CM.load(cache, file, texCache)
  local stored = cache:read(file)
  if not stored then return nil, "missing " .. tostring(file) end
  local bytes, err = Cmdl.decompress(stored)
  if not bytes then return nil, err end
  return CM.fromBytes(bytes, texCache)
end

-- and1 (ANDROID-RENDER-1, user report: on an Android phone battle models' clamp-wrapped textures - LOTAD's eyes,
-- ESPEON's jewel, many others - showed REPEATED across the face; the eye parts' UVs run past 0..1, e.g. LOTAD
-- u -1.14..1.73, and GX CLAMP shows one eye). The sampler state alone did not hold on the device, so a clamped
-- axis is also clamped in the pixel shader to [half texel, 1 - half texel] - exactly CLAMP_TO_EDGE at mip 0, a
-- no-op where the sampler already clamps (desktop pixels unchanged). REPEAT / MIRROR axes are left to the sampler.
-- uvClampBox = { clampS, clampT, halfTexelS, halfTexelT }; all 0 = off (the uniform's default).
CM.CLAMP_EMU = true
CM.CLAMP_OFF = { 0, 0, 0, 0 }
local clampHas = setmetatable({}, { __mode = "k" })
function CM.hasClampBox(sh)
  local v = clampHas[sh]
  if v == nil then
    local ok, r = pcall(sh.hasUniform, sh, "uvClampBox")
    v = (ok and r) and true or false
    clampHas[sh] = v
  end
  return v
end
-- the part's box (cached on the part; a new image / wrap makes a new one)
function CM.clampBox(p)
  local img = p.image
  local cs, ct = p.wrapS == "clamp", p.wrapT == "clamp"
  if not img or not (cs or ct) then return CM.CLAMP_OFF end
  local c = p._and1Box
  if c and c.img == img and c.ws == p.wrapS and c.wt == p.wrapT then return c.box end
  local okD, w, h = pcall(img.getDimensions, img)
  if not okD then return CM.CLAMP_OFF end
  local box = { cs and 1 or 0, ct and 1 or 0, 0.5 / math.max(1, w), 0.5 / math.max(1, h) }
  p._and1Box = { img = img, ws = p.wrapS, wt = p.wrapT, box = box }
  return box
end

CM._NONE = {} -- ngdefault2: "not sent yet in this draw" (CM:draw's per-part send cache)
CM._UV1, CM._UV0 = { 1, 1 }, { 0, 0 } -- ngdefault2: the identity uv scale / offset, one table each (was two per part)
CM._M4 = { { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 } } -- ngdefault2: CM:draw's scratch matrices
CM._M3 = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
CM._I3 = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
CM._LDIR = { -0.4, -0.8, -0.45 }
CM._LD = { { 0, 1, 0 }, { 0, 1, 0 }, { 0, 1, 0 }, { 0, 1, 0 } } -- ngdefault2: the 4 light slots' scratch vec3s + names
CM._LC = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
CM._LDN = { "lightDir0", "lightDir1", "lightDir2", "lightDir3" }
CM._LCN = { "lightCol0", "lightCol1", "lightCol2", "lightCol3" }
-- gfxperf3 (phone proxy, grove: 20,110 Shader:send a frame, 9 of every model draw = the ambient + 4 light slots, the same
-- room light set on the same frame shader draw after draw): the 27 numbers last sent per shader are kept; a draw whose
-- light set has the same numbers on the same shader sends none of them. Only CM:draw sends these uniform names
-- (ambLight / lightDir0-3 / lightCol0-3). CM.LIGHT_CACHE = false = every draw sends them again.
CM.LIGHT_CACHE = true
local lightSent = setmetatable({}, { __mode = "k" }) -- gfxperf3: shader -> { 27 numbers }
CM._lightSent = lightSent -- gfxperf3 (tests)
CM.stats = CM.stats or {}
local AMB0 = { 0.3, 0.3, 0.3 }
local function lightsSame(lc, lights) -- gfxperf3: lc already holds exactly what `lights` would send
  local a = lights.amb or AMB0
  if lc[1] ~= a[1] or lc[2] ~= a[2] or lc[3] ~= a[3] then return false end
  local inf = lights.inf
  for i = 0, 3 do
    local l = inf and (i < 3 or lights.four19) and inf[i + 1]
    local o = 4 + i * 6
    if l then
      if lc[o] ~= l[1] or lc[o + 1] ~= l[2] or lc[o + 2] ~= l[3] or lc[o + 3] ~= l[4] or lc[o + 4] ~= l[5] or lc[o + 5] ~= l[6] then return false end
    elseif lc[o] ~= 0 or lc[o + 1] ~= 1 or lc[o + 2] ~= 0 or lc[o + 3] ~= 0 or lc[o + 4] ~= 0 or lc[o + 5] ~= 0 then return false end
  end
  return true
end
CM._lightsSame = lightsSame -- gfxperf3 (tests)
function CM._partLess(a, b) -- ngdefault2: (was an inline closure in CM:draw) opaque first, translucent back to front
  if a.translucent ~= b.translucent then return not a.translucent end
  if a.translucent and a.depth ~= b.depth then return a.depth < b.depth end
  return a.first < b.first
end
-- viewProj: 16 numbers row-major; opts: flipY, lightDir, lambert (0/1),
-- texMatrix (bool: apply the material uv scale)
function CM:draw(viewProj, opts)
  opts = opts or {}
  local skin = self.skin
  local sh = skin and skin:shader() or CM.shader()
  if not (sh and self.mesh) then return 0 end
  -- droid60: savings with the same picture (render/gfx/GfxDroid60; CM.D60 is nil outside the installed renderer)
  local d6, cull6 = CM.D60, nil
  if d6 and d6.CULL and not skin then
    local Gx6 = package.loaded["src.colosseum.render.gfx.Gfx"]
    cull6 = d6.model(self, viewProj, Gx6 and Gx6.frame and Gx6.frame.inShadow)
    if cull6 == "out" then return 0 end
  end
  local u6 = d6 and d6.uni(sh) or nil -- (nil with UNI off: every value is sent, and what was kept is forgotten)
  local g = love.graphics
  g.setShader(sh)
  if skin then skin:send(sh) end
  local vp = viewProj
  -- ngdefault2: the matrices through scratch tables (send copies the numbers at once; was 7 - 8 new tables a draw)
  local M4, M3 = CM._M4, CM._M3
  M4[1][1], M4[1][2], M4[1][3], M4[1][4] = vp[1], vp[2], vp[3], vp[4]
  M4[2][1], M4[2][2], M4[2][3], M4[2][4] = vp[5], vp[6], vp[7], vp[8]
  M4[3][1], M4[3][2], M4[3][3], M4[3][4] = vp[9], vp[10], vp[11], vp[12]
  M4[4][1], M4[4][2], M4[4][3], M4[4][4] = vp[13], vp[14], vp[15], vp[16]
  sh:send("viewProj", "row", M4)
  if u6 then -- droid60: only what this shader does not already hold
    local fy, lb = opts.flipY or 1, opts.lambert or 0
    if u6.flipY ~= fy then u6.flipY = fy; sh:send("flipY", fy) end
    if not d6.same(u6, "ldir", opts.lightDir or CM._LDIR, 3) then sh:send("lightDir", opts.lightDir or CM._LDIR) end
    if u6.lambert ~= lb then u6.lambert = lb; sh:send("lambert", lb) end
  else
  sh:send("flipY", opts.flipY or 1)
  sh:send("lightDir", opts.lightDir or CM._LDIR)
  sh:send("lambert", opts.lambert or 0)
  end
  local view = opts.view
  if view then
    M3[1][1], M3[1][2], M3[1][3] = view[1], view[2], view[3]
    M3[2][1], M3[2][2], M3[2][3] = view[5], view[6], view[7]
    M3[3][1], M3[3][2], M3[3][3] = view[9], view[10], view[11]
    if not u6 or not (d6.same(u6, "vr1", M3[1], 3) and d6.same(u6, "vr2", M3[2], 3) and d6.same(u6, "vr3", M3[3], 3)) then -- droid60
      if u6 then d6.same(u6, "vr2", M3[2], 3); d6.same(u6, "vr3", M3[3], 3) end -- (and may have stopped at the first row that differed)
      sh:send("viewRot", "row", M3)
    end
  else
    if u6 then u6.vr1 = nil end -- droid60
    sh:send("viewRot", "row", CM._I3)
  end
  -- lights: opts.lights = { amb = {r,g,b}, inf = { {dx,dy,dz,r,g,b} x<=3 } }
  local lights = opts.lights
  local lc = lights and CM.LIGHT_CACHE and lightSent[sh] -- gfxperf3
  local lightsHeld = lc and lightsSame(lc, lights) -- gfxperf3: this shader already holds these numbers (`lights` stays: the parts' "lit" reads it)
  if lightsHeld then CM.stats.lightSkips = (CM.stats.lightSkips or 0) + 1 end
  if lights and not lightsHeld then
    local amb = lights.amb or AMB0 -- gfxperf3 (was a new { 0.3, 0.3, 0.3 } per draw without .amb)
    sh:send("ambLight", amb)
    if CM.LIGHT_CACHE then lc = lc or {}; lightSent[sh] = nil; lc[1], lc[2], lc[3] = amb[1], amb[2], amb[3] end -- gfxperf3 (kept only once every slot is sent)
    for i = 0, 3 do -- xd39o19: + slot 3, only for a set marked four19 (XD battle: src/xd/Xd39BLight); else colour 0 as before
      local l = lights.inf and (i < 3 or lights.four19) and lights.inf[i + 1]
      -- ngdefault2: scratch vec3s per slot (send copies them; were two new tables per light per draw)
      local d, c = CM._LD[i + 1], CM._LC[i + 1]
      if l then d[1], d[2], d[3], c[1], c[2], c[3] = l[1], l[2], l[3], l[4], l[5], l[6]
      else d[1], d[2], d[3], c[1], c[2], c[3] = 0, 1, 0, 0, 0, 0 end
      sh:send(CM._LDN[i + 1], d)
      sh:send(CM._LCN[i + 1], c)
      if lc then local o = 4 + i * 6; lc[o], lc[o + 1], lc[o + 2], lc[o + 3], lc[o + 4], lc[o + 5] = d[1], d[2], d[3], c[1], c[2], c[3] end -- gfxperf3
    end
    if lc then lightSent[sh] = lc end -- gfxperf3
  end
  local calls = 0
  local mesh = self.mesh
  -- translucent parts back to front (view depth of their centroid)
  if view and not opts.noSort then
    local list = self.sorted or {}
    self.sorted = list
    local n = 0
    local S23 = package.loaded["src.colosseum.models.Sky23"] or require("src.colosseum.models.Sky23") -- xd23 sky
    local eye23 = S23.ON and S23.eye(view) or nil -- xd23 sky
    for _, p in ipairs(self.parts) do
      n = n + 1
      list[n] = p
      local c = p.centroid
      p.depth = c and (view[9] * c[1] + view[10] * c[2] + view[11] * c[3] + view[12]) or 0
      if eye23 then p.sky23 = S23.isSky(p, eye23) or nil; if p.sky23 and p.translucent then p.depth = -1e30 end end -- xd23 sky: a sky / backdrop round the camera: drawn first of the translucent parts; NEXT-GEN draws it as a backdrop (models/Sky23)
    end
    for k = n + 1, #list do list[k] = nil end
    table.sort(list, CM._partLess) -- ngdefault2: one comparator for every draw (was a new closure per draw)
  end
  local parts = (view and not opts.noSort) and self.sorted or self.parts
  -- story77: opts.pass = "opa" / "xlu" draws only the opaque / the translucent parts, so a caller can
  -- draw every model's opaque parts before any translucent one (the game's OPA-then-XLU order; the
  -- Realgam slot balls: the room's XLU balls write no depth, the props drawn after painted over them)
  if opts.pass then parts = require("src.colosseum.render.XluPass77").filter(parts, opts.pass) end
  if self.hasNoCast then local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]; if Gx and Gx.frame and Gx.frame.inShadow then local o = self._ncl or {}; self._ncl = o; for k = #o, 1, -1 do o[k] = nil end; for _, p in ipairs(parts) do if not p.noCast then o[#o + 1] = p end end; parts = o end end -- offroad3: parts marked noCast (the road's ground cover / blend overlays) stay out of the shadow pass; cpsalv6: one list kept on the mesh, refilled each shadow pass (was a new table per draw per shadow pass)
  -- MATERIAL SUBSET (round 2): opaque parts first with an alpha test (cut-
  -- outs), depth written; then translucent parts (MObj render mode bit 30
  -- XLU, or material alpha < 1) alpha-blended with the depth test on and
  -- depth writes off, in material order; render mode bit 29 (no z update)
  -- also keeps the depth buffer. No per-part sort by distance yet.
  local lastCut = nil
  -- zfight1: COLOSSEUM+ decor parts carry a small depth pull (part.zBias, plus/zfight/ZBias): coplanar decor wins its tie
  -- with the surface under it instead of flickering; every other part (all vanilla models) draws with 0
  local zbOk = sh.hasUniform and sh:hasUniform("zBias")
  local lastZb = 0
  local h62, ta62 = u6 and d6.UNI2 and u6 or nil, nil -- droid602: alphaCut / zBias / uvClampBox are kept between draws too
  if h62 then
    lastCut = h62.cut
    local TA = package.loaded["src.colosseum.models.TexAlpha"]
    ta62 = TA and not TA.OFF and CM.partHook == TA.hook62 and TA or nil
    if TA then TA.held62 = ta62 ~= nil end
  elseif u6 then u6.cut, u6.zb, u6.box = nil, nil, nil end
  if zbOk and not (h62 and h62.zb == 0) then sh:send("zBias", 0) end
  if CM.cut or CM._cutOn then -- cptc1: the hole round Wes (plus/polish/CutAway1); never in plain Colosseum / XD (CM.cut stays nil)
    local cu = CM.cut
    if cu and (skin or opts.noCut) then cu = nil end
    if cu then local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]; if Gx and Gx.frame and Gx.frame.inShadow then cu = nil end end
    CM._cutOn = CM._cutOn or setmetatable({}, { __mode = "k" })
    if CM._cutOn[sh] ~= (cu or false) and (cu or CM._cutOn[sh]) and sh.hasUniform and sh:hasUniform("cutZ") then
      sh:send("cutZ", cu and cu[6] or 0)
      if cu then sh:send("cutHole", { cu[1], cu[2], cu[3], cu[4] }); sh:send("cutLow", cu[5]) end
      CM._cutOn[sh] = cu or false
    end
  end
  if self.hasSway then local F1 = package.loaded["src.colosseum.plus.road.Foliage1"]; if F1 and sh.hasUniform and sh:hasUniform("windFade") then F1.send(sh) end end -- foliage1: the road cover's wind / fade (a mesh marked by RoadOffroad1.markNoCast)
  local clampOk = CM.CLAMP_EMU ~= false and CM.hasClampBox(sh) -- and1
  local lastBox = nil -- and1
  local S23d = package.loaded["src.colosseum.models.Sky23"] -- xd23 sky
  -- ngdefault2: the per-part uniforms below are sent only when they differ from the last part's in THIS draw
  -- (no other code sends these names inside the loop; the next draw starts over). JIT-off phones: about half
  -- of a model's per-part sends repeated the previous part's value.
  local NONE = CM._NONE
  local cDiff, cMask, cTex, cUvS, cUvO, cSph, cLit, cEnvOp = NONE, NONE, NONE, NONE, NONE, NONE, NONE, NONE
  if u6 then -- droid60: start from what the shader holds from the last draw (the tables are compared number by number below)
    if u6.mask ~= nil then cMask = u6.mask end; if u6.tex ~= nil then cTex = u6.tex end; if u6.sph ~= nil then cSph = u6.sph end
    if u6.lit ~= nil then cLit = u6.lit end; if u6.envOp ~= nil then cEnvOp = u6.envOp end
  end
  local st6 = d6 and d6.STATE or false -- droid60: GPU state set only when it changes
  local zF6, zW6, bM6, bA6, cM6
  if d6 and d6.SHRUN and not opts.noBlend and opts.noCull then -- droid602: the shadow passes: only what writes depth, solid neighbours in one draw
    local Gx62 = package.loaded["src.colosseum.render.gfx.Gfx"]
    if Gx62 and Gx62.frame and Gx62.frame.inShadow then parts = d6.shadowRuns(self, parts, cull6 == "some", CM.Z14 ~= false); cull6 = nil end
  end
  local out6, frame6 -- droid60: the parts outside the picture; the frame whose part counter follows this loop (GfxMatClass.partFor)
  if cull6 == "some" then
    out6 = d6.markParts(parts, self._out60 or {}); self._out60 = out6
    local Gx6 = package.loaded["src.colosseum.render.gfx.Gfx"]
    frame6 = Gx6 and Gx6.frame
    if frame6 and frame6.drawModel ~= self then frame6 = nil end
  end
  for i6, p in ipairs(parts) do
    if out6 and out6[i6] then -- droid60: no pixel of it can show
      if frame6 then frame6.drawPartIx = (frame6.drawPartIx or 0) + 1 end
      goto next6
    end
    do
    if S23d then S23d.cur = p end -- xd23 sky: the part being drawn (GfxSurface's backdrop test)
    local zb = p.zBias or 0
    if zbOk and zb ~= lastZb then sh:send("zBias", zb); lastZb = zb end
    local xlu = p.translucent and not opts.noBlend
    local z14 = CM.Z14 ~= false -- models r14 (CM.Z14 = false: the old rule, for comparisons)
    local cut = xlu and ((z14 and p.alphaCut) or 0.02) or 0.3
    if ta62 and p._ta then cut = p.noTexAlpha and -1 or (p.translucent and ((z14 and p.alphaCut) or 0.02) or 0.3) end -- droid602: what TexAlpha's hook would send after it
    if cut ~= lastCut then
      lastCut = cut
      sh:send("alphaCut", cut)
    end
    if st6 then -- droid60: the same three rules as below, each GPU call only on a change inside this draw
      local zf, zw = "lequal", (not xlu or (z14 and p.xluZ == true)) and not p.noZUpdate
      if z14 and p.zRec then zf, zw = p.zFunc, p.zWrite end
      if zf ~= zF6 or zw ~= zW6 then zF6, zW6 = zf, zw; g.setDepthMode(zf, zw) end
      local bm, ba = "alpha", "alphamultiply"
      if p.blend and not opts.noBlend then bm = p.blend; if bm == "multiply" or (CM.ADD_ONE39 and bm == "add" and p.peSrc == 1) then ba = "premultiplied" end end
      if bm ~= bM6 or ba ~= bA6 then bM6, bA6 = bm, ba; g.setBlendMode(bm, ba) end
    elseif z14 and p.zRec then g.setDepthMode(p.zFunc, p.zWrite) -- models r14: palm fronds / hair / cloth (XLU that still updates z) write depth as on the disc (models/ZMode14)
    else g.setDepthMode("lequal", (not xlu or (z14 and p.xluZ == true)) and not p.noZUpdate) end
    if st6 then -- droid60: set above
    elseif p.blend and not opts.noBlend then g.setBlendMode(p.blend, (p.blend == "multiply" or (CM.ADD_ONE39 and p.blend == "add" and p.peSrc == 1)) and "premultiplied" or "alphamultiply") -- xd39s: GX add with source factor ONE (XD only: CM.ADD_ONE39, src/xd/init.lua) - XD D2_valley_1's red tower lights (diffuse 255,0,0 alpha 128) added at half strength read pink, Dolphin bright red
    else g.setBlendMode("alpha") end
    -- round 4: the PObjs' GX cull mode. GX's front faces wind the other
    -- way round from GL's (as Dolphin maps it): drawn into a canvas with
    -- flipY -1, GX "back" is LÖVE "front" -- checked on the disc: with the
    -- opposite mapping characters render inside-out and room floors
    -- vanish; flipY 1 mirrors it. CM.cullSwap flips it (debugging).
    local cm = "none"
    if p.cull ~= 0 and not opts.noCull then
      local back = p.cull == 2
      if p.cull == 3 then cm = "none" -- cull all: not drawn by GX; keep visible
      else
        if CM.cullSwap then back = not back end
        if (opts.flipY or 1) == -1 then cm = back and "front" or "back"
        else cm = back and "back" or "front" end
      end
    end
    if not st6 or cm ~= cM6 then cM6 = cm; g.setMeshCullMode(cm) end -- droid60
    local v -- ngdefault2: each send below only on a change (cDiff ... cEnvOp)
    v = p.diffuse; if v ~= cDiff then cDiff = v; if not (u6 and d6.same(u6, "diff", v, 4)) then sh:send("diffuse", v) end end -- droid60: u6
    v = p.mask and 1 or 0; if v ~= cMask then cMask = v; sh:send("rgbMask", v) end
    if p._ta then bM6 = nil end -- droid60: models/TexAlpha's hook sets its own blend for such a part
    if CM.partHook then CM.partHook(sh, p) end -- gfx: per-part uniforms (render/gfx/GfxTev: the TObj TEV colour stage)
    if p.image then
      local tw = CM.SAMPLER_WRAP_TEST -- and1: (debug only) force the sampler's wrap, to show the shader clamp alone
      pcall(p.image.setWrap, p.image, tw or p.wrapS, tw or p.wrapT)
      mesh:setTexture(p.image)
      if cTex ~= 1 then cTex = 1; sh:send("useTexture", 1) end -- ngdefault2
    else
      mesh:setTexture()
      if cTex ~= 0 then cTex = 0; sh:send("useTexture", 0) end -- ngdefault2
    end
    if clampOk then -- and1: GX CLAMP also in the shader (Android showed clamp-wrapped eyes / jewels repeated)
      local box = CM.clampBox(p)
      if box ~= lastBox then lastBox = box; if not (h62 and d6.same(h62, "box", box, 4)) then sh:send("uvClampBox", box) end end -- droid602: h62
    end
    if opts.texMatrix then
      if p.uvScale ~= cUvS then cUvS = p.uvScale; if not (u6 and d6.same(u6, "uvs", cUvS, 2)) then sh:send("uvScale", cUvS) end end -- ngdefault2; droid60: u6
      if p.uvOffset ~= cUvO then cUvO = p.uvOffset; if not (u6 and d6.same(u6, "uvo", cUvO, 2)) then sh:send("uvOffset", cUvO) end end
    else
      if cUvS ~= CM._UV1 then cUvS = CM._UV1; if not (u6 and d6.same(u6, "uvs", cUvS, 2)) then sh:send("uvScale", cUvS) end end -- ngdefault2: one shared { 1, 1 } / { 0, 0 }
      if cUvO ~= CM._UV0 then cUvO = CM._UV0; if not (u6 and d6.same(u6, "uvo", cUvO, 2)) then sh:send("uvOffset", cUvO) end end
    end
    v = opts.noEnv and 0 or p.sphere; if v ~= cSph then cSph = v; sh:send("sphereBase", v) end -- ngdefault2
    v = (lights and p.diffuseLit) and 1 or 0; if v ~= cLit then cLit = v; sh:send("lit", v) end
    if p.env and not opts.noEnv then
      pcall(p.env.setWrap, p.env, "clamp", "clamp")
      sh:send("envTex", p.env)
      if p.envOp ~= cEnvOp then cEnvOp = p.envOp; sh:send("envOp", cEnvOp) end -- ngdefault2
    else
      if cEnvOp ~= 0 then cEnvOp = 0; sh:send("envOp", 0) end -- ngdefault2
    end
    if CM._zSet6 then CM._zSet6 = nil; zF6 = nil end -- droid60: GfxSurface.bind set a depth mode of its own (water)
    mesh:setDrawRange(p.first, p.count)
    g.draw(mesh)
    calls = calls + 1
    end
    ::next6:: -- droid60
  end
  if u6 then -- droid60: the draw ran to its end: what the shader holds now
    if cMask ~= NONE then u6.mask = cMask end; if cTex ~= NONE then u6.tex = cTex end; if cSph ~= NONE then u6.sph = cSph end
    if cLit ~= NONE then u6.lit = cLit end; if cEnvOp ~= NONE then u6.envOp = cEnvOp end
    u6.ok = true
  end
  if S23d then S23d.cur = nil end -- xd23 sky
  if h62 then -- droid602: what the shader holds now (a depth pull left on is not kept: plus/lights/NightLights sends its own)
    h62.cut, h62.zb = lastCut, lastZb == 0 and zbOk and 0 or nil
    local TA = package.loaded["src.colosseum.models.TexAlpha"]; if TA then TA.held62 = false end
  end
  if clampOk and lastBox ~= CM.CLAMP_OFF and not (h62 and d6.same(h62, "box", CM.CLAMP_OFF, 4)) then sh:send("uvClampBox", CM.CLAMP_OFF) end -- and1: other draws with this shader start unclamped
  g.setDepthMode()
  g.setBlendMode("alpha")
  g.setMeshCullMode("none")
  if d6 and d6.keepShader and d6.SHADER then d6.shPend = true -- droid60: put back before anything else draws (Gfx's canvas hooks)
  else g.setShader() end
  return calls
end

-- Pose a skinned model: clip = CanmFormat.decodeClip(...) or nil (rest).
-- Returns false for a static model.
function CM:setPose(clip, frame)
  if not self.skin then return false end
  self.skin:pose(clip, frame)
  return true
end

function CM:release()
  if self.skin then self.skin:release(); self.skin = nil end
  if self.mesh then self.mesh:release(); self.mesh = nil end
end

pcall(function() require("src.colosseum.models.MatAnim").install(CM) end) -- models: material animation (models/MatAnim: blinks, face swaps, scrolling textures)

return CM
