-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- IMPORT SPEED: the Colosseum import's cache writer, on its own thread
-- (import/Speed starts it). The import thread hands over { rel, data } and
-- goes on converting; this thread writes through CacheFs.write exactly as the
-- import thread would have (same root, prefix and bulk-write road), so the
-- files are the same bytes in the same places. It answers every message on
-- `acks`: { n = bytes } when written, { err = why, rel = rel } when not.
-- Ends on { stop = true } or after IDLE_LIMIT empty waits (an import thread
-- that died without saying so never leaves this one behind for long).

local inbox, acks, packagePath, cfg = ...
if type(packagePath) == "string" and packagePath ~= "" then package.path = packagePath end
require("love.filesystem")
pcall(require, "love.data")
pcall(require, "love.timer")

local CacheFs = require("src.import.CacheFs")
if type(cfg) == "table" then
  local root = cfg.root
  if root ~= nil and root ~= false then CacheFs.root = function() return root end
  elseif cfg.noRoot then CacheFs.root = function() return nil end end
  CacheFs.prefix = cfg.prefix or ""
  CacheFs.bulkWrites = cfg.bulk and true or false
end

local IDLE_LIMIT = 40 -- x 15 s waits
local idle = 0
while idle < IDLE_LIMIT do
  local msg = inbox:demand(15)
  if msg == nil then
    idle = idle + 1
  else
    idle = 0
    if msg.stop then break end
    local t0 = love.timer and love.timer.getTime and love.timer.getTime() or 0
    local ok, written, why = pcall(CacheFs.write, msg.rel, msg.data)
    if ok and written then
      acks:push({ n = #msg.data, t = (love.timer and love.timer.getTime and love.timer.getTime() or 0) - t0 })
    else
      acks:push({ err = tostring(ok and why or written), rel = msg.rel })
    end
  end
end
acks:push({ done = true })
