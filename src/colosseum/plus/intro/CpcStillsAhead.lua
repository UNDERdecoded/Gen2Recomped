-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ POST-CREDITS: THE DELIVERY RECORD'S PICTURES, DRAWN AHEAD (cpcanim4).
-- Each of the sixteen pictures (CpcStills) builds a whole room. All of it ran inside one frame of the picture's own turn, and one
-- room that took over 4 s (GROUDON's on a busy PC: 9.9 s) turned every picture after it into SIGNAL LOST. Now:
--   * the next room is built while the picture before it is on the screen: the room build runs in a coroutine and gives the frame
--     back at the loaders' own seams (LoadSlice), its textures are decoded on worker threads (TexAhead63);
--   * the long pieces that cannot be cut (the finished room's first drawing) wait for the static between two pictures;
--   * a picture that is not ready at its turn holds the record's clock behind ACQUIRING SIGNAL: the frames go on, the player can
--     still skip, and no picture is given up because another one was slow;
--   * past EACH_MAX s for one picture, or PATIENCE s in all, or when a room fails, the picture comes from the montage's own set:
--     the same legendary in its own place, already built (no loading at all). So all sixteen always show.
-- While a build is suspended the modules it uses get their own state back (swap), so nothing else sees a half-built room.
-- Off: M.ON = false (env CPCANIM4=0) = one room per frame as before. Original code.

local M = {}
M.ON = not (os and os.getenv and os.getenv("CPCANIM4") == "0")
M.SLICE = { show = 0.005, hold = 0.045 } -- s of building a frame: under a picture / behind the static
M.LONG = 0.045      -- s: a piece this long under a picture is the last one there
M.EACH_MAX = 9     -- s one picture may hold the record
M.PATIENCE = 45     -- s all of them together
M.stats = { rooms = 0, backups = 0, late = 0, held = 0, slices = 0, err = nil }

local function now() return love.timer.getTime() end
local function stills() return require("src.colosseum.plus.intro.CpcStills") end

-- ---- the build's own copy of the modules' state ----------------------------------------------------------------------------
local PRE = "src.colosseum.plus."
local EXTRA = { -- (module, key): what a still changes besides the + modules' `state`
  { "src.colosseum.plus.PlusModelImport", "convert" }, { "src.colosseum.plus.hm.HmModels", "GATE_SKIN" },
  { "src.colosseum.LoadSlice", "cur" }, { "src.colosseum.LoadSlice", "load" }, { "src.colosseum.LoadSlice", "pload" },
  { "src.colosseum.LoadSlice", "presentMode" }, { "src.colosseum.LoadSlice", "PICS" }, { "src.colosseum.LoadSlice", "lastField" },
  { "src.colosseum.LoadLog", "step" }, { "src.colosseum.LoadLog", "fineStep" },
}
local NIL = {}
local function read(box)
  for name, m in pairs(package.loaded) do
    if type(m) == "table" and type(name) == "string" and name:sub(1, #PRE) == PRE then
      local v = rawget(m, "state")
      if type(v) ~= "function" then box[m] = v == nil and NIL or v end
    end
  end
  for i, e in ipairs(EXTRA) do
    local m = package.loaded[e[1]]
    if type(m) == "table" then local v = rawget(m, e[2]); if v == nil then v = NIL end; box[i] = v end
  end
end
local function write(box)
  for m, v in pairs(box) do
    if type(m) == "table" then if v == NIL then v = nil end; if rawget(m, "state") ~= v then m.state = v end end
  end
  for i, e in ipairs(EXTRA) do
    local m = package.loaded[e[1]]
    local v = box[i]
    if type(m) == "table" and v ~= nil then if v == NIL then v = nil end; m[e[2]] = v end
  end
end
M._read, M._write, M._NIL = read, write, NIL -- (tests)
local function quiet() end

-- run fn in the build's world; the game's own comes back whatever happens
local outside = {}
local function within(j, fn)
  for k in pairs(outside) do outside[k] = nil end
  read(outside)
  if not j.world then -- the first time: a clean start (the live field's room state stays the live field's)
    j.world = {}
    for m, v in pairs(outside) do
      if type(m) == "table" then j.world[m] = (type(v) == "table" and v ~= NIL and rawget(v, "f") ~= nil) and NIL or v else j.world[m] = v end
    end
    for i, e in ipairs(EXTRA) do
      if e[2] == "presentMode" or e[2] == "PICS" then j.world[i] = false
      elseif e[2] == "step" or e[2] == "fineStep" then j.world[i] = quiet -- (no log line per piece: a file write each)
      elseif e[1] == "src.colosseum.LoadSlice" then j.world[i] = NIL end
    end
  end
  write(j.world)
  -- (a room load runs two or three FULL garbage collections, 130 ms each on a PC with the montage in memory: here the garbage
  -- goes in the collector's own small steps, one a frame - see run)
  local gc = collectgarbage
  collectgarbage = function(opt, ...) if opt == nil or opt == "collect" then return 0 end return gc(opt, ...) end
  local ok, a = pcall(fn)
  collectgarbage = gc
  read(j.world)
  -- (a module first loaded by the build: outside it starts empty)
  for m in pairs(j.world) do if type(m) == "table" and outside[m] == nil then outside[m] = NIL end end
  write(outside)
  if not ok then M.stats.err = tostring(a) end
  return ok, a
end

-- ---- one build ---------------------------------------------------------------------------------------------------------------
local cur -- the build under way (one at a time)
function M.job() return cur end
local function seams()
  if M.seamed then return end
  M.seamed = true
  pcall(function() require("src.colosseum.LoadSlice").installSeams({ plus = true }) end)
end
local function begin(pl, i, w, h)
  seams()
  local St = stills()
  local j = { i = i, w = w, h = h, state = "more", n = 0, held = 0 }
  local pf, low = pl.pf, pl.low
  j.co = coroutine.create(function()
    local cv, info = St.render(pf, i, w, h, low)
    if cv then j.cv, j.info = cv, info else j.why = tostring(info) end
  end)
  cur = j
  return j
end
-- CpcStills.render calls these from inside a build: a stop the drawing side chooses the moment for
function M.stop(what)
  local j = cur
  if j and coroutine.running() == j.co then coroutine.yield(what) end
end
function M.room(f, ix) -- (the room is known: its textures go to the workers)
  local j = cur
  if not (j and coroutine.running() == j.co) then return end
  j.f = f
  local ok = pcall(function()
    local TA = require("src.colosseum.tex.TexAhead63")
    if not TA.ON then return end
    f.texCache = f.texCache or {}
    j.tex = TA.begin(f, ix)
    f.texCache = nil
  end)
  if j.tex and ok then coroutine.yield("tex") end
end
function M.finished(f) -- (before the room goes: what it used, for the next time)
  local j = cur
  if j and j.f == f and j.tex then
    pcall(function() local TA = require("src.colosseum.tex.TexAhead63"); TA.learn(f.rec and f.rec.name, f.texCache) end)
  end
end

-- a frame's share. deep = the static is up: the long pieces may run. -> true when the picture is there (or has failed)
function M.run(j, budget, deep)
  if j.state == "done" then return true end
  local TA = package.loaded["src.colosseum.tex.TexAhead63"]
  if j.tex and TA then pcall(TA.pump, 0.003, 64 * 1048576) end
  if not deep then
    if j.state == "draw" or j.rough then return false end -- (one long piece under a picture at most: the rest behind the static)
    if j.state == "tex" and TA and TA.session and TA.session() and (TA.session().open or 0) > 0 then return false end -- (the threads are at it)
  end
  M.stats.slices = M.stats.slices + 1
  j.n = j.n + 1
  within(j, function()
    local LS = require("src.colosseum.LoadSlice")
    j.ls = j.ls or { co = j.co, t0 = now(), yields = 0, host = false }
    j.ls.slice, j.ls.budget = now(), budget
    LS.cur = j.ls
    LS.load = LS.load or { models = 0, textures = 0, pieces = 0, yields = 0 }
    local ok, what = coroutine.resume(j.co)
    if not ok then j.why, j.state = tostring(what), "done"
    elseif coroutine.status(j.co) == "dead" then j.state = "done"
    else j.state = (what == "draw" or what == "tex") and what or "more" end
  end)
  local tS = now()
  if not deep and tS - (j.ls and j.ls.slice or tS) > M.LONG then j.rough = true end
  pcall(collectgarbage, "step", deep and 400 or 120)
  if j.state == "done" then
    if cur == j then cur = nil end
    if j.why then M.stats.err = tostring(stills().TARGETS[j.i].who) .. ": " .. j.why end
    return true
  end
  return false
end

-- stop a build (the player skipped): its half-built room is let go
function M.drop()
  local j = cur
  cur = nil
  if j and j.state ~= "done" then
    if j.f then within(j, function() stills().releaseField(j.f) end) end
    if j.cv then pcall(j.cv.release, j.cv) end
  end
  if j and j.tex then pcall(function() require("src.colosseum.tex.TexAhead63").clear() end) end
end

-- ---- the picture from the montage's own set (its beat's shot, half a second in, seen again) -----------------------------------
function M.backup(pl, i, w, h)
  local St, In = stills(), require("src.colosseum.plus.intro.CpIntro")
  local tgt = St.TARGETS[i]
  local ix
  for k, s in ipairs(pl.list or {}) do if s.id == tgt.who then ix = k end end
  local sh = ix and pl.list[ix]
  if not (sh and In.P and pl.actors and pl.actors[tgt.who]) then return nil, "no beat" end
  local g = love.graphics
  local q = setmetatable({ main = false, actorC = false, depth = false, post = {}, hist = {}, centers = {}, hist4 = {}, anch4 = {}, bodies = {}, heads = {},
    pool = require("src.colosseum.plus.intro.CpiGfx").pool(60), shotIx = ix, lt = 0, t = 0, skipAsk = false, out = false }, { __index = pl })
  local S = { mem = {}, pool = q.pool, low = pl.low, sets = pl.sets, T = pl.T or 0, fit = pl.fit, heads = q.heads, bodies = q.bodies, centers = q.centers }
  q.S = S
  local cv
  local ok, res = pcall(function()
    for k = 1, 10 do
      q.lt = k * 0.05
      S.set, S.glass, S.ribbons, S.card, S.shake, S.actors, S.anime = nil, nil, nil, nil, 0, {}, nil
      sh.run(S, q.lt, 0.05)
    end
    S.card, S.anime, S.shake = nil, nil, 0
    cv = g.newCanvas(w, h)
    g.push("all")
    g.setCanvas(cv); g.clear(0, 0, 0, 1)
    local okD, eD = pcall(In.P.draw, q, 0, 0, w, h)
    g.pop()
    if not okD then error(eD, 0) end
    local sx, sy = w / 2, h / 2
    local c = q.centers[tgt.who]
    if c and q.vp then local px, py = St.project(q.vp, c, w, h); if px and px > 0 and px < w and py > 0 and py < h then sx, sy = px, py end end
    local C = St.content()
    local def = C and C.rooms and C.rooms[tgt.room]
    return { title = def and def.title or tgt.region, region = tgt.region, sx = sx, sy = sy, r = h * 0.24, from = "montage" }
  end)
  pcall(In.P.releaseCanvases, q)
  if not ok then if cv then pcall(cv.release, cv) end; M.stats.err = "backup " .. tgt.who .. ": " .. tostring(res); return nil, tostring(res) end
  M.stats.backups = M.stats.backups + 1
  return cv, res
end

-- ---- the record's clock --------------------------------------------------------------------------------------------------------
-- which picture is up at lt: 0 = the title, n + 1 = the wall; + its start
local function turn(St, lt)
  local n, e = #St.TARGETS, lt - St.INTRO
  if e < 0 then return 0, 0 end
  if e >= n * St.EACH then return n + 1, St.INTRO + n * St.EACH end
  local i = math.min(n, math.floor(e / St.EACH) + 1)
  return i, St.INTRO + (i - 1) * St.EACH
end
M._turn = turn

local function take(st, j) -- a finished build's picture: kept for its turn, or late for the wall
  if not j.cv then st.failed4 = st.failed4 or {}; st.failed4[j.i] = true; return end
  M.stats.rooms = M.stats.rooms + 1
  if st.shown4 and st.shown4[j.i] then st.late4 = st.late4 or {}; st.late4[#st.late4 + 1] = { i = j.i, cv = j.cv }; M.stats.late = M.stats.late + 1
  else st.ready4[j.i] = { cv = j.cv, info = j.info } end
end

function M.step(pl, st, dt0)
  local St = stills()
  local n = #St.TARGETS
  st.ready4 = st.ready4 or {}
  st.shown4 = st.shown4 or {}
  st.failed4 = st.failed4 or {}
  if not st.rw then return end -- (the picture's size is known from the first draw)
  local i, t0 = turn(St, pl.lt)
  if i >= 1 and i <= n and not st.ready4[i] and not st.shown4[i] then
    -- its turn, not there yet: the clock waits
    pl.lt = t0 + 1e-4
    pl.dtAvg = nil -- (the loads do not count against the phone's render scale)
    local j = cur
    if not j and not st.failed4[i] and not st.tired4 then j = begin(pl, i, st.rw, st.rh) end
    local a = now()
    if j then if M.run(j, M.SLICE.hold, true) then take(st, j) end end
    local d = math.max(dt0 or 0, now() - a)
    st.hold4 = (st.holdI4 == i and st.hold4 or 0) + d
    st.holdI4 = i
    st.held4 = (st.held4 or 0) + d
    M.stats.held = st.held4
    if st.held4 > M.PATIENCE then st.tired4 = true end
    if not st.ready4[i] and (st.failed4[i] or st.tired4 or st.hold4 > M.EACH_MAX) then
      local cv, info = M.backup(pl, i, st.rw, st.rh)
      st.ready4[i] = cv and { cv = cv, info = info } or { info = { title = "SIGNAL LOST", region = St.TARGETS[i].region, failed = true } }
    end
    return
  end
  if i > n then if cur and pl.lt > t0 + St.WALL * 0.5 then M.drop() end end -- (a late one is given half the wall)
  local j = cur
  if j then
    if M.run(j, M.SLICE.show, j.i <= i) then take(st, j) end
  else
    local k = i + 1
    if k <= n and not st.ready4[k] and not st.failed4[k] and not st.tired4 then begin(pl, k, st.rw, st.rh) end
  end
end

-- the player's update (CpCredits): the shot's own, then the pictures' share of the frame
function M.update(pl, dt, upd)
  local sh = pl:shot()
  local r = upd(pl, dt)
  if M.ON and not r and sh and sh.id == "stills" and pl:shot() == sh and not pl.out then
    local ok, e = pcall(M.step, pl, stills().state(pl), dt)
    if not ok then M.stats.err = tostring(e) end
  end
  return r
end

-- how far the picture that is held has come (0..1), for the plate
function M.progress(st, i)
  local j = cur
  if not (j and j.i == i) then return nil end
  local L = j.world and j.world[4] -- (LoadSlice.load)
  local c = type(L) == "table" and ((L.models or 0) * 2 + (L.textures or 0) + (L.pieces or 0)) or 0
  if j.state == "draw" then return 0.95 end
  return math.min(0.92, 1 - math.exp(-c / 60))
end

function M.release(st)
  M.drop()
  if not st then return end
  for _, q in pairs(st.ready4 or {}) do if q.cv then pcall(q.cv.release, q.cv) end end
  for _, q in pairs(st.late4 or {}) do if q.cv then pcall(q.cv.release, q.cv) end end
  st.ready4, st.late4 = nil, nil
end

return M
