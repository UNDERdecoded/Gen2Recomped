-- The Link Hub's Discord service, in process: no sockets, no Discord, no
-- secrets (a fake client secret in a fake environment; Discord answered by
-- a fake HttpsOut). Run by selftest.lua (love tools/online-hub --selftest)
-- and by tests/discord_hub_test.lua.
--
--   require("tools.online-hub.selftest_discord")(check, eq, opts)
--     opts.tmp = a scratch folder for the openssl check (skipped when nil)

return function(check, eq, opts)
  opts = opts or {}
  local Config = require("src.online.hub.Config")
  local Conn = require("src.online.hub.Conn")
  local Hub = require("src.online.hub.Hub")
  local Log = require("src.online.hub.Log")
  local DH = require("src.online.hub.DiscordHub")
  local Bot = require("src.online.hub.DiscordBot")
  local HttpServer = require("src.online.hub.HttpServer")
  local HttpsOut = require("src.online.hub.HttpsOut")
  local Pkce = require("src.online.discord.Pkce")
  local Api = require("src.online.discord.DiscordApi")
  local Json = require("src.link.Json")

  local quiet = Log.new({ file = false, stdout = false })
  local function first(conn, ty)
    for _, m in ipairs(conn:take()) do if m.type == ty then return m end end
    return nil
  end

  -- config
  do
    local cfg = Config.load(nil, {})
    check(cfg and cfg.discord and cfg.discord.enabled == false, "discord: off by default")
    eq(cfg.discord.applicationId, "1541283827459170324", "discord: the public app id")
    check(Config.load(nil, { discord = { enabled = true, publicUrl = "not a url" } }) == nil, "discord: bad publicUrl refused")
    local c2 = Config.load(nil, { discord = { enabled = true } })
    local warned = false
    for _, w in ipairs(c2 and c2.warnings or {}) do if w:find("publicUrl", 1, true) then warned = true end end
    check(warned, "discord: an empty publicUrl is a warning")
    check(Config.load(nil, { discord = { clientSecret = "x" } }).warnings[1]:find("unknown key"),
          "discord: a secret in the config file is not a key (environment only)")
  end

  -- a hub with the service, a fake environment and a fake Discord
  DH.env = { POKEPORT_DISCORD_CLIENT_SECRET = "test-secret-not-real" }
  local calls = {}
  local discordUser = { id = "80351110224678912", username = "ash", global_name = "Ash K", avatar = "8342729096ea3675442027381ff50dfe" }
  HttpsOut.fake = function(req)
    calls[#calls + 1] = req
    if req.url == Api.TOKEN_URL then
      local q = Api.parseQuery(req.body)
      if q.client_secret ~= "test-secret-not-real" then return { status = 401, body = "{}" } end
      if q.grant_type == "refresh_token" then
        return { status = 200, body = Json.encode({ access_token = "A2", refresh_token = "R2", expires_in = 3600 }) }
      end
      if q.code ~= "GOODCODE123" then return { status = 400, body = '{"error":"invalid_grant"}' } end
      return { status = 200, body = Json.encode({ access_token = "A1", refresh_token = "R1", expires_in = 604800,
                                                   scope = "identify", verifier = q.code_verifier }) }
    elseif req.url == Api.ME_URL then
      return { status = req.headers.Authorization == "Bearer A1" and 200 or 401, body = Json.encode(discordUser) }
    elseif req.url == Api.REVOKE_URL then
      return { status = 200, body = "" }
    elseif req.url:find("cdn.discordapp.com", 1, true) then
      return { status = 200, body = "\137PNG\r\n\26\navatar" }
    end
    return { status = 404, body = "" }
  end
  local cfg = assert(Config.load(nil, { discord = { enabled = true, publicUrl = "https://hub.example.org",
                                                    bot = true, publicKey = ("ab"):rep(32) } }))
  local hub = Hub.new(cfg, { log = quiet, memory = true, noTcp = true, noListen = true })
  assert(hub:start())
  check(hub.discord ~= nil, "discord: the service starts with the hub")
  local hasSvc = false
  for _, s in ipairs(hub:services()) do if s == "discord" then hasSvc = true end end
  check(hasSvc, "discord: listed in the hub's services")
  local game = Conn.test("10.9.0.1", 0)
  hub:accept(game)

  hub:message(game, { type = "discord_info" })
  local info = first(game, "discord_info")
  check(info and info.signIn and info.web == "https://hub.example.org", "discord_info: sign-in on, web address")

  -- begin
  local flow = Pkce.new()
  hub:message(game, { type = "discord_begin", state = flow.state, challenge = flow.challenge,
                      scopes = { "identify", "guilds" }, player = "abcdef0123" })
  local b = first(game, "discord_begin_ok")
  check(b and b.url:find(Api.AUTHORIZE_URL, 1, true) == 1, "begin: Discord's authorize URL")
  local q = Api.parseQuery(b.url:match("%?(.*)$"))
  eq(q.redirect_uri, "https://hub.example.org/auth/discord/callback", "begin: the hub's callback")
  eq(q.code_challenge, flow.challenge, "begin: the game's challenge")
  eq(q.scope, "identify", "begin: scopes filtered")
  check(not b.url:find("test-secret", 1, true), "begin: the secret never leaves the hub")
  eq(b.short, "https://hub.example.org/auth/discord/go/" .. flow.state, "begin: short link")
  hub:message(game, { type = "discord_begin", state = flow.state, challenge = flow.challenge })
  check(first(game, "discord_error"), "begin: a state can't start twice")

  -- the short link redirects
  local r = hub.discord:http({ method = "GET", path = "/auth/discord/go/" .. flow.state, query = {}, headers = {} })
  eq(r.status, 302, "go: redirect")
  eq(r.headers.Location, b.url, "go: to Discord")
  -- xbi1: the device code (Xbox pairing) leads to the same page
  check(type(b.pairCode) == "string" and b.pairUrl == "https://hub.example.org/link", "begin: a device code + /link (xbi1)")
  r = hub.discord:http({ method = "GET", path = "/link", query = { code = b.pairCode }, headers = {}, ip = "10.9.0.1" })
  check(r.status == 302 and r.headers.Location == b.url, "/link: the device code -> Discord (xbi1)")

  -- polling before the browser came back
  hub:message(game, { type = "discord_poll", state = flow.state, verifier = flow.verifier })
  check(first(game, "discord_pending"), "poll: pending")

  -- the browser comes back
  r = hub.discord:http({ method = "GET", path = "/auth/discord/callback",
                         query = { code = "GOODCODE123", state = flow.state }, headers = {} })
  eq(r.status, 200, "callback: 200")
  check(r.body:find("Go back to the game", 1, true), "callback: tells the player to go back")
  r = hub.discord:http({ method = "GET", path = "/auth/discord/callback", query = { code = "X", state = "nope-nope-nope-nope" }, headers = {} })
  eq(r.status, 400, "callback: unknown state refused")

  -- a wrong verifier ends it
  do
    local f2 = Pkce.new()
    hub:message(game, { type = "discord_begin", state = f2.state, challenge = f2.challenge })
    first(game, "discord_begin_ok")
    hub.discord:http({ method = "GET", path = "/auth/discord/callback", query = { code = "GOODCODE123", state = f2.state }, headers = {} })
    hub:message(game, { type = "discord_poll", state = f2.state, verifier = Pkce.new().verifier })
    local e = first(game, "discord_error")
    check(e and e.reason == "refused", "poll: someone else's verifier is refused (PKCE)")
    hub:message(game, { type = "discord_poll", state = f2.state, verifier = f2.verifier })
    check(first(game, "discord_error"), "poll: ...and the state is gone")
  end

  -- the right verifier: exchange (fake Discord), link, session
  calls = {}
  hub:message(game, { type = "discord_poll", state = flow.state, verifier = flow.verifier })
  check(first(game, "discord_pending"), "poll: exchanging")
  for _ = 1, 4 do hub:update() end
  local tq = Api.parseQuery(calls[1].body)
  eq(tq.code_verifier, flow.verifier, "exchange: code_verifier sent")
  eq(tq.client_secret, "test-secret-not-real", "exchange: the secret from the environment")
  eq(tq.redirect_uri, "https://hub.example.org/auth/discord/callback", "exchange: same redirect")
  hub:message(game, { type = "discord_poll", state = flow.state, verifier = flow.verifier })
  local si = first(game, "discord_signed_in")
  check(si and type(si.session) == "string" and #si.session >= 40, "poll: signed in with a session token")
  eq(si and si.user.id, "80351110224678912", "poll: the Discord user")
  check(si and si.access == nil, "identify-only: no Discord token handed to the game")
  local revoked = false
  for _, c in ipairs(calls) do if c.url == Api.REVOKE_URL then revoked = true end end
  check(revoked, "identify-only: the hub revokes the access token it no longer needs")
  local u = hub.discord.store.users["80351110224678912"]
  check(u and u.player == "abcdef0123" and u.refresh == nil, "linked to the player id, no refresh token kept")
  local stored = Json.encode(hub.discord.store)
  check(not stored:find(si.session, 1, true), "sessions are stored hashed")

  -- avatar through the hub
  hub:message(game, { type = "discord_avatar", session = si.session })
  for _ = 1, 3 do hub:update() end
  local av = first(game, "discord_avatar")
  check(av and require("src.online.discord.Crypto").unb64(av.png):sub(1, 4) == "\137PNG", "avatar: PNG through the hub")
  hub:message(game, { type = "discord_avatar", session = "not-a-session-token-at-all" })
  check(first(game, "discord_error"), "avatar: needs a session")

  -- refresh without a social sign-in
  hub:message(game, { type = "discord_refresh", session = si.session })
  check(first(game, "discord_error"), "refresh: nothing to refresh for identify-only")

  -- unlink: forgotten
  hub:message(game, { type = "discord_unlink", session = si.session })
  check(first(game, "discord_ok"), "unlink: ok")
  check(hub.discord.store.users["80351110224678912"] == nil, "unlink: the account is forgotten")
  hub:message(game, { type = "discord_avatar", session = si.session })
  check(first(game, "discord_error"), "unlink: the session no longer works")

  -- a denied consent
  do
    local f3 = Pkce.new()
    hub:message(game, { type = "discord_begin", state = f3.state, challenge = f3.challenge })
    first(game, "discord_begin_ok")
    hub.discord:http({ method = "GET", path = "/auth/discord/callback", query = { error = "access_denied", state = f3.state }, headers = {} })
    hub:message(game, { type = "discord_poll", state = f3.state, verifier = f3.verifier })
    local e = first(game, "discord_error")
    check(e and e.reason == "denied", "callback: a cancelled consent reaches the game")
  end

  -- invite pages: any code, private lobbies too
  do
    local IC = require("src.online.InviteCode")
    local code = IC.encode{ lan = "192.168.1.20", nonce = 99 }
    r = hub.discord:http({ method = "GET", path = "/i/battle/" .. code, query = { game = "crystal" }, headers = {} })
    eq(r.status, 200, "invite page: 200")
    check(r.body:find(code, 1, true) and r.body:find("recomped://join/battle/" .. code .. "?game=crystal", 1, true), "invite page: code + app link")
    r = hub.discord:http({ method = "GET", path = "/i/battle/<x>", query = {}, headers = {} })
    eq(r.status, 404, "invite page: a broken code is not echoed")
    r = hub.discord:http({ method = "GET", path = "/i/world/ABCD", query = { game = "<script>" }, headers = {} })
    check(not r.body:find("<script>", 1, true), "invite page: no HTML injection")
  end

  -- the bot (signature checked first)
  do
    local okSig = false
    Bot.verifier = function(pub, sig, msg) return okSig and pub == ("ab"):rep(32) end
    local body = Json.encode({ type = 1 })
    local function post(b, headers)
      return hub.discord:http({ method = "POST", path = "/discord/interactions", query = {}, body = b,
                                headers = headers or { ["x-signature-ed25519"] = ("00"):rep(64), ["x-signature-timestamp"] = tostring(os.time()) } })
    end
    eq(post(body).status, 401, "bot: a bad signature is refused")
    okSig = true
    r = post(body)
    eq(r.status, 200, "bot: PING")
    eq(Json.decode(r.body).type, 1, "bot: PONG")
    eq(post(body, { ["x-signature-ed25519"] = ("00"):rep(64), ["x-signature-timestamp"] = tostring(os.time() - 3600) }).status,
       401, "bot: an old timestamp is refused (replay)")
    local IC = require("src.online.InviteCode")
    local code = IC.encode{ lan = "192.168.1.20", public = "203.0.113.45", nonce = 7 }
    r = post(Json.encode({ type = 2, data = { name = "join", options = { { name = "code", value = "Join me! " .. code } } } }))
    local reply = Json.decode(r.body)
    check(reply.type == 4 and reply.data.content:find("recomped://join/battle/" .. code, 1, true), "bot /join: a private lobby code -> links")
    check(reply.data.content:find("https://hub.example.org/i/battle/", 1, true), "bot /join: with the hub's page")
    r = post(Json.encode({ type = 2, data = { name = "join", options = { { name = "code", value = "hello" } } } }))
    eq(Json.decode(r.body).data.flags, 64, "bot /join: junk -> a private (ephemeral) answer")
    r = post(Json.encode({ type = 2, data = { name = "invite" } }))
    check(Json.decode(r.body).data.content:find("private lobby", 1, true), "bot /invite: no world -> how to host privately")
    Bot.verifier = nil
  end

  -- the real Ed25519 check through openssl, when openssl is there
  if opts.tmp then
    local Crypto = require("src.online.discord.Crypto")
    local dir = opts.tmp
    local function sh(cmd) local p = io.popen(cmd .. " 2>&1") local o = p and p:read("*a") or "" if p then p:close() end return o end
    sh(('openssl genpkey -algorithm ed25519 -out "%s/k.pem"'):format(dir))
    local f = io.open(dir .. "/k.pem", "rb")
    if f then
      f:close()
      sh(('openssl pkey -in "%s/k.pem" -pubout -outform DER -out "%s/pub.der"'):format(dir, dir))
      local function slurp(path) local h = io.open(path, "rb") if not h then return "" end local t = h:read("*a") h:close() return t end
      local der = slurp(dir .. "/pub.der")
      local pubHex = Crypto.hex(der:sub(-32))
      local msg = "1700000000" .. '{"type":1}'
      local mf = io.open(dir .. "/m.bin", "wb") mf:write(msg) mf:close()
      sh(('openssl pkeyutl -sign -inkey "%s/k.pem" -rawin -in "%s/m.bin" -out "%s/s.bin"'):format(dir, dir, dir))
      local sig = slurp(dir .. "/s.bin")
      check(#sig == 64, "openssl: signed")
      check(Bot.opensslVerify(pubHex, Crypto.hex(sig), msg, dir), "openssl: a real Discord-style signature verifies")
      check(not Bot.opensslVerify(pubHex, Crypto.hex(sig), msg .. "x", dir), "openssl: a changed body does not")
      for _, n in ipairs({ "k.pem", "pub.der", "m.bin", "s.bin" }) do os.remove(dir .. "/" .. n) end
    else
      print("selftest: openssl not found, Ed25519 check skipped")
    end
  end

  -- HTTP parsing
  do
    local req = HttpServer.parse("GET /i/world/AB12?game=platinum HTTP/1.1\r\nHost: x\r\n\r\n")
    check(req and req.path == "/i/world/AB12" and req.query.game == "platinum", "http: request line + query")
    local _, why = HttpServer.parse("POST / HTTP/1.1\r\nContent-Length: 10\r\n\r\nabc")
    eq(why, "incomplete", "http: waits for the body")
    _, why = HttpServer.parse("POST / HTTP/1.1\r\nContent-Length: 999999\r\n\r\n")
    eq(why, "body too large", "http: big bodies refused")
    local out = HttpServer.render({ status = 302, headers = { Location = "https://x\r\nSet-Cookie: a" }, body = "" })
    check(out:find("^HTTP/1.1 302") and not out:find("\r\nSet%-Cookie"), "http: no header injection")
  end

  -- a hub without the service answers clearly
  do
    local plain = Hub.new(assert(Config.load(nil, {})), { log = quiet, memory = true, noTcp = true, noListen = true })
    assert(plain:start())
    local c = Conn.test("10.9.0.2", 0)
    plain:accept(c)
    plain:message(c, { type = "discord_begin", state = Pkce.new().state, challenge = Pkce.new().challenge })
    local e = first(c, "discord_error")
    check(e and e.reason == "off", "a hub without Discord says so")
    -- no secret in the environment: sign-in off, pages still on
    DH.env = { POKEPORT_DISCORD_CLIENT_SECRET = "" }
    local h2 = Hub.new(assert(Config.load(nil, { discord = { enabled = true, publicUrl = "https://h.example" } })),
                       { log = quiet, memory = true, noTcp = true, noListen = true })
    assert(h2:start())
    local c2 = Conn.test("10.9.0.3", 0)
    h2:accept(c2)
    h2:message(c2, { type = "discord_info" })
    local i2 = first(c2, "discord_info")
    check(i2 and i2.signIn == false, "no secret -> hub sign-in off")
    eq(h2.discord:http({ method = "GET", path = "/i/hub/ABCD", query = {}, headers = {} }).status, 200, "...invite pages still work")
  end

  DH.env = nil
  HttpsOut.fake = nil
end
