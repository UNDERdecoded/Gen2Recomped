-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE MUSIC FEEDER THREAD (xdaud2). No game data here.
--
-- XdMusic decoded and queued its stream from the main thread's update, so a main-thread stall (a room / battle
-- load) longer than the queued audio emptied the QueueableSource: a gap (probe, kit xd/audio1: 8 gaps in one
-- opening run). Here a love.thread owns the source and keeps it fed every ~10 ms whatever the main thread does.
-- The main thread sends commands on channel "xd_music_cmd": { op = "play", bytes, gen, once, vol, mono },
-- { op = "vol", v, mono }, { op = "stop" }, { op = "quit" }; the worker answers on "xd_music_out" with
-- { gen, pos, ended } (pos = the next decoded sample; ended = a one-shot stream fully played).
-- Works wherever love.thread + love.audio are (desktop, Android / iOS - the GLES path has threads too);
-- XdMusic falls back to its main-thread feeder when the thread cannot start.

local T = { CMD = "xd_music_cmd", OUT = "xd_music_out", TICK = 0.01 }

-- the worker's code (runs in the thread)
T.CODE = [[
require("love.timer"); require("love.sound"); require("love.audio"); pcall(require, "love.filesystem")
local CHUNK, BUFFERS, TICK = ...
local cmd = love.thread.getChannel("xd_music_cmd")
local out = love.thread.getChannel("xd_music_out")
local Mu = require("src.xd.XdMusic")
local ffi = require("ffi")
local src, dec, gen, mono, buf, under = nil, nil, 0, false, {}, 0
local function stop() if src then pcall(src.stop, src) end; src, dec = nil, nil end
local function fill()
  if not (src and dec) then return end
  local nc = dec.h.channels
  if dec.ended then
    if src:getFreeBufferCount() >= BUFFERS + 1 or not src:isPlaying() then out:push({ gen = gen, pos = dec.pos, ended = true }); stop() end
    return
  end
  local free = src:getFreeBufferCount()
  if free >= BUFFERS + 1 and dec.pos > 0 then under = under + 1 end -- the queue ran dry (counted for the probe / status)
  while free > 0 do
    local arr, n = dec:decode(CHUNK, buf)
    if n <= 0 then break end
    local sd = love.sound.newSoundData(n, dec.h.rate, 16, nc)
    local p = ffi.cast("int16_t*", sd:getFFIPointer())
    if nc == 2 and mono then
      for i = 0, n - 1 do local v = math.floor((arr[2 * i + 1] + arr[2 * i + 2]) / 2); p[2 * i] = v; p[2 * i + 1] = v end
    else
      for i = 0, n * nc - 1 do p[i] = arr[i + 1] end
    end
    src:queue(sd)
    free = free - 1
  end
  if not src:isPlaying() then pcall(src.play, src) end
end
local lastReport = 0
while true do
  local c = cmd:demand(TICK)
  while c do
    if c.op == "quit" then stop(); return
    elseif c.op == "stop" then stop()
    elseif c.op == "play" then
      stop()
      local d = Mu.open(c.bytes)
      if d then
        if not c.once then d.once = nil end
        local ok, s = pcall(love.audio.newQueueableSource, d.h.rate, 16, d.h.channels, BUFFERS + 1)
        if ok and s then src, dec, gen, buf = s, d, c.gen, {}; mono = c.mono and true or false; pcall(src.setVolume, src, c.vol or 1); fill(); pcall(src.play, src) end
      end
      if not src then out:push({ gen = c.gen, ended = true, failed = true }) end
    elseif c.op == "vol" then
      if src then pcall(src.setVolume, src, c.v or 1) end
      mono = c.mono and true or false
    end
    c = cmd:pop()
  end
  fill()
  local t = love.timer.getTime()
  if dec and t - lastReport > 0.25 then lastReport = t; out:clear(); out:push({ gen = gen, pos = dec.pos, under = under }) end
end
]]

local worker, failed
-- start the worker once; nil when threads / audio are not available
function T.start(chunk, buffers)
  if worker then return worker end
  if failed or not (love and love.thread and love.thread.newThread and love.audio and love.audio.newQueueableSource) then return nil end
  local ok, th = pcall(love.thread.newThread, T.CODE)
  if not ok or not th then failed = true; return nil end
  love.thread.getChannel(T.CMD):clear(); love.thread.getChannel(T.OUT):clear()
  local okS = pcall(th.start, th, chunk, buffers, T.TICK)
  if not okS then failed = true; return nil end
  worker = th
  return th
end
function T.send(c) if worker then love.thread.getChannel(T.CMD):push(c) end end
-- the latest status { gen, pos, ended } (an `ended` message is never skipped)
function T.poll()
  if not worker then return nil end
  local ch, last = love.thread.getChannel(T.OUT), nil
  local m = ch:pop()
  while m do if m.ended then return m end; last = m; m = ch:pop() end
  return last
end
function T.error() return worker and worker:getError() or nil end
function T.alive() return worker ~= nil and worker:isRunning() end
function T.quit() if worker then T.send({ op = "quit" }) end end
function T._reset() worker, failed = nil, nil end

return T
