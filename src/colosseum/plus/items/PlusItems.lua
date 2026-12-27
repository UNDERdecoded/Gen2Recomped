-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ITEMS round 1 (user request 2026-12-16: "add items that aren't in the game, like EVOLUTION STONES,
-- and make sure they work, as well as the items already in the game"). COLOSSEUM_PLUS.md section 18.
--
-- The disc's item table already has rows for almost every GBA item (stones, RARE CANDY, PP UP, vitamins,
-- REPELs, ESCAPE ROPE, the trade items, EXP. SHARE, SOOTHE BELL, EVERSTONE, TMs 01-50 ...) - only unobtainable.
-- Those rows are USED (by number); field/Items51 makes them work out of battle in every run. This module adds,
-- in a + run only:
--   * + ITEM ROWS for what the table lacks (ids M.BASE + n, outside the disc's rows, never in a vanilla save):
--     LINK CORD (the trade-evolution stand-in, reusable key item) and OLD / GOOD / SUPER ROD (fishing). Owned =
--     + flags items.has_<key>; lent to the bag's KEY ITEMS pocket while it is open (hm/HmItems' way), so the
--     slot's bag data never holds them.
--   * the + field effects of disc items: REPEL / SUPER / MAX REPEL (steps = the item row's parameter; a wild
--     POKeMON below the lead's level does not appear; ends with a line), BLACK / WHITE FLUTE (wild rate x0.5 /
--     x1.5 until Wes leaves the area; not used up), ESCAPE ROPE (a + cave -> its exit door's far side).
--   * evolutions the GBA games have and the disc's code leaves out (Evo30 wrapped): the clock's day / night
--     friendship methods 2 / 3 (the + sky's phases: night = RoadPatch's night phases), Nincada's second POKeMON
--     (Shedinja made when a party slot is free; in every run), trade methods 5 / 6 through the LINK CORD (6 needs
--     the held item, which is used up), Feebas' beauty from dry berries fed in the field (no Pokeblocks in Orre),
--     friendship growth (walking: +1 every 128 steps on a coin flip; a battle level-up +5 / +3 / +2; SOOTHE BELL
--     x1.5 on rises).
--   * FISHING with the rods: A rod used from the bag facing water (a + pool, the sea, a road river) casts; a
--     bite starts a wild battle from the area's `fish` table (DEX's tables; OLD ROD = its most common entry,
--     GOOD ROD = all but the rarest, SUPER ROD = the whole table).
--   * PLACEMENT (data/items/placement.lua): extra stock in the + marts (p.mart lists by quest + disc mart), hidden
--     finds in + caves (road/RoadFinds' A press), the gifts of + people (their scripts wrapped), TMs from the
--     gym leaders.
-- Original lines (text/en/items.lua, ns "items"). No game data here (item / species numbers only as references).

local M = {}
M.BASE = 0x7E10
M.POCKET = 5
M.ROWS = {
  [0x7E11] = { key = "link_cord" },
  [0x7E12] = { key = "old_rod", rod = 1 },
  [0x7E13] = { key = "good_rod", rod = 2 },
  [0x7E14] = { key = "super_rod", rod = 3 },
}
M.BY_KEY = {}
for id, r in pairs(M.ROWS) do r.id = id; M.BY_KEY[r.key] = r end
M.REPELS = { [86] = 100, [83] = 200, [84] = 250 } -- steps when the item row has no parameter
M.BLACK_FLUTE, M.WHITE_FLUTE, M.ESCAPE_ROPE = 42, 43, 85
M.FLUTE_RATE = { [42] = 0.5, [43] = 1.5 }
M.WALK_STEPS = 128
M.BITE = { 0.7, 0.8, 0.9 }
M.FEEBAS_BEAUTY_CAP = 255
-- dry flavour of the berries (the GBA games' flavour table; RECONSTRUCTED from the published values)
M.DRY = { [134] = 10, [139] = 10, [140] = 10, [141] = 10, [142] = 10, [144] = 10, [148] = 10, [149] = 10, [154] = 10,
  [156] = 10, [157] = 10, [158] = 10, [159] = 20, [163] = 10, [164] = 30, [168] = 10, [169] = 30, [172] = 10 }
M.stats = { lent = 0, repelled = 0, repels = 0, flutes = 0, ropes = 0, casts = 0, bites = 0, trades = 0, fed = 0,
  shedinja = 0, walkFriend = 0, levelFriend = 0, finds = 0, gifts = 0, martExtra = 0, tmRewards = 0, dayNight = 0 }

function M.session()
  local ok, Boot = pcall(require, "src.colosseum.plus.PlusBoot")
  return ok and Boot.active or nil
end

-- ---- pure ------------------------------------------------------------------------------------------------------
function M.row(id) return M.ROWS[id] end
function M.flag(key) return "items.has_" .. key end
function M.has(store, key) return store and store:flag(M.flag(key)) and true or false end
function M.give(store, key) if store and M.BY_KEY[key] then store:setFlag(M.flag(key), true); return true end return false end

-- the + store's item record
function M.rec(store)
  local doc = store and store.doc
  if not doc then return {} end
  if type(doc.items) ~= "table" then doc.items = {} end
  return doc.items
end

-- night = the + sky's night phase (RoadPatch.PHASES: 19:30-05:00), day = the rest
function M.isNight(minute)
  if not minute then
    local ok, R = pcall(require, "src.colosseum.plus.road.RoadPatch")
    minute = ok and R.clockMinutes and R.clockMinutes() or (os.date("*t").hour * 60)
  end
  return minute < 300 or minute >= 1170
end

-- the level-up target with the + methods (pure over Evo30's result): day / night friendship
function M.clockTarget(m, evo, holdEffect, friendNeed, night)
  if (holdEffect or 0) == 0x26 then return nil end
  local t, entry
  for _, e in ipairs(evo or {}) do
    if (e.m == 2 or e.m == 3) and (m.friendship or 0) >= (friendNeed or 220) then
      if (e.m == 2 and not night) or (e.m == 3 and night) then t, entry = e.t, e end
    end
  end
  return t, entry
end

-- the trade target (LINK CORD): method 5, or 6 with the held item (dropped)
function M.tradeTarget(m, evo, holdEffect)
  if (holdEffect or 0) == 0x26 then return 0 end
  local t, drop = 0, nil
  for _, e in ipairs(evo or {}) do
    if e.m == 5 then t, drop = e.t, nil
    elseif e.m == 6 and m.item == e.p then t, drop = e.t, e.p end
  end
  return t, drop
end

-- a rod's share of a fish table: OLD the most common entry, GOOD all but the rarest, SUPER all
function M.rodTable(tbl, rod)
  local mons = {}
  for _, m in ipairs(tbl and tbl.mons or {}) do mons[#mons + 1] = m end
  table.sort(mons, function(a, b) return (a.weight or 1) > (b.weight or 1) end)
  local n = #mons
  if rod == 1 then n = math.min(1, n) elseif rod == 2 and n > 2 then n = n - 1 end
  local out = {}
  for k = 1, n do out[k] = mons[k] end
  local t = {}
  for k, v in pairs(tbl or {}) do t[k] = v end
  t.mons = out
  return t
end

-- the repel test (Gen 3): a wild POKeMON below the first healthy member's level does not appear
function M.leadLevel(party)
  for _, m in ipairs(party or {}) do if not m.egg and (m.hp or 0) > 0 then return m.level or 1 end end
  return nil
end
function M.repels(steps, wildLevel, lead) return (steps or 0) > 0 and lead ~= nil and wildLevel < lead end

-- is a + room a cave for the ESCAPE ROPE? -> the door that leads out (its `to`)
function M.caveExit(def)
  if type(def) ~= "table" then return nil end
  local cave = (def.ground and (def.ground.kind == "cave" or def.ground.kind == "mine")) or def.dark or def.cave
  if not cave then return nil end
  for _, d in ipairs(def.doors or {}) do if d.to and d.to.room then return d.to end end
  return nil
end

-- ---- the bag: lend the owned + rows (KEY ITEMS) ------------------------------------------------------------------
local function lend(bag, s)
  local shop = bag.shop and bag:shop()
  if not (shop and shop.st and shop.st.bag and s) then return nil end
  local lent = {}
  for id, r in pairs(M.ROWS) do
    if M.has(s.store, r.key) and shop.st.bag[id] == nil then shop.st.bag[id] = 1; lent[#lent + 1] = id end
  end
  M.stats.lent = M.stats.lent + #lent
  return lent, shop
end
local function unlend(lent, shop) for _, id in ipairs(lent or {}) do shop.st.bag[id] = nil end end

local function text(s, key, vars)
  local ok, line = pcall(function() return require("src.colosseum.plus.PlusContent").text(s.watcher.content, "items", key, "en") end)
  local v = ok and line or ("[items." .. key .. "]")
  if type(v) == "table" then v = table.concat(v, " ") end
  local player
  local function playerName()
    if player == nil then
      local okN, names = pcall(function() return require("src.colosseum.field.FieldNames").get(s.field and s.field:field()) end)
      player = okN and names and names.player or "WES"
    end
    return player
  end
  return (tostring(v):gsub("{(%w+)}", function(k)
    if vars and vars[k] ~= nil then return tostring(vars[k]) end
    if k == "player" then return tostring(playerName()) end
    return "{" .. k .. "}"
  end))
end
M.text = text

local function say(s, key, vars)
  if not (s and s.runner) then return end
  s.runner:start("items." .. key, { interactive = true, fn = function(p) p.say("items." .. key, vars) end })
end

function M.installBag()
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  local okS, S = pcall(require, "src.colosseum.field.FieldShop")
  if not (okB and okS and type(B) == "table" and type(S) == "table") or B._plusItems then return false end
  B._plusItems = true
  local oItem, oKey, oDraw, oText = B.item, B.keypressed, B.draw, B.pocketText
  local oName = S.itemName
  function B:item(id)
    local r = M.ROWS[id]
    if r and M.session() then return { b = M.POCKET, d = "plusitem_" .. r.key, v = 0, p = 0, plusItem = r.key } end
    return oItem(self, id)
  end
  function B:pocketText(id, fallback)
    if type(id) == "string" and id:match("^plusitem_") then
      local s = M.session()
      if s then return text(s, id:sub(10) .. "_desc") end
    end
    return oText(self, id, fallback)
  end
  function S:itemName(id)
    local r = M.ROWS[id]
    local s = r and M.session()
    if s then return text(s, r.key .. "_name") end
    return oName(self, id)
  end
  function B:keypressed(key)
    local s = M.session()
    if not (s and self.ui) then return oKey(self, key) end
    local lent, shop = lend(self, s)
    local ok, r = pcall(oKey, self, key)
    if lent then unlend(lent, shop) end
    if not ok then error(r, 0) end
    return r
  end
  function B:draw(L)
    local s = M.session()
    if not (s and self.ui) then return oDraw(self, L) end
    local lent, shop = lend(self, s)
    local ok, r = pcall(oDraw, self, L)
    if lent then unlend(lent, shop) end
    if not ok then error(r, 0) end
    return r
  end
  -- plus16: a tap on the list counts its rows with the + rows lent too (a tap on GOOD / SUPER ROD fell past the list)
  local oTouch = B.touchpressed
  function B:touchpressed(L, x, y)
    local s = M.session()
    if not (s and self.ui and oTouch) then return oTouch and oTouch(self, L, x, y) end
    local lent, shop = lend(self, s)
    local ok, r = pcall(oTouch, self, L, x, y)
    if lent then unlend(lent, shop) end
    if not ok then error(r, 0) end
    return r
  end
  return true
end

-- ---- Items51's + handlers ----------------------------------------------------------------------------------------
local function I51() return require("src.colosseum.field.Items51") end
local function party(f) local s = f and f.scripts and f.scripts.shop; return s and s.st and s.st.party or {} end
local function evoOf(f, sp) local E = require("src.colosseum.field.Evo30"); local d = E.doc(f); return d and d.evo and d.evo[sp] end

local H = {}
function H.kind(bag, id)
  local s = M.session()
  if not s then return nil end
  local r = M.ROWS[id]
  if r and r.key == "link_cord" then return "party" end
  local it = bag:item(id)
  if it and it.b == 3 and M.DRY[id] and not I51().CURE[id] and not I51().HP[id] and not I51().PP[id] then return "party" end
  return nil
end

function H.use(bag, id)
  local s = M.session()
  if not s then return nil end
  local f = bag.f
  local r = M.ROWS[id]
  if r and r.rod then bag:close(); M.fish(s, f, r.rod); return true end
  local shop = bag:shop()
  local items = M.rec(s.store)
  local it = bag:item(id)
  if M.REPELS[id] then
    if (items.repel or 0) > 0 then bag:say(text(s, "repel_lingers")); return false end
    items.repel = (it and (it.v or 0) > 0) and it.v or M.REPELS[id]
    items.repelItem = id
    s.store.dirty = true
    if shop then shop:add(id, -1) end
    M.stats.repels = M.stats.repels + 1
    bag:say(text(s, "repel_used", { item = shop and shop:itemName(id) or "REPEL" }))
    return true
  end
  if M.FLUTE_RATE[id] then
    local room = f.rec and (f.rec.archive or f.rec.name)
    items.flute = { item = id, room = room }
    s.store.dirty = true
    M.stats.flutes = M.stats.flutes + 1
    bag:say(text(s, id == M.BLACK_FLUTE and "black_flute" or "white_flute"))
    return true
  end
  if id == M.ESCAPE_ROPE then
    local def = f.rec and f.rec.plusRoom
    local to = M.caveExit(def)
    if not to then return nil end -- Items51: "This can't be used here."
    if shop then shop:add(id, -1) end
    M.stats.ropes = M.stats.ropes + 1
    bag:close()
    s.runner:start("items.escape_rope", { interactive = true, fn = function(p)
      p.say("items.rope_used")
      p.fade("out", 0.4)
      p.warp(to.room, to.entry or 1)
      p.fade("in", 0.4)
    end })
    return true
  end
  return nil
end

function H.useOn(bag, id, i, m)
  local s = M.session()
  if not s then return nil end
  local f = bag.f
  local r = M.ROWS[id]
  local I = I51()
  if r and r.key == "link_cord" then
    if m.egg then bag:say(I.LINES.EGG); return false end
    if I.isShadow(m) then bag:say(I.LINES.SHADOW); return false end
    local target, drop = M.tradeTarget(m, evoOf(f, m.species), I.holdEffect(f, m.item))
    if not target or target == 0 then bag:say(text(s, "cord_nothing", { mon = m.name })); return false end
    M.stats.trades = M.stats.trades + 1
    I.evolve(bag, m, target, { noCancel = true, item = id, after = function(mm) if drop and mm.item == drop then mm.item = nil end end })
    return true
  end
  local it = bag:item(id)
  -- items1b: a berry with a field use of its own (ORAN / SITRUS HP, LUM / CHESTO / PECHA ... cures, LEPPA PP) is used
  -- as that, never fed (the feed took ORAN / SITRUS / LUM / CHESTO in + runs); H.kind's rule
  local medicine = I.CURE[id] or I.HP[id] or I.PP[id]
  if it and it.b == 3 and M.DRY[id] and not medicine then
    if m.egg then bag:say(I.LINES.EGG); return false end
    local b = m.beauty or 0
    if b >= M.FEEBAS_BEAUTY_CAP then bag:say(I.LINES.NO_EFFECT); return false end
    m.beauty = math.min(M.FEEBAS_BEAUTY_CAP, b + M.DRY[id])
    local shop = bag:shop()
    if shop then shop:add(id, -1) end
    M.stats.fed = M.stats.fed + 1
    bag:say(text(s, "fed", { mon = m.name, item = shop and shop:itemName(id) or "BERRY" }))
    -- Feebas: the beauty method (15) checks at the next level-up, as the GBA games
    return true
  end
  return nil
end
M.handlers = H

-- ---- steps (DayCarePlus' step: on foot 7.0 u, on the bike one per ride step) -----------------------------------------
function M.onStep(f)
  local s = M.session()
  if not (s and f) then return end
  local items = M.rec(s.store)
  if (items.repel or 0) > 0 then
    items.repel = items.repel - 1
    s.store.softDirty = true -- road5: the countdown is a SOFT change (kept in memory, written with the next real write / at quit); was a synced write per step
    if items.repel <= 0 then items.repel = nil; s.store.dirty = true; say(s, "repel_off") end
  end
  items.walk = (items.walk or 0) + 1
  if items.walk >= M.WALK_STEPS then
    items.walk = 0
    for _, m in ipairs(party(f)) do
      if not m.egg and math.random(2) == 1 then I51().friendDelta(m, { 1, 1, 1 }); M.stats.walkFriend = M.stats.walkFriend + 1 end
    end
  end
end

-- ---- fishing ------------------------------------------------------------------------------------------------------
-- the fish table of an area (the dex tables carry `area` + `method`)
function M.fishTable(c, area)
  if not (c and area) then return nil end
  for ref, t in pairs(c.encounters or {}) do
    if type(t) == "table" and t.area == area and t.method == "fish" then return ref, t end
  end
  return nil
end
function M.areaOf(c, ref)
  if not ref then return nil end
  local to = require("src.colosseum.plus.dex.DexRoute").route(ref, c)
  local t = c.encounters and c.encounters[to]
  return t and t.area or nil
end

-- the water Wes faces (or swims on): returns the area of its tables, or nil
function M.waterArea(s, f)
  local p = f.player
  if not p then return nil end
  local c = s.watcher.content
  local fr = math.rad(p.facing or 0)
  local dx, dz = math.sin(fr), math.cos(fr)
  local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if HS and st and st.f == f then
    local list = HS.waterDefs(st)
    for d = 0, 40, 4 do
      local w = HS.inWater(list, p.x + dx * d, p.z + dz * d)
      if w then
        local area = w.def and (w.def.fishArea or M.areaOf(c, w.def.wild))
        if area then return area end
      end
    end
  end
  -- a road: the terrain's water kind (5) in front of Wes; the segment's area from its biome tables
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  if rs and rs.f == f and rs.coll and rs.coll.zoneAt and rs.segDef then
    local wet = false
    for d = 8, 40, 8 do if rs.coll:zoneAt(p.x + dx * d, p.z + dz * d) == 5 then wet = true; break end end
    if wet then
      for _, b in pairs(rs.segDef.biomes or {}) do
        local area = type(b) == "table" and M.areaOf(c, b.table)
        if area then return area end
      end
    end
  end
  -- a + room with a fish area of its own
  local def = f.rec and f.rec.plusRoom
  if def and def.fishArea then return def.fishArea end
  return nil
end

-- plus16: the rod's use is the FISHING sequence (plus/fishing/Fishing: Wes's pose, rod, line, bobber, the bite's mark,
-- the hook window); FishSpots finds the water (+ pools, the canal's channels, road water, the ice hole) and its table
-- (the area's fish table, else the room's / a fallback) - the old rule answered "no water" at the canal (user bug)
function M.fish(s, f, rod)
  local c = s.watcher.content
  M.stats.casts = M.stats.casts + 1
  local Fi = require("src.colosseum.plus.fishing.Fishing") -- plus16
  if Fi.cur then return false end -- plus16: already fishing
  local ok, seq = Fi.start(s, f, rod) -- plus16
  if not ok then say(s, seq == "ride" and "fish_ride" or "fish_no_water"); return false end -- plus16: on the bike: get off first
  local ref, tbl, area = seq.spot.ref, seq.spot.tbl, seq.spot.area -- plus16
  local sub = M.rodTable(tbl, rod)
  local key = ("items.fish_%d_%s"):format(rod, tostring(ref))
  sub.runtime = true -- plus16: FishSpots never takes a rod's share for the area's own table
  c.encounters[key] = sub -- run-time only (the + content in memory; never saved)
  M.lastFish = { rod = rod, ref = ref, area = area, key = key, why = seq.spot.why } -- plus16
  s.runner:start("items.fish", { interactive = true, fn = Fi.script(seq, function() -- plus16
    M.stats.bites = M.stats.bites + 1
    M.fishing = true
    pcall(s.field.startWild, s.field, key, "fish_" .. tostring(area), tbl.stage)
    M.fishing = false
  end) })
  return true
end

-- ---- the wraps: wild rolls, evolution, battles, finds, marts, gifts -------------------------------------------------------
function M.installWild()
  local okB, B = pcall(require, "src.colosseum.plus.PlusBattle")
  local okP, P = pcall(require, "src.colosseum.plus.PlusField")
  if not (okB and okP and type(B) == "table") or B._plusItems then return end
  B._plusItems = true
  local oRoll, oPick = B.roll, B.pick
  B.roll = function(state, dist, rate, rand)
    local s = M.session()
    local fl = s and M.rec(s.store).flute
    if fl then
      local f = s.field and s.field:field()
      local room = f and f.rec and (f.rec.archive or f.rec.name)
      if room ~= fl.room then M.rec(s.store).flute = nil
      else rate = (rate or B.RATE) * (M.FLUTE_RATE[fl.item] or 1) end
    end
    return oRoll(state, dist, rate, rand)
  end
  B.pick = function(tbl, rand)
    local mon = oPick(tbl, rand)
    local s = M.session()
    if mon and s and M.inWild and not M.fishing then
      local f = s.field and s.field:field()
      if M.repels(M.rec(s.store).repel, mon.level or 1, M.leadLevel(party(f))) then M.stats.repelled = M.stats.repelled + 1; return nil end
    end
    return mon
  end
  local oStart = P.startWild
  P.startWild = function(self, ...)
    M.inWild = true
    local ok, r = pcall(oStart, self, ...)
    M.inWild = false
    if not ok then error(r, 0) end
    return r
  end
end

function M.installEvo()
  local okE, E = pcall(require, "src.colosseum.field.Evo30")
  if not (okE and type(E) == "table") or E._plusItems then return end
  E._plusItems = true
  local oTarget, oApply = E.levelTarget, E.apply
  E.levelTarget = function(m, evo, hold, partyCount)
    local t, entry, second = oTarget(m, evo, hold, partyCount)
    if M.session() then
      local t2, e2 = M.clockTarget(m, evo, hold, E.FRIEND, M.isNight())
      if t2 then t, entry = t2, e2; M.stats.dayNight = M.stats.dayNight + 1 end
    end
    M.pendingSecond = (second and second > 0) and { m = m, sp = second } or nil
    return t, entry, second
  end
  -- Nincada's second POKeMON (method 14): Shedinja in a free slot, Nincada's record copied (the GBA games)
  E.apply = function(f, m, target, ...)
    local waiting = oApply(f, m, target, ...)
    local pend = M.pendingSecond
    M.pendingSecond = nil
    if pend and pend.m == m then
      local shop = f.scripts and f.scripts.shop
      local pt = shop and shop.st and shop.st.party
      if pt and #pt < 6 then
        local mm = require("src.colosseum.field.FieldParty").member(f, pend.sp, m.level or 20)
        if mm then
          for _, k in ipairs({ "ivs", "evs", "pid", "nature", "ot", "otId", "gender", "ball", "exp", "friendship" }) do
            local v = m[k]
            if type(v) == "table" then local c = {}; for a, b in pairs(v) do c[a] = b end; v = c end
            if v ~= nil then mm[k] = v end
          end
          mm.moves = {}
          for _, mv in ipairs(m.moves or {}) do mm.moves[#mm.moves + 1] = mv end
          pcall(I51().restat, f, mm)
          mm.hp = mm.max
          pt[#pt + 1] = mm
          M.stats.shedinja = M.stats.shedinja + 1
          M.lastShedinja = mm
        end
      end
    end
    return waiting
  end
end

function M.installBattle()
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not (okA and type(BA) == "table" and BA.new and BA.writeBack) or BA._plusItems then return end
  BA._plusItems = true
  local oNew, oWrite = BA.new, BA.writeBack
  BA.new = function(f, id, opts, ...)
    local self, err = oNew(f, id, opts, ...)
    if self and M.session() then
      self._itemsLv = {}
      for _, m in ipairs(opts and opts.party or {}) do self._itemsLv[m] = m.level end
    end
    return self, err
  end
  BA.writeBack = function(self, ...)
    local r = oWrite(self, ...)
    if self._itemsLv and M.session() then
      for mem, lv in pairs(self._itemsLv) do
        for _ = 1, math.max(0, (mem.level or lv) - lv) do I51().friendDelta(mem, I51().FRIEND_LEVEL); M.stats.levelFriend = M.stats.levelFriend + 1 end
      end
      self._itemsLv = nil
    end
    return r
  end
end

function M.installSteps()
  local okD, DC = pcall(require, "src.colosseum.plus.daycare.DayCarePlus")
  if not (okD and type(DC) == "table" and DC.step) or DC._plusItems then return end
  DC._plusItems = true
  local o = DC.step
  DC.step = function(f, ...)
    pcall(M.onStep, f)
    return o(f, ...)
  end
end

-- the placement data (plain data, original)
function M.placement()
  if M._placement == nil then
    local ok, d = pcall(require, "src.colosseum.plus.data.items.placement")
    M._placement = ok and type(d) == "table" and d or false
  end
  return M._placement or nil
end

-- hidden finds in + rooms (road/RoadFinds' A press with this room's extra list)
function M.installFinds()
  local okR, RF = pcall(require, "src.colosseum.plus.road.RoadFinds")
  if not (okR and type(RF) == "table" and RF.pressA) or RF._plusItems then return end
  RF._plusItems = true
  local o = RF.pressA
  RF.pressA = function(s, f, set)
    local pl = M.placement()
    local def = f and f.rec and f.rec.plusRoom
    local extra = pl and pl.finds and def and pl.finds[def.id]
    if extra and set then
      local copy = {}
      for k, v in pairs(set) do copy[k] = v end
      local list = {}
      for _, e in ipairs(set.finds or {}) do list[#list + 1] = e end
      for _, e in ipairs(extra) do list[#list + 1] = e end
      copy.finds = list
      local r = o(s, f, copy)
      if r then M.stats.finds = M.stats.finds + 1 end
      return r
    end
    return o(s, f, set)
  end
end

-- the + marts: the disc's list n plus the placement's extra stock for (quest, n)
function M.martList(ns, n, base)
  local pl = M.placement()
  local extra = pl and pl.marts and pl.marts[tostring(ns) .. ":" .. tostring(n)]
  local out = {}
  for _, id in ipairs(base or {}) do out[#out + 1] = id end
  if extra then
    local have = {}
    for _, id in ipairs(out) do have[id] = true end
    for _, id in ipairs(extra) do if not have[id] then out[#out + 1] = id; have[id] = true end end
  end
  return out, extra ~= nil
end
function M.installMarts()
  local okB, Bd = pcall(require, "src.colosseum.plus.assets.Buildings")
  if not (okB and type(Bd) == "table" and Bd.openMart) or Bd._plusItems then return end
  Bd._plusItems = true
  local o = Bd.openMart
  Bd.openMart = function(p, n)
    local f = Bd.state and Bd.state.field
    local shop = f and f.scripts and f.scripts.shop
    if not shop then return o(p, n) end
    local list, extra = M.martList(p and p.ns, tonumber(n) or 1, shop.martList and shop:martList(tonumber(n) or 1) or {})
    -- items1b: every + clerk (extras or not) opens the game's mart window with its BUY / SELL / QUIT menu
    -- (stage "menu", as FieldShop17's open sets for a disc mart); without it a + mart had no SELL
    if extra then M.stats.martExtra = M.stats.martExtra + 1 end
    shop.ui = { kind = "mart", sel = 1, top = 1, t = 0, mart = tonumber(n) or 1, list = list, stage = "menu", msel = 1 }
    Bd.stats.marts = (Bd.stats.marts or 0) + 1
    for _ = 1, 60 * 60 * 10 do
      if not (shop.ui and shop.ui.kind == "mart") then break end
      p.wait(0)
    end
    return true
  end
end

-- gifts: a + person's script (by ref) gives an item once, after its own lines
function M.giftFn(fn, g)
  return function(p, arg)
    local r = fn and fn(p, arg)
    local s = M.session()
    if not s then return r end
    local flag = "items.gift_" .. g.id
    if s.store:flag(flag) then return r end
    if g.needFlag and not s.store:flag(g.needFlag) then return r end
    if g.say then p.say("items." .. g.say) end
    local ok
    if g.row then
      ok = M.give(s.store, g.row)
      if ok then p.say("items.got_row", { item = text(s, g.row .. "_name") }) end
    else ok = p.giveItem(g.item, g.n or 1) end
    if ok then s.store:setFlag(flag, true); M.stats.gifts = M.stats.gifts + 1 end
    if g.after then p.say("items." .. g.after) end
    return r
  end
end
-- gym leaders' TMs: the badge given, the TM after it
function M.badgeFn(fn, tm)
  return function(p, arg)
    local og = p.giveBadge
    if og then
      p.giveBadge = function(n, ...)
        local r = og(n, ...)
        local s = M.session()
        local id = tm[tonumber(n) or 0]
        if s and id and not s.store:flag("items.gym_tm_" .. tostring(n)) then
          if p.giveItem(id, 1) then s.store:setFlag("items.gym_tm_" .. tostring(n), true); M.stats.tmRewards = M.stats.tmRewards + 1 end
        end
        return r
      end
    end
    return fn(p, arg)
  end
end
-- items1b: a quest's mart_* clerk scripts get p.mart (assets/Buildings gives it only to the quests it lists:
-- towns2 / martApi) - the road outposts' clerks (roads2.mart_*) said hello and goodbye with no mart. Wrapped in the
-- content table, once, so the runner's opts stay untouched (models/BoxOpen11 reads opts.fn)
function M.martScripts(q)
  if type(q) ~= "table" or type(q.scripts) ~= "table" or q._itemsMart then return 0 end
  q._itemsMart = true
  local n = 0
  for name, fn in pairs(q.scripts) do
    if type(name) == "string" and name:match("^mart_") and type(fn) == "function" then
      q.scripts[name] = function(p, arg)
        if p and p.mart == nil then
          local okB, Bd = pcall(require, "src.colosseum.plus.assets.Buildings")
          if okB and type(Bd) == "table" and Bd.openMart then p.mart = function(k) return Bd.openMart(p, k) end end
        end
        return fn(p, arg)
      end
      n = n + 1
    end
  end
  M.stats.martScripts = (M.stats.martScripts or 0) + n
  return n
end
function M.wrapStart(owner)
  local start = owner.start
  owner.start = function(self, ref, opts)
    do
      local ns0 = tostring(ref):match("^([^%.]+)%.")
      local q0 = ns0 and self.content and self.content.quests and self.content.quests[ns0]
      if q0 and not q0._itemsMart then M.martScripts(q0) end
    end
    local pl = M.placement()
    local g = pl and pl.gifts and pl.gifts[tostring(ref)]
    local ns = tostring(ref):match("^([^%.]+)%.")
    local gymTm = pl and pl.gymTms and ns and ns:match("^gym%d$") and pl.gymTms
    if g or gymTm then
      opts = opts or {}
      local name = tostring(ref):match("^[^%.]+%.(.+)$")
      local q = ns and self.content and self.content.quests and self.content.quests[ns]
      local fn = opts.fn or (q and q.scripts and q.scripts[name])
      if type(fn) == "function" then
        local o = {}
        for k, v in pairs(opts) do o[k] = v end
        if g then o.fn = M.giftFn(fn, g) else o.fn = M.badgeFn(fn, gymTm) end
        opts = o
      end
    end
    return start(self, ref, opts)
  end
end
function M.installScript(session)
  local okS, PS = pcall(require, "src.colosseum.plus.PlusScript")
  if okS and type(PS) == "table" and PS.Runner and not PS.Runner._plusItems then PS.Runner._plusItems = true; M.wrapStart(PS.Runner) end
  local r = session and session.runner
  if r and rawget(r, "start") and not rawget(r, "_plusItems") then rawset(r, "_plusItems", true); M.wrapStart(r) end
end

-- PlusBoot.newSession ("-- items" line)
function M.install(session)
  M.installBag()
  pcall(function() require("src.colosseum.plus.items.CpwKeyIcons").install() end) -- cpwreck5: the wreck's key-item icons over the bag's square (outermost wrap)
  local ok51, I = pcall(require, "src.colosseum.field.Items51")
  if ok51 and type(I) == "table" and I.ext then
    local have = false
    for _, h in ipairs(I.ext) do if h == H then have = true end end
    if not have then table.insert(I.ext, 1, H) end
  end
  pcall(M.installWild)
  pcall(M.installEvo)
  pcall(M.installBattle)
  pcall(M.installSteps)
  pcall(M.installFinds)
  pcall(M.installMarts)
  pcall(M.installScript, session)
  return true
end

-- PlusBoot.update ("-- items" line): late wraps (a runner instance's own start)
function M.tick(session, f, dt)
  pcall(function() require("src.colosseum.plus.fishing.Fishing").install(session) end) -- plus16: the fishing sequence's per-session hooks (+ the ice hole)
  pcall(M.installScript, session)
  pcall(M.installMarts)
  pcall(M.installFinds)
  pcall(M.installSteps)
end

return M
