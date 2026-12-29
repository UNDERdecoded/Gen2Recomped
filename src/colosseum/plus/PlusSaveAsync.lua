-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ ROAD round 4: the + state's AT-REST writes off the main thread.
--
-- PlusSaveRules writes a dirty + state at rest (once a second at most) through PlusSave's Store:save - a synced
-- love.filesystem.write of a few KB that measured 0.3-19 s per write on a busy disk (the seabed / road "update spikes").
-- Here that background write goes to one love.thread: the main thread serialises the doc (cheap) and pushes
-- { path, data } on a channel; the thread writes in order. Every other + write (an explicit SAVE, the quit, the held save
-- after a + script) stays synchronous and first WAITS for the thread's queue to drain (M.flush), so an older background
-- write can never land after a newer synchronous one. Without love.thread (tests, a platform without threads) or for a
-- store with its own io (tests), M.save is Store:save.

local M = {}
M.ENABLED = true
M.FLUSH_S = 30 -- seconds M.flush waits at most for the queue
M.stats = { queued = 0, sync = 0, flushes = 0, errors = 0 }

M.CODE = [[
local req, ack = ...
require("love.filesystem")
while true do
  local job = req:demand()
  if job == "quit" then break end
  if type(job) == "table" and job.path then
    -- road5: plain io.* into the save folder (story54's rule, field/SaveQueue42: love.filesystem.write holds PhysFS's
    -- global lock through its flush - every main-thread love.filesystem call waited for it); the bytes to a .tmp, then
    -- renamed over; any failure falls back to love.filesystem.write
    local done = false
    if job.dir then -- road5 / story55: the crash-safe swap (field/SafeWrite55: tmp, flush, verify, atomic replace; the old file stays until the new one is in place)
      local okSW, SW = pcall(require, "src.colosseum.field.SafeWrite55")
      if okSW and type(SW) == "table" and SW.put then local okP, r = pcall(SW.put, job.dir, job.path, job.data); done = okP and r == true; job.sw = true end
      if job.sw and not done then local okP, r = pcall(SW.put, job.dir, job.path, job.data); done = okP and r == true end -- story56: once more
      if job.sw and not done and SW.exists(job.dir .. "/" .. job.path) then job.keep = true end -- story56: no in-place PhysFS write over a + save that is there
    end
    if job.dir and not done and not job.sw then -- (fallback without SafeWrite55: round 5's first writer)
      local path = job.dir .. "/" .. job.path
      local tmp = path .. ".tmp5"
      local h = io.open(tmp, "wb")
      if h then
        local okW = h:write(job.data)
        local okC = h:close()
        if okW and okC then
          os.remove(path)
          if os.rename(tmp, path) then done = true end
        end
        if not done then os.remove(tmp) end
      end
    end
    local ok, err = true, nil
    if not done and job.keep then ok, err = false, "safe write failed (old + save kept)" -- story56
    elseif not done then ok, err = pcall(love.filesystem.write, job.path, job.data) end -- story56: (elseif)
    ack:push({ n = job.n, ok = ok and err ~= false, err = (not ok) and tostring(err) or nil, io = done })
  end
end
]]

local th, req, ack
local sent, done = 0, 0

local function start()
  if th ~= nil then return th or nil end
  th = false
  if not (M.ENABLED and love and love.thread and love.thread.newThread and love.filesystem) then return nil end
  local ok = pcall(function()
    req, ack = love.thread.newChannel(), love.thread.newChannel()
    local t = love.thread.newThread(M.CODE)
    t:start(req, ack)
    th = t
  end)
  if not ok then th = false end
  return th or nil
end

-- cpsavemail1: the newest queued bytes per path not yet acknowledged (the rescue below writes them if the worker is gone)
local pendQ = {}
M.stats.rescued = 0
-- cpsavemail1: THE WORKER IS GONE (a thread error, a worker that ended or never ran) with writes queued: before, they were
-- dropped (th = false / done = sent). Now they are written here on the main thread in queue order the way the worker
-- writes them (SafeWrite55 into the proven save folder; never PhysFS's in-place write over a + save that is there), the
-- request channel is cleared, and later saves of this session stay synchronous (th = false).
local function rescue(why)
  local list = {}
  for _, p in pairs(pendQ) do if p.n > done then list[#list + 1] = p end end
  table.sort(list, function(a, b) return a.n < b.n end)
  if req then pcall(function() req:clear() end) end
  pendQ = {}; done = sent; th = false; M.lastData = {}
  local okSW, SW = pcall(require, "src.colosseum.field.SafeWrite55")
  if not okSW or type(SW) ~= "table" or not SW.put then SW = nil end
  local bad = 0
  for _, p in ipairs(list) do
    local ok, keep = false, false
    if p.dir and SW then
      local okP, r = pcall(SW.put, p.dir, p.path, p.data)
      if not (okP and r) then okP, r = pcall(SW.put, p.dir, p.path, p.data) end
      ok = okP and r == true
      if not ok and SW.exists and SW.exists(p.dir .. "/" .. p.path) then keep = true end
    end
    if not ok and not keep then
      local PS = package.loaded["src.colosseum.plus.PlusSave"]
      local w = (PS and PS.rawWrite) or (love and love.filesystem and love.filesystem.write)
      local okW, r = pcall(w, p.path, p.data)
      ok = okW and r ~= false
    end
    if not ok then bad = bad + 1; M.stats.errors = M.stats.errors + 1; M.lastError = "rescue write failed: " .. tostring(p.path) end
  end
  M.stats.rescued = M.stats.rescued + #list
  M.lastRescue = tostring(why) .. " (" .. #list .. " file(s), " .. bad .. " failed)"
  pcall(function() require("src.core.Logger").info("colosseum+ save writer: %s", M.lastRescue) end)
  return bad == 0
end

local function drain()
  while ack do
    local r = ack:pop()
    if not r then break end
    done = math.max(done, r.n or done)
    if not r.ok then M.stats.errors = M.stats.errors + 1; M.lastError = r.err end
  end
  local e -- cpsavemail1
  if th and th.getError then e = th:getError(); if e then M.lastError = e; th = false end end -- cpsavemail1: (e kept)
  for p, q in pairs(pendQ) do if q.n <= done then pendQ[p] = nil end end -- cpsavemail1
  if sent > done and th ~= nil and (e or th == false or (th.isRunning and not th:isRunning())) then rescue(e and "thread error" or "worker not running") end -- cpsavemail1
end

-- the default io only (a store with test io writes synchronously)
local function usable(store)
  local PS = require("src.colosseum.plus.PlusSave")
  return store and store.io and store.io.write == PS.rawWrite and start() ~= nil
end

-- road5: the save folder for the worker's plain io.* writes, once proven per file: PhysFS finds the file in the save
-- directory itself (a file not written yet, or found anywhere else: PhysFS's own write)
M.FAST_IO = true
M.lastData = {}
local fast = {}
function M.fastDir(path)
  if not M.FAST_IO or not (love.filesystem.getSaveDirectory and love.filesystem.getRealDirectory) then return nil end
  local v = fast[path]
  if v == nil then
    local okD, d = pcall(love.filesystem.getSaveDirectory)
    local okR, r = pcall(love.filesystem.getRealDirectory, path)
    if okD and okR and type(d) == "string" and d ~= "" and r == d then v = d elseif okR and r ~= nil then v = false end
    if v ~= nil then fast[path] = v end
  end
  return v or nil
end

-- a background write of the store's doc (true when queued or written)
function M.save(store)
  local sync = M.origSave or store.save -- road5: (Store.save itself queues now: the fallbacks call the original)
  if not usable(store) then M.stats.sync = M.stats.sync + 1; return sync(store) end
  drain()
  local PS = require("src.colosseum.plus.PlusSave")
  store.doc.savedAt = os.time and os.time() or nil
  local okS, data = pcall(PS.serialize, store.doc, "-- COLOSSEUM+ save state (generated)\n")
  if not okS then return sync(store) end
  sent = sent + 1
  M.lastData[store.path] = data -- road5: what the disk is about to hold (reads of this file while it is queued)
  local dirQ = M.fastDir(store.path) -- cpsavemail1
  pendQ[store.path] = { path = store.path, data = data, n = sent, dir = dirQ } -- cpsavemail1
  req:push({ path = store.path, data = data, n = sent, dir = dirQ }) -- cpsavemail1: (dirQ)
  store.writes = (store.writes or 0) + 1
  store.dirty = false
  M.stats.queued = M.stats.queued + 1
  return true
end

-- wait until every queued write has landed (before a synchronous write / at quit)
function M.flush()
  drain() -- cpsavemail1: first (a worker gone with writes queued: rescued here; was after the th check - they were dropped)
  if not th then return true end
  if done >= sent then return true end
  M.stats.flushes = M.stats.flushes + 1
  local t0 = love.timer and love.timer.getTime and love.timer.getTime() or os.clock()
  while done < sent do
    local r = ack:demand(0.5)
    if r then
      done = math.max(done, r.n or done)
      if not r.ok then M.stats.errors = M.stats.errors + 1; M.lastError = r.err end
    end
    local now = love.timer and love.timer.getTime and love.timer.getTime() or os.clock()
    if now - t0 > M.FLUSH_S then return false end
    if th and ((th.getError and th:getError()) or (th.isRunning and not th:isRunning())) then drain(); return done >= sent end -- cpsavemail1: rescue (was th = false; return false - dropped)
  end
  return true
end

function M.pending() drain(); return sent - done end

-- story56: the process quit (field/QuitFlush56): LOVE does not wait for a running thread, so the writer is told to end
-- after the jobs already queued and waited for; true when it is gone (a later save starts a new one)
function M.stop(timeout) -- story56
  if not th then drain(); return true end -- story56; cpsavemail1: (drain: a gone worker's writes rescued)
  req:push("quit") -- story56
  local tm = love.timer -- story56
  local t0, lim = tm and tm.getTime() or os.clock(), timeout or 120 -- story56
  while th:isRunning() do -- story56
    if (tm and tm.getTime() or os.clock()) - t0 > lim then return false end -- story56
    if tm then tm.sleep(0.01) end -- story56
  end -- story56
  drain() -- story56
  th = nil; done = sent -- story56
  return true -- story56
end -- story56

-- road5: reading a + save file while its write is queued returns the queued bytes (what the disk will hold)
function M.readQueued(path)
  if not th then return nil end
  drain()
  if done >= sent then M.lastData = {}; return nil end
  return M.lastData[path]
end

-- every synchronous Store:save first waits for the queue (PlusField / PlusScript / PlusSaveRules call it directly)
function M.install()
  if M.installed then return end
  M.installed = true
  local PS = require("src.colosseum.plus.PlusSave")
  local Store = PS.Store
  local orig = Store.save
  M.origSave = function(self, ...) if th then M.flush() end; return orig(self, ...) end
  Store.save = function(self, ...)
    -- road5: the explicit + writes (SAVE, the held save, a + script's, the quit) go to the writer thread too, in order
    -- after the at-rest ones (no wait on the main thread); M.SYNC_SAVE = true restores the synchronous write
    if not M.SYNC_SAVE and usable(self) then
      local okQ = M.save(self)
      if okQ then M.stats.explicitQueued = (M.stats.explicitQueued or 0) + 1; return true end
    end
    if th then M.flush() end
    return orig(self, ...)
  end
  local oRead = PS.rawRead
  PS.rawRead = function(path, ...) -- road5 (a store opened while its file's write is queued: the queued bytes)
    local q = M.readQueued(path)
    if q then M.stats.queuedReads = (M.stats.queuedReads or 0) + 1; return q, #q end
    return oRead(path, ...)
  end
end
M.install()

return M
