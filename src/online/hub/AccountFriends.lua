-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct2: FRIENDS, INVITES, BLOCK AND REPORT BY LINK HUB USERNAME (docs/
-- online-accounts.md "Friends"). Part of AccountHub (it hands every acct_
-- type it doesn't know to AccountFriends.message); every request carries the
-- account id + device key (AccountHub:auth), so nobody acts for someone else.
--
-- Kept per account (accounts.json, beside acct1's fields):
--   friends {[id] = since}, reqIn {[id] = at}, reqOut {[id] = at}, blocked {[id] = at}
-- Kept in memory only (a hub restart drops them): presence (game / world,
-- polled every few seconds), the invite inbox (INVITE_TTL), rate counters.
-- Reports go to store.reports (newest REPORTS_MAX) for the hub owner.
--
-- Privacy: online state, game and world are shown to mutual friends only.
-- A blocked player can't send you requests or invites and doesn't see you:
-- the hub answers them exactly as if it had worked ("sent"), so a block is
-- never revealed. Blocking also ends the friendship and drops their
-- requests and waiting invites.
--
--   acct_friends {account, key, after?, presence? = {game, world, joinable}}
--       -> acct_friends { list = [{name, state, online, game, world, joinable}],
--                         blocked = [names], inbox = [...], cursor }
--          state: "friend" | "incoming" (they asked you) | "outgoing" (you asked)
--   acct_friend_add {name}           -> acct_ok { state = "sent" | "friend" }
--   acct_friend_answer {name, accept} -> acct_ok
--   acct_friend_remove {name}        -> acct_ok (unfriend / cancel / decline)
--   acct_block {name, on}            -> acct_ok
--   acct_report {name, reason, text?} -> acct_ok
--   acct_invite {name, secret, purpose?} -> acct_invite_ok { delivery = "online" | "stored", name }
--   acct_invite_answer {id, accept}  -> acct_ok (the sender is told)

local InviteLink = require("src.online.discord.InviteLink")

local F = {}

F.ONLINE_SECS = 40        -- polled this recently = online
F.INVITE_TTL = 900        -- an invite waits this long
F.INBOX_MAX = 20          -- items waiting per account
F.MAX_FRIENDS = 200
F.MAX_REQ_IN = 50         -- waiting requests per account (more are dropped quietly)
F.ADDS_PER_HOUR = 20      -- friend requests per account per hour
F.INVITES_PER_WINDOW = 15 -- invites per account ...
F.INVITE_WINDOW = 600     -- ... per 10 minutes
F.INVITE_GAP = 20         -- one invite per sender -> target pair this often
F.REPORTS_PER_HOUR = 5
F.REPORTS_MAX = 500
F.BLOCK_MAX = 500
F.REASONS = { spam = true, abuse = true, cheat = true, name = true, other = true }
F.PURPOSES = { world = true, battle = true, trade = true, base = true, hub = true, tournament = true }

local function err(reason, text) return { type = "acct_error", reason = reason, text = text } end

local function clean(s, n)
  if type(s) ~= "string" then return nil end
  s = s:gsub("[%c<>@`*_~|\\]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):sub(1, n or 40)
  return s ~= "" and s or nil
end

local function tbl(acc, k)
  if type(acc[k]) ~= "table" then acc[k] = {} end
  return acc[k]
end

local function count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

-- memory state on the AccountHub object
local function M(ah)
  local m = ah._friends
  if not m then
    m = { presence = {}, inbox = {}, nextId = 0, gaps = {} }
    ah._friends = m
  end
  return m
end
F.state = M

-- does `a` block `b`? (ids)
function F.blocks(ah, aId, bId)
  local a = ah.store.accounts[aId or ""]
  return a ~= nil and type(a.blocked) == "table" and a.blocked[bId or ""] ~= nil
end

function F.online(ah, id)
  local p = M(ah).presence[id]
  return p ~= nil and ah.now() - p.at <= F.ONLINE_SECS, p
end

-- may `viewer` see `target`'s online state? mutual friends, neither blocks
function F.canSee(ah, viewerId, targetId)
  local t = ah.store.accounts[targetId or ""]
  if not t or F.blocks(ah, targetId, viewerId) or F.blocks(ah, viewerId, targetId) then return false end
  return type(t.friends) == "table" and t.friends[viewerId] ~= nil
end

local function push(ah, id, item)
  local m = M(ah)
  m.nextId = m.nextId + 1
  item.id, item.at = m.nextId, ah.now()
  local list = m.inbox[id] or {}
  m.inbox[id] = list
  list[#list + 1] = item
  while #list > F.INBOX_MAX do table.remove(list, 1) end
  return item
end
F.push = push

local function dropFrom(ah, ownerId, fromId)
  local list = M(ah).inbox[ownerId]
  if not list then return end
  for i = #list, 1, -1 do if list[i].from == fromId then table.remove(list, i) end end
end

local function target(ah, me, name)
  if type(name) ~= "string" or #name > 40 then return nil, err("bad", "Type a username.") end
  local t = ah:find(name)
  if not t then return nil, err("noname", "No one on this Link Hub has that name.") end
  if t.id == me.id then return nil, err("self", "That's you.") end
  return t
end

-- a sender rate in a window (list of times on the memory state)
local function rate(ah, key, limit, window)
  return ah:allow(key, "", limit, window)
end

---------------------------------------------------------------- messages

function F.list(ah, me, msg)
  local m = M(ah)
  local p = type(msg.presence) == "table" and msg.presence or {}
  m.presence[me.id] = { at = ah.now(), game = clean(p.game, 40), world = p.loc ~= false and clean(p.world, 40) or nil, joinable = p.joinable == true or nil } -- onlmods5: loc=false (SHOW MY LOCATION off) -> no place kept
  local out = {}
  local function add(id, state)
    local o = ah.store.accounts[id]
    if not o then return end
    local e = { name = o.name, state = state }
    if state == "friend" and F.canSee(ah, me.id, id) then
      local on, pr = F.online(ah, id)
      if on then e.online, e.game, e.world, e.joinable = true, pr.game, pr.world, pr.joinable end
    end
    out[#out + 1] = e
  end
  for id in pairs(tbl(me, "friends")) do add(id, "friend") end
  for id in pairs(tbl(me, "reqIn")) do add(id, "incoming") end
  for id in pairs(tbl(me, "reqOut")) do add(id, "outgoing") end
  table.sort(out, function(a, b)
    if (a.online and 1 or 0) ~= (b.online and 1 or 0) then return a.online == true end
    return a.name:lower() < b.name:lower()
  end)
  local blocked = {}
  for id in pairs(tbl(me, "blocked")) do
    local o = ah.store.accounts[id]
    if o then blocked[#blocked + 1] = o.name end
  end
  table.sort(blocked)
  local after = tonumber(msg.after) or 0
  local inbox, cursor = {}, after
  local list = m.inbox[me.id] or {}
  for i = #list, 1, -1 do
    if ah.now() - list[i].at > F.INVITE_TTL then table.remove(list, i) end
  end
  for _, it in ipairs(list) do
    if it.id > after then
      inbox[#inbox + 1] = { id = it.id, type = it.type, fromName = it.fromName, kind = it.kind, purpose = it.purpose,
                            secret = it.secret, game = it.game, title = it.title, text = it.text, age = ah.now() - it.at }
    end
    if it.id > cursor then cursor = it.id end
  end
  return { type = "acct_friends", list = out, blocked = blocked, inbox = inbox, cursor = cursor, ttl = F.INVITE_TTL }
end

function F.add(ah, me, msg)
  local t, e = target(ah, me, msg.name)
  if not t then return e end
  local friends, out = tbl(me, "friends"), tbl(me, "reqOut")
  if friends[t.id] then return { type = "acct_ok", state = "friend", name = t.name } end
  if F.blocks(ah, me.id, t.id) then return err("blocked", "You blocked " .. t.name .. ". Unblock them first.") end
  if not rate(ah, "fadd:" .. me.id, tonumber(ah.cfg.friendsPerHour) or F.ADDS_PER_HOUR, 3600) then
    return err("slow", "You've sent a lot of friend requests. Try again later.")
  end
  -- they asked us already: that's a yes
  if tbl(me, "reqIn")[t.id] and not F.blocks(ah, t.id, me.id) then return F.answer(ah, me, { name = t.name, accept = true }) end
  if count(friends) >= F.MAX_FRIENDS then return err("full", "Your friends list is full.") end
  out[t.id] = ah.now()
  -- blocked by them, or their requests are full: looks sent, isn't delivered
  local tin = tbl(t, "reqIn")
  if not F.blocks(ah, t.id, me.id) and count(tin) < F.MAX_REQ_IN and count(tbl(t, "friends")) < F.MAX_FRIENDS then
    if not tin[me.id] then
      tin[me.id] = ah.now()
      push(ah, t.id, { type = "request", from = me.id, fromName = me.name, title = "Friend request",
                       text = me.name .. " wants to be your friend." })
    end
  end
  ah:save()
  return { type = "acct_ok", state = "sent", name = t.name }
end

function F.answer(ah, me, msg)
  local t, e = target(ah, me, msg.name)
  if not t then return e end
  local inn = tbl(me, "reqIn")
  if not inn[t.id] then return err("gone", "That request isn't there any more.") end
  inn[t.id] = nil
  tbl(t, "reqOut")[me.id] = nil
  dropFrom(ah, me.id, t.id)
  if msg.accept and not F.blocks(ah, t.id, me.id) and not F.blocks(ah, me.id, t.id) then
    if count(tbl(me, "friends")) >= F.MAX_FRIENDS then ah:save() return err("full", "Your friends list is full.") end
    tbl(me, "friends")[t.id] = ah.now()
    tbl(t, "friends")[me.id] = ah.now()
    tbl(me, "reqOut")[t.id] = nil
    tbl(t, "reqIn")[me.id] = nil
    push(ah, t.id, { type = "status", from = me.id, title = "Friend added", text = me.name .. " accepted your friend request." })
    ah:save()
    return { type = "acct_ok", state = "friend", name = t.name }
  end
  ah:save() -- a decline sends no note: the request just leaves the sender's list (they may ask again, within the rate)
  return { type = "acct_ok", state = "none", name = t.name }
end

function F.remove(ah, me, msg)
  local t, e = target(ah, me, msg.name)
  if not t then return e end
  tbl(me, "friends")[t.id], tbl(t, "friends")[me.id] = nil, nil
  tbl(me, "reqOut")[t.id], tbl(t, "reqIn")[me.id] = nil, nil
  tbl(me, "reqIn")[t.id], tbl(t, "reqOut")[me.id] = nil, nil
  dropFrom(ah, t.id, me.id)
  dropFrom(ah, me.id, t.id)
  ah:save()
  return { type = "acct_ok", state = "none", name = t.name }
end

function F.block(ah, me, msg)
  local t, e = target(ah, me, msg.name)
  if not t then return e end
  local b = tbl(me, "blocked")
  if msg.on == false then
    b[t.id] = nil
    ah:save()
    return { type = "acct_ok", state = "none", name = t.name }
  end
  if not b[t.id] and count(b) >= F.BLOCK_MAX then return err("full", "Your block list is full.") end
  b[t.id] = ah.now()
  F.remove(ah, me, { name = t.name }) -- ends the friendship, requests and invites both ways
  return { type = "acct_ok", state = "blocked", name = t.name }
end

function F.report(ah, me, msg)
  local t, e = target(ah, me, msg.name)
  if not t then return e end
  local reason = type(msg.reason) == "string" and F.REASONS[msg.reason] and msg.reason or "other"
  if not rate(ah, "frep:" .. me.id, F.REPORTS_PER_HOUR, 3600) then
    return err("slow", "You've sent a lot of reports. The hub owner will look at them.")
  end
  local list = type(ah.store.reports) == "table" and ah.store.reports or {}
  ah.store.reports = list
  list[#list + 1] = { from = me.id, about = t.id, name = t.name, reason = reason, text = clean(msg.text, 200), at = ah.now() }
  while #list > F.REPORTS_MAX do table.remove(list, 1) end
  ah.stats.reports = (ah.stats.reports or 0) + 1
  ah:save(true)
  if ah.log then ah.log:info("accounts: a player was reported (%s)", reason) end
  return { type = "acct_ok", state = "reported", name = t.name }
end

function F.invite(ah, me, msg)
  local t, e = target(ah, me, msg.name)
  if not t then return e end
  local inv = InviteLink.parse(msg.secret)
  local secret = inv and InviteLink.secret(inv)
  if not secret then return err("bad", "That invite has no code to join.") end
  if not tbl(me, "friends")[t.id] then return err("notfriend", t.name .. " isn't on your friends list.") end
  if not rate(ah, "finv:" .. me.id, F.INVITES_PER_WINDOW, F.INVITE_WINDOW) then
    return err("slow", "You've sent a lot of invites. Wait a few minutes.")
  end
  local m = M(ah)
  local pair = me.id .. ">" .. t.id
  if m.gaps[pair] and ah.now() - m.gaps[pair] < F.INVITE_GAP then
    return err("slow", "You just invited " .. t.name .. ". Give them a moment.")
  end
  m.gaps[pair] = ah.now()
  m.gapN = (m.gapN or 0) + 1
  if m.gapN > 5000 then -- forget old pairs (memory stays small on a busy hub)
    local keep, n = {}, 0
    for k, t in pairs(m.gaps) do if ah.now() - t < F.INVITE_GAP then keep[k], n = t, n + 1 end end
    m.gaps, m.gapN = keep, n
  end
  local purpose = type(msg.purpose) == "string" and F.PURPOSES[msg.purpose] and msg.purpose or inv.kind
  local on = F.online(ah, t.id)
  -- a block (either way) or a one-sided friendship: looks stored, isn't delivered
  if F.canSee(ah, me.id, t.id) then
    push(ah, t.id, { type = "invite", from = me.id, fromName = me.name, kind = inv.kind, purpose = purpose,
                     secret = secret, game = inv.game })
  else
    on = false
  end
  return { type = "acct_invite_ok", delivery = on and "online" or "stored", name = t.name }
end

local WHAT = { world = "your world", battle = "a battle", trade = "a trade", base = "your base", hub = "your Link Hub",
               tournament = "your tournament" }

function F.inviteAnswer(ah, me, msg)
  local id = tonumber(msg.id)
  local list = M(ah).inbox[me.id] or {}
  for i, it in ipairs(list) do
    if it.id == id then
      table.remove(list, i)
      if it.type == "invite" and it.from and not F.blocks(ah, me.id, it.from) then
        local what = WHAT[it.purpose or it.kind] or "your invite"
        push(ah, it.from, { type = "status", from = me.id, title = msg.accept and "Invite accepted" or "Invite declined",
                            text = msg.accept and (me.name .. " is joining " .. what .. "...") or (me.name .. " can't come right now.") })
      end
      return { type = "acct_ok" }
    end
  end
  return { type = "acct_ok", gone = true }
end

local HANDLERS = {
  acct_friends = F.list, acct_friend_add = F.add, acct_friend_answer = F.answer, acct_friend_remove = F.remove,
  acct_block = F.block, acct_report = F.report, acct_invite = F.invite, acct_invite_answer = F.inviteAnswer,
}
F.HANDLERS = HANDLERS

-- AccountHub.message's fallback: a reply, or nil for "not mine"
function F.message(ah, conn, msg)
  local h = HANDLERS[msg.type]
  if not h then return nil end
  local me = ah:auth(msg)
  if not me then
    if not ah:allow("signinfail", conn and conn.ip or "?", 30, 60) then return err("slow", "Too many tries. Wait a minute.") end
    return err("signin", "This device is signed out. Use RECOVER with your recovery code.")
  end
  return h(ah, me, msg)
end

return F
