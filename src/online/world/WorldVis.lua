-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- priv1: WHO SEES WHOM IN A WORLD, AND CHAT CHANNELS (docs/online-accounts.md
-- "Privacy, groups and channels").
--
-- The Link Hub's worlds get a visibility layer (WorldVis.attach(host, res),
-- from AccountSocial.install): a member who joins with a hub world ticket
-- (w_hello.tk, from the account poll) is VERIFIED - the world shows the
-- account name with a verified mark (publicMember.v) - and the account's VIEW
-- MODE applies: EVERYONE / FRIENDS ONLY / GROUP ONLY. Two members see each
-- other only when BOTH modes allow it (symmetric) and neither blocks the
-- other. A member without a ticket counts as EVERYONE and is never seen by,
-- and never sees, anyone in a private mode.
--
-- The host itself enforces it: a member is never sent w_join / w_pos / w_look
-- / w_chat / w_emote / w_left about someone it can't see (each member keeps a
-- `seen` set; WorldHost.broadcast asks `passes`), can't invite or whisper
-- them, and the Colosseum+ base service ("obase") and co-op invites ask the
-- same rule. When friends / blocks / groups / modes change on the hub (its
-- change counter `gen`), every pair is checked again: newly visible players
-- arrive as w_join, hidden ones leave as w_left { reason = "hidden" }.
--
-- Chat channels (w_chat.ch; any world - TEAM and whisper work without
-- accounts too): "world" (default: everyone you see), "team" (your co-op
-- team), "group" (your hub group), "friends" (mutual friends), "w" (whisper
-- to `to`). The host's rate limit and filter run first (WorldHost.onChat).

local P = require("src.online.world.WorldProtocol")

local V = {}
V.__index = V
V.CHANNELS = { world = true, team = true, group = true, friends = true, w = true }
V.CHECK_EVERY = 0.5

function V.attach(host, res)
  local vis = setmetatable({ host = host, res = res or {}, gen = nil, at = -math.huge }, V)
  host.vis = vis
  for _, m in pairs(host.members or {}) do vis:seed(m) end
  return vis
end

-- a member that was in before the layer came: it has seen everyone
function V:seed(m)
  if m.seen then return end
  m.seen = {}
  for pid in pairs(self.host.members) do m.seen[pid] = true end
end

-- the first w_info to a new connection carries its own challenge (the game
-- answers it with its ticket's proof, never the ticket's secret)
function V:infoFor(m)
  local okC, Crypto = pcall(require, "src.online.discord.Crypto")
  m.chal = okC and Crypto.token(12) or tostring(math.random(1e9)) .. tostring(math.random(1e9))
  local info = self.host:infoMessage()
  info.chal = m.chal
  if self.addrs then info.bind = 3 end -- priv3: answer with a proof bound to the address you dialled
  return info
end

-- w_hello: the ticket handle + proof for this connection's challenge -> the
-- verified account (never sent anywhere)
function V:hello(member, msg)
  member.seen = {}
  member.acct, member.verified = nil, nil
  local id = self.res.ticket and member.chal and self.res.ticket(msg.tk, member.chal, msg.tkp, self.addrs) or nil -- priv3: self.addrs = this world's own addresses (AccountSocial.install)
  member.chal = nil
  if not id then return end
  member.acct, member.verified = id, true
  local name = self.res.name and self.res.name(id)
  if type(name) == "string" and name ~= "" then member.name = name end
  -- one account, one member: the older record goes (a dropped connection)
  for _, other in pairs(self.host.members) do
    if other ~= member and other.acct == id and not other.isLocal then self.host:remove(other, "replaced") end
  end
end

local function modeOf(self, m)
  if not m.acct then return "everyone" end
  return self.res.view and self.res.view(m.acct) or "everyone"
end

-- may a and b (members) see each other? symmetric
function V:canSee(a, b)
  if a == b or a.isLocal or b.isLocal then return true end
  if a.acct and b.acct then
    if self.res.visible then return self.res.visible(a.acct, b.acct) and true or false end
    return true
  end
  return modeOf(self, a) == "everyone" and modeOf(self, b) == "everyone"
end

function V:canSeePid(pa, pb)
  local a, b = self.host.members[pa], self.host.members[pb]
  if not (a and b) then return false end
  return self:canSee(a, b)
end

-- the welcome roster: only who this member may see
function V:rosterFor(member)
  member.seen = member.seen or {}
  local list = {}
  for pid, m in pairs(self.host.members) do
    if self:canSee(member, m) then
      list[#list + 1] = P.publicMember(m, member, require("src.online.world.RoomShare").same) -- onlmods5: hidden members' maps only to the same map
      member.seen[pid] = true
    end
  end
  table.sort(list, function(x, y) return x.pid < y.pid end)
  return list
end

-- WorldHost.broadcast: may `m` be told this message?
function V:passes(m, msg)
  local subject = tonumber(msg.pid) or (type(msg.member) == "table" and tonumber(msg.member.pid)) or nil
  if not subject or subject == m.pid or not m.seen then return true end
  local t = msg.type
  if t == "w_join" then
    local s = self.host.members[subject]
    if s and self:canSee(m, s) then m.seen[subject] = true return true end
    return false
  elseif t == "w_left" then
    local k = m.seen[subject]
    m.seen[subject] = nil
    return k and true or false
  end
  return m.seen[subject] and true or false
end

-- has `m` been told about `other`? (arrival snapshots, invites)
function V:knows(m, other)
  if not m.seen or m == other then return true end
  return m.seen[other.pid] and true or false
end

local function tellServices(self, a, b, visible)
  for _, svc in pairs(self.host.services or {}) do
    if type(svc) == "table" and svc.onVisibility then pcall(svc.onVisibility, a.pid, b.pid, visible) end
  end
end

-- check every pair again (after the hub's gen moved)
function V:refresh()
  local host = self.host
  local changed = 0
  for _, a in pairs(host.members) do
    if a.seen and not a.isLocal then
      for pid, b in pairs(host.members) do
        if b ~= a then
          local vis = self:canSee(a, b)
          if vis and not a.seen[pid] then
            a.seen[pid] = true
            host:sendTo(a, { type = "w_join", member = P.publicMember(b, a, require("src.online.world.RoomShare").same), quiet = true }) -- onlmods5: + viewer
            tellServices(self, a, b, true)
            changed = changed + 1
          elseif not vis and a.seen[pid] then
            a.seen[pid] = nil
            host:sendTo(a, { type = "w_left", pid = pid, reason = "hidden" })
            tellServices(self, a, b, false)
            changed = changed + 1
          end
        end
      end
    end
  end
  -- invites between players who can't see each other any more end
  for iid, inv in pairs(host.invites or {}) do
    local f, t = host.members[inv.from], host.members[inv.to]
    if f and t and not self:canSee(f, t) then
      host.invites[iid] = nil
      host:sendTo(f, { type = "w_answer", iid = iid, ok = false, reason = "left" })
      host:sendTo(t, { type = "w_answer", iid = iid, ok = false, reason = "left" })
    end
  end
  return changed
end

function V:update()
  local now = self.host:now()
  if now - self.at < V.CHECK_EVERY then return end
  self.at = now
  local g = self.res.gen and self.res.gen() or 0
  if g ~= self.gen then
    self.gen = g
    self:refresh()
  end
end

-- priv2: a GROUP line said in another hub world (or through acct_group_say):
-- to this world's members of that group, never to someone either side blocks
-- (pid 0 = not in this world; gn = the hub's line number, the game de-dupes
-- it against the poll's copy)
function V:groupDeliver(gid, line)
  if not (self.res.group and type(line) == "table") then return end
  for _, m in pairs(self.host.members) do
    if m.acct and m.acct ~= line.from and self.res.group(m.acct) == gid
       and not (self.res.blocks and self.res.blocks(m.acct, line.from)) then
      self.host:sendTo(m, { type = "w_chat", pid = 0, name = line.name, text = line.text, ch = "group", gn = line.n, away = true })
    end
  end
end

-- priv3: a FRIENDS line said in another hub world (or through
-- acct_friends_say): to this world's mutual friends of the sender who may
-- see them (view modes, blocks). fn = the hub's line number (the game de-dupes)
function V:friendDeliver(line)
  if not (self.res.friendHears and type(line) == "table") then return end
  for _, m in pairs(self.host.members) do
    if m.acct and m.acct ~= line.from and self.res.friendHears(m.acct, line.from) then
      self.host:sendTo(m, { type = "w_chat", pid = 0, name = line.name, text = line.text, ch = "friends", fn = line.n, away = true })
    end
  end
end

---------------------------------------------------------------- chat channels

-- the channels this host offers (w_info world.chans)
function V.channels(host)
  local list = { "world", "w" }
  if host.services and host.services.coop then list[#list + 1] = "team" end
  if host.vis then list[#list + 1] = "group" list[#list + 1] = "friends" end
  return list
end

local function notice(host, member, text) host:sendTo(member, { type = "w_notice", text = text }) end

-- WorldHost.onChat, after the rate limit and filter: true = handled here
function V.route(host, member, msg, text)
  local ch = msg.ch
  if ch == nil or ch == "world" then return false end
  if not V.CHANNELS[ch] then return true end
  local vis = host.vis
  local function sees(a, b) return not vis or (vis:canSee(a, b) and vis:knows(a, b)) end
  local out = { type = "w_chat", pid = member.pid, name = member.name, text = text, ch = ch }
  local to = {}
  if ch == "team" then
    local coop = host.services and host.services.coop
    local t = coop and coop.teamOf and coop.teamOf(member.pid)
    if not t then notice(host, member, "You're not on a co-op team.") return true end
    to[#to + 1] = host.members[t.leader]
    for pid in pairs(t.members or {}) do to[#to + 1] = host.members[pid] end
  elseif ch == "group" then
    local g = vis and member.acct and vis.res.group and vis.res.group(member.acct)
    if not g then notice(host, member, "You're not in a group on this Link Hub.") return true end
    local line = vis.res.groupSay and vis.res.groupSay(member.acct, text, host) -- priv2: the group in other worlds / games hears it too
    out.gn = line and line.n or nil
    for _, m in pairs(host.members) do
      if m.acct and vis.res.group(m.acct) == g then to[#to + 1] = m end
    end
  elseif ch == "friends" then
    if not (vis and member.acct and vis.res.friends) then notice(host, member, "Sign in with a Link Hub name for FRIENDS chat.") return true end
    local fline = vis.res.friendSay and vis.res.friendSay(member.acct, text, host) -- priv3: friends in other worlds / games hear it too
    out.fn = fline and fline.n or nil
    for _, m in pairs(host.members) do
      if m.acct and vis.res.friends(member.acct, m.acct) then to[#to + 1] = m end
    end
  elseif ch == "w" then
    local t = host.members[tonumber(msg.to) or -1]
    if not t or t == member or not sees(member, t) then notice(host, member, "That player isn't here.") return true end
    out.to = t.pid
    to[1] = t
  end
  for _, m in ipairs(to) do
    if m and m ~= member and sees(member, m) then host:sendTo(m, out) end
  end
  host:sendTo(member, out)
  host:emit({ kind = "chat", pid = member.pid, name = member.name, text = text, ch = ch })
  return true
end

return V
