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
  S.friends, S.invites, S.notice, S.pendingInvite, S.share = {}, {}, nil, nil, nil
  if S.ipcMuted then
    local okP, DP = pcall(require, "src.core.DiscordPresence")
    if okP and DP._state then DP._state.enabled = true end
    S.ipcMuted = false
  end
end
Discord.closeClient = closeClient

local function openClient()
  if S.client or S.clientWhy then return end
  local installed, why = Sdk.installed()
  if not installed then S.clientWhy = why return end
  local client, err = Sdk.open(DiscordApi.APP_ID)
  if not client then S.clientWhy = err return end
  S.client, S.status = client, "connecting"
  S.tokenVersion = -1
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

-- what the profile shows; the join secret is the code being shared, if any
function Discord.activity()
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  local ps = okP and DP._state or {}
  local where = ps.location or "Title screen"
  local label = S.game and gameLabel() or nil
  local a = {
    details = label and (label .. " - " .. where) or "In the launcher",
    state = ps.activity == "battle" and (ps.battleLabel or "In battle")
            or (ps.activity == "exploring" and "Exploring") or "In the menus",
    largeImage = "logo", largeText = "Pokemon Gen2Recomped",
    start = ps.startedAt or os.time(),
  }
  if S.share then
    a.partyId = "recomped-" .. (InviteLink.KINDS[S.share.kind] or "m") .. "-" .. S.share.code:sub(1, 40)
    a.partySize, a.partyMax = S.share.size or 1, S.share.max or 2
    a.joinSecret = InviteLink.secret(S.share)
  elseif ps.joinCode then
    local kind = ps.joinKind == "tournament" and "tournament" or "battle"
    local inv = { kind = kind, code = ps.joinCode, game = S.game and (require("src.core.GameVersion").get()) or nil }
    a.joinSecret = InviteLink.secret(inv)
    a.partyId = "recomped-" .. (kind == "tournament" and "t" or "m") .. "-" .. tostring(ps.joinCode):sub(1, 40)
    a.partySize, a.partyMax = ps.partySize or 1, ps.partyMax or 2
  end
  return a
end

local function pushPresence(force)
  if not (S.client and S.status == "ready") then return end
  if not force and now() - S.presenceAt < Discord.PRESENCE_EVERY then return end
  S.presenceAt = now()
  local a = Discord.activity()
  local key = table.concat({ a.details or "", a.state or "", a.joinSecret or "", tostring(a.partySize) }, "|")
  if key == S.presenceKey and not force then return end
  S.presenceKey = key
  S.client:setActivity(a)
  -- one presence owner: the SDK's replaces the IPC one while it is up
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  if okP and DP._state and DP._state.enabled then
    DP._state.enabled = false
    S.ipcMuted = true
  end
end

---------------------------------------------------------------- events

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
  elseif ev.ev == "token" and not ev.ok then
    S.status = "token refused"
    say("Discord didn't accept the sign-in. Sign in again.")
  elseif ev.ev == "friends" or ev.ev == "user" then
    S.friendsAt = -1e9
  elseif ev.ev == "invite" then
    local id = tonumber(ev.id)
    if id then
      local kind = ev.kind == "request" and "request" or "invite"
      local inv = { id = id, sender = ev.sender, name = friendName(ev.sender), at = os.time(), kind = kind,
                    party = type(ev.party) == "string" and ev.party:match("^recomped%-(%a)%-") or nil }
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
    if ev.ok and ev.secret and ev.secret ~= "" then Discord.join(ev.secret)
    else say("Couldn't accept: " .. tostring(ev.error or "?")) end
  elseif ev.ev == "join" then
    if ev.secret and ev.secret ~= "" then Discord.join(ev.secret) end
  elseif ev.ev == "request_sent" then
    say(ev.ok and ("Asked " .. friendName(ev.to) .. " to let you in") or ("Couldn't ask: " .. tostring(ev.error or "?")))
  elseif ev.ev == "invite_sent" then
    say(ev.ok and ("Invite sent to " .. friendName(ev.to)) or ("Invite not sent: " .. tostring(ev.error or "?")))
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
      S.infoJob = nil
    end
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
      if code then return { kind = "world", code = code, game = game } end
      return nil, "Your world is still opening. Try again in a moment."
    end
    -- Colosseum / Colosseum+: the world hosted or joined in its LINK menu
    local okC, CW = pcall(require, "src.colosseum.online.ColoWorld")
    if okC and type(CW) == "table" and CW.current and CW.current() then
      local cs = CW.current()
      local code = (CW.isHost and CW.isHost() and CW.inviteCode and CW.inviteCode())
                   or (cs.invite and (cs.invite.display or cs.invite.raw))
      if code then return { kind = "world", code = code, game = "colosseum" } end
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
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  local ps = okP and DP._state or {}
  if ps.joinCode and ps.joinKind ~= "tournament" then
    return { kind = "battle", code = ps.joinCode, game = game }
  end
  return nil, "hosting"
end

-- send now if the code exists, else start hosting and send once it does
function Discord.inviteFriend(friendId, kind)
  if not (S.client and S.status == "ready") then return false, "Discord isn't connected." end
  if not DiscordApi.validId(friendId) then return false, "bad friend" end
  local inv, why = Discord.currentInvite(kind)
  if inv then
    S.share = inv
    pushPresence(true)
    S.pendingInvite = { to = friendId, kind = kind, inv = inv, at = now() }
    return true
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
  if now() - p.at > 300 then S.pendingInvite = nil say("The invite was not sent (timed out).") return end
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
  local what = p.kind == "world" and "Join my world!" or "Battle me!"
  if S.client:invite(p.to, what) then
    S.pendingInvite = nil
  else
    S.pendingInvite = nil
    say("Discord refused the invite.")
  end
end

function Discord.accept(inviteId)
  for i, inv in ipairs(S.invites) do
    if inv.id == inviteId then
      table.remove(S.invites, i)
      if inv.kind == "request" then
        -- a friend asked to join us: Discord hands them our join secret
        if S.client and S.client:letIn(inviteId) then say("Letting " .. inv.name .. " in...") return true end
        say("Couldn't let them in (host a world or a battle first).")
        return false
      end
      if S.client and S.client:accept(inviteId) then return true end
      say("Couldn't accept that invite.")
      return false
    end
  end
  return false
end

function Discord.decline(inviteId)
  for i, inv in ipairs(S.invites) do
    if inv.id == inviteId then
      table.remove(S.invites, i)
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
Discord.SETTINGS_DEFAULT = { popups = true, friendOnline = false, quietInLinkBattle = true }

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
function Discord.join(text)
  local inv, why = InviteLink.parse(text)
  if not inv then say("That invite can't be read (" .. tostring(why) .. ").") return false end
  local game = S.game
  if game and game.stack then return Discord.joinInGame(game, inv) end
  S.pendingJoin = inv
  say("Invite received: pick a game to join with.")
  return true
end

function Discord.joinInGame(game, inv)
  local okP, DP = pcall(require, "src.core.DiscordPresence")
  local ps = okP and DP._state or {}
  if ps.activity == "battle" then say("Finish the battle first, then accept again.") return false end
  local top = game.stack.top and game.stack:top()
  if top and top.stage and top.net then say("You are already linked.") return false end
  local okV, GV = pcall(require, "src.core.GameVersion")
  if inv.game and okV and GV.family and GV.family(inv.game) and GV.family(GV.get())
     and GV.family(inv.game) ~= GV.family(GV.get()) then
    local info = GV.VERSIONS[inv.game]
    say(("That invite is for %s."):format(info and (info.launcherName or info.label) or inv.game))
    return false
  end
  if inv.kind == "world" then
    local OW = require("src.online.world.OnlineWorld")
    local ok, err = OW.joinWorld(game, inv.code)
    if not ok then say(tostring(err or "Can't join that world.")) return false end
    pcall(OW.openMenu, game)
    return true
  elseif inv.kind == "tournament" then
    game.stack:push(require("src.link.Tournament").newJoinOnline(game, inv.code))
    return true
  elseif inv.kind == "hub" then
    local LH = require("src.online.LauncherHub")
    return LH.handleJoinSecret(game, inv.code)
  end
  game.stack:push(require("src.link.LinkState").newJoinOnline(game, inv.code))
  return true
end

-- the launcher picked a game for S.pendingJoin: hand it to LauncherHub's
-- pending actions (run once the game is on its map)
function Discord.pendingJoinAction()
  local inv = S.pendingJoin
  if not inv then return nil end
  S.pendingJoin = nil
  if inv.kind == "world" then return { kind = "world", code = inv.code } end
  if inv.kind == "battle" then return { kind = "join", code = inv.code } end
  return { kind = "join", code = inv.code }
end

function Discord.clearPendingJoin() S.pendingJoin = nil end

---------------------------------------------------------------- the game

function Discord.installGame(game)
  S.game = game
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
