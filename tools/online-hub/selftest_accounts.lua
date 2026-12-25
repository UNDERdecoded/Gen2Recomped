-- The Link Hub self test's ACCOUNTS section (acct1 names / recovery, acct2
-- friends / invites / block / report) -- acct2
--   require("selftest_accounts")(check, eq, opts)   (selftest.lua runs it; in-memory connections, a fake clock)
-- Keys and codes are only compared, never printed.
return function(check, eq, opts)
  local Config = require("src.online.hub.Config")
  local Conn = require("src.online.hub.Conn")
  local Hub = require("src.online.hub.Hub")
  local Log = require("src.online.hub.Log")
  local AH = require("src.online.hub.AccountHub")
  local InviteLink = require("src.online.discord.InviteLink")
  local clock = 3000000
  local cfg = assert(Config.load(nil, {}))
  local hub = Hub.new(cfg, { log = Log.new({ file = false, stdout = false }), now = function() return clock end, memory = true,
                             noTcp = true, noListen = true })
  assert(hub:start())
  check(hub.accounts ~= nil, "accounts: on by default")
  hub.accounts.now = function() return clock end
  local keepSlow = AH.SLOW_PER_SECOND
  AH.SLOW_PER_SECOND = 100000
  local n = 0
  local function ask(msg)
    n = n + 1
    local c = Conn.test("10.6." .. math.floor(n / 200) .. "." .. (n % 200 + 1), clock)
    hub:accept(c)
    hub:message(c, msg)
    local out = c:take()
    hub:closed(c)
    return out[#out] or {}
  end
  local function claim(name)
    local r = ask({ type = "acct_claim", name = name, label = "selftest" })
    return r.type == "acct_created" and { id = r.account.id, key = r.key, code = r.recovery } or nil
  end
  local a, b = claim("Selftest_A"), claim("Selftest_B")
  check(a and b, "accounts: two names claimed")
  check(claim("selftest-a") == nil, "accounts: a look-alike of a taken name is refused")
  if not (a and b) then AH.SLOW_PER_SECOND = keepSlow return end
  eq(ask({ type = "acct_signin", account = a.id, key = a.key }).type, "acct_ok", "accounts: sign in with the device key")
  eq(ask({ type = "acct_signin", account = a.id, key = ("z"):rep(43) }).reason, "signin", "accounts: a wrong key is refused")
  eq(ask({ type = "acct_recover", name = "Selftest_A", code = a.code }).type, "acct_created", "accounts: recover with the code")
  local function as(acc, msg) msg.account, msg.key = acc.id, acc.key return ask(msg) end
  eq(as(a, { type = "acct_friend_add", name = "selftest_b" }).state, "sent", "friends: request by name")
  eq(as(b, { type = "acct_friend_answer", name = "Selftest_A", accept = true }).state, "friend", "friends: accepted")
  as(b, { type = "acct_friends", presence = { game = "Pokemon Colosseum", world = "Phenac" } })
  local l = as(a, { type = "acct_friends" })
  local e = l.list and l.list[1]
  check(e and e.name == "Selftest_B" and e.online and e.game == "Pokemon Colosseum", "friends: online state + game for a friend")
  local secret = InviteLink.secret({ kind = "world", code = "SELF12" })
  eq(as(a, { type = "acct_invite", name = "Selftest_B", secret = secret, purpose = "world" }).delivery, "online", "invites: to an online friend")
  local got = as(b, { type = "acct_friends" })
  check(got.inbox and got.inbox[#got.inbox] and got.inbox[#got.inbox].type == "invite", "invites: in the friend's inbox")
  eq(as(b, { type = "acct_block", name = "Selftest_A", on = true }).state, "blocked", "block: done")
  eq(#(as(a, { type = "acct_friends" }).list or {}), 0, "block: the blocked player sees nothing")
  eq(as(a, { type = "acct_friend_add", name = "Selftest_B" }).state, "sent", "block: their request looks sent (never revealed)")
  eq(#(as(b, { type = "acct_friends" }).list or {}), 0, "block: and never arrives")
  eq(as(a, { type = "acct_report", name = "Selftest_B", reason = "spam" }).state, "reported", "report: kept for the owner")
  eq(ask({ type = "acct_friends", account = a.id }).reason, "signin", "friends: no key, no list")
  AH.SLOW_PER_SECOND = keepSlow
end
