-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-GEMS-3 (-- cpgems3): THE WEATHER STONES + the charms' look (round 3 of GemCrafts). USER 2026-12-26
-- (verbatim): "Add all of this for the gem cutter explain it's only taking a small piece and you can keep the stone so
-- they're still usable" + "Jirachi and celebi still need the gems for other features". GLOBAL RULE (as GemCrafts / 2): a gem
-- is NEVER used up - nothing here clears lgem.<lq> / items.has_gem_*; a stone only borrows the gem's light and hands the gem
-- straight back, whole and still usable.
--   4. THE WEATHER STONES (quest gstone, SIDE; SEFA's P*DA mail after the credits once Wes holds a gem, or the first stone
--      he touches): seven old standing stones at road stops, each with a hollow shaped for ONE legendary's gem. Set the gem
--      and the stone keeps its light (var gstone.on_<id>): that stretch of road takes the legendary's weather / hour until
--      Wes lifts it again (reversible, any time). The weather is real (WeatherZones2: field look + battles start in it + the
--      zone's own wild table) and it opens a HIDDEN SPOT that is not there otherwise (the flooded wash, the dry riverbed,
--      the frozen lake...). KYOGRE = rain, GROUDON = harsh sun, ZAPDOS = thunderstorm, ARTICUNO = hail, HO-OH = dawn,
--      CELEBI = the night hours, JIRACHI = clear skies (it stills the Rainwood's endless rain round its stone).
--      THE CALM (GemCrafts2, the weather families' panel) stills every zone, the stones' too - the stone says so.
--   Icons: the eighteen CHARMS + the HEART CREST get their own turning icons in the bag (M.bagIcon - GemView's gem sheet, cut
--      small in a gold setting on a cord; the crest = every gem in a ring round a heart of light).
--   Close-up: when a charm is made (HOSK's wheel, the altar) the camera comes in close on it, held up turning (M.closeUp).
-- Hooks (one "-- cpgems3" line each): LegendGems.apply (M.apply), GemCrafts2.tick (M.tick), GemView.bagIcon (M.bagIcon),
-- GemCrafts.cutterTalk / pedTalk (M.closeUp). Original code and words; no disc data (gem models = data/models/library_cphome2).

local M = {}
M.OFF = false
M.stats = { applied = 0, stones = 0, woke = 0, lifted = 0, zoneHits = 0, cleared = 0, light = 0, gemShown = 0, finds = 0, icons = 0, closeUps = 0, err = nil }

local LG = require("src.colosseum.plus.legends.LegendGems")

M.NS = "gstone"
-- (first real-app look: the relic forest's mossy rocks read as green crates on the desert roads - bronze fire bowls instead)
M.PIECE = { { "beastlands.standing_a", 0, 0, 0, 0.62 }, { "statues.brazier", 26, -6, 0, 0.8 }, { "statues.brazier", -26, -6, 0, 0.8 } }
M.TRIG = 22           -- u half-size of the stone's A-press box
M.GEM_Y = 34          -- u over the ground: the gem floating in the stone's hollow while set
M.EDGE, M.CORE = 1.15, 0.8
M.LIGHT_SMOOTH = 0.6  -- / s: the hour eases in / out round a dawn / night stone

-- the seven stones (ROAD units: x across, z along). kind: a WeatherZones2 KIND (rain / heat / hail; storm = heavy rain),
-- "clear" (no weather zone answers inside), "dawn" / "night" (the road's light held at that hour). find = the hidden spot it
-- opens (disc item numbers).
M.STONES = {
  { id = "tide", lq = "lq05", road = "plus:road_r3", x = -610, z = 7440, kind = "rain", title = "THE TIDE STONE'S RAIN",
    zone = { x = -300, z = 8700, rx = 1500, rz = 1600 }, wild = { day = "weather2.rainwood_day", night = "weather2.rainwood_night" }, -- (the next road's rain band)
    find = { x = -20, z = 9650, item = 97, n = 1 }, place = "the Dust Road's dry wash" },          -- WATER STONE, washed out of the bank
  { id = "magma", lq = "lq04", road = "plus:road_r5", x = -360, z = 15050, kind = "heat", title = "THE MAGMA STONE'S SUN",
    zone = { x = -600, z = 15500, rx = 1300, rz = 1300 }, wild = { day = "weather2.ember_day", night = "weather2.ember_night" },
    find = { x = -200, z = 14950, item = 95, n = 1 }, place = "the Tobin Rapids" },                -- FIRE STONE, on the dried valley floor (was -560,15420: up the bank, ~140 u over the stone)
  { id = "storm", lq = "lq02", road = "plus:road_r8", x = -320, z = 6650, kind = "rain", heavy = true, title = "THE STORM STONE'S THUNDERHEAD",
    zone = { x = -350, z = 6400, rx = 1400, rz = 1400 }, wild = { day = "weather2.tobin_rain", night = "weather2.tobin_rain" },
    find = { x = -600, z = 6300, item = 96, n = 1 }, place = "the Tower Road's bus stop" },        -- THUNDERSTONE, in a lightning-split rock
  { id = "rime", lq = "lq01", road = "plus:ice_road", x = -1060, z = 8900, kind = "hail", -- (was -1300,8800: out on the lake's ice - now on its east shore) title = "THE RIME STONE'S HAILSTORM",
    zone = { x = -1600, z = 9020, rx = 1200, rz = 1200 }, wild = { day = "weather2.hailfield", night = "weather2.hailfield" },
    find = { x = -1650, z = 9100, item = 212, n = 1 }, place = "Glasswater" },                     -- NEVERMELTICE, out on the thickened ice
  { id = "dawn", lq = "lq16", road = "plus:road_r5", x = -900, z = 21300, kind = "dawn", minute = 390, title = "THE RAINBOW STONE'S DAWN",
    zone = { x = -1144, z = 21500, rx = 1100, rz = 1100 },
    find = { x = -1000, z = 21700, item = 93, n = 1 }, place = "the Foothill Spring" },            -- SUN STONE, in the first light
  { id = "hours", lq = "lq15", road = "plus:road_r4", x = 900, z = 15750, kind = "night", minute = 0, title = "THE TIME STONE'S NIGHT",
    zone = { x = 600, z = 15500, rx = 1100, rz = 1100 },
    find = { x = 350, z = 15300, item = 94, n = 1 }, place = "the Old Well Oasis" },               -- MOON STONE, under the starlit palms
  { id = "wish", lq = "lq13", road = "plus:road_r4", x = -150, z = 20300, kind = "clear", title = "THE WISH STONE'S CLEAR SKY",
    zone = { x = 300, z = 20400, rx = 1300, rz = 1300 },
    find = { x = 250, z = 20650, item = 109, n = 1 }, place = "the Rainwood" },                    -- STAR PIECE, where the rain never let anyone look
}
M.BY_ID, M.BY_ROAD = {}, {}
for _, s in ipairs(M.STONES) do
  M.BY_ID[s.id] = s
  M.BY_ROAD[s.road] = M.BY_ROAD[s.road] or {}
  table.insert(M.BY_ROAD[s.road], s)
  -- the zone record WeatherZones2 answers with (its KIND / title / wild / heavy, permanent while set)
  s.zrec = { id = "gstone_" .. s.id, kind = s.kind, title = s.title, x = s.zone.x, z = s.zone.z, rx = s.zone.rx, rz = s.zone.rz,
    edge = M.EDGE, core = M.CORE, mode = "always", heavy = s.heavy, wild = s.wild, gstone = s.id }
end

local function fl(store, k) local ok, v = pcall(store.flag, store, k); return ok and v and true or false end
local function set(store, k, v) store:setFlag(k, v); store.dirty = true end
local function storeOf() local GC = package.loaded["src.colosseum.plus.legends.GemCrafts"]; return GC and GC.session and GC.session.store end

function M.findId(s) return "gstone_" .. s.id end
function M.on(store, id) return store ~= nil and store:var("gstone.on_" .. id) == true end
function M.weatherKind(s) return s.kind == "rain" or s.kind == "heat" or s.kind == "hail" end
-- the CALM (GemCrafts2) holds every sky still
local function calm(store)
  local G2 = package.loaded["src.colosseum.plus.legends.GemCrafts2"]
  return G2 and not G2.OFF and G2.calm and G2.calm(store) or false
end

-- pure: a stone's share at a road point (0 outside its zone's edge .. 1 inside its core)
function M.share(s, lx, lz)
  local dx, dz = (lx - s.zone.x) / s.zone.rx, (lz - s.zone.z) / s.zone.rz
  local e = math.sqrt(dx * dx + dz * dz)
  local t = (e - M.EDGE) / (M.CORE - M.EDGE)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t), e
end

-- the set stone of a road at a point -> stone, k (onFn(id) -> bool)
function M.stoneAt(room, lx, lz, onFn, pred)
  local best, bk = nil, 0
  for _, s in ipairs(M.BY_ROAD[room] or {}) do
    if (not pred or pred(s)) and onFn(s.id) then
      local k = M.share(s, lx, lz)
      if k > bk then best, bk = s, k end
    end
  end
  return best, bk
end

-- pure: the hour round a dawn / night stone: minute eased toward the stone's minute by k (the short way round the clock)
function M.blendMinute(minute, target, k)
  local d = ((target - minute + 720) % 1440) - 720
  return (minute + d * k) % 1440
end

-- ---- the weather (WeatherZones2.at / .room wrapped once) ------------------------------------------------------------------
function M.installZones()
  local ok, Z = pcall(require, "src.colosseum.plus.weather.WeatherZones2")
  if not ok or type(Z) ~= "table" or Z._cpgems3 then return end
  Z._cpgems3 = true
  local at0 = Z.at
  Z.at = function(roomName, lx, lz, ...)
    local zone, k, e, rec = at0(roomName, lx, lz, ...)
    if M.OFF or not M.BY_ROAD[roomName] or type(lx) ~= "number" or type(lz) ~= "number" then return zone, k, e, rec end
    local store = storeOf()
    if not store or calm(store) then return zone, k, e, rec end
    local onFn = function(id) return M.on(store, id) end
    -- a weather stone set here wins where its sky is at least as strong as the road's own
    local s, sk = M.stoneAt(roomName, lx, lz, onFn, M.weatherKind)
    if s and sk > 0 and sk >= (k or 0) then M.stats.zoneHits = M.stats.zoneHits + 1; return s.zrec, sk, select(2, M.share(s, lx, lz)), nil end
    -- JIRACHI's clear sky: no zone answers inside its core (fades at the edge)
    local c, ck = M.stoneAt(roomName, lx, lz, onFn, function(x) return x.kind == "clear" end)
    if c and ck > 0 and zone then
      M.stats.cleared = M.stats.cleared + 1
      local left = (k or 0) * (1 - ck)
      if left <= 0.02 then return nil, 0 end
      return zone, left, e, rec
    end
    return zone, k, e, rec
  end
end

-- ---- the hour (RoadPatch.lightAt wrapped once: the minute eased toward a set dawn / night stone's) ---------------------------
M.lightK, M.lightMin, M._lightWant = 0, nil, 0
function M.installLight()
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  if not RP or type(RP.lightAt) ~= "function" or RP._cpgems3 == RP.lightAt then return end
  local o = RP.lightAt
  local w = function(minute, ...)
    if not M.OFF and M.lightK > 0.001 and M.lightMin and type(minute) == "number" then
      M.stats.light = M.stats.light + 1
      return o(M.blendMinute(minute, M.lightMin, M.lightK), ...)
    end
    return o(minute, ...)
  end
  RP.lightAt = w
  RP._cpgems3 = w
end

-- ---- the hidden spots: only there while their stone is set (the find row's `item` comes and goes; the road's world copy
-- is rebuilt when it changes) -------------------------------------------------------------------------------------------------
function M.syncFinds(store, def)
  if not (def and def.finds) then return 0 end
  local changed = 0
  for _, e in ipairs(def.finds) do
    local s = e.gstone and M.BY_ID[e.gstone]
    if s then
      local want = M.on(store, s.id) and s.find.item or nil
      if e.item ~= want then e.item = want; changed = changed + 1 end
    end
  end
  if changed > 0 then def._plusWorld = nil end
  return changed
end

-- ---- content load (LegendGems.apply's "-- cpgems3" line): the stones on their roads + the real talks ------------------------
local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end
function M.apply(c)
  if M.OFF or type(c) ~= "table" or type(c.rooms) ~= "table" then return false end
  M.installZones()
  -- cpqmem1 (round 2): "placed" is per room record (weak keys), not a flag on the module's STONES spec: each HEART OF ORRE
  -- launch loads a NEW content catalog, so a relaunch in the same run got no stones / triggers / finds, and the spec's
  -- s._placed = room kept the FIRST launch's whole catalog (~57 MB) for good. Switch: CPQMEM1=0 = the old flag.
  local perRoom = M.PLACED_PER_ROOM ~= false and os.getenv("CPQMEM1") ~= "0"
  if perRoom and not M._placedIn then M._placedIn = setmetatable({}, { __mode = "k" }) end
  for _, s in ipairs(M.STONES) do
    local room = c.rooms[s.road]
    local seg = room and room.segment
    local done = (perRoom and room and M._placedIn[room] and M._placedIn[room][s.id]) or (not perRoom and s._placed) -- cpqmem1
    if type(seg) == "table" and not done then
      seg.decor = seg.decor or {}
      seg.decor.place = seg.decor.place or {}
      for _, p in ipairs(M.PIECE) do
        seg.decor.place[#seg.decor.place + 1] = { p[1], s.x + p[2], s.z + p[3], p[4], p[5], gstone = s.id }
      end
      room.triggers = room.triggers or {}
      if not byId(room.triggers, "gstone_" .. s.id) then
        room.triggers[#room.triggers + 1] = { id = "gstone_" .. s.id, x = s.x, y = 0, z = s.z, w = M.TRIG, d = M.TRIG, h = 4000,
          script = M.NS .. ".stone_" .. s.id, uxHint = { icon = "clue" }, gstone = s.id }
      end
      room.finds = room.finds or {}
      if not byId(room.finds, M.findId(s)) then
        room.finds[#room.finds + 1] = { id = M.findId(s), x = s.find.x, z = s.find.z, item = s.find.item, n = s.find.n or 1, hidden = true, gstone = s.id }
      end
      if perRoom then M._placedIn[room] = M._placedIn[room] or {}; M._placedIn[room][s.id] = true else s._placed = room end -- cpqmem1
      M.stats.stones = M.stats.stones + 1
    end
  end
  local q = c.quests and c.quests[M.NS]
  if q and q.scripts and not q._cpgems3 then
    q._cpgems3 = true
    for _, s in ipairs(M.STONES) do
      local id = s.id
      q.scripts["stone_" .. id] = function(p) local ok, err = pcall(M.stoneTalk, p, id); if not ok then M.stats.err = tostring(err); error(err, 0) end end
    end
  end
  M.stats.applied = M.stats.applied + 1
  return true
end

-- ---- the stone's talk ------------------------------------------------------------------------------------------------------
function M.wokeCount(store)
  local n = 0
  for _, s in ipairs(M.STONES) do if fl(store, "gstone.woke_" .. s.id) then n = n + 1 end end
  return n
end
function M.setOn(store, id, on)
  store:setVar("gstone.on_" .. id, on and true or false); store.dirty = true
  if on then
    set(store, "gstone.woke_" .. id, true)
    set(store, "gstone.woke1", true)
    M.stats.woke = M.stats.woke + 1
    if M.wokeCount(store) >= #M.STONES then set(store, "gstone.all", true) end
  else
    M.stats.lifted = M.stats.lifted + 1
  end
  M.checkDone(store)
end
function M.checkDone(store)
  if fl(store, "gstone.all") and fl(store, "gstone.found1") and store:quest(M.NS) ~= "done" then pcall(store.setQuest, store, M.NS, "done") end
end

function M.stoneTalk(p, id)
  local GC = package.loaded["src.colosseum.plus.legends.GemCrafts"]
  local s0 = GC and GC.session
  local store = s0 and s0.store
  local s = M.BY_ID[id]
  local g = s and LG.BY_LQ[s.lq]
  if not (store and s and g) then return end
  local v = { gem = g.gem, mon = g.name, place = s.place, sky = s.title }
  p.speaker(nil)
  if not LG.hasGem(store, s.lq) then
    p.say(M.NS .. ".hollow_" .. id, v)
    p.say(M.NS .. ".need", v)
    return
  end
  if store:quest(M.NS) == nil then pcall(store.setQuest, store, M.NS, "active") end
  if M.on(store, id) then
    p.say(M.NS .. ".is_on_" .. id, v)
    if calm(store) and M.weatherKind(s) then p.say(M.NS .. ".calm_holds", v) end
    if p.yesno(M.NS .. ".ask_off", v) then
      M.setOn(store, id, false)
      p.say(M.NS .. ".lifted", v)
    end
    return
  end
  p.say(M.NS .. ".hollow_" .. id, v)
  if not p.yesno(M.NS .. ".ask_on", v) then p.say(M.NS .. ".later", v); return end
  p.lock()
  M.setOn(store, id, true)
  if p.sound then pcall(p.sound, 0x3CA) end
  if p.sceneShake then pcall(p.sceneShake, 0.2, 0.5) end
  p.wait(0.5)
  p.say(M.NS .. ".woke_" .. id, v)
  p.say(M.NS .. ".kept", v)
  if calm(store) and M.weatherKind(s) then p.say(M.NS .. ".calm_holds", v) end
  if fl(store, "gstone.all") and not fl(store, "gstone.all_said") then set(store, "gstone.all_said", true); p.say(M.NS .. ".all_woke", v) end
  p.unlock()
end

-- ---- per frame (GemCrafts2.tick's "-- cpgems3" line) -------------------------------------------------------------------------
local function roadState(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and f and st.f == f and st.isSegment and st.frame then return st end
  return nil
end

function M.tickGems(session, f, st, room)
  local store = session.store
  M._gems = M._gems or {}
  local G = M._gems
  -- drop the floating gems of another field / road visit
  if G.f ~= f or G.rec ~= f.rec then
    for _, a in pairs(G.list or {}) do for i, b in ipairs(G.f and G.f.npcs or {}) do if b == a then table.remove(G.f.npcs, i); break end end end
    G.f, G.rec, G.list, G.failed = f, f.rec, {}, {}
  end
  for _, s in ipairs(M.BY_ROAD[room] or {}) do
    local a = G.list[s.id]
    local want = M.on(store, s.id)
    if want and not a and not G.failed[s.id] and st then
      local okV, GV = pcall(require, "src.colosseum.plus.legends.GemView")
      local MI = require("src.colosseum.plus.PlusModelImport")
      local ok, m = pcall(MI.fieldModel, f, okV and GV.modelId(GV.KEY[s.lq]) or "", session.watcher and session.watcher.content)
      if ok and m and m.mesh and okV then
        local wx, wz = st.frame:toWorld(s.x, s.z)
        local y = (st.decorHeight and st.decorHeight(wx, wz)) or (st.coll and st.coll:sample(wx, wz)) or 0
        a = GV.actor(m, wx, y + M.GEM_Y, wz, GV.INDEX[s.lq], 1.1, GV.SCALE * 0.8, true)
        a.cpgems3 = s.id
        f.npcs = f.npcs or {}
        f.npcs[#f.npcs + 1] = a
        G.list[s.id] = a
        M.stats.gemShown = M.stats.gemShown + 1
      else
        G.failed[s.id] = true
      end
    elseif a and not want then
      for i, b in ipairs(f.npcs or {}) do if b == a then table.remove(f.npcs, i); break end end
      G.list[s.id] = nil
    end
  end
end

function M.tick(session, f, dt)
  if M.OFF or not (session and session.store) then return end
  local store = session.store
  M.installZones()
  M.installLight()
  if not (f and f.rec) then return end
  local room = f.rec.name
  local list = M.BY_ROAD[room]
  local st = list and roadState(f)
  local want, wantMin = 0, nil
  if list then
    -- the room def (not the world copy): content's own table
    local c = session.watcher and session.watcher.content
    local rdef = c and c.rooms and c.rooms[room]
    if rdef then M.syncFinds(store, rdef) end
    -- a stone's find taken
    if not fl(store, "gstone.found1") then
      for _, s in ipairs(list) do
        local okT, taken = pcall(function() return store:flag(require("src.colosseum.plus.road.RoadFinds").flag(M.findId(s))) end)
        if okT and taken then set(store, "gstone.found1", true); M.stats.finds = M.stats.finds + 1; M.checkDone(store) end
      end
    end
    pcall(M.tickGems, session, f, st, room)
    -- the hour round a set dawn / night stone
    if st and f.player then
      local riding = st.mode == "ride"
      local okL, lx, lz = pcall(st.frame.toLocal, st.frame, riding and st.x or f.player.x, riding and st.z or f.player.z)
      if okL and lx then
        local s, k = M.stoneAt(room, lx, lz, function(id) return M.on(store, id) end, function(x) return x.minute ~= nil end)
        if s then want, wantMin = k, s.minute end
      end
    end
  elseif M._gems and M._gems.f and M._gems.f ~= f then
    M._gems = nil
  end
  if wantMin then M.lightMin = wantMin end
  local step = M.LIGHT_SMOOTH * math.min(dt or 0, 0.1)
  M.lightK = M.lightK + math.max(-step, math.min(step, want - M.lightK))
  if M.lightK < 0 then M.lightK = 0 end
end

-- ---- the charms' and the crest's bag icons (GemView.bagIcon's "-- cpgems3" line, for a row that isn't a gem's) ---------------
local function now() return (love and love.timer and love.timer.getTime) and love.timer.getTime() or os.clock() end
-- pure: which icon a KEY ITEMS row is -> "charm", g | "crest" | nil
function M.iconOf(row)
  local GC = require("src.colosseum.plus.legends.GemCrafts")
  if row == GC.CREST_ROW then return "crest" end
  local i = type(row) == "number" and (row - GC.CHARM_BASE) or nil
  local g = i and LG.GEMS[i]
  if g and i >= 1 then return "charm", g end
  return nil
end
-- pure: the crest's ring of gems at time t -> { { i, x, y } } round 0,0 radius r
function M.crestRing(n, r, t)
  local out = {}
  for i = 1, n do
    local a = (i - 1) / n * math.pi * 2 + t * 0.35
    out[i] = { i = i, x = math.sin(a) * r, y = -math.cos(a) * r }
  end
  return out
end

function M.bagIcon(bag, u, row)
  local kind, g0 = M.iconOf(row)
  if not kind or not (love and love.graphics) then return false end
  local GV = require("src.colosseum.plus.legends.GemView")
  local GameUi = require("src.colosseum.field.GameUi")
  local ui = GameUi.get(bag.f)
  if not (ui and ui.toScreen) then return false end
  if GV.icons == nil then
    local ok, img = pcall(love.graphics.newImage, GV.ICON_FILE)
    GV.icons = ok and img or false
    if ok then img:setFilter("linear", "linear") end
  end
  if not GV.icons then return false end
  local g = love.graphics
  local b = GV.iconCard(ui) -- cpiconmap1: GemView's shared framed card (was 452, 98 - over the bag's pocket strip)
  if not b then return false end -- cpiconmap1
  local t = now()
  local cx, cy = b.x + b.w / 2, b.y + b.h / 2
  local function cell(i, fr, x, y, size)
    local qx, qy, qw, qh = GV.iconRect(i, fr)
    GV._quads = GV._quads or {}
    local key = i * 4 + fr
    GV._quads[key] = GV._quads[key] or g.newQuad(qx, qy, qw, qh, GV.icons:getDimensions())
    g.draw(GV.icons, GV._quads[key], x - size / 2, y - size / 2, 0, size / qw, size / qh)
  end
  g.push("all") -- cpiconmap1: (the dark square is the card now)
  if kind == "charm" then
    local i = GV.INDEX[g0.lq]
    local c = GV.COLOR[GV.KEY[g0.lq]] or { 1, 1, 1 }
    local fr = math.floor(t / 0.45) % 4
    local s = b.w * 0.5
    -- the cord over the top, the gold setting, the small cut gem inside
    g.setLineWidth(math.max(1, b.w * 0.03))
    g.setColor(0.55, 0.38, 0.2, 1)
    g.line(cx - b.w * 0.3, b.y + b.h * 0.06, cx, cy - s * 0.62, cx + b.w * 0.3, b.y + b.h * 0.06)
    g.setBlendMode("add"); g.setColor(c[1], c[2], c[3], 0.12 + 0.05 * math.sin(t * 3)); g.circle("fill", cx, cy + b.h * 0.04, s * 0.62, 32)
    g.setBlendMode("alpha")
    g.setColor(0.86, 0.68, 0.3, 1); g.setLineWidth(math.max(1.5, b.w * 0.05)); g.circle("line", cx, cy + b.h * 0.04, s * 0.56, 32)
    g.setColor(1, 0.9, 0.55, 1); g.circle("fill", cx, cy - s * 0.56 + b.h * 0.04, math.max(1.5, b.w * 0.035), 12) -- the bail
    g.setColor(1, 1, 1, 1)
    cell(i, fr, cx, cy + b.h * 0.04, s * 0.95)
  else
    -- the HEART CREST: every gem in a turning ring round a heart of light
    local pulse = 0.85 + 0.15 * math.sin(t * 2.2)
    g.setBlendMode("add")
    for r = 1, 5 do g.setColor(1, 0.86, 0.6, 0.06 * (1 - r / 6) * pulse); g.circle("fill", cx, cy, b.w * (0.06 + 0.05 * r), 32) end
    g.setBlendMode("alpha")
    local hs = b.w * 0.12 * pulse
    g.setColor(1, 0.93, 0.78, 1)
    g.circle("fill", cx - hs * 0.5, cy - hs * 0.2, hs * 0.55, 16); g.circle("fill", cx + hs * 0.5, cy - hs * 0.2, hs * 0.55, 16)
    g.polygon("fill", cx - hs * 1.02, cy - hs * 0.05, cx + hs * 1.02, cy - hs * 0.05, cx, cy + hs * 1.1)
    -- (first real-app look: ring 0.36 / gems 0.2 spilled past the dark square - pulled in)
    g.setColor(0.86, 0.68, 0.3, 1); g.setLineWidth(math.max(1, b.w * 0.025)); g.circle("line", cx, cy, b.w * 0.31, 48)
    g.setColor(1, 1, 1, 1)
    for _, q in ipairs(M.crestRing(#LG.GEMS, b.w * 0.31, t)) do cell(q.i, (math.floor(t / 0.45) + q.i) % 4, cx + q.x, cy + q.y, b.w * 0.17) end
  end
  g.pop()
  M.stats.icons = M.stats.icons + 1
  return true
end

-- ---- the charm close-up (GemCrafts' cut / imprint lines: a charm is made) -------------------------------------------------
M.CLOSE = { scale = 1.25, ahead = 11, up = 16, eye = 16, eyeUp = 2 } -- (first look: 9 / 15 / 20 / 3 - the charm read small beside Wes's head)
-- pure: the close-up's charm spot and camera for Wes at x, y, z facing deg -> charm {x,y,z}, eye {x,y,z}, at {x,y,z}
function M.closeShot(x, y, z, facing)
  local C = M.CLOSE
  local r = math.rad(facing or 0)
  local fx, fz = math.sin(r), math.cos(r)
  local ch = { x + fx * C.ahead, (y or 0) + C.up, z + fz * C.ahead }
  local side = math.rad((facing or 0) + 35)
  local eye = { ch[1] + math.sin(side) * C.eye, ch[2] + C.eyeUp, ch[3] + math.cos(side) * C.eye }
  return ch, eye, { ch[1], ch[2], ch[3] }
end

function M.closeUp(p, f, g, line, v)
  if M.OFF or not (p and f and f.player and g and p.sceneCam) then return false end
  local okV, GV = pcall(require, "src.colosseum.plus.legends.GemView")
  if not okV then return false end
  local GC = package.loaded["src.colosseum.plus.legends.GemCrafts"]
  local s0 = GC and GC.session
  local MI = require("src.colosseum.plus.PlusModelImport")
  local ok, m = pcall(MI.fieldModel, f, GV.modelId(GV.KEY[g.lq], "lo"), s0 and s0.watcher and s0.watcher.content)
  if not (ok and m and m.mesh) then return false end
  -- the gem's own get-item showcase (GemView.showing over Wes) steps aside for the close-up
  if GV.showing and GV.showing.f == f then GV.showing.t = 1e9 end
  local pl = f.player
  local ch, eye, at = M.closeShot(pl.x, pl.y, pl.z, pl.facing)
  local a = GV.actor(m, ch[1], ch[2], ch[3], GV.INDEX[g.lq], 1.6, M.CLOSE.scale, true)
  a.cpgems3 = "close"
  f.npcs = f.npcs or {}
  f.npcs[#f.npcs + 1] = a
  M.stats.closeUps = M.stats.closeUps + 1
  if p.sceneBars then pcall(p.sceneBars, true) end
  pcall(p.sceneCam, { eye = eye, at = at, secs = 0.7 })
  p.wait(0.8)
  p.say(line, v)
  for i, b in ipairs(f.npcs or {}) do if b == a then table.remove(f.npcs, i); break end end
  if p.sceneEnd then pcall(p.sceneEnd, 0.5); p.wait(0.55) end
  if p.sceneBars then pcall(p.sceneBars, false) end
  return true
end

return M
