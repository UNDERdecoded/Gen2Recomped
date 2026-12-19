-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 54: THE FIELD SAVE'S DISK WRITES LEAVE THE MAIN THREAD.
--
-- ROAD round 4 measured the port's own field save (SaveRules43 -> FieldShop.save
-- and its wrappers: the field state, field22, the box, the PC, mail) freezing
-- the frame 14-19 s on a busy disk: every file is a synced
-- love.filesystem.write. Round 42's SaveQueue42 already sent the ROOM-ENTRY
-- save's writes to a worker thread; every other save (after a battle, a
-- purchase, a heal, a gift, the held save, the PC's SAVE, native 223) still
-- wrote on the main thread.
--
-- Here every save that goes through SaveRules43's wrapper runs inside
-- SaveQueue42.deferred: the save files' bytes are built on the main thread
-- exactly as before (the same serializers, the same order) and pushed to the
-- one worker, which writes them in order. Ordering rules (SaveQueue42):
--   * a save file written later on the main thread first waits for the queue;
--   * the field's quit flushes the queue (SaveQueue42.deactivate);
--   * new here: READING a save file ("colosseum_" names) while its write is
--     queued returns the queued bytes (what the disk is about to hold);
--     getInfo sees it; removing one (or a read into a Data object) first waits
--     for the queue. Nothing ever reads an older copy than the one last saved.
--   * SaveQueue42's worker now writes a file queued several times once, with
--     its newest bytes (a busy disk behind several saves).
-- Without love.thread (tests, odd builds) SaveQueue42 writes synchronously.
--
-- No game data here.

local M = {}
M.ENABLED = true
M.PREFIX = "colosseum_"
M.stats = { deferred = 0, sync = 0, readFlushes = 0, lastMs = nil, maxMs = 0, sumMs = 0, calls = 0 }

local function now()
  return (love and love.timer and love.timer.getTime) and love.timer.getTime() or os.clock()
end

local function SQ()
  local ok, q = pcall(require, "src.colosseum.field.SaveQueue42")
  return ok and q or nil
end

-- reads / getInfo / remove of a save file: a read gets the newest QUEUED bytes (what the disk will hold; no wait),
-- getInfo sees a queued file as present, anything else (a remove, a read into a Data object) waits for the queue
local hooked = nil
local function saveName(name)
  return type(name) == "string" and name:sub(1, #M.PREFIX) == M.PREFIX
end
local function queue() local q = package.loaded["src.colosseum.field.SaveQueue42"]; return type(q) == "table" and q or nil end
local function guard(name)
  if not saveName(name) then return end
  local q = queue()
  if q and q.pending and q.pending() > 0 and (not q.queued or q.queued(name) ~= nil) then -- only this file's own queued copy matters
    M.stats.readFlushes = M.stats.readFlushes + 1
    M.stats.lastRead = name
    local t0 = now()
    q.flush()
    M.stats.readWaitMs = (M.stats.readWaitMs or 0) + (now() - t0) * 1000
  end
end
local function queuedBytes(name)
  if not saveName(name) then return nil end
  local q = queue()
  if q and q.pending and q.queued and q.pending() > 0 then return q.queued(name) end
  return nil
end

function M.hookReads()
  if hooked or not (love and love.filesystem and love.filesystem.read) then return end
  local fs = love.filesystem
  -- story60 (FRONT r13: a quit crash "attempt to index upvalue 'hooked'"): each hook's wrappers close over their
  -- OWN originals (o) and an inert flag, never the module upvalue - a wrapper that other wrappers sit on top of
  -- stays in their chain after unhookReads and must keep passing calls through
  local o = { read = fs.read, getInfo = fs.getInfo, remove = fs.remove, inert = false }
  hooked = o
  local w = {}
  w.read = function(a, b, ...)
    if o.inert then return o.read(a, b, ...) end
    if a == "string" or a == "data" then guard(b); return o.read(a, b, ...) end
    local data = b == nil and queuedBytes(a)
    if data then M.stats.queuedReads = (M.stats.queuedReads or 0) + 1; return data, #data end
    guard(a) -- (a size limit with queued bytes: wait for the write)
    return o.read(a, b, ...)
  end
  if o.getInfo then w.getInfo = function(name, ...)
    local info = o.getInfo(name, ...)
    if o.inert then return info end
    if info == nil and queuedBytes(name) and select("#", ...) == 0 then return { type = "file", size = #queuedBytes(name), modtime = os.time() } end
    return info
  end end
  if o.remove then w.remove = function(name, ...) if not o.inert then guard(name) end; return o.remove(name, ...) end end
  o.w = w
  fs.read = w.read
  if w.getInfo then fs.getInfo = w.getInfo end
  if w.remove then fs.remove = w.remove end
end

-- out again: restored where this hook is still the outermost; a wrapper buried under later ones turns inert
-- (passes straight through) instead of losing what it closes over
function M.unhookReads()
  local o = hooked
  if not o then return end
  local fs, w = love and love.filesystem, o.w
  o.inert = true
  if fs and w then
    if fs.read == w.read then fs.read = o.read end
    if w.getInfo and fs.getInfo == w.getInfo then fs.getInfo = o.getInfo end
    if w.remove and fs.remove == w.remove then fs.remove = o.remove end
  end
  hooked = nil
end

local function wrapDeactivate(q)
  if q._sa54 then return end
  q._sa54 = true
  local o = q.deactivate
  q.deactivate = function(...)
    local r = { pcall(o, ...) }
    M.unhookReads()
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2)
  end
end

-- the save (fn(self, ...)) with its save-file writes queued; returns what fn returns
function M.run(fn, self, ...)
  local t0 = now()
  local q = M.ENABLED and SQ() or nil
  local r
  if q and q.active and q.active() and q.deferred then
    wrapDeactivate(q)
    M.hookReads()
    M.stats.deferred = M.stats.deferred + 1
    r = { q.deferred(fn, self, ...) }
  else
    M.stats.sync = M.stats.sync + 1
    r = { fn(self, ...) }
  end
  local ms = (now() - t0) * 1000
  M.stats.lastMs, M.stats.calls, M.stats.sumMs = ms, M.stats.calls + 1, M.stats.sumMs + ms
  if ms > M.stats.maxMs then M.stats.maxMs = ms end
  return unpack(r)
end

return M
