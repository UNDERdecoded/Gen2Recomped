-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE LINK HUB'S DISCORD SERVICE (optional; config `discord`,
-- docs/discord-setup.md). Games sign in with Discord ON THEIR OWN (public
-- client + PKCE, src/online/discord/Auth.lua) and private lobbies never need
-- a hub. A hub that turns this on adds:
--
--   * LINKING through the hub (confidential client: the hub holds the
--     CLIENT SECRET, from the environment variable
--     POKEPORT_DISCORD_CLIENT_SECRET only): the Discord account is tied to
--     the hub's player identity (a per-hub hash, src/online/world/Identity);
--     the game gets a hub session token. PKCE still binds the code to the
--     game that started it (Pkce.lua). Avatars are fetched for it here.
--   * INVITE PAGES  https://<hub>/i/<kind>/<code>: the code, COPY, and
--     "open the app" (recomped://join/...). Any code -- a private lobby's
--     too; the page only shows what is in its own address.
--   * THE BOT (optional): /invite and /join slash commands over Discord's
--     HTTP interactions (Ed25519-signed; DiscordBot.lua).
--
-- TCP line messages (the hub's pokeserver port), all answered once:
--   discord_info                     -> discord_info { signIn, web, bot }
--   discord_begin {state, challenge, scopes, player} -> discord_begin_ok { url, short }
--   discord_poll {state, verifier}   -> discord_pending | discord_signed_in { session, user, scopes, access? }
--   discord_avatar {session}         -> discord_avatar { png = base64 }
--   discord_refresh {session}        -> discord_access { access = { token, expiresIn } }
--   discord_signout / discord_unlink {session} -> discord_ok
--   anything else / turned off       -> discord_error { reason, text }
-- HTTP (HttpServer): /auth/discord/callback, /auth/discord/go/<state>,
--   /i/<kind>/<code>, /discord/interactions, /healthz
--
-- Never logged: codes, tokens, verifiers, secrets (TokenStore.redact-style).

local Crypto = require("src.online.discord.Crypto")
local DiscordApi = require("src.online.discord.DiscordApi")
local InviteLink = require("src.online.discord.InviteLink")
local Pkce = require("src.online.discord.Pkce")
local Json = require("src.link.Json")

local DH = {}
DH.__index = DH

DH.PENDING_TTL = 600
DH.MAX_PENDING = 2000
DH.PENDING_PER_IP = 10
DH.AVATAR_MAX = 262144

local function getenv(k)
  local v = DH.env and DH.env[k]
  if v == nil then v = os.getenv(k) end
  if v == "" then return nil end
  return v
end

function DH.new(o)
  local cfg = o.cfg or {}
  local self = setmetatable({
    cfg = cfg, log = o.log, dataDir = o.dataDir, now = o.now or os.time, hub = o.hub,
    memory = o.memory, pending = {}, pendingCount = 0, waiting = {}, jobs = {},
    secret = getenv("POKEPORT_DISCORD_CLIENT_SECRET"),
    botToken = getenv("POKEPORT_DISCORD_BOT_TOKEN"),
    stats = { begun = 0, linked = 0, pages = 0, commands = 0, refused = 0 },
  }, DH)
  self.publicUrl = (cfg.publicUrl or ""):gsub("/+$", "")
  self.appId = cfg.applicationId or DiscordApi.APP_ID
  self.store = { users = {}, sessions = {} }
  if not self.memory and self.dataDir then
    local Files = require("src.online.hub.Files")
    Files.mkdirs(self.dataDir .. "/discord/tmp")
    Files.mkdirs(self.dataDir .. "/discord/avatars")
    local s = Files.readJson(self:storePath())
    if type(s) == "table" and type(s.users) == "table" and type(s.sessions) == "table" then self.store = s end
  end
  return self
end

function DH:storePath() return self.dataDir .. "/discord/links.json" end
function DH:tmpDir() return self.dataDir and (self.dataDir .. "/discord/tmp") or "." end

function DH:save()
  if self.memory or not self.dataDir then return end
  require("src.online.hub.Files").writeJson(self:storePath(), self.store)
end

function DH:signInReady() return self.secret ~= nil and self.publicUrl ~= "" end
function DH:botReady() return self.cfg.bot == true and tostring(self.cfg.publicKey or ""):match("^%x+$") ~= nil end
function DH:redirectUri() return self.publicUrl .. "/auth/discord/callback" end

function DH:info()
  return { type = "discord_info", signIn = self:signInReady(), web = self.publicUrl ~= "" and self.publicUrl or nil,
           bot = self:botReady() }
end

local function err(reason, text) return { type = "discord_error", reason = reason, text = text } end

---------------------------------------------------------------- sessions

local function hashToken(t) return Crypto.sha256hex("discord-session:" .. tostring(t)) end

function DH:userFor(session)
  if type(session) ~= "string" or #session < 20 or #session > 128 then return nil end
  local s = self.store.sessions[hashToken(session)]
  if not s then return nil end
  local days = tonumber(self.cfg.sessionDays) or 180
  if self.now() - (s.lastUsed or s.created or 0) > days * 86400 then
    self.store.sessions[hashToken(session)] = nil
    return nil
  end
  local u = self.store.users[s.user]
  if not u then return nil end
  s.lastUsed = self.now()
  return u, s
end

function DH:newSession(userId)
  local token = Crypto.token(32)
  self.store.sessions[hashToken(token)] = { user = userId, created = self.now(), lastUsed = self.now() }
  return token
end

function DH:forget(userId)
  for h, s in pairs(self.store.sessions) do if s.user == userId then self.store.sessions[h] = nil end end
  self.store.users[userId] = nil
end

---------------------------------------------------------------- outgoing calls

-- queue an HTTPS call; then(res) runs when it answers (res = nil on failure)
function DH:call(req, andThen)
  req.dir = self:tmpDir()
  local HttpsOut = require("src.online.hub.HttpsOut")
  self.jobs[#self.jobs + 1] = { job = HttpsOut.start(req), andThen = andThen }
end

local function decode(res)
  if not res or not res.body then return nil end
  local ok, t = pcall(Json.decode, res.body)
  return ok and type(t) == "table" and t or nil
end

function DH:tokenRequest(form, andThen)
  form.client_id = self.appId
  form.client_secret = self.secret
  self:call({ method = "POST", url = DiscordApi.TOKEN_URL, body = DiscordApi.form(form),
              headers = { ["Content-Type"] = "application/x-www-form-urlencoded", Accept = "application/json" } },
            andThen)
end

---------------------------------------------------------------- sign-in

function DH:begin(conn, msg)
  if not self:signInReady() then return err("off", "This Link Hub has no Discord sign-in.") end
  if not (Pkce.validState(msg.state) and Pkce.validChallenge(msg.challenge)) then return err("bad", "Bad sign-in request.") end
  if self.pending[msg.state] then return err("bad", "That sign-in already started.") end
  if self.pendingCount >= DH.MAX_PENDING then return err("busy", "Too many sign-ins right now. Try again soon.") end
  local ip = conn and conn.ip or "?"
  local n = 0
  for _, p in pairs(self.pending) do if p.ip == ip then n = n + 1 end end
  if n >= DH.PENDING_PER_IP then return err("busy", "Too many sign-ins from your address.") end
  local scopes = DiscordApi.cleanScopes(msg.scopes)
  local url = DiscordApi.authorizeUrl({ appId = self.appId, redirectUri = self:redirectUri(), scopes = scopes,
                                        state = msg.state, challenge = msg.challenge })
  self.pending[msg.state] = { challenge = msg.challenge, scopes = scopes, ip = ip, created = self.now(), url = url,
                              player = type(msg.player) == "string" and msg.player:match("^%x+$") and msg.player:sub(1, 64) or nil }
  self.pendingCount = self.pendingCount + 1
  self.stats.begun = self.stats.begun + 1
  return { type = "discord_begin_ok", url = url, short = self.publicUrl .. "/auth/discord/go/" .. msg.state,
           expiresIn = DH.PENDING_TTL }
end

function DH:dropPending(state)
  if self.pending[state] then
    self.pending[state] = nil
    self.pendingCount = self.pendingCount - 1
  end
end

-- the browser came back from Discord
function DH:callback(q)
  local p = Pkce.validState(q.state) and self.pending[q.state] or nil
  if not p then return 400, "This sign-in link has expired. Start again from the game." end
  if p.code or p.denied then return 200, "Already done: go back to the game." end
  if q.error then
    p.denied = q.error == "access_denied" and "You cancelled the sign-in." or "Discord did not sign you in."
    return 200, "Sign-in cancelled. You can close this page."
  end
  if type(q.code) ~= "string" or #q.code < 10 or #q.code > 128 or q.code:find("[^%w%-_%.]") then
    return 400, "Discord sent no code."
  end
  p.code = q.code
  return 200, "Signed in with Discord. Go back to the game: it finishes by itself. You can close this page."
end

function DH:poll(msg)
  local p = Pkce.validState(msg.state) and self.pending[msg.state] or nil
  if not p then return err("expired", "This sign-in expired. Start again.") end
  if p.denied then
    self:dropPending(msg.state)
    return err("denied", p.denied)
  end
  if p.result then
    self:dropPending(msg.state)
    return p.result
  end
  if p.failed then
    self:dropPending(msg.state)
    return err("failed", p.failed)
  end
  if not p.code then return { type = "discord_pending" } end
  if not Pkce.verify(msg.verifier, p.challenge) then
    -- the verifier is what proves this is the game that started it
    self.stats.refused = self.stats.refused + 1
    self:dropPending(msg.state)
    return err("refused", "Sign-in refused.")
  end
  if not p.exchanging then
    p.exchanging = true
    self:exchange(msg.state, p, msg.verifier)
  end
  return { type = "discord_pending" }
end

function DH:exchange(state, p, verifier)
  self:tokenRequest({ grant_type = "authorization_code", code = p.code, redirect_uri = self:redirectUri(),
                      code_verifier = verifier }, function(res)
    local t = decode(res)
    if not (res and res.status == 200 and t and type(t.access_token) == "string") then
      p.failed = "Discord did not accept the sign-in (" .. tostring(res and res.status or "no answer") .. ")."
      return
    end
    self:call({ method = "GET", url = DiscordApi.ME_URL,
                headers = { Authorization = "Bearer " .. t.access_token, Accept = "application/json" } }, function(r2)
      local u = decode(r2)
      if not (r2 and r2.status == 200 and u and DiscordApi.validId(u.id)) then
        p.failed = "Couldn't read your Discord profile."
        return
      end
      local social = false
      for _, s in ipairs(p.scopes) do if s == "sdk.social_layer_presence" then social = true end end
      local rec = self.store.users[u.id] or { id = u.id, linkedAt = self.now() }
      rec.username, rec.global_name, rec.avatar = u.username, u.global_name, u.avatar
      rec.player = p.player or rec.player
      rec.lastSeen = self.now()
      -- only what the game needs: the hub keeps a refresh token only for
      -- the Social SDK's access (identify-only sign-ins keep none)
      rec.refresh = social and t.refresh_token or nil
      self.store.users[u.id] = rec
      local session = self:newSession(u.id)
      self:save()
      self.stats.linked = self.stats.linked + 1
      if self.log then self.log:info("discord: an account was linked") end
      p.result = { type = "discord_signed_in", session = session, scopes = p.scopes,
                   user = { id = u.id, username = u.username, global_name = u.global_name, avatar = u.avatar },
                   access = social and { token = t.access_token, expiresIn = tonumber(t.expires_in) or 604800 } or nil }
      if not social then
        -- identify-only: nothing more is needed from this token
        self:call({ method = "POST", url = DiscordApi.REVOKE_URL,
                    headers = { ["Content-Type"] = "application/x-www-form-urlencoded" },
                    body = DiscordApi.form({ token = t.access_token, client_id = self.appId,
                                             client_secret = self.secret }) }, function() end)
      end
    end)
  end)
end

---------------------------------------------------------------- the rest

function DH:avatar(conn, msg)
  local u = self:userFor(msg.session)
  if not u then return err("session", "Sign in again.") end
  local key = (u.id .. "_" .. tostring(u.avatar or "default")):gsub("[^%w_]", "")
  local path = self.dataDir and (self.dataDir .. "/discord/avatars/" .. key .. ".png")
  if path then
    local f = io.open(path, "rb")
    if f then
      local png = f:read("*a")
      f:close()
      return { type = "discord_avatar", png = Crypto.b64(png) }
    end
  end
  self:call({ method = "GET", url = DiscordApi.avatarUrl(u.id, u.avatar, 64) }, function(res)
    if not (res and res.status == 200 and #res.body > 8 and #res.body <= DH.AVATAR_MAX
            and res.body:sub(1, 8) == "\137PNG\r\n\26\n") then
      conn:send(err("avatar", "No picture."))
      return
    end
    if path then
      local f = io.open(path, "wb")
      if f then f:write(res.body) f:close() end
    end
    conn:send({ type = "discord_avatar", png = Crypto.b64(res.body) })
  end)
  return nil -- answered later
end

function DH:refresh(conn, msg)
  local u = self:userFor(msg.session)
  if not u then return err("session", "Sign in again.") end
  if not (u.refresh and self.secret) then return err("norefresh", "Sign in again to refresh Discord.") end
  self:tokenRequest({ grant_type = "refresh_token", refresh_token = u.refresh }, function(res)
    local t = decode(res)
    if not (res and res.status == 200 and t and t.access_token) then
      conn:send(err("refresh", "Discord did not refresh the sign-in."))
      return
    end
    u.refresh = t.refresh_token or u.refresh
    self:save()
    conn:send({ type = "discord_access", access = { token = t.access_token, expiresIn = tonumber(t.expires_in) or 604800 } })
  end)
  return nil
end

function DH:signout(msg)
  if type(msg.session) == "string" then self.store.sessions[hashToken(msg.session)] = nil end
  self:save()
  return { type = "discord_ok" }
end

function DH:unlink(msg)
  local u = self:userFor(msg.session)
  if not u then return { type = "discord_ok" } end
  if u.refresh and self.secret then
    self:call({ method = "POST", url = DiscordApi.REVOKE_URL,
                headers = { ["Content-Type"] = "application/x-www-form-urlencoded" },
                body = DiscordApi.form({ token = u.refresh, token_type_hint = "refresh_token",
                                         client_id = self.appId, client_secret = self.secret }) }, function() end)
  end
  self:forget(u.id)
  self:save()
  if self.log then self.log:info("discord: an account was unlinked") end
  return { type = "discord_ok" }
end

-- a discord_* message from a game; returns the reply (nil: sent later)
function DH:message(conn, msg)
  local ty = msg.type
  if ty == "discord_info" then return self:info()
  elseif ty == "discord_begin" then return self:begin(conn, msg)
  elseif ty == "discord_poll" then return self:poll(msg)
  elseif ty == "discord_avatar" then return self:avatar(conn, msg)
  elseif ty == "discord_refresh" then return self:refresh(conn, msg)
  elseif ty == "discord_signout" then return self:signout(msg)
  elseif ty == "discord_unlink" then return self:unlink(msg)
  end
  return err("unknown", "Unknown Discord request.")
end

function DH:update()
  local t = self.now()
  for state, p in pairs(self.pending) do
    if t - p.created > DH.PENDING_TTL then self:dropPending(state) end
  end
  for i = #self.jobs, 1, -1 do
    local j = self.jobs[i]
    local res, why = j.job:poll()
    if res ~= nil then
      table.remove(self.jobs, i)
      local ok, e = pcall(j.andThen, res or nil, why)
      if not ok and self.log then self.log:error("discord: %s", tostring(e)) end
    end
  end
end

---------------------------------------------------------------- HTTP

local function html(s)
  return (tostring(s):gsub("[&<>\"']", { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&#39;" }))
end
DH.html = html

local PAGE = [[<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>%s</title><style>body{font-family:system-ui,sans-serif;background:#16181f;color:#eceef4;margin:0;padding:24px;text-align:center}
.c{max-width:520px;margin:40px auto;background:#22252f;border-radius:14px;padding:24px}
.code{font:700 28px ui-monospace,monospace;letter-spacing:2px;color:#ecba3c;word-break:break-all;margin:16px 0}
a.b,button{display:inline-block;margin:6px;padding:14px 22px;border:0;border-radius:10px;background:#5865f2;color:#fff;font-size:17px;text-decoration:none;cursor:pointer}
p{color:#aab0c4;line-height:1.45}</style></head><body><div class="c">%s</div></body></html>]]

local function page(title, inner) return PAGE:format(html(title), inner) end
DH.page = page

local KIND_TEXT = { battle = "a battle", world = "a world", tournament = "a tournament", hub = "a Link Hub" }

function DH:invitePage(kind, code, game)
  local inv = InviteLink.check({ kind = kind, code = code, game = game })
  if not inv then return 404, page("Invite", "<h2>That invite link is broken.</h2>") end
  self.stats.pages = self.stats.pages + 1
  local deep = InviteLink.deepLink(inv)
  local inner = ([[<h2>You're invited to %s</h2><p>RetroRecomped%s</p><div class="code" id="code">%s</div>
<a class="b" href="%s">OPEN THE GAME</a><button onclick="navigator.clipboard&&navigator.clipboard.writeText('%s');this.textContent='COPIED'">COPY CODE</button>
<p>No app link? Open the game, then <b>Online Hub &gt; JOIN FRIEND</b> (or a game's <b>LINK &gt; JOIN</b>) and paste the code.</p>]])
    :format(html(KIND_TEXT[inv.kind] or "a game"), inv.game and (" &middot; " .. html(inv.game)) or "",
            html(inv.code), html(deep), html(inv.code))
  return 200, page("RetroRecomped invite", inner)
end

function DH:http(req)
  local path = req.path or "/"
  local function text(status, body, ct)
    return { status = status, body = body, headers = { ["Content-Type"] = ct or "text/html; charset=utf-8" } }
  end
  if path == "/healthz" then return text(200, "ok", "text/plain") end
  if path == "/auth/discord/callback" and req.method == "GET" then
    local status, msg = self:callback(req.query or {})
    return text(status, page("Discord sign-in", "<h2>" .. html(msg) .. "</h2>"))
  end
  local st = path:match("^/auth/discord/go/([%w%-_]+)$")
  if st and req.method == "GET" then
    local p = self.pending[st]
    if not p then return text(404, page("Discord sign-in", "<h2>This sign-in link has expired.</h2>")) end
    return { status = 302, headers = { Location = p.url }, body = "" }
  end
  local kind, code = path:match("^/i/(%a+)/([%w%-]+)/?$")
  if kind and req.method == "GET" then
    local status, body = self:invitePage(kind, code, req.query and req.query.game)
    return text(status, body)
  end
  if path == "/discord/interactions" then
    if req.method ~= "POST" then return text(405, "POST only", "text/plain") end
    if not self:botReady() then return text(404, "no bot", "text/plain") end
    local Bot = require("src.online.hub.DiscordBot")
    local status, body = Bot.handle(self, req)
    return { status = status, body = body, headers = { ["Content-Type"] = "application/json" } }
  end
  return text(404, page("Not found", "<h2>Nothing here.</h2>"))
end

---------------------------------------------------------------- into the hub

-- the hub's own methods, wrapped at run time (one line at the end of
-- Hub.lua installs this; the file is otherwise untouched)
function DH.install(Hub)
  if Hub._discord1 then return end
  Hub._discord1 = true
  local oStart, oMessage, oUpdate, oStop, oServices, oStatus =
    Hub.start, Hub.message, Hub.update, Hub.stop, Hub.services, Hub.status

  function Hub:start(...)
    local ok, why = oStart(self, ...)
    if not ok then return ok, why end
    local dc = self.cfg.discord
    if dc and dc.enabled then
      self.discord = DH.new({ cfg = dc, log = self.log, dataDir = self.cfg.dataDir, now = os.time,
                              hub = self, memory = self.opts.memory })
      if not self.discord.secret then
        self.log:info("discord: no POKEPORT_DISCORD_CLIENT_SECRET in the environment: hub sign-in is off (invite pages and the bot still work)")
      end
      if not self.opts.noListen then
        local HttpServer = require("src.online.hub.HttpServer")
        local d = self.discord
        self.http = HttpServer.new({ bind = dc.httpBind, port = dc.httpPort, log = self.log,
                                     handler = function(req) return d:http(req) end })
        local okH, errH = self.http:listen()
        if not okH then return false, errH end
        self.log:info("HTTP %s:%d: Discord sign-in, invite pages%s", tostring(dc.httpBind), self.http.boundPort,
                      self.discord:botReady() and ", bot" or "")
      end
    end
    return true
  end

  function Hub:message(conn, msg, line)
    local ty = msg and msg.type
    if type(ty) == "string" and ty:sub(1, 8) == "discord_" then
      local Conn = require("src.online.hub.Conn")
      local caps = self.cfg.caps
      if not Conn.allow(conn, self.now(), caps.messagesPerSecond, caps.messageBurst) then return end
      conn.lastSeen = self.now()
      if not self.discord then
        return conn:send({ type = "discord_error", reason = "off", text = "This Link Hub has no Discord service." })
      end
      local ok, reply = pcall(self.discord.message, self.discord, conn, msg)
      if not ok then
        self.log:error("discord: %s", tostring(reply))
        reply = { type = "discord_error", reason = "error", text = "The hub had a problem." }
      end
      if reply then conn:send(reply) end
      return
    end
    return oMessage(self, conn, msg, line)
  end

  function Hub:update(...)
    oUpdate(self, ...)
    if self.discord then
      local ok, e = pcall(self.discord.update, self.discord)
      if not ok then self.log:error("discord: %s", tostring(e)) end
    end
    if self.http then
      local ok, e = pcall(self.http.update, self.http)
      if not ok then self.log:error("http: %s", tostring(e)) end
    end
  end

  function Hub:stop(...)
    if self.http then self.http:close() self.http = nil end
    return oStop(self, ...)
  end

  function Hub:services()
    local s = oServices(self)
    if self.discord then s[#s + 1] = "discord" end
    return s
  end

  function Hub:status()
    local s = oStatus(self)
    if self.discord then
      local users = 0
      for _ in pairs(self.discord.store.users) do users = users + 1 end
      s.discord = { linked = users, signIn = self.discord:signInReady(), bot = self.discord:botReady(),
                    stats = self.discord.stats }
    end
    return s
  end
end

pcall(function() require("src.online.hub.DiscordInvites").install(DH) end) -- xbi1: invites + device pairing for SDK-less devices (Xbox)
return DH
