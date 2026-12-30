-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WALKING POKeMON (FOLLOW round 2): A NEW SPECIES' MODEL WITHOUT A HITCH. FieldActor.model loads a model in one go on
-- the main thread: the .cmdl's lz4 and the .canm's zlib, every texture (on a GPU without DXT1 - most phones - and for
-- DXT1 with see-through texels each one is DECODED on the CPU in Lua), the mesh, the clips. FollowLoad spreads that:
--   1. the main thread reads the files from the cache (the cache object stays on the main thread);
--   2. a love.thread decompresses the .cmdl / .canm and decodes the textures to ImageData (TexCodec, TexAlpha18: the
--      same code and rules TexCache uses - quality, DXT support, the see-through test, the half-size level);
--   3. back on the main thread, one step a frame: the textures go to the GPU into the field's TexCache, the mesh is
--      built (CmdlMesh.fromBytes, its textures already cached), the clips parsed; the model lands in field.models
--      exactly as FieldActor.model would have made it, so FieldActor.model(f, rec) returns it at once.
-- No thread (a platform without love.thread, a test): the same steps run on the main thread, still one a frame.
--   FollowLoad.request(f, rec) -> job;  FollowLoad.ready(f, rec) -> the model or nil;  FollowLoad.tick(f) once a frame.
-- WILDMON (or anyone) can request a species' model ahead and spawn it when ready(). No disc data here.

local L = {}
L.stats = { jobs = 0, threaded = 0, sync = 0, steps = 0, tex = 0, texThread = 0, done = 0, failed = 0 }
L.jobs = {}          -- rec.file -> job
L.MAX_STEP_MS = 6    -- a step that would run longer waits for the next frame (soft: one step a frame anyway)
L.FORCE_SYNC = false -- tests / harness: no thread
L.cost = { lastMs = 0, maxStepMs = 0 }

local THREAD = [[
require("love.data"); require("love.image"); require("love.filesystem")
local inCh, outCh = ...
local ok0, Tex = pcall(require, "src.colosseum.TexCodec")
local okA, Alpha = pcall(require, "src.colosseum.render.TexAlpha18")
local Cmdl = require("src.colosseum.CmdlFormat")
local Canm = require("src.colosseum.CanmFormat")
local function decompress(s, kind)
  if type(s) ~= "string" then return nil end
  if kind == "cmdl" then return (Cmdl.decompress(s)) end
  return (Canm.decompress(s))
end
while true do
  local j = inCh:demand()
  if j == "quit" then break end
  local ok, err = pcall(function()
    -- a cache that is a plain folder: the thread reads the file itself (a cold disk read is the slow part)
    if j.path and not j.data then local fh = io.open(j.path, "rb"); if fh then j.data = fh:read("*a"); fh:close() end end
    -- the game's own cache (CacheFs: the save directory's tree) through love.filesystem, which threads share
    if j.lfs and not j.data then local okR, d = pcall(love.filesystem.read, j.lfs); if okR and type(d) == "string" then j.data = d end end
    if (j.path or j.lfs) and not j.data then error("noread") end
    if j.what == "bytes" then
      outCh:push({ id = j.id, what = "bytes", kind = j.kind, data = decompress(j.data, j.kind) })
    elseif j.what == "tex" then
      -- TexCache._load's decode path (the caller already chose the file and the kind)
      local s = j.data
      local data, w, h
      if j.kind == "rgba" then
        data, w, h = Tex.unpackRgba(s, true)
      else
        local info = Tex.ddsInfo(s)
        local levels, o, lw, lh = {}, 128, info.w, info.h
        for _ = 1, math.max(1, info.mips) do
          local n = Tex.dxt1Size(lw, lh)
          if o + n > #s then break end
          levels[#levels + 1] = { s:sub(o + 1, o + n), lw, lh }
          o = o + n
          lw, lh = math.max(1, math.floor(lw / 2)), math.max(1, math.floor(lh / 2))
        end
        local lv = levels[1 + (j.skip or 0)] or levels[1]
        data = Tex.decodeDxt1(lv[1], lv[2], lv[3])
        w, h = lv[2], lv[3]
        if j.half and (j.skip or 0) == 0 and math.max(w, h) >= 64 then data, w, h = Tex.halve(data, w, h) end
      end
      if type(data) == "string" then data = love.data.newByteData(data) end
      local id = data and love.image.newImageData(w, h, "rgba8", data)
      outCh:push({ id = j.id, what = "tex", hash = j.hash, img = id or false })
    end
  end)
  if not ok then outCh:push({ id = j.id, what = "error", err = tostring(err), hash = j.hash }) end
end
]]

local thread, inCh, outCh
local pathOf
local function startThread()
  if thread ~= nil then return thread or nil end
  thread = false
  if L.FORCE_SYNC or not (love and love.thread and love.thread.newThread) then return nil end
  local ok = pcall(function()
    inCh, outCh = love.thread.newChannel(), love.thread.newChannel()
    thread = love.thread.newThread(THREAD)
    thread:start(inCh, outCh)
  end)
  if not ok then thread = false end
  return thread or nil
end

-- the file's own path when the cache is a plain folder (ColosseumCache with a root), else nil (a zip / CacheFs)
pathOf = function(cache, rel)
  if L.NO_THREAD_READ or not rel or type(cache) ~= "table" then return nil end
  if type(cache.root) == "string" then return { path = cache.root .. "/" .. (cache.prefix or "") .. rel } end
  if type(cache.prefix) == "string" then return { lfs = cache.prefix .. rel } end
  return nil
end
local function clock() return love and love.timer and love.timer.getTime() or os.clock() end

function L.ready(f, rec)
  local m = f and f.models and rec and f.models[rec.file]
  return m
end

-- start (or find) the job for rec in field f
function L.request(f, rec)
  if not (f and rec and rec.file) then return nil end
  if L.ready(f, rec) then return { done = true } end
  local j = L.jobs[rec.file]
  if j and j.f == f and j.models == f.models then return j end
  L.stats.jobs = L.stats.jobs + 1
  j = { f = f, models = f.models, rec = rec, stage = "read", id = L.stats.jobs, tex = {}, texWant = 0, texGot = 0 }
  L.jobs[rec.file] = j
  return j
end

-- the job's textures: (hash, which file, kind, decode in the thread?) by TexCache's own rules
local function texPlan(tc, hash)
  local rec = tc.index and tc.index.textures and tc.index.textures[hash]
  if not rec then return nil end
  local TC = require("src.colosseum.render.TexCache")
  if rec.k == "dxt" then
    local file = TC.DIR .. hash .. ".dds"
    local skip = (tc.quality == "half" and (rec.mips or 1) > 1) and 1 or 0
    return { file = file, kind = "dxt", skip = skip, half = tc.quality == "half" }
  end
  return { file = TC.DIR .. hash .. ((tc.quality == "half" and rec.lo) and ".lo" or ".rgba"), kind = "rgba" }
end

local function finishTex(j, hash, img)
  local tc = j.f.texCache
  if tc and tc.images[hash] == nil then
    if img then
      local okI, gi = pcall(love.graphics.newImage, img, { mipmaps = true })
      if okI and gi then
        gi:setFilter("linear", "linear"); pcall(gi.setMipmapFilter, gi, "linear")
        do local G63 = package.loaded["src.colosseum.render.gfx.Gfx"]; if G63 and G63.filterImage and not G63.disabled then pcall(G63.filterImage, gi) end end -- droid603: the settings' sharpness, as TexCache.get's (it hung on which loader came first)
        tc.images[hash] = gi
        tc.loads = (tc.loads or 0) + 1
        L.stats.tex = L.stats.tex + 1
      end
    end
  end
  j.texGot = j.texGot + 1
end

-- one step of one job (main thread); returns true when the job moved on
local function step(j)
  local f, rec = j.f, j.rec
  local Cmdl = require("src.colosseum.CmdlFormat")
  local Canm = require("src.colosseum.CanmFormat")
  local th = startThread()
  if j.stage == "read" then
    local root = th and not j.mainRead and pathOf(f.cache, rec.file)
    if root then
      -- the thread reads + inflates (no main-thread disk read)
      local pa = rec.anim and pathOf(f.cache, rec.anim)
      inCh:push({ id = j.id, what = "bytes", kind = "cmdl", path = root.path, lfs = root.lfs })
      j.canmZ = rec.anim and true or nil
      if pa then inCh:push({ id = j.id, what = "bytes", kind = "canm", path = pa.path, lfs = pa.lfs }) end
      j.stage = "inflate"
      L.stats.threaded = L.stats.threaded + 1
      L.stats.threadRead = (L.stats.threadRead or 0) + 1
      return true
    end
    j.cmdlZ = f.cache:read(rec.file)
    j.canmZ = rec.anim and f.cache:read(rec.anim) or nil
    if not j.cmdlZ then j.stage = "failed"; j.err = "missing " .. tostring(rec.file); return true end
    if th then
      inCh:push({ id = j.id, what = "bytes", kind = "cmdl", data = j.cmdlZ })
      if j.canmZ then inCh:push({ id = j.id, what = "bytes", kind = "canm", data = j.canmZ }) end
      j.stage = "inflate"
      L.stats.threaded = L.stats.threaded + 1
    else
      j.cmdl = Cmdl.decompress(j.cmdlZ)
      j.stage = "inflated"
      L.stats.sync = L.stats.sync + 1
    end
    return true
  elseif j.stage == "inflate" then
    return false -- the thread answers (pump)
  elseif j.stage == "inflated" then
    if not j.canm and j.canmZ then j.canm = Canm.decompress(j.canmZ) end
    -- the textures this model names that the field's TexCache does not hold yet
    local m = Cmdl.parse(j.cmdl)
    local tc = f.texCache
    if m and tc then
      local want = {}
      for _, mat in ipairs(m.materials) do
        for _, slot in ipairs({ mat.texture, mat.env }) do
          local hash = slot and m.textures[slot + 1]
          if hash and tc.images[hash] == nil and not want[hash] then want[hash] = true; j.tex[#j.tex + 1] = hash end
        end
      end
    end
    if not require("src.colosseum.tex.TexAhead63").ready(tc, j.tex) then j.tex = {}; return false end -- droid603: the enhanced ones read + decoded by threads first (0.1 - 0.2 s frames after the fade)
    j.texWant = #j.tex
    j.stage = "tex"
    for _, hash in ipairs(j.tex) do
      local plan = texPlan(tc, hash)
      local tp = th and plan and pathOf(f.cache, plan.file)
      if tp and not (plan.kind == "dxt" and tc.dxt) then
        inCh:push({ id = j.id, what = "tex", hash = hash, kind = plan.kind, path = tp.path, lfs = tp.lfs, skip = plan.skip, half = plan.half })
        L.stats.texThread = L.stats.texThread + 1
        goto continue
      end
      local s = plan and f.cache:read(plan.file)
      if not s then j.texGot = j.texGot + 1
      elseif plan.kind == "dxt" and tc.dxt then
        -- the GPU takes DXT1 (unless see-through texels): TexCache's own path at once (no decode)
        local okP, punch = pcall(function()
          local Tex = require("src.colosseum.TexCodec")
          local info = Tex.ddsInfo(s)
          return info and require("src.colosseum.render.TexAlpha18").punchThrough(s, info.w, info.h)
        end)
        if okP and not punch then tc:get(hash); j.texGot = j.texGot + 1
        elseif th then inCh:push({ id = j.id, what = "tex", hash = hash, kind = "dxt", data = s, skip = plan.skip, half = plan.half }); L.stats.texThread = L.stats.texThread + 1
        else tc:get(hash); j.texGot = j.texGot + 1 end
      elseif th then
        inCh:push({ id = j.id, what = "tex", hash = hash, kind = plan.kind, data = s, skip = plan.skip, half = plan.half })
        L.stats.texThread = L.stats.texThread + 1
      else tc:get(hash); j.texGot = j.texGot + 1 end
      ::continue::
    end
    return true
  elseif j.stage == "tex" then
    if j.texGot < j.texWant then return false end
    j.stage = "mesh"
    return true
  elseif j.stage == "mesh" then
    local CM = require("src.colosseum.render.CmdlMesh")
    local okM, mesh, err = pcall(CM.fromBytes, j.cmdl, f.texCache)
    j.mesh = okM and mesh or nil
    j.err = okM and err or tostring(mesh)
    j.stage = "clips"
    return true
  elseif j.stage == "clips" then
    local m = { rec = rec, mesh = j.mesh, err = j.err, clips = {}, speeds = {} }
    if j.mesh and rec.anim and j.mesh.skin and j.canm then
      local parsed, aerr = Canm.parse(j.canm)
      m.anims, m.animErr = parsed, aerr
      m.rest = parsed and require("src.colosseum.field.FieldActor").restOf(f, rec, #parsed.clips) or nil -- rest1
    end
    if f.models == j.models then f.models[rec.file] = m end
    j.stage = "done"
    L.stats.done = L.stats.done + 1
    j.cmdl, j.canm, j.cmdlZ, j.canmZ = nil, nil, nil, nil
    return true
  end
  return false
end

-- the thread's answers
local function pump()
  if not outCh then return end
  for _ = 1, 64 do
    local r = outCh:pop()
    if not r then break end
    local j
    for _, x in pairs(L.jobs) do if x.id == r.id then j = x end end
    if j then
      if r.what == "bytes" then
        if r.kind == "cmdl" then j.cmdl = r.data else j.canm = r.data end
        if j.cmdl and (j.canm or not j.canmZ) and j.stage == "inflate" then j.stage = "inflated" end
      elseif r.what == "tex" then finishTex(j, r.hash, r.img or nil)
      elseif r.what == "error" then
        if r.hash then finishTex(j, r.hash, nil) -- TexCache loads it itself when the mesh asks
        elseif not j.mainRead then
          -- the thread could not read the cache: the main thread reads, the thread still inflates
          j.mainRead, j.stage, j.cmdl, j.canm = true, "read", nil, nil
          L.stats.readFallback = (L.stats.readFallback or 0) + 1
        else j.stage = "failed"; j.err = r.err end
      end
    end
  end
end

-- once a frame: the thread's answers, then ONE step of the oldest job
function L.tick(f)
  pump()
  local best
  for file, j in pairs(L.jobs) do
    if j.stage == "done" or j.stage == "failed" or j.f ~= f or j.models ~= (f and f.models) then
      if j.stage == "failed" then L.stats.failed = L.stats.failed + 1 end
      L.jobs[file] = nil
    elseif not best or j.id < best.id then best = j end
  end
  if best then
    local t0 = clock()
    local guard = 0
    repeat
      local moved = step(best)
      guard = guard + 1
    until not moved or guard >= 1 or best.stage == "done"
    local ms = (clock() - t0) * 1000
    L.cost.lastMs = ms
    if ms > L.cost.maxStepMs then L.cost.maxStepMs = ms end
    L.stats.steps = L.stats.steps + 1
  end
end

function L.pending() local n = 0; for _ in pairs(L.jobs) do n = n + 1 end; return n end

return L
