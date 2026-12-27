-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CATCH-17 (-- xdcatch17): THE BATTLERS' AND TRAINERS' SILHOUETTE SHADOWS on the battle floor.
-- Installed by Xd76BallShadow.install (one tagged line). XD battles only (app.xd17). XDCATCH17_SHADOW=0 = before (none).
--
-- FROM CODE (XD-CATCH-16, kit xd/catch1 NOTES CKPT 1; RAM image tmp10/mem_wc11.bin): the game's "GSmodel shadow"
--    (0x800FD4D4) keeps 5 slots at 0x80443358 (0x58 each), each owning an HSD_Shadow (+0x54, sysdolphin shadow.c): the
--    slot's models are rendered from a light camera into a 512 x 512 texture (r13-0x4EDC / -0x4ED8) and that texture is
--    PROJECTED onto the scene, darkening by 255 - 0x80 (r13-0x4EE0 -> the floor keeps ~0.50; MEASURED 0.47). The light
--    camera's eye is the battle stage's BLACK point light (every *_bf set has one high over the arena), aimed at the
--    slot's models; the frustum bound = the model's largest box extent + 7.0 (r13-0x4ED0). Slot 1 = the POKe BALL
--    (Xd76BallShadow, a sphere drawn analytically); the other slots hold the battlers and trainers (Dolphin wc12 300 /
--    520: GLIGAR's and MICHAEL's silhouettes on the floor, hard edged, offset away from the light).
-- PORT: per caster (each shown battler + trainer) a 512 x 512 colour canvas (dpiscale 1, the game's size; 256 on a
--    phone with a small shadow size) gets the model drawn from that light (perspective, aimed at the model's box centre,
--    half-size = the box's largest half extent + a margin); a floor decal (depth test, no depth write) then reads the
--    canvas through the same light matrix and darkens where the silhouette covers (alpha >= 0.5) by the code's 0.50.
--    The graphics preset is honoured: SHADOWS = OFF (the LOW preset) draws none; BLOB / MAP draw these instead of the
--    port's own blob discs / shadow-map casters for those models (noBlob16 / noCast77), so shadows never double.
-- RECONSTRUCTED: the floor as a plane at the caster's ground height (the game projects onto the stage mesh: the same on
--    the flat arenas); the frustum margin (the game's +7.0 bound is in the light's own units, not traced).
local S76 = require("src.xd.Xd76BallShadow")
local M = { ON = os.getenv == nil or os.getenv("XDCATCH17_SHADOW") ~= "0", stats = { casters = 0, draws = 0, frames = 0 } }
M.DARK = S76.DARK
M.RES = 512 -- FROM CODE: the shadow texture size
M.LIFT = 0.04 -- the decal over the floor plane
M.MARGIN = 1.25 -- the frustum half-size over the box's largest half extent (RECONSTRUCTED)
M.MAX = 6 -- casters per frame (2 x 2 battlers + 2 trainers)

-- (pure) the bound sphere of an actor: centre (port world) and radius from its model box; nil without a box
function M.boundOf(a)
  local rec = a and a.m and a.m.rec
  local mx, mn = rec and rec.bmax, rec and rec.bmin
  if not (mx and mn and a.x and a.z) then return nil end
  local s = tonumber(a.scale) or 1
  local h = 0
  for i = 1, 3 do h = math.max(h, ((mx[i] or 0) - (mn[i] or 0)) / 2) end
  if h <= 0 then return nil end
  local cy = (a.y or 0) + ((mx[2] or 0) + (mn[2] or 0)) / 2 * s
  return a.x, cy, a.z, h * s * M.MARGIN
end

-- (pure) the light camera of a caster: lookAt + perspective fitted to the bound sphere; nil when the light is inside it
function M.lightCamera(GM, lx, ly, lz, cx, cy, cz, r)
  local dx, dy, dz = cx - lx, cy - ly, cz - lz
  local d = math.sqrt(dx * dx + dy * dy + dz * dz)
  if d <= r * 1.05 then return nil end
  local fov = 2 * math.asin(math.min(0.999, r / d))
  local near = math.max(0.1, d - r * 1.5)
  local far = d + r * 6 + 50
  local lv = GM.lookAt(lx, ly, lz, cx, cy, cz)
  local lp = GM.perspective(fov, 1, near, far)
  return GM.mul4(lp, lv), lv
end

-- (pure) the casters of an XD battle app: the shown battlers (actors) and the numbered trainers (lent sequence
-- models use string keys and are skipped; so are faded-out ones)
function M.castersOf(app)
  local out = {}
  local function add(a)
    if #out >= M.MAX or type(a) ~= "table" or a.hidden or not a.draw or a.shadow16 then return end
    local al = (a.fade or 1) * (1 - (a.fading or 0))
    if al <= 0.02 then return end
    if M.boundOf(a) then out[#out + 1] = a end
  end
  for _, a in pairs(app.actors or {}) do add(a) end
  for k, a in pairs(app.trainers or {}) do if type(k) == "number" then add(a) end end
  return out
end

-- the preset: none on SHADOWS = OFF; the texture size (256 on a phone whose shadow size is under 1024)
function M.wanted()
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  if not okG or Gfx.disabled then return M.RES end
  local ok, eff = pcall(Gfx.eff)
  if not ok or type(eff) ~= "table" then return M.RES end
  if eff.shadows == "off" then return nil end
  local okC, caps = pcall(Gfx.caps)
  if okC and caps and caps.phone and (eff.shadowRes or 1024) < 1024 then return 256 end
  return M.RES
end

M.SHADER = [[
varying vec3 vW;
#ifdef VERTEX
uniform mat4 viewProj;
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vW = vertex_position.xyz;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform mat4 lightVp;
uniform Image sil;
uniform float shade;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 p = lightVp * vec4(vW, 1.0);
    if (p.w <= 0.0001) { discard; }
    vec2 n = p.xy / p.w;
    vec2 q = vec2(n.x * 0.5 + 0.5, 0.5 - n.y * 0.5);
    if (q.x <= 0.0 || q.y <= 0.0 || q.x >= 1.0 || q.y >= 1.0) { discard; }
    if (Texel(sil, q).a < 0.5) { discard; }
    return vec4(0.0, 0.0, 0.0, shade);
}
#endif
]]

local gpu -- { sh, mesh } or false
local pool = {} -- canvases by index
local function res()
  if gpu == nil then
    gpu = false
    local ok, sh = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(M.SHADER))
    if not ok then M.lastError = tostring(sh); return nil end
    local mesh = love.graphics.newMesh({ { "VertexPosition", "float", 3 } },
      { { -1, 0, -1 }, { 1, 0, -1 }, { 1, 0, 1 }, { -1, 0, 1 } }, "fan", "dynamic")
    gpu = { sh = sh, mesh = mesh }
  end
  return gpu or nil
end

local function canvasAt(i, size)
  local c = pool[i]
  if c and c:getWidth() == size then return c end
  local ok, nc = pcall(love.graphics.newCanvas, size, size, { dpiscale = 1 })
  if not ok then M.lastError = tostring(nc); return nil end
  pool[i] = nc
  return nc
end

-- the floor decal (drawn inside the battle's 3D pass, lent to the trainers' list like Xd76's)
local function drawDecal(me, vp, view, opts)
  local b = res()
  if not (b and vp and me.tex) then return end
  local g = love.graphics
  g.push("all")
  local ok, e = pcall(function()
    local GM = require("src.colosseum.render.gfx.GfxMath")
    local h, fy = me.h, me.fy
    g.setShader(b.sh)
    g.setDepthMode("lequal", false)
    g.setBlendMode("alpha")
    g.setMeshCullMode("none")
    b.sh:send("viewProj", "row", GM.rows(vp))
    b.sh:send("flipY", (opts and opts.flipY) or -1)
    b.sh:send("lightVp", "row", GM.rows(me.lvp))
    b.sh:send("sil", me.tex)
    b.sh:send("shade", (1 - M.DARK) * (me.alpha or 1))
    b.mesh:setVertices({ { me.sx - h, fy, me.sz - h }, { me.sx + h, fy, me.sz - h }, { me.sx + h, fy, me.sz + h }, { me.sx - h, fy, me.sz + h } })
    g.draw(b.mesh)
  end)
  g.pop()
  if not ok then M.lastError = tostring(e) else M.stats.draws = M.stats.draws + 1 end
end

-- the stage's shadow light in the port's world (as Xd76: the black point light, turned with the stage)
local function lightOf(app)
  local rec = app.lights19rec
  local gx, gy, gz = S76.shadowLight(rec)
  if not gx then
    local okG, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
    rec = okG and GL.forOwner and GL.forOwner(app, "battle") or nil
    gx, gy, gz = S76.shadowLight(rec)
  end
  if not gx then return nil end
  local okR, R = pcall(function() return require("src.xd.Xd39BLight").stageTurn(app) end)
  return S76.turn(okR and R or nil, gx, gy, gz)
end

-- render each caster's silhouette from the light (before the battle's own canvas is bound) -> decal pseudo-actors
function M.prepare(app)
  local size = M.wanted()
  if not size then return {} end
  local lx, ly, lz = lightOf(app)
  if not lx then return {} end
  local b = res()
  if not b then return {} end
  local GM = require("src.colosseum.render.gfx.GfxMath")
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local keep = Gfx and Gfx.frame
  if Gfx then Gfx.frame = nil end -- the silhouettes draw plain (no scene variant / shadow pass of another owner)
  local out = {}
  local g = love.graphics
  local cl = M.castersOf(app)
  for i, a in ipairs(cl) do
    a.noBlob16, a.noCast77 = true, true -- the game's shadow replaces the port's blob disc / shadow-map caster
    local cx, cy, cz, r = M.boundOf(a)
    local fy = (a.y or 0) + M.LIFT
    local sx, _, sz, t = S76.project(lx, ly, lz, cx, cy, cz, fy)
    local lvp, lv = M.lightCamera(GM, lx, ly, lz, cx, cy, cz, r)
    local tex = sx and lvp and canvasAt(i, size)
    if tex then
      g.push("all")
      local ok, e = pcall(function()
        g.setCanvas({ tex, depth = true })
        g.clear(0, 0, 0, 0, false, 1)
        g.setColor(1, 1, 1, 1)
        g.setShader()
        a:draw(lvp, lv, { flipY = -1, texMatrix = true, noCull = true })
      end)
      g.pop()
      if ok then
        local d = a.shadow77 or { draw = drawDecal, fade = 0.5, shadow16 = true, noBlob16 = true }
        a.shadow77 = d
        d.tex, d.lvp, d.fy, d.sx, d.sz = tex, lvp, fy, sx, sz
        d.h = r * t * 3
        d.alpha = (a.fade or 1) * (1 - (a.fading or 0))
        d.x, d.y, d.z = sx, fy, sz
        out[#out + 1] = d
      else
        M.lastError = tostring(e)
      end
    end
  end
  if Gfx then Gfx.frame = keep end
  M.stats.casters, M.stats.frames = #out, M.stats.frames + 1
  return out
end

function M.install()
  if M._installed then return end
  M._installed = true
  local BA = require("src.colosseum.battle.BattleApp")
  local oDraw3d = BA.draw3d
  function BA:draw3d(L, ...)
    if not (M.ON and self.xd17) then return oDraw3d(self, L, ...) end
    local ok, list = pcall(M.prepare, self)
    if not ok then M.lastError = tostring(list); list = {} end
    local lent = {}
    if self.trainers then
      for i, d in ipairs(list) do local k = "xd77shadow" .. i; self.trainers[k] = d; lent[#lent + 1] = k end
    end
    local r = { pcall(oDraw3d, self, L, ...) }
    for _, k in ipairs(lent) do self.trainers[k] = nil end
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2)
  end
end

return M
