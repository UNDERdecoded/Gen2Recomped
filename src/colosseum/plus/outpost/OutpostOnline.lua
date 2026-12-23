-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS ONLINE, BUILD round 5 (COLOSSEUM_PLUS.md 43.35 - 43.37): the game's side of the Link Hub's OUTPOST SERVICE
-- (src/online/hub/OutpostHub.lua). -- build5
--   * THE HUB: POKEPORT_OUTPOST_HUB (a private / local hub, the harness), else the official server (src/online/OfficialHub; its
--     address is never shown: every text goes through OfficialHub.mask). POKEPORT_OUTPOST_OFFLINE=1 or the BASE tab's ONLINE
--     switch turns it all off.
--   * THE ACCOUNT: key = a hash of this install's private token (src/online/world/Identity) and the hub's address - never the
--     token itself; the hub keeps a hash of the key (the public OWNER ID).
--   * ONE REQUEST AT A TIME, each its own short TCP exchange (discord/HubApi.request's newline-JSON) inside a Util.job, so a
--     frame never waits on the network; replies land in callbacks.
--   * BASES: the road's other bases (friends first, then players met recently, then the newest; capped per road) fetched on
--     entering a road and every ROAD_TTL s; the player's own base sent (OB2, OutpostNet.encode2) a few seconds after it changes.
--   * BLUEPRINTS: publish (a share code), the board (NEWEST / TOP / MINE, search), one blueprint's code on demand (the card's
--     3D turntable), download into the library, take down your own.
--   * SOCIAL: FRIENDS (added from a visited base), HIDDEN owners (never drawn, never asked for), RECENT owners; REPORT (the hub
--     hides an owner / a blueprint after enough players report it). Saved in colosseum_plus/online/outpost_social.txt.
-- M.transport(address, msg) -> reply | nil, why may be replaced (the tests: an in-process hub).

local Net = require("src.colosseum.plus.outpost.OutpostNet")

local M = {}
M.ROAD_TTL = 120
M.PUT_DELAY = 6
M.PUT_EVERY = 12
M.MAX_BASES = 4
M.BP_MAX = 44000
M.DOWN_WAIT = 180 -- s without asking after the hub did not answer (an older hub without the outpost service stays silent)
M.SOCIAL = "colosseum_plus/online/outpost_social.txt"
M.transport = nil
M.fs = nil
M.queue, M.job = {}, nil
M.roads = {}       -- [room] = { t, list = { { id, name, base, fr, t } }, pending }
M.board = nil      -- { key, list, page, more, total, t, pending }
M.bps = {}         -- [code] = { bp, s, name, author, n } (fetched blueprints)
M.downloaded = {}  -- [code] = library entry id
M.version = 0      -- bumps when a road's bases change (outpost/OutpostVisit rebuilds)
M.stats = { sent = 0, ok = 0, failed = 0, puts = 0, fetched = 0, published = 0, downloads = 0, reports = 0 }
M.status = "OFFLINE"

local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ outpost online: %s", s) end) end
local function mask(s) local ok, O = pcall(require, "src.online.OfficialHub"); return (ok and O.mask) and O.mask(tostring(s)) or tostring(s) end
M.mask = mask
local function now() return (love and love.timer and love.timer.getTime and love.timer.getTime()) or os.clock() end
M.now = now

-- ---- settings, the hub, the key ----------------------------------------------------------------------------------------------
function M.fsys()
  if M.fs then return M.fs end
  local lf = love and love.filesystem
  if not lf then return nil end
  return {
    read = function(p) local ok, s = pcall(lf.read, p); return ok and s or nil end,
    write = function(p, s) pcall(lf.createDirectory, p:match("^(.*)/[^/]+$") or ""); local ok, r = pcall(lf.write, p, s); return ok and r and true or false end,
  }
end

M.social = nil
function M.loadSocial()
  if M.social then return M.social end
  local so = { friends = {}, hidden = {}, recent = {}, off = false }
  local fs = M.fsys()
  local text = fs and fs.read(M.SOCIAL)
  for l in tostring(text or ""):gmatch("[^\r\n]+") do
    local k, id, rest = l:match("^(%a+)%s*(%x*)%s*(.*)$")
    if k == "friend" and #id == 16 then so.friends[id] = rest ~= "" and rest or "TRAINER"
    elseif k == "hide" and #id == 16 then so.hidden[id] = true
    elseif k == "recent" and #id == 16 then so.recent[#so.recent + 1] = id
    elseif k == "off" then so.off = true end
  end
  M.social = so
  return so
end
function M.saveSocial()
  local so = M.loadSocial()
  local out = { "# Colosseum+ outposts online: friends / hidden / recent owners (BUILD r5)" }
  if so.off then out[#out + 1] = "off" end
  for id, nm in pairs(so.friends) do out[#out + 1] = ("friend %s %s"):format(id, nm) end
  for id in pairs(so.hidden) do out[#out + 1] = "hide " .. id end
  for i, id in ipairs(so.recent) do if i <= 32 then out[#out + 1] = "recent " .. id end end
  local fs = M.fsys()
  if fs then fs.write(M.SOCIAL, table.concat(out, "\n") .. "\n") end
end

function M.enabled()
  local v = os.getenv("POKEPORT_OUTPOST_OFFLINE")
  if v and v ~= "" and v ~= "0" then return false end
  return not M.loadSocial().off and M.address() ~= nil
end
function M.setOn(on) M.loadSocial().off = not on; M.saveSocial(); M.roads = {}; M.downUntil = nil; M.version = M.version + 1 end

function M.address()
  local env = os.getenv("POKEPORT_OUTPOST_HUB")
  if env and env ~= "" then return env end
  local ok, O = pcall(require, "src.online.OfficialHub")
  return ok and O.address and O.address() or nil
end
function M.hubName()
  local a = M.address()
  if not a then return "NO HUB" end
  local ok, O = pcall(require, "src.online.OfficialHub")
  if ok and O.isOfficial and O.isOfficial(a) then return O.NAME end
  return mask(a:match("^127%.") and "LOCAL HUB" or "LINK HUB")
end

M._key = nil
function M.key()
  local a = M.address() or ""
  if M._key and M._key[1] == a then return M._key[2] end
  local ok, Identity = pcall(require, "src.online.world.Identity")
  local k = ok and Identity.hash("outpost:" .. Identity.token() .. ":" .. a):sub(1, 40) or nil
  M._key = { a, k }
  return k
end

function M.ownerName()
  local okF, f = pcall(function() return require("src.colosseum.plus.outpost.Outpost").session().field:field() end)
  local okN, names = pcall(function() return require("src.colosseum.field.FieldNames").get(okF and f or nil) end)
  local n = okN and names and names.player or "WES"
  return (tostring(n):upper():gsub("[^%w _%-]", ""):sub(1, 12))
end

-- ---- the request queue -------------------------------------------------------------------------------------------------------
local function defaultTransport(address, msg)
  local HubApi = require("src.online.discord.HubApi")
  return HubApi.request(address, msg, { timeout = 8 })
end

-- msg -> cb(reply | nil, why) later (cb also gets ob_error replies as nil, text)
function M.request(msg, cb)
  if not M.enabled() then if cb then cb(nil, "offline") end; return false end
  if M.downUntil and now() < M.downUntil then if cb then cb(nil, M.status) end; return false end -- build5: the hub did not answer a moment ago
  msg.key = msg.key or M.key()
  M.queue[#M.queue + 1] = { msg = msg, cb = cb }
  return true
end

function M.tick(dt)
  if M.job then
    local st = M.job.job:update()
    if st ~= "running" then
      local q = M.job
      M.job = nil
      local reply, why = nil, nil
      if st == "done" then reply = M.job0r(q.job) else why = q.job.reason end
      if reply and reply.type == "ob_error" then why = reply.text or reply.reason; reply = nil end
      if reply then M.stats.ok = M.stats.ok + 1; M.status = "ONLINE: " .. M.hubName()
      else M.stats.failed = M.stats.failed + 1; why = mask(why or "the hub did not answer"); M.lastError = why
        if why:find("reach") or why:find("answer") or why:find("sockets") then M.status = "OFFLINE: " .. why; M.downUntil = now() + M.DOWN_WAIT end -- (a hub without the service, or none: wait before asking again)
      end
      if q.cb then local ok, e = pcall(q.cb, reply, why); if not ok then log("callback: " .. tostring(e)) end end
    end
  end
  if not M.job and #M.queue > 0 then
    local q = table.remove(M.queue, 1)
    local address = M.address()
    local Util = require("src.online.net.Util")
    q.job = Util.job(function() return (M.transport or defaultTransport)(address, q.msg) end)
    M.job = q
    M.stats.sent = M.stats.sent + 1
  end
end
function M.job0r(job) return job.results and job.results[1] or job.result end
function M.busy() return M.job ~= nil or #M.queue > 0 end
-- tests: run the queue until it is empty
function M.drain(max) for _ = 1, max or 200 do M.tick(0); if not M.busy() then return true end end; return false end

-- ---- bases -------------------------------------------------------------------------------------------------------------------
local function idList(t) local out = {}; for id in pairs(t) do out[#out + 1] = id end; table.sort(out); return out end

function M.wantRoad(room, force)
  if not (room and M.enabled()) then return nil end
  local r = M.roads[room]
  if r and (r.pending or (not force and now() - r.t < M.ROAD_TTL)) then return r end
  r = r or { t = 0, list = {} }
  r.pending = true
  M.roads[room] = r
  local so = M.loadSocial()
  M.request({ type = "ob_bases", room = room, friends = idList(so.friends), recent = so.recent, hide = idList(so.hidden), max = M.MAX_BASES }, function(reply, why)
    r.pending, r.t = false, now()
    if not reply then r.why = why; return end
    local list = {}
    for _, e in ipairs(reply.list or {}) do
      local base = type(e.s) == "string" and Net.decodeAny(e.s)
      if base and type(e.id) == "string" and not so.hidden[e.id] then
        list[#list + 1] = { id = e.id, name = tostring(e.name or "TRAINER"):sub(1, 12), base = base, fr = so.friends[e.id] ~= nil, t = e.t }
        Net.seen[e.id] = { room = room, base = base, t = os.time(), name = e.name }
      end
    end
    local sig = {}
    for _, e in ipairs(list) do sig[#sig + 1] = e.id .. ":" .. tostring(e.t) .. ":" .. tostring(e.fr) end
    sig = table.concat(sig, ",")
    r.list = list
    M.stats.fetched = M.stats.fetched + 1
    if r.sig ~= sig then r.sig = sig; M.version = M.version + 1 end -- (an unchanged road is not rebuilt)
  end)
  return r
end
function M.roadBases(room) local r = M.roads[room]; return r and r.list or {} end

-- the player's own base: sent PUT_DELAY s after its last change (and at most every PUT_EVERY s)
M.mine = {} -- [room] = { sig, changed, sent, sentSig }
function M.syncBase(room, base, sig)
  if not (room and base and M.enabled()) then return end
  local m = M.mine[room] or {}
  M.mine[room] = m
  if m.sig ~= sig then m.sig = sig; m.changed = now() end
  if m.sentSig == sig or m.inflight then return end
  if now() - (m.changed or 0) < M.PUT_DELAY or now() - (m.sent or -1e9) < M.PUT_EVERY then return end
  local s, why = Net.encode2(room, base)
  if not s then m.sentSig = sig; m.why = why; return end
  m.inflight = true
  m.sent = now()
  M.request({ type = "ob_base_put", room = room, s = s, name = M.ownerName() }, function(reply, w)
    m.inflight = false
    if reply then m.sentSig = sig; m.id = reply.id; M.myId = reply.id; M.stats.puts = M.stats.puts + 1 else m.why = w end
  end)
end

-- ---- social ------------------------------------------------------------------------------------------------------------------
function M.addFriend(id, name) local so = M.loadSocial(); so.friends[id] = tostring(name or "TRAINER"):sub(1, 12); M.saveSocial(); return true end
function M.unfriend(id) local so = M.loadSocial(); so.friends[id] = nil; M.saveSocial() end
function M.isFriend(id) return M.loadSocial().friends[id] ~= nil end
function M.hide(id)
  local so = M.loadSocial()
  so.hidden[id] = true
  so.friends[id] = nil
  M.saveSocial()
  for _, r in pairs(M.roads) do for i = #r.list, 1, -1 do if r.list[i].id == id then table.remove(r.list, i) end end end
  Net.seen[id] = nil
  M.version = M.version + 1
end
function M.met(id)
  local so = M.loadSocial()
  for i = #so.recent, 1, -1 do if so.recent[i] == id then table.remove(so.recent, i) end end
  table.insert(so.recent, 1, id)
  while #so.recent > 32 do table.remove(so.recent) end
end
function M.report(kind, target, cb)
  M.stats.reports = M.stats.reports + 1
  return M.request({ type = "ob_report", kind = kind, target = target }, cb)
end

-- ---- blueprints --------------------------------------------------------------------------------------------------------------
function M.publishCode(code, name, n, cb)
  if type(code) ~= "string" then if cb then cb(nil, "code") end; return false end
  if #code > M.BP_MAX then if cb then cb(nil, "TOO BIG TO SHARE ONLINE - EXPORT IT AS A FILE") end; return false end
  return M.request({ type = "ob_bp_put", s = code, name = name, n = n, owner = M.ownerName() }, function(reply, why)
    if reply then M.stats.published = M.stats.published + 1; M.board = nil end
    if cb then cb(reply, why) end
  end)
end
function M.publish(bp, cb)
  local Lib = require("src.colosseum.plus.outpost.OutpostLibrary")
  local code, why = Lib.shareCode(bp)
  if not code then if cb then cb(nil, why) end; return false end
  return M.publishCode(code, bp.name, #bp.pieces, cb)
end

-- the board: opts { q, sort = "new" | "top", mine, page }
function M.boardKey(o) return ("%s|%s|%s|%d"):format(o.q or "", o.sort or "new", tostring(o.mine or false), o.page or 1) end
function M.browse(o, force)
  o = o or {}
  local key = M.boardKey(o)
  local b = M.board
  if b and b.key == key and (b.pending or (not force and now() - b.t < 30)) then return b end
  b = { key = key, list = (b and b.key == key) and b.list or {}, t = 0, pending = true, o = o }
  M.board = b
  M.request({ type = "ob_bp_list", q = o.q, sort = o.sort, mine = o.mine, page = o.page or 1 }, function(reply, why)
    b.pending, b.t = false, now()
    if not reply then b.why = why; return end
    b.list, b.more, b.total, b.page = reply.list or {}, reply.more, reply.total, reply.page
  end)
  return b
end

-- counted = a real download (the board's DL count); else a preview (the card's turntable)
function M.fetchBp(code, cb, counted)
  local c = M.bps[code]
  if c and c.bp and not counted then if cb then cb(c) end; return c end
  if c and c.pending then return c end
  c = c or {}
  c.pending = true
  M.bps[code] = c
  M.request({ type = "ob_bp_get", code = code, preview = (not counted) or nil }, function(reply, why)
    c.pending = false
    if not reply then c.why = why; if cb then cb(nil, why) end; return end
    local Lib = require("src.colosseum.plus.outpost.OutpostLibrary")
    local bp, w = Lib.fromCode(reply.s)
    if not bp then c.why = "BROKEN BLUEPRINT (" .. tostring(w) .. ")"; if cb then cb(nil, c.why) end; return end
    c.bp, c.s, c.name, c.author, c.n, c.aid = bp, reply.s, reply.name, reply.author, reply.n, reply.aid
    if cb then cb(c) end
  end)
  return c
end

-- download into the library (a file like any saved blueprint, its author kept in the name)
function M.download(code, cb)
  return M.fetchBp(code, function(c, why)
    if not c then if cb then cb(nil, why) end; return end
    local Lib = require("src.colosseum.plus.outpost.OutpostLibrary")
    local id, w = Lib.save(c.bp, c.name)
    if id then M.downloaded[code] = id; M.stats.downloads = M.stats.downloads + 1 end
    if cb then cb(id, w) end
  end, true)
end

function M.unpublish(code, cb)
  return M.request({ type = "ob_bp_del", code = code }, function(reply, why) if reply then M.board = nil end; if cb then cb(reply, why) end end)
end

-- the library's SHARE button sends here (OutpostLibrary.transport: build4's hook)
function M.install()
  local Lib = require("src.colosseum.plus.outpost.OutpostLibrary")
  if M._libT and Lib.transport == M._libT then return end
  M._libT = function(msg) if type(msg) == "table" and msg.op == "bp_put" then M.publishCode(msg.s, msg.name, nil, function(r, why) M.lastShare = r and r.code or nil; M.lastShareWhy = why end) end end
  Lib.transport = M._libT
end

return M
