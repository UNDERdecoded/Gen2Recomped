-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- xbi1: DISCORD INVITES THROUGH THE LINK HUB, for devices WITHOUT the Social
-- SDK (the Xbox UWP build above all: Discord's Social SDK needs the GDK and
-- Discord's middleware approval there; also phones and PCs without the
-- library). Installed into DiscordHub by one line at the end of that file;
-- every request is tied to a hub Discord session (DiscordHub's own sign-in).
--
--   PAIRING (a device-code style sign-in): every discord_begin_ok also
--     carries pairCode ("KQ7M-X2PD") and pairUrl (https://<hub>/link). The
--     Xbox shows both; the player opens the page on a phone or PC, types the
--     code, and lands on Discord's consent page -- the SAME PKCE flow the hub
--     already runs (the hub's client secret, the Xbox's verifier). Each
--     device gets its own hub session for the same Discord user, so a PC and
--     an Xbox can both be linked.
--
--   INVITES, keyed by the target's Discord user id:
--     discord_invite {session, to, secret, alsoSdk, toName}
--         -> discord_invite_ok { delivery = "online"|"dm"|"stored", name }
--     the target's devices see it on their next discord_inbox (every few
--     seconds while the game runs). A target that has not asked for a while
--     gets a DM from the hub's bot (POKEPORT_DISCORD_BOT_TOKEN, environment
--     only) with the code and links; the invite also stays in the inbox
--     (INVITE_TTL) for when they open the game.
--   discord_inbox {session, after, platform, sdk}
--         -> discord_inbox { items = [...], cursor, online }
--   discord_invite_answer {session, id, accept} -> discord_ok (the sender is told)
--   discord_contacts {session} -> discord_contacts { list = [{id, name, online, platform}] }
--         (recent players: who you invited / who invited you; the hub never
--          sees a Discord friends list -- that needs the SDK)
--   discord_find {session, name} -> discord_found { user = {id, name} }
--         (a Discord username linked on this hub, or a numeric Discord id)
--   discord_lookup {session, ids} -> discord_lookup { users = { [id] = {online, sdk, platform} } }
--         (a PC asks which of its SDK friends are linked here without the SDK)
--
--   discord_friends_sync {session, list = [{id, name}]} -> discord_ok (dinv1:
--         the player's own PC shares its SDK friends with their own other
--         devices -- opt-in, POPUPS > SHARE FRIENDS; contacts then carry them)
--
-- Never logged: secrets, codes, tokens. Friends lists are stored only when
-- the player turns SHARE FRIENDS on (dinv1), on their own record, 30 days.

local Crypto = require("src.online.discord.Crypto")
local DiscordApi = require("src.online.discord.DiscordApi")
local InviteLink = require("src.online.discord.InviteLink")
local Json = require("src.link.Json")

local XI = {}

XI.INVITE_TTL = 900          -- an invite waits this long in the inbox
XI.ONLINE_SECS = 40          -- polled this recently = in the game now
XI.MAX_PER_TARGET = 10       -- waiting invites per person
XI.SEND_WINDOW = 600         -- per sender: at most SEND_MAX invites ...
XI.SEND_MAX = 15             -- ... in SEND_WINDOW seconds
XI.DM_GAP = 120              -- one DM per sender -> target pair this often
XI.RECENT_MAX = 20
XI.PAIR_ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789" -- no 0/O, 1/I/L
XI.PAIR_MISSES = 10          -- wrong pair codes from one address per 10 minutes
XI.API = "https://discord.com/api/v10"

local function err(reason, text) return { type = "discord_error", reason = reason, text = text } end

local function nameOf(u)
  if type(u) ~= "table" then return nil end
  local n = u.global_name or u.username
  return type(n) == "string" and n ~= "" and n:sub(1, 40) or nil
end

local function cleanName(s)
  if type(s) ~= "string" then return nil end
  s = s:gsub("[%c<>@`*_~|\\]", ""):sub(1, 40)
  return s ~= "" and s or nil
end

---------------------------------------------------------------- state

local function X(dh)
  local x = dh._xbi
  if x then return x end
  x = { presence = {}, pairs = {}, misses = {}, sent = {}, dms = {}, lastSweep = 0 }
  dh._xbi = x
  dh.store.invites = type(dh.store.invites) == "table" and dh.store.invites or {}
  dh.store.nextInvite = tonumber(dh.store.nextInvite) or 0
  return x
end
XI.state = X

function XI.dmReady(dh)
  return dh.botToken ~= nil and dh.cfg.dmInvites ~= false
end

function XI.enabled(dh) return dh.cfg.invites ~= false end

local function online(dh, id)
  local p = X(dh).presence[id]
  return p ~= nil and dh.now() - p.at <= XI.ONLINE_SECS, p
end
XI.online = online

local function inbox(dh, id)
  local list = dh.store.invites[id]
  if type(list) ~= "table" then list = {} dh.store.invites[id] = list end
  return list
end

local function push(dh, id, item)
  X(dh)
  dh.store.nextInvite = dh.store.nextInvite + 1
  item.id = dh.store.nextInvite
  item.at = dh.now()
  local list = inbox(dh, id)
  list[#list + 1] = item
  while #list > XI.MAX_PER_TARGET do table.remove(list, 1) end
  return item
end
XI.push = push

local function remember(dh, ownerId, otherId, otherName)
  local u = dh.store.users[ownerId]
  if not u then return end
  u.recent = type(u.recent) == "table" and u.recent or {}
  for i = #u.recent, 1, -1 do if u.recent[i].id == otherId then table.remove(u.recent, i) end end
  table.insert(u.recent, 1, { id = otherId, name = otherName, at = dh.now() })
  while #u.recent > XI.RECENT_MAX do table.remove(u.recent) end
end

---------------------------------------------------------------- the bot's DM

-- DM the target through the bot: a DM channel, then the message. Failure is
-- reported to the SENDER's inbox in words.
function XI.dm(dh, fromId, fromName, toId, toName, inv)
  local x = X(dh)
  local key = fromId .. ">" .. toId
  if x.dms[key] and dh.now() - x.dms[key] < XI.DM_GAP then return "recent" end
  x.dms[key] = dh.now()
  local what = inv.kind == "battle" and "a battle" or inv.kind == "world" and "their world"
               or inv.kind == "tournament" and "a tournament" or "their Link Hub"
  local lines = { ("**%s** invited you to %s in RetroRecomped."):format(fromName or "A friend", what),
                  "Code: `" .. inv.code .. "`" }
  local web = dh.publicUrl ~= "" and InviteLink.webLink(dh.publicUrl, inv) or nil
  if web then lines[#lines + 1] = web end
  lines[#lines + 1] = "`" .. InviteLink.deepLink(inv) .. "`"
  lines[#lines + 1] = "Open the game (Online Hub > JOIN FRIEND, or LINK > JOIN) and paste the code. The invite also waits in the game for 15 minutes."
  local content = table.concat(lines, "\n")
  local headers = { Authorization = "Bot " .. dh.botToken, ["Content-Type"] = "application/json", Accept = "application/json" }
  local function tellSender(text)
    push(dh, fromId, { type = "status", title = "Invite not delivered", text = text })
    dh:save()
  end
  dh:call({ method = "POST", url = XI.API .. "/users/@me/channels", headers = headers,
            body = Json.encode({ recipient_id = toId }) }, function(res)
    local ok, ch = pcall(Json.decode, res and res.body or "")
    if not (res and res.status == 200 and ok and type(ch) == "table" and DiscordApi.validId(ch.id)) then
      tellSender(XI.explainDm(res, toName))
      return
    end
    dh:call({ method = "POST", url = XI.API .. "/channels/" .. ch.id .. "/messages", headers = headers,
              body = Json.encode({ content = content, allowed_mentions = { parse = {} } }) }, function(r2)
      if not (r2 and r2.status >= 200 and r2.status < 300) then tellSender(XI.explainDm(r2, toName)) end
    end)
  end)
  return "dm"
end

-- Discord's answer to a DM -> a sentence for the sender
function XI.explainDm(res, toName)
  local who = toName or "your friend"
  local code
  local ok, t = pcall(Json.decode, res and res.body or "")
  if ok and type(t) == "table" then code = tonumber(t.code) end
  if not res then return ("The Link Hub couldn't reach Discord to message %s. They'll still see the invite if they open the game in the next 15 minutes."):format(who) end
  if code == 50007 or res.status == 403 then
    return ("Discord won't let the hub's bot message %s: they need to share a server with the bot and allow DMs from server members. They'll still see the invite in the game for 15 minutes."):format(who)
  end
  if res.status == 401 then return "The Link Hub's bot token is wrong or expired (hub owner: check POKEPORT_DISCORD_BOT_TOKEN)." end
  if res.status == 429 then return "Discord asked the hub's bot to slow down. Try again in a minute." end
  return ("Discord didn't deliver the message to %s (%s)."):format(who, tostring(res.status))
end

---------------------------------------------------------------- messages

local function me(dh, msg)
  local u, s = dh:userFor(msg.session)
  return u, s
end

function XI.invite(dh, conn, msg)
  local u = me(dh, msg)
  if not u then return err("session", "Sign in with Discord through the Link Hub first.") end
  local x = X(dh)
  local to = msg.to
  if not DiscordApi.validId(to) then return err("bad", "That isn't a Discord user.") end
  if to == u.id then return err("self", "That's you.") end
  local inv = InviteLink.parse(msg.secret)
  local secret = inv and InviteLink.secret(inv)
  if not secret then return err("bad", "That invite has no code to join.") end
  -- per-sender rate
  local list = x.sent[u.id] or {}
  local keep = {}
  for _, t in ipairs(list) do if dh.now() - t < XI.SEND_WINDOW then keep[#keep + 1] = t end end
  if #keep >= XI.SEND_MAX then return err("busy", "You've sent a lot of invites. Wait a few minutes.") end
  keep[#keep + 1] = dh.now()
  x.sent[u.id] = keep
  local target = dh.store.users[to]
  local toName = nameOf(target) or cleanName(msg.toName)
  local fromName = nameOf(u) or "A friend"
  local isOnline = online(dh, to)
  local delivery
  if isOnline then
    delivery = "online"
  elseif XI.dmReady(dh) then
    delivery = XI.dm(dh, u.id, fromName, to, toName, inv) == "recent" and "stored" or "dm"
  elseif target then
    delivery = "stored"
  else
    keep[#keep] = nil
    return err("unlinked", (toName or "That friend") .. " hasn't linked Discord on this Link Hub, and the hub has no bot to message them. Ask them to sign in through the hub (LINK > DISCORD), or SHARE A LINK.")
  end
  push(dh, to, { type = "invite", from = u.id, fromName = fromName, kind = inv.kind, secret = secret,
                 game = inv.game, alsoSdk = msg.alsoSdk == true or nil })
  remember(dh, u.id, to, toName)
  remember(dh, to, u.id, fromName)
  dh:save()
  if dh.log then dh.log:info("discord: an invite was routed (%s)", delivery) end
  return { type = "discord_invite_ok", delivery = delivery, name = toName }
end

function XI.inbox(dh, conn, msg)
  local u = me(dh, msg)
  if not u then return err("session", "Sign in again.") end
  local x = X(dh)
  x.presence[u.id] = { at = dh.now(), platform = type(msg.platform) == "string" and msg.platform:sub(1, 16) or nil,
                       sdk = msg.sdk == true }
  local after = tonumber(msg.after) or 0
  local out, cursor = {}, after
  for _, it in ipairs(inbox(dh, u.id)) do
    if it.id > after and dh.now() - it.at <= XI.INVITE_TTL then
      out[#out + 1] = { id = it.id, type = it.type, from = it.from, fromName = it.fromName, kind = it.kind,
                        secret = it.secret, game = it.game, alsoSdk = it.alsoSdk, title = it.title, text = it.text,
                        age = dh.now() - it.at }
    end
    if it.id > cursor then cursor = it.id end
  end
  return { type = "discord_inbox", items = out, cursor = cursor, ttl = XI.INVITE_TTL }
end

function XI.answer(dh, conn, msg)
  local u = me(dh, msg)
  if not u then return err("session", "Sign in again.") end
  local id = tonumber(msg.id)
  local list = inbox(dh, u.id)
  for i, it in ipairs(list) do
    if it.id == id then
      table.remove(list, i)
      if it.type == "invite" and it.from then
        local name = nameOf(u) or "Your friend"
        push(dh, it.from, { type = "status", title = msg.accept and "Invite accepted" or "Invite declined",
                            text = msg.accept and (name .. " is joining you...") or (name .. " declined your invite.") })
      end
      dh:save()
      return { type = "discord_ok" }
    end
  end
  return { type = "discord_ok", gone = true }
end

function XI.contacts(dh, conn, msg)
  local u = me(dh, msg)
  if not u then return err("session", "Sign in again.") end
  local out = {}
  for _, r in ipairs(type(u.recent) == "table" and u.recent or {}) do
    local isOn, p = online(dh, r.id)
    out[#out + 1] = { id = r.id, name = nameOf(dh.store.users[r.id]) or r.name or "Discord user",
                      online = isOn, platform = p and p.platform or nil, linked = dh.store.users[r.id] ~= nil }
  end
  XI.addSynced(dh, u, out) -- dinv1: the friends the player's own PC shared (opt-in)
  return { type = "discord_contacts", list = out, dm = XI.dmReady(dh) }
end

-- dinv1: FRIENDS ON A PHONE. Discord's friends list only reaches a device
-- through the Social SDK (PC); the hub never asks Discord for it. A player
-- who turns on POPUPS > SHARE FRIENDS on their PC sends that list (ids +
-- names, nothing else) here, kept on THEIR OWN record only, for their own
-- other devices (a phone, an Xbox) signed in as the same Discord user;
-- it expires after FRIENDS_TTL, and an empty sync (the setting turned off)
-- or UNLINK wipes it. Nobody else can read it.
XI.FRIENDS_MAX = 300
XI.FRIENDS_TTL = 30 * 86400

function XI.friendsSync(dh, conn, msg)
  local u = me(dh, msg)
  if not u then return err("session", "Sign in again.") end
  local list = {}
  for _, f in ipairs(type(msg.list) == "table" and msg.list or {}) do
    if #list >= XI.FRIENDS_MAX then break end
    local id = type(f) == "table" and tostring(f.id or "") or ""
    if DiscordApi.validId(id) and id ~= u.id then
      list[#list + 1] = { id = id, name = cleanName(f.name) or ("user " .. id:sub(-4)) }
    end
  end
  if #list == 0 then u.friends = nil else u.friends = { at = dh.now(), list = list } end
  if dh.save then pcall(dh.save, dh) end
  return { type = "discord_ok", friends = #list }
end

function XI.addSynced(dh, u, out)
  local fr = type(u.friends) == "table" and u.friends or nil
  if not fr then return end
  if dh.now() - (tonumber(fr.at) or 0) > XI.FRIENDS_TTL then u.friends = nil return end
  local have = {}
  for _, c in ipairs(out) do have[c.id] = c; c.friend = false end
  for _, f in ipairs(type(fr.list) == "table" and fr.list or {}) do
    local c = have[f.id]
    if c then c.friend = true
    else
      local isOn, p = online(dh, f.id)
      local t = dh.store.users[f.id]
      out[#out + 1] = { id = f.id, name = nameOf(t) or f.name, online = isOn, friend = true,
                        platform = p and p.platform or nil, linked = t ~= nil }
    end
  end
end

function XI.find(dh, conn, msg)
  local u = me(dh, msg)
  if not u then return err("session", "Sign in again.") end
  local q = type(msg.name) == "string" and msg.name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("^@", "") or ""
  if q == "" or #q > 40 then return err("bad", "Type a Discord username or a user ID.") end
  if DiscordApi.validId(q) then
    if q == u.id then return err("self", "That's you.") end
    local t = dh.store.users[q]
    return { type = "discord_found", user = { id = q, name = nameOf(t) or ("user " .. q:sub(-4)), linked = t ~= nil } }
  end
  local low = q:lower()
  for id, t in pairs(dh.store.users) do
    if type(t.username) == "string" and t.username:lower() == low then
      if id == u.id then return err("self", "That's you.") end
      return { type = "discord_found", user = { id = id, name = nameOf(t), linked = true } }
    end
  end
  -- dinv1: the start of a name (a game keyboard holds 7-10 letters): one linked
  -- username beginning with it, at least 3 letters typed
  if #low >= 3 then
    local hit, n = nil, 0
    for id, t in pairs(dh.store.users) do
      if id ~= u.id and type(t.username) == "string" and t.username:lower():sub(1, #low) == low then hit, n = id, n + 1 end
    end
    if n == 1 then return { type = "discord_found", user = { id = hit, name = nameOf(dh.store.users[hit]), linked = true } } end
    if n > 1 then return err("many", ("More than one name starts with %q: type more of it."):format(q)) end
  end
  return err("notfound", ("Nobody called %q has linked Discord on this Link Hub. Ask them for their Discord user ID (Discord > Settings > Advanced > Developer Mode, then right-click their name > Copy User ID), or have them invite you first."):format(q))
end

function XI.lookup(dh, conn, msg)
  local u = me(dh, msg)
  if not u then return err("session", "Sign in again.") end
  local users = {}
  local n = 0
  for _, id in ipairs(type(msg.ids) == "table" and msg.ids or {}) do
    n = n + 1
    if n > 200 then break end
    if DiscordApi.validId(id) and dh.store.users[id] then
      local isOn, p = online(dh, id)
      users[id] = { online = isOn, sdk = p and p.sdk or false, platform = p and p.platform or nil }
    end
  end
  return { type = "discord_lookup", users = users }
end

---------------------------------------------------------------- pairing (device code)

function XI.newPairCode()
  local raw = Crypto.randomBytes(8)
  local a = XI.PAIR_ALPHABET
  local out = {}
  for i = 1, 8 do
    local b = raw:byte(i)
    out[#out + 1] = a:sub(b % #a + 1, b % #a + 1)
  end
  return table.concat(out, "", 1, 4) .. "-" .. table.concat(out, "", 5, 8)
end

function XI.cleanPair(s)
  if type(s) ~= "string" then return nil end
  s = s:upper():gsub("[^%w]", "")
  if #s ~= 8 then return nil end
  return s:sub(1, 4) .. "-" .. s:sub(5, 8)
end

local LINK_FORM = [[<h2>Link a device to Discord</h2><p>Type the code your Xbox (or other device) shows.</p>
<form method="get" action="/link"><input name="code" maxlength="9" autocomplete="off" autocapitalize="characters"
style="font:700 26px ui-monospace,monospace;letter-spacing:3px;text-align:center;width:12ch;padding:10px;border-radius:10px;border:0">
<br><button type="submit">CONTINUE</button></form><p>%s</p>]]

function XI.linkPage(dh, req)
  local x = X(dh)
  local q = req.query or {}
  local page = dh.page or function(_, inner) return inner end
  local function form(note, status)
    return { status = status or 200, headers = { ["Content-Type"] = "text/html; charset=utf-8" },
             body = page("Link a device", LINK_FORM:format(note or "Then approve on Discord's page. The device finishes by itself.")) }
  end
  if not q.code or q.code == "" then return form() end
  local ip = req.ip or "?"
  local m = x.misses[ip]
  if m and dh.now() - m.at > 600 then m = nil x.misses[ip] = nil end
  if m and m.n >= XI.PAIR_MISSES then return form("Too many wrong codes. Wait 10 minutes and try again.", 429) end
  local code = XI.cleanPair(q.code)
  local state = code and x.pairs[code]
  local p = state and dh.pending[state]
  if not p then
    x.misses[ip] = { n = (m and m.n or 0) + 1, at = m and m.at or dh.now() }
    return form("That code isn't right or has expired. Check the device and try again.", 404)
  end
  if p.code or p.denied then return form("That code was already used. Start again on the device if it didn't finish.") end
  return { status = 302, headers = { Location = p.url }, body = "" }
end

---------------------------------------------------------------- install

function XI.install(DH)
  if DH._xbi1 then return end
  DH._xbi1 = true
  local oBegin, oMessage, oUpdate, oHttp, oInfo, oForget = DH.begin, DH.message, DH.update, DH.http, DH.info, DH.forget

  -- unlink: the account's waiting invites go too
  function DH:forget(userId)
    if type(self.store.invites) == "table" then self.store.invites[userId] = nil end
    return oForget(self, userId)
  end

  function DH:begin(conn, msg)
    local r = oBegin(self, conn, msg)
    if type(r) == "table" and r.type == "discord_begin_ok" then
      local x = X(self)
      local code
      for _ = 1, 5 do
        code = XI.newPairCode()
        if not x.pairs[code] then break end
      end
      x.pairs[code] = msg.state
      r.pairCode = code
      r.pairUrl = self.publicUrl .. "/link"
    end
    return r
  end

  function DH:info()
    local r = oInfo(self)
    r.invites = XI.enabled(self)
    r.dm = XI.dmReady(self)
    return r
  end

  local HANDLERS = { discord_invite = XI.invite, discord_inbox = XI.inbox, discord_invite_answer = XI.answer,
                     discord_contacts = XI.contacts, discord_find = XI.find, discord_lookup = XI.lookup,
                     discord_friends_sync = XI.friendsSync } -- dinv1
  function DH:message(conn, msg)
    local h = HANDLERS[msg.type]
    if h then
      if not XI.enabled(self) then return err("off", "This Link Hub doesn't route Discord invites (hub_config.lua: discord.invites).") end
      return h(self, conn, msg)
    end
    return oMessage(self, conn, msg)
  end

  function DH:update()
    oUpdate(self)
    local x = X(self)
    if self.now() - x.lastSweep < 30 then return end
    x.lastSweep = self.now()
    for code, state in pairs(x.pairs) do if not self.pending[state] then x.pairs[code] = nil end end
    local changed = false
    for id, list in pairs(self.store.invites) do
      for i = #list, 1, -1 do
        if self.now() - (list[i].at or 0) > XI.INVITE_TTL then table.remove(list, i) changed = true end
      end
      if #list == 0 then self.store.invites[id] = nil end
    end
    for k, t in pairs(x.dms) do if self.now() - t > XI.DM_GAP then x.dms[k] = nil end end
    if changed then self:save() end
  end

  function DH:http(req)
    if req.path == "/link" and req.method == "GET" then return XI.linkPage(self, req) end
    return oHttp(self, req)
  end
end

return XI
