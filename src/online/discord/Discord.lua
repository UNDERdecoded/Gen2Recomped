-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- DISCORD IN THE GAME AND THE LAUNCHER (docs/discord-setup.md): the one place
-- the rest of the app talks to.
--
--   Discord.tick(dt)          once a frame (the launcher's update, and the
--                             game's through DiscordPresence.update)
--   Discord.installGame(game) Game:load (one line): the LINK menu's DISCORD
--                             row, battle codes for pending invites, ticking
--   Discord.state() -> what the screens show: { signedIn, user, sdk = { installed,
--                     why, status }, friends, invites, notice, pending }
--   Discord.inviteFriend(id, "world"|"battle")   Discord.accept(inviteId)
--   Discord.join(secret | link)                   (a Discord "Join" click,
--                             an accepted invite, a pasted link)
--
-- Without the Social SDK (phones, Xbox, a PC without the files) the
-- sign-in, the profile and the shareable links still work; the friends list,
-- Discord invites and SDK presence hide themselves.
--
-- PRIVACY: friends' names and statuses come from the player's own Discord
-- session and stay on this screen; nothing here sends them anywhere. The
-- only parties this code talks to are Discord (through the SDK) and the
-- player's own Link Hub (sign-in).

local Auth = require("src.online.discord.Auth")
local DiscordApi = require("src.online.discord.DiscordApi")
local InviteLink = require("src.online.discord.InviteLink")
local Sdk = require("src.online.discord.SocialSdk")

local Discord = {}

Discord.PRESENCE_EVERY = 2.0
Discord.FRIENDS_EVERY = 15.0

local S = {
  client = nil, clientWhy = nil, status = "off", friends = {}, friendsAt = -1e9,
  invites = {}, notice = nil, noticeAt = 0, pendingInvite = nil, pendingJoin = nil,
  presenceAt = -1e9, presenceKey = nil, tokenVersion = -1, game = nil, t = 0,
  ipcMuted = false, refreshAsked = false,
}
Discord._s = S

local function now() return S.t end

-- upd3: EVERY INVITE / ACCEPT / JOIN STEP GOES TO log.txt with its result.
-- A live "404" reached the player with nothing in the log at all; the next
-- one says which call answered it. Codes and secrets are never logged (only
-- their kind and length): they carry the host's address.
local function dlog(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("discord: %s", msg) end)
end
Discord._log = dlog

-- the SDK's / Discord's error text -> what the player is told (upd3)
function Discord.explain(err, what)
  local e = tostring(err or "")
  local low = e:lower()
  if low:find("404", 1, true) or low:find("not found", 1, true) or low:find("unknown", 1, true) then
    if what == "invite" then
      return "Discord couldn't find that friend's game any more: what they invited you to has closed or changed. Ask them to invite you again."
    end
    return "Discord couldn't find that game any more (it closed or changed). Try again."
  end
  if low:find("403", 1, true) or low:find("forbidden", 1, true) or low:find("missing access", 1, true) then
    return "Discord refused it (" .. e .. "). Sign out of Discord here and sign in again."
  end
  if low:find("401", 1, true) or low:find("unauthor", 1, true) then
    return "Discord's sign-in has expired. Sign out of Discord here and sign in again."
  end
  if low:find("429", 1, true) or low:find("rate", 1, true) then
    return "Discord says to slow down. Wait a minute and try again."
  end
  if e == "" then return "Discord gave no reason." end
  return "Discord said: " .. e
end

local function say(text)
  S.notice, S.noticeAt = tostring(text), now()
end
Discord.say = say

---------------------------------------------------------------- the SDK

local function sdkWanted()
  if os.getenv("POKEPORT_NO_DISCORD") == "1" and not Sdk._fakeLib then return false end
  return Auth.signedIn() and Auth.hasSocialScopes()
end

local function exePath()
  local okF, ffi = pcall(require, "ffi")
  if not okF then return nil end
  if ffi.os == "Windows" then
    pcall(ffi.cdef, "unsigned long GetModuleFileNameA(void *module, char *name, unsigned long size);")
    local b = ffi.new("char[1024]")
    local ok, n = pcall(function() return ffi.C.GetModuleFileNameA(nil, b, 1024) end)
    if ok and tonumber(n) and tonumber(n) > 0 then return ffi.string(b, n) end
  elseif ffi.os == "Linux" then
    pcall(ffi.cdef, "long readlink(const char *path, char *buf, unsigned long size);")
    local b = ffi.new("char[1024]")
    local ok, n = pcall(function() return ffi.C.readlink("/proc/self/exe", b, 1023) end)
    if ok and tonumber(n) and tonumber(n) > 0 then return ffi.string(b, n) end
  end
  return nil
end

-- the command Discord runs to start the game for a "Join" while it is closed
function Discord.launchCommand()
  local exe = exePath()
  if not exe then return nil end
  local cmd = '"' .. exe .. '"'
  local fs = love and love.filesystem
  local fused = fs and fs.isFused and fs.isFused()
  if not fused and fs and fs.getSource then
    local ok, src = pcall(fs.getSource)
    if ok and src then cmd = cmd .. ' "' .. src .. '"' end
  end
  return cmd
end

local function closeClient()
  if S.client then S.client:close() end
  S.client, S.status = nil, "off"
  S.sdkPresenting = false -- upd2
  S.friends, S.invites, S.notice, S.pendingInvite, S.share = {}, {}, nil, nil, nil
  Discord.restoreIpc("the Discord client closed") -- upd5
end
Discord.closeClient = closeClient

local function timed(name, fn, ...) -- upd6: a step that could hold the window, timed into the boot trace
  local okB, BootTrace = pcall(require, "src.core.BootTrace")
  if okB and BootTrace.timed then return BootTrace.timed(name, fn, ...) end
  return fn(...)
end

local function openClient()
  if S.client or S.clientWhy then return end
  local installed, why = timed("discord: SDK file check", Sdk.installed)
  if not installed then S.clientWhy = why return end
  local client, err = timed("discord: SDK load + init", Sdk.open, DiscordApi.APP_ID)
  if not client then S.clientWhy = err return end
  S.client, S.status = client, "connecting"
  S.tokenVersion = -1
  -- upd4: the launch command BEFORE connecting (Discord's guide: at startup), so
  -- an invite accepted while the game is closed can start it
  if not S.launchRegistered then
    S.launchRegistered = true
    local cmd = Discord.launchCommand()
    local okL = cmd and timed("discord: register launch command", client.registerLaunch, client, cmd)
    dlog("launch command %s", cmd and (okL and "registered" or "REFUSED") or "unknown (no executable path)")
  end
end

local function feedToken()
  local token, expiresAt = Auth.accessToken()
  if not token then return end
  if expiresAt and expiresAt > 0 and expiresAt < os.time() + 120 and not S.refreshAsked then
    S.refreshAsked = true
    Auth.refreshAccess()
  end
  local v = Auth.accessVersion()
  if v ~= S.tokenVersion then
    S.tokenVersion = v
    S.client:token(token)
    S.refreshAsked = false
  end
end

---------------------------------------------------------------- presence

local function gameLabel()
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not okV then return nil end
  local info = GV.VERSIONS[GV.get()]
  return info and (info.launcherName or info.label) or nil
end

---------------------------------------------------------------- what is running (upd1)
--
-- WHY THIS EXISTS. Only Game.lua (the cartridge games) called installGame, so
-- S.game was nil all through Colosseum, Colosseum+ and XD -- which run on
-- src/colosseum/ColosseumRuntime, not Game.lua. Their profile said "In the
-- launcher" (a friend saw "IN GAME ... nothing to join yet"), a Discord join
-- landed in S.pendingJoin with nobody to take it (accepting "did nothing"),
-- and a battle invite waited five minutes for a code that runtime never
-- publishes. ColoOnline.install now attaches its object here (one line), and
-- main.lua's returnToLauncher detaches both kinds.

-- the running game: { engine = "pokemon" | "colosseum" | "xd", version, label } | nil
function Discord.playing()
  local okV, GV = pcall(require, "src.core.GameVersion")
  local v = okV and GV.get and GV.get() or nil
  if S.colo then
    local engine = (okV and GV.isXd and GV.isXd(v)) and "xd" or "colosseum"
    local label = gameLabel() or (engine == "xd" and "Pokemon XD" or "Pokemon Colosseum")
    -- onlmods7: a COLOSSEUM+ run (the runtime host's .plus session) says so: "Pokemon Colosseum+ - Phenac City"
    -- cprename1: shown as "Pokemon Colosseum: Heart of Orre" (Discord, friends list); the engine / version ids stay "colosseum"
    if engine == "colosseum" and type(S.colo) == "table" and type(S.colo.host) == "table" and S.colo.host.plus ~= nil
       and not tostring(label):find("Heart of Orre", 1, true) then label = tostring(label) .. ": Heart of Orre" end
    return { engine = engine, version = v, label = label }
  end
  if S.game then return { engine = "pokemon", version = v, label = gameLabel() } end
  return nil
end

-- ColoOnline.install (Colosseum / Colosseum+ / XD share that runtime)
function Discord.attachColo(co)
  S.colo = co
  S.game = nil -- one game at a time
  S.startedAt = os.time()
end

-- a session this game already has open that a friend can join, as an invite
-- ({ kind, code, game, max }) -- nil in the launcher and when nothing is open
function Discord.openSession()
  local p = Discord.playing()
  if not p or p.engine == "xd" then return nil end
  if p.engine == "colosseum" then
    -- a direct battle / trade this player is hosting (LINK > BATTLE / TRADE)
    local okD, CD = pcall(require, "src.colosseum.online.ColoDirect")
    if okD and type(CD) == "table" and CD.session and CD.session.role == "host" and CD.code then
      local okC, code = pcall(CD.code)
      if okC and code then return { kind = "battle", code = code, game = p.version, max = 2 } end
    end
  end
  local inv = Discord.currentInvite("world")
  if inv and inv.kind == "world" then inv.max = 8 return inv end
  return nil
end

-- main.lua returnToLauncher, and the Colosseum host's quit
function Discord.leftGame(which)
  if which == nil or which == "colo" then S.colo = nil end
  if which == nil or which == "game" then S.game = nil end
  if S.pendingInvite and S.pendingInvite.waiting then S.pendingInvite = nil end
  S.share = nil
end

-- the Social SDK may be there now (the updater installed the native extras)
function Discord.sdkChanged()
  if not S.client then S.clientWhy = nil end
end

-- a line the player sees at once (a popup over any screen) AND in the menus
function Discord.feedback(title, text)
  say(text)
  local ok, Toast = pcall(require, "src.ui.online.DiscordToast")
  if ok and Toast.push then pcall(Toast.push, { kind = "status", title = title, text = text }) end
end

-- can this game host something a friend joins? true | false, why
function Discord.canHost(kind)
  local p = Discord.playing()
  if not p then return true end -- the launcher: its hub, or pick a game (DiscordPanel)
  if p.engine == "xd" then
    return false, "Pokemon XD has no online play yet, so there is nothing for a friend to join."
  end
  if p.engine == "colosseum" and S.colo and S.colo.blocked then
    local why = S.colo:blocked()
    if why then return false, why end
  end
  return true
end

-- onlplaces1: where the player is, as the game names it (src/online/PlaceNames),
-- for an audience ("discord" | "friends"); nil in the launcher, on a title
-- screen with no map, or when a privacy mode hides it (PlaceNames.hidden)
function Discord.place(audience)
  local okP, Place = pcall(require, "src.online.PlaceNames")
  if not okP then return nil end
  if Place.hidden(audience) then return nil end
  local p = Discord.playing()
  if not p then return nil end
  if p.engine ~= "pokemon" then
    local f
    pcall(function() f = S.colo and S.colo.field and S.colo:field() end)
    if not f then return nil end
    local okR, room = pcall(function() return require("src.colosseum.online.ColoPos").roomOf(f) end)
    if not (okR and room) then return nil end
    local okN, name = pcall(Place.coloRoom, f, room, p.engine)
    return okN and name or nil
  end
  local okD, DP = pcall(require, "src.core.DiscordPresence")
  local ps = okD and DP._state or {}
  if ps.mapId == nil then return nil end
  return ps.location
end

-- what the profile shows; the join secret is the code being shared, if any
function Discord.activity()
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  local ps = okP and DP._state or {}
  local playing = Discord.playing() -- upd1: every engine, not only Game.lua's
  local label = playing and playing.label or nil
  local where
  if playing and playing.engine ~= "pokemon" then
    -- the Colosseum runtime keeps no DiscordPresence state: say what it is
    where = (S.colo and S.colo.field and S.colo:field()) and "Exploring" or "Playing"
    where = Discord.place("discord") or where -- onlplaces1: the room's own place name (PlaceNames.coloRoom), not "Exploring" / a room id
    ps = {}
  else
    where = ps.location or "Title screen"
    if ps.mapId ~= nil and Discord.place("discord") == nil then where = "Playing" end -- onlplaces1: privacy mode: the game only (details keep "<game> - ..." for friendGame)
  end
  local a = {
    details = label and (label .. " - " .. where) or "In the launcher",
    state = ps.activity == "battle" and (ps.battleLabel or "In battle")
            or (ps.activity == "exploring" and "Exploring") or (playing and playing.engine ~= "pokemon" and "In game")
            or "In the menus",
    largeImage = "logo", largeText = "RetroRecomped", -- upd2: hover text only; Discord names the app itself
    start = ps.startedAt or S.startedAt or os.time(),
  }
  -- upd1: a world (or a direct battle) already open is joinable as it is: the
  -- party and its secret go out without the player having to press INVITE
  -- first, so a friend's JOIN / Ask to Join works.
  --
  -- upd3: THE PARTY ID IS STABLE FOR THE WHOLE SESSION. It used to be built
  -- from the invite code ("recomped-w-<code>"), and a world's code changes
  -- after it opens (the router's port mapping or the public address arrive a
  -- few seconds later, InviteCode re-encodes). Every change was a NEW party:
  -- an invite sent a moment earlier pointed at a party the host no longer
  -- had, and Discord answered the friend's ACCEPT with 404 Not Found. Now the
  -- id is minted once per session (partyIdFor) and only the join secret
  -- follows the current code -- Discord hands the friend the secret the host
  -- has at the moment they accept, so they get the up-to-date address too.
  local inv, size, max
  if S.share then
    local open = Discord.openSession()
    if open and open.kind == S.share.kind then S.share = open end -- the code as it is now
    inv, size, max = S.share, S.share.size or 1, S.share.max or (S.share.kind == "world" and 8 or 2)
  elseif ps.joinCode then
    local kind = ps.joinKind == "tournament" and "tournament" or "battle"
    inv = { kind = kind, code = ps.joinCode, game = S.game and (require("src.core.GameVersion").get()) or nil }
    size, max = ps.partySize or 1, ps.partyMax or 2
  else
    inv = Discord.openSession()
    if inv then size, max = inv.size or 1, inv.max or (inv.kind == "world" and 8 or 2) end
  end
  if inv then
    -- upd6: a joiner shows the host's party (from the invite it accepted), one more in it
    a.partyId = S.joinedParty or Discord.partyIdFor(inv.kind)
    if S.joinedParty then size = math.min((size or 1) + 1, max or 8) end
    a.partySize, a.partyMax = size, max
    a.joinSecret = InviteLink.secret(inv)
  else
    S.party = nil -- nothing open: the next session gets a new party
    -- (a join in progress keeps the host's party a minute while it connects)
    if S.joinedParty and now() - (S.joinedAt or 0) > 60 then S.joinedParty = nil end
  end
  return a
end

-- one party id per session and kind: "recomped-<k>-<random>" (upd3)
function Discord.partyIdFor(kind)
  local tag = InviteLink.KINDS[kind] or "m"
  if not (S.party and S.party.tag == tag) then
    local okC, Crypto = pcall(require, "src.online.discord.Crypto")
    local raw = okC and Crypto.randomBytes and Crypto.randomBytes(9) or tostring(math.random(1, 2 ^ 30))
    local hex = raw:gsub(".", function(c) return ("%02x"):format(c:byte()) end)
    S.party = { tag = tag, id = "recomped-" .. tag .. "-" .. hex }
  end
  return S.party.id
end

local function pushPresence(force)
  if not (S.client and S.status == "ready") then return end
  if not force and now() - S.presenceAt < Discord.PRESENCE_EVERY then return end
  S.presenceAt = now()
  local a = Discord.activity()
  local key = table.concat({ a.details or "", a.state or "", a.joinSecret or "", tostring(a.partySize) }, "|")
  if key == S.presenceKey and not force then return end
  S.presenceKey = key
  -- upd3/upd5: ONE presence writer. The Discord-app (IPC) presence is not
  -- just muted but RELEASED (its activity cleared, its pipe closed) BEFORE the
  -- SDK's goes out: both write the same application's activity for the same
  -- process, and the desktop client kept the IPC one ("In the launcher", no
  -- party) -- a friend's ACCEPT then found no joinable activity for us and
  -- Discord answered 404. A failed SDK presence brings the IPC one back
  -- (sdkPresenceResult), so the player is never left with none.
  if not S.sdkPresenceFailed then Discord.releaseIpc() end
  local sent = S.client:setActivity(a)
  S.partySentAt = now() -- upd3: when this party last went to Discord
  S.presenceSeq = (S.presenceSeq or 0) + 1 -- results come back in order
  S.sentParties = S.sentParties or {}
  S.sentParties[S.presenceSeq] = a.partyId or false
  S.sentParties[S.presenceSeq - 32] = nil
  local plats = S.client and S.client.lib and S.client.lib.lastPlatforms -- upd4: 1 = Desktop (needed for invites)
  dlog("presence #%d -> SDK: %s | party %s %s/%s | join secret %s | platforms %s (send %s)", S.presenceSeq,
       tostring(a.details), tostring(a.partyId or "none"), tostring(a.partySize), tostring(a.partyMax),
       a.joinSecret and (a.joinSecret:match("^join:(%a)") or "?") .. " len " .. #a.joinSecret or "none",
       plats and tostring(plats) or "not set by this library", sent and "queued" or "REFUSED")
  S.partyId = a.partyId -- upd1: what isOwnInvite compares
end

-- upd5: the IPC presence steps aside completely while the SDK presents:
-- its activity is CLEARED and its connection closed (DiscordPresence.shutdown),
-- not just paused -- a paused IPC activity stayed on the profile.
function Discord.releaseIpc()
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  if not (okP and DP._state and DP.shutdown) then return false end
  local st = DP._state
  if not (st.enabled or st.connected) then return false end
  local wasConnected = st.connected
  pcall(DP.shutdown)
  S.ipcMuted, S.ipcReleased = true, true
  dlog("IPC presence %s: the SDK presents now", wasConnected and "cleared and closed" or "stopped")
  return true
end

-- upd5: ...and comes back when the SDK cannot (its presence failed, or the
-- client closed): a cartridge game's own detailed presence, else the generic
-- one (Discord.ipcPresence starts it on its next tick)
function Discord.restoreIpc(why)
  if not S.ipcMuted then return false end
  S.ipcMuted, S.ipcReleased, S.ipcRetryAt = false, false, nil
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  if okP and S.game and DP.init then pcall(DP.init, S.game) end
  dlog("IPC presence back (%s)", tostring(why))
  return true
end

-- upd2: one presence owner. ok = the SDK's presence was accepted.
-- upd5: EVERY result is logged, with the presence it answers.
function Discord.sdkPresenceResult(ok, err)
  S.presenceAcked = math.min((S.presenceAcked or 0) + 1, S.presenceSeq or 0) -- never ahead of what was sent
  local forParty = S.sentParties and S.sentParties[S.presenceAcked]
  dlog("presence #%d result: %s%s (party %s)", S.presenceAcked or 0, ok and "ok" or "FAILED",
       ok and "" or (" -- " .. tostring(err)), tostring(forParty or "none"))
  if ok then
    S.sdkPresenting = true
    S.sdkPresenceFailed = false
    if (S.presenceAcked or 0) >= (S.presenceSeq or 0) then S.confirmedParty = S.partyId end -- upd3: what sendPendingInvite waits for
    Discord.releaseIpc()
  else
    S.sdkPresenting = false
    S.sdkPresenceFailed = true -- upd3: the IPC presence may run again (ipcPresence)
    Discord.restoreIpc("the SDK's presence failed: " .. tostring(err))
    if not S.presenceWarned then
      S.presenceWarned = true
      pcall(function() require("src.core.Logger").warn("discord: the SDK's rich presence failed (%s); the Discord app's presence is used instead", tostring(err)) end)
    end
  end
end
-- upd2: THE PRESENCE WITHOUT THE SDK (the local Discord app, IPC) for every
-- screen Game.lua does not run: the launcher home ("In the launcher"),
-- Colosseum / Colosseum+, XD. It used to start only inside a cartridge game
-- (Game.lua -> DiscordPresence.init), so the launcher and the disc games
-- showed nothing unless the Social SDK was loaded AND signed in -- which an
-- install updated in-app never had.
function Discord.ipcPresence(dt)
  if S.sdkPresenting then return end   -- the SDK's presence owns it
  if S.client and S.status == "ready" and not S.sdkPresenceFailed then return end -- upd3: about to own it
  if S.game then return end            -- Game.lua runs DiscordPresence itself
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  if not (okP and DP.initGeneric and DP._state) then return end
  local st = DP._state
  if not (st.game == nil and st.generic and st.enabled) then
    if S.ipcRetryAt and now() < S.ipcRetryAt and st.game == nil then return end
    S.ipcRetryAt = now() + 30
    S.ipcAt = -1e9
    if not timed("discord: app presence connect", DP.initGeneric) then return end
  end
  if now() - (S.ipcAt or -1e9) >= Discord.PRESENCE_EVERY then
    S.ipcAt = now()
    local a = Discord.activity()
    DP.setGeneric({ details = a.details, state = a.state, partyId = a.partyId, partySize = a.partySize,
                    partyMax = a.partyMax, joinSecret = a.joinSecret })
  end
  pcall(DP.pump or DP.update, dt) -- the unwrapped one (installGame wraps DP.update to tick us)
end

---------------------------------------------------------------- events

-- upd1: is this invite event our own (sent by us, or into our own party)?
function Discord.isOwnInvite(ev)
  local me = Auth.user()
  if me and me.id and ev.sender and tostring(ev.sender) == tostring(me.id) then return true end
  if ev.kind ~= "request" and type(ev.party) == "string" and ev.party ~= "" and ev.party == S.partyId then return true end
  return false
end

local function friendName(id)
  for _, f in ipairs(S.friends) do if f.id == id then return f.name end end
  return "A friend"
end

local function onEvent(ev)
  if ev.ev == "status" then
    S.status = ev.status or "unknown"
    if S.status == "ready" then
      S.friendsAt = -1e9
      pushPresence(true)
      if not S.launchRegistered then
        S.launchRegistered = true
        local cmd = Discord.launchCommand()
        if cmd then S.client:registerLaunch(cmd) end
      end
    end
  elseif ev.ev == "presence" then
    Discord.sdkPresenceResult(ev.ok, ev.error) -- upd2
  elseif ev.ev == "token" and not ev.ok then
    S.status = "token refused"
    say("Discord didn't accept the sign-in. Sign in again.")
  elseif ev.ev == "friends" or ev.ev == "user" then
    S.friendsAt = -1e9
  elseif ev.ev == "invite" then
    local id = tonumber(ev.id)
    -- upd1: THE SENDER GOT THEIR OWN INVITE. The SDK's invite-created callback
    -- fires for every activity invite in the DM channel -- the one this
    -- player just SENT included (its sender is us), and a join request we
    -- sent too. Never list, pop up or accept our own; and an "invite" into
    -- the party we are advertising is ours whoever Discord says sent it.
    if id and Discord.isOwnInvite(ev) then
      if S.client then S.client:dropInvite(id) end
      return
    end
    if id then
      dlog("%s received (id %s, party %s; copied %s, channel id %s, message id %s, valid %s, app %s)",
           ev.kind == "request" and "join request" or "invite", tostring(id), tostring(ev.party),
           tostring(ev.cloned), ev.hasChannel and "set" or "MISSING", ev.hasMessage and "set" or "MISSING",
           tostring(ev.valid), tostring(ev.app)) -- upd6: field presence only, never values
      local kind = ev.kind == "request" and "request" or "invite"
      local inv = { id = id, sender = ev.sender, name = friendName(ev.sender), at = os.time(), kind = kind,
                    party = type(ev.party) == "string" and ev.party:match("^recomped%-(%a)%-") or nil,
                    partyId = type(ev.party) == "string" and ev.party:match("^recomped%-%a%-[%w]+$") and ev.party or nil }
      local f = Discord.friend(ev.sender)
      inv.game = f and Discord.friendGame(f) or nil
      S.invites[#S.invites + 1] = inv
      while #S.invites > 8 do
        local old = table.remove(S.invites, 1)
        if S.client then S.client:dropInvite(old.id) end
      end
      say(kind == "request" and "A friend asks to join you: see INVITES." or "New invite: see INVITES.")
      Discord.toast({ kind = kind, invite = inv })
      local okR, Runtime = pcall(require, "src.mods.Runtime")
      if okR and Runtime.emit then pcall(Runtime.emit, "discord.invite", { from = ev.sender, kind = kind }) end
    end
  elseif ev.ev == "accepted" then
    -- upd3: logged with Discord's own answer; the toast says what it means
    dlog("accept result: %s%s%s", ev.ok and "ok" or "FAILED", ev.ok and "" or (" -- " .. tostring(ev.error)),
         ev.ok and ("; join secret " .. ((type(ev.secret) == "string" and ev.secret ~= "") and
           ((ev.secret:match("^join:(%a)") or "?") .. " len " .. #ev.secret) or "EMPTY")) or "")
    if ev.ok and ev.secret and ev.secret ~= "" then Discord.join(ev.secret)
    elseif ev.ok then
      -- upd1: accepted, but the invite carried no code: the host had nothing open
      Discord.feedback("Couldn't join", "Your friend isn't hosting anything right now. Ask them to invite you again.")
    else Discord.feedback("Couldn't join", Discord.explain(ev.error, "invite")) end
  elseif ev.ev == "join" then
    dlog("join (Discord's Join button): secret %s", (type(ev.secret) == "string" and ev.secret ~= "") and
         ((ev.secret:match("^join:(%a)") or "?") .. " len " .. #ev.secret) or "EMPTY")
    if ev.secret and ev.secret ~= "" then Discord.join(ev.secret) end
  elseif ev.ev == "request_sent" then
    dlog("join request sent: %s%s", ev.ok and "ok" or "FAILED", ev.ok and "" or (" -- " .. tostring(ev.error)))
    if ev.ok then say("Asked " .. friendName(ev.to) .. " to let you in")
    else Discord.feedback("Couldn't ask", Discord.explain(ev.error)) end
  elseif ev.ev == "request_answered" then
    dlog("let-in reply: %s%s", ev.ok and "ok" or "FAILED", ev.ok and "" or (" -- " .. tostring(ev.error)))
    if not ev.ok then Discord.feedback("Couldn't let them in", Discord.explain(ev.error)) end
  elseif ev.ev == "invite_sent" then
    dlog("invite sent: %s%s", ev.ok and "ok" or "FAILED", ev.ok and "" or (" -- " .. tostring(ev.error)))
    if ev.ok then say("Invite sent to " .. friendName(ev.to))
    else Discord.feedback("Invite not sent", Discord.explain(ev.error)) end
  end
end

---------------------------------------------------------------- tick

-- the hub's public web address (for https invite links), asked once
function Discord.webBase()
  if S.webBase ~= nil then return S.webBase or nil end
  if not S.infoJob and not S.infoAsked then
    S.infoAsked = true
    local HubApi = require("src.online.discord.HubApi")
    local addr = Auth.hubAddress()
    if addr then S.infoJob = HubApi.call(addr, { type = "discord_info" }) end
  end
  return nil
end

-- the app was started by a recomped:// link (an OS URL handler, or Discord
-- launching the game): take the invite once
function Discord.takeLaunchLink(args)
  if S.launchChecked then return false end
  S.launchChecked = true
  for _, a in ipairs(type(args) == "table" and args or {}) do
    if type(a) == "string" and a:lower():find("^recomped://") then return Discord.join(a) end
  end
  return false
end

-- main.lua's love.update (DiscordToast.install) is THE ticker in every
-- engine (Pokemon games, Colosseum, XD, the launcher); the older call sites
-- (the launcher sidebar, DiscordPresence.update) only tick when it is absent
function Discord.mainTick(dt)
  S.mainAt = love and love.timer and love.timer.getTime() or os.clock()
  return Discord.tick(dt, true)
end

function Discord.tick(dt, fromMain)
  if not fromMain and S.mainAt then
    local now0 = love and love.timer and love.timer.getTime() or os.clock()
    if now0 - S.mainAt < 0.5 then return end
  end
  S.t = S.t + (tonumber(dt) or 0)
  if not S.launchChecked then pcall(Discord.takeLaunchLink, rawget(_G, "arg")) end
  if Auth.busy() then Auth.update(dt) end
  if S.infoJob then
    S.infoJob:update()
    if S.infoJob.state ~= "running" then
      local r = S.infoJob.state == "done" and S.infoJob.result or nil
      S.webBase = (type(r) == "table" and type(r.web) == "string" and r.web:match("^https?://")) and r.web or false
      S.hubInvites = type(r) == "table" and r.invites == true -- xbi1: the hub routes invites
      S.infoJob = nil
    end
  end
  pcall(Discord.ipcPresence, dt) -- upd2: presence on every screen, SDK or not
  do -- xbi1: invites through the Link Hub (Xbox and every device signed in through a hub)
    local okHI, err = pcall(function() require("src.online.discord.HubInvites").tick(dt) end)
    if not okHI and not S.hubTickErr then S.hubTickErr = true dlog("hub invites: %s", tostring(err)) end
  end
  if not sdkWanted() then
    if S.client then closeClient() end
    return
  end
  openClient()
  local c = S.client
  if not c then return end
  feedToken()
  for _, ev in ipairs(c:tick()) do
    local ok, err = pcall(onEvent, ev)
    if not ok then say("Discord: " .. tostring(err)) end
  end
  if S.status == "ready" then
    if now() - S.friendsAt > Discord.FRIENDS_EVERY then
      S.friendsAt = now()
      local before = {}
      for _, f in ipairs(S.friends) do before[f.id] = f.status end
      S.friends = c:friends()
      pcall(function() require("src.online.discord.HubInvites").noteFriends(S.friends) end) -- xbi1: which are on the hub (Xbox)
      if Discord.settings().shareFriends then pcall(function() require("src.online.discord.HubInvites").syncFriends(S.friends) end) end -- dinv1: the phone sees them (opt-in)
      -- "came online" popups: only when asked for (settings, default off),
      -- and never for the first list after connecting
      if S.friendsLoaded and Discord.settings().friendOnline then
        for _, f in ipairs(S.friends) do
          local was = before[f.id]
          if (f.status == "online" or f.status == "streaming") and was and was ~= "online" and was ~= "streaming" then
            Discord.toast({ kind = "online", friend = f })
          end
        end
      end
      S.friendsLoaded = true
    end
    pushPresence(false)
    Discord.sendPendingInvite()
    Discord.servicePendingLetIn() -- upd1
  end
end

function Discord.state()
  for _, inv in ipairs(S.invites) do
    if inv.name == "A friend" then inv.name = friendName(inv.sender) end
  end
  local installed, why = Sdk.installed()
  local auth = Auth.status()
  return {
    signedIn = auth.phase == "in", auth = auth, user = auth.user,
    sdk = { installed = installed, why = (not installed) and why or S.clientWhy, status = S.status,
            ready = S.client ~= nil and S.status == "ready",
            needsSignIn = installed and auth.phase == "in" and not Auth.hasSocialScopes() },
    friends = S.friends, invites = S.invites,
    notice = (S.notice and now() - S.noticeAt < 6) and S.notice or nil,
    pending = S.pendingInvite, pendingJoin = S.pendingJoin,
    hub = (function() -- xbi1: invites through the Link Hub
      local okHI, HI = pcall(require, "src.online.discord.HubInvites")
      local h = okHI and HI.state() or { active = false }
      h.offered = S.hubInvites == true
      return h
    end)(),
  }
end

---------------------------------------------------------------- inviting

-- the code to share for a kind: invite | nil, why
function Discord.currentInvite(kind)
  local okV, GV = pcall(require, "src.core.GameVersion")
  local game = S.game and okV and GV.get() or nil
  if kind == "world" then
    local okW, OW = pcall(require, "src.online.world.OnlineWorld")
    local s = okW and OW.current and OW.current()
    if s then
      local code = s.host and OW.inviteCode() or (s.invite and (s.invite.display or s.invite.raw))
      -- upd6: the host's relay listening code rides along ("~ROOM" in the secret)
      local relay = type(s.host) == "table" and s.host.relayCode and s.host:relayCode() or nil
      if code then return { kind = "world", code = code, game = game, relay = relay } end
      return nil, "Your world is still opening. Try again in a moment."
    end
    -- Colosseum / Colosseum+: the world hosted or joined in its LINK menu
    local okC, CW = pcall(require, "src.colosseum.online.ColoWorld")
    if okC and type(CW) == "table" and CW.current and CW.current() then
      local cs = CW.current()
      local code = (CW.isHost and CW.isHost() and CW.inviteCode and CW.inviteCode())
                   or (cs.invite and (cs.invite.display or cs.invite.raw))
      local relay = type(cs.host) == "table" and cs.host.relayCode and cs.host:relayCode() or nil -- upd6
      if code then return { kind = "world", code = code, game = "colosseum", relay = relay } end
      return nil, "Your world is still opening. Try again in a moment."
    end
    -- the launcher's own hub: its share code brings friends to it
    local okL, LH = pcall(require, "src.online.LauncherHub")
    if okL and LH.running() then
      local code = LH.shareCode()
      if code then return { kind = "hub", code = code } end
    end
    return nil, "Open a world first (LINK > WORLDS > HOST A WORLD), or start your hub."
  end
  -- upd1: the Colosseum runtime's battle is a direct link (ColoDirect), not
  -- LinkState's code; XD has no online play
  local p = Discord.playing()
  if p and p.engine == "xd" then return nil, select(2, Discord.canHost(kind)) end
  if p and p.engine == "colosseum" then
    local open = Discord.openSession()
    if open and open.kind == "battle" then return open end
    return nil, "hosting"
  end
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  local ps = okP and DP._state or {}
  if ps.joinCode and ps.joinKind ~= "tournament" then
    return { kind = "battle", code = ps.joinCode, game = game }
  end
  return nil, "hosting"
end

-- why friends / invites are not available right now, in words (upd1)
function Discord.sdkWhy()
  local installed, why = Sdk.installed()
  if not installed then
    return "Discord invites need Discord's library on this PC (" .. tostring(why) .. "). Update the game, or see docs/discord-setup.md."
  end
  if S.clientWhy then return "Discord's library didn't start: " .. tostring(S.clientWhy) end
  if not Auth.signedIn() then return "Sign in with Discord first." end
  if not Auth.hasSocialScopes() then return "Sign out and in again to turn on friends and invites." end
  if S.status ~= "ready" then return "Discord isn't connected yet (" .. tostring(S.status) .. "). Is the Discord app running?" end
  return "Discord isn't connected."
end

-- open what the invite needs in the running game (upd1): Colosseum / + host a
-- world or a direct battle, a cartridge game a world. true | false, why
local function openForInvite(kind)
  S.joinedParty = nil -- upd6: hosting our own now
  local p = Discord.playing()
  if not p then return false, nil end
  if p.engine == "colosseum" and S.colo then
    local okW, CW = pcall(require, "src.colosseum.online.ColoWorld")
    local inWorld = okW and CW.current and CW.current() ~= nil
    if kind == "battle" and not inWorld then
      local ok, why = S.colo:hostDirect("battle")
      if not ok then return false, "Couldn't open a battle: " .. tostring(why) end
      return true
    end
    if inWorld then return true end -- the world's code is on its way (Discord.currentInvite)
    local ok, why = S.colo:hostWorld()
    if not ok then return false, "Couldn't open your world: " .. tostring(why) end
    return true
  end
  if p.engine == "pokemon" and kind == "world" and S.game then
    local OW = require("src.online.world.OnlineWorld")
    local ok, s, why = pcall(OW.hostWorld, S.game, {})
    if not (ok and s) then return false, "Couldn't open your world: " .. tostring(ok and why or s) end
    return true
  end
  return false, nil
end
Discord._openForInvite = openForInvite -- xbi1: HubInvites hosts the same way

-- send now if the code exists, else start hosting and send once it does
function Discord.inviteFriend(friendId, kind)
  if not (S.client and S.status == "ready") then return false, Discord.sdkWhy() end
  if not DiscordApi.validId(friendId) then return false, "bad friend" end
  local me = Auth.user()
  if me and tostring(me.id) == tostring(friendId) then return false, "That's you." end -- upd1
  local okH, whyH = Discord.canHost(kind) -- upd1: XD says why, instead of a dead invite
  if not okH then return false, whyH end
  local inv, why = Discord.currentInvite(kind)
  -- upd1: a Colosseum player in a world who asks for a battle invites to the
  -- world (a direct battle needs the port the world holds)
  local p = Discord.playing()
  if not inv and kind == "battle" and p and p.engine == "colosseum" then
    local w = Discord.currentInvite("world")
    if w and w.kind == "world" then inv, kind = w, "world" end
  end
  if inv then
    S.share = inv
    pushPresence(true)
    S.pendingInvite = { to = friendId, kind = kind, inv = inv, at = now() }
    return true
  end
  -- upd1: nothing open yet, so there was nothing to invite to ("nothing to
  -- join yet" on the friend's side, and a battle invite in Colosseum that
  -- waited for a code nobody made). Open it now; the invite goes out the
  -- moment its code exists (sendPendingInvite).
  local opened, openWhy = openForInvite(kind)
  if opened then
    S.pendingInvite = { to = friendId, kind = kind, at = now(), waiting = true }
    return true, "hosting"
  elseif openWhy then
    return false, openWhy
  end
  if kind == "battle" and why == "hosting" then
    S.pendingInvite = { to = friendId, kind = kind, at = now(), waiting = true }
    if S.game and S.game.stack then
      local LinkState = require("src.link.LinkState")
      local ls = LinkState.new(S.game)
      S.game.stack:push(ls)
      ls:chooseMenu("host")
      return true, "hosting"
    end
    -- the launcher: a game must be picked first (DiscordPanel does it)
    return true, "pick"
  end
  return false, why
end

function Discord.sendPendingInvite()
  local p = S.pendingInvite
  if not p then return end
  if now() - p.at > 300 then S.pendingInvite = nil Discord.feedback("Invite not sent", "The invite was not sent: the code never came up (timed out).") return end
  if p.waiting then
    local inv = Discord.currentInvite(p.kind)
    if not inv then return end
    p.inv, p.waiting = inv, nil
    S.share = inv
    pushPresence(true)
    p.at = now()
    return -- the activity with the secret goes out first; the invite next tick
  end
  if now() - S.presenceAt < 0.5 then return end
  -- upd3: the invite points at the party Discord has CONFIRMED for us (the
  -- presence result), not one still in flight -- else the friend's accept
  -- looks up a party Discord never saw. Three seconds at most.
  if S.confirmedParty ~= S.partyId and now() - (S.partySentAt or 0) < 3 then return end
  local what = p.kind == "world" and "Join my world!" or "Battle me!"
  local queued = S.client:invite(p.to, what)
  dlog("send %s invite to %s with party %s: %s", tostring(p.kind), tostring(p.to), tostring(S.partyId), queued and "sent to Discord" or "REFUSED by the SDK")
  if queued then
    S.pendingInvite = nil
    -- xbi1: a friend linked on the Link Hub gets a copy there too (their Xbox sees it)
    pcall(function() require("src.online.discord.HubInvites").alsoSend(p.to, p.kind, p.inv) end)
  else
    S.pendingInvite = nil
    Discord.feedback("Invite not sent", "Discord refused the invite.")
  end
end

function Discord.accept(inviteId)
  for i, inv in ipairs(S.invites) do
    if inv.id == inviteId then
      table.remove(S.invites, i)
      if inv.hub then -- xbi1: came through the Link Hub: its join secret is right here
        return require("src.online.discord.HubInvites").accept(inv)
      end
      if inv.kind == "request" then
        -- a friend asked to join us: Discord hands them our join secret
        -- upd1: nothing open to hand over yet -> open the world first, and
        -- let them in once its code exists (tick: S.pendingLetIn)
        if Discord.playing() and not Discord.joinable() then
          local okH, whyH = Discord.canHost("world")
          local opened, why = false, whyH
          if okH then opened, why = openForInvite("world") end
          if opened then
            S.pendingLetIn = { id = inviteId, name = inv.name, at = now() }
            Discord.feedback("Opening your world", "Opening your world for " .. inv.name .. "...")
            return true
          end
          Discord.feedback("Couldn't let them in", why or "Host a world or a battle first, then LET THEM IN.")
          return false
        end
        if S.client and S.client:letIn(inviteId) then say("Letting " .. inv.name .. " in...") return true end
        Discord.feedback("Couldn't let them in", "Discord refused (" .. Discord.sdkWhy() .. ").")
        return false
      end
      local queued = S.client and S.client:accept(inviteId)
      dlog("accept invite %s from %s (party %s): %s", tostring(inviteId), tostring(inv.sender),
           tostring(inv.party), queued and "sent to Discord" or (S.client and "REFUSED by the SDK" or "no SDK client"))
      if queued then
        S.joinedParty, S.joinedAt = inv.partyId, now() -- upd6: once in, show the HOST's party (Discord groups us)
        say("Accepting " .. tostring(inv.name) .. "'s invite...")
        return true
      end
      Discord.feedback("Couldn't join", S.client and "Discord didn't take the invite (it may have expired)." or Discord.sdkWhy())
      return false
    end
  end
  return false
end

-- does our activity carry something a friend can join right now? (upd1)
function Discord.joinable()
  if S.share then return true end
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  local ps = okP and DP._state or {}
  local pl = Discord.playing()
  if ps.joinCode and (not pl or pl.engine == "pokemon") then return true end
  return Discord.openSession() ~= nil
end

-- a LET THEM IN waiting for the world it opened (upd1)
function Discord.servicePendingLetIn()
  local p = S.pendingLetIn
  if not p then return end
  if now() - p.at > 120 then
    S.pendingLetIn = nil
    Discord.feedback("Couldn't let them in", "Your world didn't open in time.")
    return
  end
  if not p.pushed then
    local inv = Discord.openSession()
    if not inv then return end
    S.share = inv
    pushPresence(true)
    p.pushed, p.at2 = true, now()
    return
  end
  if now() - (p.at2 or 0) < 0.5 then return end
  if S.confirmedParty ~= S.partyId and now() - (p.at2 or 0) < 3 then return end -- upd3: Discord has the party first
  S.pendingLetIn = nil
  if S.client and S.client:letIn(p.id) then say("Letting " .. tostring(p.name) .. " in...")
  else Discord.feedback("Couldn't let them in", "Discord refused the request (it may have expired).") end
end

function Discord.decline(inviteId)
  for i, inv in ipairs(S.invites) do
    if inv.id == inviteId then
      table.remove(S.invites, i)
      if inv.hub then return require("src.online.discord.HubInvites").decline(inv) end -- xbi1
      if S.client then S.client:dropInvite(inviteId) end
      return true
    end
  end
  return false
end

-- a friend's record by id
function Discord.friend(id)
  for _, f in ipairs(S.friends) do if f.id == id then return f end end
  return nil
end

-- which of OUR games a friend is in ("Platinum"), read from their presence
-- details ("<game> - <area>", Discord.activity); nil when not in ours
function Discord.friendGame(f)
  if type(f) ~= "table" or not f.inGame then return nil end
  local g = type(f.details) == "string" and f.details:match("^(.-)%s+%-%s+") or nil
  if g == "In the launcher" or g == "" then g = nil end
  if not g and f.details == "In the launcher" then return "the launcher" end
  return g
end

-- can we ask to join them? (in our game, in a party that has room)
function Discord.canJoin(f)
  return type(f) == "table" and f.inGame and type(f.party) == "table"
         and (tonumber(f.party[1]) or 0) < (tonumber(f.party[2]) or 0)
end

function Discord.askToJoin(friendId)
  if not (S.client and S.status == "ready") then return false, "Discord isn't connected." end
  if S.client:askToJoin(friendId) then return true end
  return false, "Discord refused the request."
end

---------------------------------------------------------------- settings

Discord.SETTINGS_PATH = "discord/settings.json"
Discord.SETTINGS_DEFAULT = { popups = true, friendOnline = false, quietInLinkBattle = true, shareFriends = false, showLocation = true } -- dinv1: + shareFriends; onlmods5: + showLocation (SHOW MY LOCATION, PlaceNames.showLocation)

function Discord.settings()
  if S.settings then return S.settings end
  local out = {}
  for k, v in pairs(Discord.SETTINGS_DEFAULT) do out[k] = v end
  local fs = love and love.filesystem
  if fs and fs.getInfo then
    local ok, info = pcall(fs.getInfo, Discord.SETTINGS_PATH)
    if ok and info then
      local okR, text = pcall(fs.read, Discord.SETTINGS_PATH)
      local okJ, t = pcall(require("src.link.Json").decode, okR and text or "")
      if okJ and type(t) == "table" then
        for k in pairs(Discord.SETTINGS_DEFAULT) do if type(t[k]) == "boolean" then out[k] = t[k] end end
      end
    end
  end
  S.settings = out
  return out
end

function Discord.setSetting(key, value)
  local st = Discord.settings()
  if Discord.SETTINGS_DEFAULT[key] == nil then return false end
  st[key] = value and true or false
  local fs = love and love.filesystem
  if fs and fs.write then
    pcall(fs.createDirectory, "discord")
    pcall(fs.write, Discord.SETTINGS_PATH, require("src.link.Json").encode(st))
  end
  return true
end

-- the popup (src/ui/online/DiscordToast.lua): invites, join requests and,
-- when turned on, "came online"; quiet while a link battle runs if asked
function Discord.inLinkBattle()
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  local ps = okP and DP._state or {}
  if ps.activity == "battle" and ps.battleLabel == "Link battle" then return true end
  local g = S.game
  local top = g and g.stack and g.stack.top and g.stack:top()
  return top ~= nil and top.stage ~= nil and top.net ~= nil
end

function Discord.toast(t)
  local st = Discord.settings()
  if not st.popups then return false end
  if st.quietInLinkBattle and Discord.inLinkBattle() then return false end
  local ok, Toast = pcall(require, "src.ui.online.DiscordToast")
  if ok then return Toast.push(t) end
  return false
end

---------------------------------------------------------------- joining

-- a running game takes the join straight away; the launcher keeps it until a
-- game is picked (S.pendingJoin, shown by DiscordPanel)
-- upd1: every outcome says so on screen (Discord.feedback: a popup over any
-- screen) -- accepting used to end in a notice only the DISCORD menu shows,
-- or in S.pendingJoin with nobody to take it, which looked like nothing.
local function cantJoin(text)
  dlog("join refused: %s", tostring(text))
  Discord.feedback("Couldn't join", text)
  return false
end

local function gameName(id)
  local okV, GV = pcall(require, "src.core.GameVersion")
  local info = okV and id and GV.VERSIONS[id]
  return info and (info.launcherName or info.label) or id
end

-- the invite's game and the running one are different families? -> its name
local function wrongFamily(inv, running)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (inv.game and okV and GV.family) then return nil end
  local a, b = GV.family(inv.game), GV.family(running)
  if a and b and a ~= b then return gameName(inv.game) end
  return nil
end

function Discord.join(text)
  local inv, why = InviteLink.parse(text)
  if not inv then return cantJoin("That invite can't be read (" .. tostring(why) .. ").") end
  -- upd1: our own session's code (our own invite came back): nothing to join
  local mine = S.share or Discord.openSession()
  if mine and mine.code and InviteLink.cleanCode(mine.code) == inv.code then
    return cantJoin("That invite is your own game.")
  end
  local p = Discord.playing()
  if p and p.engine == "colosseum" and S.colo then return Discord.joinInColo(S.colo, inv, p) end
  if p and p.engine == "xd" then
    S.pendingJoin = inv
    return cantJoin("Pokemon XD has no online play yet. Quit to the launcher: the invite waits there.")
  end
  local game = S.game
  if game and game.stack then return Discord.joinInGame(game, inv) end
  S.pendingJoin = inv
  Discord.feedback("Invite received", inv.game and ("Pick " .. tostring(gameName(inv.game)) .. " to join (Online Hub > DISCORD).")
                   or "Pick a game to join with (Online Hub > DISCORD).")
  return true
end

-- Colosseum / Colosseum+: the runtime's own door (ColoOnline:enterCode joins
-- a world code's world and links a session code directly)
function Discord.joinInColo(co, inv, p)
  local other = wrongFamily(inv, p and p.version)
  if other then return cantJoin(("That invite is for %s. Quit to the launcher to play it."):format(other)) end
  if inv.kind == "hub" then return cantJoin("That is a Link Hub invite: open it from the launcher's Online Hub.") end
  if inv.kind == "tournament" then return cantJoin("Tournaments are not in Colosseum.") end
  if co.link then return cantJoin("Finish the link you are in first, then accept again.") end
  -- upd6: the host's relay listening code, for when its address can't be reached
  if inv.relay then pcall(function() require("src.colosseum.online.ColoWorld").nextJoinRelay = inv.relay end) end
  local ok, why = co:enterCode(inv.code)
  dlog("join in Colosseum (%s code, len %d): %s", inv.kind, #inv.code, ok and "connecting" or ("FAILED -- " .. tostring(why)))
  if not ok then return cantJoin(tostring(why or "That code didn't work.")) end
  Discord.feedback("Joining", inv.kind == "world" and "Joining your friend's world..." or "Linking with your friend...")
  return true
end

function Discord.joinInGame(game, inv)
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  local ps = okP and DP._state or {}
  if ps.activity == "battle" then return cantJoin("Finish the battle first, then accept again.") end
  local top = game.stack.top and game.stack:top()
  if top and top.stage and top.net then return cantJoin("You are already linked.") end
  local okV, GV = pcall(require, "src.core.GameVersion")
  local other = okV and wrongFamily(inv, GV.get()) or nil
  if other then return cantJoin(("That invite is for %s."):format(other)) end
  if inv.kind == "world" then
    local OW = require("src.online.world.OnlineWorld")
    local ok, err = OW.joinWorld(game, inv.code, { relayRoom = inv.relay }) -- upd6
    if not ok then return cantJoin(tostring(err or "Can't join that world.")) end
    pcall(OW.openMenu, game)
    Discord.feedback("Joining", "Joining your friend's world...")
    return true
  elseif inv.kind == "tournament" then
    game.stack:push(require("src.link.Tournament").newJoinOnline(game, inv.code))
    return true
  elseif inv.kind == "hub" then
    local LH = require("src.online.LauncherHub")
    return LH.handleJoinSecret(game, inv.code)
  end
  game.stack:push(require("src.link.LinkState").newJoinOnline(game, inv.code))
  Discord.feedback("Joining", "Linking with your friend...")
  return true
end

-- the launcher picked a game for S.pendingJoin: hand it to LauncherHub's
-- pending actions (run once the game is on its map)
function Discord.pendingJoinAction()
  local inv = S.pendingJoin
  if not inv then return nil end
  S.pendingJoin = nil
  if inv.kind == "world" then return { kind = "world", code = inv.code, relay = inv.relay } end -- upd6: relay rides along
  if inv.kind == "battle" then return { kind = "join", code = inv.code } end
  return { kind = "join", code = inv.code }
end

function Discord.clearPendingJoin() S.pendingJoin = nil end

---------------------------------------------------------------- the game

function Discord.installGame(game)
  S.game = game
  S.colo = nil -- upd1: one game at a time
  -- upd5: Game.lua just started its own IPC presence (DiscordPresence.init);
  -- while the SDK presents, that one steps aside at once
  if S.client and S.status == "ready" and not S.sdkPresenceFailed then
    Discord.releaseIpc()
    S.presenceKey = nil -- the SDK's presence goes out again on the next tick
  end
  -- ticking: Game:update calls DiscordPresence.update every frame
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  if okP and not DP._discord1 then
    DP._discord1 = true
    local upd, setJoin = DP.update, DP.setJoinCode
    DP.update = function(dt, ...)
      local r = upd(dt, ...)
      local ok, err = pcall(Discord.tick, dt)
      if not ok and not S.tickErr then
        S.tickErr = true
        pcall(function() require("src.core.Logger").warn("discord: %s", tostring(err)) end)
      end
      return r
    end
    DP.setJoinCode = function(code, ...)
      setJoin(code, ...)
      if code == nil and S.share and S.share.kind == "battle" then S.share = nil end
    end
  end
  -- the LINK menu: one DISCORD row
  local okL, LinkState = pcall(require, "src.link.LinkState")
  if okL and type(LinkState) == "table" and not LinkState._discord1 and LinkState.menuItems then
    LinkState._discord1 = true
    local items, choose = LinkState.menuItems, LinkState.chooseMenu
    LinkState.menuItems = function(self, ...)
      local list = items(self, ...)
      list[#list + 1] = { id = "discord", label = "DISCORD" }
      return list
    end
    LinkState.chooseMenu = function(self, id, ...)
      if id == "discord" then
        local g = self.game
        local okS, Screen = pcall(require, "src.ui.online.DiscordGameScreen")
        if okS then Screen.open(g) end
        return
      end
      return choose(self, id, ...)
    end
    if LinkState.MENU_HELP then
      LinkState.MENU_HELP.discord = "Sign in with Discord, see friends, send invites and links."
    end
  end
end

-- tests
function Discord._reset()
  closeClient()
  for k in pairs(S) do S[k] = nil end
  S.status, S.friends, S.friendsAt, S.invites, S.presenceAt, S.tokenVersion, S.t, S.noticeAt =
    "off", {}, -1e9, {}, -1e9, -1, 0, 0
end

return Discord
