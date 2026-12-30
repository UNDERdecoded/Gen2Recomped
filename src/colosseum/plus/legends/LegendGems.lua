-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-HOMECOMING-1 (-- cphome1; user 2026-12-26: "In the post game if you catch purify and take them back to
-- the locations they were captured you should get a special item", then: each captured legendary leaves a GEM at its
-- capture spot, and "Make it so you need the keys you get from the normal areas and some gem the legendaries dropped
-- rather than moving around the ways the keys are given now"). COLOSSEUM_PLUS.md 8 "Gems and homecomings".
--
-- 1. THE GEMS. Every legendary quest's legendary (LQ01-LQ16) leaves a GEM where it was snagged: a HIDDEN FIND (the disc's
--    own ground sparkle, finds/FindSparkle) at its CAPTURE SPOT = the boss NPC's spot in the room + SPOT_OFF u along the
--    boss's facing (where Wes stood for the fight). It is there only once the legendary is snagged (shadow.snag_<sh>) or
--    gone for good (<lq>.gone: it dropped the gem as it fled, so nothing can soft-lock). Taken once: + flags lgem.<lq> and
--    items.has_<gem key> (a KEY ITEMS row, plus/items/PlusItems' pattern: lent to the bag while it is open, never in the
--    slot's bag data). Gems are NEVER used up.
-- 2. JIRACHI (LQ13) and CELEBI (LQ15) - only these two hunts get a new condition (their quest's offer AND their area
--    door's `when`): the other legendaries' gems + some of the KEY ITEMS the normal areas already give (M.NEED). The
--    existing key quests, givers and the order of every other hunt are untouched. Saves already into either hunt keep it.
--    JIRACHI cannot need DEOXYS' gem: LQ14 already opens only after JIRACHI's snag (quests/lq14.lua).
-- 3. HOMECOMING (side quest "home1", given by DR. ISCA on the AERIE II's research deck once a purified legendary has been in
--    the party after the credits; her P*DA mail first): a PURIFIED legendary in the party (any slot; purified, no longer a
--    Shadow - a traded-in or boxed one counts once it is in the party) brought into its capture room near the spot plays a
--    short scene (it steps out, its cry, a glow of the memory, it finds something) and gives M.GEMS[i].item + raises its
--    friendship to 255; once per legendary (home1.<lq>).
-- Old saves: the first tick per store grants the gems of every legendary already snagged / gone (lgem.migrated).
-- Reusable checks (CPLUS-GEMS-1): M.hasGem(store, species | "lq04"), M.gemCount(store), PlusCond { gem = .. } / { gems = n }.
-- Hooks (one tagged line each): LegendKeys.apply (M.apply), LegendField.tick (M.tick), PlusCond (M.test / M.why).
-- Original code and words; no disc data (item / species numbers are references).

local M = {}
M.OFF = false
M.ROW_BASE = 0x7EE0          -- gem rows 0x7EE1 .. 0x7EF2 (ROW_BASE + the LQ number; LQ17 MEW, LQ18 MEWTWO last)
M.SPOT_OFF = 24              -- u in front of the boss
M.HOME_R = 70                -- u around the spot: the homecoming starts
M.stats = { applied = 0, gated = 0, taken = 0, migrated = 0, homes = 0, injected = 0 }

-- the id table: lq, species (the disc's internal number, as data/shadow/legendaries.lua), snag flag, capture room + boss NPC,
-- gem key / name, the homecoming item (disc item rows by reference) and its count; row = ROW_BASE + index
M.GEMS = {
  { lq = "lq01", species = 144, name = "ARTICUNO", snag = "sh12", room = "plus:lq01_chamber", npc = "lq01_halvard", key = "gem_rime", gem = "RIME GEM", item = 179, n = 1 },
  { lq = "lq02", species = 145, name = "ZAPDOS", snag = "sh15", room = "plus:lq02_mesa", npc = "lq02_liesel", key = "gem_storm", gem = "STORM GEM", item = 183, n = 1 },
  { lq = "lq03", species = 146, name = "MOLTRES", snag = "sh17", room = "plus:lq03_depot", npc = "lq03_kilner", key = "gem_ember", gem = "EMBER GEM", item = 196, n = 1 },
  { lq = "lq04", species = 405, name = "GROUDON", snag = "sh27", room = "plus:lq04_rig", npc = "lq04_kessit", key = "gem_magma", gem = "MAGMA GEM", item = 186, n = 1,
    cam = { 52, 30, -6 } }, -- cphome3: side-on close camera (the default one sat inside the rig's lava fall: an orange screen)
  { lq = "lq05", species = 404, name = "KYOGRE", snag = "sh29", room = "plus:lq05_cage", npc = "lq05_ondra", key = "gem_tide", gem = "TIDE GEM", item = 219, n = 1 },
  { lq = "lq06", species = 407, name = "LATIAS", snag = "sh30", room = "plus:saltwind_isles", npc = "lq06_hask", key = "gem_eon_rose", gem = "ROSE EON GEM", item = 191, n = 1 },
  { lq = "lq07", species = 408, name = "LATIOS", snag = "sh31", room = "plus:wreck_cabin", npc = "lq07_rell", key = "gem_eon_azure", gem = "AZURE EON GEM", item = 191, n = 1 },
  { lq = "lq08", species = 249, name = "LUGIA", snag = "sh32", room = "plus:morrow_hold", npc = "lq08_morrow", key = "gem_silver", gem = "SILVER GEM", item = 200, n = 1 },
  { lq = "lq09", species = 406, name = "RAYQUAZA", snag = "sh33", room = "plus:lq09_crown", npc = "lq09_skell", key = "gem_sky", gem = "SKY GEM", item = 198, n = 1 },
  { lq = "lq10", species = 401, name = "REGIROCK", snag = "sh34", room = "plus:lq10_vault", npc = "lq10_crag", key = "gem_boulder", gem = "BOULDER GEM", item = 187, n = 1 },
  { lq = "lq11", species = 402, name = "REGICE", snag = "sh35", room = "plus:lq11_vault", npc = "lq11_rime", key = "gem_glacier", gem = "GLACIER GEM", item = 180, n = 1 },
  { lq = "lq12", species = 403, name = "REGISTEEL", snag = "sh36", room = "plus:lq12_chamber", npc = "lq12_vossler", key = "gem_iron", gem = "IRON GEM", item = 189, n = 1 },
  { lq = "lq13", species = 409, name = "JIRACHI", snag = "sh38", room = "plus:lq13_dome", npc = "lq13_vesk", key = "gem_wish", gem = "WISH GEM", item = 197, n = 1 },
  { lq = "lq14", species = 410, name = "DEOXYS", snag = "sh39", room = "plus:lq14_lab3", npc = "lq14_marrick", key = "gem_meteor", gem = "METEOR GEM", item = 71, n = 2 },
  { lq = "lq15", species = 251, name = "CELEBI", snag = "sh40", room = "plus:lq15_heart", npc = "lq15_fenn", key = "gem_time", gem = "TIME GEM", item = 184, n = 1 },
  { lq = "lq16", species = 250, name = "HO-OH", snag = "sh41", room = "plus:e12_crown", npc = "lq16_cinder", key = "gem_rainbow", gem = "RAINBOW GEM", item = 45, n = 1 },
  -- MEW (LQ17, THE COLLECTOR's vault, E13) and MEWTWO (LQ18, the GLASS LABYRINTH's heart, E14): the first rescues, before the
  -- credits. `face` = the spot's direction when the boss stands with its back to Wes (the COLLECTOR faces his cradle)
  { lq = "lq17", species = 151, name = "MEW", snag = "sh45", room = "plus:e13_vault", npc = "e13_collector", face = 0, key = "gem_gene", gem = "GENE GEM", item = 68, n = 3 },
  { lq = "lq18", species = 150, name = "MEWTWO", snag = "sh46", room = "plus:e14_heart", npc = "e14_vane", key = "gem_psyche", gem = "PSYCHE GEM", item = 1, n = 1 },
}
M.BY_LQ, M.BY_SPECIES, M.BY_ROOM = {}, {}, {}
for i, g in ipairs(M.GEMS) do
  g.row = M.ROW_BASE + i
  M.BY_LQ[g.lq] = g
  M.BY_SPECIES[g.species] = g
  M.BY_ROOM[g.room] = g
end

-- the two sealed hunts: the gems they need + the existing area keys (legendKey of the named quest) they need, the area door
M.NEED = {
  -- (MEW and MEWTWO are rescued before the credits - always before these two - so their gems count too)
  lq13 = { open = "lgem.j_open", gems = { "lq01", "lq02", "lq03", "lq04", "lq05", "lq06", "lq07", "lq08", "lq09", "lq10", "lq11", "lq12", "lq16", "lq17", "lq18" },
    keys = { "lq13", "lq08", "lq09" }, -- STAR CHART (E8), STORM GLASS (LQ08's key quest), GALE KEY (LQ09's key quest)
    keep = { "lq13.asked", "lq13.beat_vesk", "lq13.done", "lq13.snagged", "shadow.snag_sh38" },
    door = { room = "plus:e8_grounds", door = "to_dome" }, script = "lgem.sealed_j" },
  lq15 = { open = "lgem.c_open", gems = { "lq01", "lq02", "lq03", "lq04", "lq05", "lq06", "lq07", "lq08", "lq09", "lq10", "lq11", "lq12", "lq13", "lq14", "lq16", "lq17", "lq18" },
    keys = { "lq15", "lq16", "lq10" }, -- HOURS KEY (LQ15's key quest), CROWN KEY (LQ16's key quest), SEAL KEYSTONE (LQ10's key quest)
    keep = { "lq15.asked", "lq15.beat_fenn", "lq15.done", "lq15.snagged", "shadow.snag_sh40" },
    door = { room = "plus:e9_shift", door = "to_lq15_grove" }, script = "lgem.sealed_c" },
}

-- ---- pure ------------------------------------------------------------------------------------------------------------
local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end

function M.gemOf(x)
  if type(x) == "number" then return M.BY_SPECIES[x] end
  return M.BY_LQ[x]
end
function M.ownFlag(g) return "lgem." .. g.lq end
function M.findId(g) return "lgem_" .. g.lq end
local function fl(store, k) local ok, v = pcall(store.flag, store, k); return ok and v and true or false end
function M.hasGem(store, x) local g = M.gemOf(x); return (store and g and fl(store, M.ownFlag(g))) or false end
function M.gemCount(store)
  local n = 0
  for _, g in ipairs(M.GEMS) do if M.hasGem(store, g.lq) then n = n + 1 end end
  return n
end
-- captured (snagged) or gone for good: the gem lies at the spot
function M.left(store, g) return store and (fl(store, "shadow.snag_" .. g.snag) or fl(store, g.lq .. ".gone")) or false end
-- cpfix1: HELD = any of the gem's owned marks: lgem.<lq>, its KEY ITEMS row (items.has_<key> - what the bag shows) or its
-- find taken (roads2._find_lgem_<lq>, RoadFinds' generic pick). A gem only partly marked (e.g. the bag row given without
-- lgem.<lq>) was still "findable": its sparkle + its travel-map GEM mark (legends/SpotMarks) stayed while the bag held it.
function M.held(store, g)
  if not (store and g) then return false end
  return M.hasGem(store, g.lq) or fl(store, "items.has_" .. g.key) or fl(store, "roads2._find_" .. M.findId(g))
end
function M.findable(store, g) return M.left(store, g) and not M.held(store, g) end -- cpfix1: was not M.hasGem (lgem.<lq> only)

-- PlusCond: { gem = species | "lqNN" } (that gem held), { gems = n } (at least n gems)
function M.test(c, ctx)
  local f = ctx and ctx.flag or function() return false end
  if c.gem ~= nil then
    local g = M.gemOf(c.gem)
    local v = g and f(M.ownFlag(g)) and true or false
    if c.is == false then return not v end
    return v
  end
  local n = 0
  for _, g in ipairs(M.GEMS) do if f(M.ownFlag(g)) then n = n + 1 end end
  if c.is == false then return n < (c.gems or 0) end
  return n >= (c.gems or 0)
end
function M.why(c, ctx)
  if c.gem ~= nil then local g = M.gemOf(c.gem); return ("needs the %s"):format(g and g.gem or "gem") end
  return ("needs %d legendary gems"):format(c.gems or 0)
end

-- the boss's spot + SPOT_OFF along its facing (f = 0 faces +z) -> x, z (nil when the room has no such NPC)
function M.spotOf(def, g)
  for _, e in ipairs(def and def.npcs or {}) do
    if e.id == g.npc and type(e.x) == "number" and type(e.z) == "number" then
      local r = math.rad(g.face or e.f or 0)
      return e.x + math.sin(r) * M.SPOT_OFF, e.z + math.cos(r) * M.SPOT_OFF, e.y
    end
  end
  return nil
end

-- the REQUIREMENT of a sealed hunt (pure flags): its gems + the HAVE of each named quest's legendKey
function M.require(c, need)
  local l = {}
  for _, lq in ipairs(need.gems) do l[#l + 1] = { flag = "lgem." .. lq } end
  local LK = require("src.colosseum.plus.legends.LegendKeys")
  for _, qid in ipairs(need.keys) do
    local q = c and c.quests and c.quests[qid]
    if q and type(q.legendKey) == "table" then l[#l + 1] = LK.have(q.legendKey) end
  end
  return { all = l }
end
-- the GATE: the requirement, or the hunt already opened / a save already in it
function M.gate(c, need)
  local l = { M.require(c, need), { flag = need.open } }
  for _, k in ipairs(need.keep) do l[#l + 1] = { flag = k } end
  return { any = l }
end

local function findIn(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end

-- ---- the content pass (LegendKeys.apply's "-- cphome1" line, after its locks) ----------------------------------------
function M.apply(c)
  if M.OFF or type(c) ~= "table" or type(c.quests) ~= "table" then return false end
  M.stats.applied = M.stats.applied + 1
  local LK = require("src.colosseum.plus.legends.LegendKeys")
  for qid, need in pairs(M.NEED) do
    local q = c.quests[qid]
    local G = M.gate(c, need)
    if q and not q._lgem then
      q._lgem = true
      q.offer = q.offer and { all = { copy(q.offer), G } } or G
      M.stats.gated = M.stats.gated + 1
    end
    if q then -- (doors on their own mark: a later room pass - polishD's door builds - may hand back a fresh door table)
      local d = need.door
      for hi = 1, 2 do
        local h = (hi == 1) and (c.overlays and c.overlays[d.room]) or (c.rooms and c.rooms[d.room])
        local e = h and findIn(h.doors, d.door)
        if e and not e._lgem then
          e._lgem = true
          e.when = e.when and { all = { copy(e.when), copy(G) } } or copy(G)
          -- the sealed door's line: Wes holds the hunt's own area key but not yet everything else (the door stays shut)
          h.triggers = h.triggers or {}
          if not findIn(h.triggers, "lgem_seal_" .. qid) then
            local own = c.quests[need.keys[1]] and c.quests[need.keys[1]].legendKey
            local r = (e.r or 10) + 16
            local w = { { flag = need.open, is = false }, { flag = need.keep[1], is = false } }
            if own then w[#w + 1] = LK.have(own) end
            h.triggers[#h.triggers + 1] = { id = "lgem_seal_" .. qid, x = e.x, y = e.y or 0, z = e.z, w = r, d = r, h = 4000, script = need.script, when = { all = w } }
          end
          M.stats.gated = M.stats.gated + 1
          break
        end
      end
    end
  end
  -- DR. ISCA hands out both new quests and tells the gem count: her talk (quests/cpaerie2k.lua) runs first, then ours
  local ik = c.quests.cpaerie2k
  local fn = ik and ik.scripts and ik.scripts.talk_isca
  if type(fn) == "function" and not ik._lgem then
    ik._lgem = true
    ik.scripts.talk_isca = function(p, arg)
      fn(p, arg)
      local ok, err = pcall(M.iscaMore, p)
      if not ok then M.stats.iscaErr = tostring(err) end
    end
  end
  pcall(function() require("src.colosseum.plus.legends.GemCrafts3").apply(c) end) -- cpgems3: the WEATHER STONES on their roads + their talks (legends/GemCrafts3)
  return true
end

-- ---- the item rows (plus/items/PlusItems: owned = items.has_<key>, lent to KEY ITEMS while the bag is open) -----------
function M.installItems(PI)
  if type(PI) ~= "table" or type(PI.ROWS) ~= "table" then return false end
  for _, g in ipairs(M.GEMS) do
    if PI.ROWS[g.row] == nil then
      local r = { key = g.key, id = g.row, gem = g.lq }
      PI.ROWS[g.row] = r
      if PI.BY_KEY then PI.BY_KEY[g.key] = r end
    end
  end
  return true
end

function M.grant(store, g)
  store:setFlag(M.ownFlag(g), true)
  store:setFlag("items.has_" .. g.key, true)
  store:setFlag("roads2._find_" .. M.findId(g), true)
  store.dirty = true
end

-- old saves: the gems of every legendary already snagged / gone, once per save
function M.migrate(store)
  if not store or fl(store, "lgem.migrated") then return 0 end
  local n = 0
  for _, g in ipairs(M.GEMS) do
    if M.findable(store, g) then M.grant(store, g); n = n + 1 end
  end
  store:setFlag("lgem.migrated", true)
  store.dirty = true
  M.stats.migrated = M.stats.migrated + n
  return n
end

-- ---- runtime helpers --------------------------------------------------------------------------------------------------
local function cond(session, c, f)
  local pf = session and session.field
  if not (pf and pf.cond) then return false end
  local ok, v = pcall(pf.cond, pf, c, f)
  return ok and v and true or false
end
local function credits(session, f) return cond(session, { credits = true }, f) end

-- the party's purified legendaries (members): { [lq] = member }
function M.purifiedIn(party)
  local out = {}
  local okR, Rules = pcall(require, "src.colosseum.plus.light.LightRules")
  for _, m in ipairs(party or {}) do
    local g = type(m) == "table" and not m.egg and M.BY_SPECIES[m.species]
    if g then
      local shadow = (okR and Rules.isShadow(m)) or (m.shadow ~= nil and m.shadow ~= 0 and m.shadow ~= false)
      if m.purified and not shadow and not out[g.lq] then out[g.lq] = m end
    end
  end
  return out
end
local function party(f)
  local ok, LF = pcall(require, "src.colosseum.plus.light.LightField")
  return ok and LF.partyOf and LF.partyOf(f) or {}
end

-- keep the room's gem find in its finds list only while it can be taken (finds/FindSparkle shows it, RoadFinds' pick finds it)
function M.syncFind(session, f, def)
  local g = def and M.BY_ROOM[def.id]
  if not g then return end
  local store = session.store
  local want = M.findable(store, g)
  local id = M.findId(g)
  def.finds = def.finds or {}
  local at
  for i, e in ipairs(def.finds) do if e.id == id then at = i; break end end
  if want and not at then
    local x, z = M.spotOf(def, g)
    if x then
      def.finds[#def.finds + 1] = { id = id, hidden = true, x = x, z = z, item = g.row, gem = g.lq }
      M.stats.injected = M.stats.injected + 1
    end
  elseif at and not want then
    table.remove(def.finds, at)
  end
end

-- the A press on a gem's sparkle (RoadFinds.pressA wrapped once): our scene, never the bag-data give
function M.installPress()
  local okR, RF = pcall(require, "src.colosseum.plus.road.RoadFinds")
  if not okR or RF._lgem then return end
  RF._lgem = true
  local o = RF.pressA
  RF.pressA = function(s, f, set, ...)
    if not M.OFF and s and s.store and f and f.player and set and set.finds then
      local store = s.store
      local e, done = RF.pick(set.finds, f.player, function(id) return store:flag(RF.flag(id)) end)
      if e and e.gem and not done and M.BY_LQ[e.gem] then return M.takeGem(s, f, M.BY_LQ[e.gem]) end
    end
    return o(s, f, set, ...)
  end
end

local function sceneOn(p) if p.sceneBars then pcall(p.sceneBars, true) end end
local function sceneOff(p)
  if p.sceneEnd then pcall(p.sceneEnd, 0.6); p.wait(0.7) end
  if p.sceneBars then pcall(p.sceneBars, false) end
end
local function cam(p, eye, at, secs) if p.sceneCam then pcall(p.sceneCam, { eye = eye, at = at, secs = secs or 0 }) end end

-- the vars of the gem lines
function M.vars(store, g)
  local n = M.gemCount(store)
  return { mon = g and g.name or "", gem = g and g.gem or "", n = tostring(n), left = tostring(#M.GEMS - n) }
end

function M.takeGem(s, f, g)
  if not (s.runner and M.findable(s.store, g)) then return false end
  local store = s.store
  local pl = f.player
  local px, py, pz = pl.x, pl.y or 0, pl.z
  local c = s.watcher and s.watcher.content
  s.runner:start("lgem.found_" .. g.lq, { interactive = true, fn = function(p)
    p.lock()
    sceneOn(p)
    local co = g.cam or { 30, 34, 42 } -- cphome3: a gem may name its own close camera offset (lq04: the lava fall stands behind Wes)
    cam(p, { px + co[1], py + co[2], pz + co[3] }, { px, py + 4, pz }, 0)
    p.wait(0.5)
    p.speaker(nil)
    p.say("lgem.found", M.vars(store, g))
    M.grant(store, g)
    M.stats.taken = M.stats.taken + 1
    if p.sound then pcall(p.sound, 0x3CA) end
    p.say("items.got_row", { item = g.gem })
    -- where it points: the camera follows its light up into the sky
    cam(p, { px, py + 20, pz + 70 }, { px, py + 150, pz - 260 }, 2.2)
    p.wait(2.4)
    p.speaker("rui")
    local v = M.vars(store, g)
    local jOk = store:flag("lgem.j_open") or cond(s, M.require(c, M.NEED.lq13), f)
    local cOk = store:flag("lgem.c_open") or cond(s, M.require(c, M.NEED.lq15), f)
    if cOk then p.say("lgem.points_celebi", v) elseif jOk then p.say("lgem.points_jirachi", v) else p.say("lgem.points_more", v) end
    p.speaker(nil)
    sceneOff(p)
    p.unlock()
  end })
  return true
end

-- the legendary standing beside Wes for the homecoming (LegendField's way: its disc battle model by species, idle clip)
function M.spawn(f, sp, x, y, z, facing)
  local S = require("src.colosseum.field.FieldSummary17")
  local d = S.data(f)
  local archive = d and S.archiveFor(d, sp, 0)
  local rec = archive and S.record(f, archive)
  if not rec then return nil end
  local A = require("src.colosseum.field.FieldActor")
  local okM, mdl = pcall(A.model, f, rec)
  if not (okM and mdl and mdl.mesh) then return nil end
  local a = A.new(mdl, nil, x, y or 0, z, facing or 0)
  local info = d.models and d.models[archive]
  if info and info.idle and mdl.anims and info.idle + 1 <= #mdl.anims.clips then a.clipIx = info.idle + 1; a.clip = A.clip(mdl, a.clipIx) or false end
  local mh = (mdl.rec and mdl.rec.bmax and mdl.rec.bmin) and (mdl.rec.bmax[2] - mdl.rec.bmin[2]) or 17
  local sc = require("src.colosseum.plus.legends.LegendField").scaleFor(mh, 34)
  a.world = function(self)
    local r = math.rad(self.facing)
    local c, sn = math.cos(r) * sc, math.sin(r) * sc
    return { c, 0, sn, self.x, 0, sc, 0, self.y, -sn, 0, c, self.z, 0, 0, 0, 1 }
  end
  a.radius, a.homecoming = 0, sp
  pcall(function() require("src.colosseum.plus.intro.CpcFieldAct").attach(a, sp, sc, f) end) -- cpcanim3: planted feet, breath, eyes on Wes
  f.npcs = f.npcs or {}
  f.npcs[#f.npcs + 1] = a
  pcall(function() require("src.colosseum.battle.fx.Ptcl12").attachField(a, f, archive) end)
  return a
end
local function despawn(f, a)
  if not (f and f.npcs and a) then return end
  for i, b in ipairs(f.npcs) do if b == a then table.remove(f.npcs, i); return end end
end

function M.homecoming(session, f, g, m)
  local store = session.store
  local pl = f.player
  local px, py, pz, pf0 = pl.x, pl.y or 0, pl.z, pl.facing or 0
  local r = math.rad(pf0 + 40)
  local ax, az = px + math.sin(r) * 26, pz + math.cos(r) * 26
  M.tried = M.tried or {}
  M.tried[g.lq] = (M.tried[g.lq] or 0) + 1
  session.runner:start("home1.home_" .. g.lq, { interactive = true, fn = function(p)
    p.lock()
    p.wait(0.2)
    sceneOn(p)
    local okA, a = pcall(M.spawn, f, g.species, ax, py, az, math.deg(math.atan2(px - ax, pz - az)))
    a = okA and a or nil
    cam(p, { px - 40, py + 30, pz + 60 }, { (px + ax) / 2, py + 14, (pz + az) / 2 }, 0)
    p.wait(0.4)
    p.speaker(nil)
    p.say("home1.out", { mon = g.name })
    pcall(function() require("src.colosseum.field.Evo31").cry(f, g.species) end)
    pcall(function() require("src.colosseum.plus.intro.CpcFieldAct").stir(a, 1) end) -- cpcanim3: its head goes up with the cry
    p.wait(1.0)
    if p.sceneShake then pcall(p.sceneShake, 0.35, 0.8) end
    cam(p, { ax + 50, py + 18, az + 30 }, { ax, py + 18, az }, 2.0)
    p.wait(2.2)
    p.say("home1.memory_" .. g.lq, { mon = g.name })
    p.say("home1.memory", { mon = g.name })
    p.speaker("rui")
    p.say("home1.rui", { mon = g.name })
    p.speaker(nil)
    p.say("home1.found", { mon = g.name })
    store:setFlag("home1." .. g.lq, true)
    store.dirty = true
    p.giveItem(g.item, g.n or 1)
    if type(m) == "table" then
      m.friendship = 255
      pcall(function() local sh = f.scripts and f.scripts.shop; if sh then sh:save() end end)
    end
    p.say("home1.bond", { mon = g.name })
    M.stats.homes = M.stats.homes + 1
    local all = true
    for _, h in ipairs(M.GEMS) do if not store:flag("home1." .. h.lq) then all = false end end
    if all then pcall(store.setQuest, store, "home1", "done") end
    despawn(f, a)
    sceneOff(p)
    p.unlock()
  end })
end

-- DR. ISCA's extra lines (after her own talk): the two quests, the gem count
function M.iscaMore(p)
  local s = M.session
  local store = s and s.store
  if not store then return end
  local f = s.field and s.field:field()
  if not credits(s, f) then return end
  p.speaker("isca")
  if store:flag("home1.seen_pure") and not store:flag("home1.asked") then
    p.say("home1.isca_offer")
    store:setFlag("home1.asked", true)
    pcall(store.setQuest, store, "home1", "active")
  end
  if (store:flag("lgem.can_find") or M.gemCount(store) > 0) and not store:flag("lgem.asked") then
    p.say("lgem.isca_offer")
    store:setFlag("lgem.asked", true)
    pcall(store.setQuest, store, "lgem", "active")
  end
  if store:flag("lgem.asked") then
    local have = {}
    for _, g in ipairs(M.GEMS) do if M.hasGem(store, g.lq) then have[#have + 1] = g.gem end end
    local v = M.vars(store, nil)
    v.list = #have > 0 and table.concat(have, ", ") or "none yet"
    p.say("lgem.isca_count", v)
    if store:flag("lgem.c_open") then p.say("lgem.isca_celebi")
    elseif store:flag("lgem.j_open") then p.say("lgem.isca_jirachi")
    else p.say("lgem.isca_need") end
  end
  store.dirty = true
end

-- ---- per frame (LegendField.tick's "-- cphome1" line) -------------------------------------------------------------------
function M.tick(session, f, dt)
  if M.OFF or not (session and session.store) then return end
  M.session = session
  local store = session.store
  local c = session.watcher and session.watcher.content
  if c and M._content ~= c then
    pcall(M.apply, c)
    local okP, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
    if okP then M.installItems(PI) end
    M._content = c
  end
  M.installPress()
  if M._store ~= store then M._store = store; M.tried = {}; pcall(M.migrate, store) end
  if not f then return end
  M._t = (M._t or 0) + (dt or 0)
  if M._t >= 0.5 then
    M._t = 0
    for _, need in pairs(M.NEED) do
      if not store:flag(need.open) and c and cond(session, M.require(c, need), f) then store:setFlag(need.open, true); store.dirty = true end
    end
    local post = credits(session, f)
    if post and not store:flag("lgem.can_find") then
      for _, g in ipairs(M.GEMS) do if M.left(store, g) then store:setFlag("lgem.can_find", true); store.dirty = true; break end end
    end
    if post then
      local pure = M.purifiedIn(party(f))
      if next(pure) and not store:flag("home1.seen_pure") then store:setFlag("home1.seen_pure", true); store.dirty = true end
    end
    for _, g in ipairs(M.GEMS) do -- cpfix1: a gem held by only some of its marks gets all of them (count / seals / bag agree)
      if not M.hasGem(store, g.lq) and M.held(store, g) then M.grant(store, g); M.stats.completed = (M.stats.completed or 0) + 1 end
    end
    if store:var("lgem.count") ~= M.gemCount(store) then store:setVar("lgem.count", M.gemCount(store)) end
  end
  local def = f.rec and f.rec.plusRoom and session.field and session.field.roomSet and session.field:roomSet(f)
  if not (def and M.BY_ROOM[def.id]) then return end
  pcall(M.syncFind, session, f, def)
  -- the homecoming: after the credits, the quest given, a purified legendary in the party, near its spot
  local g = M.BY_ROOM[def.id]
  if store:flag("home1." .. g.lq) or not store:flag("home1.asked") then return end
  if M.tried and (M.tried[g.lq] or 0) > 3 then return end
  local pf = session.field
  if not (pf.idle and pf:idle(f)) or (f.events and f.events.phase) or not f.player then return end
  local x, z = M.spotOf(def, g)
  if not x then return end
  local dx, dz = f.player.x - x, f.player.z - z
  if dx * dx + dz * dz > M.HOME_R * M.HOME_R then return end
  if not credits(session, f) then return end
  local m = M.purifiedIn(party(f))[g.lq]
  if not m then return end
  M.homecoming(session, f, g, m)
end

return M
