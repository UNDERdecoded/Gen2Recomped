-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A BATTLER'S MODEL COLOUR THAT EVERY MATERIAL SHADER SHOWS (fx round 4). The type-4 kind-0 colour keys on a
-- battler (0x8013B268: 128 = unchanged; moves dim the user 128 -> 45, the down-in takes it to black, Hyper /
-- Shadow keys) were drawn by round 1 as the draw colour - which the graphics settings' material shaders
-- (GAME COLOURS / REMASTER, render/gfx) re-light from the texture and ignore, so no tint showed with them.
-- Here the model is drawn as it is, then the colour is applied over it with the model's own geometry (its
-- skin, its cut-outs) and depth, independent of whichever shader drew it:
--   * darkening channels (value < 128): a MULTIPLY pass by value / 128;
--   * brightening channels (> 128): an ADD pass of the model's own unlit colour x (value / 128 - 1)
--     (RECONSTRUCTED: GX scales the lit colour; the port adds the albedo share).

local M = {}
M.OFF = false
M.stats = { passes = 0 }

local PIXEL = [[
#ifdef PIXEL
uniform vec2 uvScale;
uniform vec2 uvOffset;
uniform vec4 diffuse;
uniform float useTexture;
uniform float addMode;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 t = useTexture > 0.5 ? Texel(tex, uv * uvScale + uvOffset) : vec4(1.0);
    if (t.a * diffuse.a < 0.3) { discard; }
    if (addMode > 0.5) { return vec4(t.rgb * diffuse.rgb * colour.rgb, 1.0); }
    return vec4(colour.rgb, 1.0);
}
#endif
]]
local shaders = {}
local function shaderFor(skin)
  local key, src
  if skin and skin.mode == "gpu" then
    local CS = require("src.colosseum.render.CmdlSkin")
    local b = CS.bucketFor(skin.np)
    if not b then return nil end
    key = b
    src = CS.VERTEX:gsub("NBONES", tostring(b * 3)) .. PIXEL
  else
    key = "static"
    src = require("src.colosseum.render.CmdlMesh").VERTEX .. PIXEL
  end
  if shaders[key] == nil then
    local ok, sh = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(src))
    shaders[key] = ok and sh or false
    if not ok then M.lastError = "tint shader: " .. tostring(sh) end
  end
  return shaders[key] or nil
end

-- the factors per channel (128 = 1)
function M.factors(t)
  return (t[1] or 128) / 128, (t[2] or 128) / 128, (t[3] or 128) / 128
end

-- tintjit1 (user 2026-12-30: "squares all over the Pokemon's bodies when it shows the shadow", CROCONAW, MAKUHITA, NEXT-GEN on): NEXT-GEN's
-- TAA draws the scene a sub-pixel off each frame (Gfx's CmdlMesh.draw wrapper: st.jitter x the model's matrix); this pass
-- did not, so its depth lay in front of the model on some faces and behind it on others - the colour took whole facets
-- and left the next ones. The same offset here, and a hair toward the eye (BIAS, in clip z / w): another shader's
-- rounding (and the ES compilers') can't put it behind the surface it colours.
M.JITTER = true
M.BIAS = 1e-5
function M.matrix(mvp, jitter)
  local MM = require("src.colosseum.render.ModelMesh")
  if jitter and M.JITTER then mvp = MM.mul4(jitter, mvp) end
  local o, k = {}, M.BIAS
  for i = 1, 16 do o[i] = mvp[i] end
  for i = 9, 12 do o[i] = mvp[i] - k * mvp[i + 4] end
  return o
end
local function pass(a, vp, sh, mode, r, gg, b)
  local cm = a.m and a.m.mesh
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local w = a:world()
  local Gx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local st = Gx and not Gx.disabled and Gx.frame
  local mvp = M.matrix(MM.mul4(vp, w), type(st) == "table" and st.jitter or nil) -- tintjit1
  g.setShader(sh)
  if cm.skin then cm.skin:send(sh) end
  sh:send("viewProj", "row", { { mvp[1], mvp[2], mvp[3], mvp[4] }, { mvp[5], mvp[6], mvp[7], mvp[8] },
    { mvp[9], mvp[10], mvp[11], mvp[12] }, { mvp[13], mvp[14], mvp[15], mvp[16] } })
  sh:send("flipY", -1)
  sh:send("addMode", mode == "add" and 1 or 0)
  if mode == "add" then g.setBlendMode("add", "premultiplied") elseif mode ~= "depth" then g.setBlendMode("multiply", "premultiplied") end
  g.setColor(r, gg, b, 1)
  if mode == "depth" then g.setColorMask(false, false, false, false); g.setDepthMode("less", true) -- xd40b6: the pre-pass
  else g.setColorMask(true, true, true, true); g.setDepthMode("lequal", false) end
  for _, p in ipairs(cm.parts or {}) do
    sh:send("diffuse", p.diffuse or { 1, 1, 1, 1 })
    sh:send("uvScale", p.uvScale or { 1, 1 })
    sh:send("uvOffset", p.uvOffset or { 0, 0 })
    if p.image then cm.mesh:setTexture(p.image); sh:send("useTexture", 1) else cm.mesh:setTexture(); sh:send("useTexture", 0) end
    cm.mesh:setDrawRange(p.first, p.count)
    g.draw(cm.mesh)
  end
  cm.mesh:setDrawRange()
end

-- the colour over an already drawn (posed) actor; t = { r, g, b } with 128 = unchanged
function M.apply(a, vp, t)
  if M.OFF or not (a and t and vp) then return false end
  local cm = a.m and a.m.mesh
  if not (cm and cm.mesh) then return false end
  local fr, fg, fb = M.factors(t)
  -- fx r7: a translucent draw (Cmd4's afterimages: the model again at alpha 0.5 (k / N)^2) takes the colour
  -- at its own share: the pass is a framebuffer MULTIPLY over the model's outline, which at full strength made
  -- each faint ghost an opaque dark copy. (Double Team's black user is the game's own: its target-2 key goes
  -- 128 -> 0 and Dolphin shows a black SHUCKLE with see-through black afterimages - fx7 dol_dt.png.)
  M.TRANSLUCENT_SHARE = M.TRANSLUCENT_SHARE ~= false
  local al = (love.graphics.getColor and select(4, love.graphics.getColor())) or 1
  if al < 0.999 and M.TRANSLUCENT_SHARE then
    al = math.max(0, al)
    local function share(v) if v < 1 then return 1 - al * (1 - v) end return 1 + al * (v - 1) end
    fr, fg, fb = share(fr), share(fg), share(fb)
    M.stats.shared = (M.stats.shared or 0) + 1
  end
  if math.abs(fr - 1) < 0.004 and math.abs(fg - 1) < 0.004 and math.abs(fb - 1) < 0.004 then return true end
  local sh = shaderFor(cm.skin)
  if not sh then return false end
  local g = love.graphics
  g.push("all")
  -- xd40b6: a DEPTH PRE-PASS of the model's own surface first (no colour). Without it the colour pass reached every layer
  -- of the model wherever the depth buffer did not already hold it - the hidden faces (the far ear, the inside of the
  -- head) were multiplied over the front ones: XD's Shadow TEDDIURSA under wzx_dark_pokemon's target-2 colour showed a
  -- see-through "ghost" copy (kit bfx5 k3 vs k4 = Tint4 off). Where the depth is already there the pre-pass writes nothing.
  if M.PREPASS ~= false then pass(a, vp, sh, "depth", 1, 1, 1); M.stats.prepass = (M.stats.prepass or 0) + 1 end
  if fr < 1 or fg < 1 or fb < 1 then pass(a, vp, sh, "mul", math.min(1, fr), math.min(1, fg), math.min(1, fb)) end
  if fr > 1 or fg > 1 or fb > 1 then pass(a, vp, sh, "add", math.max(0, fr - 1), math.max(0, fg - 1), math.max(0, fb - 1)) end
  g.pop()
  M.stats.passes = M.stats.passes + 1
  return true
end

return M
