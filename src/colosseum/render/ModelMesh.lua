-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A DECODED COLOSSEUM MODEL (HsdScene result) AS LÖVE MESHES, plus the one
-- shader they draw with. Runtime only (love.graphics); round-1 proof of
-- concept: bind pose, one texture per material, lambert + vertex colour +
-- material diffuse, alpha test. docs/colosseum/PLAN.md has the renderer plan
-- (batching, texture budget, LOD) this grows into.

local ModelMesh = {}
ModelMesh.__index = ModelMesh

local FORMAT = {
  { "VertexPosition", "float", 3 },
  { "VertexTexCoord", "float", 2 },
  { "VertexColor", "byte", 4 },
  { "VertexNormal", "float", 3 },
}

local SHADER = [[
varying vec3 vNormal;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
attribute vec3 VertexNormal;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vNormal = VertexNormal;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform vec4 diffuse;
uniform vec2 uvScale;
uniform vec3 lightDir;
uniform float useTexture;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 texel = useTexture > 0.5 ? Texel(tex, uv * uvScale) : vec4(1.0);
    vec4 c = texel * colour * diffuse;
    if (c.a < 0.3) { discard; }
    float l = 0.45 + 0.55 * max(dot(normalize(vNormal), -lightDir), 0.0);
    return vec4(c.rgb * l, c.a);
}
#endif
]]

local shader
function ModelMesh.shader()
  if shader == nil then
    local src = require("src.render.ClipSpaceCompat").shader(SHADER)
    local ok, made = pcall(love.graphics.newShader, src)
    shader = ok and made or false
    if not ok then print("colosseum shader: " .. tostring(made)) end
  end
  return shader or nil
end

local WRAP = { [0] = "clamp", [1] = "repeat", [2] = "mirroredrepeat" }

-- Build from an HsdScene result. Returns the object with :draw(viewProj).
function ModelMesh.new(res)
  local self = setmetatable({ parts = {}, images = {}, drawCalls = 0, vertices = 0 }, ModelMesh)
  for _, m in ipairs(res.meshes) do
    local v, verts = m.verts, {}
    for i = 1, #v, 12 do
      verts[#verts + 1] = { v[i], v[i + 1], v[i + 2], v[i + 3], v[i + 4],
        v[i + 5] / 255, v[i + 6] / 255, v[i + 7] / 255, v[i + 8] / 255, v[i + 9], v[i + 10], v[i + 11] }
    end
    if #verts >= 3 then
      local mesh = love.graphics.newMesh(FORMAT, verts, "triangles", "static")
      local tex = m.texture
      if tex then
        local key = tex.image.key
        local img = self.images[key]
        if not img then
          local data = love.image.newImageData(tex.image.w, tex.image.h, "rgba8", tex.image.rgba)
          img = love.graphics.newImage(data, { mipmaps = true })
          img:setFilter("linear", "linear")
          self.images[key] = img
        end
        local ok = pcall(img.setWrap, img, WRAP[tex.wrapS] or "repeat", WRAP[tex.wrapT] or "repeat")
        if not ok then img:setWrap("repeat", "repeat") end
        mesh:setTexture(img)
      end
      self.parts[#self.parts + 1] = { mesh = mesh, tex = tex, diffuse = m.diffuse, translucent = m.translucent }
      self.vertices = self.vertices + #verts
    end
  end
  -- opaque first, then translucent
  table.sort(self.parts, function(a, b) return (a.translucent and 1 or 0) < (b.translucent and 1 or 0) end)
  return self
end

-- viewProj: 16 numbers, row-major. flipY: -1 when drawing into a canvas on
-- LÖVE 11 (see src/render/ClipSpaceCompat.lua), 1 otherwise.
function ModelMesh:draw(viewProj, flipY, lightDir)
  local sh = ModelMesh.shader()
  if not sh then return end
  local g = love.graphics
  g.setShader(sh)
  sh:send("viewProj", "row", { { viewProj[1], viewProj[2], viewProj[3], viewProj[4] },
    { viewProj[5], viewProj[6], viewProj[7], viewProj[8] }, { viewProj[9], viewProj[10], viewProj[11], viewProj[12] },
    { viewProj[13], viewProj[14], viewProj[15], viewProj[16] } })
  sh:send("flipY", flipY or 1)
  sh:send("lightDir", lightDir or { -0.4, -0.8, -0.45 })
  g.setDepthMode("lequal", true)
  self.drawCalls = 0
  for _, p in ipairs(self.parts) do
    local d = p.diffuse
    sh:send("diffuse", { d[1] / 255, d[2] / 255, d[3] / 255, d[4] / 255 })
    sh:send("useTexture", p.tex and 1 or 0)
    sh:send("uvScale", { 1, 1 })
    g.draw(p.mesh)
    self.drawCalls = self.drawCalls + 1
  end
  g.setDepthMode()
  g.setShader()
end

-- ---- camera helpers (row-major 4x4) -----------------------------------------
local function mul4(a, b)
  local o = {}
  for r = 0, 3 do for c = 0, 3 do
    local s = 0
    for k = 0, 3 do s = s + a[r * 4 + k + 1] * b[k * 4 + c + 1] end
    o[r * 4 + c + 1] = s
  end end
  return o
end
ModelMesh.mul4 = mul4

function ModelMesh.perspective(fovy, aspect, near, far)
  local f = 1 / math.tan(fovy / 2)
  return { f / aspect, 0, 0, 0,  0, f, 0, 0,
           0, 0, (far + near) / (near - far), 2 * far * near / (near - far),  0, 0, -1, 0 }
end

function ModelMesh.lookAt(ex, ey, ez, tx, ty, tz)
  local fx, fy, fz = tx - ex, ty - ey, tz - ez
  local l = math.sqrt(fx * fx + fy * fy + fz * fz); fx, fy, fz = fx / l, fy / l, fz / l
  -- side = f x up(0,1,0)
  local sx, sy, sz = -fz, 0, fx
  l = math.sqrt(sx * sx + sz * sz); if l < 1e-6 then sx, sz, l = 1, 0, 1 end
  sx, sz = sx / l, sz / l
  local ux, uy, uz = sy * fz - sz * fy, sz * fx - sx * fz, sx * fy - sy * fx
  return { sx, sy, sz, -(sx * ex + sy * ey + sz * ez),
           ux, uy, uz, -(ux * ex + uy * ey + uz * ez),
           -fx, -fy, -fz, (fx * ex + fy * ey + fz * ez),
           0, 0, 0, 1 }
end

return ModelMesh
