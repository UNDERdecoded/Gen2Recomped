-- The Link Hub self test's OUTPOST section (BUILD round 5, src/online/hub/OutpostHub.lua) -- build5
--   require("selftest_outpost")(check, eq, opts)   (selftest.lua runs it; in-memory connections, a fake clock)
return function(check, eq, opts)
  local Config = require("src.online.hub.Config")
  local Conn = require("src.online.hub.Conn")
  local Hub = require("src.online.hub.Hub")
  local Log = require("src.online.hub.Log")
  local OH = require("src.online.hub.OutpostHub")
  local clock = 1000
  local function newHub(over)
    local cfg = assert(Config.load(nil, over or {}))
    local hub = Hub.new(cfg, { log = Log.new({ file = false, stdout = false }), now = function() return clock end, memory = true,
                               noTcp = true, noListen = true, outpostNow = function() return clock end })
    assert(hub:start())
    return hub
  end
  local function ask(hub, conn, msg)
    conn:take()
    hub:message(conn, msg)
    return conn:take()[1] or {}
  end
  local KA, KB, KC, KD = ("a"):rep(32), ("b"):rep(32), ("c"):rep(32), ("d"):rep(32)

  local hub = newHub()
  check(hub.outpost ~= nil, "outpost: on by default")
  local hasSvc = false
  for _, s in ipairs(hub:services()) do if s == "outpost" then hasSvc = true end end
  check(hasSvc, "outpost: listed in the hub's services (hub_pong)")
  local ca, cb, cc, cd = Conn.test("10.5.0.1", clock), Conn.test("10.5.0.2", clock), Conn.test("10.5.0.3", clock), Conn.test("10.5.0.4", clock)
  for _, c in ipairs({ ca, cb, cc, cd }) do hub:accept(c) end

  -- accounts
  local me = ask(hub, ca, { type = "ob_me", key = KA, name = "Wes!" })
  eq(me.type, "ob_me", "outpost: ob_me answers")
  check(me.id and #me.id == 16 and me.id ~= KA, "outpost: the public id is a hash, not the key")
  eq(me.name, "WES", "outpost: the owner name is cleaned")
  eq(ask(hub, ca, { type = "ob_me", key = "short" }).reason, "key", "outpost: a short key is refused")

  -- bases
  local S1 = "OB1|road_r10|10|-20|0a3030001"
  local r = ask(hub, ca, { type = "ob_base_put", key = KA, room = "plus:road_r10", s = S1 })
  eq(r.type, "ob_ok", "outpost: base put")
  eq(ask(hub, ca, { type = "ob_base_put", key = KA, room = "road_r10", s = S1 }).reason, "slow", "outpost: base puts are rate limited")
  clock = clock + 10
  eq(ask(hub, ca, { type = "ob_base_put", key = KA, room = "road_r10", s = "OB1|road_r11|0|0|" }).reason, "format", "outpost: a string for another road is refused")
  eq(ask(hub, ca, { type = "ob_base_put", key = KA, room = "road_r10", s = "OB1|road_r10|0|0|" .. ("x"):rep(40000) }).reason, "size", "outpost: the size cap")
  eq(ask(hub, ca, { type = "ob_base_put", key = KA, room = "road_r10", s = "<script>" }).reason, "format", "outpost: junk is refused")
  ask(hub, cb, { type = "ob_me", key = KB, name = "RUI" })
  clock = clock + 10
  eq(ask(hub, cb, { type = "ob_base_put", key = KB, room = "road_r10", s = "OB1|road_r10|30|40|" }).type, "ob_ok", "outpost: a second player's base")
  local idA, idB = OH.idOf(KA), OH.idOf(KB)
  local l = ask(hub, cc, { type = "ob_bases", room = "road_r10", key = KC })
  eq(l.type, "ob_bases", "outpost: ob_bases answers")
  eq(#(l.list or {}), 2, "outpost: both bases on the road")
  local la = ask(hub, ca, { type = "ob_bases", room = "road_r10", key = KA })
  eq(#(la.list or {}), 1, "outpost: never your own base")
  eq(la.list and la.list[1] and la.list[1].name, "RUI", "outpost: the owner's name rides along")
  local lf = ask(hub, cc, { type = "ob_bases", room = "road_r10", key = KC, friends = { idA } })
  eq(lf.list and lf.list[1] and lf.list[1].id, idA, "outpost: friends first")
  check(lf.list and lf.list[1] and lf.list[1].fr, "outpost: a friend's base is marked")
  local lh = ask(hub, cc, { type = "ob_bases", room = "road_r10", key = KC, hide = { idB } })
  eq(#(lh.list or {}), 1, "outpost: the asker's hide list")
  eq(#(ask(hub, cc, { type = "ob_bases", room = "road_r10", max = 1 }).list or {}), 1, "outpost: the per-road count cap")
  eq(#(ask(hub, cc, { type = "ob_bases", room = "road_r12" }).list or {}), 0, "outpost: another road is empty")

  -- reports: three distinct players hide an owner for everyone
  ask(hub, ca, { type = "ob_report", key = KA, kind = "base", target = idB })
  ask(hub, ca, { type = "ob_report", key = KA, kind = "base", target = idB })
  eq(#(ask(hub, cd, { type = "ob_bases", room = "road_r10" }).list or {}), 2, "outpost: one reporter (twice) hides nothing")
  ask(hub, cc, { type = "ob_report", key = KC, kind = "base", target = idB })
  ask(hub, cd, { type = "ob_report", key = KD, kind = "base", target = idB })
  eq(#(ask(hub, cd, { type = "ob_bases", room = "road_r10" }).list or {}), 1, "outpost: three reporters hide the base")
  eq(ask(hub, cb, { type = "ob_report", key = KB, kind = "base", target = idB }).reason, "target", "outpost: no self report")

  -- blueprints
  local code = "OBT1:" .. ("QUJD"):rep(50)
  local p = ask(hub, ca, { type = "ob_bp_put", key = KA, name = "Stone Cottage", n = 23, s = code })
  eq(p.type, "ob_bp_ok", "outpost: publish a blueprint")
  check(p.code and #p.code == 6, "outpost: a six-letter share code")
  eq(ask(hub, ca, { type = "ob_bp_put", key = KA, name = "Other", n = 1, s = code .. "QUJD" }).reason, "slow", "outpost: publishing is rate limited")
  eq(ask(hub, ca, { type = "ob_bp_put", key = KA, name = "Big", n = 1, s = "OBT1:" .. ("A"):rep(50000) }).reason, "size", "outpost: the blueprint size cap")
  eq(ask(hub, ca, { type = "ob_bp_put", key = KA, name = "Bad", n = 1, s = "hello" }).reason, "format", "outpost: not a share code")
  clock = clock + 30
  local p2 = ask(hub, cc, { type = "ob_bp_put", key = KC, name = "Guard Tower", n = 40, s = code .. "QUJD" })
  eq(p2.type, "ob_bp_ok", "outpost: a second blueprint")
  local bl = ask(hub, cd, { type = "ob_bp_list" })
  eq(bl.type, "ob_bp_list", "outpost: list")
  eq(#(bl.list or {}), 2, "outpost: both blueprints listed")
  eq(bl.list and bl.list[1] and bl.list[1].name, "GUARD TOWER", "outpost: newest first")
  check(bl.list and bl.list[1] and bl.list[1].s == nil, "outpost: the list carries no codes (download on demand)")
  eq(#(ask(hub, cd, { type = "ob_bp_list", q = "cottage" }).list or {}), 1, "outpost: search by name")
  eq(#(ask(hub, cd, { type = "ob_bp_list", q = "WES" }).list or {}), 1, "outpost: search by author")
  eq(#(ask(hub, ca, { type = "ob_bp_list", mine = true, key = KA }).list or {}), 1, "outpost: MINE")
  local g = ask(hub, cd, { type = "ob_bp_get", code = p.code:lower() })
  eq(g.s, code, "outpost: download returns the share code")
  eq(g.author, "WES", "outpost: with its author")
  local top = ask(hub, cd, { type = "ob_bp_list", sort = "top" })
  eq(top.list and top.list[1] and top.list[1].code, p.code, "outpost: TOP sorts by downloads")
  eq(ask(hub, cd, { type = "ob_bp_del", key = KD, code = p.code }).reason, "owner", "outpost: only the author deletes")
  eq(ask(hub, ca, { type = "ob_bp_del", key = KA, code = p.code }).type, "ob_ok", "outpost: the author deletes")
  eq(ask(hub, cd, { type = "ob_bp_get", code = p.code }).reason, "gone", "outpost: a deleted blueprint is gone")
  for _, c in ipairs({ ca, cb, cd }) do ask(hub, c, { type = "ob_report", key = (c == ca and KA) or (c == cb and KB) or KD, kind = "bp", target = p2.code }) end
  eq(#(ask(hub, cd, { type = "ob_bp_list" }).list or {}), 0, "outpost: three reports hide a blueprint")
  -- admin
  local hubA = newHub({ admin = { key = "outpost-admin-key-1" } })
  local adm = Conn.test("127.0.0.1", clock)
  hubA:accept(adm)
  ask(hubA, adm, { type = "ob_me", key = KA })
  local ar = ask(hubA, adm, { type = "hub_admin", key = "wrong-key-xxxxx", cmd = "obhide", arg = idA })
  check(ar.ok == false, "outpost: admin obhide needs the key")
  ar = ask(hubA, adm, { type = "hub_admin", key = "outpost-admin-key-1", cmd = "obhide", arg = idA })
  check(ar.ok == true, "outpost: admin obhide")
  -- turned off
  local hub0 = newHub({ outpost = { enabled = false } })
  local c0 = Conn.test("10.5.0.9", clock)
  hub0:accept(c0)
  eq(ask(hub0, c0, { type = "ob_bases", room = "road_r10" }).reason, "off", "outpost: a hub with it off says so")
  -- the files: a real data dir round trip (index + blobs) when the self test has a temp folder
  if opts and opts.tmp then
    local dir = opts.tmp .. "/outpost_selftest"
    local o1 = OH.new({ dataDir = dir, now = function() return clock end })
    o1:message(nil, { type = "ob_me", key = KA, name = "FILE" })
    o1:message(nil, { type = "ob_base_put", key = KA, room = "road_r10", s = S1 })
    o1:save(true)
    local o2 = OH.new({ dataDir = dir, now = function() return clock end })
    local got = o2:message(nil, { type = "ob_bases", room = "road_r10" })
    eq(got.list and got.list[1] and got.list[1].s, S1, "outpost: the store survives a restart")
  end
end
