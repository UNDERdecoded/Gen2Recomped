-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- IMPORT SPEED (round 1): what makes the Colosseum import faster without
-- changing a byte it writes. ColosseumImport.run calls in here from single
-- "-- speed" lines; nothing in this file decides WHAT is written.
--
--   begin(imp)          once, after the disc opened: the archive sizes for the
--                       progress weights, the write thread, the ETA clock
--   archive(imp, fs)    each .fsys as it is parsed: decoded entries are kept
--                       (up to MEMO_BYTES) so the ~30 collectors that read
--                       the same entry decode its LZSS once, not 2-5 times
--   fullCollect(imp, i) whether to run a full GC after archive i: when the heap
--                       is big (was: every 8 archives, ~10% of the CPU time)
--   drain(imp)          before the index: every queued file is on disk (or
--                       the import fails here, naming the file), and later
--                       writes (index, stamp) go the ordinary synchronous way
--   stop(imp)           on close / failure: the write thread is told to end
--
-- THE WRITE THREAD. A write is a memcpy into a love.thread channel; the
-- thread does the open / write / close through the same CacheFs.write (same
-- root, prefix and bulk-write road). Converting and writing overlap, which is
-- most of the gain on a busy hard disk. In-flight bytes are capped (phones:
-- less), so a slow card never lets the queue eat the heap. Only used where the
-- import writes loose files through CacheFs itself (the launcher's worker:
-- bulkWrites on, no injected writer, no PS5 pack) -- everything else keeps the
-- synchronous path, as do tests.
--
-- PROGRESS. The archive loop's fraction is weighted by archive bytes (a
-- Pokemon archive is ten room archives' work) plus the finishing steps, and
-- each update carries a detail line: what is being done, how far, and an ETA
-- from the measured rate. The movie copy (~170 MB) says so while it runs.

local Speed = {}

Speed.MEMO_BYTES = 48 * 1048576   -- decoded entries kept per archive
Speed.MEMO_ENTRY = 24 * 1048576   -- larger entries are never kept
Speed.GC_MB = 128                 -- full collect (checked every archive) only above this heap (MB)
Speed.GC_MB_MOBILE = 96
Speed.INFLIGHT = 96 * 1048576     -- queued, unwritten bytes (desktop)
Speed.INFLIGHT_MOBILE = 24 * 1048576
Speed.FINISH_WEIGHT = 0.06        -- share of the bar the finishing steps get
Speed.MOVIE_BYTES = 175 * 1048576 -- what the movie copy weighs (Front1Import)
Speed.debug = os.getenv and os.getenv("COLO_SPEED_DEBUG") == "1" -- adds the write thread's own timing to the wait line
Speed.WAIT_CAP = 200000           -- seconds of waiting for the write thread, at most (0.5 s waits)

local function now()
  if love and love.timer and love.timer.getTime then return love.timer.getTime() end
  return os.clock()
end

local function mobile()
  local ok, os_ = pcall(function() return love.system.getOS() end)
  return ok and (os_ == "Android" or os_ == "iOS" or os_ == "NX") -- tex r7: the Switch's homebrew heap is a phone's or less
end

-- ---- the memo ----------------------------------------------------------------
function Speed.archive(imp, fs)
  if type(fs) ~= "table" or (imp.opts and imp.opts.memo == false) then return end
  local base = getmetatable(fs) and getmetatable(fs).__index
  local read = base and base.read
  if type(read) ~= "function" then return end
  local memo, used = {}, 0
  fs.read = function(self, which, opts)
    if type(which) ~= "table" or opts ~= nil then return read(self, which, opts) end
    local hit = memo[which]
    if hit then
      local sp = imp._speed
      if sp then sp.memoHits = sp.memoHits + 1; sp.memoBytes = sp.memoBytes + #hit end
      return hit
    end
    local data, why = read(self, which, opts)
    if type(data) == "string" and #data <= Speed.MEMO_ENTRY and used + #data <= Speed.MEMO_BYTES then
      memo[which] = data
      used = used + #data
    end
    return data, why
  end
end

function Speed.fullCollect(imp, i)
  if imp.opts and imp.opts.gcEvery8 then return (i or 0) % 8 == 0 end
  local limit = (imp._speed and imp._speed.mobile) and Speed.GC_MB_MOBILE or Speed.GC_MB
  return collectgarbage("count") > limit * 1024
end

-- between archives the loop asks fullCollect; inside the long finishing steps
-- (the movie copy: 4 MiB strings) the writes ask this, at 1.5x the limit
function Speed.heapCheck(imp)
  local limit = (imp._speed and imp._speed.mobile) and Speed.GC_MB_MOBILE or Speed.GC_MB
  if collectgarbage("count") > limit * 1536 then collectgarbage("collect") end
end

-- ---- the write thread --------------------------------------------------------
local function threadPath()
  return "src/colosseum/import/WriteThread.lua"
end

local function startWriter(imp)
  if imp.writer or (imp.opts and imp.opts.asyncWrites == false) then return nil end
  if not (love and love.thread and love.thread.newThread and love.thread.newChannel) then return nil end
  if not (love.filesystem and love.filesystem.getInfo and love.filesystem.getInfo(threadPath(), "file")) then return nil end
  local okC, CacheFs = pcall(require, "src.import.CacheFs")
  if not okC or type(CacheFs) ~= "table" or not CacheFs.bulkWrites then return nil end
  if CacheFs.packActive and CacheFs.packActive() then return nil end
  local okR, root = pcall(CacheFs.root)
  if not okR then return nil end
  local inbox, acks = love.thread.newChannel(), love.thread.newChannel()
  local okT, th = pcall(love.thread.newThread, threadPath())
  if not okT or not th then return nil end
  local cfg = { prefix = CacheFs.prefix or "", bulk = true }
  if type(root) == "string" then cfg.root = root else cfg.noRoot = true end
  local okS = pcall(th.start, th, inbox, acks, package.path, cfg)
  if not okS then return nil end
  return { thread = th, inbox = inbox, acks = acks, inflight = 0, cap = mobile() and Speed.INFLIGHT_MOBILE or Speed.INFLIGHT }
end

-- read the write thread's answers; block = wait until in-flight <= limit
local function pump(imp, w, limit)
  local waits = 0
  while true do
    local a = w.acks:pop()
    while a do
      if a.err then
        w.failed = w.failed or ("could not write " .. tostring(a.rel) .. ": " .. tostring(a.err))
      elseif a.n then
        w.inflight = w.inflight - a.n
        w.acked = (w.acked or 0) + a.n
        w.files = (w.files or 0) + 1
        w.seconds = (w.seconds or 0) + (a.t or 0)
      elseif a.done then
        w.ended = true
      end
      a = w.acks:pop()
    end
    if w.failed then
      Speed.stop(imp)
      error(w.failed, 0)
    end
    if limit == nil or w.inflight <= limit then return end
    if w.ended or not w.thread:isRunning() then
      local terr = w.thread:getError()
      -- a last look: the thread may have answered just before it ended
      a = w.acks:pop()
      if a then w.acks:push(a)
      else
        imp._speed.writer = nil
        error("the cache writer stopped: " .. tostring(terr or "no answer"), 0)
      end
    end
    waits = waits + 1
    if waits > Speed.WAIT_CAP * 2 then
      imp._speed.writer = nil
      error("the cache writer did not answer (gave up after " .. Speed.WAIT_CAP .. " s)", 0)
    end
    Speed.waitNote(imp, w)
    local d = w.acks:demand(0.5)
    if d then w.acks:push(d) end
  end
end

local function asyncWrite(self, rel, data)
  local sp = self._speed
  local w = sp and sp.writer
  if not w then return getmetatable(self).__index._write(self, rel, data) end
  pump(self, w, nil)
  if w.ended or not w.thread:isRunning() then
    pump(self, w, nil)
    if w.inflight > 0 then
      -- it ended with files unwritten (crashed): never a silent gap in the cache
      sp.writer = nil
      error("the cache writer stopped: " .. tostring(w.thread:getError() or "files left unwritten"), 0)
    end
    -- the thread went idle and ended: the rest goes the ordinary way
    sp.writer = nil
    return getmetatable(self).__index._write(self, rel, data)
  end
  w.inbox:push({ rel = rel, data = data })
  w.inflight = w.inflight + #data
  self.bytesWritten = (self.bytesWritten or 0) + #data
  self.filesWritten = (self.filesWritten or 0) + 1
  sp.asyncFiles = sp.asyncFiles + 1
  sp.asyncBytes = sp.asyncBytes + #data
  sp.writtenBytes = sp.writtenBytes + #data
  Speed.movieNote(self, rel, #data)
  if w.inflight > w.cap then pump(self, w, w.cap / 2) end
  Speed.heapCheck(self)
  return true
end

-- ---- progress ----------------------------------------------------------------
local function fmtTime(s)
  if s < 1 then return "a moment" end
  if s < 60 then return ("%d s"):format(math.floor(s + 0.5)) end
  local m = math.floor(s / 60 + 0.5)
  if m < 60 then return ("%d min"):format(m) end
  return ("%d h %02d min"):format(math.floor(m / 60), m % 60)
end
Speed.fmtTime = fmtTime

-- fraction done (0..1) of the archive loop after `done` archives in disc order
function Speed.loopFraction(sp, done)
  if not sp or not sp.cum or sp.total <= 0 then return nil end
  local b = sp.cum[math.max(0, math.min(done, #sp.cum))] or 0
  return (1 - Speed.FINISH_WEIGHT) * b / sp.total
end

-- an ETA from the measured rate; nil until there is a rate worth trusting
function Speed.eta(sp, frac, t)
  if not sp or not frac or frac <= 0.02 then return nil end
  local el = (t or now()) - sp.started
  if el < 3 then return nil end
  local left = el * (1 - frac) / frac
  -- smooth: never jump by more than a third at once (a big Pokemon archive)
  if sp.lastEta then left = math.max(sp.lastEta * 0.67, math.min(sp.lastEta * 1.5, left)) end
  sp.lastEta = left
  return left
end

local function progressDetail(sp, frac, label)
  local eta = Speed.eta(sp, frac)
  local line = label
  if eta then line = line .. " - about " .. fmtTime(eta) .. " left" end
  return line
end

-- what the bar shows: never backwards
local function show(self, frac, stage, i, n, detail)
  local sp = self._speed
  if sp.lastFrac and frac < sp.lastFrac then frac = sp.lastFrac end
  sp.lastFrac, sp.stage = frac, stage
  self.onProgress(frac * 1e6, 1e6, stage, i, n, detail)
end

-- the write thread is behind: say so while waiting for it
function Speed.waitNote(imp, w)
  local sp = imp._speed
  if not (sp and imp.onProgress) then return end
  local t = now()
  if t - (sp.lastNote or 0) < 0.5 then return end
  sp.lastNote = t
  local frac = sp.lastFrac or 0
  local q = w.inflight / 1048576
  local line = ("Saving converted files to the disk (%.0f MB still queued; a slow or busy disk)"):format(q)
  if Speed.debug then line = line .. (" [%d files in %.1f s]"):format(w.files or 0, w.seconds or 0) end
  show(imp, frac, sp.stage or "Converting models", 0, 1, line)
end

-- the archive loop's share, scaled by how far the write thread has got
local function withWrites(sp, frac)
  local w = sp.writer
  if not w or sp.asyncBytes <= 0 then return frac end
  return frac * (0.5 + 0.5 * math.min(1, (w.acked or 0) / sp.asyncBytes))
end

-- the loop's progress call, weighted + with a detail line
local function speedProgress(self, i, n, stage)
  local sp = self._speed
  if not (sp and self.onProgress) then return getmetatable(self).__index._progress(self, i, n, stage) end
  local frac
  if stage == "Converting models" and n == sp.count and i < n then
    frac = withWrites(sp, Speed.loopFraction(sp, i))
    sp.lastLoop = frac
    local label = ("Archive %d of %d (%.0f of %.0f MB read)"):format(i + 1, n,
      (sp.cum[i] or 0) / 1048576, sp.total / 1048576)
    sp.detail = progressDetail(sp, frac, label)
  elseif stage == "Writing index" then
    frac = 1 - 0.002
    sp.detail = "Writing the index"
  else
    frac = (i / math.max(1, n))
  end
  show(self, frac, stage, i, n, sp.detail)
end

-- the finishing steps (FieldImport.finish): progress from what is written
function Speed.movieNote(self, rel, bytes)
  local sp = self._speed
  if not (sp and sp.finishing and self.onProgress) then return end
  local isMovie = rel:find("/movies/", 1, true) ~= nil
  if isMovie then sp.movieDone = sp.movieDone + bytes end
  local t = now()
  if t - (sp.lastNote or 0) < 0.25 then return end
  sp.lastNote = t
  local f0 = 1 - Speed.FINISH_WEIGHT
  local mf = math.min(1, sp.movieDone / Speed.MOVIE_BYTES)
  local frac = f0 + Speed.FINISH_WEIGHT * (0.15 + 0.8 * mf)
  local line
  if isMovie then
    line = ("Copying the game's movies (%.0f of ~%.0f MB, a large copy)"):format(sp.movieDone / 1048576, Speed.MOVIE_BYTES / 1048576)
  else
    line = "Building the game's tables and menus"
  end
  show(self, frac, "Finishing", 0, 1, progressDetail(sp, frac, line))
end

-- the synchronous writes during the finishing steps report too
local function finishingWrite(self, rel, data)
  local ok = getmetatable(self).__index._write(self, rel, data)
  Speed.movieNote(self, rel, #data)
  Speed.heapCheck(self)
  return ok
end

-- ---- begin / drain / stop ------------------------------------------------------
-- archives: the loop's list in disc order (f.size each)
function Speed.begin(imp, archives)
  if type(imp) ~= "table" or imp._speed then return end
  local sp = { started = now(), memoHits = 0, memoBytes = 0, asyncFiles = 0, asyncBytes = 0,
    writtenBytes = 0, movieDone = 0, count = 0, total = 0, cum = { [0] = 0 }, mobile = mobile() }
  imp._speed = sp
  if type(archives) == "table" then
    local cap = imp.opts and imp.opts.maxArchives or #archives
    for i, f in ipairs(archives) do
      if i > cap then break end
      sp.total = sp.total + (tonumber(f.size) or 0)
      sp.cum[i] = sp.total
      sp.count = i
    end
    sp.count = #archives
  end
  imp._progress = speedProgress
  local okW, w = pcall(startWriter, imp)
  if okW and w then
    sp.writer = w
    imp._write = asyncWrite
  end
end

-- after the archive loop, before FieldImport.finish
function Speed.finishing(imp)
  local sp = imp and imp._speed
  if not sp then return end
  sp.finishing = true
  if not sp.writer and rawget(imp, "_write") == nil then imp._write = finishingWrite end
  if imp.onProgress then
    local f0 = 1 - Speed.FINISH_WEIGHT
    show(imp, withWrites(sp, f0), "Finishing", 0, 1, progressDetail(sp, withWrites(sp, f0), "Building the game's tables and menus"))
  end
end

function Speed.drain(imp)
  local sp = imp and imp._speed
  if not sp then return end
  sp.finishing = false
  local w = sp.writer
  if w then
    sp.stage = "Finishing"
    pump(imp, w, 0)
    w.inbox:push({ stop = true })
    sp.writer = nil
  end
  imp._write = nil -- the index + stamp: the ordinary path, after everything else
  if imp.stats then
    imp.speedStats = { memoHits = sp.memoHits, memoMB = math.floor(sp.memoBytes / 1048576 + 0.5),
      asyncFiles = sp.asyncFiles }
  end
end

function Speed.stop(imp)
  local sp = imp and imp._speed
  local w = sp and sp.writer
  if w then
    pcall(function() w.inbox:clear(); w.inbox:push({ stop = true }) end)
    sp.writer = nil
  end
end

return Speed
