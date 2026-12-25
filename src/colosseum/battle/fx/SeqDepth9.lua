-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE MOVE SEQUENCES' PARTICLES DEPTH-TESTED (COLO-BFX-9, -- cbfx9). The user / Dolphin (kit colosseum/cbfx1, m3
-- EARTHQUAKE f572..f700 vs the port's m8a): the port's hit smoke read darker and thicker and covered the cracked-ground
-- dome; one puff passing the camera filled the whole screen brown (m8a_057). The port drew every move sequence's
-- particles AFTER the 3D pass, over the picture (SeqPlayer1.draw from MoveFx1: no depth test), so every puff under /
-- behind the dome and the ground showed and stacked.
-- FROM CODE (start.dol, the particle draw 0x8016AB94, at 0x8016B4A0..0x8016B4EC): per particle, from its kind word
-- (lwz +4): GXSetZMode(0x800BCE88)(compare = NOT (kind & 0x10000000), GX_LEQUAL, update = (kind & 0x8) ~= 0).
-- So a battle particle is depth-TESTED against the scene (LEQUAL) unless kind 0x10000000; it writes depth only
-- with kind 0x8 (not done here: no alpha-compare model, a written quad would cut a square out of what lies behind it -
-- counted in M.stats.zwrite).
-- RECONSTRUCTED (the GX vertex path not traced): one depth per quad (the particle's centre, as fx/Ptcl12.drawVp and
-- front/ShadowAura3 do) and a quad whose centre lies nearer than the near plane is skipped whole - a camera-facing
-- quad has one eye depth, so GX's near clip drops all of it (the screen-filling puff).
-- Colosseum battles only (app.fx1seqs, not app.xd17); the reveal smoke (s.depth91) keeps fx/AuraDepth91's draw.
-- Called from AuraDepth91's Gx.finish hook (inside the battle's 3D pass, depth buffer bound); the later overlay
-- SeqPlayer1.draw still runs (Cmd4's pre-draw hangs on it) with the sequence's systems hidden. M.OFF = the old draw.

local M = {}
M.OFF = false
M.NEAR_CULL = true
M.stats = { seqs = 0, drawn = 0, near = 0, noTest = 0, zwrite = 0, errors = 0 }

local NO_TEST, ZWRITE = 0x10000000, 0x8

local function bit(k, b) return math.floor((tonumber(k) or 0) / b) % 2 == 1 end

-- this frame's sequences drawn here: Colosseum battle, not the reveal smoke
function M.wants(app, s)
  return not M.OFF and type(app) == "table" and app.fx1seqs ~= nil and not app.xd17 and s ~= nil and not s.depth91
    and s.systems ~= nil and #s.systems > 0
end

-- the GX alpha compare in the pixel stage (cbfx9, FROM CODE: GXSetAlphaCompare args at 0x8016B2F8; GX compare
-- 0 NEVER 1 LESS 2 EQUAL 3 LEQUAL 4 GREATER 5 NEQUAL 6 GEQUAL 7 ALWAYS, ops 0 AND 1 OR 2 XOR 3 XNOR, 8-bit alpha)
local ACMP = [[
uniform vec4 acA; // comp0, ref0, comp1, ref1 (refs 0..255)
uniform float acOp;
bool acCmp(float c, float a, float r) {
  if (c < 0.5) return false;
  if (c < 1.5) return a < r;
  if (c < 2.5) return abs(a - r) < 0.5;
  if (c < 3.5) return a <= r;
  if (c < 4.5) return a > r;
  if (c < 5.5) return abs(a - r) >= 0.5;
  if (c < 6.5) return a >= r;
  return true;
}
bool acPass(float alpha) {
  float a = floor(clamp(alpha, 0.0, 1.0) * 255.0 + 0.5);
  bool p0 = acCmp(acA.x, a, acA.y);
  bool p1 = acCmp(acA.z, a, acA.w);
  if (acOp < 0.5) return p0 && p1;
  if (acOp < 1.5) return p0 || p1;
  if (acOp < 2.5) return p0 != p1;
  return p0 == p1;
}
]]
M.ACMP = true

local depthShader, envDepthShader
local function shaders()
  if depthShader == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
#ifdef VERTEX
uniform float pz;
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 p = transform_projection * vertex_position;
  p.z = pz * p.w;
  return p;
}
#endif
#ifdef PIXEL
]] .. ACMP .. [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen) {
  vec4 c = Texel(tex, uv) * colour;
  if (!acPass(c.a)) discard;
  return c;
}
#endif
]])
    depthShader = ok and sh or false
    if not ok then M.stats.err = tostring(sh) end
  end
  if envDepthShader == nil then
    local ok, sh = pcall(love.graphics.newShader, [[
#ifdef VERTEX
uniform float pz;
#else
uniform vec4 envColour;
#endif
#ifdef VERTEX
vec4 position(mat4 transform_projection, vec4 vertex_position) {
  vec4 p = transform_projection * vertex_position;
  p.z = pz * p.w;
  return p;
}
#endif
#ifdef PIXEL
]] .. ACMP .. [[
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen) {
  vec4 t = Texel(tex, uv);
  vec4 c = vec4(mix(envColour.rgb, colour.rgb, t.rgb), mix(envColour.a, colour.a, t.a));
  if (!acPass(c.a)) discard;
  return c;
}
#endif
]])
    envDepthShader = ok and sh or false
    if not ok then M.stats.envErr = tostring(sh) end
  end
  return depthShader or nil, envDepthShader or nil
end

-- one system through vp into the bound canvas (cw x ch), each quad at its centre's depth, tested LEQUAL
local function drawSystem(e, world, vp, cw, ch, imageFn)
  local PD = require("src.colosseum.battle.fx.ParticleDraw1")
  local dsh, esh = shaders()
  local at, recs = {}, {}
  local cur
  local function world2(p) cur = p; return world(p) end
  local function project(x, y, z)
    local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
    local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
    local cz = vp[9] * x + vp[10] * y + vp[11] * z + vp[12]
    local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
    if w <= 0.01 then return nil end
    local nz = cz / w
    if M.NEAR_CULL and nz < -1 then M.stats.near = M.stats.near + 1; return nil end
    local sx, sy = (cx / w * 0.5 + 0.5) * cw, (0.5 - cy / w * 0.5) * ch
    local r = { sx, sy, nz, cur }
    local row = at[sx]
    if not row then row = {}; at[sx] = row end
    if not row[sy] then row[sy] = r end
    recs[#recs + 1] = r
    return sx, sy, w
  end
  if not dsh then -- no shader: the plain draw (no depth), as before
    return pcall(PD.draw, e.sys, project, e.groups, imageFn, { world = world2, screenW = cw })
  end
  local function recAt(x, y)
    local row = x and at[x]
    local hit = row and row[y]
    if hit then return hit end
    local best, bd = nil, math.huge
    for _, d in ipairs(recs) do
      local dd = (d[1] - x) ^ 2 + (d[2] - y) ^ 2
      if dd < bd then bd, best = dd, d end
      if dd == 0 then break end
    end
    return best
  end
  local g = love.graphics
  local oDraw, oRect, oSetShader, oEnv = g.draw, g.rectangle, g.setShader, PD.envShader
  local mode, lastAc
  local Ps = require("src.colosseum.Ps35")
  local function prep(r)
    if not r then return end
    local pz = math.max(-1, math.min(1, r[3]))
    pcall(dsh.send, dsh, "pz", pz)
    if esh then pcall(esh.send, esh, "pz", pz) end
    local p = r[4]
    local want = (p and bit(p.kind, NO_TEST)) and "always" or "lequal"
    if p and bit(p.kind, ZWRITE) then M.stats.zwrite = M.stats.zwrite + 1 end
    if want ~= mode then mode = want; g.setDepthMode(want, false) end
    if want == "always" then M.stats.noTest = M.stats.noTest + 1 end
    -- the alpha compare (Ps35.aref9: the default 0x33 / 1 / 255 keeps every texel with alpha >= 1)
    local m, r0, r1 = 7 * 8, 0, 255
    if M.ACMP and p and p.kind then m, r0, r1 = Ps.aref9(p) end
    local key = m * 65536 + r0 * 256 + r1
    if key ~= lastAc then
      lastAc = key
      local a = { math.floor(m / 8) % 8, r0, m % 8, r1 }
      local op = math.floor(m / 64) % 4
      pcall(dsh.send, dsh, "acA", a); pcall(dsh.send, dsh, "acOp", op)
      if esh then pcall(esh.send, esh, "acA", a); pcall(esh.send, esh, "acOp", op) end
      if m ~= 0x33 or r0 > 1 or r1 < 255 then M.stats.acmp = (M.stats.acmp or 0) + 1 end
    end
  end
  g.push("all")
  mode = "lequal"
  g.setDepthMode("lequal", false)
  for _, sh in ipairs({ dsh, esh }) do if sh then pcall(sh.send, sh, "acA", { 7, 0, 7, 255 }); pcall(sh.send, sh, "acOp", 0) end end -- ALWAYS until a particle's own
  local ok, err = pcall(function()
    if esh then PD.envShader = function() return esh end end
    g.setShader = function(sh2) if sh2 == nil then return oSetShader(dsh) end return oSetShader(sh2) end
    g.draw = function(img, a1, a2, ...)
      local x, y
      if type(a1) == "number" then x, y = a1, a2 else x, y = a2, ... end
      if type(x) == "number" and type(y) == "number" then prep(recAt(x, y)) end
      return oDraw(img, a1, a2, ...)
    end
    g.rectangle = function(md, x, y, rw, rh, ...)
      prep(recAt(x + (rw or 0) / 2, y + (rh or 0) / 2))
      return oRect(md, x, y, rw, rh, ...)
    end
    oSetShader(dsh)
    PD.draw(e.sys, project, e.groups, imageFn, { world = world2, screenW = cw })
  end)
  g.draw, g.rectangle, g.setShader, PD.envShader = oDraw, oRect, oSetShader, oEnv
  g.setShader()
  g.pop()
  return ok, err
end

-- draw s's particles (placed and turned with the battler, SeqPlayer1.draw's world mapping) depth-tested
function M.drawSeq(app, s, vp, cw, ch)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local yaw = math.rad(s.a and s.a.facing or 0)
  local cy, sy = math.cos(yaw), math.sin(yaw)
  local k = SP.genScale and SP.genScale(app, s) or 1
  local imageFn = function(key) return SP.image(app.f, key) end
  for _, e in ipairs(s.systems) do
    if e.sys and #e.sys.particles > 0 then
      local x, y, z = SP.anchorOf(app, s, e.r)
      local function world(p) return x + k * (p.x * cy + p.z * sy), y + k * p.y, z + k * (-p.x * sy + p.z * cy) end
      local saved
      if k ~= 1 then
        saved = {}
        for i, p in ipairs(e.sys.particles) do saved[i] = p.size; p.size = (p.size or 1) * k end
      end
      local ok, err = drawSystem(e, world, vp, cw, ch, imageFn)
      if saved then for i, p in ipairs(e.sys.particles) do if saved[i] ~= nil then p.size = saved[i] end end end
      if not ok then M.stats.errors = M.stats.errors + 1; M.lastError = tostring(err) end
      M.stats.drawn = M.stats.drawn + #e.sys.particles
    end
  end
  s.depth9at = app.t
  M.stats.seqs = M.stats.seqs + 1
end

-- the Gx.finish hook's part: every wanted sequence of the owner
function M.finish(owner, vp)
  if M.OFF or type(owner) ~= "table" or not owner.fx1seqs or owner.xd17 or not vp then return end
  local g = love.graphics
  local cv = g.getCanvas()
  local cw, ch = cv and cv:getWidth() or g.getWidth(), cv and cv:getHeight() or g.getHeight()
  for _, s in ipairs(owner.fx1seqs) do
    if M.wants(owner, s) then
      local ok, err = pcall(M.drawSeq, owner, s, vp, cw, ch)
      if not ok then M.stats.errors = M.stats.errors + 1; M.lastError = tostring(err) end
    end
  end
end

-- the overlay draw's part: true when the sequence's particles were drawn in the 3D pass this frame
function M.drawnThisFrame(app, s)
  return not M.OFF and s ~= nil and app ~= nil and s.depth9at ~= nil and s.depth9at == app.t
end

return M
