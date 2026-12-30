-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SKINNING FOR A CACHED MODEL (.cmdl v2): GPU joint palette, CPU fallback.
--
-- The skin stream (u8 x4 palette index, u8 x4 weight per vertex) becomes a
-- second LÖVE mesh attached to the model's mesh (attachAttribute), so the
-- 28-byte main stream and the static path stay as they are.
--
-- GPU: the palette goes to a vec4 uniform array, three rows per joint
-- (3x4 affine). Shader variants are compiled per palette bucket (16, 32,
-- 48, 64, 96 joints). GLES2 only promises 128 vertex uniform vectors (~40
-- joints after the other uniforms); the disc's largest palette is 94 joints
-- (most are under 32: docs/colosseum/PROGRESS.md), so before compiling we
-- ask GL for GL_MAX_VERTEX_UNIFORM_VECTORS where we can (FFI, best effort)
-- and a bucket that does not fit -- or a compile that fails -- falls back to
-- the CPU.
-- CPU: positions and normals blended per vertex with FFI into a copy of the
-- vertex stream, uploaded with Mesh:setVertices each pose (the static
-- shader draws it). JIT off (Android) makes this the slow path: it is the
-- fallback, not the plan; splitting draws by palette chunks is the GLES2
-- fix if real devices need it.

local CM = require("src.colosseum.render.CmdlMesh")
local Skeleton = require("src.colosseum.Skeleton")
local Cmdl = require("src.colosseum.CmdlFormat")
local ffi = require("ffi")

local CS = {}
CS.__index = CS

CS.BUCKETS = { 16, 32, 48, 64, 96 }
CS.RESERVED_VECTORS = 12 -- viewProj (4), flipY, lightDir ... plus slack
CS.forceCpu = false

CS.FORMAT = { { "VertexJoints", "byte", 4 }, { "VertexWeights", "byte", 4 } }

local VERTEX = [[
varying vec3 vNormal;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
uniform vec4 bones[NBONES];
attribute vec4 VertexNormal;
attribute vec4 VertexJoints;
attribute vec4 VertexWeights;
// one influence: palette row index j (already x3), weight w
void skinOne(float j, float w, vec4 p, vec3 n, inout vec3 sp, inout vec3 sn)
{
    int b = int(j);
    vec4 r0 = bones[b];
    vec4 r1 = bones[b + 1];
    vec4 r2 = bones[b + 2];
    sp += w * vec3(dot(r0, p), dot(r1, p), dot(r2, p));
    sn += w * vec3(dot(r0.xyz, n), dot(r1.xyz, n), dot(r2.xyz, n));
}
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 p = vec4(vertex_position.xyz, 1.0);
    vec3 n = VertexNormal.xyz * 2.0 - 1.0;
    vec3 sp = vec3(0.0);
    vec3 sn = vec3(0.0);
    vec4 J = floor(VertexJoints * 255.0 + 0.5) * 3.0;
    vec4 W = VertexWeights;
    skinOne(J.x, W.x, p, n, sp, sn);
    skinOne(J.y, W.y, p, n, sp, sn);
    skinOne(J.z, W.z, p, n, sp, sn);
    skinOne(J.w, W.w, p, n, sp, sn);
    vNormal = sn;
    vec4 q = viewProj * vec4(sp, 1.0);
    q.y *= flipY;
    return q;
}
#endif
]]
CS.VERTEX = VERTEX -- gfx: the skinned vertex stage, for the graphics settings' shader variant (render/gfx)

-- ---- GL limit (best effort) ---------------------------------------------------
local glLimit
function CS.maxVertexUniformVectors()
  if glLimit ~= nil then return glLimit or nil end
  glLimit = false
  pcall(function()
    pcall(ffi.cdef, "void *SDL_GL_GetProcAddress(const char *proc);")
    local sdl = ffi.load("SDL2")
    local p = sdl.SDL_GL_GetProcAddress("glGetIntegerv")
    if p == nil then return end
    local get = ffi.cast("void (*)(unsigned int, int *)", p)
    local v = ffi.new("int[1]")
    get(0x8DFB, v) -- GL_MAX_VERTEX_UNIFORM_VECTORS (GLES2 / GL 4.1)
    if v[0] <= 0 then
      v[0] = 0
      get(0x8B4A, v) -- GL_MAX_VERTEX_UNIFORM_COMPONENTS (desktop GL 2+)
      v[0] = math.floor(v[0] / 4)
    end
    if v[0] > 0 then glLimit = v[0] end
  end)
  return glLimit or nil
end

local shaders = {}
local function bucketFor(n)
  for _, b in ipairs(CS.BUCKETS) do if n <= b then return b end end
  return nil
end
CS.bucketFor = bucketFor

function CS.shaderFor(np)
  local b = bucketFor(np)
  if not b then return nil, "palette of " .. np .. " joints is over the largest bucket" end
  local limit = CS.maxVertexUniformVectors()
  if limit and b * 3 + CS.RESERVED_VECTORS > limit then
    return nil, ("needs %d uniform vectors, GPU has %d"):format(b * 3 + CS.RESERVED_VECTORS, limit)
  end
  if shaders[b] == nil then
    local src = VERTEX:gsub("NBONES", tostring(b * 3)) .. CM.PIXEL
    src = require("src.render.ClipSpaceCompat").shader(src)
    local ok, made = pcall(love.graphics.newShader, src)
    shaders[b] = ok and made or false
    if not ok then CS.lastShaderError = tostring(made); print("colosseum skin shader: " .. tostring(made)) end
  end
  return shaders[b] or nil, CS.lastShaderError
end

-- ---- object -----------------------------------------------------------------------
-- cm: the CmdlMesh being built; all: ByteData of the whole .cmdl; m: parse result
function CS.new(cm, all, m)
  local sk = m.skin
  local self = setmetatable({ cm = cm, np = #sk.palette, joints = #sk.joints, n = m.vertexCount }, CS)
  self.skeleton = Skeleton.new(sk.joints, sk.palette)
  self.skinData = love.data.newByteData(love.data.newDataView(all, sk.offset, m.vertexCount * Cmdl.SKIN_STRIDE))
  self.skinMesh = love.graphics.newMesh(CS.FORMAT, m.vertexCount, "triangles", "static")
  self.skinMesh:setVertices(self.skinData)
  cm.mesh:attachAttribute("VertexJoints", self.skinMesh)
  cm.mesh:attachAttribute("VertexWeights", self.skinMesh)
  self.boneData = love.data.newByteData(math.max(1, bucketFor(self.np) or self.np) * 48)
  self.bonePtr = ffi.cast("float*", self.boneData:getFFIPointer())
  local sh, why = nil, "forced"
  if not CS.forceCpu then sh, why = CS.shaderFor(self.np) end
  self.gpuShader = sh
  self.mode = sh and "gpu" or "cpu"
  self.why = not sh and why or nil
  -- the CPU buffers always exist (a few KB per character): the fallback,
  -- and the viewer's GPU/CPU toggle for measuring
  self:_initCpu(all, m)
  self.poseMs = 0
  self:pose(nil, 0)
  return self
end

function CS:_initCpu(all, m)
  -- base (bind pose) copy + the working copy the mesh is fed from
  local n = m.vertexCount
  self.base = love.data.newByteData(love.data.newDataView(all, m.vertexOffset, n * Cmdl.STRIDE))
  self.work = love.data.newByteData(n * Cmdl.STRIDE)
  ffi.copy(self.work:getFFIPointer(), self.base:getFFIPointer(), n * Cmdl.STRIDE)
  self.basePtr = ffi.cast("uint8_t*", self.base:getFFIPointer())
  self.workPtr = ffi.cast("uint8_t*", self.work:getFFIPointer())
  self.skinPtr = ffi.cast("uint8_t*", self.skinData:getFFIPointer())
  -- the static mesh must not be "static" usage for per-frame uploads, but
  -- LÖVE 11 has no usage change: setVertices still works (driver orphaning)
end

-- Switch GPU <-> CPU (viewer K): rebuilds nothing on the GPU side.
function CS:setMode(mode, allBytes)
  if mode == self.mode then return end
  if mode == "gpu" then
    local sh = CS.shaderFor(self.np)
    if not sh then return end
    self.gpuShader = sh
    self.mode = "gpu"
    if self.base then self.cm.mesh:setVertices(self.base) end
  elseif self.base then
    self.mode = "cpu"
  end
  self:pose(self.lastClip, self.lastFrame or 0)
end

function CS:shader()
  if self.mode == "gpu" then return self.gpuShader end
  return CM.shader()
end

function CS:send(sh)
  if self.mode ~= "gpu" then return end
  sh:send("bones", self.boneData)
end

local floor = math.floor
function CS:_skinCpu(pal)
  local n = self.n
  local base, work, skin = self.basePtr, self.workPtr, self.skinPtr
  local bf = ffi.cast("float*", base)
  local wf = ffi.cast("float*", work)
  for v = 0, n - 1 do
    local fo = v * 7 -- 28 bytes = 7 floats
    local x, y, z = bf[fo], bf[fo + 1], bf[fo + 2]
    local bo = v * 28
    local nx, ny, nz = base[bo + 24] / 127.5 - 1, base[bo + 25] / 127.5 - 1, base[bo + 26] / 127.5 - 1
    local px, py, pz, qx, qy, qz = 0, 0, 0, 0, 0, 0
    local so = v * 8
    for k = 0, 3 do
      local w = skin[so + 4 + k]
      if w > 0 then
        w = w / 255
        local b = skin[so + k] * 12 + 1
        local m1, m2, m3, m4 = pal[b], pal[b + 1], pal[b + 2], pal[b + 3]
        local m5, m6, m7, m8 = pal[b + 4], pal[b + 5], pal[b + 6], pal[b + 7]
        local m9, m10, m11, m12 = pal[b + 8], pal[b + 9], pal[b + 10], pal[b + 11]
        px = px + w * (m1 * x + m2 * y + m3 * z + m4)
        py = py + w * (m5 * x + m6 * y + m7 * z + m8)
        pz = pz + w * (m9 * x + m10 * y + m11 * z + m12)
        qx = qx + w * (m1 * nx + m2 * ny + m3 * nz)
        qy = qy + w * (m5 * nx + m6 * ny + m7 * nz)
        qz = qz + w * (m9 * nx + m10 * ny + m11 * nz)
      end
    end
    wf[fo], wf[fo + 1], wf[fo + 2] = px, py, pz
    local l = math.sqrt(qx * qx + qy * qy + qz * qz)
    if l > 1e-8 then qx, qy, qz = qx / l, qy / l, qz / l end
    work[bo + 24] = floor(qx * 127.5 + 127.5)
    work[bo + 25] = floor(qy * 127.5 + 127.5)
    work[bo + 26] = floor(qz * 127.5 + 127.5)
  end
  self.cm.mesh:setVertices(self.work)
end

function CS:pose(clip, frame)
  local t0 = love.timer.getTime()
  self.lastClip, self.lastFrame = clip, frame
  local pal = self.skeleton:pose(clip, frame)
  if self.mode == "gpu" then
    local p = self.bonePtr
    for i = 0, self.np * 12 - 1, 4 do p[i], p[i + 1], p[i + 2], p[i + 3] = pal[i + 1], pal[i + 2], pal[i + 3], pal[i + 4] end -- droid602: a matrix row a turn (was a number)
  else
    self:_skinCpu(pal)
  end
  self.poseMs = (love.timer.getTime() - t0) * 1000
end

function CS:release()
  if self.skinMesh then self.skinMesh:release(); self.skinMesh = nil end
  self.base, self.work, self.skinData, self.boneData = nil, nil, nil, nil
end

return CS
