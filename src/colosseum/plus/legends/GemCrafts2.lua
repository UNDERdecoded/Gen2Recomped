-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-GEMS-2 (-- cpgems2): MORE OF WHAT THE LEGENDARY GEMS DO (round 2 of GemCrafts). USER 2026-12-26
-- (verbatim): "Add all of this for the gem cutter explain it's only taking a small piece and you can keep the stone so
-- they're still usable" + "Jirachi and celebi still need the gems for other features" + "You forgot about a mew and mewtwo
-- gem". GLOBAL RULE (as GemCrafts): a gem is NEVER used up - nothing here clears lgem.<lq> / items.has_gem_*; every
-- feature only READS that a gem is held. Every quest here has a giver (a P*DA mail at its story moment, or SEFA in person).
--   8. THE HEART OF ORRE CREST (quest gcrest, MAIN - the true ending): SEFA's mail when the eighteenth socket lights; she
--      waits on MT. BATTLE's plaza (overlays/D2_out_gcrest). With her, Wes climbs to THE CROWN (plus:e12_crown) where every
--      legendary he freed gathers round him (their own disc battle models, at run time), the crest wakes, and MEWTWO and MEW
--      step out for one last challenge: two spirit battles (full power, never caught, no running) - beat both = the ending.
--   7. THE FAMILIES' GIFTS (quest gsets, SEFA's mail when the first mural panel wakes) - the altar's lit panels answer:
--      the three BIRDS = a wind road to the AERIE II (once Wes has been aboard); the three REGIS = their sealed vault opens
--      once (rare items); LATIAS + LATIOS = they carry Wes to their islet (SALTWIND ISLES) + a gift once; GROUDON + KYOGRE +
--      RAYQUAZA = the CALM: a toggle that stills the weather zones (WeatherZones2 answers no zone while it is on).
--   6. SPIRIT REMATCHES (quest gspirit, SEFA's mail at six lit sockets): at a lit pedestal Wes may call that legendary's
--      spirit - a battle against it at full power (Lv 70, not a Shadow, never caught), once a day each; a win gives a PP MAX
--      the first time and a RARE CANDY after.
--   5. THE GEM RADAR (quest gradar, SEFA's mail once Wes holds a gem after the credits): the gems Wes carries hum when a
--      hidden find is near (finds/FindSparkle's registry) - more gems, longer reach; a P*DA notice gives the bearing.
--   3. THE OLD MOVES (quest gtutor, DR. ISCA's mail after the first homecoming): a purified legendary brought back to its
--      capture spot with its gem in the bag remembers a move it can't learn in Gen 3 (M.TUTOR) - taught there, once each.
-- Hooks: one "-- cpgems2" line in GemCrafts.tick (M.tick). Quest scripts are stand-ins until M.apply puts the real talks in.
-- Original code and words; no disc data (the legendaries' models are the player's own, by species, at run time).

local M = {}
M.OFF = false
M.SPIRIT_LV = 70
M.RADAR_BASE, M.RADAR_PER = 60, 25    -- u of reach: base + per gem held
M.RADAR_EVERY = 1.0                   -- s between two radar passes
M.RADAR_GOAL = 3                      -- finds made with the radar's help for the quest
M.stats = { applied = 0, crest = 0, spirits = 0, pings = 0, radarFinds = 0, taught = 0, sets = 0, calm = 0, spawned = 0, spawnFail = 0, err = nil }

local LG = require("src.colosseum.plus.legends.LegendGems")
local GC = require("src.colosseum.plus.legends.GemCrafts")

-- the quests this round and the mail that gives each (QuestGivers' var plus.mail_<quest>_<mail id>)
M.QUESTS = { gcrest = "sefa", gsets = "sefa", gspirit = "sefa", gradar = "sefa", gtutor = "isca" }

-- 3. the move each legendary remembers (disc move numbers; none of them is in its Gen 3 learnset)
M.TUTOR = {
  lq01 = { 329, "SHEER COLD" }, lq02 = { 192, "ZAP CANNON" }, lq03 = { 221, "SACRED FIRE" }, lq04 = { 257, "HEAT WAVE" },
  lq05 = { 330, "MUDDY WATER" }, lq06 = { 295, "LUSTER PURGE" }, lq07 = { 296, "MIST BALL" }, lq08 = { 323, "WATER SPOUT" },
  lq09 = { 143, "SKY ATTACK" }, lq10 = { 238, "CROSS CHOP" }, lq11 = { 62, "AURORA BEAM" }, lq12 = { 353, "DOOM DESIRE" },
  lq13 = { 236, "MOONLIGHT" }, lq14 = { 309, "METEOR MASH" }, lq15 = { 80, "PETAL DANCE" }, lq16 = { 177, "AEROBLAST" },
  lq17 = { 322, "COSMIC POWER" }, lq18 = { 354, "PSYCHO BOOST" },
}

-- 7. the families with a gift (GemCrafts.SETS ids; the panels' triggers in rooms/gem_altar run gshrine.panel_<id>)
M.GIFTS = { "birds", "regis", "eons", "weather" }
M.VAULT = { { 68, 3 }, { 71, 2 }, { 25, 2 }, { 109, 2 } }   -- RARE CANDY x3, PP MAX x2, MAX REVIVE x2, STAR PIECE x2
M.ISLET = { { 107, 2 }, { 110, 1 } }                       -- BIG PEARL x2, NUGGET
M.AERIE = { room = "plus:aerie2_deck", entry = 1, been = "cpaerie2.deck_scene" }
M.ISLES = { room = "plus:saltwind_isles", entry = 1 }

-- 8. the gathering on THE CROWN (plus:e12_crown, floor y 40 north of z -60): Wes at the stair's head, two arcs round the
-- crown's middle; MEW and MEWTWO come out in the centre. { lq, ring, angle from north (deg), height (u) }
M.CROWN = { room = "plus:e12_crown", entry = 1, y = 40, wes = { 0, -104, 180 }, cx = 0, cz = -186 }
M.RINGS = { 80, 110 } -- (first real-app look: 70 / 108 with heights to 46 read as one heap - wider rings, smaller giants)
M.GATHER = {
  { "lq01", 1, -105, 22 }, { "lq02", 1, -75, 22 }, { "lq03", 1, -45, 22 }, { "lq06", 1, -15, 20 }, { "lq07", 1, 15, 20 },
  { "lq13", 1, 45, 14 }, { "lq15", 1, 75, 14 }, { "lq14", 1, 105, 22 },
  -- cpgems3 (real-app look, run b: the big flyers of the back arc overlapped - KYOGRE over RAYQUAZA): back arc spread to
  -- +-120 deg (was +-96) and the flyers' heights staggered
  { "lq10", 2, -120, 26 }, { "lq04", 2, -86, 30 }, { "lq08", 2, -52, 40 }, { "lq09", 2, -17, 30 }, { "lq16", 2, 17, 42 },
  { "lq05", 2, 52, 30 }, { "lq11", 2, 86, 26 }, { "lq12", 2, 120, 26 },
}
M.FINAL = { { "lq18", -16, 32 }, { "lq17", 16, 16 } }      -- MEWTWO, MEW: x off the centre, height
M.FINAL_LV = { lq18 = 80, lq17 = 75 }

local function fl(store, k) local ok, v = pcall(store.flag, store, k); return ok and v and true or false end
local function set(store, k, v) store:setFlag(k, v); store.dirty = true end
local function fieldOf(s) return s and s.field and s.field.field and s.field:field() end
local function sceneOn(p) if p.sceneBars then pcall(p.sceneBars, true) end end
local function sceneOff(p)
  if p.sceneEnd then pcall(p.sceneEnd, 0.6); p.wait(0.7) end
  if p.sceneBars then pcall(p.sceneBars, false) end
end
local function cam(p, eye, at, secs) if p.sceneCam then pcall(p.sceneCam, { eye = eye, at = at, secs = secs or 0 }) end end
local function cry(f, sp) pcall(function() require("src.colosseum.field.Evo31").cry(f, sp) end) end
local function today() return os.date("%Y-%m-%d") end

-- ---- pure rules ---------------------------------------------------------------------------------------------------------
-- the spot of a gathering place: ring r, angle a (deg from north = -z) round the crown's centre -> x, z, facing (to the centre)
function M.ringPos(ring, a)
  local C = M.CROWN
  local R = M.RINGS[ring] or M.RINGS[1]
  local r = math.rad(a)
  local x, z = C.cx + math.sin(r) * R, C.cz - math.cos(r) * R
  local face = math.deg(math.atan2(C.cx - x, (C.cz + 60) - z)) -- they look to the stair's head (towards Wes), not each other
  return x, z, face
end

-- can the spirit of lq be called now? -> ok, why ("unlit" | "today")
function M.spiritReady(store, lq)
  if not GC.isLit(store, lq) then return false, "unlit" end
  if store:var("gspirit.day_" .. lq) == today() then return false, "today" end
  return true
end

-- a spirit battle's result: once a day; the first win of each spirit a PP MAX, later wins a RARE CANDY -> item, n
function M.spiritResult(store, lq, won)
  store:setVar("gspirit.day_" .. lq, today()); store.dirty = true
  if not won then return nil end
  set(store, "gspirit.first", true)
  local first = not fl(store, "gspirit.beat_" .. lq)
  set(store, "gspirit.beat_" .. lq, true)
  local all = true
  for _, g in ipairs(LG.GEMS) do if not fl(store, "gspirit.beat_" .. g.lq) then all = false end end
  if all then set(store, "gspirit.all", true) end
  M.stats.spirits = M.stats.spirits + 1
  if first then return 71, 1 end
  return 68, 1
end

-- the radar's reach for a gem count
function M.radarReach(n) return (n or 0) > 0 and (M.RADAR_BASE + M.RADAR_PER * n) or 0 end

-- a bearing in words from (px, pz) to (x, z) (north = -z, east = +x)
local DIRS = { "NORTH", "NORTH-EAST", "EAST", "SOUTH-EAST", "SOUTH", "SOUTH-WEST", "WEST", "NORTH-WEST" }
function M.bearing(px, pz, x, z)
  local a = math.deg(math.atan2(x - px, -(z - pz))) % 360
  return DIRS[math.floor((a + 22.5) / 45) % 8 + 1]
end

-- the nearest live hidden find within reach -> row, distance | nil
function M.radarPick(list, px, pz, reach)
  local best, bd
  for _, h in ipairs(list or {}) do
    local dx, dz = h.x - px, h.z - pz
    local d = math.sqrt(dx * dx + dz * dz)
    if d <= reach and (not bd or d < bd) then best, bd = h, d end
  end
  return best, bd
end

-- 7. the CALM: is it on? (WeatherZones2 wrapped: no zone while it is)
function M.calm(store) return store ~= nil and fl(store, "gshrine.set_weather") and store:var("gsets.calm") == true end

-- 3. the tutor's teach on a party member: -> "learned" | "known" | "full"
function M.teach(member, lq)
  local t = M.TUTOR[lq]
  if not (t and type(member) == "table") then return "none" end
  return require("src.colosseum.plus.hm.HmCore").teach(member, t[1])
end

-- ---- the legendaries in the field (LegendGems.spawn's way, with a height of our own) ------------------------------------
function M.spawn(f, sp, x, y, z, facing, h)
  local S = require("src.colosseum.field.FieldSummary17")
  local d = S.data(f)
  local archive = d and S.archiveFor(d, sp, 0)
  local rec = archive and S.record(f, archive)
  if not rec then M.stats.spawnFail = M.stats.spawnFail + 1; return nil end
  local A = require("src.colosseum.field.FieldActor")
  local okM, mdl = pcall(A.model, f, rec)
  if not (okM and mdl and mdl.mesh) then M.stats.spawnFail = M.stats.spawnFail + 1; return nil end
  local a = A.new(mdl, nil, x, y or 0, z, facing or 0)
  local info = d.models and d.models[archive]
  if info and info.idle and mdl.anims and info.idle + 1 <= #mdl.anims.clips then a.clipIx = info.idle + 1; a.clip = A.clip(mdl, a.clipIx) or false end
  local mh = (mdl.rec and mdl.rec.bmax and mdl.rec.bmin) and (mdl.rec.bmax[2] - mdl.rec.bmin[2]) or 17
  local sc = require("src.colosseum.plus.legends.LegendField").scaleFor(mh, h or 30)
  a.world = function(self)
    local r = math.rad(self.facing)
    local c, sn = math.cos(r) * sc, math.sin(r) * sc
    return { c, 0, sn, self.x, 0, sc, 0, self.y, -sn, 0, c, self.z, 0, 0, 0, 1 }
  end
  a.radius, a.cpgems2 = 0, sp
  f.npcs = f.npcs or {}
  f.npcs[#f.npcs + 1] = a
  pcall(function() require("src.colosseum.battle.fx.Ptcl12").attachField(a, f, archive) end)
  M.stats.spawned = M.stats.spawned + 1
  return a
end
function M.clearSpawned(f)
  if not (f and f.npcs) then return end
  for i = #f.npcs, 1, -1 do if f.npcs[i].cpgems2 then table.remove(f.npcs, i) end end
end

-- ---- 8. THE CREST: the gathering on THE CROWN and the last challenge ----------------------------------------------------
function M.gather(f, withFinal)
  M.clearSpawned(f)
  local C = M.CROWN
  local list = {}
  for _, row in ipairs(M.GATHER) do
    local g = LG.BY_LQ[row[1]]
    local x, z, face = M.ringPos(row[2], row[3])
    local ok, a = pcall(M.spawn, f, g.species, x, C.y, z, face, row[4])
    if ok and a then list[#list + 1] = a end
  end
  if withFinal then
    for _, row in ipairs(M.FINAL) do
      local g = LG.BY_LQ[row[1]]
      local ok, a = pcall(M.spawn, f, g.species, C.cx + row[2], C.y + 4, C.cz + 40, 0, row[3])
      if ok and a then list[#list + 1] = a end
    end
  end
  return list
end

local function placeWes(f)
  local pl = f and f.player
  if not pl then return end
  local C = M.CROWN
  pl.x, pl.y, pl.z, pl.facing = C.wes[1], C.y, C.wes[2], C.wes[3]
  if pl.vx then pl.vx, pl.vz = 0, 0 end
end

function M.crestScene(p)
  local s = GC.session
  local store = s and s.store
  if not store then return end
  p.lock()
  p.fade("out", 0.6)
  p.warp(M.CROWN.room, M.CROWN.entry)
  local f = fieldOf(s)
  placeWes(f)
  local C = M.CROWN
  local Y = C.y
  pcall(M.gather, f, false)
  sceneOn(p)
  cam(p, { 0, Y + 70, C.wes[2] + 120 }, { 0, Y + 20, C.cz }, 0)
  p.fade("in", 0.8)
  p.speaker(nil)
  p.say("gcrest.climb")
  set(store, "gcrest.seen", true)
  -- the gathering, family by family (a slow turn round the crown)
  -- (from the front, inside the rings: the first look's side cameras stood in the outer ring's models)
  cam(p, { -40, Y + 30, C.cz + 110 }, { -90, Y + 18, C.cz - 10 }, 3.0)
  p.wait(3.0)
  p.say("gcrest.gather_1")
  cam(p, { 0, Y + 56, C.cz + 170 }, { 0, Y + 26, C.cz - 60 }, 3.0)
  p.wait(3.0)
  p.say("gcrest.gather_2")
  cam(p, { 40, Y + 30, C.cz + 110 }, { 90, Y + 18, C.cz - 10 }, 3.0)
  p.wait(3.0)
  p.say("gcrest.gather_3")
  -- the crest wakes
  cam(p, { 0, Y + 26, C.wes[2] + 50 }, { 0, Y + 18, C.wes[2] }, 1.5)
  p.wait(1.4)
  if p.sound then pcall(p.sound, 0x3CA) end
  if p.sceneShake then pcall(p.sceneShake, 0.35, 1.0) end
  p.say("gcrest.crest_wakes")
  for _, row in ipairs(M.GATHER) do if row[2] == 2 then cry(f, LG.BY_LQ[row[1]].species) end end
  -- MEWTWO and MEW
  M.clearSpawned(f)
  pcall(M.gather, f, true)
  cam(p, { 0, Y + 30, C.cz + 110 }, { 0, Y + 22, C.cz + 40 }, 2.0)
  p.wait(2.0)
  cry(f, 150)
  p.say("gcrest.mewtwo_1")
  cry(f, 151)
  p.say("gcrest.mew_1")
  p.say("gcrest.challenge")
  sceneOff(p)
  M.finalBattles(p, f)
  M.clearSpawned(f)
  p.unlock()
end

-- the two battles (asked first; a loss heals and keeps the challenge open: SEFA asks again)
function M.finalBattles(p, f)
  local s = GC.session
  local store = s.store
  if not p.yesno("gcrest.ready") then p.say("gcrest.later"); return false end
  for _, row in ipairs(M.FINAL) do
    local lq = row[1]
    if not fl(store, "gcrest.beat_" .. lq) then
      local r = p.wild("gems2.final_" .. lq)
      if r ~= "won" then p.speaker(nil); p.say("gcrest.lost"); return false end
      set(store, "gcrest.beat_" .. lq, true)
      p.speaker(nil)
      p.say(lq == "lq18" and "gcrest.beat_mewtwo" or "gcrest.beat_mew")
    end
  end
  -- the true ending
  f = fieldOf(s) or f
  placeWes(f)
  pcall(M.gather, f, true)
  local C = M.CROWN
  sceneOn(p)
  cam(p, { 0, C.y + 90, C.wes[2] + 160 }, { 0, C.y + 26, C.cz }, 0)
  p.wait(0.6)
  for _, row in ipairs(M.FINAL) do cry(f, LG.BY_LQ[row[1]].species) end
  p.say("gcrest.end_1")
  cam(p, { 0, C.y + 160, C.cz + 260 }, { 0, C.y + 30, C.cz }, 4.0)
  p.say("gcrest.end_2")
  p.wait(2.0)
  p.say("gcrest.end_3")
  set(store, "gcrest.done", true)
  pcall(store.setQuest, store, "gcrest", "done")
  p.giveItem(68, 5) -- (cpgems3: giveItem says its own "WES received" line - the second got_row line removed after the real-app run)
  M.stats.crest = M.stats.crest + 1
  sceneOff(p)
  return true
end

function M.sefaTalk(p)
  local s = GC.session
  local store = s and s.store
  if not store then return end
  p.speaker("sefa")
  if fl(store, "gcrest.done") then p.say("gcrest.sefa_after"); return end
  if not fl(store, "gcrest.asked") then
    p.say("gcrest.sefa_intro")
    set(store, "gcrest.asked", true)
    pcall(store.setQuest, store, "gcrest", "active")
  elseif fl(store, "gcrest.seen") then
    p.say("gcrest.sefa_again")
  end
  if not p.yesno("gcrest.sefa_go") then p.say("gcrest.sefa_wait"); return end
  p.speaker(nil)
  if fl(store, "gcrest.seen") then
    -- the gathering seen already: straight to the challenge on the crown
    p.lock()
    p.fade("out", 0.5)
    p.warp(M.CROWN.room, M.CROWN.entry)
    local f = fieldOf(s)
    placeWes(f)
    pcall(M.gather, f, true)
    p.fade("in", 0.6)
    p.say("gcrest.challenge")
    M.finalBattles(p, f)
    M.clearSpawned(f)
    p.unlock()
  else
    M.crestScene(p)
  end
end

-- ---- 7. THE FAMILIES' GIFTS (the lit mural panels) ----------------------------------------------------------------------
function M.panelTalk(p, id)
  local s = GC.session
  local store = s and s.store
  if not store then return end
  p.speaker(nil)
  if not fl(store, "gshrine.set_" .. id) then p.say("gsets.panel_dark"); return end
  if store:quest("gsets") == nil then pcall(store.setQuest, store, "gsets", "active") end
  set(store, "gsets.first", true)
  M.stats.sets = M.stats.sets + 1
  if id == "birds" then
    p.say("gsets.birds")
    if not fl(store, M.AERIE.been) then p.say("gsets.birds_unknown"); return end
    if p.yesno("gsets.birds_go") then set(store, "gsets.birds", true); M.checkSets(store); p.fade("out", 0.6); p.warp(M.AERIE.room, M.AERIE.entry); p.fade("in", 0.6) end
  elseif id == "regis" then
    if fl(store, "gsets.regis") then p.say("gsets.regis_empty"); return end
    p.say("gsets.regis")
    if p.sceneShake then pcall(p.sceneShake, 0.3, 0.8) end
    for _, it in ipairs(M.VAULT) do p.giveItem(it[1], it[2]) end
    p.say("gsets.regis_got")
    set(store, "gsets.regis", true)
    M.checkSets(store)
  elseif id == "eons" then
    p.say("gsets.eons")
    if not fl(store, "gsets.eons") then
      for _, it in ipairs(M.ISLET) do p.giveItem(it[1], it[2]) end
      p.say("gsets.eons_got")
      set(store, "gsets.eons", true)
      M.checkSets(store)
    end
    if p.yesno("gsets.eons_go") then p.fade("out", 0.6); p.warp(M.ISLES.room, M.ISLES.entry); p.fade("in", 0.6) end
  elseif id == "weather" then
    local on = store:var("gsets.calm") == true
    p.say(on and "gsets.calm_on" or "gsets.calm_off")
    if p.yesno(on and "gsets.calm_end" or "gsets.calm_start") then
      store:setVar("gsets.calm", not on); store.dirty = true
      set(store, "gsets.weather", true)
      M.checkSets(store)
      p.say(on and "gsets.calm_ended" or "gsets.calm_started")
    end
  end
end
function M.checkSets(store)
  local all = true
  for _, id in ipairs(M.GIFTS) do if not fl(store, "gsets." .. id) then all = false end end
  if all and store:quest("gsets") ~= "done" then pcall(store.setQuest, store, "gsets", "done") end
end

-- the CALM over the weather zones (wrapped once; off = the zones as always)
function M.installCalm()
  local ok, Z = pcall(require, "src.colosseum.plus.weather.WeatherZones2")
  if not ok or type(Z) ~= "table" or Z._cpgems2 then return end
  Z._cpgems2 = true
  local at0, room0 = Z.at, Z.room
  Z.at = function(...)
    if not M.OFF and M.calm(GC.session and GC.session.store) then M.stats.calm = M.stats.calm + 1; return nil, 0 end
    return at0(...)
  end
  Z.room = function(...)
    if not M.OFF and M.calm(GC.session and GC.session.store) then return nil end
    return room0(...)
  end
end

-- ---- 6. SPIRIT REMATCHES (a lit pedestal) -------------------------------------------------------------------------------
function M.pedLit(p, lq)
  local s = GC.session
  local store = s and s.store
  local g = LG.BY_LQ[lq]
  if not (store and g) then return end
  local v = { gem = g.gem, mon = g.name, types = GC.TYPE_WORDS[lq] or "" }
  p.speaker(nil)
  p.say("gshrine.story_" .. lq, v)
  if not fl(store, "gshrine.lit6") then return end
  if store:quest("gspirit") == nil then pcall(store.setQuest, store, "gspirit", "active") end
  local ok, why = M.spiritReady(store, lq)
  if not ok then p.say("gspirit.rested", v); return end
  if not p.yesno("gspirit.call", v) then return end
  p.say("gspirit.rises", v)
  local r = p.wild("gems2.spirit_" .. lq)
  local item, n = M.spiritResult(store, lq, r == "won")
  p.speaker(nil)
  if item then
    p.say("gspirit.won", v)
    p.giveItem(item, n) -- (cpgems3: giveItem says its own "WES received" line - no second got_row line)
    if fl(store, "gspirit.all") and store:quest("gspirit") ~= "done" then p.say("gspirit.all_done"); pcall(store.setQuest, store, "gspirit", "done") end
  else
    p.say("gspirit.lost", v)
  end
end

-- ---- 5. THE GEM RADAR ---------------------------------------------------------------------------------------------------
function M.radarTick(session, f, dt)
  local store = session.store
  if store:quest("gradar") ~= "active" or not (f and f.player and f.rec and f.rec.plusRoom) then return end
  M._radarT = (M._radarT or 0) + (dt or 0)
  if M._radarT < M.RADAR_EVERY then return end
  M._radarT = 0
  local pf = session.field
  if pf and pf.idle and not pf:idle(f) then return end
  local FS = require("src.colosseum.plus.finds.FindSparkle")
  M._pinged = M._pinged or {}
  -- a pinged find taken since: the radar helped
  for id, room in pairs(M._pinged) do
    if room == f.rec then
      local okT, taken = pcall(function() return store:flag(require("src.colosseum.plus.road.RoadFinds").flag(id)) end)
      if okT and taken then
        M._pinged[id] = nil
        local n = (tonumber(store:var("gradar.found")) or 0) + 1
        store:setVar("gradar.found", n); store.dirty = true
        set(store, "gradar.found1", true)
        M.stats.radarFinds = M.stats.radarFinds + 1
        if n >= M.RADAR_GOAL then set(store, "gradar.found3", true); pcall(store.setQuest, store, "gradar", "done"); pcall(session.toast, session, "GEM RADAR: three finds - SEFA will be glad to hear it.", 5) end
      end
    end
  end
  local n = LG.gemCount(store)
  local okL, list = pcall(FS.liveHidden, session, f)
  if not okL then return end
  local h, d = M.radarPick(list, f.player.x, f.player.z, M.radarReach(n))
  if h and M._pinged[h.id] == nil then
    M._pinged[h.id] = f.rec
    M.stats.pings = M.stats.pings + 1
    pcall(session.toast, session, ("GEM RADAR: your %d gem%s hum - something hidden lies %s, about %d steps."):format(n, n == 1 and "" or "s",
      M.bearing(f.player.x, f.player.z, h.x, h.z), math.max(1, math.floor(d / 8 + 0.5))), 5)
  end
end

-- ---- 3. THE OLD MOVES (a legendary home with its gem) -------------------------------------------------------------------
local function partyOf(f)
  local ok, LF = pcall(require, "src.colosseum.plus.light.LightField")
  return ok and LF.partyOf and LF.partyOf(f) or {}
end
function M.tutorScene(session, f, g, m)
  local store = session.store
  M._tutorTried = M._tutorTried or {}
  M._tutorTried[g.lq] = (M._tutorTried[g.lq] or 0) + 1
  local t = M.TUTOR[g.lq]
  session.runner:start("gtutor.home_" .. g.lq, { interactive = true, fn = function(p)
    p.lock()
    local pl = f.player
    local r = math.rad((pl.facing or 0) + 40)
    local ax, az = pl.x + math.sin(r) * 26, pl.z + math.cos(r) * 26
    sceneOn(p)
    local okA, a = pcall(M.spawn, f, g.species, ax, pl.y or 0, az, math.deg(math.atan2(pl.x - ax, pl.z - az)), 34)
    cam(p, { pl.x - 40, (pl.y or 0) + 30, pl.z + 60 }, { (pl.x + ax) / 2, (pl.y or 0) + 14, (pl.z + az) / 2 }, 0)
    p.wait(0.4)
    cry(f, g.species)
    local v = { mon = g.name, gem = g.gem, move = t[2] }
    p.speaker(nil)
    p.say("gtutor.remember", v)
    local res = M.teach(m, g.lq)
    if res == "full" then
      local names = {}
      for k, mv in ipairs(m.moves or {}) do
        local nm
        pcall(function() nm = require("src.colosseum.plus.hm.HmObstacles").moveName(f, type(mv) == "table" and mv.id or mv) end)
        names[k] = nm or ("MOVE " .. k)
      end
      names[#names + 1] = "KEEP ALL"
      local k = p.choose("gtutor.forget", names, v)
      if k and k <= #(m.moves or {}) then
        local okR = require("src.colosseum.plus.hm.HmCore").replace({}, m, k, t[1])
        res = okR and "learned" or "full"
      end
    end
    if res == "learned" or res == "known" then
      set(store, "gtutor." .. g.lq, true)
      set(store, "gtutor.first", true)
      M.stats.taught = M.stats.taught + 1
      pcall(function() local sh = f.scripts and f.scripts.shop; if sh then sh:save() end end)
      p.say(res == "known" and "gtutor.known" or "gtutor.learned", v)
      local all = true
      for _, h in ipairs(LG.GEMS) do if not fl(store, "gtutor." .. h.lq) then all = false end end
      if all then pcall(store.setQuest, store, "gtutor", "done") end
    else
      p.say("gtutor.later", v)
    end
    if okA and a then for i, b in ipairs(f.npcs or {}) do if b == a then table.remove(f.npcs, i); break end end end
    sceneOff(p)
    p.unlock()
  end })
end
function M.tutorTick(session, f)
  local store = session.store
  if store:quest("gtutor") ~= "active" or not (f and f.player and f.rec and f.rec.plusRoom) then return end
  local def = session.field and session.field.roomSet and session.field:roomSet(f)
  local g = def and LG.BY_ROOM[def.id]
  if not g or fl(store, "gtutor." .. g.lq) or not fl(store, "home1." .. g.lq) or not LG.hasGem(store, g.lq) then return end
  if M._tutorTried and (M._tutorTried[g.lq] or 0) > 2 then return end
  local pf = session.field
  if not (pf.idle and pf:idle(f)) or (f.events and f.events.phase) then return end
  local x, z = LG.spotOf(def, g)
  if not x then return end
  local dx, dz = f.player.x - x, f.player.z - z
  if dx * dx + dz * dz > LG.HOME_R * LG.HOME_R then return end
  local m = LG.purifiedIn(partyOf(f))[g.lq]
  if not m then return end
  M.tutorScene(session, f, g, m)
end

-- ---- content load: the real talks in place of the data files' stand-ins -------------------------------------------------
function M.apply(c)
  if M.OFF or type(c) ~= "table" or type(c.quests) ~= "table" then return false end
  local q = c.quests.gcrest
  if q and q.scripts and not q._cpgems2 then
    q._cpgems2 = true
    q.scripts.talk_sefa = function(p) local ok, err = pcall(M.sefaTalk, p); if not ok then M.stats.err = tostring(err); error(err, 0) end end
  end
  local h = c.quests.gshrine
  if h and h.scripts and not h._cpgems2 then
    h._cpgems2 = true
    for _, id in ipairs(M.GIFTS) do
      h.scripts["panel_" .. id] = function(p) local ok, err = pcall(M.panelTalk, p, id); if not ok then M.stats.err = tostring(err); error(err, 0) end end
    end
  end
  if not GC._cpgems2 then
    GC._cpgems2 = true
    local ped0 = GC.pedTalk
    GC.pedTalk = function(p, lq)
      local store = GC.session and GC.session.store
      if not M.OFF and store and GC.isLit(store, lq) then return M.pedLit(p, lq) end
      return ped0(p, lq)
    end
  end
  M.stats.applied = M.stats.applied + 1
  return true
end

-- a quest given by its mail is under way (the journal's ACTIVE list)
function M.syncQuests(store)
  for qid, mid in pairs(M.QUESTS) do
    if store:quest(qid) == nil and store:var("plus.mail_" .. qid .. "_" .. mid) then pcall(store.setQuest, store, qid, "active"); store.dirty = true end
  end
end

-- ---- per frame (GemCrafts.tick's "-- cpgems2" line) ---------------------------------------------------------------------
function M.tick(session, f, dt)
  if M.OFF or not (session and session.store) then return end
  local c = session.watcher and session.watcher.content
  if c and M._content ~= c then pcall(M.apply, c); M._content = c end
  M.installCalm()
  M._qt = (M._qt or 0) + (dt or 0)
  if M._qt >= 0.5 then M._qt = 0; pcall(M.syncQuests, session.store) end
  local ok, err = pcall(M.radarTick, session, f, dt)
  if not ok then M.stats.err = tostring(err) end
  ok, err = pcall(function() require("src.colosseum.plus.legends.GemCrafts3").tick(session, f, dt) end) -- cpgems3: the weather stones (sky, hour, hidden spots, the set gems)
  if not ok then M.stats.err = tostring(err) end
  if session.runner and session.runner.busy and session.runner:busy() then return end
  ok, err = pcall(M.tutorTick, session, f)
  if not ok then M.stats.err = tostring(err) end
end

return M
