-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE DISK CACHE OF RUN-TIME SURFACE MAPS (graphics round 6).
--
-- GfxHeight builds a surface map (slope + height) on the GPU the first time a
-- texture is drawn in the next-gen mode: 25 - 50 ms per room, spread over the
-- first frames. This module keeps the built maps in the game's own cache
-- folder (where the import put everything else: the save folder, the portable
-- folder or the launcher's custom data folder - never the repo):
--
--   <cache>/colosseum/gfxmaps/<texture hash>_<w>x<h>_<flags>_<version>.png
--   <cache>/colosseum/gfxmaps/index.lua   { version, entries[key] = { bytes, light, dark, tiled, share } }
--
-- The maps are derived at run time from the player's own disc textures, like
-- the rest of the cache. PNG encoding and decoding run in one LOVE thread; the
-- main thread only reads / writes the bytes and uploads the image. The key
-- carries the map code's version and the settings that change a map (vote,
-- denoise, kind), so a stale map is never used. SURFACE MAP CACHE = CLEAR NOW
-- deletes every file listed in the index.

local MCache = {}

MCache.DIR = "gfxmaps/"
MCache.VERSION = 2
MCache.MAX_PENDING = 6
MCache.hashOf = setmetatable({}, { __mode = "k" }) -- img -> texture hash (TexCache)
MCache.stats = { loads = 0, saves = 0, loadMs = 0, saveMs = 0, errors = 0 }

local indexes = setmetatable({}, { __mode = "k" }) -- cache object -> index
local jobs = {}
local pending = 0
local thread, inCh, outCh
local dirty = setmetatable({}, { __mode = "k" })
local lastIndexWrite = 0

-- ---- index (pure parts: tests) -------------------------------------------------------------------
function MCache.emptyIndex() return { version = MCache.VERSION, entries = {} } end

function MCache.serialize(idx)
  local out = { ("return { version = %d, entries = {"):format(MCache.VERSION) }
  local keys = {}
  for k in pairs(idx.entries or {}) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local e = idx.entries[k]
    out[#out + 1] = ("  [%q] = { bytes = %d, voted = %s, light = %s, dark = %s, tiled = %s, share = %.4f },"):format(
      k, math.floor(e.bytes or 0), tostring(e.voted == true), tostring(e.light == true), tostring(e.dark == true), tostring(e.tiled ~= false), e.share or 0)
  end
  out[#out + 1] = "} }"
  return table.concat(out, "\n") .. "\n"
end

function MCache.deserialize(text)
  if type(text) ~= "string" or text == "" then return nil end
  local fn = (loadstring or load)(text, "=gfxmaps_index", "t", {})
  if not fn then return nil end
  if setfenv then setfenv(fn, {}) end
  local ok, t = pcall(fn)
  if not ok or type(t) ~= "table" or t.version ~= MCache.VERSION or type(t.entries) ~= "table" then return nil end
  return t
end

function MCache.totals(idx)
  local n, bytes = 0, 0
  for _, e in pairs(idx and idx.entries or {}) do n = n + 1; bytes = bytes + (e.bytes or 0) end
  return n, bytes
end

-- ---- the cache object ------------------------------------------------------------------------------
function MCache.cacheFor(owner)
  local c = type(owner) == "table" and (owner.cache or (type(owner.f) == "table" and owner.f.cache)) or nil
  if c then MCache.lastCache = c end
  return c or MCache.lastCache
end

function MCache.index(cache)
  if not cache then return nil end
  local idx = indexes[cache]
  if idx then return idx end
  local ok, text = pcall(cache.read, cache, MCache.DIR .. "index.lua")
  idx = (ok and MCache.deserialize(text)) or MCache.emptyIndex()
  indexes[cache] = idx
  return idx
end

local function mkdirFor(cache)
  if cache.root then
    local okF, CacheFs = pcall(require, "src.import.CacheFs")
    if okF and CacheFs.mkdirReal then
      pcall(CacheFs.mkdirReal, cache.root .. "/" .. (cache.prefix or "colosseum/") .. MCache.DIR)
      pcall(CacheFs.mkdirReal, (cache.root .. "/" .. (cache.prefix or "colosseum/") .. MCache.DIR):gsub("/", package.config:sub(1, 1)))
    end
  end
end

local function writeFile(cache, rel, data)
  local ok, r = pcall(cache.write, cache, rel, data)
  if ok and r then return true end
  mkdirFor(cache)
  ok, r = pcall(cache.write, cache, rel, data)
  return ok and r and true or false
end

local function removeFile(cache, rel)
  if cache.root then os.remove(cache.root .. "/" .. (cache.prefix or "colosseum/") .. rel); return end
  pcall(function() cache:with(function(C) C.remove(rel) end) end)
end

function MCache.flushIndex(cache, force)
  if not cache or not dirty[cache] then return end
  local t = love and love.timer and love.timer.getTime() or os.time()
  if not force and t - lastIndexWrite < 1.0 then return end
  lastIndexWrite = t
  dirty[cache] = nil
  writeFile(cache, MCache.DIR .. "index.lua", MCache.serialize(MCache.index(cache)))
end

-- ---- the worker thread ----------------------------------------------------------------------------
MCache.THREAD = [[
require("love.image")
require("love.data")
local inCh, outCh = ...
while true do
  local job = inCh:demand()
  if job == "quit" then break end
  if type(job) == "table" then
    if job.op == "encode" then
      local ok, fd = pcall(function() return job.data:encode("png") end)
      if ok and fd then outCh:push({ op = "encoded", key = job.key, bytes = fd:getString() })
      else outCh:push({ op = "error", key = job.key, err = tostring(fd) }) end
      pcall(function() job.data:release() end)
    elseif job.op == "decode" then
      if not job.bytes then -- droid603: the thread reads the file (a cold read held the main thread 0.1 - 0.5 s)
        if job.path then local fh = io.open(job.path, "rb"); if fh then job.bytes = fh:read("*a"); fh:close() end end
        if job.lfs then require("love.filesystem"); local s = love.filesystem.read(job.lfs); job.bytes = type(s) == "string" and s or nil end
      end
      local ok, d = pcall(function() return love.image.newImageData(love.data.newByteData(job.bytes)) end)
      if not job.bytes then outCh:push({ op = "noread", key = job.key }) -- droid603: the main thread reads it (a packed cache)
      elseif ok and d then outCh:push({ op = "decoded", key = job.key, data = d })
      else outCh:push({ op = "error", key = job.key, err = tostring(d) }) end
    end
  end
end
]]

local function worker()
  if thread then return true end
  local ok, e = pcall(function()
    inCh = love.thread.newChannel()
    outCh = love.thread.newChannel()
    thread = love.thread.newThread(MCache.THREAD)
    thread:start(inCh, outCh)
  end)
  if not ok then MCache.lastError = tostring(e); thread = nil; return false end
  return true
end

function MCache.shutdown()
  if thread and inCh then inCh:push("quit") end
  thread = nil
end

MCache.THREAD_READ = true -- droid603: false = the file read on the main thread, as before
-- start loading a map; onDone(image, meta) / onFail() come from poll().
-- Returns false when the cache has no such map.
function MCache.load(owner, key, onDone, onFail)
  local cache = MCache.cacheFor(owner)
  local idx = cache and MCache.index(cache)
  local e = idx and idx.entries[key]
  if not e or not worker() then return false end
  local w63 = MCache.THREAD_READ and require("src.colosseum.tex.TexAhead63").where(cache, MCache.DIR .. key .. ".png") -- droid603
  if w63 then
    jobs[key] = { op = "load", thread = true, onDone = onDone, onFail = onFail, meta = { vote = e.voted and { light = e.light, dark = e.dark, tiled = e.tiled, share = e.share } or nil }, cache = cache }
    inCh:push({ op = "decode", key = key, path = w63.path, lfs = w63.lfs })
    return true
  end
  local t0 = love.timer.getTime()
  local ok, bytes = pcall(cache.read, cache, MCache.DIR .. key .. ".png")
  MCache.stats.loadMs = MCache.stats.loadMs + (love.timer.getTime() - t0) * 1000
  if not ok or type(bytes) ~= "string" or #bytes < 8 then
    idx.entries[key] = nil
    dirty[cache] = true
    return false
  end
  jobs[key] = { op = "load", onDone = onDone, onFail = onFail, meta = { vote = e.voted and { light = e.light, dark = e.dark, tiled = e.tiled, share = e.share } or nil }, cache = cache }
  inCh:push({ op = "decode", key = key, bytes = bytes })
  return true
end

-- keep a freshly built map (rec from GfxHeight.build)
function MCache.save(owner, key, rec)
  local cache = MCache.cacheFor(owner)
  if not cache or pending >= MCache.MAX_PENDING or jobs[key] or not worker() then return false end
  local t0 = love.timer.getTime()
  local ok, data = pcall(function() return rec.map:newImageData() end)
  MCache.stats.saveMs = MCache.stats.saveMs + (love.timer.getTime() - t0) * 1000
  if not ok or not data then MCache.lastError = tostring(data); return false end
  pending = pending + 1
  jobs[key] = { op = "save", cache = cache, vote = rec.vote }
  inCh:push({ op = "encode", key = key, data = data })
  return true
end

-- cpqmem1: a quit to the launcher - the loads' callbacks (they keep the quit game's field through GfxHeight's queue job)
-- let go; poll() runs only in a Colosseum frame, so they would wait for the next launch. Saves keep going.
function MCache.forgetLoads()
  local n = 0
  for _, j in pairs(jobs) do if j.op == "load" and (j.onDone or j.onFail) then j.onDone, j.onFail = nil, nil; n = n + 1 end end
  return n
end

-- results from the worker (each frame, from GfxHeight.update)
function MCache.poll()
  if not outCh then return end
  for _ = 1, 16 do
    local r = outCh:pop()
    if not r then break end
    local j = jobs[r.key]
    jobs[r.key] = nil
    if r.op == "decoded" and j then
      local okI, image = pcall(love.graphics.newImage, r.data, { mipmaps = true, dpiscale = 1 })
      pcall(r.data.release, r.data)
      if okI and image then
        MCache.stats.loads = MCache.stats.loads + 1
        pcall(j.onDone, image, j.meta)
      else
        MCache.stats.errors = MCache.stats.errors + 1
        if j.onFail then pcall(j.onFail) end
      end
    elseif r.op == "encoded" and j then
      pending = math.max(0, pending - 1)
      if writeFile(j.cache, MCache.DIR .. r.key .. ".png", r.bytes) then
        local idx = MCache.index(j.cache)
        local v = j.vote or {}
        idx.entries[r.key] = { bytes = #r.bytes, voted = j.vote ~= nil, light = v.light, dark = v.dark, tiled = v.tiled, share = v.share }
        dirty[j.cache] = true
        MCache.stats.saves = MCache.stats.saves + 1
      else
        MCache.stats.errors = MCache.stats.errors + 1
      end
    elseif r.op == "noread" and j then -- droid603: load()'s own read, one frame later
      local okR, bytes = pcall(j.cache.read, j.cache, MCache.DIR .. r.key .. ".png")
      if okR and type(bytes) == "string" and #bytes >= 8 then jobs[r.key] = j; inCh:push({ op = "decode", key = r.key, bytes = bytes })
      else
        MCache.index(j.cache).entries[r.key] = nil
        dirty[j.cache] = true
        if j.onFail then pcall(j.onFail) end
      end
    elseif r.op == "error" then
      MCache.stats.errors = MCache.stats.errors + 1
      MCache.lastError = r.err
      if j and j.op == "save" then pending = math.max(0, pending - 1) end
      if j and j.onFail then pcall(j.onFail) end
    end
  end
  for c in pairs(dirty) do MCache.flushIndex(c) end
end

-- size on disk of the maps (the last cache seen, or the one given)
function MCache.size(cache)
  cache = cache or MCache.lastCache
  if not cache then
    local okC, Cache = pcall(require, "src.colosseum.ColosseumCache")
    if okC and Cache.open then
      local okO, c = pcall(Cache.open)
      if okO and c then cache = c; MCache.lastCache = c end
    end
  end
  if not cache then return nil end
  return MCache.totals(MCache.index(cache))
end

function MCache.clear(cache)
  cache = cache or MCache.lastCache
  if not cache then return 0 end
  local idx = MCache.index(cache)
  local n = 0
  for key in pairs(idx.entries) do removeFile(cache, MCache.DIR .. key .. ".png"); n = n + 1 end
  idx.entries = {}
  dirty[cache] = true
  MCache.flushIndex(cache, true)
  return n
end

-- ---- install: texture hashes (TexCache.get) and the settings' actions ----------------------------
function MCache.install()
  if MCache.installed then return true end
  MCache.installed = true
  local okT, TC = pcall(require, "src.colosseum.render.TexCache")
  if okT and TC and TC.get then
    local oGet = TC.get
    TC.get = function(self, hash, ...)
      local img = oGet(self, hash, ...)
      if img and hash then MCache.hashOf[img] = hash end
      return img
    end
  end
  local okS, GS = pcall(require, "src.colosseum.GfxSettings")
  if okS and GS.onChange then
    GS.onChange(function(id)
      if id == "ngMapCache" and GS.get(GS.doc(), "ngMapCache") == "clear" then
        local n = MCache.clear()
        MCache.lastCleared = n
        GS.change("ngMapCache", "on")
      elseif id == "ngMapVote" or id == "ngMapDenoise" then
        local H = package.loaded["src.colosseum.render.gfx.GfxHeight"]
        if H then H.releaseAll() end
        local MC = package.loaded["src.colosseum.render.gfx.GfxMatClass"]
        if MC then MC.forget() end
      end
    end)
  end
  return true
end

return MCache
