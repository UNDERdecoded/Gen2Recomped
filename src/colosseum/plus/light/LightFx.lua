-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 1: THE LIGHT LOOK (original effects; no disc art).
--   * the battle AURA of a LIGHT / RADIANT battler: the opposite pole of the Shadow aura (the disc's dark
--     violet smoke) - a warm gold glow behind the POKeMON, soft motes rising through it; RADIANT adds a bright
--     ring of light on the floor under it and a stronger, faster pulse (7.5: "soft light on nearby surfaces");
--   * the LIGHT BURST flare: an expanding ring and a white-gold flash on the battler, the aura doubled while
--     the Burst lasts;
--   * the field TIER-UP moment: a gold bloom from the screen's centre, rays and rising motes (LightField
--     plays it, the + script's lines follow).
-- Everything is drawn in screen space over the 3D picture (additive), from one generated radial image.

local M = {}
M.GOLD = { 1.0, 0.82, 0.38 }
M.WHITE_GOLD = { 1.0, 0.95, 0.78 }
M.stats = { auras = 0, flares = 0, blooms = 0, attached = 0 }
M.FLARE_TIME = 1.1

-- LIGHT r2: IRIDESCENT's opal colours: a soft hue wheel (pastel, toward white - mother-of-pearl, not a hard rainbow)
function M.opal(h, sat)
  h = h % 1
  sat = sat or 0.55
  local i = math.floor(h * 6)
  local f = h * 6 - i
  local q, t = 1 - f, f
  local r, g, b
  if i == 0 then r, g, b = 1, t, 0 elseif i == 1 then r, g, b = q, 1, 0 elseif i == 2 then r, g, b = 0, 1, t
  elseif i == 3 then r, g, b = 0, q, 1 elseif i == 4 then r, g, b = t, 0, 1 else r, g, b = 1, 0, q end
  return 1 - sat + sat * r, 1 - sat + sat * g, 1 - sat + sat * b
end

local img
function M.image()
  if img then return img end
  local n = 64
  local d = love.image.newImageData(n, n)
  for y = 0, n - 1 do
    for x = 0, n - 1 do
      local dx, dy = (x + 0.5) / n * 2 - 1, (y + 0.5) / n * 2 - 1
      local r = math.sqrt(dx * dx + dy * dy)
      local a = math.max(0, 1 - r)
      a = a * a * (3 - 2 * a)
      d:setPixel(x, y, 1, 1, 1, a)
    end
  end
  img = love.graphics.newImage(d)
  img:setFilter("linear", "linear")
  return img
end

-- a world point -> screen pixels (the battle's vp, L.view), nil behind the camera
local function proj(vp, L, x, y, z)
  local m = vp
  local cx = m[1] * x + m[2] * y + m[3] * z + m[4]
  local cy = m[5] * x + m[6] * y + m[7] * z + m[8]
  local cw = m[13] * x + m[14] * y + m[15] * z + m[16]
  if cw <= 0 then return nil end
  return L.view.x + (cx / cw * 0.5 + 0.5) * L.view.w, L.view.y + (0.5 - cy / cw * 0.5) * L.view.h
end
M.proj = proj

-- one battler's aura (pure drawing; t = time, tier, burst = 0..1 flare age or nil, on = Burst active)
function M.drawAura(sx, sy, top, foot, tier, t, flare, burstOn, seed)
  local g = love.graphics
  local im = M.image()
  local h = math.max(12, foot - top)
  local cx, cy = sx, (top + foot) / 2
  if tier >= 3 then return M.drawOpalAura(sx, sy, top, foot, tier, t, flare, burstOn, seed) end
  local G = M.GOLD
  local strong = tier >= 2 and 1 or 0
  local pulse = 0.5 + 0.5 * math.sin(t * (tier >= 2 and 3.2 or 2.2) + (seed or 0))
  local amp = (tier >= 2 and 0.50 or 0.36) + 0.12 * pulse + (burstOn and 0.16 or 0)
  g.push("all")
  g.setBlendMode("add", "alphamultiply")
  -- the body glow
  local w = h * (1.25 + 0.08 * pulse)
  g.setColor(G[1], G[2], G[3], amp)
  g.draw(im, cx, cy, 0, w / 64 * 1.1, h * 1.35 / 64, 32, 32)
  g.setColor(M.WHITE_GOLD[1], M.WHITE_GOLD[2], M.WHITE_GOLD[3], amp * 0.55)
  g.draw(im, cx, cy + h * 0.05, 0, w * 0.55 / 64, h * 0.8 / 64, 32, 32)
  -- RADIANT: the floor ring (light on the ground under it)
  if strong > 0 or burstOn then
    g.setColor(G[1], G[2], G[3], 0.35 + 0.2 * pulse)
    g.draw(im, cx, foot, 0, h * 1.9 / 64, h * 0.42 / 64, 32, 32)
  end
  -- motes rising through the glow
  local nMotes = tier >= 2 and 14 or 8
  if burstOn then nMotes = nMotes + 8 end
  for i = 1, nMotes do
    local ph = (t * (0.35 + 0.05 * (i % 4)) + i * 0.137 + (seed or 0) * 0.01) % 1
    local ang = i * 2.39996
    local rx = math.sin(ang + t * 0.7) * w * 0.38
    local my = foot - ph * h * 1.25
    local a = math.sin(ph * math.pi) * (tier >= 2 and 0.9 or 0.65)
    local s = (2.4 + (i % 3)) * h / 120
    g.setColor(M.WHITE_GOLD[1], M.WHITE_GOLD[2], M.WHITE_GOLD[3], a)
    g.draw(im, cx + rx, my, 0, s * 6 / 64, s * 6 / 64, 32, 32)
  end
  -- the Burst's flare: a ring going out and a flash
  if flare and flare < 1 then
    local k = flare
    g.setColor(1, 1, 1, (1 - k) * 0.6)
    g.draw(im, cx, cy, 0, h * (0.6 + 2.6 * k) / 64, h * (0.6 + 2.6 * k) / 64, 32, 32)
    g.setLineWidth(math.max(2, h * 0.04))
    g.setColor(G[1], G[2], G[3], (1 - k))
    g.circle("line", cx, cy, h * (0.3 + 1.6 * k), 48)
  end
  g.pop()
end

-- LIGHT r2: the IRIDESCENT aura - an opalescent shell whose colours slide around the POKeMON, a floor ring of
-- shifting hues (a hue ring of soft lobes turning under it), white-pearl motes, and a slow sheen band rising through it
function M.drawOpalAura(sx, sy, top, foot, tier, t, flare, burstOn, seed)
  local g = love.graphics
  local im = M.image()
  local h = math.max(12, foot - top)
  local cx, cy = sx, (top + foot) / 2
  local pulse = 0.5 + 0.5 * math.sin(t * 2.6 + (seed or 0))
  local amp = 0.46 + 0.12 * pulse + (burstOn and 0.2 or 0)
  local w = h * (1.3 + 0.08 * pulse)
  g.push("all")
  g.setBlendMode("add", "alphamultiply")
  -- the shell: 6 lobes of hue around the body, turning
  for i = 0, 5 do
    local a = i / 6 * math.pi * 2 + t * 0.9
    local r, gg, b = M.opal(i / 6 + t * 0.12, 0.75)
    g.setColor(r, gg, b, amp * 0.55)
    g.draw(im, cx + math.cos(a) * w * 0.16, cy + math.sin(a) * h * 0.12, 0, w * 0.9 / 64, h * 1.2 / 64, 32, 32)
  end
  -- the pearl core
  g.setColor(1, 0.98, 0.96, amp * 0.6)
  g.draw(im, cx, cy + h * 0.05, 0, w * 0.5 / 64, h * 0.8 / 64, 32, 32)
  -- the floor ring: hue lobes on an ellipse, turning (always on for IRIDESCENT)
  local ringA = 0.42 + 0.2 * pulse
  for i = 0, 11 do
    local a = i / 12 * math.pi * 2 + t * 0.7
    local r, gg, b = M.opal(i / 12 - t * 0.1, 0.8)
    g.setColor(r, gg, b, ringA)
    g.draw(im, cx + math.cos(a) * h * 0.78, foot + math.sin(a) * h * 0.17, 0, h * 0.55 / 64, h * 0.2 / 64, 32, 32)
  end
  g.setColor(1, 1, 1, 0.25 + 0.15 * pulse)
  g.draw(im, cx, foot, 0, h * 1.6 / 64, h * 0.35 / 64, 32, 32)
  -- the sheen band: a bright horizontal band rising through the shell
  local ph = (t * 0.45 + (seed or 0) * 0.07) % 1
  local by = foot - ph * h * 1.2
  local r0, g0, b0 = M.opal(t * 0.2, 0.5)
  g.setColor(r0, g0, b0, math.sin(ph * math.pi) * 0.5)
  g.draw(im, cx, by, 0, w * 1.0 / 64, h * 0.12 / 64, 32, 32)
  -- motes in shifting colours
  local nMotes = burstOn and 26 or 18
  for i = 1, nMotes do
    local mp = (t * (0.32 + 0.05 * (i % 4)) + i * 0.137 + (seed or 0) * 0.01) % 1
    local ang = i * 2.39996
    local rx = math.sin(ang + t * 0.7) * w * 0.42
    local my = foot - mp * h * 1.3
    local r, gg, b = M.opal(i * 0.17 + t * 0.15, 0.6)
    local s = (2.4 + (i % 3)) * h / 120
    g.setColor(r, gg, b, math.sin(mp * math.pi) * 0.95)
    g.draw(im, cx + rx, my, 0, s * 6 / 64, s * 6 / 64, 32, 32)
  end
  if flare and flare < 1 then
    local k = flare
    g.setColor(1, 1, 1, (1 - k) * 0.7)
    g.draw(im, cx, cy, 0, h * (0.6 + 3 * k) / 64, h * (0.6 + 3 * k) / 64, 32, 32)
    g.setLineWidth(math.max(2, h * 0.04))
    for j = 0, 2 do
      local r, gg, b = M.opal(j / 3 + t * 0.3, 0.85)
      g.setColor(r, gg, b, (1 - k))
      g.circle("line", cx, cy, h * (0.3 + (1.4 + 0.3 * j) * k), 48)
    end
  end
  g.pop()
end

-- the battle: the aura over the 3D picture (before the HUD) and the Burst's flare
function M.attach(app)
  if app._lightFx then return end
  app._lightFx = true
  M.stats.attached = M.stats.attached + 1
  local oDraw3d = app.draw3d
  app.draw3d = function(self, L, ...)
    local r = oDraw3d(self, L, ...)
    if self.vp and self.b and not M.OFF then pcall(M.drawBattle, self, L) end
    return r
  end
  local oNext = app.next
  app.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if e and e.t == "lightburst" then
      if e.off then e.done = true
      else
        self.lightFlares = self.lightFlares or {}
        self.lightFlares[e.mon] = self.t
        M.stats.flares = M.stats.flares + 1
      end
    end
    return r
  end
  local oDone = app.eventDone
  app.eventDone = function(self, e, dt)
    if e and e.t == "lightburst" and not e.off then return (self.t - (e.t0 or self.t)) >= 0.9 end
    return oDone(self, e, dt)
  end
end

function M.drawBattle(self, L)
  local t = self.t or love.timer.getTime()
  for k = 1, 2 do
    for i, m in ipairs(self.b.sides[k].active or {}) do
      local a = self.actors and self.actors[m]
      if a and not a.hidden and (m.lightTier or 0) >= 1 and (m.hp or 0) > 0 then
        local alpha = (a.fade or 1) * (1 - (a.fading or 0))
        if alpha > 0.05 then
          local h = a.height or 17
          local x1, y1 = proj(self.vp, L, a.x, (a.y or 0) + h, a.z)
          local x0, y0 = proj(self.vp, L, a.x, (a.y or 0), a.z)
          if x1 and x0 then
            local fl = self.lightFlares and self.lightFlares[m]
            local age = fl and (t - fl) / M.FLARE_TIME or nil
            if age and age >= 1 then age = nil end
            M.drawAura(x0, y0, y1, y0, m.lightTier, t, age, (m.lightBurst or 0) > 0, k * 7 + i)
            M.stats.auras = M.stats.auras + 1
          end
        end
      end
    end
  end
end

-- the field's tier-up bloom (k = 0..1 over its length; tier 1 / 2)
function M.drawBloom(w, h, k, tier)
  if (tier or 0) >= 3 then return M.drawOpalBloom(w, h, k) end
  local g = love.graphics
  local im = M.image()
  local G = tier >= 2 and M.WHITE_GOLD or M.GOLD
  local inA = math.min(1, k / 0.25)
  local outA = k > 0.7 and (1 - (k - 0.7) / 0.3) or 1
  local a = inA * outA
  g.push("all")
  g.origin()
  g.setBlendMode("add", "alphamultiply")
  local cx, cy = w / 2, h * 0.45
  local R = math.max(w, h) * (0.35 + 0.5 * k)
  g.setColor(G[1], G[2], G[3], 0.55 * a)
  g.draw(im, cx, cy, 0, R * 2 / 64, R * 2 / 64, 32, 32)
  -- rays
  local rays = tier >= 2 and 16 or 10
  for i = 1, rays do
    local ang = i / rays * math.pi * 2 + k * 0.6
    local len = R * (0.9 + 0.2 * math.sin(i * 1.7))
    g.setColor(G[1], G[2], G[3], 0.22 * a)
    g.draw(im, cx + math.cos(ang) * len * 0.5, cy + math.sin(ang) * len * 0.5, ang, len / 64, R * 0.08 / 64, 32, 32)
  end
  -- motes
  for i = 1, 40 do
    local ph = (k * 1.4 + i * 0.173) % 1
    local x = (i * 97.3) % w
    local y = h - ph * h * 1.1
    local s = 4 + (i % 4) * 3
    g.setColor(1, 0.95, 0.8, math.sin(ph * math.pi) * 0.8 * a)
    g.draw(im, x, y, 0, s / 64 * 2, s / 64 * 2, 32, 32)
  end
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 0.25 * a * (1 - k))
  g.rectangle("fill", 0, 0, w, h)
  g.pop()
  M.stats.blooms = M.stats.blooms + 1
end


-- LIGHT r2: the IRIDESCENT tier-up (longer and stronger than RADIANT's): the screen whitens to pearl, a turning wheel
-- of hue rays, three expanding colour rings, motes of every colour, then a pearl flash
function M.drawOpalBloom(w, h, k)
  local g = love.graphics
  local im = M.image()
  local inA = math.min(1, k / 0.2)
  local outA = k > 0.75 and (1 - (k - 0.75) / 0.25) or 1
  local a = inA * outA
  g.push("all")
  g.origin()
  g.setBlendMode("add", "alphamultiply")
  local cx, cy = w / 2, h * 0.45
  local R = math.max(w, h) * (0.4 + 0.6 * k)
  g.setColor(1, 0.97, 0.95, 0.5 * a)
  g.draw(im, cx, cy, 0, R * 2 / 64, R * 2 / 64, 32, 32)
  local rays = 24
  for i = 1, rays do
    local ang = i / rays * math.pi * 2 + k * 1.4
    local len = R * (1.0 + 0.25 * math.sin(i * 1.7 + k * 6))
    local r, gg, b = M.opal(i / rays + k * 0.5, 0.85)
    g.setColor(r, gg, b, 0.3 * a)
    g.draw(im, cx + math.cos(ang) * len * 0.5, cy + math.sin(ang) * len * 0.5, ang, len / 64, R * 0.07 / 64, 32, 32)
  end
  g.setLineWidth(6)
  for j = 0, 2 do
    local kk = (k * 1.5 - j * 0.25)
    if kk > 0 and kk < 1 then
      local r, gg, b = M.opal(j / 3 + k, 0.85)
      g.setColor(r, gg, b, (1 - kk) * 0.8 * a)
      g.circle("line", cx, cy, R * 0.15 + kk * R * 0.9, 96)
    end
  end
  for i = 1, 60 do
    local ph = (k * 1.6 + i * 0.173) % 1
    local x = (i * 97.3) % w
    local y = h - ph * h * 1.1
    local s = 4 + (i % 4) * 3
    local r, gg, b = M.opal(i * 0.11 + k, 0.7)
    g.setColor(r, gg, b, math.sin(ph * math.pi) * 0.9 * a)
    g.draw(im, x, y, 0, s / 64 * 2, s / 64 * 2, 32, 32)
  end
  g.setBlendMode("alpha")
  local fl = k > 0.55 and k < 0.75 and (1 - math.abs(k - 0.65) / 0.1) or 0
  g.setColor(1, 0.98, 0.97, (0.2 * (1 - k) + 0.5 * fl) * a)
  g.rectangle("fill", 0, 0, w, h)
  g.pop()
  M.stats.blooms = M.stats.blooms + 1
end

return M
