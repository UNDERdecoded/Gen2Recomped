-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE NEXT ROOM'S TEXTURES, DECODED AHEAD ON WORKER THREADS (GFX-ANDROID60-3, tag droid603).
--
-- MEASURED (kit gfx/droid603, run t1a): a room change held one 2.4 - 3.5 s frame behind the fade, 70 - 80 % of it PNG
-- decoding of the enhanced textures on the main thread, half in the load (the colours), half in the first draw (their
-- maps). Now:
--   * the moment a room change starts (FieldEvents.phase "out", or the journey before it) the target room's textures are
--     listed: what the room used on the last visit, else what the import index names (room, props, people, player);
--   * 2 - 4 threads read and decode them (the enhanced PNGs; without an enhanced store, on a GPU without DXT, the disc
--     texture's own decode); the decoded bytes waiting are capped (MAX_RAM);
--   * the main thread sends them to the GPU in slices of a few ms a frame (GPU_AHEAD bytes at most while the old room is
--     still there), and the black before the load is held while decoding still runs (HOLD_MAX at most);
--   * the loaders ask take() first: a finished one is used, one being decoded is waited for, any other is loaded as before.
-- The images come from the same bytes through the same calls (TexFit7.texture / newImage with the same options), so the
-- picture is the same. The time held here comes off the game's own black (Black67: the game's disc read), never on top.
-- Off: TexAhead63.ON = false (every caller then does exactly what it did).

local A = {}
A.ON = true
A.THREADS = nil            -- nil = by processor count (2 - 4)
A.WORKER_NOJIT = false     -- harness: the workers without the JIT too (phones)
A.MAX_RAM = { pc = 256 * 1048576, phone = 96 * 1048576 }      -- decoded bytes waiting for the GPU
A.GPU_AHEAD = { pc = 512 * 1048576, phone = 64 * 1048576 }    -- bytes on the GPU before the old room is let go
A.SLICE = { out = 0.004, hold = 0.014 }                       -- seconds of uploads a frame
A.HOLD_MAX = 2.5           -- seconds of black before the load at most
A.KEEP = 8                 -- seconds after the load until what nobody asked for is freed
A.LEARN_MAX = 48           -- rooms remembered in this session
A.stats = { rooms = 0, sent = 0, taken = 0, waited = 0, waitMs = 0, missed = 0, failed = 0, freed = 0, holdS = 0, uploadMs = 0 }

A.WORKER = [[
require("love.image")
require("love.data")
require("love.filesystem")
local inCh, outCh, nojit = ...
if nojit and jit then jit.off() end
local Tex
while true do
  local j = inCh:demand()
  if j == "quit" then break end
  if j.op == "write" then pcall(love.filesystem.write, j.name, j.text) else
  local ok, a, b = pcall(function()
    local s
    if j.path then local fh = io.open(j.path, "rb"); if fh then s = fh:read("*a"); fh:close() end end
    if not s and j.lfs then s = love.filesystem.read(j.lfs) end
    if type(s) ~= "string" or #s < 8 then error("noread") end
    if j.how == "png" then
      return love.image.newImageData(love.data.newByteData(s)), s:len()
    end
    Tex = Tex or require("src.colosseum.TexCodec")
    local data, w, h
    if j.how == "rgba" then data, w, h = Tex.unpackRgba(s, true)
    else -- TexCache._load's DXT1 decode (the level the quality asks for)
      local info = Tex.ddsInfo(s)
      local levels, o, lw, lh = {}, 128, info.w, info.h
      for _ = 1, math.max(1, info.mips) do
        local n = Tex.dxt1Size(lw, lh)
        if o + n > #s then break end
        levels[#levels + 1] = { o, n, lw, lh }
        o = o + n
        lw, lh = math.max(1, math.floor(lw / 2)), math.max(1, math.floor(lh / 2))
      end
      local lv = levels[1 + j.skip] or levels[1]
      data, w, h = Tex.decodeDxt1(s:sub(lv[1] + 1, lv[1] + lv[2]), lv[3], lv[4]), lv[3], lv[4]
      if j.half and j.skip == 0 and math.max(w, h) >= 64 then data, w, h = Tex.halve(data, w, h) end
    end
    if type(data) == "string" then data = love.data.newByteData(data) end
    return love.image.newImageData(w, h, "rgba8", data), #s
  end)
  if ok and a then outCh:push({ gen = j.gen, key = j.key, img = a })
  else outCh:push({ gen = j.gen, key = j.key, err = tostring(a) }) end
  end
end
]]

local threads, inCh, outCh
local gen = 0
local S = nil   -- the room being fetched: { gen, jobs = key -> job, queue, at, flying, ram, gpu, ... }
local learned, learnedOrder = {}, {}

local function now() return love.timer.getTime() end
local function phone()
  local G = package.loaded["src.colosseum.render.gfx.Gfx"]
  local ok, c = pcall(function() return G.caps().phone end)
  if ok and c then return true end
  local okO, o = pcall(love.system.getOS)
  return okO and (o == "Android" or o == "iOS")
end
local function cls() return phone() and "phone" or "pc" end

function A.threadCount(cores) return math.max(2, math.min(4, (tonumber(cores) or 4) - 2)) end

local function start()
  if threads then return #threads > 0 end
  threads = {}
  if not (love and love.thread and love.thread.newThread and love.graphics and love.image) then return false end
  local ok, n = pcall(function() return love.system.getProcessorCount() end)
  pcall(function()
    inCh, outCh = love.thread.newChannel(), love.thread.newChannel()
    for i = 1, A.THREADS or A.threadCount(ok and n) do
      local t = love.thread.newThread(A.WORKER)
      t:start(inCh, outCh, A.WORKER_NOJIT)
      threads[i] = t
    end
  end)
  return #threads > 0
end
function A.alive()
  for _, t in ipairs(threads or {}) do if t:isRunning() then return true end end
  return false
end

-- where a thread finds a cache file (as FollowLoad.pathOf), or nil
function A.where(cache, rel)
  if type(cache) ~= "table" or not rel then return nil end
  if type(cache.root) == "string" then return { path = cache.root .. "/" .. (cache.prefix or "") .. rel } end
  if type(cache.prefix) == "string" then return { lfs = cache.prefix .. rel } end
  return nil
end

-- the job for one texture part: part "a" (the colours) | "n" | "m" (its maps) -> { how, path | lfs, ... } or nil = not worth it
function A.plan(tc, hash, part)
  local TE = package.loaded["src.colosseum.tex.TexEnhance"]
  if TE and TE.installed and TE.wanted(tc) then
    local b = TE.backendFor(tc.cache)
    local idx = b:index()
    local e = idx and idx.entries[hash]
    if e and require("src.colosseum.tex.TexCaps").entryOk(e) then
      if part ~= "a" and not e.maps then return nil end
      local rel = require("src.colosseum.tex.TexEnhanceStore").files(hash)[part]
      local w = b.kind == "folder" and { path = b:path(rel) } or A.where(b.cache, rel)
      if not w then return nil end
      w.how, w.e = "png", e
      local pw, ph = e.ow or 512, e.oh or 512
      if part ~= "a" then pw, ph = e.mw or pw, e.mh or ph end
      w.bytes = pw * ph * 4
      return w
    end
  end
  if part ~= "a" then return nil end
  local rec = tc.index and tc.index.textures and tc.index.textures[hash]
  if not rec or tc.dxt or rec.k ~= "dxt" then return nil end -- (DXT straight to the GPU and the RGBA files are quick)
  local w = A.where(tc.cache, "assets/generated/t/" .. hash .. ".dds")
  if not w then return nil end
  w.how, w.half = "dxt", tc.quality == "half"
  w.skip = (w.half and (rec.mips or 1) > 1) and 1 or 0
  w.bytes = (rec.w or 256) * (rec.h or 256) * (w.skip > 0 and 1 or 4)
  return w
end

local function freeJob(j)
  if j.data then pcall(j.data.release, j.data); j.data = nil end
  if j.img then pcall(j.img.release, j.img); j.img = nil; A.stats.freed = A.stats.freed + 1 end
end
-- forget what is waiting (a new room, a quit); results still on the way are dropped by their generation
function A.clear()
  if not S then return end
  for _, j in pairs(S.jobs) do freeJob(j) end
  S = nil
end
function A.session() return S end

local function add(st, tc, hash, part)
  local key = part .. hash
  if st.jobs[key] or st.done[key] then return st.jobs[key] end
  local p = A.plan(tc, hash, part)
  if not p then st.done[key] = true; return nil end
  local j = { key = key, hash = hash, part = part, p = p, state = "queued" }
  st.jobs[key] = j
  st.queue[#st.queue + 1] = j
  st.open = st.open + 1
  return j
end

-- hashes: list or set; maps: nil = by the next-gen setting
local function newSession(tc)
  gen = gen + 1
  return { gen = gen, cache = tc.cache, quality = tc.quality, dxt = tc.dxt, jobs = {}, done = {}, queue = {}, qi = 1, open = 0, flying = 0,
    ram = 0, gpu = 0, cls = cls(), t0 = now(), tc = tc }
end

-- what the next room will want: last visit's list, else the index (pure: f.index / f.rooms tables only)
function A.wantList(f, rec)
  local out, seen = {}, {}
  local function put(l) for _, h in ipairs(type(l) == "table" and l or {}) do if type(h) == "string" and not seen[h] then seen[h] = true; out[#out + 1] = h end end end
  local L = rec and learned[rec.name]
  if L then for _, h in ipairs(L) do seen[h.h] = true; out[#out + 1] = h.h end; return out, L end
  if not rec then return out end
  put(rec.tex)
  for _, p in ipairs(type(rec.props) == "table" and rec.props or {}) do if type(p) == "table" then put(p.tex) end end
  pcall(function()
    local row = f:character(require("src.colosseum.CharTable").PLAYER)
    local m = f:modelRec(row and row.name, "field_common"); put(m and m.tex)
    for _, n in ipairs(rec.field and rec.field.npcs or {}) do
      if not n.xdHide then local r = f:character(n.id); local mr = r and f:modelRec(r.name, rec.archive); put(mr and mr.tex) end
    end
  end)
  return out
end

-- the room being left: remember what it really used (TexEnhance notes it on the TexCache)
function A.learn(name, tc)
  local n = tc and tc._ahead63
  if not (name and n) then return end
  local l = {}
  for _, h in ipairs(n) do l[#l + 1] = { h = h, maps = n[h] == 2 } end
  if #l == 0 then return end
  local was = learned[name]
  if not was then
    learnedOrder[#learnedOrder + 1] = name
    if #learnedOrder > A.LEARN_MAX then learned[table.remove(learnedOrder, 1)] = nil end
  end
  learned[name] = l
  local same = was and #was == #l
  if same then
    local w = {}
    for _, h in ipairs(was) do w[h.h] = h.maps end
    for _, h in ipairs(l) do if w[h.h] ~= h.maps then same = false; break end end
  end
  if not same and A.file and inCh then inCh:push({ op = "write", name = A.file, text = A.encode(learned, learnedOrder) }) end
end

-- the lists are kept between sessions, one small text file a game in the save folder (names of this player's own cache
-- files only; a thread writes it): "room<TAB>hash hash+ ..." (+ = its maps too)
function A.encode(t, order)
  local out = {}
  for _, name in ipairs(order) do
    local l = {}
    for _, h in ipairs(t[name] or {}) do l[#l + 1] = h.h .. (h.maps and "+" or "") end
    out[#out + 1] = name .. "\t" .. table.concat(l, " ")
  end
  return table.concat(out, "\n") .. "\n"
end
function A.decode(s)
  local t, order = {}, {}
  for name, l in (type(s) == "string" and s or ""):gmatch("([^\t\n]+)\t([^\n]*)") do
    local r = {}
    for h, m in l:gmatch("([%w_%-]+)(%+?)") do r[#r + 1] = { h = h, maps = m == "+" } end
    if #r > 0 and not t[name] and #order < A.LEARN_MAX then t[name] = r; order[#order + 1] = name end
  end
  return t, order
end
local function openFile(cache)
  local pre = tostring(type(cache) == "table" and cache.prefix or ""):gsub("%W", "")
  local name = "ahead63_" .. (pre ~= "" and pre or "game") .. ".txt"
  if A.file == name or not (love.filesystem and love.filesystem.read) then return end
  A.file = name
  local ok, s = pcall(love.filesystem.read, name)
  learned, learnedOrder = A.decode(ok and s or nil)
end
function A.note(tc, hash, maps)
  if not (tc and hash) then return end
  local n = tc._ahead63
  if not n then n = {}; tc._ahead63 = n end
  if not n[hash] then n[#n + 1] = hash; n[hash] = 1 end
  if maps then n[hash] = 2 end
end

function A.begin(f, ix)
  local rec = f and f.rooms and f.rooms[(ix - 1) % #f.rooms + 1]
  local old = f and f.texCache
  if not (rec and old and start()) then return false end
  openFile(f.cache)
  A.learn(f.rec and f.rec.name, old)
  A.clear()
  -- the quality the room's own TexCache will have (it follows the settings: an option changed since the last load counts)
  local okQ, nt = pcall(function() return require("src.colosseum.render.TexCache").new(f.cache, f.index, { quality = f.quality }) end)
  nt = okQ and nt or old
  S = newSession({ cache = f.cache, index = f.index, quality = nt.quality, dxt = nt.dxt })
  S.room = rec.name
  A.stats.rooms = A.stats.rooms + 1
  local list, L = A.wantList(f, rec)
  local okE, eff = pcall(function() return require("src.colosseum.GfxSettings").eff() end)
  local maps = okE and eff.nextgen
  S.maps = maps and true or false
  for i, h in ipairs(list) do
    add(S, S.tc, h, "a")
    if maps and (not L or L[i].maps) then add(S, S.tc, h, "n"); add(S, S.tc, h, "m") end
  end
  S.n = S.open
  return true
end

-- workers: feed, within the byte cap
local function feed()
  local cap, most = A.MAX_RAM[S.cls], #threads * 3
  while S.qi <= #S.queue and S.flying < most do
    local j = S.queue[S.qi]
    if j.state == "queued" then
      if S.ram > 0 and S.ram + j.p.bytes > cap then return end
      j.state = "flying"
      S.flying = S.flying + 1
      S.ram = S.ram + j.p.bytes
      A.stats.sent = A.stats.sent + 1
      inCh:push({ gen = S.gen, key = j.key, how = j.p.how, path = j.p.path, lfs = j.p.lfs, skip = j.p.skip, half = j.p.half })
    end
    S.qi = S.qi + 1
  end
end
local function result(r)
  if not S or r.gen ~= S.gen then if r.img then pcall(r.img.release, r.img) end; return end
  local j = S.jobs[r.key]
  if not j then if r.img then pcall(r.img.release, r.img) end; return end
  S.flying = S.flying - 1
  if r.img then j.state, j.data = "data", r.img
    S.up = S.up or {}; S.up[#S.up + 1] = j
  else
    S.ram = S.ram - j.p.bytes
    j.state = "failed"; S.open = S.open - 1
    A.stats.failed = A.stats.failed + 1; A.lastError = r.err
  end
end
local function drain() while true do local r = outCh:pop(); if not r then return end; result(r) end end

-- decoded -> the GPU, by the loader's own calls
local function upload(j)
  local t0 = now()
  local id = j.data
  local e = j.p.e
  local ok, img, bytes = pcall(function()
    local w, h = id:getDimensions()
    if j.p.how ~= "png" then return love.graphics.newImage(id, { mipmaps = true }), w * h * 4 * 4 / 3 end
    if j.part == "a" then
      if e.ow and (w ~= e.ow or h ~= e.oh) then return nil end
      return require("src.colosseum.tex.TexFit7").texture(id, S.quality)
    end
    if S.quality == "half" and require("src.colosseum.render.gfx.GfxDroid60").MAPHALF then return require("src.colosseum.tex.TexFit7").texture(id, "half") end
    return love.graphics.newImage(id, { mipmaps = true, linear = true })
  end)
  pcall(id.release, id)
  j.data = nil
  S.ram = S.ram - j.p.bytes
  S.open = S.open - 1
  if ok and img then
    j.state, j.img, j.size = "ready", img, bytes or 0
    S.gpu = S.gpu + (bytes or j.p.bytes * 4 / 3)
  else j.state = "failed"; A.stats.failed = A.stats.failed + 1; A.lastError = tostring(img) end
  A.stats.uploadMs = A.stats.uploadMs + (now() - t0) * 1000
end

-- a frame's slice of work; `cap` = GPU bytes allowed (nil = no limit: the old room is gone)
function A.pump(secs, cap)
  if not S then return end
  drain()
  local t0 = now()
  while S.up and #S.up > 0 and now() - t0 < secs and not (cap and S.gpu >= cap) do
    local j = table.remove(S.up, 1)
    if j.state == "data" then upload(j) end
    drain(); feed()
  end
  feed()
end

-- every frame of a room change (FieldEvents.afterMove)
function A.tick(ev)
  if not A.ON then return end
  local t = ev.target
  if (ev.phase == "out" or ev.phase == "travel34") and t and t.ix and ev._ahead63 ~= t then
    ev._ahead63 = t
    ev._black63 = nil
    local ok, r = pcall(A.begin, ev.f, t.ix)
    if not ok then A.lastError = tostring(r); A.clear() end
  end
  if S and ev.phase ~= "in" then pcall(A.pump, A.SLICE.out, A.GPU_AHEAD[S.cls]) end
end

-- the fade out is black: true = keep it black, more is coming
function A.hold(ev)
  if not (A.ON and S and ev._ahead63 == ev.target) then return false end
  ev._black63 = ev._black63 or now()
  local spent = now() - ev._black63
  local cap = A.GPU_AHEAD[S.cls]
  local full = S.gpu >= cap and S.flying == 0 and (S.qi > #S.queue or S.ram > 0) -- all this room may hold beside the old one
  if S.open <= 0 or full or spent > A.HOLD_MAX or not A.alive() then A.stats.holdS = A.stats.holdS + spent; return false end
  local ok = pcall(A.pump, A.SLICE.hold, cap)
  return ok
end

-- right after the load: the real seconds of black so far come off the game's own (Black67)
function A.loaded(ev)
  if not (A.ON and ev._black63) then return end
  local spent = now() - ev._black63
  ev._black63 = nil
  local h, M = ev.black67, require("src.colosseum.field.Black67")
  if h and h.left then
    local least = M.MIN / M.FPS + A.SETTLE
    h.left = math.min(h.left, math.max(least, h.left - spent))
  end
  if S then S.loadedAt = now() end
end
A.SETTLE = 0.1 -- the first frames (their own set-up) stay in the black

-- once a frame (TexEnhance.tick): the rest is sent on; leftovers go after KEEP seconds
function A.idle()
  if not S or not S.loadedAt then return end
  if now() - S.loadedAt > A.KEEP and not S.live then
    if S.flying > 0 then drain() end
    return A.clear()
  end
  pcall(A.pump, S.live and A.SLICE.out or A.SLICE.hold)
end

-- the loader asks: the finished image + its bytes, or nil (load it yourself). part "a" | "n" | "m"
function A.take(tc, hash, part)
  if not (A.ON and S and tc) then return nil end
  if S.cache ~= tc.cache or S.quality ~= tc.quality then return nil end
  local key = part .. hash
  local j = S.jobs[key]
  if not j then
    A.stats.missed = A.stats.missed + 1
    -- not foreseen (a first visit): its maps, wanted by the first draw, go to the threads while the load runs on
    if part == "a" and S.maps and not S.done[key] then
      add(S, S.tc, hash, "n"); add(S, S.tc, hash, "m")
      drain(); feed()
    end
    return nil
  end
  drain(); feed()
  if j.state == "queued" then -- not begun: the caller is as quick
    j.state = "skipped"; S.jobs[key] = nil; S.open = S.open - 1
    return nil
  end
  if j.state == "flying" then
    local t0 = now()
    while j.state == "flying" and now() - t0 < 4 and A.alive() do
      local r = outCh:demand(0.05)
      if r then result(r); feed() end
    end
    A.stats.waited = A.stats.waited + 1
    A.stats.waitMs = A.stats.waitMs + (now() - t0) * 1000
    if j.state == "flying" then S.jobs[key] = nil; S.flying = S.flying - 1; S.open = S.open - 1; S.ram = S.ram - j.p.bytes; return nil end
  end
  if j.state == "data" then upload(j) end
  S.jobs[key], S.done[key] = nil, true
  if j.state ~= "ready" then return nil end
  S.gpu = S.gpu - (j.size > 0 and j.size or j.p.bytes * 4 / 3)
  A.stats.taken = A.stats.taken + 1
  local img = j.img
  j.img = nil
  return img, j.size
end

-- a model fetched while playing (FollowLoad): ask for its textures; true once none of them is still on its way
function A.ready(tc, hashes)
  if not (A.ON and tc and start()) then return true end
  if not S or S.cache ~= tc.cache or S.quality ~= tc.quality then A.clear(); S = newSession({ cache = tc.cache, index = tc.index, quality = tc.quality, dxt = tc.dxt }); S.live = true; S.loadedAt = now() end
  local wait = false
  for _, h in ipairs(hashes) do
    if tc.images[h] == nil then
      for _, part in ipairs({ "a", "n", "m" }) do
        local j = add(S, S.tc, h, part)
        if j and (j.state == "queued" or j.state == "flying" or j.state == "data") then wait = true end
      end
    end
  end
  if not wait or not A.alive() then return true end
  S.loadedAt = now()
  return false
end

function A.report()
  local s = A.stats
  return ("ahead63: rooms %d sent %d taken %d waited %d (%.0f ms) missed %d failed %d freed %d hold %.2f s upload %.0f ms%s"):format(
    s.rooms, s.sent, s.taken, s.waited, s.waitMs, s.missed, s.failed, s.freed, s.holdS, s.uploadMs, A.lastError and (" err " .. tostring(A.lastError):sub(1, 80)) or "")
end

return A
