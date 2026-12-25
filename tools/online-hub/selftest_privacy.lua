-- The Link Hub self test's PRIVACY section (priv1 view modes / MY GAME /
-- groups / world tickets, priv2 player-host checks / cross-world GROUP chat)
-- -- priv2
--   require("selftest_privacy")(check, eq, opts)   (selftest.lua runs it; in-memory connections, a fake clock)
-- Keys, tickets and proofs are only compared, never printed.
return function(check, eq, opts)
  local Config = require("src.online.hub.Config")
  local Conn = require("src.online.hub.Conn")
  local Hub = require("src.online.hub.Hub")
  local Log = require("src.online.hub.Log")
  local AH = require("src.online.hub.AccountHub")
  local AS = require("src.online.hub.AccountSocial")
  local InviteLink = require("src.online.discord.InviteLink")
  local clock = 3000000
  local hub = Hub.new(assert(Config.load(nil, {})), { log = Log.new({ file = false, stdout = false }), now = function() return clock end,
                                                      memory = true, noTcp = true, noListen = true })
  assert(hub:start())
  check(hub.accounts ~= nil and hub._priv1 ~= false, "privacy: the accounts layer is up")
  hub.accounts.now = function() return clock end
  local keepSlow = AH.SLOW_PER_SECOND
  AH.SLOW_PER_SECOND = 100000
  local n = 0
  local function ask(msg)
    n = n + 1
    local c = Conn.test("10.7." .. math.floor(n / 200) .. "." .. (n % 200 + 1), clock)
    hub:accept(c)
    hub:message(c, msg)
    local out = c:take()
    hub:closed(c)
    return out[#out] or {}
  end
  local accs = {}
  for _, name in ipairs({ "Priv_Host", "Priv_Pal", "Priv_Stranger", "Priv_Mate" }) do
    local r = ask({ type = "acct_claim", name = name, label = "selftest" })
    accs[name] = r.type == "acct_created" and { id = r.account.id, key = r.key } or nil
  end
  local H, F, S, G = accs.Priv_Host, accs.Priv_Pal, accs.Priv_Stranger, accs.Priv_Mate
  check(H and F and S and G, "privacy: four names claimed")
  if not (H and F and S and G) then AH.SLOW_PER_SECOND = keepSlow return end
  local function as(a, msg) msg.account, msg.key = a.id, a.key return ask(msg) end
  as(H, { type = "acct_friend_add", name = "Priv_Pal" })
  as(F, { type = "acct_friend_answer", name = "Priv_Host", accept = true })
  as(H, { type = "acct_friend_add", name = "Priv_Mate" })
  as(G, { type = "acct_friend_answer", name = "Priv_Host", accept = true })

  -- view mode / MY GAME settings
  eq(as(H, { type = "acct_social_set", view = "friends" }).view, "friends", "privacy: VIEW MODE saved")
  eq(as(H, { type = "acct_social_set", access = "private" }).access, "private", "privacy: MY GAME saved")
  eq(as(H, { type = "acct_social_set", view = "nope" }).reason, "bad", "privacy: an unknown mode is refused")
  local a = hub.accounts
  check(AS.pairVisible(a, H.id, F.id) and not AS.pairVisible(a, H.id, S.id), "privacy: FRIENDS ONLY sees friends, not strangers (symmetric)")
  as(H, { type = "acct_social_set", view = "everyone" })

  -- world tickets (hub worlds: priv1 proof; player hosts: priv2 host-bound proof)
  local function ticket(acc) return (as(acc, { type = "acct_friends" }).social or {}).ticket end
  local tf = ticket(F)
  local hF, sF = tostring(tf):match("^([%w%-_]+)%.([%w%-_]+)$")
  check(hF and sF, "privacy: every poll hands a world ticket")
  local chal = "selftest-challenge-01"
  eq(AS.resolveTicket(a, hF, chal, AS.proof(sF, chal)), F.id, "tickets: the hub's world resolves its own challenge")
  eq(AS.resolveTicket(a, hF, chal, AS.proof(sF, chal, "Priv_Host")), nil, "tickets: a player-host proof is no good at the hub's worlds")
  local who = as(H, { type = "acct_world_verify", tk = hF, chal = chal, tkp = AS.proof(sF, chal, "Priv_Host") })
  check(who.ok == true and who.name == "Priv_Pal" and who.friend == true and who.id == nil and who.account == nil,
        "player host: the hub names a verified friend (no account id)")
  eq(as(S, { type = "acct_world_verify", tk = hF, chal = chal, tkp = AS.proof(sF, chal, "Priv_Host") }).ok, false,
     "player host: a proof bound to another host is refused")
  eq(as(H, { type = "acct_world_verify", tk = hF, chal = chal, tkp = AS.proof(sF, chal) }).ok, false,
     "player host: a hub-world proof is refused")
  local tg = ticket(G)
  local hG, sG = tostring(tg):match("^([%w%-_]+)%.([%w%-_]+)$")
  eq(as(H, { type = "acct_world_verify", tk = hG, chal = chal, tkp = AS.proof(sG, chal, "Priv_Host") }).invited, nil, "player host: not invited yet")
  as(H, { type = "acct_invite", name = "Priv_Mate", secret = InviteLink.secret({ kind = "world", code = "PRIV12" }), purpose = "world" })
  eq(as(H, { type = "acct_world_verify", tk = hG, chal = chal, tkp = AS.proof(sG, chal, "Priv_Host") }).invited, true,
     "player host: an invite through the hub counts for a PRIVATE world")

  -- groups + GROUP chat through the hub
  check(as(H, { type = "acct_group_create", name = "Selftest Crew" }).type == "acct_ok", "groups: made")
  eq(as(H, { type = "acct_group_invite", name = "Priv_Stranger" }).reason, "notfriend", "groups: invites go to friends only")
  eq(as(H, { type = "acct_group_invite", name = "Priv_Pal" }).state, "invited", "groups: a friend invited")
  local inv = (as(F, { type = "acct_friends" }).social.invites or {})[1]
  eq(inv and as(F, { type = "acct_group_answer", id = inv.id, accept = true }).state, "joined", "groups: joined")
  local cur = as(F, { type = "acct_friends" }).social.gchat
  check(cur and cur.n == 0 and #cur.lines == 0, "group chat: no cursor, no replay")
  check(as(H, { type = "acct_group_say", text = "selftest hello" }).n == 1, "group chat: said through the hub")
  local got = as(F, { type = "acct_friends", presence = { gchat = 0 } }).social.gchat
  check(got and #got.lines == 1 and got.lines[1].name == "Priv_Host" and got.lines[1].text == "selftest hello", "group chat: a member's poll carries it")
  eq(as(S, { type = "acct_group_say", text = "x" }).reason, "nogroup", "group chat: members only")
  as(F, { type = "acct_block", name = "Priv_Host", on = true })
  as(H, { type = "acct_group_say", text = "blocked line" })
  got = as(F, { type = "acct_friends", presence = { gchat = 1 } }).social.gchat
  check(got and #got.lines == 0, "group chat: a block hides the lines")
  -- priv3: address-bound hub-world proofs + FRIENDS chat through the hub
  local addrs = { "203.0.113.7:7779" }
  local hF2, sF2 = tostring(ticket(G)):match("^([%w%-_]+)%.([%w%-_]+)$")
  eq(AS.resolveTicket(a, hF2, chal, AS.proof(sF2, chal, nil, addrs[1]), nil, addrs), G.id, "priv3: a proof bound to the world's address resolves")
  eq(AS.resolveTicket(a, hF2, chal, AS.proof(sF2, chal, nil, "198.51.100.9:7777"), nil, addrs), nil, "priv3: a proof bound to another address is refused")
  eq(AS.resolveTicket(a, hF2, chal, AS.proof(sF2, chal), nil, addrs), nil, "priv3: an unbound proof is refused by a bound world")
  local fc = as(G, { type = "acct_friends" }).social.fchat
  check(fc and #fc.lines == 0, "friends chat: no cursor, no replay")
  check(as(H, { type = "acct_friends_say", text = "selftest friends" }).n, "friends chat: said through the hub")
  local fg = as(G, { type = "acct_friends", presence = { fchat = fc.n } }).social.fchat
  check(fg and #fg.lines == 1 and fg.lines[1].name == "Priv_Host", "friends chat: a friend's poll carries it")
  local fs = as(S, { type = "acct_friends", presence = { fchat = fc.n } }).social.fchat
  check(fs and #fs.lines == 0, "friends chat: a stranger's poll doesn't")
  AH.SLOW_PER_SECOND = keepSlow
end
