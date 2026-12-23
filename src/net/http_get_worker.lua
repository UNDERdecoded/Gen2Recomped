-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- upd6: ONE BACKGROUND GET (src/net/AsyncGet.lua). Runs HostShell.httpGet --
-- curl with its 10 s connect / 40 s total limits -- on a love.thread, so a
-- slow or absent network never holds the window. Started with
-- (outName, url, userAgent, accept); answers { ok, body | why } once.

require("love.thread")
require("love.filesystem")
require("love.system")

local outName, url, userAgent, accept = ...
local out = love.thread.getChannel(outName)

local ok, chunk = pcall(love.filesystem.load, "src/core/HostShell.lua")
local HostShell = ok and type(chunk) == "function" and select(2, pcall(chunk)) or nil
if type(HostShell) ~= "table" or not HostShell.httpGet then
  out:push({ ok = false, why = "no HostShell in this thread" })
  return
end
local okG, body, why = pcall(HostShell.httpGet, url, userAgent, (accept ~= "" and accept) or nil)
if okG and type(body) == "string" then
  out:push({ ok = true, body = body })
else
  out:push({ ok = false, why = tostring(okG and why or body) })
end
