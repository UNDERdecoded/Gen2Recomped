-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- priv1: PRIVACY, GROUPS AND VERIFIED NAMES (docs/online-accounts.md
-- "Privacy, groups and channels"). Part of AccountHub (AccountHub.message
-- asks AccountSocial.message first; one line), on top of acct2's friends.
--
-- Kept per account (accounts.json, beside acct1/acct2's fields):
--   view   "everyone" | "friends" | "group"   who you see / who sees you in
--          the hub's worlds (SYMMETRIC: two players see each other only when
--          BOTH modes allow it; blocks always hide, both ways)
--   access "private" | "friends" | "public"   MY GAME: who may JOIN what you
--          have open (private = invite only)
--   group  the id of the group you are in (store.groups[id] = { name, owner,
--          members = {[id] = since} })
-- Kept in memory only: group invites (GROUP_INVITE_TTL), world tickets
-- (TICKET_TTL), the open-game secrets from presence, a change counter (gen)
-- the hub's worlds (WorldVis) watch to re-check who sees whom.
--
-- Nothing here ever sends an account id to another player: names only.
--
-- Messages (every one carries account + key, like acct2's):
--   acct_friends {...}  (acct2's poll) -> acct2's answer + `social` =
--       { view, access, ticket, group = {name, owner, you, members = [{name,
--         online}]}?, invites = [{id, fromName, group}] }, and on friends
--       whose MY GAME lets you in: `access`, `join` (their invite secret).
--       The poll's presence may carry `access` and `secret` (the game's open
--       session's invite secret; kept only when access ~= private).
--   acct_social_set {view?, access?}          -> acct_ok { view, access }
--   acct_group_create {name}                  -> acct_ok { group }
--   acct_group_invite {name}  (owner; friends only) -> acct_ok
--   acct_group_answer {id, accept}            -> acct_ok
--   acct_group_leave {}                       -> acct_ok
--   acct_group_kick {name}   (owner)          -> acct_ok
--   acct_games {}   PUBLIC games now (no blocks either way) -> acct_games { list = [{name, game, world, join}] }
--   priv2: acct_world_verify {tk, chal, tkp}  (a player-hosted world's host asks about a joiner)
--          -> acct_world_who { ok, name?, friend?, group?, invited?, blocked? }
--   priv2: acct_group_say {text} -> acct_ok { n }; the poll's social.gchat = { n, lines } after presence.gchat
--   priv3: acct_friends_say {text} -> acct_ok { n }; the poll's social.fchat = { n, lines } after presence.fchat;
--          hub-world proofs bound to the address the game dialled (S.proof addr, S.worldAddrs)

local InviteLink = require("src.online.discord.InviteLink")
local Crypto = require("src.online.discord.Crypto")

local S = {}

S.VIEWS = { everyone = true, friends = true, group = true }
S.ACCESS = { private = true, friends = true, public = true }
S.GROUP_MAX = 12
S.GROUP_NAME_MIN, S.GROUP_NAME_MAX = 3, 20
S.GROUP_INVITE_TTL = 900
S.GROUP_INVITES_PER_HOUR = 20
S.SETS_PER_MINUTE = 30
S.TICKET_TTL = 120
S.GAMES_MAX = 50

local function err(reason, text) return { type = "acct_error", reason = reason, text = text } end
local function F() return require("src.online.hub.AccountFriends") end

local function M(ah)
  local m = ah._social
  if not m then
    m = { tickets = {}, ticketOf = {}, invites = {}, nextId = 0, gen = 1, nTickets = 0 }
    ah._social = m
  end
  return m
end
S.state = M

function S.bump(ah) local m = M(ah) m.gen = m.gen + 1 end
function S.gen(ah) return M(ah).gen end

local function groups(ah)
  if type(ah.store.groups) ~= "table" then ah.store.groups = {} end
  return ah.store.groups
end

function S.view(ah, id)
  local a = ah.store.accounts[id or ""]
  return a and S.VIEWS[a.view] and a.view or "everyone"
end
function S.access(ah, id)
  local a = ah.store.accounts[id or ""]
  return a and S.ACCESS[a.access] and a.access or "friends"
end
function S.groupOf(ah, id)
  local a = ah.store.accounts[id or ""]
  local g = a and a.group and groups(ah)[a.group]
  if g and g.members and g.members[id] then return a.group, g end
  return nil
end
function S.blocks(ah, a, b) return F().blocks(ah, a, b) or F().blocks(ah, b, a) end
function S.friends(ah, a, b) return F().canSee(ah, a, b) end

-- does `a`'s mode let `b` in?  (both directions must, for a pair to see each other)
function S.allows(ah, a, b)
  local mode = S.view(ah, a)
  if mode == "everyone" then return true end
  if mode == "friends" then return S.friends(ah, a, b) end
  local ga = S.groupOf(ah, a)
  return ga ~= nil and ga == S.groupOf(ah, b)
end

-- may accounts a and b see each other in a hub world? (symmetric; blocks win)
function S.pairVisible(ah, a, b)
  if a == b then return true end
  if S.blocks(ah, a, b) then return false end
  return S.allows(ah, a, b) and S.allows(ah, b, a)
end

---------------------------------------------------------------- tickets

-- a short-lived world ticket for this account: "<handle>.<secret>". The game
-- never sends the secret anywhere: a hub world gives each connection its own
-- challenge (w_info.chal) and the game answers w_hello { tk = handle, tkp =
-- hex HMAC-SHA256(secret, "priv1-world:" .. chal) } (S.proof). So a world that
-- isn't the hub's learns nothing it could replay at the hub. Never the
-- account id or key.
function S.ticket(ah, me)
  local m = M(ah)
  local t = ah.now()
  local cur = m.ticketOf[me.id]
  local e = cur and m.tickets[cur]
  if e and t - e.at < S.TICKET_TTL / 2 then return cur .. "." .. e.secret end
  local handle = Crypto.token(12)
  local secret = Crypto.token(18)
  m.tickets[handle] = { id = me.id, at = t, secret = secret }
  m.ticketOf[me.id] = handle
  m.nTickets = m.nTickets + 1
  if m.nTickets > 4000 then
    local keep, n = {}, 0
    for k, v in pairs(m.tickets) do if t - v.at < S.TICKET_TTL then keep[k], n = v, n + 1 end end
    m.tickets, m.nTickets = keep, n
  end
  return handle .. "." .. secret
end

-- the game's answer to a world's challenge (also used by WorldClient)
-- priv2: `host` = the Link Hub name of a PLAYER-HOSTED world's host (w_info.gate):
-- the proof is bound to that host, so no host can replay it at the hub's
-- worlds or at another player's world (the hub checks it against the name
-- of the account that asks, acct_world_verify)
-- priv3: `addr` = the "ip:port" the game itself DIALLED to reach a hub world
-- (w_info.bind == 3): the proof is bound to that address, so a hostile host
-- that poses as a hub world (a challenge without `gate`) gets a proof for ITS
-- OWN address, which the real hub world turns down (S.resolveTicket with
-- the hub world's own addresses). Not a TLS channel binding: someone ON the
-- path to the hub's real address could still relay (docs: the TLS gap).
function S.proof(secret, chal, host, addr)
  local Kdf = require("src.online.accounts.Kdf")
  if type(host) == "string" and host ~= "" then -- priv2
    return Crypto.hex(Kdf.hmac(tostring(secret), "priv2-host:" .. host:lower() .. ":" .. tostring(chal)))
  end
  if type(addr) == "string" and addr ~= "" then -- priv3
    return Crypto.hex(Kdf.hmac(tostring(secret), "priv3-world:" .. addr:lower() .. ":" .. tostring(chal)))
  end
  return Crypto.hex(Kdf.hmac(tostring(secret), "priv1-world:" .. tostring(chal)))
end

-- a world's check: handle + this connection's challenge + the proof -> account id
-- priv3: `addrs` = a hub world's own addresses ({ "ip:port", ... }): only a
-- proof bound to one of them counts (an unbound priv1 proof is refused)
function S.resolveTicket(ah, handle, chal, proof, host, addrs)
  if type(handle) ~= "string" or #handle < 8 or #handle > 64 then return nil end
  if type(chal) ~= "string" or #chal < 8 or #chal > 64 or type(proof) ~= "string" or #proof ~= 64 then return nil end
  local e = M(ah).tickets[handle]
  if not e or ah.now() - e.at > S.TICKET_TTL then return nil end
  if not ah.store.accounts[e.id] then return nil end
  if type(addrs) == "table" and not host then -- priv3
    for _, a in ipairs(addrs) do
      if type(a) == "string" and Crypto.equal(S.proof(e.secret, chal, nil, a), proof:lower()) then return e.id end
    end
    return nil
  end
  if not Crypto.equal(S.proof(e.secret, chal, host), proof:lower()) then return nil end
  return e.id
end

-- priv3: a hub world's own addresses, from its world code (LAN + public
-- endpoints, the world port) plus config accounts.worldAddrs (extra
-- "ip:port" a proxy / NAT forwards). Never logged.
function S.worldAddrs(w, extra)
  local out, seen = {}, {}
  local function add(a) if type(a) == "string" and a ~= "" and not seen[a:lower()] then seen[a:lower()] = true out[#out + 1] = a:lower() end end
  local okI, InviteCode = pcall(require, "src.online.InviteCode")
  local okU, Util = pcall(require, "src.online.net.Util")
  if okI and okU and w and type(w.code) == "string" then
    local inv = InviteCode.decode(w.code)
    if type(inv) == "table" then
      local port = tonumber(inv.port) or 7777
      if Util.isIPv4(inv.lan) then add(Util.endpoint(inv.lan, port)) end
      if Util.isIPv4(inv.public) then add(Util.endpoint(inv.public, tonumber(inv.publicPort) or port)) end
    end
  end
  for _, a in ipairs(type(extra) == "table" and extra or {}) do add(a) end
  return out
end

---------------------------------------------------------------- priv2: player-hosted worlds

S.WORLD_INVITE_TTL = 1800 -- an invite sent through the hub lets that friend into a PRIVATE world this long
S.VERIFIES_PER_MINUTE = 120

-- acct_invite (acct2) went out: remember host > friend for PRIVATE worlds
function S.noteInvite(ah, me, name)
  local t = type(name) == "string" and #name <= 40 and ah:find(name) or nil
  if not t then return end
  local m = M(ah)
  m.worldInvites = m.worldInvites or {}
  m.worldInvites[me.id .. ">" .. t.id] = ah.now()
  m.nWorldInv = (m.nWorldInv or 0) + 1
  if m.nWorldInv > 4000 then
    local keep, n = {}, 0
    for k, at in pairs(m.worldInvites) do if ah.now() - at < S.WORLD_INVITE_TTL then keep[k], n = at, n + 1 end end
    m.worldInvites, m.nWorldInv = keep, n
  end
end

-- the HOST of a player-hosted world asks who a joiner is: the joiner's ticket
-- handle + the host's challenge + the joiner's host-bound proof. The answer
-- carries the joiner's name and how they relate to the host - never an id.
-- acct_world_verify { tk, chal, tkp } -> acct_world_who { ok, name?, friend?, group?, invited?, blocked? }
function S.worldVerify(ah, me, msg)
  if not ah:allow("wver:" .. me.id, "", S.VERIFIES_PER_MINUTE, 60) then return err("slow", "Too many checks. Wait a minute.") end
  local id = S.resolveTicket(ah, msg.tk, msg.chal, msg.tkp, me.name)
  if not id or id == me.id then return { type = "acct_world_who", ok = false } end
  local o = ah.store.accounts[id]
  local inv = M(ah).worldInvites and M(ah).worldInvites[me.id .. ">" .. id]
  local g1, g2 = S.groupOf(ah, me.id), S.groupOf(ah, id)
  return { type = "acct_world_who", ok = true, name = o.name,
           blocked = S.blocks(ah, me.id, id) or nil,
           friend = S.friends(ah, me.id, id) or nil,
           group = (g1 ~= nil and g1 == g2) or nil,
           invited = (inv and ah.now() - inv < S.WORLD_INVITE_TTL) or nil }
end

---------------------------------------------------------------- priv2: GROUP chat across worlds

S.GCHAT_KEEP = 50
S.GCHAT_PER_10S = 8

-- one GROUP line (from a hub world's GROUP channel or acct_group_say): kept
-- for the poll (players in other games / player-hosted worlds) and handed to
-- every hub world (S.install's fan-out) except the one it came from
function S.groupLine(ah, fromId, text, origin)
  local gid = S.groupOf(ah, fromId)
  local o = ah.store.accounts[fromId or ""]
  if not (gid and o and type(text) == "string" and text ~= "") then return nil end
  local m = M(ah)
  m.gchat = m.gchat or {}
  local box = m.gchat[gid] or { n = 0, lines = {} }
  m.gchat[gid] = box
  box.n = box.n + 1
  local line = { n = box.n, at = ah.now(), from = fromId, name = o.name, text = text }
  box.lines[#box.lines + 1] = line
  while #box.lines > S.GCHAT_KEEP do table.remove(box.lines, 1) end
  for _, fn in ipairs(m.groupSinks or {}) do pcall(fn, gid, line, origin) end
  return line
end

function S.groupSay(ah, me, msg)
  if not S.groupOf(ah, me.id) then return err("nogroup", "You're not in a group.") end
  if not ah:allow("gsay:" .. me.id, "", S.GCHAT_PER_10S, 10) then return err("slow", "Slow down!") end
  local P = require("src.online.world.WorldProtocol")
  local text = P.cleanText(msg.text, P.CHAT_MAX)
  if not text then return err("bad", "Nothing to say.") end
  local okF, CF = pcall(require, "src.online.world.ChatFilter")
  if okF and CF.censor then text = CF.censor(text) end
  local line = S.groupLine(ah, me.id, text, nil)
  return { type = "acct_ok", n = line and line.n }
end

-- the poll's share: lines after the game's cursor (presence.gchat), never
-- from someone either side blocks; no cursor = just the newest number
local function groupChatFor(ah, me, cursor)
  local gid = S.groupOf(ah, me.id)
  if not gid then return nil end
  local box = M(ah).gchat and M(ah).gchat[gid] or { n = 0, lines = {} }
  local out = {}
  cursor = tonumber(cursor)
  if cursor and cursor < box.n then
    for _, l in ipairs(box.lines) do
      if l.n > cursor and l.from ~= me.id and not S.blocks(ah, me.id, l.from) then out[#out + 1] = { n = l.n, name = l.name, text = l.text } end
    end
  end
  return { n = box.n, lines = out }
end

---------------------------------------------------------------- priv3: FRIENDS chat across worlds

S.FCHAT_KEEP = 200

-- may `to` hear a FRIENDS line from `from`? mutual friends who may see each
-- other (view modes, symmetric; blocks either way hide)
function S.friendHears(ah, to, from)
  return to ~= from and S.friends(ah, to, from) and S.pairVisible(ah, to, from) and true or false
end

-- one FRIENDS line (a hub world's FRIENDS channel or acct_friends_say): kept
-- for the poll (friends in other games / player-hosted worlds) and handed to
-- every other hub world (S.install's fan-out). One ring for the hub, a
-- global line number; memory only.
function S.friendLine(ah, fromId, text, origin)
  local o = ah.store.accounts[fromId or ""]
  if not (o and type(text) == "string" and text ~= "") then return nil end
  local m = M(ah)
  m.fchat = m.fchat or { n = 0, lines = {} }
  local box = m.fchat
  box.n = box.n + 1
  local line = { n = box.n, at = ah.now(), from = fromId, name = o.name, text = text }
  box.lines[#box.lines + 1] = line
  while #box.lines > S.FCHAT_KEEP do table.remove(box.lines, 1) end
  for _, fn in ipairs(m.friendSinks or {}) do pcall(fn, line, origin) end
  return line
end

function S.friendSay(ah, me, msg)
  if not ah:allow("fsay:" .. me.id, "", S.GCHAT_PER_10S, 10) then return err("slow", "Slow down!") end
  local P = require("src.online.world.WorldProtocol")
  local text = P.cleanText(msg.text, P.CHAT_MAX)
  if not text then return err("bad", "Nothing to say.") end
  local okF, CF = pcall(require, "src.online.world.ChatFilter")
  if okF and CF.censor then text = CF.censor(text) end
  local line = S.friendLine(ah, me.id, text, nil)
  return { type = "acct_ok", n = line and line.n }
end

local function friendChatFor(ah, me, cursor)
  local box = M(ah).fchat or { n = 0, lines = {} }
  local out = {}
  cursor = tonumber(cursor)
  if cursor and cursor < box.n then
    for _, l in ipairs(box.lines) do
      if l.n > cursor and S.friendHears(ah, me.id, l.from) then out[#out + 1] = { n = l.n, name = l.name, text = l.text } end
    end
  end
  return { n = box.n, lines = out }
end

function S.addFriendSink(ah, fn)
  local m = M(ah)
  m.friendSinks = m.friendSinks or {}
  m.friendSinks[#m.friendSinks + 1] = fn
end

---------------------------------------------------------------- groups

local function cleanGroupName(s)
  if type(s) ~= "string" then return nil end
  s = s:gsub("[%c<>@`*_~|\\]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if #s < S.GROUP_NAME_MIN or #s > S.GROUP_NAME_MAX then return nil end
  local okF, CF = pcall(require, "src.online.world.ChatFilter")
  if okF and CF.contains(s) then return nil end
  return s
end

local function count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

local function groupView(ah, me)
  local gid, g = S.groupOf(ah, me.id)
  if not gid then return nil end
  local list = {}
  for id in pairs(g.members) do
    local o = ah.store.accounts[id]
    if o then
      local e = { name = o.name, owner = id == g.owner or nil }
      if id ~= me.id and not S.blocks(ah, me.id, id) then e.online = (F().online(ah, id)) or nil end
      if id == me.id then e.you = true end
      list[#list + 1] = e
    end
  end
  table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
  local owner = ah.store.accounts[g.owner or ""]
  return { name = g.name, owner = owner and owner.name or nil, you = g.owner == me.id and "owner" or "member",
           members = list, max = S.GROUP_MAX }
end

local function leave(ah, me)
  local gid, g = S.groupOf(ah, me.id)
  me.group = nil
  if not gid then return end
  g.members[me.id] = nil
  if count(g.members) == 0 then
    groups(ah)[gid] = nil
  elseif g.owner == me.id then -- the longest-standing member takes over
    local best, at = nil, math.huge
    local function nm(id) local o = ah.store.accounts[id] return o and o.name:lower() or "" end
    for id, since in pairs(g.members) do
      local t = tonumber(since) or 0
      if t < at or (t == at and best and nm(id) < nm(best)) then best, at = id, t end -- ties: by name (stable)
    end
    g.owner = best
  end
  for id, inv in pairs(M(ah).invites) do if inv.gid == gid and inv.from == me.id then M(ah).invites[id] = nil end end
end

function S.groupCreate(ah, me, msg)
  local name = cleanGroupName(msg.name)
  if not name then return err("bad", ("Group names are %d-%d letters, nothing rude."):format(S.GROUP_NAME_MIN, S.GROUP_NAME_MAX)) end
  if not ah:allow("gset:" .. me.id, "", S.SETS_PER_MINUTE, 60) then return err("slow", "Too many changes. Wait a minute.") end
  leave(ah, me)
  local gid
  repeat gid = "g" .. Crypto.token(9) until not groups(ah)[gid]
  groups(ah)[gid] = { name = name, owner = me.id, members = { [me.id] = ah.now() }, created = ah.now() }
  me.group = gid
  ah:save()
  S.bump(ah)
  return { type = "acct_ok", group = groupView(ah, me) }
end

function S.groupInvite(ah, me, msg)
  local gid, g = S.groupOf(ah, me.id)
  if not gid then return err("nogroup", "Make a group first.") end
  if g.owner ~= me.id then return err("owner", "Only the group's leader can invite.") end
  local t = type(msg.name) == "string" and #msg.name <= 40 and ah:find(msg.name) or nil
  if not t then return err("noname", "No one on this Link Hub has that name.") end
  if t.id == me.id then return err("self", "That's you.") end
  if g.members[t.id] then return err("already", t.name .. " is in your group.") end
  if not ah:allow("ginv:" .. me.id, "", S.GROUP_INVITES_PER_HOUR, 3600) then return err("slow", "You've sent a lot of group invites. Try later.") end
  if count(g.members) >= S.GROUP_MAX then return err("full", "Your group is full.") end
  if not S.friends(ah, me.id, t.id) then return err("notfriend", t.name .. " isn't on your friends list.") end
  local m = M(ah)
  for id, inv in pairs(m.invites) do if inv.to == t.id and inv.gid == gid then m.invites[id] = nil end end
  m.nextId = m.nextId + 1
  m.invites[m.nextId] = { id = m.nextId, from = me.id, to = t.id, gid = gid, at = ah.now() }
  return { type = "acct_ok", state = "invited", name = t.name }
end

function S.groupAnswer(ah, me, msg)
  local m = M(ah)
  local inv = m.invites[tonumber(msg.id) or -1]
  if not inv or inv.to ~= me.id then return { type = "acct_ok", gone = true } end
  m.invites[inv.id] = nil
  if not msg.accept then return { type = "acct_ok", state = "declined" } end
  local g = groups(ah)[inv.gid]
  if not g or S.blocks(ah, me.id, inv.from) then return err("gone", "That group is gone.") end
  if count(g.members) >= S.GROUP_MAX then return err("full", "That group is full.") end
  leave(ah, me)
  g.members[me.id] = ah.now()
  me.group = inv.gid
  ah:save()
  S.bump(ah)
  return { type = "acct_ok", state = "joined", group = groupView(ah, me) }
end

function S.groupLeave(ah, me)
  if not S.groupOf(ah, me.id) then return { type = "acct_ok", state = "none" } end
  leave(ah, me)
  ah:save()
  S.bump(ah)
  return { type = "acct_ok", state = "left" }
end

function S.groupKick(ah, me, msg)
  local gid, g = S.groupOf(ah, me.id)
  if not gid then return err("nogroup", "You're not in a group.") end
  if g.owner ~= me.id then return err("owner", "Only the group's leader can remove players.") end
  local t = type(msg.name) == "string" and #msg.name <= 40 and ah:find(msg.name) or nil
  if not (t and g.members[t.id]) or t.id == me.id then return err("noname", "They aren't in your group.") end
  g.members[t.id] = nil
  t.group = nil
  ah:save()
  S.bump(ah)
  return { type = "acct_ok", state = "removed", name = t.name }
end

---------------------------------------------------------------- settings

function S.set(ah, me, msg)
  if not ah:allow("sset:" .. me.id, "", S.SETS_PER_MINUTE, 60) then return err("slow", "Too many changes. Wait a minute.") end
  local changed = false
  if msg.view ~= nil then
    if not S.VIEWS[msg.view] then return err("bad", "Unknown view mode.") end
    if me.view ~= msg.view then me.view, changed = msg.view, true end
  end
  if msg.access ~= nil then
    if not S.ACCESS[msg.access] then return err("bad", "Unknown game setting.") end
    if me.access ~= msg.access then me.access, changed = msg.access, true end
    local p = F().state(ah).presence[me.id]
    if p and msg.access == "private" then p.secret = nil end
    if p then p.access = msg.access end
  end
  if changed then ah:save() S.bump(ah) end
  return { type = "acct_ok", view = S.view(ah, me.id), access = S.access(ah, me.id) }
end

-- the open-game secret from a poll's presence (kept only when joinable)
local function cleanSecret(s)
  if type(s) ~= "string" or #s > 200 then return nil end
  local inv = InviteLink.parse(s)
  return inv and InviteLink.secret(inv) or nil
end

function S.games(ah, me)
  local out = {}
  local pres = F().state(ah).presence
  for id, p in pairs(pres) do
    if id ~= me.id and p.secret and S.access(ah, id) == "public" and (F().online(ah, id)) and not S.blocks(ah, me.id, id) then
      local o = ah.store.accounts[id]
      if o then out[#out + 1] = { name = o.name, game = p.game, world = p.world, join = p.secret, at = p.at } end
    end
  end
  table.sort(out, function(a, b) return (a.at or 0) > (b.at or 0) end)
  while #out > S.GAMES_MAX do out[#out] = nil end
  for _, e in ipairs(out) do e.at = nil end
  return { type = "acct_games", list = out }
end

-- acct2's poll, plus what priv1 adds
function S.poll(ah, me, msg)
  local r = F().HANDLERS.acct_friends(ah, me, msg)
  local p = F().state(ah).presence[me.id]
  local pin = type(msg.presence) == "table" and msg.presence or {}
  local acc = S.access(ah, me.id)
  if p then
    p.access = acc
    p.secret = acc ~= "private" and cleanSecret(pin.secret) or nil
    if pin.loc == false then p.world, p.noloc = nil, true else p.noloc = nil end -- onlmods5: SHOW MY LOCATION off: the hub keeps no place, so friends / PUBLIC GAMES never get one
  end
  -- friends whose MY GAME lets us in
  for _, e in ipairs(r.list or {}) do
    if e.online then
      local o = ah:find(e.name)
      local op = o and F().state(ah).presence[o.id]
      local oa = o and S.access(ah, o.id)
      if op and op.secret and (oa == "friends" or oa == "public") then e.access, e.join = oa, op.secret
      elseif o then e.access = oa end
    end
  end
  local invites = {}
  local m = M(ah)
  for id, inv in pairs(m.invites) do
    if ah.now() - inv.at > S.GROUP_INVITE_TTL or not groups(ah)[inv.gid] then m.invites[id] = nil
    elseif inv.to == me.id and not S.blocks(ah, me.id, inv.from) then
      local from = ah.store.accounts[inv.from]
      invites[#invites + 1] = { id = id, fromName = from and from.name, group = groups(ah)[inv.gid].name }
    end
  end
  table.sort(invites, function(a, b) return a.id < b.id end)
  r.social = { view = S.view(ah, me.id), access = acc, ticket = S.ticket(ah, me), group = groupView(ah, me),
               invites = invites, gchat = groupChatFor(ah, me, pin.gchat), -- priv2: GROUP lines from other worlds
               fchat = friendChatFor(ah, me, pin.fchat) } -- priv3: FRIENDS lines from other worlds / games
  return r
end

local HANDLERS = {
  acct_friends = S.poll, acct_social_set = S.set, acct_games = S.games,
  acct_group_create = S.groupCreate, acct_group_invite = S.groupInvite, acct_group_answer = S.groupAnswer,
  acct_group_leave = S.groupLeave, acct_group_kick = S.groupKick,
  acct_world_verify = S.worldVerify, acct_group_say = S.groupSay, -- priv2
  acct_friends_say = S.friendSay, -- priv3
}
S.HANDLERS = HANDLERS
-- acct2 requests that change who sees whom: the worlds re-check after them
local BUMPS = { acct_friend_answer = true, acct_friend_remove = true, acct_block = true }

-- AccountHub.message asks here first: a reply, or nil for "not mine"
function S.message(ah, conn, msg)
  local h = HANDLERS[msg.type]
  if not h then
    if msg.type == "acct_invite" then -- priv2: an invite through the hub also opens the sender's PRIVATE world to that friend
      local r = F().message(ah, conn, msg)
      local me = r and r.type == "acct_invite_ok" and ah:auth(msg)
      if me then S.noteInvite(ah, me, msg.name) end
      return r
    end
    if BUMPS[msg.type] then
      local r = F().message(ah, conn, msg)
      if r and r.type == "acct_ok" then S.bump(ah) end
      return r
    end
    return nil
  end
  local me = ah:auth(msg)
  if not me then
    if not ah:allow("signinfail", conn and conn.ip or "?", 30, 60) then return err("slow", "Too many tries. Wait a minute.") end
    return err("signin", "This device is signed out. Use RECOVER with your recovery code.")
  end
  return h(ah, me, msg)
end

---------------------------------------------------------------- the hub's worlds

-- what a world (WorldVis) asks about members; ids stay inside the hub
function S.resolver(hub)
  local function ah() return hub.accounts end
  return {
    ticket = function(handle, chal, proof, addrs) local a = ah() return a and S.resolveTicket(a, handle, chal, proof, nil, addrs) end, -- priv3: + the world's own addresses
    name = function(id) local a = ah() local o = a and a.store.accounts[id or ""] return o and o.name end,
    visible = function(x, y) local a = ah() return a ~= nil and S.pairVisible(a, x, y) end,
    allows = function(x, y) local a = ah() if not a then return true end return S.allows(a, x, y) end,
    view = function(id) local a = ah() return a and S.view(a, id) or "everyone" end,
    blocks = function(x, y) local a = ah() return a ~= nil and S.blocks(a, x, y) end,
    friends = function(x, y) local a = ah() return a ~= nil and S.friends(a, x, y) end,
    group = function(id) local a = ah() return a and (S.groupOf(a, id)) end,
    gen = function() local a = ah() return a and S.gen(a) or 0 end,
    -- priv2: a GROUP line said in a hub world -> kept + fanned out to the other worlds
    groupSay = function(id, text, origin) local a = ah() return a and S.groupLine(a, id, text, origin) end,
    -- priv3: a FRIENDS line said in a hub world -> kept + fanned out; who may hear it
    friendSay = function(id, text, origin) local a = ah() return a and S.friendLine(a, id, text, origin) end,
    friendHears = function(to, from) local a = ah() return a ~= nil and S.friendHears(a, to, from) end,
  }
end

-- priv2: every hub world hears GROUP lines said elsewhere (the world they came from already has them)
function S.addGroupSink(ah, fn)
  local m = M(ah)
  m.groupSinks = m.groupSinks or {}
  m.groupSinks[#m.groupSinks + 1] = fn
end

-- AccountHub.install calls this (one line): every world on the hub gets the
-- visibility layer once the accounts are up
function S.install(Hub)
  if Hub._priv1 then return end
  Hub._priv1 = true
  local oStart = Hub.start
  function Hub:start(...)
    local ok, why = oStart(self, ...)
    if not ok then return ok, why end
    if self.accounts then
      local WorldVis = require("src.online.world.WorldVis")
      local res = S.resolver(self)
      local vises = {}
      for _, w in ipairs(self.worlds or { self.world }) do
        if w and w.host then
          local okA, vis = pcall(WorldVis.attach, w.host, res)
          if okA and vis then vises[#vises + 1] = vis end
          if okA and vis then vis.addrs = S.worldAddrs(w, self.cfg and self.cfg.accounts and self.cfg.accounts.worldAddrs) end -- priv3: proofs bound to this world's address
        end
      end
      S.addGroupSink(self.accounts, function(gid, line, origin) -- priv2: cross-world GROUP chat
        for _, vis in ipairs(vises) do
          if vis.host ~= origin then pcall(vis.groupDeliver, vis, gid, line) end
        end
      end)
      S.addFriendSink(self.accounts, function(line, origin) -- priv3: cross-world FRIENDS chat
        for _, vis in ipairs(vises) do
          if vis.host ~= origin then pcall(vis.friendDeliver, vis, line) end
        end
      end)
    end
    return true
  end
end

return S
