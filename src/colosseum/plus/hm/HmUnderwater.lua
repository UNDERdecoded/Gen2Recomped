-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8 (user feedback 2026-12-16): the UNDERWATER WORLD below a DIVE spot.
--
--   * a + room with `underwater = true` (an assembled room, hm/HmGround) is drawn under water: a blue hue,
--     moving caustic light, a soft ripple of the picture, fog towards the edges and rising bubbles - one
--     screen-space pass after the 3D (this module's shader; LOW / phones: the tint and bubbles only, no shader);
--   * Wes SWIMS: no swimming motion exists on the disc for him, so it is RECONSTRUCTED on his own rig
--     (round 10: hm/HmSwim - a procedural front crawl / tread posed from his rest skeleton at run time;
--     round 8's tilted walk stays behind M.TILT_ONLY);
--   * LIGHT SHAFTS (obstacle kind `shaft`, hm/HmModels: a pale translucent column from the surface) mark the
--     places where he can SURFACE: the field-move button there asks DIVE ("go back up?") and brings him to
--     the matching dark-water spot above (`to = { room, entry }`), riding again (hm/HmSurf).
-- Nothing here touches a disc room; only rooms that say `underwater = true` change.

local M = {}
M.stats = { frames = 0, shader = 0, bubbles = 0, swimFrames = 0 }
M.TINT = { 0.10, 0.32, 0.52 }
M.SWIM_PITCH = 62   -- degrees forward
M.SWIM_LIFT = 9     -- u off the sea floor
M.bubbles = {}

local SHADER = [[
extern number t;
extern vec3 tint;
vec4 effect(vec4 col, Image tex, vec2 uv, vec2 sc) {
  vec2 d = vec2(sin(uv.y * 38.0 + t * 1.7), cos(uv.x * 31.0 + t * 1.3)) * 0.0022;
  vec4 c = Texel(tex, uv + d);
  // caustics: two moving interference patterns
  float k1 = sin(uv.x * 26.0 + t * 1.1 + sin(uv.y * 17.0 + t * 0.7) * 2.0);
  float k2 = sin(uv.y * 23.0 - t * 0.9 + sin(uv.x * 19.0 - t * 0.6) * 2.0);
  float caus = pow(max(0.0, k1 * k2), 3.0) * 0.35 * (1.0 - uv.y * 0.6);
  vec3 under = mix(c.rgb, c.rgb * vec3(0.45, 0.78, 1.0) + tint * 0.22, 0.72) + vec3(caus * 0.6, caus * 0.9, caus);
  // fog towards the edges and the depth of the picture's lower half
  float r = distance(uv, vec2(0.5, 0.45));
  float fog = clamp(r * 1.25 - 0.18, 0.0, 0.75);
  under = mix(under, tint * 0.75, fog);
  return vec4(under, 1.0) * col;
}
]]

function M.isUnder(f) return f and f.rec and f.rec.plusRoom and f.rec.plusRoom.underwater == true end

local function low()
  local ok, GS = pcall(require, "src.colosseum.GfxSettings")
  if ok and type(GS) == "table" and GS.get then
    local okG, q = pcall(GS.get, "quality")
    if okG and (q == "low" or q == "LOW") then return true end
  end
  local okP, Platform = pcall(require, "src.core.Platform")
  return okP and Platform and Platform.isMobile and Platform.isMobile() or false
end

-- round 8's swim (kept behind M.TILT_ONLY): the body pitched forward, lifted, a slow bob, his walk clip
function M.tiltWorld(p)
  p.world = function(self)
    local r = math.rad(self.facing or 0)
    local c, s = math.cos(r), math.sin(r)
    local pr = math.rad(M.SWIM_PITCH)
    local cp, sp = math.cos(pr), math.sin(pr)
    local bob = math.sin((M.t or 0) * 2.2) * 1.2
    return { c, s * sp, s * cp, self.x,
             0, cp, -sp, self.y + M.SWIM_LIFT + bob,
             -s, c * sp, c * cp, self.z,
             0, 0, 0, 1 }
  end
end

-- per frame (HmGround.tick): Wes swims here; the bubbles rise
function M.tick(f, dt)
  local p = f and f.player
  if not p then return end
  do local ok, e = pcall(require("src.colosseum.plus.under.UnderFx1").tick, f, dt); if not ok then require("src.colosseum.plus.under.UnderFx1").stats.err = tostring(e) end end -- under1: the look, plants, fish, the way up (plus/under)
  if not M.isUnder(f) then
    if rawget(p, "plusSwim") then require("src.colosseum.plus.hm.HmSwim").stop(p); p.world, p.plusSwim = nil, nil end
    if f.partner and f.partner.plusUnder then f.partner.hidden, f.partner.plusUnder = f.partner.plusWasHidden, nil end
    return
  end
  -- Rui waits above (the partner is not drawn under water)
  if f.partner and f.partner.plusUnder and not f.partner.hidden then f.partner.hidden = true end -- under1: (the road showed her again: she stood on the sea bed)
  if f.partner and not f.partner.plusUnder then f.partner.plusUnder, f.partner.plusWasHidden, f.partner.hidden = true, f.partner.hidden, true end
  M.t = (M.t or 0) + dt
  -- round 10 (user): the procedural SWIM on his own rig (hm/HmSwim: crawl / tread, kicks, roll, bob);
  -- M.TILT_ONLY = true keeps round 8's tilted walk
  if not rawget(p, "plusSwim") then
    p.plusSwim = true
    if M.TILT_ONLY then M.tiltWorld(p) end
    M.stats.swimStarts = (M.stats.swimStarts or 0) + 1
  end
  if not M.TILT_ONLY then require("src.colosseum.plus.hm.HmSwim").update(p, dt) end
  M.stats.swimFrames = M.stats.swimFrames + 1
  -- bubbles (screen space, 0..1)
  if #M.bubbles < 40 and math.random() < dt * 14 then
    M.bubbles[#M.bubbles + 1] = { x = math.random(), y = 1.05, r = 1.5 + math.random() * 3.5, v = 0.06 + math.random() * 0.1, w = math.random() * 6 }
    M.stats.bubbles = M.stats.bubbles + 1
  end
  for i = #M.bubbles, 1, -1 do
    local b = M.bubbles[i]
    b.y = b.y - b.v * dt
    b.x = b.x + math.sin((M.t or 0) * 2 + b.w) * 0.0006
    if b.y < -0.05 then table.remove(M.bubbles, i) end
  end
end

-- cpfxp2: the bubbles IN the water (fx/FieldFx.flush): Wes's breath - a handful from his head every few seconds, the small ones
-- slower, swelling as they rise - trains of bubbles from vents in the bed (some of the 110 u squares round him have one), and silt
-- hanging in the light. All from the clock: nothing kept. They were outlined circles sliding over the glass of the screen.
local sin, cos, floor, sqrt = math.sin, math.cos, math.floor, math.sqrt
local function hs(a, b) local n = sin(a * 12.9898 + b * 78.233) * 43758.5453; return n - floor(n) end
M.BREATH = 3.4 -- s
function M.bubbles3d(f, K)
  local p = f.player
  if not p then return end
  local t = M.t or 0
  local Z = math.max(1, math.min(2.3, (f.camDist or 110) / 110)) -- (the deep rooms' camera stands 250 u away: a true-sized bubble was two pixels)
  -- the breath
  local B = M.BREATH
  for back = 0, 1 do
    local n = floor(t / B) - back
    if n >= 0 then
      if M.breathN ~= n and back == 0 then M.breathN = n; M.bx, M.by, M.bz, M.ox, M.oy, M.oz = p.x, (p.y or 0) + 15, p.z, M.bx or p.x, M.by or (p.y or 0) + 15, M.bz or p.z end
      local x, y, z = back == 0 and M.bx or M.ox, back == 0 and M.by or M.oy, back == 0 and M.bz or M.oz
      for i = 1, 8 do
        local h, h2 = hs(n, i), hs(i, n + 3)
        local a = t - n * B - i * 0.07
        local life = 2.6 + h * 1.4
        if a > 0 and a < life and x then
          local u = a / life
          local s = (0.42 + h * h * 0.95) * (0.8 + 0.5 * u) * Z
          K.sprite("bubble", x + sin(a * (4 + h2 * 3) + i) * (0.5 + 1.5 * u) + (h2 - 0.5) * 5 * sqrt(u), y + a * (11 + 9 * h), z + cos(a * (3.4 + h * 2) + i * 2) * (0.5 + 1.2 * u), s, u, 1, 1, 1, 1, n * 8 + i, 0, 0, 0, a)
        end
      end
    end
  end
  pcall(require("src.colosseum.plus.under.UnderFx1").bubbles, f, K, Z) -- under1: up every light shaft
  -- the vents
  local C = 110
  local cx, cz = floor(p.x / C), floor(p.z / C)
  local coll = f.coll
  for gz = cz - 1, cz + 1 do for gx = cx - 1, cx + 1 do -- (the 9 squares round him: 20 of them cost a phone 1.5 ms)
    local h = hs(gx, gz)
    if h < 0.42 then
      local key = gx * 4096 + gz
      M.vents = M.vents or {}
      if M.ventRoom ~= f.rec then M.ventRoom = f.rec; M.vents = {} end
      local y = M.vents[key]
      local x, z = (gx + 0.15 + 0.7 * hs(gz, gx + 9)) * C, (gz + 0.15 + 0.7 * hs(gx + 5, gz)) * C
      if y == nil then -- (asked once)
        local ok, fy = pcall(function() return coll and coll.floorAt and coll:floorAt(x, z, (p.y or 0) + 40, p.y or 0) end)
        y = ok and tonumber(fy) or false; M.vents[key] = y
      end
      if y and sin(t * 0.5 + h * 60) > -0.35 then
        for i = 1, 5 do
          local c = t * (0.24 + 0.06 * h) + i / 5
          local n = floor(c); local u = c - n
          local q = hs(n + i * 3, key)
          local r = 0.6 + 3.4 * u
          K.sprite("bubble", x + sin(u * 17 + q * 6) * r * 0.5 + (q - 0.5) * r, y + 1 + u * (62 + 20 * q), z + cos(u * 14 + q * 9) * r * 0.5, (0.4 + q * q * 0.8) * (0.7 + 0.6 * u) * Z, u, 1, 1, 1, 1, i + n * 6, 0, 0, 0, u)
        end
      end
    end
  end end
  -- silt in the light (a box round him that repeats: nothing slides with the camera)
  for i = 1, 14 do
    local W = 180
    local x0, z0 = hs(i, 1) * W + sin(t * 0.13 + i) * 9 + t * 1.6, hs(i, 2) * W + cos(t * 0.11 + i * 2) * 9
    local x, z = p.x + (x0 - p.x) % W - W / 2, p.z + (z0 - p.z) % W - W / 2
    local e = 1 - math.max(math.abs(x - p.x), math.abs(z - p.z)) / (W / 2)
    K.sprite("glow", x, (p.y or 0) + 4 + hs(i, 3) * 46 + sin(t * 0.4 + i) * 3, z, (0.3 + 0.35 * hs(i, 4)) * Z, 0.5, 0.75, 0.95, 1, 0.42 * math.min(1, e * 4), i)
  end
end

-- after the 3D (HmGround.draw3d, the field's canvas bound): the underwater pass over the canvas
function M.drawFx(f, canvas, vw, vh)
  if not M.isUnder(f) then return end
  do local ok, done = pcall(require("src.colosseum.plus.under.UnderFx1").drawWater, f, canvas, vw, vh); if ok and done then M.stats.frames = M.stats.frames + 1; return end end -- under1 (OFF: the pass below)
  M.stats.frames = M.stats.frames + 1
  local g = love.graphics
  if not low() and not M.noShader then
    if not M.shader then
      local ok, sh = pcall(g.newShader, SHADER)
      if ok then M.shader = sh else M.noShader = true end
    end
    if M.shader then
      M.copy = (M.copy and M.copy:getWidth() == vw and M.copy:getHeight() == vh) and M.copy or g.newCanvas(vw, vh, { dpiscale = 1 })
      g.push("all")
      g.setCanvas(M.copy)
      g.origin()
      g.setColor(1, 1, 1, 1)
      g.draw(canvas, 0, 0)
      g.setCanvas(canvas)
      M.shader:send("t", M.t or 0)
      M.shader:send("tint", M.TINT)
      g.setShader(M.shader)
      g.draw(M.copy, 0, 0)
      g.setShader()
      g.pop()
      M.stats.shader = M.stats.shader + 1
    end
  end
  g.push("all")
  g.setCanvas(canvas)
  g.origin()
  if M.noShader or low() then g.setColor(M.TINT[1], M.TINT[2], M.TINT[3], 0.38); g.rectangle("fill", 0, 0, vw, vh) end
  local K9 = package.loaded["src.colosseum.plus.fx.FieldFx"] -- cpfxp2: the bubbles are in the water now (bubbles3d)
  for _, b in ipairs(K9 and K9.on() and K9.NONE or M.bubbles) do -- cpfxp2 (was M.bubbles)
    g.setColor(0.85, 0.95, 1, 0.55)
    g.circle("line", b.x * vw, b.y * vh, b.r * vh / 480)
    g.setColor(1, 1, 1, 0.35)
    g.circle("fill", b.x * vw - b.r * 0.3, b.y * vh - b.r * 0.3, b.r * 0.35 * vh / 480)
  end
  g.pop()
end

-- the underwater light record (HmGround.light): dim, blue, a bright key from above
function M.light(room)
  if room and not require("src.colosseum.plus.under.UnderFx1").OFF then return require("src.colosseum.plus.under.UnderLook1").light(room) end -- under1
  local amb = { 0.22, 0.36, 0.48 }
  local inf = { { 0.1, 0.95, 0.2, 0.42, 0.62, 0.78 } }
  local l = { phase = "underwater", lights = { amb = amb, inf = inf }, sky = { 0.06, 0.2, 0.34 }, low = { 0.02, 0.08, 0.16 } }
  return l, { amb = { amb[1], amb[2], amb[3] }, inf = { { 0.1, 0.95, 0.2, 0.42, 0.62, 0.78 } }, pts = {}, spots = {},
    fog = { start = 120, stop = 520, 0.05, 0.18, 0.30 }, plusHm = true }
end

return M
