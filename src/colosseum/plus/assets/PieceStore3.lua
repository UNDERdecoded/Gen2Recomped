-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- OUTPOST-BUILD-3 (-- obuild3; user: "we get quite a bit of lag when opening the outpost menu and switching tabs"): THE CUT PIECES
-- KEPT. A disc piece (assets/Pieces.cutModel) was cut out of its whole source room every session: the room's model read,
-- unpacked, its triangles sorted into islands - one long frame for one crate. Now
--   * a finished cut (a few KB) is kept in the PLAYER'S OWN save folder (M.DIR), made from the player's own imported cache at
--     run time; the next session reads it back instead of the room. Nothing of it is in the repo or leaves the machine.
--   * the first cut of all can be made by a WORKER thread: M.want(field, ref, scale) -> "ready" | "pending" | "no"; the outpost
--     menu shows its plain card while a piece is pending, a visited base waits for its pieces. Pieces.fieldModel itself never
--     waits: called for a piece that is not ready it cuts it on the spot, exactly as before.
--   * a kept cut is used only when everything it came from is the same: the cut's rules (Pieces.VERSION), the room's file in the
--     cache (its name is its content's hash), the piece's definition and scale; and its own length and checksum are right. Anything
--     else: cut again and written over.
-- M.ON = false: every cut from its room, on the spot, nothing kept.

local M = {}
M.ON = true
M.ASYNC = true
M.FORMAT = "CPS3"
M.DIR = "colosseum_plus/pieces"
M.MAX_FILE = 4 * 1024 * 1024 -- bytes: a bigger cut (a whole hall) is not kept
M.MAX_PENDING = 64
M.stats = { hits = 0, misses = 0, bad = 0, jobs = 0, done = 0, failed = 0, writes = 0 }

local floor = math.floor
M.FIELDS = { "box", "pick", "tol", "mats", "dropMats", "drop", "also", "minTris", "pivot", "scale", "yaw" } -- all that Pieces.select / cut read

local function plain(v, d)
  local t = type(v)
  if t == "number" or t == "string" or t == "boolean" then return v end
  if t ~= "table" or d > 5 then return nil end
  local o = {}
  for k, x in pairs(v) do if type(k) == "number" or type(k) == "string" then o[k] = plain(x, d + 1) end end
  return o
end
-- what the cut needs of a piece's definition (plain data: it goes to the worker)
function M.cutDef(def)
  local o = {}
  for _, k in ipairs(M.FIELDS) do o[k] = plain(def[k], 0) end
  return o
end
local function ser(v)
  if type(v) == "number" then return ("%.9g"):format(v) end
  if type(v) ~= "table" then return tostring(v) end
  local ks = {}
  for k in pairs(v) do ks[#ks + 1] = k end
  table.sort(ks, function(a, b) if type(a) == type(b) then return a < b end return type(a) == "number" end)
  local o = {}
  for i, k in ipairs(ks) do o[i] = tostring(k) .. "=" .. ser(v[k]) end
  return "{" .. table.concat(o, ",") .. "}"
end
M.ser = ser
function M.sum(s)
  local a, b = 1, 0
  for i = 1, #s, 4096 do
    local t = { s:byte(i, math.min(#s, i + 4095)) }
    for k = 1, #t do a = a + t[k]; b = b + a end
    a, b = a % 65521, b % 65521
  end
  return b * 65536 + a
end

-- the fingerprint of a cut: everything it depends on (one line)
function M.stamp(P, ref, def, roomFile, scale)
  return table.concat({ M.FORMAT, tostring(P.VERSION), tostring(P.ZFIX), tostring(P.TOL), tostring(ref), tostring(roomFile), ("%.9g"):format(scale or 1), ser(M.cutDef(def)) }, "|"):gsub("[\r\n]", " ")
end
function M.pathOf(ref, scale, stamp)
  return ("%s/%s_%s_%08x.pc"):format(M.DIR, (tostring(ref):gsub("[^%w_%-]", "_")):sub(1, 60), ("%g"):format(scale or 1):gsub("[^%w]", "_"), M.sum(stamp) % 4294967296)
end

-- ---- the file: header, fingerprint, the cut's facts, the bytes -----------------------------------------------------------------
local NUMS, LISTS = { "tris", "verts", "mats", "scale", "zfix" }, { "bmin", "bmax", "pivot", "srcMin", "srcMax", "matMap" }
function M.pack(stamp, bytes, info)
  local w = {}
  for _, k in ipairs(NUMS) do if info[k] then w[#w + 1] = k .. "=" .. ("%.17g"):format(info[k]) end end
  for _, k in ipairs(LISTS) do
    if info[k] then local l = {}; for i, v in ipairs(info[k]) do l[i] = ("%.17g"):format(v) end; w[#w + 1] = k .. "=" .. table.concat(l, ",") end
  end
  return ("%s %d %d\n%s\n%s\n"):format(M.FORMAT, #bytes, M.sum(bytes), stamp, table.concat(w, " ")) .. bytes
end
function M.unpack(data, stamp)
  if type(data) ~= "string" then return nil, "none" end
  local n, sum, st, facts, at = data:match("^" .. M.FORMAT .. " (%d+) (%d+)\n([^\n]*)\n([^\n]*)\n()")
  if not n then return nil, "format" end
  if st ~= stamp then return nil, "stamp" end
  if #data - at + 1 ~= tonumber(n) then return nil, "length" end
  local bytes = data:sub(at)
  if M.sum(bytes) ~= tonumber(sum) then return nil, "sum" end
  local info = { ms = 0 }
  for k, v in facts:gmatch("(%w+)=(%S+)") do
    if v:find(",", 1, true) or k == "matMap" then local l = {}; for x in v:gmatch("[^,]+") do l[#l + 1] = tonumber(x) end; info[k] = l else info[k] = tonumber(v) end
  end
  if not (info.bmin and info.bmax and info.matMap and #info.bmin == 3 and #info.bmax == 3) then return nil, "facts" end
  return bytes, info
end

-- ---- reading / writing ---------------------------------------------------------------------------------------------------------
M.mem = {} -- [path] = { bytes, info } made by the worker and not used yet
local function lf() return love and love.filesystem end
local function readFile(path)
  local F = lf()
  if not (F and F.read and F.getInfo) then return nil end
  local ok, inf = pcall(F.getInfo, path)
  if not (ok and inf) then return nil end
  local okR, d = pcall(F.read, path)
  return okR and type(d) == "string" and d or nil
end
-- only the outposts' build pieces are kept (some thirty small files); every other room's borrowed pieces are cut as before
function M.scope(ref)
  if M.ALL then return true end
  if not M.refs then
    local ok, D = pcall(require, "src.colosseum.plus.outpost.OutpostData")
    if not (ok and type(D) == "table" and type(D.BUILDS) == "table") then return false end
    local t = {}
    for _, bd in ipairs(D.BUILDS) do if bd.piece then t[bd.piece] = true end end
    M.refs = t
  end
  return M.refs[ref] == true
end
local function key(P, field, ref, def, room, scale)
  if not M.scope(ref) then return nil end
  local rec = P.roomRec(field.index, room)
  if not (rec and rec.file) then return nil end
  local stamp = M.stamp(P, ref, def, rec.file, scale)
  return M.pathOf(ref, scale, stamp), stamp, rec
end

-- -> bytes, info, the room's index row | nil (not kept: the caller cuts it)
function M.get(P, field, ref, def, room, scale)
  if not M.ON then return nil end
  local path, stamp, rec = key(P, field, ref, def, room, scale)
  if not path then return nil end
  M.poll()
  local e = M.mem[path]
  if e then M.mem[path] = nil; M.stats.hits = M.stats.hits + 1; return e.bytes, e.info, rec end
  local data = readFile(path)
  if not data then M.stats.misses = M.stats.misses + 1; return nil end
  local bytes, info = M.unpack(data, stamp)
  if not bytes then M.stats.bad = M.stats.bad + 1; M.lastBad = tostring(info); return nil end
  M.stats.hits = M.stats.hits + 1
  return bytes, info, rec
end

-- keep a cut made on the spot (written by the worker; without one it is simply not kept)
function M.put(P, field, ref, def, room, scale, bytes, info)
  if not M.ON or type(bytes) ~= "string" or #bytes > M.MAX_FILE then return false end
  local path, stamp = key(P, field, ref, def, room, scale)
  if not path then return false end
  local full = M.full(path)
  if not (full and M.start()) then return false end
  M.req:push({ op = "write", full = full, data = M.pack(stamp, bytes, info) })
  M.stats.writes = M.stats.writes + 1
  return true
end
function M.full(path)
  local F = lf()
  if not (F and F.getSaveDirectory and F.createDirectory) then return nil end
  if not M.madeDir then local ok, r = pcall(F.createDirectory, M.DIR); if not (ok and r) then return nil end; M.madeDir = true end
  local ok, d = pcall(F.getSaveDirectory)
  return ok and type(d) == "string" and d ~= "" and (d .. "/" .. path) or nil
end

-- ---- the worker ----------------------------------------------------------------------------------------------------------------
-- (it ends by itself after IDLE s without work, so the rooms it unpacked are freed)
M.CODE = [[
-- colo_piecestore3
local req, ack = ...
require("love.filesystem")
require("love.data")
local P = require("src.colosseum.plus.assets.Pieces")
local S = require("src.colosseum.plus.assets.PieceStore3")
local Cmdl = require("src.colosseum.CmdlFormat")
local rooms, order = {}, {}
local function put(full, data)
  local tmp = full .. ".tmp3"
  local h = io.open(tmp, "wb")
  if not h then return false end
  local a = h:write(data)
  local b = h:close()
  if a and b then os.remove(full); if os.rename(tmp, full) then return true end end
  os.remove(tmp)
  return false
end
while true do
  local job = req:demand(6)
  if job == nil then
    ack:push({ op = "idle" })
    job = req:demand(1)
    if job == nil then break end
  end
  if job == "quit" then break end
  if job.op == "write" then pcall(put, job.full, job.data)
  elseif job.op == "cut" then
    local ok, bytes, info = pcall(function()
      local g = rooms[job.file]
      if not g then
        local raw = assert(Cmdl.decompress(job.stored))
        g = assert(P.geo(raw))
        rooms[job.file] = g; order[#order + 1] = job.file
        if #order > 2 then rooms[table.remove(order, 1)] = nil; collectgarbage() end
      end
      return P.cut(g, job.def, { scale = job.scale })
    end)
    if ok and bytes then
      ack:push({ op = "cut", path = job.path, bytes = bytes, info = info })
      if job.full and #bytes <= S.MAX_FILE then pcall(put, job.full, S.pack(job.stamp, bytes, info)) end
    else ack:push({ op = "cut", path = job.path, err = tostring(ok and info or bytes) }) end
  end
end
]]
function M.start()
  if M.th then
    local ok, run = pcall(M.th.isRunning, M.th)
    if ok and run then return true end
    local okE, e = pcall(M.th.getError, M.th)
    if okE and e then M.lastError = tostring(e); M.dead = true end
    M.poll(); M.th = nil
    for p in pairs(M.pend) do M.pend[p] = nil end -- (jobs it never answered: asked again, or cut on the spot)
  end
  if M.dead or not (love and love.thread and love.thread.newThread and love.thread.newChannel) then return false end
  local ok = pcall(function()
    M.req, M.ack = love.thread.newChannel(), love.thread.newChannel()
    local t = love.thread.newThread(M.CODE)
    t:start(M.req, M.ack)
    M.th = t
  end)
  if not ok then M.dead = true; M.th = nil; return false end
  local okR, run = pcall(M.th.isRunning, M.th)
  if not (okR and run) then M.dead = true; M.th = nil; return false end
  return true
end
M.pend, M.nPend, M.fail = {}, 0, {}
function M.poll()
  if not M.ack then return end
  while true do
    local r = M.ack:pop()
    if not r then break end
    if r.op == "idle" then M.last = nil
    elseif r.op == "cut" then
      M.pend[r.path] = nil
      if r.bytes then M.mem[r.path] = { bytes = r.bytes, info = r.info }; M.stats.done = M.stats.done + 1
      else M.fail[r.path] = r.err or "?"; M.stats.failed = M.stats.failed + 1 end
    end
  end
end

-- can `ref` be had without a long frame? "ready" (a model already made, a kept cut, not a disc cut at all, or no worker: go
-- ahead) | "pending" (the worker is on it: ask again)
function M.want(field, ref, scale)
  if not (M.ON and M.ASYNC and field and field.index and field.cache) then return "ready" end
  local P = require("src.colosseum.plus.assets.Pieces")
  local Catalog = require("src.colosseum.plus.assets.Catalog")
  local def, theme = Catalog.get(ref)
  if not def or def.kit then return "ready" end
  local own4 = def.model -- hitch1
  if def.disc and not P.NO_DISC then def = Catalog.discDef(def) end
  if own4 and not (def and def.box) then -- hitch1: one of our own models: converted by a worker of its own (assets/GlbStore4)
    local okG, w = pcall(function()
      local B = package.loaded["src.colosseum.plus.PlusBoot"]
      local s = B and B.active
      return require("src.colosseum.plus.assets.GlbStore4").want(s and s.watcher and s.watcher.content or P.content, own4, field)
    end)
    return okG and w or "ready"
  end
  if not def or not def.box then return "ready" end
  scale = scale or 1
  local hit = field.models and field.models[("piece:%s@%g/v%d"):format(ref, scale, P.VERSION)]
  if hit and hit.tc == field.texCache then return "ready" end
  local room = def.room or (theme and theme.room)
  if P.rooms[room] then return "ready" end -- (its room is unpacked already: the cut alone is short)
  local path, stamp, rec = key(P, field, ref, def, room, scale)
  if not path then return "ready" end
  M.poll()
  if M.mem[path] or M.fail[path] then return "ready" end
  if M.pend[path] then
    if M.start() and M.pend[path] then return "pending" end
    return "ready"
  end
  local F = lf()
  if F and F.getInfo then
    local ok, inf = pcall(F.getInfo, path)
    if ok and inf then return "ready" end
  end
  local n = 0
  for _ in pairs(M.pend) do n = n + 1 end
  if n >= M.MAX_PENDING then return "pending" end
  if not M.start() then return "ready" end
  local stored = M.last and M.last.file == rec.file and M.last.stored -- (one room's file kept while its pieces are asked for)
  if not stored then
    local okR
    okR, stored = pcall(field.cache.read, field.cache, rec.file)
    if not (okR and type(stored) == "string") then return "ready" end
    M.last = { file = rec.file, stored = stored }
  end
  M.pend[path] = true
  M.stats.jobs = M.stats.jobs + 1
  M.req:push({ op = "cut", path = path, full = M.full(path), stamp = stamp, file = rec.file, stored = stored, def = M.cutDef(def), scale = scale })
  return "pending"
end

return M
