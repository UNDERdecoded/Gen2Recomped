-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S MOVIES (Nintendo THP), played natively (front round 1).
--
-- A .thp (movie/*.thp on the disc, copied into the player's cache in 4 MiB
-- parts by front/Front1Import) is: a header (+0x10 f32 frames a second,
-- +0x14 the frame count, +0x18 the first frame's size, +0x28 the first
-- frame's offset), the components (+0x30 count, 16 type bytes: 0 video,
-- 1 audio; then per component: video w, h; audio channels, rate, samples),
-- then frames: u32 the NEXT frame's size, u32 the previous one's, one u32
-- size per component, the video part (a JPEG whose scan is NOT byte-stuffed:
-- every 0xFF in the entropy data is literal - stuffed here so LÖVE's JPEG
-- decoder reads it), the audio part (u32 bytes per channel, u32 samples,
-- 16 s16 coefficients per channel, two s16 history samples per channel, then
-- each channel's DSP-ADPCM frames: 8 bytes = a header byte (predictor << 4 |
-- scale) + 14 nibbles).
-- Audio goes to a QueueableSource; the video follows the audio clock (or the
-- frame rate when there is no audio).

local M = {}
M.__index = M
M.stats = { opened = 0, frames = 0, decodeMs = 0, failed = 0 }

local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); return ((a * 256 + b) * 256 + c) * 256 + d end
local function s16(s, o) local a, b = s:byte(o + 1, o + 2); local v = a * 256 + b; if v >= 0x8000 then v = v - 0x10000 end; return v end
local function f32(s, o)
  local v = u32(s, o)
  local sign = v >= 0x80000000 and -1 or 1
  local e = math.floor(v / 0x800000) % 256
  if e == 0 then return 0 end
  return sign * (1 + (v % 0x800000) / 0x800000) * 2 ^ (e - 127)
end

-- pure: stuff a THP frame's JPEG (0xFF in the scan -> 0xFF 0x00) up to its end mark
function M.stuffJpeg(j)
  local sos = j:find("\255\218", 1, true)
  if not sos then return nil end
  local len = j:byte(sos + 2) * 256 + j:byte(sos + 3)
  local head = j:sub(1, sos + 1 + len)
  local eoi = #j
  while eoi > 2 and not (j:byte(eoi - 1) == 255 and j:byte(eoi) == 217) do eoi = eoi - 1 end
  local scan = j:sub(sos + 2 + len, eoi - 2)
  return head .. scan:gsub("\255", "\255\0") .. "\255\217"
end

-- pure: parse the header (the first 0x80 bytes or more)
function M.header(s)
  if not s or #s < 0x60 or s:sub(1, 4) ~= "THP\0" then return nil, "not a THP movie" end
  local h = { fps = f32(s, 0x10), frames = u32(s, 0x14), firstSize = u32(s, 0x18), first = u32(s, 0x28) }
  local co = u32(s, 0x20)
  local n = u32(s, co)
  local o = co + 4 + 16
  h.comps = {}
  for i = 0, math.min(n, 16) - 1 do
    local t = s:byte(co + 4 + i + 1)
    if t == 0 then h.video = { w = u32(s, o), h = u32(s, o + 4) }; o = o + 12; h.comps[#h.comps + 1] = "video"
    elseif t == 1 then h.audio = { channels = u32(s, o), rate = u32(s, o + 4), samples = u32(s, o + 8) }; o = o + 16; h.comps[#h.comps + 1] = "audio" end
  end
  if not (h.fps > 1 and h.fps < 120 and h.frames > 0) then return nil, "bad THP header" end
  return h
end

-- pure: decode one frame's audio part -> { left = {...}, right = {...} } (int16 values), samples
function M.decodeAudio(s, o, len, channels)
  local chSize, n = u32(s, o), u32(s, o + 4)
  local coef, hist, out = {}, {}, {}
  local p = o + 8
  for c = 1, channels do coef[c] = {}; for k = 1, 16 do coef[c][k] = s16(s, p); p = p + 2 end end
  for c = 1, channels do hist[c] = { s16(s, p), s16(s, p + 2) }; p = p + 4 end
  for c = 1, channels do
    local base = p + (c - 1) * chSize
    local h1, h2 = hist[c][1], hist[c][2]
    local cf = coef[c]
    local dst = {}
    local i = 0
    local fr = 0
    while i < n and base + fr * 8 < o + len do
      local hb = s:byte(base + fr * 8 + 1)
      local idx, scale = math.floor(hb / 16) % 8, 2 ^ (hb % 16)
      local c1, c2 = cf[idx * 2 + 1], cf[idx * 2 + 2]
      for k = 0, 13 do
        if i >= n then break end
        local b = s:byte(base + fr * 8 + 2 + math.floor(k / 2))
        local nib = (k % 2 == 0) and math.floor(b / 16) or (b % 16)
        if nib >= 8 then nib = nib - 16 end
        local v = math.floor((h1 * c1 + h2 * c2) / 2048) + nib * scale
        if v > 32767 then v = 32767 elseif v < -32768 then v = -32768 end
        h2, h1 = h1, v
        i = i + 1
        dst[i] = v
      end
      fr = fr + 1
    end
    out[c] = dst
  end
  return out, n
end

-- open a movie from the cache: rec = Front1Import's movies[name]; opts = { cues = { {frame, s1, s2} }, onCue(id) }
function M.open(cache, rec, opts)
  if not (cache and rec and rec.parts and rec.parts > 0) then return nil, "no movie" end
  local self = setmetatable({ cache = cache, rec = rec, opts = opts or {}, parts = {}, t = 0, frame = -1, cueAt = 1,
    shown = nil, done = false }, M)
  local head = self:read(0, 0x100)
  local h, err = M.header(head)
  if not h then return nil, err end
  self.h = h
  self.pos, self.size, self.index = h.first, h.firstSize, 0
  M.stats.opened = M.stats.opened + 1
  if h.audio and love and love.audio and love.audio.newQueueableSource then
    local ok, src = pcall(love.audio.newQueueableSource, h.audio.rate, 16, 2, 16)
    if ok then self.src = src; self.srcRate = h.audio.rate end
  end
  return self
end

function M:part(k)
  local p = self.parts[k]
  if p == nil then
    p = self.cache:read(("%s%s.%03d"):format(self.rec.dir, self.rec.name or "", k)) or false
    if not p and self.rec.base then p = self.cache:read(("%s.%03d"):format(self.rec.base, k)) or false end
    self.parts[k] = p
    -- keep the two most recent parts only
    self.partOrder = self.partOrder or {}
    table.insert(self.partOrder, k)
    if #self.partOrder > 2 then local old = table.remove(self.partOrder, 1); if old ~= k then self.parts[old] = nil end end
  end
  return p or nil
end

function M:read(off, n)
  local P = self.rec.part
  local out = {}
  while n > 0 do
    local k = math.floor(off / P)
    local p = self:part(k)
    if not p then break end
    local o = off - k * P
    local take = math.min(n, #p - o)
    if take <= 0 then break end
    out[#out + 1] = p:sub(o + 1, o + take)
    off, n = off + take, n - take
  end
  return table.concat(out)
end

-- decode the next frame (video image + queue its audio)
function M:step()
  if self.index >= self.h.frames then self.ended = true; return false end
  local s = self:read(self.pos, self.size)
  if #s < 16 then self.ended = true; return false end
  local nextSize = u32(s, 0)
  local o = 8
  local sizes = {}
  for i = 1, #self.h.comps do sizes[i] = u32(s, o); o = o + 4 end
  for i, kind in ipairs(self.h.comps) do
    local len = sizes[i]
    if kind == "video" then
      local t0 = love.timer.getTime()
      local j = M.stuffJpeg(s:sub(o + 1, o + len))
      local ok, img = false, nil
      if j then ok, img = pcall(love.image.newImageData, love.filesystem.newFileData(j, "f.jpg")) end
      if ok and img then
        if self.image and self.image:getWidth() == img:getWidth() and self.image:getHeight() == img:getHeight() then
          self.image:replacePixels(img)
        else
          self.image = love.graphics.newImage(img)
        end
        img:release()
        M.stats.frames = M.stats.frames + 1
      else
        M.stats.failed = M.stats.failed + 1
      end
      M.stats.decodeMs = (love.timer.getTime() - t0) * 1000
    elseif kind == "audio" and self.src then
      local ok, ch, n = pcall(M.decodeAudio, s, o, len, self.h.audio.channels)
      if ok and n and n > 0 then
        local sd = love.sound.newSoundData(n, self.srcRate, 16, 2)
        local L, R = ch[1], ch[2] or ch[1]
        for i = 1, n do sd:setSample(i - 1, 1, (L[i] or 0) / 32768); sd:setSample(i - 1, 2, (R[i] or 0) / 32768) end
        pcall(self.src.queue, self.src, sd)
        self.queued = (self.queued or 0) + n
      end
    end
    o = o + len
  end
  self.pos, self.size, self.index = self.pos + self.size, nextSize, self.index + 1
  return true
end

-- the clock: the audio's played samples when there is audio, else time
function M:clock()
  return self.t * self.h.fps
end

function M:update(dt)
  if self.done then return true end
  self.t = self.t + dt
  -- keep the audio about half a second ahead
  local want = math.floor(self:clock())
  local guard = 0
  while self.frame < want and guard < 4 do
    if not self:step() then break end
    self.frame = self.frame + 1
    guard = guard + 1
    if self.src and not self.src:isPlaying() then self.src:play() end
  end
  -- the game's sound cues: (frame, sound, sound) rows
  local cues = self.opts.cues
  while cues and cues[self.cueAt] and self.frame >= cues[self.cueAt][1] do
    local r = cues[self.cueAt]
    for i = 2, 3 do if r[i] and r[i] ~= 0 and self.opts.onCue then pcall(self.opts.onCue, r[i]) end end
    self.cueAt = self.cueAt + 1
  end
  if self.ended and self.frame >= self.h.frames - 1 then self.done = true end
  if self.ended and want > self.h.frames + 2 then self.done = true end
  return self.done
end

-- draw letterboxed into the rectangle
function M:draw(x, y, w, h)
  if not self.image then return end
  local iw, ih = self.image:getDimensions()
  local s = math.min(w / iw, h / ih)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(self.image, x + (w - iw * s) / 2, y + (h - ih * s) / 2, 0, s, s)
end

function M:stop()
  self.done = true
  if self.src then pcall(self.src.stop, self.src); pcall(self.src.release, self.src); self.src = nil end
  if self.image then pcall(self.image.release, self.image); self.image = nil end
  self.parts = {}
end

return M
