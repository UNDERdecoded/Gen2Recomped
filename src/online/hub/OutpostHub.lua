-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LINK HUB'S OUTPOST SERVICE (BUILD round 5, COLOSSEUM_PLUS.md 43.35; config `outpost`, on by default): Colosseum+ players'
-- BASES (other players see them, ghosted, on their own roads) and SHARED BLUEPRINTS (publish / browse / search / download).
-- -- build5
--
-- ACCOUNTS: no sign-up. A game sends `key` = a per-hub secret (a hash of its install's private token and this hub's address,
-- outpost/OutpostOnline.key); the hub keeps only id = sha256("ob-acct:" .. key):sub(1, 16) - the public OWNER ID other players
-- see. Knowing an id does not let anyone write as it.
--
-- TCP line messages (the hub's pokeserver port), each answered once:
--   ob_me       { key, name }                       -> ob_me { id, bases, bps }
--   ob_base_put { key, name, room, s }              -> ob_ok { id }            (s = OutpostNet OB1 / OB2 base string)
--   ob_base_del { key, room }                       -> ob_ok
--   ob_bases    { room, key?, friends?, recent?, hide?, max? } -> ob_bases { room, list = { { id, name, s, t, fr } } }
--   ob_bp_put   { key, name, n, s }                 -> ob_bp_ok { code }       (s = an OBZ1: / OBT1: share code)
--   ob_bp_list  { q?, sort = "new" | "top", page?, key?, mine? } -> ob_bp_list { list = { { code, name, author, aid, n, t, dl } }, page, more }
--   ob_bp_get   { code, preview? }                  -> ob_bp { code, name, author, aid, n, s }   (preview: not a download)
--   ob_bp_del   { key, code }                       -> ob_ok
--   ob_report   { key, kind = "base" | "bp", target, why? } -> ob_ok
--   anything wrong / turned off                     -> ob_error { reason, text }
-- MODERATION: `reportHide` distinct reporters hide a base owner / a blueprint for everyone; admin commands obhide / obunhide
-- <id|code>, obreports. RATE LIMITS per account (a base put every `putEvery` s, a blueprint every `bpEvery` s) and SIZE CAPS
-- (baseMax / bpMax characters, bpPerAccount, roomsPerAccount, maxBlueprints).
-- STORE: <dataDir>/outpost/index.json (accounts, base / blueprint metadata, reports, hidden) + one file per base string
-- (bases/<id>_<room>.txt) and per blueprint code (bp/<code>.txt). Nothing personal: an owner name (12 characters, letters /
-- digits) is all.

local Json = require("src.link.Json")

local OH = {}
OH.__index = OH

OH.DEFAULTS = { enabled = true, baseMax = 32000, bpMax = 44000, bpPerAccount = 24, roomsPerAccount = 16, putEvery = 8,
                bpEvery = 20, listPage = 24, maxBlueprints = 5000, maxAccounts = 20000, reportHide = 3, basesMax = 6,
                saveSeconds = 5 }
OH.ALPHA = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" -- share codes (no 0 / O / 1 / I)

local function cfgOf(c)
  local out = {}
  for k, v in pairs(OH.DEFAULTS) do out[k] = v end
  for k, v in pairs(type(c) == "table" and c or {}) do if OH.DEFAULTS[k] ~= nil and type(v) == type(OH.DEFAULTS[k]) then out[k] = v end end
  return out
end
OH.cfgOf = cfgOf

local function sha(s)
  local ok, Crypto = pcall(require, "src.online.discord.Crypto")
  if ok and Crypto and Crypto.sha256hex then return Crypto.sha256hex(s) end
  local h = 5381 -- (fallback; never hit with the hub's own tree)
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
  return ("%08x%08x"):format(h, (h * 2654435761) % 4294967296)
end

function OH.clean(s, n) return (tostring(s or ""):upper():gsub("[^%w _%-]", ""):sub(1, n or 12)) end
function OH.room(s) local r = tostring(s or ""):gsub("^plus:", ""); if r:match("^[%w_]+$") and #r <= 40 then return r end return nil end

function OH.new(o)
  local self = setmetatable({ cfg = cfgOf(o.cfg), log = o.log, dataDir = o.dataDir, memory = o.memory, now = o.now or os.time,
    rand = o.rand or math.random, idx = { accounts = {}, bases = {}, bps = {}, reports = {}, hidden = {}, order = {} },
    mem = {}, last = {}, dirty = false, lastSave = 0, stats = { puts = 0, gets = 0, published = 0, downloads = 0, reports = 0, refused = 0 } }, OH)
  if not self.memory and self.dataDir then
    local Files = require("src.online.hub.Files")
    Files.mkdirs(self:dir("bases"))
    Files.mkdirs(self:dir("bp"))
    local t = Files.readJson(self:dir("index.json"))
    if type(t) == "table" then
      for _, k in ipairs({ "accounts", "bases", "bps", "reports", "hidden" }) do if type(t[k]) == "table" then self.idx[k] = t[k] end end
      if type(t.order) == "table" then self.idx.order = t.order end
    end
  end
  return self
end

function OH:dir(sub) return self.dataDir .. "/outpost" .. (sub and ("/" .. sub) or "") end

-- ---- blobs (one file each; memory in tests) ----------------------------------------------------------------------------------
function OH:putBlob(kind, name, text)
  if self.memory or not self.dataDir then self.mem[kind .. "/" .. name] = text; return true end
  return require("src.online.hub.Files").writeAtomic(self:dir(kind .. "/" .. name .. ".txt"), text)
end
function OH:getBlob(kind, name)
  if self.memory or not self.dataDir then return self.mem[kind .. "/" .. name] end
  return require("src.online.hub.Files").read(self:dir(kind .. "/" .. name .. ".txt"))
end
function OH:dropBlob(kind, name)
  if self.memory or not self.dataDir then self.mem[kind .. "/" .. name] = nil; return end
  os.remove(self:dir(kind .. "/" .. name .. ".txt"))
end
function OH:save(force)
  if not self.dirty then return end
  if not force and self.now() - self.lastSave < self.cfg.saveSeconds then return end
  self.dirty, self.lastSave = false, self.now()
  if self.memory or not self.dataDir then return end
  require("src.online.hub.Files").writeJson(self:dir("index.json"), self.idx)
end

-- ---- accounts ----------------------------------------------------------------------------------------------------------------
function OH.idOf(key)
  if type(key) ~= "string" or #key < 24 or #key > 128 or not key:match("^[%w]+$") then return nil end
  return sha("ob-acct:" .. key):sub(1, 16)
end
function OH:account(msg, need)
  local id = OH.idOf(msg.key)
  if not id then return nil end
  local a = self.idx.accounts[id]
  if not a then
    local n = 0
    for _ in pairs(self.idx.accounts) do n = n + 1 end
    if n >= self.cfg.maxAccounts then return nil, "full" end
    a = { name = "TRAINER", t = self.now() }
    self.idx.accounts[id] = a
    self.dirty = true
  end
  local nm = msg.owner or (msg.type ~= "ob_bp_put" and msg.name) or nil -- (a blueprint's `name` is its title; `owner` is the player's)
  if nm and OH.clean(nm) ~= "" and a.name ~= OH.clean(nm) then a.name = OH.clean(nm); self.dirty = true end
  return id, a
end

local function err(reason, text) return { type = "ob_error", reason = reason, text = text } end
OH.err = err

function OH:limited(id, what, every)
  local k = id .. ":" .. what
  local t = self.now()
  if self.last[k] and t - self.last[k] < every then return true end
  self.last[k] = t
  return false
end

-- ---- bases -------------------------------------------------------------------------------------------------------------------
function OH:basePut(msg)
  local id, a = self:account(msg)
  if not id then return err("key", "No outpost account key.") end
  local room = OH.room(msg.room)
  local s = msg.s
  if not room then return err("room", "Bad road.") end
  if type(s) ~= "string" or #s > self.cfg.baseMax then self.stats.refused = self.stats.refused + 1; return err("size", "That base is too big to share.") end
  if not (s:match("^OB1|") or s:match("^OB2|")) or s:match("[^%w|_%-~:+/=%^]") then return err("format", "Not a base string.") end
  local sroom = s:match("^OB%d|([%w_]+)|")
  if sroom ~= room then return err("format", "The base string is for another road.") end
  local mine = self.idx.bases[id] or {}
  local n = 0
  for _ in pairs(mine) do n = n + 1 end
  if not mine[room] and n >= self.cfg.roomsPerAccount then return err("rooms", "Too many shared bases.") end
  if self:limited(id, "put:" .. room, self.cfg.putEvery) then return err("slow", "Wait a moment before sharing again.") end
  mine[room] = { t = self.now(), len = #s }
  self.idx.bases[id] = mine
  self:putBlob("bases", id .. "_" .. room, s)
  self.dirty = true
  self.stats.puts = self.stats.puts + 1
  return { type = "ob_ok", id = id, name = a.name }
end

function OH:baseDel(msg)
  local id = self:account(msg)
  local room = OH.room(msg.room)
  if not (id and room) then return err("key", "No outpost account key.") end
  local mine = self.idx.bases[id]
  if mine and mine[room] then mine[room] = nil; self:dropBlob("bases", id .. "_" .. room); self.dirty = true end
  return { type = "ob_ok", id = id }
end

local function set(list, cap)
  local out = {}
  if type(list) == "table" then for i, v in ipairs(list) do if i > (cap or 64) then break end; if type(v) == "string" and v:match("^%x+$") and #v <= 32 then out[v] = i end end end
  return out
end

-- the bases on a road: friends first, then players the asker met recently, then the newest; never the asker's own, never a
-- hidden owner (the hub's moderation or the asker's own hide list)
function OH:bases(msg)
  local room = OH.room(msg.room)
  if not room then return err("room", "Bad road.") end
  local me = OH.idOf(msg.key)
  local fr, rc, hide = set(msg.friends), set(msg.recent), set(msg.hide, 256)
  local cands = {}
  for id, rooms in pairs(self.idx.bases) do
    local e = rooms[room]
    if e and id ~= me and not hide[id] and not self.idx.hidden["a:" .. id] then
      local rank = fr[id] and (0 + fr[id] / 1000) or (rc[id] and (1 + rc[id] / 1000) or (3 - math.min(1, (e.t or 0) / 4e9)))
      cands[#cands + 1] = { id = id, e = e, rank = rank }
    end
  end
  table.sort(cands, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.id < b.id end)
  local max = math.max(1, math.min(self.cfg.basesMax, tonumber(msg.max) or self.cfg.basesMax))
  local out, bytes = {}, 0
  for _, c in ipairs(cands) do
    if #out >= max then break end
    local s = self:getBlob("bases", c.id .. "_" .. room)
    if s and bytes + #s <= 200000 then
      bytes = bytes + #s
      local a = self.idx.accounts[c.id] or {}
      out[#out + 1] = { id = c.id, name = a.name or "TRAINER", s = s, t = c.e.t, fr = fr[c.id] and true or nil }
    end
  end
  self.stats.gets = self.stats.gets + 1
  return { type = "ob_bases", room = room, list = out }
end

-- ---- blueprints --------------------------------------------------------------------------------------------------------------
function OH:newCode()
  for _ = 1, 50 do
    local t = {}
    for i = 1, 6 do local k = self.rand(1, #OH.ALPHA); t[i] = OH.ALPHA:sub(k, k) end
    local c = table.concat(t)
    if not self.idx.bps[c] then return c end
  end
  return nil
end
function OH.normCode(c) c = tostring(c or ""):upper():gsub("[^%w]", ""); if #c == 6 and not c:find("[^" .. OH.ALPHA .. "]") then return c end return nil end

function OH:bpPut(msg)
  local id, a = self:account(msg)
  if not id then return err("key", "No outpost account key.") end
  local s = msg.s
  if type(s) ~= "string" or #s > self.cfg.bpMax then self.stats.refused = self.stats.refused + 1; return err("size", "That blueprint is too big to share online (export it as a file instead).") end
  if not (s:sub(1, 5) == "OBZ1:" or s:sub(1, 5) == "OBT1:") or s:find("[^%w:+/=]") then return err("format", "Not a share code.") end
  local name = OH.clean(msg.name, 32)
  if name == "" then name = "BLUEPRINT" end
  local mineN, total = 0, 0
  for _, b in pairs(self.idx.bps) do total = total + 1; if b.aid == id then mineN = mineN + 1 end; if b.aid == id and b.s0 == #s and b.name == name then return { type = "ob_bp_ok", code = b.code, again = true } end end
  if mineN >= self.cfg.bpPerAccount then return err("many", "You have shared the most blueprints this hub keeps per player. Delete one first.") end
  if total >= self.cfg.maxBlueprints then return err("full", "This hub's blueprint board is full.") end
  if self:limited(id, "bp", self.cfg.bpEvery) then return err("slow", "Wait a moment before sharing another blueprint.") end
  local code = self:newCode()
  if not code then return err("full", "No free code.") end
  local n = math.max(0, math.min(4000, math.floor(tonumber(msg.n) or 0)))
  self.idx.bps[code] = { code = code, name = name, aid = id, author = a.name, n = n, t = self.now(), dl = 0, s0 = #s }
  self.idx.order[#self.idx.order + 1] = code
  self:putBlob("bp", code, s)
  self.dirty = true
  self.stats.published = self.stats.published + 1
  return { type = "ob_bp_ok", code = code }
end

function OH:bpList(msg)
  local q = tostring(msg.q or ""):upper():gsub("[^%w _%-]", ""):sub(1, 24)
  local me = msg.mine and OH.idOf(msg.key) or nil
  local rows = {}
  for _, b in pairs(self.idx.bps) do
    if not self.idx.hidden["b:" .. b.code] and not self.idx.hidden["a:" .. tostring(b.aid)] and (not me or b.aid == me) then
      if q == "" or b.name:find(q, 1, true) or tostring(b.author):find(q, 1, true) or b.code == q then rows[#rows + 1] = b end
    end
  end
  if msg.sort == "top" then table.sort(rows, function(a, b) if a.dl ~= b.dl then return a.dl > b.dl end return a.t > b.t end)
  else table.sort(rows, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.code < b.code end) end
  local per = self.cfg.listPage
  local page = math.max(1, math.floor(tonumber(msg.page) or 1))
  local out = {}
  for i = (page - 1) * per + 1, math.min(#rows, page * per) do
    local b = rows[i]
    out[#out + 1] = { code = b.code, name = b.name, author = b.author, aid = b.aid, n = b.n, t = b.t, dl = b.dl }
  end
  return { type = "ob_bp_list", list = out, page = page, more = #rows > page * per, total = #rows }
end

function OH:bpGet(msg)
  local code = OH.normCode(msg.code)
  local b = code and self.idx.bps[code]
  if not b or self.idx.hidden["b:" .. code] then return err("gone", "No blueprint with that code.") end
  local s = self:getBlob("bp", code)
  if not s then return err("gone", "No blueprint with that code.") end
  if not msg.preview then -- (a card's turntable preview does not count as a download)
    b.dl = (b.dl or 0) + 1
    self.dirty = true
    self.stats.downloads = self.stats.downloads + 1
  end
  return { type = "ob_bp", code = code, name = b.name, author = b.author, aid = b.aid, n = b.n, s = s }
end

function OH:bpDel(msg)
  local id = self:account(msg)
  local code = OH.normCode(msg.code)
  local b = code and self.idx.bps[code]
  if not (id and b and b.aid == id) then return err("owner", "Only its author can take a blueprint down.") end
  self.idx.bps[code] = nil
  for i = #self.idx.order, 1, -1 do if self.idx.order[i] == code then table.remove(self.idx.order, i) end end
  self:dropBlob("bp", code)
  self.dirty = true
  return { type = "ob_ok", code = code }
end

function OH:report(msg)
  local id = self:account(msg)
  if not id then return err("key", "No outpost account key.") end
  local target
  if msg.kind == "base" and type(msg.target) == "string" and msg.target:match("^%x+$") and #msg.target == 16 then target = "a:" .. msg.target
  elseif msg.kind == "bp" and OH.normCode(msg.target) then target = "b:" .. OH.normCode(msg.target)
  else return err("target", "Report what?") end
  if target == "a:" .. id then return err("target", "That is yours.") end
  local r = self.idx.reports[target] or {}
  r[id] = self.now()
  self.idx.reports[target] = r
  local n = 0
  for _ in pairs(r) do n = n + 1 end
  if n >= self.cfg.reportHide and not self.idx.hidden[target] then
    self.idx.hidden[target] = { t = self.now(), auto = true }
    if self.log then self.log:info("outpost: %s hidden after %d reports", target, n) end
  end
  self.dirty = true
  self.stats.reports = self.stats.reports + 1
  return { type = "ob_ok", reported = target }
end

function OH:me(msg)
  local id, a = self:account(msg)
  if not id then return err("key", "No outpost account key.") end
  local nb, np = 0, 0
  for _ in pairs(self.idx.bases[id] or {}) do nb = nb + 1 end
  for _, b in pairs(self.idx.bps) do if b.aid == id then np = np + 1 end end
  return { type = "ob_me", id = id, name = a.name, bases = nb, bps = np }
end

OH.HANDLERS = { ob_me = "me", ob_base_put = "basePut", ob_base_del = "baseDel", ob_bases = "bases", ob_bp_put = "bpPut",
                ob_bp_list = "bpList", ob_bp_get = "bpGet", ob_bp_del = "bpDel", ob_report = "report" }
function OH:message(conn, msg)
  local h = OH.HANDLERS[msg.type]
  if not h then return err("type", "Unknown outpost request.") end
  return self[h](self, msg)
end

function OH:counts()
  local a, b, p = 0, 0, 0
  for _ in pairs(self.idx.accounts) do a = a + 1 end
  for _, rooms in pairs(self.idx.bases) do for _ in pairs(rooms) do b = b + 1 end end
  for _ in pairs(self.idx.bps) do p = p + 1 end
  return { accounts = a, bases = b, blueprints = p, stats = self.stats }
end

-- admin: obhide / obunhide <16-hex owner id | 6-letter blueprint code>, obreports
function OH:admin(cmd, arg)
  if cmd == "obreports" then
    local out = {}
    for t, r in pairs(self.idx.reports) do local n = 0; for _ in pairs(r) do n = n + 1 end; out[#out + 1] = ("%s %d%s"):format(t, n, self.idx.hidden[t] and " HIDDEN" or "") end
    table.sort(out)
    return true, out
  end
  local a = tostring(arg or "")
  local target = (a:match("^%x+$") and #a == 16) and ("a:" .. a:lower()) or (OH.normCode(a) and ("b:" .. OH.normCode(a))) or nil
  if not target then return false, "give an owner id (16 hex) or a blueprint code (6 letters)" end
  if cmd == "obhide" then self.idx.hidden[target] = { t = self.now() } else self.idx.hidden[target] = nil; self.idx.reports[target] = nil end
  self.dirty = true
  self:save(true)
  return true, (cmd == "obhide" and "hidden " or "shown ") .. target
end

---------------------------------------------------------------- into the hub
-- one line at the end of Hub.lua installs this (the file is otherwise untouched)
function OH.install(Hub)
  if Hub._outpost5 then return end
  Hub._outpost5 = true
  local oStart, oMessage, oUpdate, oStop, oServices, oStatus, oAdmin =
    Hub.start, Hub.message, Hub.update, Hub.stop, Hub.services, Hub.status, Hub.admin

  function Hub:start(...)
    local ok, why = oStart(self, ...)
    if not ok then return ok, why end
    local oc = cfgOf(self.cfg.outpost)
    if oc.enabled then
      self.outpost = OH.new({ cfg = oc, log = self.log, dataDir = self.cfg.dataDir, memory = self.opts.memory,
                              now = self.opts.outpostNow or os.time })
      self.log:info("outpost: bases + blueprints (%d accounts, %d bases, %d blueprints)", self.outpost:counts().accounts,
                    self.outpost:counts().bases, self.outpost:counts().blueprints)
    end
    return true
  end

  function Hub:message(conn, msg, line)
    local ty = msg and msg.type
    if type(ty) == "string" and ty:sub(1, 3) == "ob_" then
      local Conn = require("src.online.hub.Conn")
      local caps = self.cfg.caps
      if not Conn.allow(conn, self.now(), caps.messagesPerSecond, caps.messageBurst) then return end
      conn.lastSeen = self.now()
      if not self.outpost then return conn:send(err("off", "This Link Hub does not share outposts.")) end
      local ok, reply = pcall(self.outpost.message, self.outpost, conn, msg)
      if not ok then
        self.log:error("outpost: %s", tostring(reply))
        reply = err("error", "The hub had a problem.")
      end
      if reply then conn:send(reply) end
      return
    end
    return oMessage(self, conn, msg, line)
  end

  function Hub:update(...)
    oUpdate(self, ...)
    if self.outpost then
      local ok, e = pcall(self.outpost.save, self.outpost)
      if not ok then self.log:error("outpost: %s", tostring(e)) end
    end
  end

  function Hub:stop(...)
    if self.outpost then pcall(self.outpost.save, self.outpost, true) end
    return oStop(self, ...)
  end

  function Hub:services()
    local s = oServices(self)
    if self.outpost then s[#s + 1] = "outpost" end
    return s
  end

  function Hub:status()
    local s = oStatus(self)
    if self.outpost then s.outpost = self.outpost:counts() end
    return s
  end

  function Hub:admin(conn, msg)
    local cmd = msg and msg.cmd
    if self.outpost and (cmd == "obhide" or cmd == "obunhide" or cmd == "obreports") then
      -- (the key check stays the hub's: ask it with a harmless "status" first)
      local probe = { cmd = "status", key = msg.key }
      local replies = {}
      local fake = setmetatable({ send = function(_, m) replies[#replies + 1] = m end, close = function(_, r) conn:close(r) end }, { __index = conn })
      oAdmin(self, fake, probe)
      local r = replies[1]
      if not (r and r.ok) then return conn:send(r or { type = "hub_admin_reply", ok = false, cmd = cmd }) end
      local ok, res = self.outpost:admin(cmd, msg.arg)
      return conn:send({ type = "hub_admin_reply", ok = ok, cmd = cmd, result = res })
    end
    return oAdmin(self, conn, msg)
  end
end

OH.Json = Json
return OH
