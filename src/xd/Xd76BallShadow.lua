-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CATCH-16 (-- xdcatch16): THE POKe BALL's DROP SHADOW in the catch / snag LAND, SHAKE and MISS shots.
-- Installed by Xd60Catch.install (one tagged line). XD battles only (app.xd17). XDCATCH16_SHADOW=0 = before (no shadow).
--
-- MEASURED Dolphin (kit xd/catch1 dol/frames/wc12 360 / 400, sn14): a dark ellipse on the floor under the ball, in the
--    air and at rest, offset away from a high light; inside it the floor is x0.47 (51/109, 46/100, 32/68); hard edge
--    (1-2 px). Trainers and POKeMON get the same kind of shadow (their silhouettes) - not ported here (see below).
-- FROM CODE (RAM image tmp10/mem_wc11.bin, the shake): the game's "GSmodel shadow" (0x800FD4D4, strings 0x802ED140
--    "shadow.h" / "model shadow") keeps 5 slots at 0x80443358 (0x58 each); each slot owns an HSD_Shadow (+0x54: sysdolphin
--    shadow.c = a texture rendered from a light camera and PROJECTED onto the scene). Per frame it adds the slot's models
--    (0x8025EE68, bound = the model's largest box extent + 7.0 at r13-0x4ED0), sets the shadow colour byte 255 - 0x80
--    (r13-0x4EE0 = 0x80 -> shadow +0x20 = 0x7F) and a 512 x 512 texture (r13-0x4EDC / -0x4ED8). At the shake: slot 1 =
--    the ball, its camera eye (-34.692, 133.363, -51.383) looking at the ball (35.008, 0.457, 0) through a narrow
--    frustum (near 0.1, half-size 0.00568). FROM DATA: that eye is the battle stage's POINT LIGHT with colour (0, 0, 0)
--    (esaba_A_bf pts[1], colosseum_lights) - every *_bf stage set has one such black point light high over the arena
--    (a light used only for shadows). So the shadow = the ball's silhouette projected from that point onto the floor.
-- PORT: the ball is a sphere (cmdl box +-0.45), so its projected silhouette is drawn exactly per pixel on the floor
--    plane (the battler's ground height): a floor point is in shadow when the ray from the light to it passes within the
--    ball's radius of the ball centre. Darkened x(1 - 0x80/255) = 0.50 (alpha blend black), a 6% soft band for the edge.
--    RECONSTRUCTED: the floor as a plane (the game projects onto the stage mesh: the same on a flat arena); the get
--    (flight / absorb) step not shadowed (Dolphin wc12 346: the ball high in the bubble, no shadow seen).
-- NOT PORTED: the battlers' / trainers' silhouette shadows (the same GSmodel slots 0 / 2: Dolphin wc12 300 / 520 show
--    GLIGAR's and MICHAEL's; the port draws none) - a render-to-texture pass, a separate item.
--    xdcatch17: now ported in src/xd/Xd77BattlerShadow.lua (installed from M.install below).
local M = { ON = os.getenv == nil or os.getenv("XDCATCH16_SHADOW") ~= "0", stats = { draws = 0, steps = 0, nolight = 0 } }
M.DARK = 1 - 0x80 / 255 -- FROM CODE: r13-0x4EE0 = 0x80 (the floor keeps ~0.50; MEASURED 0.47)
M.EDGE = 0.06 -- the soft band, as a fraction of the radius (Dolphin: 1-2 px at 640 x 480)
M.LIFT = 0.03 -- the decal over the floor plane (depth test against the stage, no depth write)
-- 2. NOBLOB (item 2, "the dark shake shot"): MEASURED kit run k16b (wild GLIGAR, SHADOWS = BLOB, the MEDIUM preset):
--    the shake shot had a ~6-unit dark soft disc round the ball (floor 95 inside vs 123-133 outside; Dolphin wc12 400 /
--    420 an even floor 108-110). Cause: the sequence's scene models are lent to the battle's trainer list for the 3D
--    pass (MoveFx1) and Gfx's BLOB pass (a port option, not the game's) gave the wild shake ball - its root on the floor
--    - a caster disc (r = max(3, 4 x 1.5)). The game has no such disc (its shadows: the GSmodel slots above). XD sequence
--    models now carry noBlob16 (Gfx skips them). XDCATCH16_NOBLOB=0 = before.
M.NOBLOB = os.getenv == nil or os.getenv("XDCATCH16_NOBLOB") ~= "0"

-- (pure) the shadow light of a stage light set { pts = { {x,y,z,r,g,b} } } in GAME axes: the first black point light
-- (every *_bf set has one), else the highest point light, else nil
function M.shadowLight(rec)
  if type(rec) ~= "table" or type(rec.pts) ~= "table" then return nil end
  local best
  for _, p in ipairs(rec.pts) do
    if type(p) == "table" and p[1] and p[2] and p[3] then
      if (p[4] or 0) + (p[5] or 0) + (p[6] or 0) <= 0.004 then return p[1], p[2], p[3] end
      if not best or p[2] > best[2] then best = p end
    end
  end
  if best then return best[1], best[2], best[3] end
  return nil
end

-- (pure) the light in the port's world: R = row-major 3x3 game -> port (Xd39BLight.stageTurn), nil = identity
function M.turn(R, x, y, z)
  if not R then return x, y, z end
  return R[1] * x + R[2] * y + R[3] * z, R[4] * x + R[5] * y + R[6] * z, R[7] * x + R[8] * y + R[9] * z
end

-- (pure) the centre of a sphere's shadow on the plane y = fy, cast from the point light (lx, ly, lz), and the scale t
-- (light-to-floor over light-to-centre); nil when the light is not above the ball
function M.project(lx, ly, lz, cx, cy, cz, fy)
  local dy = ly - cy
  if dy <= 1e-4 or ly <= fy then return nil end
  local t = (ly - fy) / dy
  return lx + (cx - lx) * t, fy, lz + (cz - lz) * t, t
end

-- (pure) is the floor point (px, py, pz) inside the ball's shadow? (the light -> point ray within r of the centre)
function M.inShadow(lx, ly, lz, cx, cy, cz, r, px, py, pz)
  local ax, ay, az = cx - lx, cy - ly, cz - lz
  local bx, by, bz = px - lx, py - ly, pz - lz
  local bl = math.sqrt(bx * bx + by * by + bz * bz)
  if bl < 1e-6 or (ax * bx + ay * by + az * bz) <= 0 then return false end
  local x, y, z = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
  return math.sqrt(x * x + y * y + z * z) / bl < r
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
uniform vec3 lightPos;
uniform vec4 ball;
uniform vec2 shade;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec3 a = ball.xyz - lightPos;
    vec3 b = vW - lightPos;
    float bl = length(b);
    if (bl < 0.0001 || dot(a, b) <= 0.0) { discard; }
    float d = length(cross(a, b)) / bl;
    float k = 1.0 - smoothstep(ball.w * (1.0 - shade.y), ball.w, d);
    if (k <= 0.003) { discard; }
    return vec4(0.0, 0.0, 0.0, shade.x * k);
}
#endif
]]

local gpu -- { sh, mesh } or false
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

-- the decal's draw (BattleApp's drawActor calls it inside the battle's 3D pass, the canvas' depth bound)
local function drawShadow(me, vp, view, opts)
  local b = res()
  if not (b and vp and me.ball) then return end
  local cx, cy, cz = M.centreOf(me.ball, me.bx or 0, me.by or 0, me.bz or 0)
  if not (cx and cy and cz) then return end
  local fy = me.floor + M.LIFT
  local sx, _, sz, t = M.project(me.lx, me.ly, me.lz, cx, cy, cz, fy)
  if not sx then return end
  local h = me.r * t * 3 -- the ellipse fits (stretch along the light <= ~1 / cos of its slant; the shader cuts the rest)
  local g = love.graphics
  g.push("all")
  local ok, e = pcall(function()
    local GM = require("src.colosseum.render.gfx.GfxMath")
    g.setShader(b.sh)
    g.setDepthMode("lequal", false)
    g.setBlendMode("alpha")
    g.setMeshCullMode("none")
    b.sh:send("viewProj", "row", GM.rows(vp))
    b.sh:send("flipY", (opts and opts.flipY) or -1)
    b.sh:send("lightPos", { me.lx, me.ly, me.lz })
    b.sh:send("ball", { cx, cy, cz, me.r })
    b.sh:send("shade", { 1 - M.DARK, M.EDGE })
    b.mesh:setVertices({ { sx - h, fy, sz - h }, { sx + h, fy, sz - h }, { sx + h, fy, sz + h }, { sx - h, fy, sz + h } })
    g.draw(b.mesh)
  end)
  g.pop()
  if not ok then M.lastError = tostring(e) else M.stats.draws = M.stats.draws + 1 end
end

-- (pure) the ball's radius (half its largest box extent: the 0.9-unit POKe BALL = 0.45) and its box centre in model
-- space - the wild SHAKE ball's box is 0 .. 0.9 in y (its root at the floor, the ball rocking on it; 3 joints + clip),
-- the land / snag balls' -0.45 .. 0.45
function M.sphereOf(rec)
  local m = rec and rec.model
  local mx, mn = m and m.bmax, m and m.bmin
  if not (mx and mn) then return nil end
  local r = 0
  for i = 1, 3 do r = math.max(r, ((mx[i] or 0) - (mn[i] or 0)) / 2) end
  if r <= 0 then return nil end
  return r, ((mx[1] or 0) + (mn[1] or 0)) / 2, ((mx[2] or 0) + (mn[2] or 0)) / 2, ((mx[3] or 0) + (mn[3] or 0)) / 2
end

-- the ball centre in the port's world: the box centre through the model's world matrix (a rider: SeqPlayer1's e.a.world,
-- row-major) or added to its position (RECONSTRUCTED: the shake clip's rocking not followed - the centre stays over the root)
function M.centreOf(a, bx, by, bz)
  local W
  if type(a.world) == "function" then local ok, w = pcall(a.world, a); W = ok and w or nil end
  if type(W) == "table" and W[12] then
    return W[1] * bx + W[2] * by + W[3] * bz + W[4], W[5] * bx + W[6] * by + W[7] * bz + W[8], W[9] * bx + W[10] * by + W[11] * bz + W[12]
  end
  if not (a.x and a.y and a.z) then return nil end
  return a.x + bx, a.y + by, a.z + bz
end

-- after each update of a ball step: the light (port world) and floor for its shadow decals
function M.prepare(app, s)
  local C = package.loaded["src.xd.Xd60Catch"]
  if not (C and C.isBallStep68 and C.isBallStep68(s.def)) then s.shadow16 = nil; return end
  local rec = app.lights19rec
  local gx, gy, gz = M.shadowLight(rec)
  if not gx then
    local okG, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
    rec = okG and GL.forOwner and GL.forOwner(app, "battle") or nil
    gx, gy, gz = M.shadowLight(rec)
  end
  if not gx then M.stats.nolight = M.stats.nolight + 1; s.shadow16 = nil; return end
  local okR, R = pcall(function() return require("src.xd.Xd39BLight").stageTurn(app) end)
  local lx, ly, lz = M.turn(okR and R or nil, gx, gy, gz)
  local sh = s.shadow16
  if not sh then sh = {}; s.shadow16 = sh; M.stats.steps = M.stats.steps + 1 end
  sh.lx, sh.ly, sh.lz, sh.floor = lx, ly, lz, (s.a and s.a.y) or 0
end

-- the decal pseudo-actors of a sequence list's live balls (lent to the 3D pass with the models; fade 0.5 keeps them out
-- of Gfx's casters (fade > 0.5) - drawActor's colour alpha is not read by the shader)
function M.decals(list)
  local out = {}
  for _, s in ipairs(list or {}) do
    local sh = s.shadow16
    if sh then
      for _, e in ipairs(s.models or {}) do
        local r, bx, by, bz
        if e.live then r, bx, by, bz = M.sphereOf(e.r) end
        if r and e.a and not e.a.hidden then
          e.shadow16 = e.shadow16 or { draw = drawShadow, fade = 0.5, shadow16 = true }
          local d = e.shadow16
          d.ball, d.r, d.lx, d.ly, d.lz, d.floor = e.a, r, sh.lx, sh.ly, sh.lz, sh.floor
          d.bx, d.by, d.bz = bx, by, bz
          d.x, d.y, d.z = e.a.x, sh.floor, e.a.z
          out[#out + 1] = d
        end
      end
    end
  end
  return out
end

function M.install()
  if M._installed then return end
  M._installed = true
  pcall(function() require("src.xd.Xd77BattlerShadow").install() end) -- xdcatch17: the battlers' / trainers' silhouette shadows (XDCATCH17_SHADOW=0 = none)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local oUpdate, oLive = SP.update, SP.liveModels
  SP.update = function(app, s, ...)
    local alive, x2 = oUpdate(app, s, ...)
    if M.ON and app and app.xd17 and s and s.def then pcall(M.prepare, app, s) end
    if M.NOBLOB and app and app.xd17 and s and s.models then for _, e in ipairs(s.models) do if e.a then e.a.noBlob16 = true end end end -- item 2: no Gfx blob under XD sequence models
    return alive, x2
  end
  SP.liveModels = function(list, ...)
    local out = oLive(list, ...)
    if M.ON then
      local ok, extra = pcall(M.decals, list)
      if ok then for _, d in ipairs(extra) do out[#out + 1] = d end end
    end
    return out
  end
end

return M
