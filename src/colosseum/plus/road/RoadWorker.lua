-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, round 6: TERRAIN GENERATION OFF THE MAIN THREAD
-- (COLOSSEUM_PLUS.md 15.5 / 15.8, OR-R3's "worker decode" for generated chunks).
--
-- One love.thread per road visit runs road/Terrain in its own Lua state: a
-- request "cx cz step gen" -> Terrain.grid + Terrain.mesh -> the chunk's .cmdl
-- BYTES (a plain string) back on a channel. The main thread only turns bytes
-- into a GPU mesh (CmdlMesh.fromBytes, ~1-3 ms) - the 10-30 ms of noise,
-- normals, palette blending and vertex packing no longer land on a frame.
-- The collision still makes the few grids it touches on demand (~5 ms, only
-- the chunk under Wes / the bike), so on-foot play never waits for a worker.
--
-- The segment is handed over as data: its `segment` record serialised to a
-- Lua chunk + the frame (dir, origin). Results carry the visit's `gen`, so a
-- late answer for an older visit is dropped. Without love.thread (tests,
-- a platform without threads) or when the thread fails, RoadStream builds on
-- the main thread as in round 5 (RoadWorker.new returns nil, why).

local M = {}
M.stats = { started = 0, failed = 0, requests = 0, results = 0, stale = 0, errors = 0, workerMs = 0 }
M.ENABLED = true

M.CODE = [[
local req, res, defSrc, ppath, dir, ox, oz = ...
package.path = ppath or package.path
require("love.filesystem")
pcall(require, "love.data")
pcall(require, "love.timer")
local ok, err = pcall(function()
  local Terrain = require("src.colosseum.plus.road.Terrain")
  local RF = require("src.colosseum.plus.road.RoadFrame")
  local def = assert(loadstring(defSrc))()
  local seg = Terrain.segment(def, RF.new(dir, ox, oz))
  res:push({ kind = "ready" })
  local sent = {} -- road9: each chunk's grid goes back once (the main thread's collision uses it: no grid built there)
  while true do
    local job = req:demand()
    if job == "quit" then break end
    local cx, cz, step, gen = job:match("^(%-?%d+) (%-?%d+) (%d+) (%d+)$")
    cx, cz, step, gen = tonumber(cx), tonumber(cz), tonumber(step), tonumber(gen)
    if cx then
      local t0 = love.timer and love.timer.getTime() or os.clock()
      local grid
      local okB, bytes = pcall(function() grid = Terrain.grid(seg, cx, cz); return (Terrain.mesh(grid, step)) end)
      local ms = ((love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
      local gk = cx .. "," .. cz
      local g -- road9: the grid as plain data (no seg)
      if okB and grid and not sent[gk] then sent[gk] = true; g = { h = grid.h, kind = grid.kind, zone = grid.zone, under = grid.under } end
      if okB then res:push({ kind = "mesh", cx = cx, cz = cz, step = step, gen = gen, bytes = bytes, ms = ms, grid = g })
      else res:push({ kind = "error", cx = cx, cz = cz, step = step, gen = gen, err = tostring(bytes) }) end
    end
  end
end)
if not ok then res:push({ kind = "fatal", err = tostring(err) }) end
]]

-- a plain-data Lua chunk of a segment record (numbers, strings, booleans, tables)
function M.serialize(t)
  local function ser(v, depth)
    if depth > 12 then error("segment record too deep") end
    local ty = type(v)
    if ty == "number" then
      -- cproadgnd2: inf / nan print as "inf" / "nan" (LuaJIT) or "1.#INF" (some C runtimes) - not Lua source; the
      -- worker's loadstring then failed (or read a nil global) and the road had no ground. Written as expressions.
      if v ~= v then return "(0/0)" end
      if v == math.huge then return "math.huge" end
      if v == -math.huge then return "(-math.huge)" end
      return string.format("%.17g", v)
    end
    if ty == "string" then return string.format("%q", v) end
    if ty == "boolean" then return tostring(v) end
    if ty == "table" then
      local parts = {}
      for k, x in pairs(v) do
        if type(k) == "string" and k:sub(1, 1) == "_" then -- run-time caches stay behind
        elseif type(x) ~= "function" and type(x) ~= "userdata" then
          local ks = type(k) == "number" and ("[" .. string.format("%.17g", k) .. "]") or ("[" .. string.format("%q", tostring(k)) .. "]")
          parts[#parts + 1] = ks .. "=" .. ser(x, depth + 1)
        end
      end
      return "{" .. table.concat(parts, ",") .. "}"
    end
    return "nil"
  end
  return "return " .. ser(t, 0)
end

local W = {}
W.__index = W
M._gen = 0

-- seg = Terrain.segment(...) (its def + frame); nil, why when no worker can run
function M.new(seg)
  if not M.ENABLED then return nil, "disabled" end
  if not (love and love.thread and love.thread.newThread and love.thread.newChannel) then return nil, "no love.thread" end
  local okS, src = pcall(M.serialize, seg.def)
  if not okS then return nil, "segment: " .. tostring(src) end
  local req, res = love.thread.newChannel(), love.thread.newChannel()
  local okT, th = pcall(love.thread.newThread, M.CODE)
  if not okT or not th then M.stats.failed = M.stats.failed + 1; return nil, tostring(th) end
  local fr = seg.frame
  local okR, e = pcall(th.start, th, req, res, src, package.path, fr and fr.dir or 0, fr and fr.ox or 0, fr and fr.oz or 0)
  if not okR then M.stats.failed = M.stats.failed + 1; return nil, tostring(e) end
  M._gen = M._gen + 1
  M.stats.started = M.stats.started + 1
  return setmetatable({ th = th, req = req, res = res, gen = M._gen, inflight = {}, n = 0, ready = false, done = {},
    startT = M.now(), lastMsgT = M.now(), errs = {}, errText = {} }, W) -- cproadgnd2: stall clock + per-chunk errors
end

-- cproadgnd2: one clock for the stall checks (love.timer in the game, os.clock in plain-Lua tests)
function M.now() return (love and love.timer and love.timer.getTime) and love.timer.getTime() or os.clock() end

local function key(cx, cz) return cx .. "," .. cz end

-- ask for a chunk mesh at a level of detail (once per key + step while in flight)
function W:request(cx, cz, step)
  local k = key(cx, cz)
  if self.inflight[k] == step then return false end
  self.inflight[k] = step
  self.n = self.n + 1
  self.req:push(("%d %d %d %d"):format(cx, cz, step, self.gen))
  M.stats.requests = M.stats.requests + 1
  return true
end

function W:pending(cx, cz) return self.inflight[key(cx, cz)] end

-- the finished results (at most `max`): { cx, cz, step, bytes, ms }
function W:poll(max)
  local out = {}
  for _ = 1, max or 4 do
    local m = self.res:pop()
    if not m then break end
    self.lastMsgT = M.now() -- cproadgnd2: any word from the thread restarts the stall clock
    if m.kind == "ready" then self.ready = true; self.readyMs = (M.now() - (self.startT or M.now())) * 1000 -- cproadgnd2
    elseif m.kind == "fatal" then self.fatal = m.err; M.stats.errors = M.stats.errors + 1
    elseif m.gen ~= self.gen then M.stats.stale = M.stats.stale + 1
    else
      local k = key(m.cx, m.cz)
      if self.inflight[k] == m.step then self.inflight[k] = nil end
      self.n = math.max(0, self.n - 1)
      if m.kind == "mesh" then
        M.stats.results = M.stats.results + 1
        M.stats.workerMs = M.stats.workerMs + (m.ms or 0)
        out[#out + 1] = m
      else
        self.lastError = m.err
        M.stats.errors = M.stats.errors + 1
        self.errs[k] = (self.errs[k] or 0) + 1 -- cproadgnd2: RoadStream builds a chunk the worker keeps failing on
        self.errText[k] = m.err
      end
    end
  end
  local okE, te = pcall(self.th.getError, self.th)
  if okE and te then self.fatal = te end
  -- cproadgnd2: a thread that is not running and left nothing on the channel (never started, killed, or a platform
  -- stand-in) answers nothing ever - RoadStream treats it like a fatal error
  if not self.fatal and not self.quitting then
    local okR, running = pcall(self.th.isRunning, self.th)
    if okR and not running and self.res:getCount() == 0 then self.fatal = "worker thread stopped without an answer" end
  end
  return out
end

function W:busy() return self.n > 0 end

function W:quit()
  self.quitting = true -- cproadgnd2
  pcall(function() self.req:clear(); self.req:push("quit") end)
  self.inflight = {}
end

return M
