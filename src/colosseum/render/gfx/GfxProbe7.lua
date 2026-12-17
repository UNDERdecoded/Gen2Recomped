-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE ROOM PROBE (graphics round 7): a small cube map of the room / battle
-- stage, rendered from a point near the camera's target with the game's own
-- picture (the room drawn the way round 36 draws it: baked colours, the
-- room's light set on the materials it lights; no people, no post), one face
-- per frame. Metal, glass, water and glossy panels reflect it in the next-gen
-- variant (GfxLook7), parallax-corrected against a sphere around the probe.
--
-- What it is: a static environment map refreshed when the room changes or the
-- player walks a long way. It is NOT ray tracing; it does not see the people,
-- and a reflection of something closer than the proxy sphere sits slightly off.
-- Screen-space reflections (GfxPost SSR2) still replace it where their ray
-- finds the reflected point on screen.

local P7 = {}

P7.RES = { low = 64, high = 128 }
P7.MOVE = 260          -- units the target has to move before the probe is re-rendered
P7.HEIGHT = 22         -- probe height above the camera target (about chest height)
P7.RADIUS = { field = 420, battle = 520 } -- the proxy sphere (parallax correction)
P7.stats = { renders = 0, faces = 0, ms = 0, lastMs = 0 }
P7.INDOOR_CLEAR = { 0.05, 0.05, 0.06, 1 }
P7.lastError = nil

-- ---- face matrices (row-major, as GfxMath) ---------------------------------------------------
-- GL cube faces (+X -X +Y -Y +Z -Z = LOVE faces 1..6): forward and up
P7.FACES = {
  { f = { 1, 0, 0 }, u = { 0, -1, 0 } },
  { f = { -1, 0, 0 }, u = { 0, -1, 0 } },
  -- (the lookup flips y, so the +Y slot holds the view down and the -Y slot the view up)
  { f = { 0, -1, 0 }, u = { 0, 0, -1 } },
  { f = { 0, 1, 0 }, u = { 0, 0, 1 } },
  { f = { 0, 0, 1 }, u = { 0, -1, 0 } },
  { f = { 0, 0, -1 }, u = { 0, -1, 0 } },
}

local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end

function P7.lookAtDir(ex, ey, ez, f, u)
  local s = cross(f, u)
  local uu = cross(s, f)
  return { s[1], s[2], s[3], -(s[1] * ex + s[2] * ey + s[3] * ez),
           uu[1], uu[2], uu[3], -(uu[1] * ex + uu[2] * ey + uu[3] * ez),
           -f[1], -f[2], -f[3], (f[1] * ex + f[2] * ey + f[3] * ez),
           0, 0, 0, 1 }
end

-- the view-projection of face 1..6 at (x, y, z); also returns the view
function P7.faceViewProj(face, x, y, z, near, far)
  local GM = require("src.colosseum.render.gfx.GfxMath")
  local F = P7.FACES[face]
  local view = P7.lookAtDir(x, y, z, F.f, F.u)
  local proj = GM.perspective(math.pi / 2, 1, near or 2, far or 4000)
  return GM.mul4(proj, view), view
end

-- the lookup direction for a world direction (the faces are drawn flipped in
-- y like every LOVE canvas: the cube's t axis runs the other way). Checked on
-- the GPU by the gfx7 cube test (scratch kit) for all six faces.
P7.LOOKUP_GLSL = [[
vec3 ngProbeDir(vec3 d) { return vec3(d.x, -d.y, d.z); }
]]

-- ---- capture ----------------------------------------------------------------------------------
local probes = setmetatable({}, { __mode = "k" }) -- owner -> probe

local function dummyCube()
  if not (love and love.graphics and love.graphics.newCanvas) then return nil end
  if P7._dummy == nil then
    local ok, c = pcall(love.graphics.newCanvas, 1, 1, { type = "cube", dpiscale = 1 })
    if ok then
      for f = 1, 6 do
        love.graphics.push("all")
        love.graphics.setCanvas(c, f)
        love.graphics.clear(0.5, 0.5, 0.5, 1)
        love.graphics.pop()
      end
    end
    P7._dummy = ok and c or false
  end
  return P7._dummy or nil
end
P7.dummyCube = dummyCube

-- the model the probe draws: the field's room, the battle's stage
local function sceneOf(owner, kind)
  if kind == "field" then return owner.room end
  if kind == "battle" then return owner.stage end
  return nil
end

local function centreOf(owner, kind)
  if kind == "field" then
    local c = owner.camTarget
    if c then return c[1], c[2] + P7.HEIGHT, c[3] end
    local p = owner.player
    if p and p.x then return p.x, (p.y or 0) + P7.HEIGHT, p.z end
    return nil
  end
  if kind == "battle" then return 0, 30, 0 end
  return nil
end

-- per frame, before the scene pass (Gfx._bind): renders at most one face
-- st: the frame (eff, owner, kind); mode = "low" | "high" | "off"
function P7.update(st, mode)
  local owner, kind = st.owner, st.kind
  if not mode or mode == "off" then return nil end
  local model = sceneOf(owner, kind)
  if not (model and model.draw) then return nil end
  local x, y, z = centreOf(owner, kind)
  if not x then return nil end
  local res = P7.RES[mode] or 128
  local p = probes[owner]
  if p and (p.model ~= model or p.res ~= res) then
    if p.cube then pcall(p.cube.release, p.cube) end
    probes[owner] = nil
    p = nil
  end
  if not p then
    local ok, cube = pcall(love.graphics.newCanvas, res, res, { type = "cube", dpiscale = 1, mipmaps = "manual" })
    if not ok then ok, cube = pcall(love.graphics.newCanvas, res, res, { type = "cube", dpiscale = 1 }) end
    if not ok then P7.lastError = tostring(cube); return nil end
    pcall(cube.setFilter, cube, "linear", "linear")
    pcall(cube.setMipmapFilter, cube, "linear")
    local name = tostring((owner.rec and owner.rec.name) or "")
    local Gfx = require("src.colosseum.render.gfx.Gfx")
    p = { cube = cube, model = model, res = res, face = 0, ready = false, kind = kind, outdoor = Gfx.isOutdoor(name) }
    probes[owner] = p
  end
  -- moved far enough: a new round of faces from the new spot
  if p.face == 0 or p.face > 6 then
    local dx, dz = (p.x or 1e9) - x, (p.z or 1e9) - z
    if not p.ready or dx * dx + dz * dz > P7.MOVE * P7.MOVE then
      p.nx, p.ny, p.nz = x, y, z
      p.face = 1
    end
  end
  if p.face >= 1 and p.face <= 6 then
    local t0 = love.timer.getTime()
    local ok, e = pcall(P7.renderFace, p, st, p.face)
    if not ok then P7.lastError = tostring(e); p.face = 0; return p.ready and p or nil end
    P7.stats.faces = P7.stats.faces + 1
    p.face = p.face + 1
    if p.face > 6 then
      p.x, p.y, p.z = p.nx, p.ny, p.nz
      p.ready = true
      p.face = 0
      pcall(p.cube.generateMipmaps, p.cube)
      P7.stats.renders = P7.stats.renders + 1
    end
    P7.stats.lastMs = (love.timer.getTime() - t0) * 1000
    P7.stats.ms = P7.stats.ms + P7.stats.lastMs
  end
  return p.ready and p or nil
end

-- one face: the room drawn with the round-36 path (Gfx.frame cleared while it draws)
function P7.renderFace(p, st, face)
  local G = love.graphics
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  local vp, view = P7.faceViewProj(face, p.nx, p.ny, p.nz, 2, 4000)
  local keep = Gfx.frame
  Gfx.frame = nil
  G.push("all")
  local ok, e = pcall(function()
    G.setCanvas({ { p.cube, face = face }, depth = true })
    -- outdoors the open sky is the field's clear colour; indoors the void past an open
    -- room shell is not sky - it reflects as a dim room ambient instead
    local clear = (Gfx.CLEAR and Gfx.CLEAR[p.kind]) or { 0.36, 0.42, 0.5, 1 }
    if p.kind == "field" and not p.outdoor then clear = P7.INDOOR_CLEAR end
    G.clear(clear[1], clear[2], clear[3], 1, true, 1)
    G.setColor(1, 1, 1, 1)
    local opts = { flipY = -1, texMatrix = true, view = view }
    if st.probeLights then opts.lights = st.probeLights end
    p.model:draw(vp, opts)
  end)
  G.pop()
  Gfx.frame = keep
  if not ok then error(e, 0) end
end

function P7.forOwner(owner) return probes[owner] end

function P7.release()
  for o, p in pairs(probes) do if p.cube then pcall(p.cube.release, p.cube) end; probes[o] = nil end
end

return P7
