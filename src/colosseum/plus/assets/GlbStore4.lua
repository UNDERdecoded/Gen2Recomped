-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- HITCH-1 (tag "-- hitch1"): OUR OWN MODELS CONVERTED BY A WORKER THREAD.
--
-- An original model (.glb) is converted the first time it is needed on a machine (PlusModelImport.prepare: read, converted,
-- compared with the player's disc, kept in the save folder); after an update that remade models, again. All of it ran inside one
-- frame of the game. Now a worker thread makes the SAME file through the SAME function; the game's thread only ever reads the
-- kept file. PlusModelImport stays the only code that converts.
--   * M.sweep: once a session the worker goes through the whole list in the background and converts what is missing, resting
--     as long as it worked. When everything is there it leaves a note (M.NOTE) and the next session only checks that note.
--   * M.want(content, id, field) -> "ready" | "pending": the outpost's cards, turntable, ghost and visited bases ask first
--     (through PieceStore3.want) and show their plain card meanwhile.
--   * M.hold: a room change stays black until the models of the room it leads to are made (it froze for that time before).
--   * M.settle: prepare() itself, called for a model that is not made yet: inside a loader that can give the frame back it does
--     so until the worker is done; if the worker is on that model already it is waited for; else converted on the spot as before.
-- No worker (not started, died, cannot read the cache): everything as before. M.ON = false (env HITCH1GLB=0): the same.

local M = {}
M.ON = not (os and os.getenv and os.getenv("HITCH1GLB") == "0")
M.SWEEP = true
M.HOLD_MAX = 30  -- s of black before a room at most (before: one frozen frame of the same length)
M.WAIT_MAX = 30  -- s a call waits for the worker at most
M.PEEK_MS = 4    -- ms a frame spent looking at kept files while the screen goes black
M.NOTE = "_all4.txt" -- (beside the kept models)
M.stats = { jobs = 0, done = 0, failed = 0, swept = 0, holdS = 0, waits = 0, waitMs = 0, spot = 0 }

local function now() return love and love.timer and love.timer.getTime() or os.clock() end
local function importer() return require("src.colosseum.plus.PlusModelImport") end

-- ---- the worker ----------------------------------------------------------------------------------------------------------------
-- req: what someone waits for; bg: the whole list, once; ack: answers. "quit" on req ends it; it ends by itself after 6 s idle.
M.CODE = [[
-- colo_glbstore4
local req, bg, ack, conf = ...
require("love.filesystem")
require("love.data")
require("love.image")
require("love.timer")
pcall(require, "love.system")
if conf.nojit and jit then jit.off() end
-- LOVE's file system has one lock for all threads, held while a file is opened or made (100 - 400 ms with a virus scanner watching), and
-- the game asks for a file's date every frame: so the save folder's files are read and written here without it, where that works
do
  local F = love.filesystem
  local okD, dir = pcall(F.getSaveDirectory)
  if okD and type(dir) == "string" and dir ~= "" then
    local oR, oW, oC, made = F.read, F.write, F.createDirectory, {}
    F.read = function(p, ...)
      if type(p) == "string" and select("#", ...) == 0 and not p:find("^src/") then
        local h = io.open(dir .. "/" .. p, "rb")
        if h then local s = h:read("*a"); h:close(); if s then return s, #s end end
      end
      return oR(p, ...)
    end
    F.write = function(p, s, ...)
      if type(p) == "string" and type(s) == "string" and select("#", ...) == 0 then
        local h = io.open(dir .. "/" .. p, "wb")
        if h then local a = h:write(s); local b = h:close(); if a and b then return true end end
      end
      return oW(p, s, ...)
    end
    F.createDirectory = function(p) if made[p] then return true end; local r = oC(p); made[p] = r or nil; return r end
  end
end
package.loaded["src.core.Logger"] = { info = function(fmt, ...) local ok, s = pcall(string.format, fmt, ...); ack:push({ op = "log", text = ok and s or tostring(fmt) }) end }
local MI = require("src.colosseum.plus.PlusModelImport")
MI.WORKER4, MI.SAVE_DIR = true, conf.dir
local Cache = require("src.colosseum.ColosseumCache")
local cache = conf.root and Cache.openAt(conf.root, conf.prefix) or setmetatable({ prefix = conf.prefix }, Cache)
local index
local function getIndex()
  if not index then
    index = cache:loadLua(require("src.colosseum.ColosseumImport").INDEX)
    if type(index) ~= "table" then index = nil; error("GLB4-NOCACHE") end
  end
  return index
end
local thumbs = {}
local function envFor(peek)
  return setmetatable({ cache = cache, cacheVersion = conf.cacheVersion, thumbs4 = thumbs, peek4 = peek },
    { __index = function(_, k) if k == "index" then return getIndex() end end })
end
local function make(def)
  local ok, conv, errs = pcall(MI.prepare, def, envFor())
  MI.state.converted[def.id] = nil
  if not ok then
    if tostring(conv):find("GLB4-NOCACHE", 1, true) then return nil, "nocache" end
    return nil, tostring(conv)
  end
  if not conv then return nil, table.concat(type(errs) == "table" and errs or { tostring(errs) }, "; "), true end
  return true, nil, nil, conv.fromSave
end
local function answer(j)
  local t = love.timer.getTime()
  local ok, err, refused = make(j.def)
  ack:push({ op = "made", key = j.key, ok = ok, err = err, refused = refused, ms = (love.timer.getTime() - t) * 1000 })
  collectgarbage("step", 2000)
end
local function urgent(wait)
  while true do
    local j
    if wait and wait > 0 then j = req:demand(wait) else j = req:pop() end
    if j == nil then return true end
    if j == "quit" then return false end
    answer(j)
    wait = nil
  end
end
local function sweep(list)
  local parts = { "GLB4", tostring(conf.cacheVersion), conf.flags }
  for i, d in ipairs(list) do
    local inf = love.filesystem.getInfo("src/colosseum/plus/data/" .. tostring(d.file))
    parts[#parts + 1] = table.concat({ d.id, d.file, tostring(d.scale), tostring(d.loop), inf and tostring(inf.size) or "-", inf and tostring(inf.modtime) or "-" }, " ")
    if i % 50 == 0 and not urgent() then return false end
  end
  local stamp = MI.sha1(table.concat(parts, "\n"))
  local was = love.filesystem.read(conf.note)
  if was == stamp then ack:push({ op = "all", n = 0 }); return true end
  local made, bad = 0, 0
  for _, d in ipairs(list) do
    if not urgent() then return false end
    local t = love.timer.getTime()
    ack:push({ op = "on", key = d.key4 })
    local ok, err, _, fromSave = make(d)
    if err == "nocache" then ack:push({ op = "nocache" }); return false end
    if ok and not fromSave then made = made + 1 elseif not ok then bad = bad + 1 end
    ack:push({ op = "swept", key = d.key4, ok = ok, err = err, new = not fromSave })
    collectgarbage("step", 1000)
    local rest = t + 2 * math.min(1, love.timer.getTime() - t) -- (as long again as it worked)
    while true do
      local left = rest - love.timer.getTime()
      if left <= 0 then break end
      if not urgent(math.min(0.1, left)) then return false end
    end
  end
  love.filesystem.write(conf.note, stamp)
  ack:push({ op = "all", n = made, bad = bad })
  return true
end
while true do
  if not urgent(0.05) then break end
  local list = bg:pop()
  if list then
    if not sweep(list) then break end
    thumbs = {}; index = nil; collectgarbage()
  elseif not urgent(6) then break
  elseif req:getCount() == 0 and bg:getCount() == 0 then
    ack:push({ op = "idle" })
    if not urgent(1) then break end
    if req:getCount() == 0 and bg:getCount() == 0 then break end
  end
end
]]

M.pend, M.fail, M.refused = {}, {}, {}
local function flags(MI)
  local t = {}
  for k, v in pairs(MI) do if type(k) == "string" and k:find("^CP") and type(v) == "boolean" then t[#t + 1] = k .. "=" .. tostring(v) end end
  table.sort(t)
  return table.concat(t, ",") .. (os.getenv("FOLIAGE2OFF") == "1" and ",f2" or "")
end
local function spec(field, env)
  local c = env and env.cache or field and field.cache
  local ix = env and env.index or field and field.index
  if type(c) ~= "table" or type(c.prefix) ~= "string" then return nil end
  return { root = type(c.root) == "string" and c.root or nil, prefix = c.prefix, cacheVersion = env and env.cacheVersion or ix and ix.cacheVersion }
end
function M.keyOf(def) return ("%s|%s|%s|%s"):format(tostring(def.id), tostring(def.file), tostring(def.scale or 1), tostring(def.loop ~= false)) end
local function plain(def) return { id = def.id, file = def.file, scale = def.scale, loop = def.loop, key4 = M.keyOf(def) } end

function M.running()
  if not M.th then return false end
  local ok, run = pcall(M.th.isRunning, M.th)
  return ok and run or false
end
function M.start(sp)
  if M.dead or not M.ON then return false end
  local id = sp and (tostring(sp.root) .. "|" .. sp.prefix .. "|" .. tostring(sp.cacheVersion))
  if M.running() then return M.specId == id end -- (another game's cache: that one's worker ends first)
  if M.th then
    M.poll()
    local okE, e = pcall(M.th.getError, M.th)
    M.th = nil
    for k in pairs(M.pend) do M.pend[k] = nil end
    M.on = nil
    if okE and e then M.lastError = tostring(e); M.dead = true; return false end
  end
  if not (sp and love and love.thread and love.thread.newThread and love.thread.newChannel) then return false end
  local conf = { root = sp.root, prefix = sp.prefix, cacheVersion = sp.cacheVersion, dir = importer().SAVE_DIR, note = importer().SAVE_DIR .. M.NOTE, flags = flags(importer()), nojit = M.NOJIT }
  local ok = pcall(function()
    M.req, M.bg, M.ack = love.thread.newChannel(), love.thread.newChannel(), love.thread.newChannel()
    local t = love.thread.newThread(M.CODE)
    t:start(M.req, M.bg, M.ack, conf)
    M.th, M.specId = t, id
  end)
  if not ok or not M.running() then M.dead = true; M.th = nil; return false end
  return true
end

local function answer(r)
  if r.op == "log" then -- (kept in memory: a line in the log file is an open and a write on the game's own thread, for every model)
    local l = importer().state.log
    if type(l) == "table" then l[#l + 1] = r.text; if #l > 60 then table.remove(l, 1) end end
  elseif r.op == "on" then M.on = r.key
  elseif r.op == "made" or r.op == "swept" then
    M.pend[r.key] = nil
    if M.on == r.key then M.on = nil end
    if r.ok then M.stats.done = M.stats.done + 1; M.fail[r.key] = nil
    elseif r.err == "nocache" then M.dead = true -- (the worker cannot read this cache: on the spot, as before)
    else M.fail[r.key], M.refused[r.key] = r.err or "?", r.refused; M.stats.failed = M.stats.failed + 1 end
    if r.op == "swept" and r.new then M.stats.swept = M.stats.swept + 1 end
  elseif r.op == "nocache" then M.dead = true
  elseif r.op == "all" then
    M.allDone = M.sweeping; M.sweeping = nil
    if (r.n or 0) > 0 then pcall(function() require("src.core.Logger").info("colosseum+ models: all kept (%d made in the background, %d refused)", r.n, r.bad or 0) end) end
  end
end
function M.poll()
  if not M.ack then return end
  while true do
    local r = M.ack:pop()
    if not r then return end
    answer(r)
  end
end

-- ---- asking ----------------------------------------------------------------------------------------------------------------------
local function push(def, sp)
  local key = M.keyOf(def)
  if M.pend[key] then return true end
  if not M.start(sp) then return false end
  M.pend[key] = true
  M.stats.jobs = M.stats.jobs + 1
  M.req:push({ key = key, def = plain(def) })
  return true
end

-- can the model be had without a long frame? "ready" (kept already, refused, or no worker: go ahead) | "pending"
function M.want(content, id, field)
  if not M.ON then return "ready" end
  id = tostring(id):gsub("^plus:", "")
  local def = content and content.models and content.models[id]
  if not def or (content == M.allDone) then return "ready" end
  local key = M.keyOf(def)
  M.poll()
  if M.dead or M.fail[key] then return "ready" end
  if M.pend[key] then
    if M.running() then return "pending" end
    M.pend[key] = nil
    return "ready"
  end
  local MI = importer()
  if MI.convert ~= MI.convert4 then return "ready" end -- (someone put its own converter there: CpcStills)
  local sp = spec(field)
  if not sp then return "ready" end
  local ok, conv = pcall(MI.prepare, def, { index = field.index, cache = field.cache, cacheVersion = sp.cacheVersion, peek4 = true })
  if ok and conv then return "ready" end
  return push(def, sp) and "pending" or "ready"
end

-- PlusModelImport.prepare, about to convert `def`: "saved" (the worker made it: read it) | "failed", errors | nil (do it here)
local function giver() -- the loader whose coroutine this is, if its frames can be given back
  local co = coroutine.running()
  if not co then return nil end
  local LS = package.loaded["src.colosseum.LoadSlice"]
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  if RP and RP._entering and RP._entering.co == co then return co end
  if LS and LS.cur and LS.cur.co == co and not LS.cur.sync and not (RP and RP._entering) then
    return function()
      local c = LS.cur
      if c then c.seams = (c.seams or 0) + 1 end
      LS.load = LS.load or { t0 = c and c.t0 or now(), label = "models", models = 0, textures = 0, pieces = 0, yields = 0 }
      return pcall(coroutine.yield, "loadslice")
    end
  end
end
function M.settle(MI, def, env)
  if not M.ON or M.dead or env.base or env.readGlb then return nil end
  local key = M.keyOf(def)
  M.poll()
  if M.refused[key] and M.fail[key] then return "failed", { M.fail[key] } end
  local give = giver()
  if not (give or M.pend[key] or M.on == key) or (not give and not M.running()) then M.stats.spot = M.stats.spot + 1; M.lastSpot = def.id; return nil end
  local sp = spec(nil, env)
  if not sp then return nil end
  if M.on ~= key and not push(def, sp) then return nil end
  local waited = M.on == key and "on" or "pend"
  local t0 = now()
  M.stats.waits = M.stats.waits + 1
  local function open() if waited == "on" then return M.on == key end; return M.pend[key] end
  while open() and M.running() and now() - t0 < M.WAIT_MAX do
    if give then
      if type(give) == "function" then if not give() then give = nil end
      elseif not pcall(coroutine.yield) then give = nil end
      M.poll()
    else
      local r = M.ack:demand(0.05)
      if r then answer(r) end
    end
  end
  M.poll()
  M.stats.waitMs = M.stats.waitMs + (now() - t0) * 1000
  if M.dead or open() then M.pend[key] = nil; return nil end
  if M.fail[key] then if M.refused[key] then return "failed", { M.fail[key] } end return nil end
  return "saved"
end

-- ---- a room change -------------------------------------------------------------------------------------------------------------
-- the original models a room places itself (its people and props that are there now)
function M.leaves() -- the doors' leaves (polish/DoorHall hangs them itself)
  local out = {}
  pcall(function() for _, L in pairs(require("src.colosseum.plus.polish.DoorHall").LEAF) do out[#out + 1] = (tostring(L.model):gsub("^plus:", "")) end end)
  table.sort(out)
  return out
end
function M.roomModels(content, rec, cond)
  local ids, seen = {}, {}
  local function put(id)
    id = tostring(id):gsub("^plus:", "")
    if not seen[id] and content.models[id] then
      seen[id] = true; ids[#ids + 1] = id
      if content.models[id .. "_lod"] then seen[id .. "_lod"] = true; ids[#ids + 1] = id .. "_lod" end
    end
  end
  local set = content.rooms and content.rooms[rec.name] or content.overlays and content.overlays[rec.name]
  local Catalog
  if type(set) == "table" and type(set.doors) == "table" and #set.doors > 0 then for _, id in ipairs(M.leaves()) do put(id) end end
  for _, list in ipairs({ "npcs", "props" }) do
    for _, e in ipairs(type(set) == "table" and set[list] or {}) do
      if type(e.model) == "string" and e.model:sub(1, 5) == "plus:" or e.piece then
        local ok, there = pcall(cond or function() return true end, e.when)
        if not ok or there then
          if e.piece then
            Catalog = Catalog or require("src.colosseum.plus.assets.Catalog")
            local okG, d = pcall(Catalog.get, e.piece)
            if okG and d and d.model and not d.kit then put(d.model) end
          else put(e.model) end
        end
      end
    end
  end
  return ids
end
local H
local function session() local B = package.loaded["src.colosseum.plus.PlusBoot"]; return B and B.active end
-- FieldEvents, each frame while the screen goes black (black = false) and once it is black: true = stay black a little longer
function M.hold(ev, black)
  if not M.ON or M.dead or ev.phase ~= "out" or not ev.target then H = nil; return false end
  local s = session()
  local content = s and s.watcher and s.watcher.content
  if not (content and content.models) or content == M.allDone then return false end
  if not H or H.target ~= ev.target then
    H = { target = ev.target, at = 1, ids = {} }
    pcall(function()
      local f = ev.f
      local rec = f.rooms[((ev.target.ix or 1) - 1) % #f.rooms + 1]
      H.ids = M.roomModels(content, rec, function(w) return s.field:cond(w, f) end)
    end)
  end
  local t = now()
  while H.at <= #H.ids do
    M.want(content, H.ids[H.at], ev.f)
    H.at = H.at + 1
    if (now() - t) * 1000 > M.PEEK_MS then break end
  end
  if not black or H.done then return false end
  H.t0 = H.t0 or t
  if t - H.t0 > M.HOLD_MAX then return false end
  M.poll()
  local wait = H.at <= #H.ids
  if not wait and M.running() then
    for _, id in ipairs(H.ids) do if M.pend[M.keyOf(content.models[id])] then wait = true; break end end
  end
  if not wait then H.done = true; M.stats.holdS = M.stats.holdS + (t - H.t0) end
  return wait
end

-- ---- the whole list, in the background ------------------------------------------------------------------------------------------
function M.sweepList(content)
  local first, ids = {}, {}
  pcall(function() -- (what the outpost's menu shows comes first)
    local Catalog = require("src.colosseum.plus.assets.Catalog")
    for _, bd in ipairs(require("src.colosseum.plus.outpost.OutpostData").BUILDS) do
      local d = bd.piece and Catalog.get(bd.piece)
      if d and d.model then first[(tostring(d.model):gsub("^plus:", ""))] = true end
    end
  end)
  for _, id in ipairs(M.leaves()) do first[id] = true end
  for id in pairs(content.models) do
    if id:find("^lib_cph2_") or id:find("^lib_rb%d_") then first[id] = true end -- (placed by code, no room's list names them: the gems, the rail)
    ids[#ids + 1] = id
  end
  table.sort(ids, function(a, b) if first[a] ~= first[b] then return first[a] == true end return a < b end)
  local list = {}
  for i, id in ipairs(ids) do list[i] = plain(content.models[id]) end
  return list
end
-- once a frame from the running session
function M.tick(s, f)
  if not M.ON or M.dead then return end
  local content = s and s.watcher and s.watcher.content
  if content == M.allDone or not (f and content and content.models) then return end
  if M.sweeping == content then
    M.poll()
    if M.sweeping and not M.running() then M.sweeping = nil; M.asked = content end -- (it ended early: no second try this session)
    return
  end
  if not M.SWEEP or M.asked == content then if next(M.pend) then M.poll() end; return end
  M.wait4 = (M.wait4 or 0) + 1
  if M.wait4 < 90 then return end -- (the first room is on the screen first)
  M.wait4 = 0
  M.asked = content
  local sp = spec(f)
  if sp and M.start(sp) then M.sweeping = content; M.bg:push(M.sweepList(content)) end
end

-- the session ends (back to the launcher, the app closed): the worker stops after the model it is on
function M.stop(timeout)
  H = nil
  M.asked, M.sweeping, M.allDone, M.on, M.wait4 = nil, nil, nil, nil, nil
  for k in pairs(M.pend) do M.pend[k] = nil end
  local th = M.th
  if not th then return true end
  pcall(function() M.bg:clear(); M.req:clear(); M.req:push("quit") end)
  local t0 = now()
  while M.running() and now() - t0 < (timeout or 1.5) do love.timer.sleep(0.005) end
  local gone = not M.running()
  if gone then M.poll(); M.th = nil end
  return gone
end

function M.report()
  local s = M.stats
  return ("glb4: jobs %d done %d failed %d swept %d hold %.2f s waits %d (%.0f ms) on the spot %d%s%s"):format(s.jobs, s.done, s.failed, s.swept, s.holdS, s.waits, s.waitMs, s.spot,
    M.dead and " DEAD" or "", M.lastError and (" err " .. tostring(M.lastError):sub(1, 160)) or "")
end

return M
