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
--             hub's world identity, and is the way in on phones / consoles
--             where a loopback listener can't hear the browser.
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

local Auth = {}

Auth.POLL_EVERY = 2.0
Auth.GIVE_UP_AFTER = 600
Auth.PORTS = { 53134, 53135, 53136 }   -- register http://127.0.0.1:<port>/discord/callback for each
Auth.CALLBACK_PATH = "/discord/callback"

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
-- "hub" elsewhere (phones: the app is paused while the browser is up)
function Auth.defaultVia()
  local env = os.getenv("POKEPORT_DISCORD_AUTH")
  if env == "hub" or env == "direct" then return env end
  local o = platformOs()
  if o == "Windows" or o == "OS X" or o == "Linux" then
    local okH, Http = pcall(require, "src.cloud.Http")
    if not okH or (Http.available and not Http.available()) then return "hub" end
    return "direct"
  end
  return "hub"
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
           shortUrl = st.shortUrl, hub = st.hub, via = st.via, linkedHub = rec and rec.session and rec.hub or nil }
end

local function closeServer()
  if st.server then pcall(st.server.close, st.server) end
  st.server = nil
end

local function fail(why)
  closeServer()
  st.phase, st.why, st.job, st.task, st.flow = "failed", tostring(why or "sign-in failed"), nil, nil, nil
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

local function startDirect(flow, scopes)
  local srv, port = openListener()
  if not srv then fail("Couldn't open a local port for the Discord sign-in.") return false end
  st.server, st.redirect = srv, ("http://127.0.0.1:%d%s"):format(port, Auth.CALLBACK_PATH)
  st.url = DiscordApi.authorizeUrl({ redirectUri = st.redirect, scopes = scopes, state = flow.state,
                                     challenge = flow.challenge })
  st.phase = "browser"
  st.opened = Auth.openURL(st.url)
  return true
end

local RESULT_PAGE = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nConnection: close\r\n\r\n"
  .. "<!doctype html><html><head><meta charset=\"utf-8\"><title>Gen2Recomped</title><style>body{font-family:system-ui,"
  .. "sans-serif;background:#16181f;color:#eceef4;display:grid;place-items:center;height:100vh;margin:0}h1{color:#5865f2}"
  .. "</style></head><body><div style=\"text-align:center\"><h1>%s</h1><p>%s</p></div></body></html>"

local function htmlEscape(s)
  return (tostring(s):gsub("[&<>\"]", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;" }))
end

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
    local s3, b3 = Auth.request("GET", DiscordApi.avatarUrl(u.id, u.avatar, 64), {})
    if s3 == 200 and type(b3) == "string" and b3:sub(1, 8) == "\137PNG\r\n\26\n" then png = b3 end
    return { tokens = t, user = u, png = png, social = social }
  end)
  st.taskKind = "exchange"
end

local function pollListener()
  local srv = st.server
  if not srv then return end
  local c = srv:accept()
  if not c then return end
  pcall(c.settimeout, c, 2)
  local line = c:receive("*l") or ""
  local path, q = line:match("^GET%s+([^%s?]*)%??([^%s]*)")
  local params = DiscordApi.parseQuery(q or "")
  if path ~= Auth.CALLBACK_PATH or not (params.code or params.error) then
    pcall(c.send, c, RESULT_PAGE:format("Gen2Recomped", "Waiting for Discord..."))
    pcall(c.close, c)
    return
  end
  local ok, why = true, nil
  if params.state ~= st.flow.state then ok, why = false, "The sign-in reply did not match. Try again."
  elseif params.error then ok, why = false, params.error == "access_denied" and "You cancelled the sign-in." or "Discord did not sign you in."
  elseif type(params.code) ~= "string" or #params.code > 128 then ok, why = false, "Discord sent no code." end
  pcall(c.send, c, RESULT_PAGE:format(ok and "Almost done" or "Sign-in stopped",
    htmlEscape(ok and "Go back to the game: it finishes by itself. You can close this tab." or why)))
  pcall(c.close, c)
  closeServer()
  if not ok then fail(why) return end
  st.phase = "asking"
  exchangeDirect(params.code)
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

local function startHub(flow, scopes)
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
  if via == "direct" then return startDirect(flow, scopes) end
  return startHub(flow, scopes)
end

function Auth.cancel()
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
  -- direct: the listener, then the exchange
  if st.via == "direct" and st.flow then
    if st.phase == "browser" then
      if Auth.clock() - (st.startedAt or 0) > Auth.GIVE_UP_AFTER then fail("The sign-in timed out. Try again.") return end
      pollListener()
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
  if job.state ~= "done" then
    if st.jobKind == "poll" then
      st.misses = (st.misses or 0) + 1
      if st.misses > 15 then fail(job.reason) end
      st.nextPollAt = Auth.clock() + Auth.POLL_EVERY * 2
      return
    end
    fail(job.reason)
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
    st.phase = "browser"
    st.misses = 0
    st.nextPollAt = Auth.clock() + Auth.POLL_EVERY
    st.opened = Auth.openURL(reply.url)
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
    local s, b = Auth.request("GET", DiscordApi.avatarUrl(u.id, u.avatar, 64), {})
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
