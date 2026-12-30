-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WEATHER round 2: the battle's SKY while a weather stands (user 2026-12-22: "the battle background
-- tint/particles per weather"). The disc plays its weather animation (wzx_hare / amagoi / arare / sunaarashi, battle/
-- Weather1) at the start and at each end of turn; between them the stage looked clear. Over the battle's 3D image (BattleApp
-- draw3d wrapped, under the HP boxes and windows) a light, ORIGINAL layer for the weather now on the field:
--   SUN  - a warm glare from the top of the view (an additive gradient) and a faint warm tint;
--   RAIN - a blue-grey dim and slanted rain streaks;   HAIL - a pale tint and falling pellets;
--   SAND - a dusty tint and sand blowing across (round 1's sandstorm battles).
-- COLOSSEUM+ battles only (the session's field), so vanilla battles keep the disc's look. One sprite batch (one draw call)
-- for the particles; LOW / phones a third of them.

local M = {}
M.OFF = false
M.NONE = {} -- cpfxp3
M.COUNT = { rain = 150, hail = 70, sand = 60 }
M.stats = { draws = 0, kinds = {} }

local streakImg, dotImg, glowImg
local function makeImages()
  local id = love.image.newImageData(4, 32)
  for y = 0, 31 do for x = 0, 3 do
    local a = (1 - math.abs(x - 1.5) / 2) * math.sin(math.pi * (y + 0.5) / 32)
    id:setPixel(x, y, 1, 1, 1, math.max(0, a))
  end end
  streakImg = love.graphics.newImage(id); streakImg:setFilter("linear", "linear")
  local d = love.image.newImageData(16, 16)
  for y = 0, 15 do for x = 0, 15 do
    local r = math.sqrt((x - 7.5) ^ 2 + (y - 7.5) ^ 2) / 7.5
    d:setPixel(x, y, 1, 1, 1, math.max(0, math.min(1, (1 - r) * 3)))
  end end
  dotImg = love.graphics.newImage(d); dotImg:setFilter("linear", "linear")
  local gl = love.image.newImageData(1, 64)
  for y = 0, 63 do local u = y / 63; gl:setPixel(0, y, 1, 1, 1, (1 - u) ^ 2) end
  glowImg = love.graphics.newImage(gl); glowImg:setFilter("linear", "linear")
end

local function plusBattle(app)
  local W2 = package.loaded["src.colosseum.plus.weather.Weather2"]
  local s = W2 and W2.session
  if not (s and s.field and app and app.f) then return false end
  local ok, f = pcall(function() return s.field:field() end)
  return ok and f == app.f
end

local function kindOf(app)
  local W1 = package.loaded["src.colosseum.battle.Weather1"]
  if not (W1 and app and app.b) then return 0 end
  local ok, k = pcall(W1.kind, app.b, false)
  return ok and k or 0
end
M.kindOf = kindOf

local NAME = { [1] = "sun", [2] = "rain", [3] = "sand", [4] = "hail" }

-- cpfxp3: the second look: three depths (the far ones small, slow and faint, a few near ones quick and large), sand as torn sheets with grains
-- drawn out in them, hail as lit stones (fx/FieldFx' own pictures). One batch, one draw, as before; the counts are the same.
local quads -- cpfxp3
local function atlas() -- cpfxp3
  local K = package.loaded["src.colosseum.plus.fx.FieldFx"]
  if M.PLAIN or not (K and K.on()) then return nil end
  local img = K.kit().img
  if not quads then
    local iw, ih = img:getDimensions()
    local cw, ch = iw / 8, ih / 3
    local function q(c) return love.graphics.newQuad((c % 8) * cw, math.floor(c / 8) * ch, cw, ch, iw, ih) end
    quads = { w = cw, pellet = q(K.CELL.pellet), gust = q(K.CELL.gust), streak = q(K.CELL.streak), puff = q(K.CELL.puff2) }
  end
  return img
end
local min = math.min -- cpfxp3
local function second(S, img, name, v, w, h, sc, dt, a) -- cpfxp3
  local sb, parts = S.sb, S.parts
  local c, H = quads.w, quads.w / 2
  local rain = name == "rain"
  for i, p in ipairs(parts) do
    local d = p.d
    if not d then d = i % 9 == 0 and 1.7 or (i % 3 == 0 and 1 or 0.62); p.d = d end
    local al = d > 1.5 and 0.7 or (d > 0.9 and 1 or 0.6)
    if rain then
      p.y = p.y + 1050 * sc * p.v * d * dt; p.x = p.x - 250 * sc * p.v * d * dt
      if p.y > h then p.y = p.y - h - 60 * sc; p.x = math.random() * (w + 260 * sc) end
      if p.x < -20 then p.x = p.x + w + 40 end
      sb:setColor(0.8, 0.87, 0.97, 0.55 * al * a)
      sb:add(v.x + p.x, v.y + p.y, 0.234, (0.45 + 0.35 * d) * sc, (0.75 + 0.9 * d) * p.s * sc, 2, 16)
    elseif name == "hail" then
      p.y = p.y + 620 * sc * p.v * d * dt; p.x = p.x - 90 * sc * d * dt
      if p.y > h then p.y = p.y - h - 20 * sc; p.x = math.random() * (w + 60 * sc) end
      local z = 6.2 * p.s * d * sc / c
      sb:setColor(0.95, 0.98, 1, 0.92 * al * a)
      sb:add(quads.pellet, v.x + p.x, v.y + p.y, 0.15 + p.s * 5, z, z * 1.12, H, H)
    else
      p.x = p.x + 620 * sc * p.v * d * dt; p.y = p.y + (24 * math.sin(S.t * 2 + p.s * 9) + 10) * sc * dt
      local wide = i <= 9 and 420 or 60
      if p.x > w + wide * sc then p.x = -wide * sc; p.y = math.random() * h end
      if i <= 9 then -- a torn sheet of dust
        local k = 0.8 + 0.5 * math.sin(S.t * 0.9 + i * 2.1)
        sb:setColor(0.88, 0.72, 0.47, 0.5 * k * a)
        sb:add(quads.gust, v.x + p.x, v.y + p.y, 0.03, (300 + 260 * p.s) * sc / c, (52 + 40 * p.s) * sc / c, H, H)
      else -- grains drawn out along the wind
        sb:setColor(0.96, 0.84, 0.6, min(1, 1.25 * al) * a)
        sb:add(quads.streak, v.x + p.x, v.y + p.y, 1.5708 + 0.04, (3 + 3 * d) * sc / c, (34 + 46 * p.s) * d * sc / c, H, H)
      end
    end
  end
end
function M.draw(app, L)
  if M.OFF then return end
  local k = kindOf(app)
  if k == 0 or not plusBattle(app) then app._sky2 = nil; return end
  local name = NAME[k]
  if not streakImg then makeImages() end
  local g = love.graphics
  local v = L.view
  local S = app._sky2
  if not S or S.kind ~= name then
    S = { kind = name, parts = {}, a = 0, t = 0 }
    app._sky2 = S
  end
  local dt = math.min(love.timer.getDelta(), 1 / 20)
  S.t = S.t + dt
  S.a = math.min(1, S.a + dt * 1.5) -- fades in
  local low = false
  pcall(function() local W = package.loaded["src.colosseum.plus.weather.Weather"]; low = W and W.quality and W.quality() == "low" end)
  local n = M.COUNT[name] or 0
  if low then n = math.floor(n / 3) end
  local w, h = v.w, v.h
  local parts = S.parts
  while #parts < n do
    parts[#parts + 1] = { x = math.random() * w, y = math.random() * h, s = 0.6 + math.random() * 0.8, v = 0.8 + math.random() * 0.5 }
  end
  g.push("all")
  g.origin()
  g.setShader()
  g.setScissor(v.x, v.y, v.w, v.h)
  local a = S.a
  if name == "sun" then
    g.setBlendMode("add")
    g.setColor(1, 0.78, 0.42, 0.3 * a)
    g.draw(glowImg, v.x, v.y, 0, w, h * 0.7 / 64)
    g.setBlendMode("alpha")
    g.setColor(1, 0.86, 0.6, 0.06 * a)
    g.rectangle("fill", v.x, v.y, w, h)
  elseif name == "rain" then
    g.setColor(0.12, 0.16, 0.24, 0.2 * a)
    g.rectangle("fill", v.x, v.y, w, h)
  elseif name == "hail" then
    g.setColor(0.86, 0.9, 0.96, 0.12 * a)
    g.rectangle("fill", v.x, v.y, w, h)
  elseif name == "sand" then
    g.setColor(0.72, 0.56, 0.34, 0.16 * a)
    g.rectangle("fill", v.x, v.y, w, h)
  end
  if n > 0 then
    local img = atlas() -- cpfxp3
    if S.sb and S.new ~= (img ~= nil) then S.sb = nil end -- cpfxp3
    S.new = img ~= nil -- cpfxp3
    S.sb = S.sb or g.newSpriteBatch(name == "rain" and streakImg or img or dotImg, 200, "stream") -- cpfxp3 (img)
    S.sb:clear()
    local sc = h / 480
    if img then second(S, img, name, v, w, h, sc, dt, a) end -- cpfxp3
    for _, p in ipairs(img and M.NONE or parts) do -- cpfxp3 (was parts)
      if name == "rain" then
        p.y = p.y + 900 * sc * p.v * dt; p.x = p.x - 220 * sc * p.v * dt
        if p.y > h then p.y = p.y - h - 40 * sc; p.x = math.random() * (w + 200 * sc) end
        if p.x < -20 then p.x = p.x + w + 40 end
        S.sb:add(v.x + p.x, v.y + p.y, 0.24, 1.0 * sc, 0.9 * p.s * sc, 2, 16)
      elseif name == "hail" then
        p.y = p.y + 520 * sc * p.v * dt; p.x = p.x - 60 * sc * dt
        if p.y > h then p.y = p.y - h - 20 * sc; p.x = math.random() * w end
        S.sb:add(v.x + p.x, v.y + p.y, 0, 0.32 * p.s * sc, 0.32 * p.s * sc, 8, 8)
      else
        p.x = p.x + 520 * sc * p.v * dt; p.y = p.y + 30 * sc * dt * math.sin(S.t * 2 + p.s * 9)
        if p.x > w then p.x = p.x - w - 30 * sc; p.y = math.random() * h end
        S.sb:add(v.x + p.x, v.y + p.y, 0, 1.6 * p.s * sc, 0.14 * sc, 8, 8)
      end
    end
    g.setBlendMode("alpha")
    if img then g.setColor(1, 1, 1, 1) -- cpfxp3
    elseif name == "rain" then g.setColor(0.8, 0.86, 0.96, 0.4 * a)
    elseif name == "hail" then g.setColor(0.97, 0.98, 1, 0.85 * a)
    else g.setColor(0.86, 0.72, 0.5, 0.45 * a) end
    g.draw(S.sb)
  end
  g.pop()
  M.stats.draws = M.stats.draws + 1
  M.stats.kinds[name] = (M.stats.kinds[name] or 0) + 1
end

function M.install(BA)
  if M._installed then return end
  BA = BA or require("src.colosseum.battle.BattleApp")
  M._installed = true
  local o = BA.draw3d
  BA.draw3d = function(self, L, ...)
    local r = o(self, L, ...)
    local ok, err = pcall(M.draw, self, L)
    if not ok then M.lastError = tostring(err) end
    return r
  end
end

return M
