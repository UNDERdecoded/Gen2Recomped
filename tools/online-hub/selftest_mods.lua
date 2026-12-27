-- The Link Hub self test's MODS section   -- onlmods3
-- What the redeployed hub must do for modded / sister-version players
-- (onlmods1 + onlmods2), checked in-process with invented data only:
--   * mod sets: cosmetic mods (voxels, shaders, HUD) never change the link
--     fingerprint or the battle key; gameplay mods do; "offline-only" refused
--   * CLASSIC: Colosseum vs Colosseum+ share one battle key (original rules),
--     two + builds must match, another gameplay mod still keeps them apart
--   * roomShare: sister versions (Gold / Silver / Crystal, HG / SS, B / W ...)
--     are admitted to one world; an older build without roomShare still needs
--     the same map set; another family stays out
--   * the map sig: same id + same ground = the same place (players see each
--     other / can trade); same id + other ground = "too far"
--   * the hub's Colosseum packet check lets a + move number through, still
--     refuses an unknown disc move
--   require("selftest_mods")(check, eq, opts)   (selftest.lua runs it; loopback transport, a fake clock)
return function(check, eq, opts)
  local Version = require("src.core.Version")
  local Handshake = require("src.link.Handshake")
  local MS = require("src.online.ModSets")
  local RS = require("src.online.world.RoomShare")
  local Util = require("src.online.net.Util")
  local Transport = require("src.online.net.Transport")
  local WorldHost = require("src.online.world.WorldHost")
  local WorldClient = require("src.online.world.WorldClient")
  local Identity = require("src.online.world.Identity")

  -- ---------------------------------------------------------- mod sets
  local function game(manifests)
    return { data = { pokemon = {}, moves = {} }, save = { player = { name = "P" }, party = {}, options = {} },
             mods = { status = function() return { loaded = manifests or {} } end, content = {} } }
  end
  local VOX = { id = "EMERALD_3DS_VOXEL", version = "1.0", online = "cosmetic" }
  local GFX = { id = "some_voxels", version = "1.0", category = "GRAPHICS" } -- no "online" field
  local h0 = Handshake.hello(game(nil), "battle")
  local hV = Handshake.hello(game({ VOX }), "battle")
  local hG = Handshake.hello(game({ GFX }), "battle")
  eq(hV.fingerprint, h0.fingerprint, "mods: a cosmetic mod keeps the vanilla link fingerprint")
  eq(hG.fingerprint, h0.fingerprint, "mods: a GRAPHICS mod without an online field counts as cosmetic")
  eq(MS.battleKey(MS.fromHello(hV)), MS.battleKey(MS.fromHello(h0)), "mods: cosmetic -> same battle key as vanilla")
  local okVB = MS.battleCompatible(h0, hV)
  eq(okVB, true, "mods: vanilla and a voxel-mod player may battle")
  local stats = { modset = { v = 1, list = { { id = "stat_editor", version = "1", hash = "h" } } } }
  eq((MS.battleCompatible(h0, stats)), false, "mods: a gameplay mod keeps the battle apart")
  eq((MS.classOf({ id = "x", online = "offline-only" }, nil)), "offline", "mods: an offline-only manifest stays offline")
  eq((MS.classOf({ id = "x", online = "cosmetic" }, nil)), "cosmetic", "mods: online = cosmetic is honoured")

  -- ---------------------------------------------------------- CLASSIC Colosseum+ battle key
  do
    local okC, Compat = pcall(require, "src.colosseum.online.ColoCompat")
    local okP, P9 = pcall(require, "src.colosseum.online.ColoPlus9")
    check(okC and okP, "classic: Colosseum modules load")
    if okC and okP then
      local keep = P9._forceDir
      P9._forceDir = false
      local van = Compat.hello("WES")
      P9._forceDir = "colosseum_plus/slot1"
      local plus = Compat.hello("RUI")
      P9._forceDir = keep
      local okB, classic = MS.battleCompatible(van, plus)
      eq(okB, true, "classic: Colosseum vs Colosseum+ may battle")
      eq(classic, true, "classic: ...under the original rules")
      eq(MS.battleKey(MS.fromHello(plus)), MS.battleKey(MS.fromHello(van)), "classic: one battle key (mk) for C and C+")
      local plusOther = { modset = { v = 1, list = { { id = "colosseum_plus", version = "other", hash = "x" } } } }
      eq((MS.battleCompatible(plus, plusOther)), false, "classic: two + players need the same + build")
      local mixed = { modset = { v = 1, list = { { id = "colosseum_plus", version = Version.engine, hash = "q" }, { id = "stat_editor", version = "1", hash = "h" } } } }
      eq((MS.battleCompatible(van, mixed)), false, "classic: + plus another gameplay mod stays apart")
      local _, _, pair = Handshake.checkCompat(van, plus)
      check(pair and pair.modClassic and not pair.modMismatch, "classic: the handshake pairs them as modClassic")
    end
    local okL, Link = pcall(require, "src.colosseum.online.ColoLink")
    if okL then
      local data = { moves = { [1] = true } }
      check(Link.onlyPlusMovesMissing({ wire = "colo1", sp = 25, lv = 5, mv = { 1, 0x200 } }, data), "classic: the hub lets a + move number through")
      check(not Link.onlyPlusMovesMissing({ wire = "colo1", sp = 25, lv = 5, mv = { 1, 999 } }, data), "classic: an unknown disc move is still refused")
    end
  end

  -- ---------------------------------------------------------- randomizer seeds (onlmods3: the hub refuses a trade / battle between other seeds)
  do
    local okS, SC = pcall(require, "src.runmodes.SeedCode")
    check(okS, "seeds: SeedCode is deployed")
    if okS then
      local a = SC.linkSig({ seed = 1, random = { learnsets = true } })
      check(a ~= nil and SC.linkOk({ runSig = a }, { runSig = a }), "seeds: same seed code links")
      eq(select(2, SC.linkOk({ runSig = a }, {})), "seed differs", "seeds: randomizer data vs vanilla -> seed differs")
      eq(SC.linkSig({ seed = 1, randomWild = true }), nil, "seeds: a wild-only randomizer links like vanilla")
    end
  end

  -- ---------------------------------------------------------- the map sig
  local town = { id = "TOWN", width = 10, height = 9, tileset = "johto", blocks = { 1, 2, 3 } }
  local townEdit = { id = "TOWN", width = 10, height = 9, tileset = "johto", blocks = { 1, 2, 4 } }
  local townNew = { id = "TOWN", width = 12, height = 9, tileset = "johto", blocks = { 1, 2, 3 } }
  local SIG = RS.sig(town)
  check(type(SIG) == "string" and #SIG == 6, "map sig: 6 hex digits")
  eq(RS.sig(townEdit), SIG, "map sig: a block edit is the same ground (Gold vs Crystal towns)")
  check(RS.sig(townNew) ~= SIG, "map sig: a rebuilt map is another place")
  check(RS.same(RS.tag("TOWN", town), "TOWN"), "map sig: an older build's bare id still matches")
  check(not RS.same(RS.tag("TOWN", town), RS.tag("TOWN", townNew)), "map sig: same id, other ground -> not the same place")
  eq(RS.base("M1_out"), "M1_out", "map sig: Colosseum rooms carry none")

  -- ---------------------------------------------------------- roomShare family admission (a world on loopback)
  local now = 9100
  local keepClock = Util.clock
  Util.clock = function() return now end
  local clock = function() return now end
  local function wh(over)
    local h = { type = "hello", protocol = Version.linkProtocol or 3, engineVersion = Version.engine,
                apiVersion = Version.modApi, fingerprint = "fp-g", battleFingerprint = "bf",
                gen = 2, game = "gold", family = "gsc", wire = { mon = 3 }, mods = {},
                features = { "trade", "battle", "world" }, mapSet = "maps-gold", roomShare = RS.VERSION or 1,
                modset = { v = 1, key = "", list = {}, cosmetic = 0 } }
    for k, x in pairs(over or {}) do h[k] = x end
    if h.roomShare == false then h.roomShare = nil end
    return h
  end
  local ok, err = pcall(function()
    local ends = Transport.loopbackHub(6, { receiveEvents = false })
    local host = WorldHost.new({ transport = ends[1], world = { id = "gsc", name = "SELFTEST GSC", cap = 16, public = true },
                                 hello = wh(), clock = clock, connector = false, serverCap = true })
    local where = "NEW_BARK_TOWN~" .. SIG
    local function mk(k, name, over)
      return WorldClient.new({ net = ends[k]:channelFor(1), clock = clock, name = name, tid = 300 + k,
                               look = { walk = "SPRITE_HERO" }, pos = { m = where, x = k, y = 5, f = "down", mv = "walk" },
                               hello = function() return wh(over) end,
                               identity = function() return Identity.hash(name):sub(1, 32) end })
    end
    local gold = mk(2, "ST_GOLD")
    local crys = mk(3, "ST_CRYS", { game = "crystal", mapSet = "maps-crystal", fingerprint = "fp-c" })
    local oldc = mk(4, "ST_OLDC", { game = "crystal", mapSet = "maps-crystal", roomShare = false })
    local red = mk(5, "ST_RED", { game = "red", family = "rby", gen = 1, mapSet = "maps-red" })
    local vox = mk(6, "ST_VOX", { mods = { { id = "DRAMATIC_SHAPE", version = "1", online = "cosmetic" } },
                                  modset = { v = 1, key = "", list = {}, cosmetic = 1 } })
    local all = { gold, crys, oldc, red, vox }
    local function pump(n) for _ = 1, n or 8 do for _, c in ipairs(all) do c:update() end host:update() end end
    pump(12)
    eq(gold.state, "in", "roomShare: Gold joins the G/S/C world")
    eq(crys.state, "in", "roomShare: Crystal (another map set, same family) is admitted")
    eq(oldc.state, "closed", "roomShare: an older build without roomShare still needs the same map set")
    eq(red.state, "closed", "roomShare: another family (Red) stays out")
    eq(vox.state, "in", "roomShare: a cosmetic-mod player is in the same world")
    local function posOf(viewer, c) local m = viewer.members[c.you] return m and m.pos and m.pos.m end
    check(RS.same(posOf(gold, crys), where), "roomShare: Gold sees Crystal on the shared map")
    check(RS.same(posOf(gold, vox), where), "roomShare: the vanilla player sees the voxel-mod player")
    -- trade on the shared map opens; same id but other ground is "too far"
    local function ask(a, b, mode)
      now = now + 10
      a:invite(b.you, mode)
      pump()
      local inv, refused
      for _, ev in ipairs(b:events()) do if ev.kind == "invite" then inv = ev end end
      for _, ev in ipairs(a:events()) do if ev.kind == "answer" and not ev.ok then refused = ev.reason end end
      if not inv then return false, refused end
      b:answer(inv.iid, true)
      pump()
      local ch
      for _, ev in ipairs(a:events()) do if ev.kind == "session" then ch = ev.channel end end
      for _, ev in ipairs(b:events()) do if ev.kind == "session" and ev.channel then ev.channel:close() end end
      if ch then ch:close() end
      pump()
      return ch ~= nil, refused
    end
    eq((ask(gold, crys, "trade")), true, "roomShare: a Gold <-> Crystal trade opens on a shared map")
    eq((ask(vox, gold, "battle")), true, "roomShare: voxel-mod <-> vanilla battle opens")
    now = now + 1
    crys:setPosition({ m = "NEW_BARK_TOWN~ffffff", x = 4, y = 5, f = "up", mv = "walk", d = 16 })
    pump()
    local okT, why = ask(gold, crys, "trade")
    eq(okT, false, "map sig: same id, other ground -> no trade")
    eq(why, "too far", "map sig: ...reason 'too far'")
    for _, c in ipairs(all) do pcall(function() c:close() end) end
    pcall(function() host:close() end)
  end)
  Util.clock = keepClock
  check(ok, "roomShare world ran: " .. tostring(err))

  -- ---------------------------------------------------------- onlmods4: the GTS per sister family + randomizer data
  local okG, errG = pcall(function()
    local Json = require("src.link.Json")
    local GtsService = require("src.online.gts.GtsService")
    local GtsStore = require("src.online.gts.GtsStore")
    local function call(svc, key, msg) local r = svc:handle(key, Json.decode(Json.encode(msg))); return r[1] and r[1].msg end
    local function hi(svc, key, game, extra)
      local m = { type = "gts_hello", player = "player-" .. key, name = key:upper(), game = game, tid = 3 }
      for k, v in pairs(extra or {}) do m[k] = v end
      return call(svc, key, m)
    end
    local function mon(gen, dex, form) return { wire = 3, gen = gen, dex = dex, species = dex, form = form, level = 12,
                                                moves = { { id = "TACKLE", pp = 35 } }, gender = "female" } end
    local g2 = GtsService.new{ store = GtsStore.new(GtsStore.memoryFs()), pools = { "gsc" } }
    hi(g2, "go", "gold"); hi(g2, "cr", "crystal")
    local d = call(g2, "go", { type = "gts_deposit", token = "tok-st-go", mon = mon(2, 158), want = { dex = 161 } })
    eq(#call(g2, "cr", { type = "gts_search", dex = 158 }).items, 1, "GTS: Crystal finds Gold's deposit (one G/S/C pool)")
    local g4 = GtsService.new{ store = GtsStore.new(GtsStore.memoryFs()), pools = { "dppt" } }
    hi(g4, "pt", "platinum"); hi(g4, "di", "diamond")
    call(g4, "pt", { type = "gts_deposit", token = "tok-st-pt", mon = mon(4, 492, 1), want = { dex = 25 } })
    eq(#call(g4, "di", { type = "gts_search", dex = 492 }).items, 0, "GTS: SHAYMIN SKY FORME hidden from Diamond")
    local g5 = GtsService.new{ store = GtsStore.new(GtsStore.memoryFs()), pools = { "bw" } }
    hi(g5, "ba", "black", { runSig = "0a0b0c0d" }); hi(g5, "wb", "white", { runSig = "11223344" })
    local d5 = call(g5, "ba", { type = "gts_deposit", token = "tok-st-ba", mon = mon(5, 495), want = { dex = 498 } })
    eq(#call(g5, "wb", { type = "gts_search", dex = 495 }).items, 0, "GTS: another randomizer seed's deposit is hidden")
    eq(call(g5, "wb", { type = "gts_offer", token = "tok-st-wb", id = d5.id, mon = mon(5, 498) }).code, "seed", "GTS: ...its offer refused (seed)")
    check(d and d.type == "gts_deposited", "GTS: deposits work")
  end)
  check(okG, "GTS family / seed section ran: " .. tostring(errG))

  -- ---------------------------------------------------------- onlmods5: SHOW MY LOCATION off
  -- a hub world tells only players on the same map where a hidden member is;
  -- the accounts layer keeps no place for a presence with loc=false
  local okL, errL = pcall(function()
    local P = require("src.online.world.WorldProtocol")
    local lnow = 9500
    local keepC = Util.clock
    Util.clock = function() return lnow end
    local lclock = function() return lnow end
    local ends = Transport.loopbackHub(4, { receiveEvents = false })
    local host = WorldHost.new({ transport = ends[1], world = { id = "loc", name = "SELFTEST LOC", cap = 8, public = true },
                                 hello = wh(), clock = lclock, connector = false, serverCap = true })
    local function mk(k, name, m, hide)
      return WorldClient.new({ net = ends[k]:channelFor(1), clock = lclock, name = name, tid = 500 + k,
                               look = { walk = "SPRITE_HERO" }, pos = { m = m, x = k, y = 5, f = "down", mv = "walk" },
                               hello = function() return wh() end, noloc = hide,
                               identity = function() return Identity.hash(name):sub(1, 32) end })
    end
    local hid = mk(2, "ST_HIDE", "AZALEA_TOWN", true)
    local near = mk(3, "ST_NEAR", "AZALEA_TOWN", false)
    local far = mk(4, "ST_FAR", "GOLDENROD_CITY", false)
    local all = { hid, near, far }
    local function pump(n) for _ = 1, n or 8 do for _, c in ipairs(all) do c:update() end host:update() end end
    pump(12)
    local function mapOf(viewer, c) local m = viewer.members[c.you] return m and m.pos and m.pos.m end
    eq(mapOf(near, hid), "AZALEA_TOWN", "location: a player on the same map sees the hidden player (walks together)")
    eq(mapOf(far, hid), P.HIDDEN_MAP, "location: a player elsewhere is not told the hidden player's map")
    eq(mapOf(hid, far), "GOLDENROD_CITY", "location: the hidden player still sees the others' places")
    lnow = lnow + 1
    hid:setPosition({ m = "ROUTE_33", x = 1, y = 1, f = "up", mv = "walk", d = 16 })
    pump()
    eq(mapOf(near, hid), P.HIDDEN_MAP, "location: moving away, the old map's players lose the place (ghost goes)")
    eq(mapOf(far, hid), P.HIDDEN_MAP, "location: ...and nobody else learns the new one")
    lnow = lnow + 1
    far:setPosition({ m = "ROUTE_33", x = 2, y = 1, f = "up", mv = "walk", d = 16 })
    pump()
    eq(mapOf(far, hid), "ROUTE_33", "location: arriving on the hidden player's map shows them")
    lnow = lnow + 1
    far:setPosition({ m = "GOLDENROD_CITY", x = 2, y = 1, f = "up", mv = "walk", d = 16 })
    pump()
    eq(mapOf(far, hid), P.HIDDEN_MAP, "location: leaving it again hides them again")
    hid.opts.noloc = false
    lnow = lnow + 1
    hid:setPosition({ m = "ROUTE_33", x = 1, y = 2, f = "up", mv = "walk", d = 16 })
    pump()
    eq(mapOf(far, hid), "ROUTE_33", "location: turned back ON -> everyone sees the place again")
    for _, c in ipairs(all) do pcall(function() c:close() end) end
    pcall(function() host:close() end)
    Util.clock = keepC
  end)
  check(okL, "SHOW MY LOCATION world section ran: " .. tostring(errL))
  local okF, errF = pcall(function()
    local Config = require("src.online.hub.Config")
    local Conn = require("src.online.hub.Conn")
    local Hub = require("src.online.hub.Hub")
    local Log = require("src.online.hub.Log")
    local AH = require("src.online.hub.AccountHub")
    local hclock = 3500000
    local hub = Hub.new(assert(Config.load(nil, {})), { log = Log.new({ file = false, stdout = false }), now = function() return hclock end,
                                                        memory = true, noTcp = true, noListen = true })
    assert(hub:start())
    hub.accounts.now = function() return hclock end
    local keepSlow = AH.SLOW_PER_SECOND
    AH.SLOW_PER_SECOND = 100000
    local n = 0
    local function ask(msg)
      n = n + 1
      local c = Conn.test("10.9." .. math.floor(n / 200) .. "." .. (n % 200 + 1), hclock)
      hub:accept(c) hub:message(c, msg)
      local out = c:take()
      hub:closed(c)
      return out[#out] or {}
    end
    local accs = {}
    for _, name in ipairs({ "Loc_Hide", "Loc_Pal" }) do
      local r = ask({ type = "acct_claim", name = name, label = "selftest" })
      accs[name] = r.type == "acct_created" and { id = r.account.id, key = r.key } or nil
    end
    local A, B = accs.Loc_Hide, accs.Loc_Pal
    local function as(a, msg) msg.account, msg.key = a.id, a.key return ask(msg) end
    as(A, { type = "acct_friend_add", name = "Loc_Pal" })
    as(B, { type = "acct_friend_answer", name = "Loc_Hide", accept = true })
    local function seen()
      local r = as(B, { type = "acct_friends", presence = { game = "Gold" } })
      for _, e in ipairs(r.list or {}) do if e.name == "Loc_Hide" then return e end end
    end
    as(A, { type = "acct_friends", presence = { game = "Gold", world = "Gold - Azalea Town" } })
    eq((seen() or {}).world, "Gold - Azalea Town", "location: friends see the place by default")
    as(A, { type = "acct_friends", presence = { game = "Gold", world = "Gold - Azalea Town", loc = false } })
    local e = seen() or {}
    eq(e.world, nil, "location: loc=false -> the hub drops the place even if a client sends one")
    eq(e.game, "Gold", "location: ...the game still shows")
    AH.SLOW_PER_SECOND = keepSlow
    pcall(function() hub:stop() end)
  end)
  check(okF, "SHOW MY LOCATION accounts section ran: " .. tostring(errF))
end
