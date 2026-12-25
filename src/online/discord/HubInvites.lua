-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- xbi1: DISCORD INVITES THROUGH THE LINK HUB, the game's side (the hub's is
-- src/online/hub/DiscordInvites.lua). For every device signed in through a
-- Link Hub (Auth "hub": the Xbox UWP build always, phones and PCs when they
-- chose it): no Social SDK needed, which Xbox UWP can't have (Discord's SDK
-- on Xbox needs the GDK and Discord's middleware approval).
--
--   HubInvites.tick(dt)        Discord.tick: asks the hub's inbox every few
--                              seconds; new invites land in Discord's own
--                              INVITES list and pop up (DiscordToast), the
--                              hub's notes ("X declined") as status popups
--   HubInvites.send(id, kind, { name })   invite a Discord user: hosts first
--                              when nothing is open (Discord's own path), then
--                              hands the join secret to the hub
--   HubInvites.alsoSend(id, kind, inv)    the SDK path (PC) copies an invite
--                              here when that friend is linked on the hub
--   HubInvites.accept(inv) / decline(inv) Discord.accept / decline for an
--                              invite that came through the hub
--   HubInvites.contacts() / find(name)    recent players + type a name / ID
--   HubInvites.noteFriends(list)          the PC's SDK friends: which are on
--                              the hub (an Xbox friend), asked once a minute
--   HubInvites.state()          for the menus
--
-- The hub's address and session are the sign-in's own (Auth.hubSession).

local HubApi = require("src.online.discord.HubApi")
local InviteLink = require("src.online.discord.InviteLink")

local HI = {}

HI.POLL_EVERY = 6.0
HI.POLL_BACKOFF = 30.0
HI.CONTACTS_EVERY = 10.0
HI.LOOKUP_EVERY = 60.0
HI.PENDING_TIMEOUT = 300

local S = { t = 0, cursor = nil, seen = {}, contacts = {}, linked = {}, side = {} }
HI._s = S

local function D() return require("src.online.discord.Discord") end
local function Auth() return require("src.online.discord.Auth") end

local function hlog(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("discord hub invites: %s", msg) end)
end

-- seams (tests)
HI.platform = function()
  local ok, n = pcall(function() return love.system.getOS() end)
  return ok and n or nil
end

local function session()
  local s, hub = Auth().hubSession()
  if not s then return nil end
  return s, hub or Auth().hubAddress()
end

function HI.active() return session() ~= nil end

local function sdkReady()
  local st = D()._s
  return st.client ~= nil and st.status == "ready"
end

local function call(msg, opts)
  local s, hub = session()
  if not s then return nil end
  msg.session = s
  return HubApi.call(hub, msg, opts)
end

local function gameLabel(id)
  local okV, GV = pcall(require, "src.core.GameVersion")
  local info = okV and id and GV.VERSIONS and GV.VERSIONS[id]
  return info and (info.launcherName or info.label) or id
end

-- the hub refused because the session is gone: say it once
local function sessionLost(why)
  local low = tostring(why or ""):lower()
  return low:find("sign in", 1, true) ~= nil
end

---------------------------------------------------------------- the inbox

local function take(items)
  local me = Auth().user()
  local Dc = D()
  for _, it in ipairs(type(items) == "table" and items or {}) do
    local id = tonumber(it.id)
    if id and not S.seen[id] then
      S.seen[id] = true
      if it.type == "status" then
        Dc.feedback(tostring(it.title or "Discord"), tostring(it.text or ""))
      elseif it.type == "invite" then
        local inv = InviteLink.parse(it.secret)
        if not inv then
          hlog("invite %d dropped: no readable code", id)
        elseif me and me.id and tostring(it.from) == tostring(me.id) then
          hlog("invite %d dropped: our own", id) -- the self-invite filter
        elseif it.alsoSdk and sdkReady() then
          hlog("invite %d dropped: Discord's SDK delivered the same one", id)
        else
          local entry = { id = "hub:" .. id, hubId = id, hub = true, sender = it.from,
                          name = (type(it.fromName) == "string" and it.fromName ~= "") and it.fromName or "A friend",
                          at = os.time(), kind = "invite", party = InviteLink.KINDS[inv.kind],
                          secret = it.secret, game = inv.game and gameLabel(inv.game) or nil }
          local st = Dc._s
          st.invites[#st.invites + 1] = entry
          while #st.invites > 8 do table.remove(st.invites, 1) end
          Dc.say("New invite: see INVITES.")
          Dc.toast({ kind = "invite", invite = entry })
          hlog("invite %d received (%s)", id, inv.kind)
        end
      end
    end
  end
end
HI._take = take

local function pollInbox()
  S.inboxJob = call({ type = "discord_inbox", after = S.cursor or 0, platform = HI.platform(), sdk = sdkReady() })
  S.lastPoll = S.t
end

---------------------------------------------------------------- sending

local function deliveryText(r, name)
  local who = name or (r and r.name) or "your friend"
  local d = r and r.delivery
  if d == "online" then return "Invite sent to " .. who .. "." end
  if d == "dm" then return who .. " isn't in the game: the Link Hub's bot sent them a Discord message with the code." end
  if d == "stored" then return who .. " isn't in the game right now: they'll see the invite when they open it (15 minutes)." end
  return "Invite sent."
end
HI.deliveryText = deliveryText

local function startSend(to, kind, inv, name, alsoSdk, quiet)
  local secret = InviteLink.secret(inv)
  if not secret then return false, "That invite has no code to send." end
  local job = call({ type = "discord_invite", to = to, secret = secret, alsoSdk = alsoSdk or nil, toName = name })
  if not job then return false, "Sign in with Discord through the Link Hub first." end
  S.side[#S.side + 1] = { job = job, kind = "send", name = name, quiet = quiet }
  hlog("invite to %s queued at the hub (%s)", tostring(to), tostring(inv.kind))
  return true
end

-- the code to share for this kind (Discord's own rules), or nil, why
local function current(kind)
  local Dc = D()
  local inv, why = Dc.currentInvite(kind)
  local p = Dc.playing()
  if not inv and kind == "battle" and p and p.engine == "colosseum" then
    local w = Dc.currentInvite("world")
    if w and w.kind == "world" then inv = w end
  end
  return inv, why
end

function HI.send(to, kind, opts)
  opts = opts or {}
  local Dc = D()
  if not HI.active() then return false, "Sign in with Discord through the Link Hub first." end
  if not require("src.online.discord.DiscordApi").validId(to) then return false, "That isn't a Discord user." end
  local me = Auth().user()
  if me and tostring(me.id) == tostring(to) then return false, "That's you." end
  local okH, whyH = Dc.canHost(kind)
  if not okH then return false, whyH end
  local inv, why = current(kind)
  if inv then
    Dc._s.share = inv
    return startSend(to, kind, inv, opts.name)
  end
  local open = Dc._openForInvite
  local opened, openWhy = false, nil
  if open then opened, openWhy = open(kind) end
  if opened then
    S.pending = { to = to, kind = kind, name = opts.name, at = S.t }
    return true, "hosting"
  end
  if openWhy then return false, openWhy end
  if why == "hosting" then return false, "Host first (LINK > HOST shows a code), then invite." end
  return false, why
end

-- the SDK path sent an invite; a friend linked on the hub gets a copy there
-- too (their devices without the SDK -- an Xbox -- see it; one with the SDK
-- drops the copy: alsoSdk)
function HI.alsoSend(to, kind, inv)
  if not (HI.active() and inv and S.linked[tostring(to)]) then return false end
  return startSend(to, kind, inv, nil, true, true)
end

function HI.isHubFriend(id) return S.linked[tostring(id)] ~= nil end

---------------------------------------------------------------- answers

local function answer(inv, accept)
  if inv.acct then return require("src.online.accounts.Friends").answerInvite(inv, accept) end -- acct2: a Link Hub name's invite
  if not inv.hubId then return end
  local job = call({ type = "discord_invite_answer", id = inv.hubId, accept = accept and true or false })
  if job then S.side[#S.side + 1] = { job = job, kind = "answer" } end
end

function HI.accept(inv)
  answer(inv, true)
  hlog("accept hub invite %s", tostring(inv.hubId))
  return D().join(inv.secret)
end

function HI.decline(inv)
  answer(inv, false)
  return true
end

---------------------------------------------------------------- contacts

function HI.contacts(force)
  if not HI.active() or S.contactsJob then return false end
  if not force and S.contactsAt and S.t - S.contactsAt < HI.CONTACTS_EVERY then return false end
  S.contactsAt = S.t
  S.contactsJob = call({ type = "discord_contacts" })
  return S.contactsJob ~= nil
end

function HI.find(name)
  if not HI.active() then return false, "Sign in with Discord through the Link Hub first." end
  if type(name) ~= "string" or name:gsub("%s", "") == "" then return false, "Type a Discord username or a user ID." end
  S.findJob = call({ type = "discord_find", name = name })
  S.found, S.findWhy = nil, nil
  return S.findJob ~= nil
end

function HI.noteFriends(list)
  if not HI.active() then return end
  if S.lookupJob or (S.lookupAt and S.t - S.lookupAt < HI.LOOKUP_EVERY) then return end
  local ids = {}
  for _, f in ipairs(type(list) == "table" and list or {}) do
    if f.id then ids[#ids + 1] = tostring(f.id) end
  end
  if #ids == 0 then return end
  S.lookupAt = S.t
  S.lookupJob = call({ type = "discord_lookup", ids = ids })
end

-- dinv1: the PC's SDK friends -> the player's own hub record, for their phone
-- (POPUPS > SHARE FRIENDS). Only ids + names; sent when the list changes and
-- at most every SYNC_EVERY seconds; an empty list (the setting off) wipes it.
HI.SYNC_EVERY = 600
function HI.syncFriends(list, force)
  if not HI.active() or S.syncJob then return false end
  local out, keys = {}, {}
  for _, f in ipairs(type(list) == "table" and list or {}) do
    if f.id and #out < 300 then
      out[#out + 1] = { id = tostring(f.id), name = tostring(f.name or "") }
      keys[#keys + 1] = tostring(f.id) .. "=" .. tostring(f.name or "")
    end
  end
  local key = table.concat(keys, ",")
  if not force and key == S.syncKey and S.syncAt and S.t - S.syncAt < HI.SYNC_EVERY then return false end
  S.syncKey, S.syncAt = key, S.t
  S.syncJob = call({ type = "discord_friends_sync", list = out })
  return S.syncJob ~= nil
end

---------------------------------------------------------------- tick

local function finished(job)
  job:update()
  if job.state == "running" then return nil end
  return true, job.state == "done" and job.result or nil, job.reason
end

function HI.tick(dt)
  S.t = S.t + (tonumber(dt) or 0)
  do -- acct2: friends + invites by Link Hub username (no Discord needed)
    local okF, errF = pcall(function() require("src.online.accounts.Friends").tick(dt) end)
    if not okF and not S.friendsErr then S.friendsErr = true hlog("friends: %s", tostring(errF)) end
  end
  local sess = session()
  if sess ~= S.sess then
    -- signed out, or in again (maybe as someone else): start clean
    S.sess, S.cursor, S.seen, S.contacts, S.linked, S.lost, S.why, S.misses, S.lastPoll =
      sess, nil, {}, {}, {}, nil, nil, 0, nil
    S.inboxJob, S.pending = nil, nil
  end
  if not sess then return end
  -- the inbox
  if S.inboxJob then
    local done, r, why = finished(S.inboxJob)
    if done then
      S.inboxJob = nil
      if r and r.type == "discord_inbox" then
        S.why, S.misses = nil, 0
        local first = S.cursor == nil
        S.cursor = tonumber(r.cursor) or S.cursor or 0
        -- the first answer after starting: invites already waiting are shown
        -- too (they were sent while the game was closed), statuses are not
        if first then
          local keep = {}
          for _, it in ipairs(type(r.items) == "table" and r.items or {}) do
            if it.type == "invite" then keep[#keep + 1] = it else S.seen[tonumber(it.id) or -1] = true end
          end
          r.items = keep
        end
        take(r.items)
      else
        S.misses = (S.misses or 0) + 1
        S.why = why and tostring(why) or "the Link Hub did not answer"
        if S.misses == 1 or S.misses % 10 == 0 then
          local okC, shown = pcall(function() return require("src.online.net.Connector").scrub(S.why) end)
          hlog("inbox: %s", okC and shown or "(no answer)")
        end
        if sessionLost(why) then S.lost = true end
      end
    end
  elseif not S.lost then
    local every = (S.misses or 0) >= 3 and HI.POLL_BACKOFF or HI.POLL_EVERY
    if S.lastPoll == nil or S.t - S.lastPoll >= every then pollInbox() end
  end
  -- a send waiting for its code
  local p = S.pending
  if p then
    if S.t - p.at > HI.PENDING_TIMEOUT then
      S.pending = nil
      D().feedback("Invite not sent", "The invite was not sent: the code never came up (timed out).")
    else
      local inv = current(p.kind)
      if inv then
        S.pending = nil
        D()._s.share = inv
        local ok, why = startSend(p.to, p.kind, inv, p.name)
        if not ok then D().feedback("Invite not sent", why) end
      end
    end
  end
  -- side jobs: sends, answers
  local keep = {}
  for _, s in ipairs(S.side) do
    local done, r, why = finished(s.job)
    if not done then keep[#keep + 1] = s
    elseif s.kind == "send" then
      if r and r.type == "discord_invite_ok" then
        S.lastSend = deliveryText(r, s.name)
        if not s.quiet then D().feedback("Invite sent", S.lastSend) end
        hlog("invite delivered: %s", tostring(r.delivery))
      else
        S.lastSend = tostring(why or "the Link Hub refused the invite")
        if not s.quiet then D().feedback("Invite not sent", S.lastSend) end
        hlog("invite refused: %s", S.lastSend)
      end
    end
  end
  S.side = keep
  -- contacts / find / lookup
  if S.contactsJob then
    local done, r = finished(S.contactsJob)
    if done then
      S.contactsJob = nil
      if r and r.type == "discord_contacts" then S.contacts, S.dm = type(r.list) == "table" and r.list or {}, r.dm end
    end
  end
  if S.findJob then
    local done, r, why = finished(S.findJob)
    if done then
      S.findJob = nil
      if r and r.type == "discord_found" and type(r.user) == "table" then
        S.found = r.user
        local have = false
        for _, c in ipairs(S.contacts) do if c.id == r.user.id then have = true end end
        if not have then table.insert(S.contacts, 1, { id = r.user.id, name = r.user.name, linked = r.user.linked }) end
      else
        S.findWhy = tostring(why or "Not found.")
      end
    end
  end
  if S.syncJob then -- dinv1
    local done, r, why = finished(S.syncJob)
    if done then
      S.syncJob = nil
      S.synced = r and r.type == "discord_ok" and tonumber(r.friends) or nil
      if not S.synced then S.syncKey = nil; hlog("friends share: %s", tostring(why or "refused")) end
    end
  end
  if S.lookupJob then
    local done, r = finished(S.lookupJob)
    if done then
      S.lookupJob = nil
      if r and r.type == "discord_lookup" and type(r.users) == "table" then S.linked = r.users end
    end
  end
end

function HI.state()
  return { active = HI.active(), contacts = S.contacts, pending = S.pending, why = S.why, lost = S.lost,
           found = S.found, findWhy = S.findWhy, finding = S.findJob ~= nil, lastSend = S.lastSend, dm = S.dm,
           loading = S.contactsJob ~= nil, synced = S.synced } -- dinv1: + synced
end

function HI._reset()
  for k in pairs(S) do S[k] = nil end
  S.t, S.seen, S.contacts, S.linked, S.side = 0, {}, {}, {}, {}
end

return HI
