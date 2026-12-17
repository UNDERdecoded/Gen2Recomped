-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE WORLD LINK KEPT ALIVE THROUGH A LONG FRAME (online round 9).
--
-- ENet drops a peer whose host is not serviced for ~5 s (32 retries, 5 - 30 s;
-- the port sets no peer:timeout). The world client and host are serviced once
-- a frame (ColoWorld.tick), so any frame longer than that - a trade scene
-- loading its models from a busy disk (x9g: 16.9 s), a field save synced to
-- disk (x9d: 9.4 s, x9e: 39 s) - drops this player from the world and ends
-- the link session with it. Here the long work is interrupted at its file
-- reads and writes: Cache.read / Cache.loadLua (the Colosseum cache) and
-- love.filesystem.read / write call K.pulse(), which, at most every K.EVERY
-- seconds, services the ENet transports of the open world (our client's and,
-- when we host, the host's): acks and keep-alives go out, arrivals are queued
-- in the channels' inboxes for the next frame. No game logic runs inside
-- (WorldClient / WorldHost handle their queues on the next frame as always).

local K = {}

K.EVERY = 0.25
K.ENABLED = true
K.stats = { pulses = 0, skipped = 0 }

local busy, last = false, 0
local function now() return love and love.timer and love.timer.getTime() or os.clock() end

-- the transports to service: the world client's channel's, the host's
function K.transports()
  local out = {}
  local okW, CW = pcall(require, "src.colosseum.online.ColoWorld")
  local s = okW and CW.session
  if type(s) ~= "table" then return out end
  local c = s.client
  local net = c and c.net
  if type(net) == "table" and type(net.transport) == "table" and net.transport.update then out[#out + 1] = net.transport end
  local h = s.host
  if type(h) == "table" and type(h.transport) == "table" and h.transport.update and h.transport ~= out[1] then out[#out + 1] = h.transport end
  return out
end

function K.pulse()
  if not K.ENABLED or busy then return end
  local t = now()
  if t - last < K.EVERY then return end
  last = t
  busy = true
  local ok, list = pcall(K.transports)
  if ok then
    for _, tr in ipairs(list) do
      if not tr.closed then pcall(tr.update, tr) end
    end
    if #list > 0 then K.stats.pulses = K.stats.pulses + 1 else K.stats.skipped = K.stats.skipped + 1 end
  end
  busy = false
end

-- a frame boundary: the normal tick serviced everything just now
function K.frame() last = now() end

local function wrap(tbl, name, tag)
  if type(tbl) ~= "table" or type(tbl[name]) ~= "function" or tbl["_ka9_" .. name] then return end
  local orig = tbl[name]
  tbl["_ka9_" .. name] = orig
  tbl[name] = function(...)
    K.pulse()
    local r = { orig(...) }
    K.pulse()
    return unpack(r)
  end
end

function K.install()
  local okC, Cache = pcall(require, "src.colosseum.ColosseumCache")
  if okC then wrap(Cache, "read"); wrap(Cache, "loadLua") end
  if love and love.filesystem then wrap(love.filesystem, "read"); wrap(love.filesystem, "write") end
end

return K
