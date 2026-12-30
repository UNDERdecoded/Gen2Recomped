-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- priv1: the game side of PRIVACY, GROUPS AND CHANNELS (docs/online-accounts.md
-- "Privacy, groups and channels"); the hub side is src/online/hub/AccountSocial.lua.
--
-- Game-neutral, like Friends.lua: it rides acct2's friends poll (Friends.tick
-- hands every acct_friends answer to Social.onPoll) and adds to its presence
-- (Friends.presence asks Social.presenceExtra). The hub keeps the settings,
-- so they follow the account to every device.
--
--   Social.state()            { view, access, group, invites, ticket? (never shown) }
--   Social.setView(mode)      "everyone" | "friends" | "group"   (job; hub world view mode)
--   Social.setAccess(mode)    "private" | "friends" | "public"   (job; MY GAME)
--   Social.createGroup(name) / invite(name) / answer(id, accept) / leave() / kick(name)
--   Social.games()            the hub's PUBLIC games (job)
--   Social.join(entry)        JOIN a friend's / public game (its `join` secret)
--   Social.ticket()           the latest hub world ticket (WorldClient's w_hello)

local Friends = require("src.online.accounts.Friends")

local So = {}

So.VIEWS = { "everyone", "friends", "group" }
So.VIEW_LABEL = { everyone = "EVERYONE", friends = "FRIENDS ONLY", group = "GROUP ONLY" }
So.ACCESS = { "private", "friends", "public" }
So.ACCESS_LABEL = { private = "PRIVATE (INVITE ONLY)", friends = "FRIENDS CAN JOIN", public = "PUBLIC (LISTED)" }
So.TICKET_TTL = 100 -- a little under the hub's 120 s

local S = { view = "everyone", access = "friends", invites = {}, at = -math.huge }
So._s = S

local function clock()
  local ok, t = pcall(function() return love and love.timer and love.timer.getTime() end)
  return ok and t or os.clock()
end
So.clock = clock

-- Friends.tick: every acct_friends answer
function So.onPoll(r)
  local s = type(r) == "table" and type(r.social) == "table" and r.social or nil
  if not s then return end
  S.view = type(s.view) == "string" and s.view or S.view
  S.access = type(s.access) == "string" and s.access or S.access
  S.group = type(s.group) == "table" and s.group or nil
  S.invites = type(s.invites) == "table" and s.invites or {}
  if type(s.ticket) == "string" then S.ticket, S.ticketAt = s.ticket, So.clock() end
  S.at = So.clock()
  So.onGroupChat(s.gchat) -- priv2
  So.onFriendChat(s.fchat) -- priv3
end

---------------------------------------------------------------- priv2: GROUP chat through the hub

So.GQUEUE_MAX = 50

-- the poll's GROUP lines (said in other worlds / games): queued for the
-- world chat (WorldClient:pullGroup), each line number once
function So.onGroupChat(g)
  if not S.group then S.gcur, S.gqueue = nil, {} return end
  if type(g) ~= "table" then return end
  S.gqueue = S.gqueue or {}
  for _, l in ipairs(type(g.lines) == "table" and g.lines or {}) do
    if type(l) == "table" and tonumber(l.n) and not So.seenGroup(l.n) then
      S.gqueue[#S.gqueue + 1] = { name = tostring(l.name or "?"), text = tostring(l.text or "") }
    end
  end
  while #S.gqueue > So.GQUEUE_MAX do table.remove(S.gqueue, 1) end
  if tonumber(g.n) then S.gcur = math.max(tonumber(S.gcur) or 0, tonumber(g.n)) end
end

-- true when line n was already shown (and marks it)
function So.seenGroup(n)
  n = tonumber(n)
  if not n then return false end
  S.gseen = S.gseen or { n = 0 }
  if S.gseen[n] then return true end
  S.gseen[n] = true
  S.gseen.n = S.gseen.n + 1
  if S.gseen.n > 400 then S.gseen = { n = 0, [n] = true } end
  if n > (tonumber(S.gcur) or 0) then S.gcur = n end
  return false
end

function So.takeGroupLines()
  for i = #(S.gjobs or {}), 1, -1 do -- GROUP lines said through the hub
    local j = S.gjobs[i]
    local st = j:update()
    if st ~= "running" then
      table.remove(S.gjobs, i)
      local r = j.result
      if type(r) == "table" and r.n then So.seenGroup(r.n) end
    end
  end
  local q = S.gqueue
  if not q or #q == 0 then return nil end
  S.gqueue = {}
  return q
end

-- say a GROUP line through the hub (a player-hosted world / another game); false = not in a group
function So.sayGroup(text)
  if not S.group or type(text) ~= "string" or text == "" then return false end
  S.gjobs = S.gjobs or {}
  if #S.gjobs >= 8 then return false end
  S.gjobs[#S.gjobs + 1] = require("src.online.net.Util").job(function()
    return Friends._ask("acct_group_say", { text = text })
  end)
  return true
end

---------------------------------------------------------------- priv3: FRIENDS chat through the hub
-- The same shape as GROUP: the poll's social.fchat = { n, lines } (lines your
-- mutual friends said in other worlds / games, after presence.fchat), each
-- line number once; FRIENDS lines from a world whose host doesn't route
-- FRIENDS go through acct_friends_say.

function So.onFriendChat(f)
  if type(f) ~= "table" then return end
  S.fqueue = S.fqueue or {}
  for _, l in ipairs(type(f.lines) == "table" and f.lines or {}) do
    if type(l) == "table" and tonumber(l.n) and not So.seenFriend(l.n) then
      S.fqueue[#S.fqueue + 1] = { name = tostring(l.name or "?"), text = tostring(l.text or "") }
    end
  end
  while #S.fqueue > So.GQUEUE_MAX do table.remove(S.fqueue, 1) end
  if tonumber(f.n) then S.fcur = math.max(tonumber(S.fcur) or 0, tonumber(f.n)) end
end

-- onpriv2: fromWorld = a WorldClient's live copy. Such a copy is a duplicate
-- only if the poll (or our own acct_friends_say) showed the line first; a mark
-- left by another WorldClient in this process (tests / harnesses with several
-- clients) must not swallow it - each client keeps its own once-only set.
function So.seenFriend(n, fromWorld)
  n = tonumber(n)
  if not n then return false end
  S.fseen = S.fseen or { n = 0 }
  local was = S.fseen[n] -- onpriv2
  if was then
    if fromWorld then return was ~= "world" end -- onpriv2
    return true
  end
  local mark = fromWorld and "world" or true -- onpriv2
  S.fseen[n] = mark
  S.fseen.n = S.fseen.n + 1
  if S.fseen.n > 400 then S.fseen = { n = 0, [n] = mark } end -- onpriv2: + mark
  if n > (tonumber(S.fcur) or 0) then S.fcur = n end
  return false
end

function So.takeFriendLines()
  for i = #(S.fjobs or {}), 1, -1 do
    local j = S.fjobs[i]
    if j:update() ~= "running" then
      table.remove(S.fjobs, i)
      local r = j.result
      if type(r) == "table" and r.n then So.seenFriend(r.n) end
    end
  end
  local q = S.fqueue
  if not q or #q == 0 then return nil end
  S.fqueue = {}
  return q
end

-- signed in on the hub (a live world ticket) = FRIENDS can go through it
function So.hubFriends() return So.ticket() ~= nil end

function So.sayFriends(text)
  if not So.hubFriends() or type(text) ~= "string" or text == "" then return false end
  S.fjobs = S.fjobs or {}
  if #S.fjobs >= 8 then return false end
  S.fjobs[#S.fjobs + 1] = require("src.online.net.Util").job(function()
    return Friends._ask("acct_friends_say", { text = text })
  end)
  return true
end

function So.ticket()
  if S.ticket and So.clock() - (S.ticketAt or -math.huge) < So.TICKET_TTL then return S.ticket end
  return nil
end

-- Friends.presence: what the hub may hand friends / the PUBLIC list
function So.presenceExtra(p)
  p.access = S.access
  if S.group and tonumber(S.gcur) then p.gchat = tonumber(S.gcur) end -- priv2: GROUP lines after this one (none yet = only the newest number comes back, no replay)
  if tonumber(S.fcur) then p.fchat = tonumber(S.fcur) end -- priv3: FRIENDS lines after this one (none yet = no replay)
  if S.access ~= "private" then
    local ok, secret = pcall(function()
      local Dc = require("src.online.discord.Discord")
      local inv = Dc.currentInvite("world")
      return inv and require("src.online.discord.InviteLink").secret(inv) or nil
    end)
    if ok and type(secret) == "string" then p.secret = secret end
  end
  return p
end

function So.state()
  return { view = S.view, access = S.access, group = S.group, invites = S.invites, polled = S.at > -math.huge,
           verified = So.ticket() ~= nil }
end

---------------------------------------------------------------- calls (sync: run them through So.job)

local function ask(ty, extra) return Friends._ask(ty, extra) end

function So.setView(mode)
  local r, why = ask("acct_social_set", { view = mode })
  if r then S.view = r.view or mode end
  return r, why
end
function So.setAccess(mode)
  local r, why = ask("acct_social_set", { access = mode })
  if r then S.access = r.access or mode end
  return r, why
end
function So.createGroup(name)
  local r, why = ask("acct_group_create", { name = name })
  if r and r.group then S.group = r.group end
  return r, why
end
function So.invite(name) return ask("acct_group_invite", { name = name }) end
function So.answer(id, accept)
  local r, why = ask("acct_group_answer", { id = id, accept = accept and true or false })
  for i = #S.invites, 1, -1 do if S.invites[i].id == id then table.remove(S.invites, i) end end
  if r and r.group then S.group = r.group end
  return r, why
end
function So.leave()
  local r, why = ask("acct_group_leave", {})
  if r then S.group = nil end
  return r, why
end
function So.kick(name) return ask("acct_group_kick", { name = name }) end
function So.games() return ask("acct_games", {}) end

-- a job like Friends.job (the screens poll job.state)
function So.job(fnName, ...)
  local args, n = { ... }, select("#", ...)
  return require("src.online.net.Util").job(function()
    local r1, r2 = So[fnName](unpack(args, 1, n))
    if r1 == nil then return nil, r2 end
    Friends.refresh()
    return { r1, r2 }
  end)
end

-- JOIN: a friend's open game (friends list entry with `join`) or a PUBLIC one
function So.join(entry)
  if not (type(entry) == "table" and type(entry.join) == "string") then return false, "Nothing to join." end
  local ok, r, why = pcall(function() return require("src.online.discord.Discord").join(entry.join) end)
  if not ok then return false, tostring(r) end
  return r, why
end

function So._reset()
  for k in pairs(S) do S[k] = nil end
  S.view, S.access, S.invites, S.at = "everyone", "friends", {}, -math.huge
end

return So
