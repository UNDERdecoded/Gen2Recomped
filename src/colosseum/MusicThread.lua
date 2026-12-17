-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE MUSIC THREAD (round 15): love.thread body for ColosseumMusic.
-- Args: the in / out channel names. Renders AHEAD chunks of FRAMES stereo
-- frames ahead of the player (MusicEngine), answers every message with an
-- ack, and leaves on "quit" or when the main thread stops pinging (the
-- field closed) - the loop is capped by that idle timeout and by MAX_ITER.

local inName, outName, frames, ahead, jitOff, ppath = ...
if type(ppath) == "string" and ppath ~= "" then package.path = ppath end
if jitOff == "1" and jit then jit.off() end
require("love.timer")
require("love.sound")
pcall(require, "love.filesystem")
pcall(require, "love.data")

local inC = love.thread.getChannel(inName)
local outC = love.thread.getChannel(outName)
local ok, E = pcall(require, "src.colosseum.MusicEngine")
if not ok then
  outC:push({ kind = "exit", why = "engine: " .. tostring(E) })
  return
end

local FRAMES = tonumber(frames) or 2048
local AHEAD = tonumber(ahead) or 6
local IDLE = 5          -- seconds without a ping -> leave
local MAX_ITER = 1e9

local eng = E.new()
local lastPing = love.timer.getTime()

for _ = 1, MAX_ITER do
  local msg = inC:pop()
  local guard = 0
  while msg ~= nil and guard < 64 do
    guard = guard + 1
    if type(msg) == "table" then
      if msg.cmd == "quit" then outC:push({ kind = "exit", why = "quit" }); return end
      if msg.cmd == "ping" then
        lastPing = love.timer.getTime()
      else
        local okh, res, why = pcall(eng.handle, eng, msg)
        if not okh then res, why = false, tostring(res) end
        outC:push({ kind = "ack", cmd = msg.cmd, ok = res and true or false, why = why and tostring(why) or nil,
          gen = eng.gen, prepMs = eng.prepMs, decoded = eng.stats.decoded })
      end
    end
    msg = inC:pop()
  end
  local t = love.timer.getTime()
  if t - lastPing > IDLE then outC:push({ kind = "exit", why = "no ping" }); return end
  if eng.player and outC:getCount() < AHEAD then
    local okc, sd, ms = pcall(eng.chunk, eng, FRAMES)
    if not okc then
      outC:push({ kind = "error", why = tostring(sd) })
      eng.player = nil
    elseif sd then
      outC:push({ kind = "chunk", sd = sd, gen = eng.gen, ms = ms })
    end
    if eng.ended then outC:push({ kind = "ended", gen = eng.gen }); eng.ended = nil end
  else
    love.timer.sleep(0.004)
  end
end
outC:push({ kind = "exit", why = "iteration cap" })
