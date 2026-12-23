-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- upd6: THE DISCORD APP'S PIPE, OFF THE MAIN THREAD (Windows).
--
-- src/core/DiscordPresence.lua talked to the local Discord app through
-- io.open("\\.\pipe\discord-ipc-N", "r+") on the main thread, and the
-- handshake READ blocks: a Windows named pipe opened through C stdio has no
-- read timeout. A player's launch log showed the cost --
--     617 ms  love.load returned
--   46450 ms  frame 1
-- -- 46 seconds of "Not Responding" before the launcher drew once, from the
-- moment r2 started this presence on the launcher home (it used to start only
-- inside a cartridge game). This thread owns the pipe instead: it connects,
-- handshakes, writes each frame the main thread sends and reads Discord's
-- answer, so a slow or silent Discord only ever blocks THIS thread.
--
-- Channels (names passed in, unique per connection):
--   cmd (main -> here):  { frame = "<bytes>" } | { quit = true }
--   out (here -> main):  { ev = "ready" } | { ev = "absent" } | { ev = "closed", why }
--                        | { ev = "join", secret }
-- Started with (cmdName, outName, appId, pipePrefix).

require("love.thread")
require("love.timer")

local cmdName, outName, appId, pipePrefix = ...
local cmd = love.thread.getChannel(cmdName)
local out = love.thread.getChannel(outName)
pipePrefix = (type(pipePrefix) == "string" and pipePrefix ~= "") and pipePrefix or "\\\\.\\pipe\\discord-ipc-"

local function packU32(n)
  n = math.floor(n) % 0x100000000
  local b = {}
  for i = 1, 4 do b[i] = string.char(n % 256) n = math.floor(n / 256) end
  return table.concat(b)
end
local function unpackU32(s)
  local b1, b2, b3, b4 = s:byte(1, 4)
  return b1 + b2 * 256 + b3 * 65536 + b4 * 16777216
end

local pipe
for i = 0, 9 do
  local ok, f = pcall(io.open, pipePrefix .. i, "r+b")
  if ok and f then pipe = f break end
end
if not pipe then
  out:push({ ev = "absent" })
  return
end

local function writeFrame(bytes)
  local ok = pcall(function()
    pcall(function() pipe:seek("cur", 0) end) -- C stdio: reposition between a read and a write
    local _, err = pipe:write(bytes)
    pipe:flush()
    if err then error(err) end
  end)
  return ok
end

local function readFrame()
  local ok, op, body = pcall(function()
    local h = pipe:read(8)
    if not h or #h < 8 then return nil end
    local n = unpackU32(h:sub(5, 8))
    if n < 0 or n > 65536 then return nil end
    local b = n > 0 and pipe:read(n) or ""
    if not b or #b < n then return nil end
    return unpackU32(h:sub(1, 4)), b
  end)
  if not ok then return nil end
  return op, body
end

local function finish(why)
  pcall(function() pipe:close() end)
  out:push({ ev = "closed", why = why })
end

-- the handshake: { v = 1, client_id }; Discord answers READY (op 1)
local hello = '{"v":1,"client_id":"' .. tostring(appId):gsub("[^%d]", "") .. '"}'
if not writeFrame(packU32(0) .. packU32(#hello) .. hello) then return finish("handshake write failed") end
local op = readFrame()
if op ~= 1 then return finish("no READY from Discord (op " .. tostring(op) .. ")") end
out:push({ ev = "ready" })

-- one answer per frame we send (Discord replies to every command); a PING
-- (op 3) is answered with a PONG; an ACTIVITY_JOIN dispatch goes to the game
local function readAnswer()
  for _ = 1, 4 do
    local o, body = readFrame()
    if not o then return false end
    if o == 3 then writeFrame(packU32(4) .. packU32(#body) .. body)
    elseif o == 2 then return false -- Discord closed the connection
    elseif o == 1 then
      if body:find('"evt":"ACTIVITY_JOIN"', 1, true) then
        local secret = body:match('"secret":"([^"]*)"')
        if secret then out:push({ ev = "join", secret = secret }) end
      else
        return true -- the command's answer
      end
    end
  end
  return true
end

while true do
  local m = cmd:demand(1)
  if type(m) == "table" then
    if m.quit then
      if m.frame then writeFrame(m.frame) end
      pcall(function() pipe:close() end)
      return
    end
    if m.frame then
      if not writeFrame(m.frame) then return finish("write failed") end
      if not readAnswer() then return finish("Discord closed the pipe") end
    end
  end
end
