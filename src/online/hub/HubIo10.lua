-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE HUB'S STATUS FILE OFF ITS LOOP (Colosseum online round 10).
--
-- Round 10's link-loss runs timed every Hub:update tick (a scratch wrapper):
-- the hub's own `status.json` refresh (Hub:writeStatus -> Files.writeJson ->
-- writeAtomic: write + flush + remove + rename) took 0.6 - 1.5 s, once 14.3 s,
-- on a busy disk. The hub runs ENet, the worlds and the relay on that same
-- loop, so for those seconds no peer is serviced: every player's client
-- timed the hub out at once ("The connection to the world was lost." on a
-- Colosseum player AND an Emerald player in the same second, x10c), i.e. a
-- world battle lost to a status file.
--
-- The hub log had the same cost (Log:write flushes stdout and writes a
-- line-buffered day file on every line: 2.6 - 4.8 s ticks seen).
--
-- Here, when love.thread exists (the hub under LOVE: tools/online-hub), the
-- status file is handed to a worker thread (latest copy wins; the same
-- .part + rename the loop did) and so are the log's lines (in order, the
-- same text to stdout and the same day file; the in-memory `lines` and the
-- sink stay on the loop); the loop goes on at once. Without love.thread
-- (run.lua under plain Lua) nothing changes. Installed by one line in
-- Main.lua. The status file is a report for the admin, never read back by the
-- hub, so writing it a moment later changes nothing else; stores (GTS,
-- worlds, tournaments) keep their own synchronous writes.

local M = {}

M.CHANNEL = "pokeport_hub_io10"
M.stats = { queued = 0, sync = 0 }

M.WORKER = [[
local st = love.thread.getChannel("pokeport_hub_io10")
local lg = love.thread.getChannel("pokeport_hub_io10_log")
local quit = false
local function writeStatus(job)
  local path, text = job[1], job[2]
  local part = path .. ".part"
  local f = io.open(part, "wb")
  if f then f:write(text); f:flush(); f:close(); os.remove(path); os.rename(part, path) end
end
-- log lines in order (stdout and the day file); first = a line already taken
local function writeLogs(first)
  local files, out, n = {}, false, 0
  local j = first or lg:pop()
  while j ~= nil do
    n = n + 1
    if j.out then io.stdout:write(j.line, "\n"); out = true end
    if j.path then
      local f = files[j.path]
      if f == nil then f = io.open(j.path, "ab") or false; files[j.path] = f end
      if f then f:write(j.line, "\n") end
    end
    j = lg:pop()
  end
  if out then io.stdout:flush() end
  for _, f in pairs(files) do if f then f:close() end end
  return n
end
while not quit do
  local n = writeLogs()
  -- the newest status copy only
  local job
  while true do local nxt = st:pop(); if nxt == nil then break end; if nxt == "quit" then quit = true else job = nxt end end
  if job then writeStatus(job) end
  if n == 0 and not job and not quit then
    local j = lg:demand(0.1)
    if j ~= nil then writeLogs(j) end
  end
end
]]

local thread

local function canThread()
  return love and love.thread and love.thread.newThread and love.thread.getChannel and true or false
end

function M.start()
  if thread then return true end
  if not canThread() then return false end
  local ok, th = pcall(love.thread.newThread, M.WORKER)
  if not ok or not th then return false end
  th:start()
  thread = th
  return true
end

-- the status write: queued when a worker runs, else the original (returns what it returns)
function M.writeJson(orig, path, value)
  if M.start() and not (thread and thread:getError()) then
    local Json = require("src.link.Json")
    local ok, text = pcall(Json.encode, value)
    if ok and type(text) == "string" then
      love.thread.getChannel(M.CHANNEL):push({ path, text })
      M.stats.queued = M.stats.queued + 1
      return true
    end
  end
  M.stats.sync = M.stats.sync + 1
  return orig(path, value)
end

-- the hub log's line, written by the worker (the same text, the same places)
M.LOG_CHANNEL = "pokeport_hub_io10_log"
function M.installLog(Log)
  if type(Log) ~= "table" or Log._io10 or type(Log.write) ~= "function" then return false end
  if not M.start() then return false end
  local orig = Log.write
  Log._io10 = orig
  Log.write = function(self, levelName, fmt, ...)
    if not thread or thread:getError() then return orig(self, levelName, fmt, ...) end
    local lv = Log.LEVELS[levelName] or 2
    if lv < self.level then return end
    local ok, text = pcall(string.format, fmt, ...)
    if not ok then text = tostring(fmt) end
    local line = ("%s [%s] %s"):format(os.date("%Y-%m-%d %H:%M:%S"), levelName, text)
    local keep = self.lines
    keep[#keep + 1] = line
    if #keep > 200 then table.remove(keep, 1) end
    if self.sink then self.sink(line) end
    local path
    if self.dir then
      local day = os.date("%Y-%m-%d")
      if self.file and self.day ~= day then pcall(self.file.close, self.file); self.file = nil end
      self.day = day
      path = ("%s/hub-%s.log"):format(self.dir, day)
    end
    love.thread.getChannel(M.LOG_CHANNEL):push({ line = line, out = self.stdout and true or false, path = path })
    M.stats.logLines = (M.stats.logLines or 0) + 1
  end
  return true
end

function M.install(Hub)
  -- the world links' longer ENet timeout (EnetTimeout10: a stalled player is not dropped after 5 s)
  pcall(function() require("src.online.net.EnetTimeout10").install() end)
  if type(Hub) ~= "table" or Hub._io10 or type(Hub.writeStatus) ~= "function" then return false end
  if not canThread() then return false end
  pcall(function() M.installLog(require("src.online.hub.Log")) end)
  local origWrite = Hub.writeStatus
  Hub._io10 = origWrite
  Hub.writeStatus = function(self, final, ...)
    if final then return origWrite(self, final, ...) end -- the last one (stopping): on the loop, as before
    local Files = require("src.online.hub.Files")
    local oJson = Files.writeJson
    -- only this call's writeJson goes to the worker (status.json); put back at once
    Files.writeJson = function(path, value) return M.writeJson(oJson, path, value) end
    local r = { pcall(origWrite, self, final, ...) }
    Files.writeJson = oJson
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2)
  end
  return true
end

return M
