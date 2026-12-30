-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- SIGN IN WITH DISCORD, the game's side. Two ways, same PKCE (Pkce.lua):
--
--   "direct"  (the default on PC) Discord's PUBLIC CLIENT flow: no secret
--             anywhere, no server of ours involved. The browser opens
--             Discord's consent page; Discord sends it back to a one-shot
--             listener on http://127.0.0.1:<port>/discord/callback (ports
--             Auth.PORTS, each registered as a redirect in the Developer
--             Portal); the game exchanges the code + verifier with Discord
--             itself. Works for private lobbies with no hub at all, and when
--             the official server is down.
--   "hub"     optional: through a Link Hub with the Discord service on
--             (src/online/hub/DiscordHub.lua; the hub holds the client
--             secret in its environment). Links the Discord account to that
--             hub's world identity, and is the way in on iOS / consoles
--             where a loopback listener can't hear the browser. (adl1:
--             Android uses "direct" too; the hub is its fallback.)
--
--   Auth.signIn([{ via = "hub" | "direct" }])   Auth.update(dt)   Auth.cancel()
--   Auth.signOut()    forget it here (and tell the hub, if linked)
--   Auth.unlink()     revoke the game's access at Discord, and make the hub
--                     forget the account when linked through one
--   Auth.status() -> { phase = "out"|"asking"|"browser"|"in"|"failed", user, why, url, shortUrl, via }
--   Auth.user()   Auth.accessToken()   Auth.linkedHub()
--
-- Stored in the save folder only (TokenStore). The player's Discord
-- password never reaches the game: it is typed into Discord's own page.

local DiscordApi = require("src.online.discord.DiscordApi")
local HubApi = require("src.online.discord.HubApi")
local Pkce = require("src.online.discord.Pkce")
local TokenStore = require("src.online.discord.TokenStore")
local Loopback = require("src.online.discord.LoopbackListen") -- adl2

local Auth = {}

Auth.POLL_EVERY = 2.0
Auth.GIVE_UP_AFTER = 600
Auth.PORTS = { 53134, 53135, 53136 }   -- register http://127.0.0.1:<port>/discord/callback for each
Auth.CALLBACK_PATH = "/discord/callback"
Auth.RESUME_GAP = 3          -- adl2: frames this far apart = the app was in the background
Auth.RESUME_HINT_AFTER = 4   -- adl2: still nothing this long after coming back: offer the paste

local st = { phase = "out" }
Auth._state = st

---------------------------------------------------------------- seams (tests replace these)

Auth.openURL = function(url)
  if love and love.system and love.system.openURL then
    local ok, res = pcall(love.system.openURL, url)
    return ok and res ~= false
  end
  return false
end
Auth.clock = function()
  local okU, Util = pcall(require, "src.online.net.Util")
  if okU and Util.time then return Util.time() end
  return os.clock()
end
Auth.wantSocialScopes = function()
  local ok, Sdk = pcall(require, "src.online.discord.SocialSdk")
  return ok and Sdk.installed and Sdk.installed() or false
end
-- one HTTPS request (inside Auth.spawn's function): status, body | nil, why
Auth.request = function(method, url, opts) return require("src.cloud.Http").request(method, url, opts) end
-- run fn off the frame: an object whose poll() is nil (running) | { kind = "done", first } | { kind = "error", error }
Auth.spawn = function(fn) return require("src.cloud.Task").new(fn) end
-- a loopback listener on 127.0.0.1:port (luasocket server, non-blocking)
Auth.listen = function(port)
  local ok, socket = pcall(require, "socket")
  if not ok then return nil end
  local srv = socket.bind("127.0.0.1", port)
  if srv then srv:settimeout(0) end
  return srv
end

---------------------------------------------------------------- which way

local function platformOs()
  if love and love.system and love.system.getOS then
    local ok, n = pcall(love.system.getOS)
    if ok then return n end
  end
  return nil
end

-- "direct" on a PC that can listen on the loopback and make HTTPS calls;
-- "hub" elsewhere (iOS, consoles)
-- adl1: ANDROID SIGNS IN DIRECTLY TOO. It used to go through the Link Hub
-- only ("the app is paused while the browser is up"), so with a hub that has
-- no Discord service (or an older hub that never answers discord_* at all)
-- the phone said "the hub did not answer" and never opened the browser. But
-- a paused app's listening socket still works: the kernel accepts the
-- browser's connection to 127.0.0.1 and buffers its GET line while LOVE is
-- paused; when the player switches back, pollListener accepts it and the
-- sign-in finishes. HTTPS goes through GameActivity.httpRequest
-- (love.system.httpRequest, src/cloud/Http.lua). No hub, no secret, the same
-- three loopback redirects the PC uses.
local function canListen()
  local ok = pcall(require, "socket")
  return ok
end
Auth.canListen = canListen -- adl1 (tests replace it)

function Auth.defaultVia()
  local env = os.getenv("POKEPORT_DISCORD_AUTH")
  if env == "hub" or env == "direct" then return env end
  local o = platformOs()
  if o == "Windows" or o == "OS X" or o == "Linux" or o == "Android" then -- adl1: + Android
    local okH, Http = pcall(require, "src.cloud.Http")
    if not okH or (Http.available and not Http.available()) then return "hub" end
    if o == "Android" and not Auth.canListen() then return "hub" end -- adl1
    return "direct"
  end
  return "hub"
end

function Auth.platform() return platformOs() end -- adl1

-- adl1: what the player sees when something goes wrong (a popup over any
-- screen) and what lands in log.txt. Tests replace it.
Auth.notify = function(title, text, level)
  pcall(function()
    local L = require("src.core.Logger")
    local f = L[level or "info"] or L.info
    f("discord: %s: %s", tostring(title), tostring(text))
  end)
  if level == "warn" or level == "error" or level == "toast" then
    pcall(function()
      local Toast = require("src.ui.online.DiscordToast")
      if Toast.push then Toast.push({ kind = "status", title = title, text = text }) end
    end)
  end
end

local function maskIp(s)
  local okO, OH = pcall(require, "src.online.OfficialHub")
  if okO and OH.mask then return OH.mask(s) end
  return s
end

-- adl1: a hub sign-in that went wrong, said plainly. reason = what HubApi
-- gave; pong = the hub's hub_pong (a ping sent after a silent begin) or nil
-- when the ping failed too; pinged = a ping was tried.
function Auth.explainHub(reason, pong, pinged)
  local r = tostring(reason or "")
  local low = r:lower()
  if low:find("no discord service", 1, true) then
    return "Discord isn't turned on in this Link Hub (hub_config.lua: discord.enabled). Update the hub's settings."
  end
  if low:find("no discord sign-in", 1, true) and not low:find("too old", 1, true) then
    return "This Link Hub's Discord sign-in isn't set up (no client secret or publicUrl on the hub)."
  end
  if low:find("too old", 1, true) then
    return "Your Link Hub doesn't support Discord sign-in yet: update the hub."
  end
  if low:find("no link hub", 1, true) then return "No Link Hub is set up for Discord sign-in." end
  if low:find("no network sockets", 1, true) then return "This build can't open network connections." end
  if pinged then
    if type(pong) ~= "table" then
      return "Can't reach the Link Hub (" .. r .. "). Check your connection, or that the hub is running."
    end
    local has = false
    for _, s in ipairs(type(pong.services) == "table" and pong.services or {}) do if s == "discord" then has = true end end
    if not has then
      return "Your Link Hub doesn't support Discord sign-in yet (an older hub, or its Discord service is off): update the hub."
    end
    return "The Link Hub didn't answer the Discord sign-in in time. Try again."
  end
  if low:find("can't reach", 1, true) or low:find("bad hub address", 1, true) then
    return "Can't reach the Link Hub (" .. r .. ")."
  end
  return r ~= "" and r or "The Link Hub did not finish the sign-in."
end

local function playerKey()
  local ok, Identity = pcall(require, "src.online.world.Identity")
  if ok and Identity.forWorld then
    local okI, id = pcall(Identity.forWorld, "discord-link")
    if okI then return id end
  end
  return nil
end

function Auth.hubAddress()
  local rec = TokenStore.load()
  return HubApi.defaultAddress(rec and rec.hub)
end

function Auth.user()
  local rec = TokenStore.load()
  return rec and rec.user or nil
end

function Auth.signedIn() return TokenStore.load() ~= nil end

-- the hub this account is linked through (nil: signed in directly only)
function Auth.linkedHub()
  local rec = TokenStore.load()
  return rec and rec.session and rec.hub or nil
end

function Auth.accessToken()
  local rec = TokenStore.load()
  if not (rec and rec.access) then return nil end
  return rec.access.token, rec.access.expiresAt
end

-- did Discord grant the Social SDK's scope? (an identify-only sign-in can't
-- drive the SDK: the screens then say "sign in again")
function Auth.hasSocialScopes()
  local rec = TokenStore.load()
  if not (rec and rec.access) then return false end
  for _, s in ipairs(rec.scopes or {}) do if s == "sdk.social_layer_presence" then return true end end
  return false
end

function Auth.status()
  local rec = TokenStore.load()
  if (st.phase == "out" or st.phase == "failed") and rec and not st.why then
    return { phase = "in", user = rec.user, hub = rec.hub, linkedHub = rec.session and rec.hub or nil }
  end
  return { phase = st.phase, user = rec and rec.user or nil, why = st.why, url = st.url,
           shortUrl = st.shortUrl, hub = st.hub, via = st.via, linkedHub = rec and rec.session and rec.hub or nil,
           pairCode = st.pairCode, pairUrl = st.pairUrl } -- xbi1
end

-- xbi1: the hub session token (nil: not linked through a hub)
function Auth.hubSession()
  local rec = TokenStore.load()
  return rec and rec.session or nil, rec and rec.hub or nil
end

local function closeServer()
  if st.server then pcall(st.server.close, st.server) end
  st.server = nil
  if st.listener then pcall(st.listener.stop) end -- adl2: the listener thread
  st.listener = nil
  st.link, st.linkAt = nil, nil -- coordfix dlink
end

local function fail(why)
  closeServer()
  st.phase, st.why, st.job, st.task, st.flow = "failed", maskIp(tostring(why or "sign-in failed")), nil, nil, nil -- adl1: mask
  -- adl1: say it (popup + log.txt): a failure used to show only in the chip's menu
  pcall(Auth.notify, "Discord sign-in", st.why, "warn")
end

local function emitSignedIn(rec)
  local okR, Runtime = pcall(require, "src.mods.Runtime")
  if okR and Runtime.emit then pcall(Runtime.emit, "discord.signed_in", { id = rec.user.id }) end
end

---------------------------------------------------------------- direct (public client)

local function openListener()
  for _, port in ipairs(Auth.PORTS) do
    local srv = Auth.listen(port)
    if srv then return srv, port end
  end
  return nil
end

local startHub -- adl1: forward (a direct start with no free port falls back to it)

-- adl2: the listener in a love.thread (LoopbackListen / loopback_worker.lua),
-- so the browser is answered while the main loop is paused. -> handle | nil, why
--   handle = { port, poll() -> msg | nil, stop() }
Auth.WORKER = "src/online/discord/loopback_worker.lua"
Auth.listenThread = function(ports, path, state)
  if not (love and love.thread and love.thread.newThread and love.thread.newChannel) then return nil, "no threads" end
  local ok, h = pcall(function()
    local out, inbox = love.thread.newChannel(), love.thread.newChannel()
    local th = love.thread.newThread(Auth.WORKER)
    th:start({ ports = ports, path = path, state = state, giveUp = Auth.GIVE_UP_AFTER + 30,
               packagePath = package.path }, out, inbox)
    local first = out:demand(3)
    if type(first) ~= "table" or first.kind ~= "port" then
      inbox:push("stop")
      error(type(first) == "table" and tostring(first.why) or tostring(th:getError() or "the listener thread did not start"), 0)
    end
    return {
      port = first.port, thread = th,
      poll = function()
        local m = out:pop()
        if m then return m end
        local e = th:getError()
        if e then return { kind = "error", why = e } end
        if not th:isRunning() then
          m = out:pop()
          return m or { kind = "error", why = "the listener thread stopped" }
        end
        return nil
      end,
      stop = function() inbox:push("stop") end,
    }
  end)
  if not ok then return nil, h end
  return h
end
-- the thread is used where the main loop pauses with the browser in front
Auth.useListenThread = function()
  return platformOs() == "Android" and love ~= nil and love.thread ~= nil
end

---------------------------------------------------------------- the app's own link (Android)
-- coordfix dlink: "this site can't be reached". With the browser in front
-- Android may freeze the whole process, the listener thread with it, so nobody
-- answers on 127.0.0.1. An APK that has DiscordReturnActivity (it sets
-- RR_DISCORD_RETURN) asks Discord to open discord-<app id>:/authorize/callback
-- instead: that activity leaves the reply in the app's private storage and
-- brings the game back. What the exchange needs (verifier, state) waits beside
-- it, so a sign-in also finishes when Android ended the game meanwhile.
-- A try that never came back makes the next one use 127.0.0.1 as before.
Auth.LINK_EVERY = 0.25
Auth.linkFile = function()
  if platformOs() ~= "Android" then return nil end
  local p = os.getenv("RR_DISCORD_RETURN")
  return p and p ~= "" and p or nil
end
function Auth.linkRedirect() return "discord-" .. DiscordApi.APP_ID .. ":/authorize/callback" end
local function slurp(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read(4096)
  f:close()
  return s
end
local function pendingPath(file) return file .. ".pending" end
local function dropLink(file)
  if file then pcall(os.remove, file) pcall(os.remove, pendingPath(file)) end
end
local function keepPending(file, flow, social)
  local f = io.open(pendingPath(file), "wb")
  if not f then return false end
  f:write(DiscordApi.form({ state = flow.state, verifier = flow.verifier, at = tostring(os.time()), social = social and "1" or "0" }))
  f:close()
  return true
end

local function startLink(flow, scopes, file)
  dropLink(file)
  if not keepPending(file, flow, st.social) then return false end
  st.link, st.linkOpen, st.redirect = file, true, Auth.linkRedirect()
  st.url = DiscordApi.authorizeUrl({ redirectUri = st.redirect, scopes = scopes, state = flow.state, challenge = flow.challenge })
  st.phase = "browser"
  st.opened = Auth.openURL(st.url)
  if st.opened then
    pcall(Auth.notify, "Discord sign-in", "Approve on Discord's page. You come back here by yourself.", "toast")
  else
    pcall(Auth.notify, "Discord sign-in", "Couldn't open the browser. Tap the Discord button > OPEN THE PAGE AGAIN.", "warn")
  end
  pcall(Auth.notify, "Discord sign-in", ("browser %s, waiting for the app link"):format(st.opened and "opened" or "NOT opened"), "info")
  return true
end

-- the reply the link left, or nil. A reply that is not this sign-in's (any app
-- can open the link) is thrown away and changes nothing
local function takeLink(file, state)
  local q = slurp(file)
  if not q then return nil end
  pcall(os.remove, file)
  local p = DiscordApi.parseQuery(q)
  if p.state ~= state or not (p.code or p.error) then return nil end
  return { code = p.code, state = p.state, error = p.error }
end

-- once per start: Android ended the game while the page was up
local function resumeLink()
  if st.linkResumed then return end
  st.linkResumed = true
  local file = Auth.linkFile()
  local text = file and slurp(pendingPath(file))
  if not text then return end
  local p = DiscordApi.parseQuery(text)
  local age = os.time() - (tonumber(p.at) or 0)
  if not (p.state and p.verifier) or age < 0 or age > Auth.GIVE_UP_AFTER or not slurp(file) then dropLink(file) return end
  st.flow = { state = p.state, verifier = p.verifier }
  st.via, st.phase, st.social = "direct", "browser", p.social == "1"
  st.link, st.linkOpen, st.redirect = file, true, Auth.linkRedirect()
  st.startedAt = Auth.clock()
  st.lastTick = st.startedAt
end

local function startDirect(flow, scopes, auto)
  local srv, port
  local file = Auth.linkFile()                                    -- coordfix dlink
  if file and not st.linkOpen and startLink(flow, scopes, file) then return true end
  st.linkOpen = nil
  if Auth.useListenThread() then -- adl2
    local h, why = Auth.listenThread(Auth.PORTS, Auth.CALLBACK_PATH, flow.state)
    if h then st.listener, port = h, h.port
    else pcall(Auth.notify, "Discord sign-in", "listener thread unavailable (" .. tostring(why) .. "); listening on the frame", "warn") end
  end
  if not port then srv, port = openListener() end
  if not srv and not port then
    -- adl1: chosen automatically (a phone) and no port: try the hub instead
    if auto and HubApi.defaultAddress(nil) then
      pcall(Auth.notify, "Discord sign-in", "no local port free: signing in through the Link Hub", "info")
      st.via = "hub"
      return startHub(flow, scopes)
    end
    fail("Couldn't open a local port for the Discord sign-in.") return false
  end
  st.server, st.port, st.redirect = srv, port, ("http://127.0.0.1:%d%s"):format(port, Auth.CALLBACK_PATH) -- adl2: + port
  st.url = DiscordApi.authorizeUrl({ redirectUri = st.redirect, scopes = scopes, state = flow.state,
                                     challenge = flow.challenge })
  st.phase = "browser"
  st.opened = Auth.openURL(st.url)
  -- adl1: the browser may not open (no browser app, a blocked intent): say
  -- so, the chip's menu has OPEN THE PAGE AGAIN
  if not st.opened then
    pcall(Auth.notify, "Discord sign-in", "Couldn't open the browser. Tap the Discord button > OPEN THE PAGE AGAIN.", "warn")
  elseif platformOs() == "Android" then
    pcall(Auth.notify, "Discord sign-in",
      "Approve in the browser, then switch back to the game: it finishes by itself.", "toast")
  end
  pcall(Auth.notify, "Discord sign-in", ("browser %s, listening on port %d (%s, %s)")
    :format(st.opened and "opened" or "NOT opened", port, tostring(platformOs()),
            st.listener and "thread" or "frame"), "info") -- adl2
  return true
end

-- adl2: the browser's pages and the request parsing moved to LoopbackListen.lua

-- the code -> tokens -> profile, off the frame
local function exchangeDirect(code)
  local flow, redirect = st.flow, st.redirect
  local social = st.social
  st.task = Auth.spawn(function()
    local Json = require("src.link.Json")
    local status, body = Auth.request("POST", DiscordApi.TOKEN_URL, {
      headers = { ["Content-Type"] = "application/x-www-form-urlencoded", Accept = "application/json" },
      body = DiscordApi.form({ grant_type = "authorization_code", code = code, redirect_uri = redirect,
                               code_verifier = flow.verifier, client_id = DiscordApi.APP_ID }),
    })
    local okJ, t = pcall(Json.decode, body or "")
    if status ~= 200 or not (okJ and type(t) == "table" and t.access_token) then
      error(("Discord did not finish the sign-in (%s). Is Public Client on for the app?")
        :format(tostring(okJ and type(t) == "table" and (t.error_description or t.error) or status)), 0)
    end
    local s2, b2 = Auth.request("GET", DiscordApi.ME_URL, {
      headers = { Authorization = "Bearer " .. t.access_token, Accept = "application/json" } })
    local okU, u = pcall(Json.decode, b2 or "")
    if s2 ~= 200 or not (okU and type(u) == "table" and DiscordApi.validId(u.id)) then
      error("Couldn't read your Discord profile.", 0)
    end
    local png
    local s3, b3 = Auth.request("GET", DiscordApi.avatarUrl(u.id, u.avatar, 64), { binary = true }) -- adl1: binary (Android bridge)
    if s3 == 200 and type(b3) == "string" and b3:sub(1, 8) == "\137PNG\r\n\26\n" then png = b3 end
    return { tokens = t, user = u, png = png, social = social }
  end)
  st.taskKind = "exchange"
end

-- adl2: the browser's reply (from the frame's listener, the listener thread,
-- or a pasted address), checked here on the main thread, then the exchange
local function acceptReply(params)
  local ok, why = Loopback.check(params, st.flow and st.flow.state)
  closeServer()
  if not ok then fail(why) return false end
  st.phase = "asking"
  pcall(Auth.notify, "Discord sign-in", "Discord approved; finishing the sign-in", "info")
  exchangeDirect(params.code)
  return true
end

local function pollListener()
  if st.link then -- coordfix dlink
    local now = Auth.clock()
    if now < (st.linkAt or 0) then return end
    st.linkAt = now + Auth.LINK_EVERY
    local m = takeLink(st.link, st.flow.state)
    if m then
      st.linkOpen = nil
      dropLink(st.link)
      acceptReply(m)
    end
    return
  end
  -- adl2: the thread answered the browser already; take what it heard
  local lt = st.listener
  if lt then
    local m = lt.poll()
    if not m then return end
    if m.kind == "reply" then acceptReply(m) return end
    if m.kind == "port" then return end
    -- the thread stopped (no sockets in a thread, an error, its own give-up):
    -- listen on the frame instead (same port, so the redirect still matches)
    st.listener = nil
    pcall(Auth.notify, "Discord sign-in", "listener thread: " .. tostring(m.why or m.kind), "warn")
    if m.kind ~= "timeout" and st.port then st.server = Auth.listen(st.port) end
    if not st.server then
      pcall(Auth.notify, "Discord sign-in",
        "If the browser can't reach 127.0.0.1, copy its address, then Discord button > PASTE BROWSER ADDRESS.", "toast")
    end
    return
  end
  local srv = st.server
  if not srv then return end
  local c = srv:accept()
  if not c then return end
  local reply = Loopback.handle(c, { path = Auth.CALLBACK_PATH, state = st.flow.state })
  if reply then acceptReply(reply) end
end

-- adl2: PASTE BROWSER ADDRESS (the chip's menu while signing in): when the
-- browser's return never reached the game, its address bar still holds
-- ?code=...&state=... (even on "site can't be reached"). PKCE binds the code
-- to this sign-in's verifier, and the state is checked when it is there.
-- -> true | false, why
function Auth.pasteRedirect(text)
  if not (st.flow and st.via == "direct" and (st.phase == "browser")) then
    return false, "Start SIGN IN WITH DISCORD first."
  end
  local p = Loopback.parsePasted(text)
  if not p then return false, "That isn't the address Discord sent the browser to (it has ?code=...)." end
  if p.state == nil and not p.error then p.state = st.flow.state end -- a bare code: PKCE still protects it
  return acceptReply(p)
end

local function finishDirect(res)
  local t, u = res.tokens, res.user
  local old = TokenStore.load()
  local rec = {
    via = "direct", hub = old and old.hub, session = old and old.session,
    user = { id = u.id, username = u.username, globalName = u.global_name, avatar = u.avatar },
    access = { token = t.access_token, expiresAt = os.time() + (tonumber(t.expires_in) or 604800) },
    refresh = t.refresh_token, scopes = DiscordApi.cleanScopes(t.scope), linkedAt = os.time(),
  }
  if not TokenStore.save(rec) then fail("Couldn't save the sign-in.") return end
  if res.png and TokenStore.saveAvatar(res.png) then st.avatarVersion = (st.avatarVersion or 0) + 1 end
  st.accessVersion = (st.accessVersion or 0) + 1
  st.phase, st.flow, st.url, st.why = "out", nil, nil, nil
  emitSignedIn(rec)
end

---------------------------------------------------------------- hub

startHub = function(flow, scopes) -- adl1: was a local function (forward-declared above)
  local hub = HubApi.defaultAddress(nil)
  if not hub then fail("No Link Hub is set up for Discord sign-in.") return false end
  st.hub = hub
  st.phase = "asking"
  st.job = HubApi.call(hub, { type = "discord_begin", state = flow.state, challenge = flow.challenge,
                              method = "S256", scopes = scopes, player = playerKey() })
  st.jobKind = "begin"
  return true
end

local function finishHub(reply)
  local u = type(reply.user) == "table" and reply.user or {}
  local old = TokenStore.load()
  local rec = {
    via = old and old.via or "hub", hub = st.hub, session = reply.session,
    user = { id = u.id, username = u.username, globalName = u.global_name or u.globalName, avatar = u.avatar },
    scopes = reply.scopes, linkedAt = os.time(),
    -- a direct sign-in's own tokens stay (same account only)
    access = old and old.user and old.user.id == u.id and old.access or nil,
    refresh = old and old.user and old.user.id == u.id and old.refresh or nil,
  }
  if type(reply.access) == "table" and reply.access.token then
    rec.access = { token = reply.access.token, expiresAt = os.time() + (tonumber(reply.access.expiresIn) or 0) }
  end
  if not TokenStore.save(rec) then fail("Couldn't save the sign-in.") return end
  st.phase, st.job, st.flow, st.url, st.shortUrl, st.why = "out", nil, nil, nil, nil, nil
  if not (old and old.user and old.user.id == u.id) then Auth.fetchAvatar() end
  emitSignedIn(rec)
end

---------------------------------------------------------------- start / tick

function Auth.signIn(opts)
  opts = opts or {}
  if st.phase == "asking" or st.phase == "browser" then return true end
  local via = opts.via or Auth.defaultVia()
  local flow = Pkce.new()
  local social = Auth.wantSocialScopes()
  local scopes = social and DiscordApi.SCOPES_SOCIAL or DiscordApi.SCOPES_BASIC
  st.flow, st.via, st.social, st.why, st.url, st.shortUrl = flow, via, social, nil, nil, nil
  st.startedAt = Auth.clock()
  st.diag = nil -- adl1
  st.lastTick, st.resumedAt, st.pasteHinted, st.port = st.startedAt, nil, nil, nil -- adl2
  st.pairCode, st.pairUrl = nil, nil -- xbi1
  st.linkResumed = true -- coordfix dlink: a new sign-in replaces one left from the last start
  if via == "direct" then return startDirect(flow, scopes, opts.via == nil) end -- adl1: auto -> may fall back
  return startHub(flow, scopes)
end

function Auth.cancel()
  if st.link then local f = st.link; pcall(os.remove, f) pcall(os.remove, f .. ".pending") end -- coordfix dlink
  closeServer()
  if st.task and st.task.cancel then pcall(st.task.cancel, st.task) end
  st.phase, st.job, st.task, st.flow, st.url, st.shortUrl, st.why = "out", nil, nil, nil, nil, nil, nil
end

local function pollTask(task, kind, onDone)
  local r = task:poll()
  if not r then return false end
  if r.kind == "done" then onDone(r.first) else
    if kind == "exchange" then fail(r.error) end
  end
  return true
end

function Auth.update(dt)
  -- background work (avatar, refresh, revoke, hub sign-out)
  if st.side then
    local side, kind = st.side, st.sideKind
    if side.poll then
      local done = pollTask(side, kind, function(res)
        if kind == "refresh" and type(res) == "table" and res.access_token then
          local rec = TokenStore.load()
          if rec then
            rec.access = { token = res.access_token, expiresAt = os.time() + (tonumber(res.expires_in) or 604800) }
            rec.refresh = res.refresh_token or rec.refresh
            TokenStore.save(rec)
            st.accessVersion = (st.accessVersion or 0) + 1
          end
        end
      end)
      if done then st.side, st.sideKind = nil, nil end
    else
      side:update()
      if side.state ~= "running" then
        st.side, st.sideKind = nil, nil
        if kind == "avatar" and side.state == "done" and type(side.result) == "table" then
          local Crypto = require("src.online.discord.Crypto")
          local png = side.result.png and Crypto.unb64(side.result.png)
          if png and TokenStore.saveAvatar(png) then st.avatarVersion = (st.avatarVersion or 0) + 1 end
        elseif kind == "refresh" and side.state == "done" and type(side.result) == "table" then
          local a = side.result.access
          local rec = TokenStore.load()
          if rec and type(a) == "table" and a.token then
            rec.access = { token = a.token, expiresAt = os.time() + (tonumber(a.expiresIn) or 0) }
            TokenStore.save(rec)
            st.accessVersion = (st.accessVersion or 0) + 1
          end
        end
      end
    end
  end
  if not st.flow then resumeLink() end -- coordfix dlink
  -- direct: the listener, then the exchange
  if st.via == "direct" and st.flow then
    if st.phase == "browser" then
      if Auth.clock() - (st.startedAt or 0) > Auth.GIVE_UP_AFTER then fail("The sign-in timed out. Try again.") return end
      -- adl2: back from the browser (a gap in the frames = the app was paused)
      local t = Auth.clock()
      if st.lastTick and t - st.lastTick > Auth.RESUME_GAP then st.resumedAt = t end
      st.lastTick = t
      pollListener()
      if st.phase == "browser" and st.resumedAt and not st.pasteHinted and t - st.resumedAt > Auth.RESUME_HINT_AFTER then
        st.pasteHinted = true
        pcall(Auth.notify, "Discord sign-in", st.link -- coordfix dlink
          and "Still waiting for Discord. If its page showed an error, choose CANCEL SIGN-IN and sign in again: that try uses the other way back."
          or "Still waiting for Discord. If the browser said it couldn't reach 127.0.0.1, "
          .. "copy its address, then Discord button > PASTE BROWSER ADDRESS.", "toast")
      end
    end
    if st.task then
      local task = st.task
      if pollTask(task, "exchange", finishDirect) then
        if st.task == task then st.task = nil end
      end
    end
    return
  end
  -- hub
  local job = st.job
  if not job then
    if st.phase == "browser" and st.flow then
      if Auth.clock() - (st.startedAt or 0) > Auth.GIVE_UP_AFTER then
        fail("The sign-in timed out. Try again.")
      elseif Auth.clock() >= (st.nextPollAt or 0) then
        st.job = HubApi.call(st.hub, { type = "discord_poll", state = st.flow.state, verifier = st.flow.verifier })
        st.jobKind = "poll"
      end
    end
    return
  end
  job:update()
  if job.state == "running" then return end
  st.job = nil
  -- adl1: the ping sent after a begin that failed without a Discord answer
  if st.jobKind == "diag" then
    local pong = job.state == "done" and type(job.result) == "table" and job.result.type == "hub_pong" and job.result or nil
    fail(Auth.explainHub(st.diag, pong, true))
    return
  end
  if job.state ~= "done" then
    if st.jobKind == "poll" then
      st.misses = (st.misses or 0) + 1
      if st.misses > 15 then fail(Auth.explainHub(job.reason)) end -- adl1: explained
      st.nextPollAt = Auth.clock() + Auth.POLL_EVERY * 2
      return
    end
    -- adl1: "the hub did not answer" / can't reach it: ask the hub who it is
    -- (hub_ping, answered by every hub version) to tell "not reachable" from
    -- "too old / Discord off" from "slow"; a Discord answer is explained at once
    local why = tostring(job.reason or "")
    local low = why:lower()
    if st.jobKind == "begin" and st.hub and (low:find("did not answer", 1, true) or low:find("can't reach", 1, true)
        or low:find("answered something else", 1, true)) then
      st.diag = why
      st.job = HubApi.call(st.hub, { type = "hub_ping" }, { timeout = 5 })
      st.jobKind = "diag"
      return
    end
    fail(Auth.explainHub(why))
    return
  end
  local reply = job.result
  if st.jobKind == "begin" then
    if reply.type ~= "discord_begin_ok" or type(reply.url) ~= "string" then fail("The hub did not start the sign-in.") return end
    -- only Discord's own consent page is ever opened
    if reply.url:sub(1, #DiscordApi.AUTHORIZE_URL) ~= DiscordApi.AUTHORIZE_URL then
      fail("The hub sent an unexpected sign-in page.") return
    end
    st.url, st.shortUrl = reply.url, type(reply.short) == "string" and reply.short or nil
    -- xbi1: the device code (Xbox): "open <hub>/link on your phone, type KQ7M-X2PD"
    st.pairCode = type(reply.pairCode) == "string" and reply.pairCode:match("^[%u%d]+%-[%u%d]+$") and reply.pairCode or nil
    st.pairUrl = type(reply.pairUrl) == "string" and reply.pairUrl:match("^https?://[%w%.%-:%[%]]+/link$") and reply.pairUrl or nil
    st.phase = "browser"
    st.misses = 0
    st.nextPollAt = Auth.clock() + Auth.POLL_EVERY
    -- xbi1: on the Xbox the code is the way in (a phone or PC approves); the
    -- console's own browser stays one press away (OPEN THE PAGE AGAIN)
    if st.pairCode and Auth.platform() == "UWP" then st.opened = false
    else st.opened = Auth.openURL(reply.url) end
  elseif st.jobKind == "poll" then
    st.misses = 0
    if reply.type == "discord_pending" then
      st.nextPollAt = Auth.clock() + Auth.POLL_EVERY
    elseif reply.type == "discord_signed_in" and type(reply.session) == "string" then
      finishHub(reply)
    else
      fail(reply.text or "Sign-in was not completed.")
    end
  end
end

---------------------------------------------------------------- after

local function hubSide(kind, msg)
  local rec = TokenStore.load()
  if not (rec and rec.session) then return false end
  st.side = HubApi.call(rec.hub or Auth.hubAddress(), msg)
  st.sideKind = kind
  return true
end

function Auth.fetchAvatar()
  local rec = TokenStore.load()
  if not rec then return false end
  if rec.session then return hubSide("avatar", { type = "discord_avatar", session = rec.session }) end
  local u = rec.user
  st.side = Auth.spawn(function()
    local s, b = Auth.request("GET", DiscordApi.avatarUrl(u.id, u.avatar, 64), { binary = true }) -- adl1: binary (Android bridge)
    if s == 200 and type(b) == "string" and TokenStore.saveAvatar(b) then
      st.avatarVersion = (st.avatarVersion or 0) + 1
    end
    return true
  end)
  st.sideKind = "avatar"
  return st.side ~= nil
end

function Auth.refreshAccess()
  local rec = TokenStore.load()
  if not rec then return false end
  if rec.refresh then
    local refresh = rec.refresh
    st.side = Auth.spawn(function()
      local Json = require("src.link.Json")
      local s, b = Auth.request("POST", DiscordApi.TOKEN_URL, {
        headers = { ["Content-Type"] = "application/x-www-form-urlencoded", Accept = "application/json" },
        body = DiscordApi.form({ grant_type = "refresh_token", refresh_token = refresh, client_id = DiscordApi.APP_ID }) })
      local ok, t = pcall(Json.decode, b or "")
      if s == 200 and ok and type(t) == "table" then return t end
      return nil
    end)
    st.sideKind = "refresh"
    return st.side ~= nil
  end
  if rec.session then return hubSide("refresh", { type = "discord_refresh", session = rec.session }) end
  return false
end

function Auth.avatarVersion() return st.avatarVersion or 0 end
function Auth.accessVersion() return st.accessVersion or 0 end

local function revokeDirect(rec)
  local token = rec.refresh or (rec.access and rec.access.token)
  if not token then return end
  st.side = Auth.spawn(function()
    Auth.request("POST", DiscordApi.REVOKE_URL, {
      headers = { ["Content-Type"] = "application/x-www-form-urlencoded" },
      body = DiscordApi.form({ token = token, client_id = DiscordApi.APP_ID }) })
    return true
  end)
  st.sideKind = "revoke"
end

-- sign out here; a hub this was linked through is told (best effort)
function Auth.signOut()
  local rec = TokenStore.load()
  TokenStore.clear()
  Auth.cancel()
  if rec and rec.session then
    st.side = HubApi.call(rec.hub or Auth.hubAddress(), { type = "discord_signout", session = rec.session })
    st.sideKind = "signout"
  end
  return true
end

-- unlink: Discord revokes the game's access; a linking hub forgets the account
function Auth.unlink()
  local rec = TokenStore.load()
  if not rec then return false end
  TokenStore.clear()
  Auth.cancel()
  if rec.session then
    st.side = HubApi.call(rec.hub or Auth.hubAddress(), { type = "discord_unlink", session = rec.session })
    st.sideKind = "unlink"
    if rec.refresh then
      -- both: the hub call first; the revoke rides on the next sign-out path
      local sideHub = st.side
      revokeDirect(rec)
      st.side2 = st.side
      st.side = sideHub
    end
  else
    revokeDirect(rec)
  end
  return true
end

function Auth.busy()
  if st.side2 then
    local r = st.side2.poll and st.side2:poll()
    if r then st.side2 = nil end
  end
  return st.job ~= nil or st.task ~= nil or st.side ~= nil or st.phase == "browser" or st.phase == "asking"
end

-- tests
function Auth._reset()
  closeServer()
  for k in pairs(st) do st[k] = nil end
  st.phase = "out"
end

return Auth
