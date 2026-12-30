-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 7: the FIELD-MOVE ANIMATION (COLOSSEUM_PLUS.md 16.1 G4).
--
-- The party POKeMON that uses the move steps out beside Wes: its own disc
-- model BY REFERENCE (the summary's archive for its species, as Relic46
-- places a POKeMON in the field), facing the obstacle, playing its own
-- motion row (ATTACK = 2 for ROCK SMASH / STRENGTH, SPECIAL = 4 for FLASH,
-- BattleApp.MOTION) while it grows in, then shrinks away. On the hit an
-- ORIGINAL effect plays: rock chips + a dust ring (smash), a scrape of dust
-- (push), a white light pulse (flash). Nothing waits on this module: the
-- obstacle script waits a fixed time (M.DURATION) and the effect is drawn
-- while it runs. Without the model (an old cache, a test) only the effect
-- plays.

local M = {}
M.DURATION = 1.5     -- s the POKeMON is out
M.HIT_AT = 0.7       -- s: the effect starts
M.MOTION = { smash = 2, push = 2, flash = 4, climb = 2, fog = 4 }
M.cur = nil
M.stats = { started = 0, withModel = 0 }

local sin, cos = math.sin, math.cos

-- start: f = field, member = the party POKeMON (or nil), at = { x, y, z } the effect's spot, kind
function M.start(f, member, at, kind)
  M.stats.started = M.stats.started + 1
  local a = { f = f, t = 0, kind = kind or "smash", at = at, parts = {}, member = member }
  local p = f and f.player
  -- the POKeMON's model beside Wes (his right side), facing the spot
  if p and member and member.species then
    local ok, actor = pcall(function()
      local BA = require("src.colosseum.battle.BattleApp")
      local FA = require("src.colosseum.field.FieldActor")
      local S17 = require("src.colosseum.field.FieldSummary17")
      local d = BA.data(f)
      local archive = S17.archiveFor(d and d.pkx, member.species, member.pid or 0)
      local rec = archive and BA.findRec(f, archive)
      if not rec then return nil end
      local m = FA.model(f, rec)
      if not (m and m.mesh) then return nil end
      local fr = math.rad(p.facing or 0)
      local rx, rz = cos(fr), -sin(fr)
      local x, z = p.x - rx * 16, p.z - rz * 16
      local yaw = at and math.deg(math.atan2(at[1] - x, at[3] - z)) or p.facing
      local act = FA.new(m, nil, x, p.y, z, yaw)
      act.info = d and d.pkx and d.pkx.models and d.pkx.models[archive]
      local idx = BA.motionClip(act.info, M.MOTION[a.kind] or 2)
      local clip = idx and FA.clip(m, idx)
      if clip then act.clip, act.clipIx, act.frame = clip, idx, 0 end
      act.radius = 0
      act.hmAnim = true
      return act
    end)
    if ok and actor then
      a.actor = actor
      f.npcs[#f.npcs + 1] = actor
      M.stats.withModel = M.stats.withModel + 1
    end
  end
  M.cur = a
  return a
end

-- cpfxp1: the field effects' painter (fx/FieldFx: real chips, dust and light, drawn in the 3D pass); nil = the old flat shapes
local function kit()
  local ok, K = pcall(require, "src.colosseum.plus.fx.FieldFx")
  return ok and K.on() and K or nil
end
-- cpfxp1: the hit, for the painter: SMASH = a spray of stones of all sizes (most small, a few big), a low ring of dust and a
-- cloud where the rock stood; PUSH = dust squeezed out along the ground; FLASH = motes of light round its bloom
local function spawnKit(a, K, P, at)
  local x, y, z = at[1], at[2], at[3]
  if a.kind == "smash" then
    for i = 1, 34 do
      local ang, h = i * 2.399, (i * 0.618) % 1
      local big = i <= 7
      local sp = big and (16 + h * 26) or (34 + h * 52)
      local tone = 0.82 + ((i * 7) % 10) * 0.03
      -- cpfxp2: the first four are real lumps (6.2 u and up): the stones read small beside the dust
      P[#P + 1] = { x = x + cos(ang) * 4, y = y + 3 + (i % 6) * 2.4, z = z + sin(ang) * 4, vx = cos(ang) * sp, vy = (big and 34 or 48) + (i * 13 % 46), vz = sin(ang) * sp,
        s = i <= 4 and (6.2 + h * 2.4) or big and (3.6 + h * 2.2) or (1.1 + h * 1.5), c = (i % 4 == 0) and { 0.86 * tone, 0.74 * tone, 0.6 * tone } or { 0.68 * tone, 0.5 * tone, 0.38 * tone }, life = 1.0 + h * 0.25 }
    end
    for i = 1, 16 do
      local ang, h = i / 16 * 2 * math.pi + (i % 3) * 0.2, (i * 0.618) % 1
      P[#P + 1] = { x = x + cos(ang) * 5, y = y + 2.4, z = z + sin(ang) * 5, vx = cos(ang) * (34 + h * 22), vy = 5 + h * 5, vz = sin(ang) * (34 + h * 22), s = 3.4 + h * 1.8,
        c = { 0.84, 0.73, 0.58 }, life = 0.8 + h * 0.35, dust = true }
    end
    for i = 1, 9 do
      local ang, h = i * 2.399, (i * 0.618) % 1
      P[#P + 1] = { x = x + cos(ang) * 3, y = y + 5 + h * 9, z = z + sin(ang) * 3, vx = cos(ang) * 12, vy = 14 + h * 16, vz = sin(ang) * 12, s = 4.4 + h * 2, c = { 0.78, 0.66, 0.52 },
        life = 0.9 + h * 0.4, dust = true }
    end
    K.add("shock", x, y + 0.6, z, 19, 0.55, 0.86, 0.76, 0.6)
  elseif a.kind == "push" then
    for i = 1, 18 do
      local ang, h = i * 2.399, (i * 0.618) % 1
      P[#P + 1] = { x = x + cos(ang) * 8, y = y + 1.4, z = z + sin(ang) * 8, vx = cos(ang) * (14 + h * 16), vy = 4 + h * 6, vz = sin(ang) * (14 + h * 16), s = 2.2 + h * 1.9,
        c = { 0.82, 0.72, 0.58 }, life = 0.65 + h * 0.4, dust = true }
    end
    for i = 1, 10 do
      local ang, h = i * 1.9, (i * 0.618) % 1
      P[#P + 1] = { x = x + cos(ang) * 9, y = y + 1, z = z + sin(ang) * 9, vx = cos(ang) * 20, vy = 22 + h * 22, vz = sin(ang) * 20, s = 0.8 + h * 0.8, c = { 0.62, 0.5, 0.38 }, life = 0.6 + h * 0.2 }
    end
  elseif a.kind == "flash" then
    a.pulse = true
    for i = 1, 18 do
      local ang, h = i * 2.399, (i * 0.618) % 1
      K.add("mote", x + cos(ang) * (4 + h * 14), y + 3 + h * 12, z + sin(ang) * (4 + h * 14), 0.9 + h * 1.1, 0.8 + h * 0.4, 1, 0.94, 0.72, cos(ang) * 14, 12 + h * 22, sin(ang) * 14, 0, 1.2)
    end
  else return false end
  return true
end

local function spawnParts(a)
  local P = {}
  local at = a.at or { 0, 0, 0 }
  local K = kit() -- cpfxp1
  if K and spawnKit(a, K, P, at) then a.parts = P; return end -- cpfxp1
  if a.kind == "smash" then
    for i = 1, 26 do
      local ang = i * 2.399
      local sp = 30 + (i * 37 % 40)
      P[#P + 1] = { x = at[1], y = at[2] + 6 + (i % 4) * 2, z = at[3], vx = cos(ang) * sp, vy = 40 + (i * 13 % 50), vz = sin(ang) * sp,
        s = 2.4 + (i % 3), c = (i % 3 == 0) and { 0.91, 0.79, 0.63 } or { 0.70, 0.38, 0.24 }, life = 1.1 }
    end
    for i = 1, 14 do
      local ang = i / 14 * 2 * math.pi
      P[#P + 1] = { x = at[1], y = at[2] + 2, z = at[3], vx = cos(ang) * 38, vy = 6, vz = sin(ang) * 38, s = 4, c = { 0.85, 0.75, 0.6 }, life = 0.9, dust = true }
    end
  elseif a.kind == "smoke" then -- daynight2/3: a SMOKE BALL (the raid captain's escape): a dense grey-white burst that billows out and up, lingers ~1 s, fades
    for i = 1, 40 do
      local ang = i * 2.399
      local sp = 14 + (i * 7 % 22)
      local ring = i <= 14
      P[#P + 1] = { x = at[1] + cos(ang) * 3, y = at[2] + 3 + (i % 6) * 3, z = at[3] + sin(ang) * 3,
        vx = cos(ang) * sp * (ring and 1.6 or 0.8), vy = ring and 4 or (12 + (i * 5 % 18)), vz = sin(ang) * sp * (ring and 1.6 or 0.8),
        s = 6 + (i % 4) * 2, grow = 9, c = (i % 3 == 0) and { 0.95, 0.95, 0.96 } or ((i % 3 == 1) and { 0.86, 0.87, 0.89 } or { 0.77, 0.78, 0.81 }),
        life = 1.9 + (i % 5) * 0.12, dust = true, smoke = true, spin = i * 0.7 } -- csys2: (each puff turned its own way)
    end
  elseif a.kind == "push" then
    for i = 1, 10 do
      local ang = i * 0.7
      P[#P + 1] = { x = at[1] + cos(ang) * 8, y = at[2] + 1, z = at[3] + sin(ang) * 8, vx = cos(ang) * 14, vy = 8, vz = sin(ang) * 14, s = 6, c = { 0.82, 0.72, 0.58 }, life = 0.8, dust = true }
    end
  end
  a.parts = P
end

function M.update(dt)
  do local K = package.loaded["src.colosseum.plus.fx.FieldFx"]; if K and K.live() > 0 then K.tick(dt) end end -- cpfxp1: the painter's own motes, crowns, rings
  local a = M.cur
  if not a then return end
  a.t = a.t + dt
  if a.actor then
    local u = a.t / M.DURATION
    a.actor.hidden = u > 1 -- gone once its turn is over
    pcall(a.actor.update, a.actor, dt)
  end
  if not a.hit and a.t >= M.HIT_AT then a.hit = true; spawnParts(a) end
  for _, p in ipairs(a.parts) do
    p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
    if not p.dust then p.vy = p.vy - 160 * dt; if p.y < (a.at and a.at[2] or 0) then p.y = (a.at and a.at[2] or 0); p.vy = 0; p.vx, p.vz = p.vx * 0.6, p.vz * 0.6 end
    else p.vx, p.vz = p.vx * (1 - dt * 2), p.vz * (1 - dt * 2); if p.grow then p.s = p.s + p.grow * dt; p.vy = p.vy * (1 - dt * 1.2) end end -- daynight3: (smoke billows grow)
    p.life = p.life - dt
  end
  if a.t >= (a.untilT or (a.short and (M.HIT_AT + 0.7) or (M.DURATION + 0.4))) then M.stop() end -- daynight2: (untilT: a longer effect)
end

function M.stop()
  local a = M.cur
  if not a then return end
  if a.actor and a.f and a.f.npcs then
    for i = #a.f.npcs, 1, -1 do if a.f.npcs[i] == a.actor then table.remove(a.f.npcs, i) end end
  end
  M.cur = nil
end

function M.busy() return M.cur ~= nil end

-- project a world point with a row-major view-projection into a w x h target
local function proj(vp, x, y, z, w, h)
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 0.01 then return nil end
  return (cx / cw * 0.5 + 0.5) * w, (0.5 - cy / cw * 0.5) * h, cw
end
M.project = proj

-- csys2: the smoke billow's sprite - a 64 x 64 white puff, alpha a soft radial falloff with four overlapping lobes (a
-- cauliflower edge, not a disc), made once (original; no disc art)
function M.puff()
  if M._puff ~= nil then return M._puff or nil end
  local ok, img = pcall(function()
    local N = 64
    local d = love.image.newImageData(N, N)
    local lobes = { { 0, 0, 0.62 }, { -0.28, -0.1, 0.42 }, { 0.26, -0.16, 0.4 }, { 0.05, 0.28, 0.4 }, { -0.12, 0.22, 0.34 } }
    for y = 0, N - 1 do
      for x = 0, N - 1 do
        local u, v = (x + 0.5) / N * 2 - 1, (y + 0.5) / N * 2 - 1
        local a = 0
        for _, l in ipairs(lobes) do
          local q = math.sqrt((u - l[1]) ^ 2 + (v - l[2]) ^ 2) / l[3]
          if q < 1 then local k = (1 - q * q); a = a + k * k * 0.55 end
        end
        a = math.min(1, a)
        d:setPixel(x, y, 1, 1, 1, a)
      end
    end
    local im = love.graphics.newImage(d)
    im:setFilter("linear", "linear")
    return im
  end)
  M._puff = ok and img or false
  return M._puff or nil
end

-- the effect, in screen space of a target of w x h (ox, oy its top-left); scale k = px per unit at depth 1
local function drawParts(a, vp, w, h, ox, oy)
  local g = love.graphics
  local focal = vp[6] ~= 0 and math.abs(vp[6]) or 1
  for _, p in ipairs(a.parts) do
    if p.life > 0 then
      local sx, sy, cw = proj(vp, p.x, p.y, p.z, w, h)
      if sx then
        local r = p.s * focal / cw * h * 0.5
        if p.smoke then r = math.min(r, h * 0.09) end -- daynight2: a billow near the camera never fills the screen
        local al = math.min(1, p.life * 1.6) * (p.smoke and 0.72 or (p.dust and 0.28 or 1)) -- daynight2: (smoke denser)
        g.setColor(p.c[1], p.c[2], p.c[3], al)
        if p.smoke then -- daynight3: a soft billow, not a flat coin -- csys2: one radial-falloff puff (M.puff) - r3's three nested discs read as grey rings / buttons in the STAND frame
          local img = M.puff()
          if img then
            local iw = img:getWidth()
            g.setColor(p.c[1], p.c[2], p.c[3], math.min(1, al * 1.15))
            g.draw(img, ox + sx, oy + sy, (p.spin or 0) + p.life * 0.4, 2.3 * r / iw, 2.3 * r / iw, iw / 2, iw / 2)
          else
            g.setColor(p.c[1], p.c[2], p.c[3], al * 0.3); g.circle("fill", ox + sx, oy + sy, r)
            g.setColor(p.c[1], p.c[2], p.c[3], al * 0.35); g.circle("fill", ox + sx, oy + sy, r * 0.72)
            g.setColor(p.c[1], p.c[2], p.c[3], al * 0.4); g.circle("fill", ox + sx, oy + sy, r * 0.45)
          end
        elseif p.dust then g.circle("fill", ox + sx, oy + sy, r) else g.rectangle("fill", ox + sx - r / 2, oy + sy - r / 2, r, r) end
      end
    end
  end
  -- FLASH: a white pulse from the spot
  if a.kind == "flash" and a.t >= M.HIT_AT then
    local u = (a.t - M.HIT_AT) / (M.DURATION + 0.4 - M.HIT_AT)
    local sx, sy = proj(vp, a.at[1], a.at[2] + 10, a.at[3], w, h)
    if sx then
      for i = 4, 1, -1 do
        g.setColor(1, 1, 0.92, (1 - u) * 0.18 * i)
        g.circle("fill", ox + sx, oy + sy, (40 + u * 900) / i)
      end
    end
  end
  g.setColor(1, 1, 1, 1)
end

-- inside an original room's 3D canvas (HmGround.draw3d)
function M.draw3d(f, vp, view, vw, vh)
  local a = M.cur
  if not (a and a.f == f) then return end
  if kit() then return end -- cpfxp1: painted at this pass's end (fx/FieldFx.flush), behind what stands in front
  local g = love.graphics
  g.push("all")
  g.setDepthMode("always", false)
  g.origin()
  drawParts(a, vp, vw, vh, 0, 0)
  g.pop()
  a.drawn3d = true
end

-- over a disc room (PlusField:draw): the same effect through f.viewProj into L.view
function M.draw2d(f, L)
  local a = M.cur
  if not (a and a.f == f) or a.drawn3d or not (f.viewProj and L and L.view) then return end
  local v = L.view
  drawParts(a, f.viewProj, v.w, v.h, v.x, v.y)
end

return M
