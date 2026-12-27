-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially without the author's written permission.
-- Original code. -- cpworld5
--
-- THE MONTAGE'S AMBIENT LOOPS (CPLUS-WORLD-5, 2026-12-26; USER: "Add a waterfall to the celebi cutscene"). The grove waterfall's
-- roar: an ORIGINAL synthesized loop (no disc data, nothing recorded) - layered noise: a deep rumble (heavily low-passed brown
-- noise), the body (pink-ish noise), a hiss of spray (high-passed white noise with slow gusts); 4 s, the ends cross-faded so
-- it loops without a click. Mixed UNDER the music: volume by the camera's distance to the fall's foot, capped at M.MAX.
--   M.fall(footPos, eyePos)  each frame the falls are drawn (CpcGfx4.fallExtras) - starts / steers the loop
--   M.tick(dt)               from the montage player's update: fades the loop out once the falls are no longer drawn
--   M.stop()                 hand-over / skip
local M = {}
M.OFF = false
M.MAX = 0.32       -- (the music plays at the song's own level; the roar sits well under it)
M.NEAR = 70        -- full volume inside this distance; 1/d falloff beyond
M.stats = { started = 0, vol = 0, err = nil, ms = 0 }
local src, want, cur, seen = nil, 0, 0, -1

function M.build(rate, secs)
  rate, secs = rate or 22050, secs or 4
  local n = math.floor(rate * secs)
  local sd = love.sound.newSoundData(n, rate, 16, 1)
  local seed = 1234567
  local function white() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 1073741824 - 1 end
  local brown, lp1, lp2, hp, prevW = 0, 0, 0, 0, 0
  local p0, p1, p2 = 0, 0, 0
  local buf = {}
  for i = 0, n - 1 do
    local w = white()
    brown = (brown + w * 0.02) * 0.995
    lp1 = lp1 + (brown - lp1) * 0.05
    p0 = 0.997 * p0 + w * 0.029; p1 = 0.985 * p1 + w * 0.032; p2 = 0.95 * p2 + w * 0.048 -- (a cheap pink filter)
    local pink = p0 + p1 + p2 + w * 0.05
    lp2 = lp2 + (pink - lp2) * 0.35
    hp = 0.82 * (hp + w - prevW); prevW = w
    local t = i / rate
    local gust = 0.75 + 0.25 * math.sin(t * 2 * math.pi * 0.5) * math.sin(t * 2 * math.pi * 0.25 + 1) -- (periods divide the 4 s loop)
    buf[i] = lp1 * 5.0 + lp2 * 0.9 + hp * 0.09 * gust
  end
  -- cross-fade the last 0.5 s into the start: a seamless loop
  local xf = math.floor(rate * 0.5)
  local peak = 1e-6
  for i = 0, n - 1 do
    local v = buf[i]
    if i < xf then local k = i / xf; v = v * k + buf[n - xf + i] * (1 - k) end
    buf[i] = v
    if math.abs(v) > peak then peak = math.abs(v) end
  end
  local outN = n - xf
  local sd2 = love.sound.newSoundData(outN, rate, 16, 1)
  for i = 0, outN - 1 do sd2:setSample(i, buf[i] / peak * 0.8) end
  sd:release()
  return sd2
end

local function ensure()
  if src ~= nil then return src or nil end
  src = false
  if M.OFF or not (love and love.audio and love.sound) then return nil end
  local t0 = love.timer and love.timer.getTime() or 0
  local ok, e = pcall(function()
    local s = love.audio.newSource(M.build(), "static")
    s:setLooping(true); s:setVolume(0)
    src = s
  end)
  if not ok then M.stats.err = tostring(e); src = false end
  M.stats.ms = ((love.timer and love.timer.getTime() or 0) - t0) * 1000
  return src or nil
end
M.ensure = ensure

function M.fall(foot, eye)
  if M.OFF then return end
  local s = ensure()
  if not s then return end
  local dx, dy, dz = foot[1] - eye[1], foot[2] - eye[2], foot[3] - eye[3]
  local d = math.sqrt(dx * dx + dy * dy + dz * dz)
  want = M.MAX * math.min(1, M.NEAR / math.max(1, d))
  seen = love.timer and love.timer.getTime() or 0
  if not s:isPlaying() then s:setVolume(0); cur = 0; s:play(); M.stats.started = M.stats.started + 1 end
end

function M.tick(dt)
  if not src then return end
  local now = love.timer and love.timer.getTime() or 0
  if now - seen > 0.2 then want = 0 end -- (the falls left the picture)
  cur = cur + (want - cur) * math.min(1, (dt or 0.016) * 6)
  if cur < 0.002 and want == 0 then if src:isPlaying() then src:stop() end; cur = 0 else src:setVolume(cur) end
  M.stats.vol = cur
end

function M.stop()
  want, cur = 0, 0
  if src then pcall(src.stop, src) end
end

return M
