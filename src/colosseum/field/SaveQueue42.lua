-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 42: THE ROOM-ENTRY STALL. Every room change ends with the field's
-- save (FieldScripts:afterLoad -> shop:save), which writes four or five small
-- files (field state, field22, the PC's boxes, PC items, mail) one after the
-- other on the frame the room appears. Measured in the real app on the
-- user's drive: 0.4-1.6 s per write, 3-8 s a room change (round 41's "1.9 s
-- frame" in D4_dome_5 was this, not models / textures / particles: those
-- take ~60 ms together).
--
-- What this does: while the room-entry save runs, the save files' writes
-- (names starting "colosseum_") go to a worker thread instead of the main
-- thread; the frame goes on at once. Order is kept: any later write made on
-- the main thread (a save point, the driver's checkpoint, a battle's save)
-- first waits for the queued writes (flush), so an older queued copy can
-- never land after a newer one. Quitting the field flushes too. Without
-- love.thread (tests, odd builds) the writes stay synchronous.
--
-- ROUND 43: SCOPED TO COLOSSEUM. The write hook used to replace
-- love.filesystem.write for the whole process for good. Now it is ACTIVE only
-- while Colosseum's field runs (install() / deferred() turn it on, the field's
-- quit flushes and turns it off and takes the hook out again when it is still
-- the outermost wrapper); while inactive it passes every call straight through,
-- so other games in the launcher never see it. Queued names go through
-- PlusSave's path map when that module is loaded (idempotent), so the queue is
-- right whichever of the two wrappers sits outside.
--
-- No game data here.

local M = {}
M.PREFIX = "colosseum_"
M.FLUSH_TIMEOUT = 5.0
M.stats = { queued = 0, written = 0, flushes = 0, sync = 0, threadErrors = 0, lastError = nil }

local IN, OUT = "colosseum_savequeue42_in", "colosseum_savequeue42_out"

M.WORKER = [==[ -- story54: level-2 brackets (the worker indexes job[1])
require("love.filesystem")
local inq = love.thread.getChannel("colosseum_savequeue42_in")
local outq = love.thread.getChannel("colosseum_savequeue42_out")
-- story54: plain io.* into the save folder (no PhysFS: its global lock is held through love.filesystem.write's
-- flush, and every main-thread love.filesystem call waited for it - 5-11 s frames on a busy disk); the same bytes
-- to a .tmp then renamed over; any failure falls back to love.filesystem.write
-- story55: the crash-safe write (field/SafeWrite55: .tmp55 flushed + verified, then an atomic replace or the .bak55
-- swap - the old save stays until the new one is in place); round 54's remove-then-rename only without it
local okSW, SW = pcall(require, "src.colosseum.field.SafeWrite55") -- story55
if not okSW or type(SW) ~= "table" then SW = nil end -- story55
local stepq = love.thread.getChannel("colosseum_savequeue42_step") -- story55: test progress (opts.progress only)
local function put(jb)
  local dir = jb[4]
  if dir and SW then -- story55
    local o = jb[5] or {}
    local opt = { stepDelay = o.stepDelay, forceBak = o.forceBak, fault = o.fault }
    if o.progress then opt.progress = function(s, n) stepq:push(n .. " " .. s) end end
    local okP, r, why = pcall(SW.put, dir, jb[1], jb[2], opt)
    if okP and r then return true end
    if okP and why == "fault" then return false, "fault" end
    if okP then okP, r, why = pcall(SW.put, dir, jb[1], jb[2], opt); if okP and r then return true end end -- story56: once more
    -- story56: never PhysFS's in-place write (truncate, then write) over a save that is there: the old save stays
    if okP and SW.exists(dir .. "/" .. jb[1]) then return false, "safe write failed: " .. tostring(why) .. " (old save kept)" end -- story56
  elseif dir then
    local path = dir .. "/" .. jb[1]
    local tmp = path .. ".tmp54"
    local h = io.open(tmp, "wb")
    if h then
      local okW = h:write(jb[2])
      local okC = h:close()
      if okW and okC then
        os.remove(path)
        if os.rename(tmp, path) then return true end
      end
      os.remove(tmp)
    end
  end -- story55
  return pcall(love.filesystem.write, jb[1], jb[2])
end
local quit = false
while not quit do
  local job = inq:demand()
  if job == "quit" then break end
  -- story54: every job already queued is taken too; a file queued twice is written once, with its newest bytes
  local batch, last = { job }, { [job[1]] = 1 }
  while true do
    local j = inq:pop()
    if not j then break end
    if j == "quit" then quit = true; break end
    batch[#batch + 1] = j; last[j[1]] = #batch
  end
  for i, jb in ipairs(batch) do
    if last[jb[1]] == i then
      local ok, err = put(jb)
      outq:push({ jb[3], ok and true or false, (not ok) and tostring(err) or nil })
    else
      outq:push({ jb[3], true, nil, true }) -- story54: superseded by a newer copy in the same batch
    end
  end
end
]==]

local state = { thread = nil, sent = 0, done = 0, deferring = 0, origWrite = nil, active = false, pend = {} } -- r43: active; story54: pend = queued bytes by name
M.stats.coalesced = 0 -- story54

-- story54: an acknowledged job's bytes leave the pending map (unless a newer copy is queued)
local function acked(r)
  if r[4] then M.stats.coalesced = M.stats.coalesced + 1 end
  for name, p in pairs(state.pend) do if p.n <= (r[1] or 0) then state.pend[name] = nil end end
end
-- story54: the newest queued bytes of a save file not yet on disk (nil = the disk copy is current)
function M.queued(name)
  local p = state.pend[name]
  return p and p.data or nil
end
M._state = state

local function canThread()
  return love and love.thread and love.thread.newThread and love.filesystem and true or false
end

local rescue -- cpsavemail1: (below) the worker gone with writes not acknowledged: they are written here instead of dropped
local function alive(th) return th and (not th.isRunning or th:isRunning()) and true or false end -- cpsavemail1 (a thread object without isRunning: assumed alive)

local function drain()
  if not state.thread then return end
  local out = love.thread.getChannel(OUT)
  while true do
    local r = out:pop()
    if not r then break end
    state.done = state.done + 1
    M.stats.written = M.stats.written + 1
    if not r[2] then M.stats.lastError = r[3] end
    acked(r) -- story54
  end
  local err = state.thread:getError()
  if err then M.stats.threadErrors = M.stats.threadErrors + 1; M.stats.lastError = err; state.thread = nil end
  -- cpsavemail1: a worker that errored or ended (or never ran) acknowledges nothing more: its queued saves land here
  if state.sent > state.done and (err or not alive(state.thread)) then rescue(err and "thread error" or "worker not running") end -- cpsavemail1
end

function M.pending()
  drain()
  return state.sent - state.done
end

-- wait for every queued write (capped); returns true when none is left
function M.flush(timeout)
  if not state.thread or state.sent == state.done then drain(); return state.sent == state.done end
  M.stats.flushes = M.stats.flushes + 1
  local out = love.thread.getChannel(OUT)
  local t0 = love.timer and love.timer.getTime() or os.clock()
  timeout = timeout or M.FLUSH_TIMEOUT
  while state.sent > state.done do
    local r = out:demand(0.25)
    if r then
      state.done = state.done + 1
      M.stats.written = M.stats.written + 1
      if not r[2] then M.stats.lastError = r[3] end
      acked(r) -- story54
    elseif state.thread and (state.thread:getError() or not alive(state.thread)) then -- cpsavemail1: (+ a worker that ended)
      drain() -- cpsavemail1: the last acks, then rescue() writes what is left (was: state.done = state.sent; state.pend = {} - dropped)
    end
    local now = love.timer and love.timer.getTime() or os.clock()
    if now - t0 > timeout then return false end
  end
  return true
end

-- story54: the save folder for the worker's plain io.* writes, once proven: a save file PhysFS finds there
M.FAST_IO = true
M.SAFE_SYNC = true -- story55
M.SAFE_OPTS = nil -- story55: test hook only (stepDelay / forceBak / progress for the kill test); nil in the game
local function fastDir(name)
  if not M.FAST_IO then return nil end
  if state.fastDir == nil and love.filesystem.getSaveDirectory and love.filesystem.getRealDirectory then
    local okD, d = pcall(love.filesystem.getSaveDirectory)
    local okR, r = pcall(love.filesystem.getRealDirectory, name)
    if okD and okR and type(d) == "string" and d ~= "" and r == d then state.fastDir = d
    elseif okR and r ~= nil then state.fastDir = false end -- found somewhere else: never
  end
  return state.fastDir or nil
end
M.fastDir = function() return state.fastDir end

local function start()
  if state.thread then return true end
  if not canThread() then return false end
  local ok, th = pcall(love.thread.newThread, M.WORKER)
  if not ok or not th then return false end
  th:start()
  state.thread = th
  return true
end

-- the write hook: queued while deferring (save files only), else synchronous after a flush
local function write(name, data, ...)
  if not state.active then return state.origWrite(name, data, ...) end -- r43: outside Colosseum's field: straight through
  if state.deferring > 0 and type(name) == "string" and name:sub(1, #M.PREFIX) == M.PREFIX and (type(data) == "string") and start() then
    local orig = name -- story54
    local P = package.loaded["src.colosseum.plus.PlusSave"] -- r43: the + slot's path (idempotent)
    if type(P) == "table" and P.map then name = P.map(name) end
    state.sent = state.sent + 1
    M.stats.queued = M.stats.queued + 1
    local dirQ = fastDir(orig) -- cpsavemail1: (once; the rescue writes where the worker would have)
    state.pend[name] = { data = data, n = state.sent, name = name, dir = dirQ } -- story54; cpsavemail1: + name / dir (rescue)
    if orig ~= name then state.pend[orig] = state.pend[name] end -- story54: readers ask by the unmapped name
    love.thread.getChannel(IN):push({ name, data, state.sent, dirQ, M.SAFE_OPTS }) -- story54: + the proven save folder; story55: test opts (nil in the game)
    return true
  end
  -- a save file written later on the main thread waits for the queued copies (other files need not)
  if state.sent > state.done and type(name) == "string" and name:sub(1, #M.PREFIX) == M.PREFIX then M.flush() end
  M.stats.sync = M.stats.sync + 1
  -- story55: a save file written on the main thread goes through the same crash-safe write (proven save folder only)
  if M.SAFE_SYNC and type(name) == "string" and name:sub(1, #M.PREFIX) == M.PREFIX and type(data) == "string" and select("#", ...) == 0 then
    local orig = name
    local P = package.loaded["src.colosseum.plus.PlusSave"]
    if type(P) == "table" and P.map then name = P.map(name) end
    local dir = fastDir(orig)
    local okSW, SW = pcall(require, "src.colosseum.field.SafeWrite55")
    if dir and okSW and type(SW) == "table" then
      local t0 = love.timer and love.timer.getTime() or os.clock() -- story56: the main-thread write's time (measured)
      local okP, r, why = pcall(SW.put, dir, name, data)
      do local ms = ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000; local s = M.stats; s.syncMs = (s.syncMs or 0) + ms; s.syncMax = math.max(s.syncMax or 0, ms); s.syncN = (s.syncN or 0) + 1 end -- story56
      if okP and r then M.stats.safeSync = (M.stats.safeSync or 0) + 1; return true end
      if okP then okP, r, why = pcall(SW.put, dir, name, data); if okP and r then M.stats.safeSync = (M.stats.safeSync or 0) + 1; return true end end -- story56: once more
      if okP and SW.exists(dir .. "/" .. name) then M.stats.lastError = "safe write failed: " .. tostring(why) .. " (old save kept)"; return false end -- story56: no in-place PhysFS write over a save
    end
    return state.origWrite(orig, data)
  end
  return state.origWrite(name, data, ...)
end

-- cpsavemail1: THE WORKER IS GONE (a thread error, a worker that ended or never ran - e.g. a platform / harness whose
-- threads do not run) while writes are queued. Before, those saves were DROPPED (flush: state.done = state.sent; stop:
-- state.pend = {}). Now the newest queued bytes of each file are written here on the main thread, in queue order, the way
-- the worker writes them (SafeWrite55's crash-safe swap into the proven save folder; never PhysFS's in-place write over
-- a save that is there); the in-channel is cleared so no later worker writes those older copies again.
M.stats.rescued = 0 -- cpsavemail1
rescue = function(why) -- cpsavemail1
  local list, seen = {}, {}
  for _, p in pairs(state.pend) do if not seen[p] then seen[p] = true; list[#list + 1] = p end end
  table.sort(list, function(a, b) return a.n < b.n end)
  pcall(function() love.thread.getChannel(IN):clear() end)
  state.thread = nil; state.done = state.sent; state.pend = {}
  local okSW, SW = pcall(require, "src.colosseum.field.SafeWrite55")
  if not okSW or type(SW) ~= "table" or not SW.put then SW = nil end
  local bad = 0
  for _, p in ipairs(list) do
    local ok = false
    if p.dir and SW then
      local okP, r = pcall(SW.put, p.dir, p.name, p.data)
      if not (okP and r) then okP, r = pcall(SW.put, p.dir, p.name, p.data) end
      ok = okP and r == true
      if not ok and SW.exists and SW.exists(p.dir .. "/" .. p.name) then p.keep = true end -- the old save stays
    end
    if not ok and not p.keep then
      local w = state.origWrite or (love and love.filesystem and love.filesystem.write)
      local okW, r = pcall(w, p.name, p.data)
      ok = okW and r ~= false
    end
    if not ok then bad = bad + 1; M.stats.lastError = "rescue write failed: " .. tostring(p.name) end
  end
  M.stats.rescued = M.stats.rescued + #list
  M.stats.lastRescue = tostring(why) .. " (" .. #list .. " file(s), " .. bad .. " failed)"
  pcall(function() require("src.core.Logger").info("colosseum save queue: %s", M.stats.lastRescue) end)
  return bad == 0
end -- cpsavemail1

function M.installWrite()
  if state.origWrite or not (love and love.filesystem and love.filesystem.write) then return end
  state.origWrite = love.filesystem.write
  love.filesystem.write = write
end

-- r43: the hook is live only while Colosseum's field runs
function M.activate()
  M.installWrite()
  if state.origWrite then state.active = true end
end
function M.active() return state.active end
-- queued writes out, then pass-through; the hook leaves love.filesystem when it is still the outermost
function M.deactivate()
  M.flush()
  state.active = false
  if state.origWrite and love and love.filesystem and love.filesystem.write == write then
    love.filesystem.write = state.origWrite
    state.origWrite = nil
  end
end

-- run fn with the save files' writes queued
function M.deferred(fn, ...)
  M.activate() -- r43
  state.deferring = state.deferring + 1
  local r = { pcall(fn, ...) }
  state.deferring = state.deferring - 1
  if not r[1] then error(r[2], 0) end
  return unpack(r, 2)
end

-- story56: the worker ends after the jobs already queued and is waited for (the process quit: LOVE does not wait for
-- a running thread, its writes would be cut - field/QuitFlush56); true when it is gone
function M.stop(timeout) -- story56
  local th = state.thread -- story56
  if not th then return true end -- story56
  love.thread.getChannel(IN):push("quit") -- story56
  local t0, lim = love.timer and love.timer.getTime() or os.clock(), timeout or 120 -- story56
  while th:isRunning() do -- story56
    if (love.timer and love.timer.getTime() or os.clock()) - t0 > lim then return false end -- story56
    if love.timer then love.timer.sleep(0.01) end -- story56
  end -- story56
  drain() -- story56
  state.thread = nil; state.done = state.sent; state.pend = {} -- story56: (a later write starts a new worker)
  return true -- story56
end -- story56

-- the field's pieces: the room-entry save deferred; the field's quit flushes
function M.install(scripts)
  if not (scripts and scripts.f) or rawget(scripts, "_sq42") then return end
  rawset(scripts, "_sq42", true)
  M.activate() -- r43: was installWrite (process-wide)
  local after = scripts.afterLoad
  scripts.afterLoad = function(self, ...) return M.deferred(after, self, ...) end
  local f = scripts.f
  local oQuit = f.quit
  if oQuit then
    f.quit = function(self, ...)
      M.deactivate() -- r43: flush + hook off (was flush)
      return oQuit(self, ...)
    end
  end
  local oUpdate = scripts.update
  if oUpdate then
    scripts.update = function(self, ...)
      drain()
      return oUpdate(self, ...)
    end
  end
end

return M
