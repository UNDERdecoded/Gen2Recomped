-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS ONLINE, BUILD round 6 (COLOSSEUM_PLUS.md 43.40): THE GHOST LOOK of another player's base. -- build6
-- Round 5 drew a visited base's pieces one by one with a colour tint; the models' game material rules (GfxMaterial: a
-- CONSTANT material colour ignores the draw colour) dropped the tint, and the pieces read as solid houses. Now:
--   * PER-BASE BATCHES: a base's pieces are baked into a few merged world-space meshes (road/RoadMerge.bakeMulti, the
--     outposts' own cross-model bake) - M.groups splits them (MAX_MEMBERS pieces, MAX_VERTS vertices a batch) and the
--     bakes run over frames inside a time budget (M.bakeStep) instead of one draw per piece;
--   * ITS OWN SHADER, outside the game material rules: pale blue from the texture's light and shade (so planks, stones
--     and windows still read), a bright FRESNEL RIM on the silhouette, faint horizontal SCAN LINES and a slow SHIMMER
--     band sweeping up the building; it fades out with distance;
--   * SORTED TRANSPARENCY BY A DEPTH PRE-PASS: every batch is first drawn into depth only (colour writes off), then
--     drawn again in colour with depth writes off and the test "lequal" - only the NEAREST ghost surface of each pixel
--     blends over the world, so back walls, floors and roof undersides never show through the front walls in layers;
--     the land, Wes and the props in front still hide it (the scene's own depth).
-- Drawn after the base and the people (Outpost.draw3d's "-- build6" line).

local M = {}
M.MAX_MEMBERS = 96
M.MAX_VERTS = 40000
M.BAKE_MS = 4
M.COL = { 0.44, 0.74, 1.0, 0.20 }  -- the body: colour, alpha (bluer than it looks here: the road's mood grade warms it)
M.RIM = { 0.72, 0.94, 1.0 }
M.FADE = { 1500, 2300 }           -- full ghost to this distance, gone at the second
M.stats = { batches = 0, bakes = 0, bakeMs = 0, bakeMsMax = 0, calls = 0, drawn = 0, culled = 0, err = nil }

local floor, max, min = math.floor, math.max, math.min
local function now() if love and love.timer then return love.timer.getTime() end return os.clock() end

-- pure: split a base's actors into bake groups -> { { actors } } (vertices from the model's mesh when known)
function M.groups(actors, maxMembers, maxVerts)
  maxMembers, maxVerts = maxMembers or M.MAX_MEMBERS, maxVerts or M.MAX_VERTS
  local out, cur, verts = {}, nil, 0
  for _, a in ipairs(actors or {}) do
    local m = a.m and a.m.mesh
    local v = (type(m) == "table" and tonumber(m.vertices)) or 200
    if not cur or #cur >= maxMembers or (verts + v > maxVerts and #cur > 0) then cur = {}; out[#out + 1] = cur; verts = 0 end
    cur[#cur + 1] = a
    verts = verts + v
  end
  return out
end

-- a base's bake queue: g.bakeQ = groups, g.batches = baked { obj, box }
function M.queue(g, actors)
  g.bakeQ = M.groups(actors)
  g.batches = g.batches or {}
end

-- bake queued groups of the ghosts within ms (at least one) -> how many baked
function M.bakeStep(ghosts, ms)
  local t0 = now()
  local n = 0
  local RM = require("src.colosseum.plus.road.RoadMerge")
  for _, g in ipairs(ghosts or {}) do
    while g.bakeQ and #g.bakeQ > 0 do
      if n > 0 and (now() - t0) * 1000 >= (ms or M.BAKE_MS) then return n end
      local grp = table.remove(g.bakeQ, 1)
      local tb = now()
      local ok, obj, box = pcall(RM.bakeMulti, grp)
      if ok and obj then g.batches[#g.batches + 1] = { obj = obj, box = box, n = #grp }; M.stats.bakes = M.stats.bakes + 1
      else M.stats.err = tostring(obj) end
      local d = (now() - tb) * 1000
      M.stats.bakeMs, M.stats.bakeMsMax = d, max(M.stats.bakeMsMax, d)
      n = n + 1
    end
  end
  return n
end

function M.release(g)
  for _, b in ipairs(g.batches or {}) do if b.obj and b.obj.mesh then pcall(b.obj.mesh.release, b.obj.mesh); b.obj.mesh = nil end end
  g.batches, g.bakeQ = {}, nil
end

-- ---- the shader --------------------------------------------------------------------------------------------------------------
M.SRC = [[
varying vec3 vNormal;
varying vec3 vWorld;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
attribute vec4 VertexNormal;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vNormal = VertexNormal.xyz * 2.0 - 1.0;
    vWorld = vertex_position.xyz;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform vec3 eye;
uniform float time;
uniform vec4 ghostCol;
uniform vec3 rimCol;
uniform vec2 uvScale;
uniform vec2 uvOffset;
uniform float useTexture;
uniform vec2 band;     // the base's bottom / top (world y)
uniform vec2 fade;     // fade distances
uniform float prepass;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 texel = useTexture > 0.5 ? Texel(tex, uv * uvScale + uvOffset) : vec4(1.0);
    if (texel.a < 0.3) { discard; }
    if (prepass > 0.5) { return vec4(0.0); }
    vec3 n = normalize(vNormal);
    vec3 v = eye - vWorld; // and2: scaled by its largest component first (GLES mediump normalize() overflow past ~256 u)
    v = normalize(v / max(max(abs(v.x), abs(v.y)), max(abs(v.z), 1e-3)));
    float ndv = abs(dot(n, v));
    float rim = pow(1.0 - ndv, 2.2);
    float lum = dot(texel.rgb * colour.rgb, vec3(0.30, 0.59, 0.11));
    float h = clamp((vWorld.y - band.x) / max(band.y - band.x, 1.0), 0.0, 1.0);
    float scan = 0.5 + 0.5 * sin(vWorld.y * 1.1 - time * 3.0);
    float s = fract(time * 0.22);
    float sweep = 1.0 - smoothstep(0.0, 0.07, abs(h - s));
    vec3 col = ghostCol.rgb * (0.40 + 0.65 * lum) + rimCol * (rim * 0.85 + sweep * 0.45);
    float a = ghostCol.a * (0.75 + 0.25 * scan) + rim * 0.34 + sweep * 0.22;
    float d = length(eye / 1024.0 - vWorld / 1024.0) * 1024.0; // and2: fp16 overflow past 256 u
    a *= 1.0 - smoothstep(fade.x, fade.y, d);
    return vec4(min(col, vec3(1.0)), clamp(a, 0.0, 0.85));
}
#endif
]]

local shader
function M.shader()
  if shader == nil then
    local src = require("src.render.ClipSpaceCompat").shader(M.SRC)
    local ok, made = pcall(love.graphics.newShader, src)
    shader = ok and made or false
    if not ok then M.stats.err = "shader " .. tostring(made) end
  end
  return shader or nil
end
local function send(sh, k, ...) if sh:hasUniform(k) then pcall(sh.send, sh, k, ...) end end

-- the eye from a row-major view matrix
local function eyeOf(view)
  local tx, ty, tz = view[4], view[8], view[12]
  return -(view[1] * tx + view[5] * ty + view[9] * tz), -(view[2] * tx + view[6] * ty + view[10] * tz), -(view[3] * tx + view[7] * ty + view[11] * tz)
end

-- draw every ghost base's batches (vp / view: the camera's row-major matrices)
function M.draw(ghosts, vp, view)
  if not (ghosts and #ghosts > 0 and view) then return 0 end
  local sh = M.shader()
  if not sh then return 0 end
  local G = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]
  if Gx and Gx.frame and Gx.frame.jitter then vp = MM.mul4(Gx.frame.jitter, vp) end -- (the TAA's sub-pixel offset, as every model this frame)
  local Ch = require("src.colosseum.plus.outpost.OutpostChunks")
  local P = Ch.planes(vp)
  local ex, ey, ez = eyeOf(view)
  local list = {}
  local culled = 0
  for _, g in ipairs(ghosts) do
    for _, b in ipairs(g.batches or {}) do
      local bx = b.box
      if b.obj and b.obj.mesh and bx then
        local dx, dy, dz = max(bx[1] - ex, 0, ex - bx[4]), max(bx[2] - ey, 0, ey - bx[5]), max(bx[3] - ez, 0, ez - bx[6])
        if dx * dx + dy * dy + dz * dz > M.FADE[2] * M.FADE[2] or Ch.boxOut(P, bx) then culled = culled + 1
        else list[#list + 1] = { b = b, g = g } end
      end
    end
  end
  M.stats.culled, M.stats.drawn = culled, #list
  if #list == 0 then M.stats.calls = 0; return 0 end
  G.push("all")
  G.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  send(sh, "flipY", -1)
  send(sh, "eye", { ex, ey, ez })
  send(sh, "time", now() % 1000)
  send(sh, "ghostCol", M.COL)
  send(sh, "rimCol", M.RIM)
  send(sh, "fade", M.FADE)
  G.setMeshCullMode("none")
  G.setColor(1, 1, 1, 1)
  local calls = 0
  for pass = 1, 2 do
    if pass == 1 then G.setColorMask(false, false, false, false); G.setDepthMode("lequal", true); send(sh, "prepass", 1)
    else G.setColorMask(true, true, true, true); G.setDepthMode("lequal", false); G.setBlendMode("alpha"); send(sh, "prepass", 0) end
    for _, e in ipairs(list) do
      local b, g = e.b, e.g
      send(sh, "band", { g.y or b.box[2], (g.y or b.box[2]) + (g.top or (b.box[5] - b.box[2])) })
      local mesh = b.obj.mesh
      for _, p in ipairs(b.obj.parts) do
        local s = p.src
        local img = (s and s.image) or p.image
        if img then pcall(img.setWrap, img, p.wrapS or "repeat", p.wrapT or "repeat"); mesh:setTexture(img); send(sh, "useTexture", 1)
        else mesh:setTexture(); send(sh, "useTexture", 0) end
        send(sh, "uvScale", p.uvScale or { 1, 1 }); send(sh, "uvOffset", p.uvOffset or { 0, 0 })
        mesh:setDrawRange(p.first, p.count)
        G.draw(mesh)
        calls = calls + 1
      end
    end
  end
  G.pop()
  M.stats.calls = calls
  return calls
end

return M
