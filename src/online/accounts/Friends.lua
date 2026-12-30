-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct2: FRIENDS AND INVITES BY LINK HUB USERNAME, the game's side (the
-- hub's is src/online/hub/AccountFriends.lua; docs/online-accounts.md
-- "Friends"). Game-neutral; no Discord needed.
--
--   Friends.tick(dt)        HubInvites.tick calls it every frame (Discord.mainTick
--                           runs in every engine and the launcher): while this
--                           device has a Link Hub name it polls acct_friends every
--                           POLL_EVERY seconds with its presence (game, world,
--                           joinable). New invites go into Discord's own INVITES
--                           list (entry.acct = true; Discord.accept/decline ->
--                           HubInvites -> Friends.answerInvite) with the popup;
--                           requests and the hub's notes pop up as status lines.
--   Friends.state()         { signedIn, list, blocked, why, loading, polledAt }
--   Friends.refresh()       poll now
--   Friends.job(fn, ...)    a Util.job running one call below (the screens)
--   Friends.add(name) / answer(name, accept) / remove(name) / block(name, on)
--   Friends.report(name, reason, text) / sendInvite(name, kind)
--   Friends.setWorld(text)  a game names the world / place it is in (optional)
--
-- Every hub call carries this device's account id + key (Account's store);
-- nothing here logs them (AccountStore.redact for any text that might).

local Account = require("src.online.accounts.Account")
local Store = require("src.online.accounts.AccountStore")
local InviteLink = require("src.online.discord.InviteLink")

local F = {}

F.POLL_EVERY = 10.0
F.POLL_BACKOFF = 30.0
F.PENDING_TIMEOUT = 300
F.KINDS = { world = "world", battle = "battle", trade = "battle", base = "world" } -- purpose -> invite kind
F.WHAT = { world = "their world", battle = "a battle", trade = "a trade", base = "their base", hub = "their Link Hub",
           tournament = "a tournament" }

local S = { t = 0, list = {}, blocked = {}, seen = {} }
F._s = S

local function D() return require("src.online.discord.Discord") end

local function flog(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("link hub friends: %s", Store.redact(msg)) end)
end

local function hubFor(rec) return Account.address or require("src.online.discord.HubApi").defaultAddress(rec and rec.hub) end

-- one authed request (synchronous; run in a job)
local function ask(ty, extra)
  local rec = Store.load()
  if not rec then return nil, "Make a Link Hub name first (LINK SETTINGS > LINK HUB ACCOUNT)." end
  local msg = { type = ty, account = rec.id, key = rec.key }
  for k, v in pairs(extra or {}) do msg[k] = v end
  local address = hubFor(rec)
  if not address then return nil, "No Link Hub is set." end
  local reply, why
  if Account.transport then reply, why = Account.transport(address, msg)
  else reply, why = require("src.online.discord.HubApi").request(address, msg, { timeout = 10 }) end
  if not reply then return nil, why or "The Link Hub did not answer." end
  if reply.type == "acct_error" then return nil, tostring(reply.text or reply.reason or "The Link Hub refused."), reply.reason end
  if reply.type == "hub_error" or reply.type == "join_error" then return nil, "This Link Hub is too old for friends." end
  return reply
end
F._ask = ask

---------------------------------------------------------------- presence

function F.setWorld(text) S.world = type(text) == "string" and text:sub(1, 40) or nil end

-- what friends see: the game, the world, whether they can join
function F.presence()
  local okD, Dc = pcall(D)
  local p = okD and Dc.playing() or nil
  local joinable = false
  if okD and p then
    local okO, open = pcall(Dc.openSession)
    joinable = okO and open ~= nil
  end
  local out = { game = p and p.label or "Launcher", world = S.world, joinable = joinable or nil }
  if not out.world and okD and p and Dc.place then local okW, w = pcall(Dc.place, "friends"); if okW and type(w) == "string" then out.world = w:sub(1, 40) end end -- onlplaces1: friends see "<game> - <place>" (the game's own name; nil when a privacy mode hides it)
  pcall(function() require("src.online.accounts.Social").presenceExtra(out) end) -- priv1: MY GAME access + the join secret (not when PRIVATE)
  do local okH, hide = pcall(function() return not require("src.online.PlaceNames").showLocation() end); if okH and hide then out.world, out.loc = nil, false end end -- onlmods5: SHOW MY LOCATION off -> no place, and the hub is told to drop any (AccountSocial.poll)
  return out
end

---------------------------------------------------------------- calls

function F.add(name) return ask("acct_friend_add", { name = name }) end
function F.answer(name, accept) return ask("acct_friend_answer", { name = name, accept = accept and true or false }) end
function F.remove(name) return ask("acct_friend_remove", { name = name }) end
function F.block(name, on) return ask("acct_block", { name = name, on = on ~= false }) end
function F.report(name, reason, text) return ask("acct_report", { name = name, reason = reason, text = text }) end
function F.inviteSecret(name, secret, purpose) return ask("acct_invite", { name = name, secret = secret, purpose = purpose }) end

function F.poll()
  return ask("acct_friends", { after = S.cursor or 0, presence = F.presence() })
end

function F.job(fnName, ...)
  local args, n = { ... }, select("#", ...)
  return require("src.online.net.Util").job(function()
    local r1, r2 = F[fnName](unpack(args, 1, n))
    if r1 == nil then return nil, r2 end
    return { r1, r2 }
  end)
end

function F.deliveryText(r, name)
  local who = name or (r and r.name) or "your friend"
  if r and r.delivery == "online" then return "Invite sent to " .. who .. "." end
  return who .. " isn't online right now: they'll see the invite when they open the game (15 minutes)."
end

-- the code to share for a purpose; nil, why ("hosting" = open something first)
local function current(purpose)
  local Dc = D()
  local kind = F.KINDS[purpose] or "world"
  local okH, whyH = Dc.canHost(kind)
  if not okH then return nil, whyH end
  local inv, why = Dc.currentInvite(kind)
  local p = Dc.playing()
  if not inv and kind == "battle" and p and p.engine == "colosseum" then
    local w = Dc.currentInvite("world")
    if w and w.kind == "world" then inv = w end
  end
  return inv, why
end

local function startSend(name, purpose, inv)
  local secret = InviteLink.secret(inv)
  if not secret then return false, "That invite has no code to send." end
  S.sendJob = F.job("inviteSecret", name, secret, purpose)
  S.sendName = name
  return true
end

-- invite a friend: sends the open session's code, or opens one first (as
-- HubInvites.send does) and sends when its code exists. true | false, why
function F.sendInvite(name, purpose)
  purpose = F.KINDS[purpose] and purpose or "world"
  if not Store.load() then return false, "Make a Link Hub name first." end
  if S.sendJob then return false, "Still sending the last invite." end
  local inv, why = current(purpose)
  if inv then return startSend(name, purpose, inv) end
  local open = D()._openForInvite
  if why == "hosting" or why == nil or (type(why) == "string" and why:find("Open a world", 1, true)) then
    local opened, openWhy = false, nil
    if open then opened, openWhy = open(F.KINDS[purpose]) end
    if opened then
      S.pending = { name = name, purpose = purpose, at = S.t }
      return true, "hosting"
    end
    if openWhy then return false, openWhy end
  end
  if why == "hosting" then return false, "Host first (LINK > HOST shows a code), then invite." end
  return false, why
end

---------------------------------------------------------------- the inbox

local function popup(title, text)
  pcall(function() D().feedback(title, text) end)
end

local function take(items, first)
  local Dc = D()
  for _, it in ipairs(type(items) == "table" and items or {}) do
    local id = tonumber(it.id)
    if id and not S.seen[id] then
      S.seen[id] = true
      local from = type(it.fromName) == "string" and it.fromName ~= "" and it.fromName:sub(1, 20) or "A friend"
      if it.type == "invite" then
        local inv = InviteLink.parse(it.secret)
        if inv then
          local what = F.WHAT[it.purpose or inv.kind] or "their game"
          local entry = { id = "acct:" .. id, acctId = id, hub = true, acct = true, name = from, at = os.time(),
                          kind = "invite", party = InviteLink.KINDS[inv.kind], secret = it.secret, purpose = it.purpose,
                          game = inv.game, text = from .. " invites you to " .. what .. "." }
          local st = Dc._s
          st.invites[#st.invites + 1] = entry
          while #st.invites > 8 do table.remove(st.invites, 1) end
          pcall(Dc.say, "New invite from " .. from .. ": see INVITES.")
          pcall(Dc.toast, { kind = "invite", invite = entry })
          flog("invite %d received (%s)", id, tostring(inv.kind))
        end
      elseif not first then -- requests / notes: only new ones pop up
        popup(tostring(it.title or "Link Hub"), tostring(it.text or ""))
      end
    end
  end
end
F._take = take

function F.answerInvite(inv, accept)
  if not (inv and inv.acctId) then return end
  S.answerJob = F.job("_answerInvite", inv.acctId, accept)
end
function F._answerInvite(id, accept) return ask("acct_invite_answer", { id = id, accept = accept and true or false }) end

function F.refresh() S.nextPoll = 0 end

local function finished(job)
  job:update()
  if job.state == "running" then return nil end
  return true, job.state == "done" and job.result and job.result[1] or nil, job.reason
end

function F.tick(dt)
  S.t = S.t + (tonumber(dt) or 0)
  local rec = Store.load and Store.load() or nil
  local id = rec and rec.id or nil
  if id ~= S.id then -- signed out, or in as someone else: start clean
    S.id, S.cursor, S.seen, S.list, S.blocked, S.why, S.nextPoll, S.pollJob, S.pending = id, nil, {}, {}, {}, nil, 0, nil, nil
  end
  if not id then return end
  if S.pollJob then
    local done, r, why = finished(S.pollJob)
    if done then
      S.pollJob = nil
      if r and r.type == "acct_friends" then
        local first = S.cursor == nil
        S.list = type(r.list) == "table" and r.list or {}
        S.blocked = type(r.blocked) == "table" and r.blocked or {}
        S.cursor = tonumber(r.cursor) or S.cursor or 0
        S.why, S.polledAt = nil, S.t
        take(r.inbox, first)
        pcall(function() require("src.online.accounts.Social").onPoll(r) end) -- priv1: view mode / MY GAME / group / world ticket
        S.nextPoll = S.t + F.POLL_EVERY
      else
        S.why = why
        S.nextPoll = S.t + F.POLL_BACKOFF
      end
    end
  elseif S.t >= (S.nextPoll or 0) then
    S.pollJob = F.job("poll")
  end
  -- an invite waiting for its session to open
  local p = S.pending
  if p and not S.sendJob then
    local inv = current(p.purpose)
    if inv then S.pending = nil startSend(p.name, p.purpose, inv)
    elseif S.t - p.at > F.PENDING_TIMEOUT then
      S.pending = nil
      popup("Invite not sent", "Nothing opened to invite " .. p.name .. " to.")
    end
  end
  if S.sendJob then
    local done, r, why = finished(S.sendJob)
    if done then
      S.sendJob = nil
      if r then popup("Invite", F.deliveryText(r, S.sendName)) else popup("Invite not sent", tostring(why or "The Link Hub refused.")) end
    end
  end
  if S.answerJob then
    local done = finished(S.answerJob)
    if done then S.answerJob = nil end
  end
end

function F.state()
  return { signedIn = S.id ~= nil, list = S.list, blocked = S.blocked, why = S.why, loading = S.pollJob ~= nil and S.polledAt == nil,
           polledAt = S.polledAt, pending = S.pending, sending = S.sendJob ~= nil }
end

function F._reset()
  for k in pairs(S) do S[k] = nil end
  S.t, S.list, S.blocked, S.seen = 0, {}, {}, {}
end

return F
