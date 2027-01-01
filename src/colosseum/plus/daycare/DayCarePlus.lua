-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DEX round 2: THE AGATE DAY-CARE AT RUN TIME (COLOSSEUM_PLUS.md section 6). + runs only.
--
--   * STEPS: on foot one step per 7.0 u walked (the game's own step, field/Heart44); on the open road's
--     bike one step per RIDE STEP (road/RoadPatch: 1 per 120 u ridden, OR-D8 - about 2 a second at
--     cruising speed, close to walking's ~2.7, and ~300 a segment, N7's 250 per journey). Each step: the
--     residents' EXP (+1), Emerald's egg roll (DayCareRules.eggRoll on the second resident's steps), the
--     party's egg counter (DayCareRules.eggStep: every 256th step a cycle off; Flame Body / Magma Armor 2).
--     No steps while a battle, a scene or the hatch runs.
--   * THE DAY-CARE's people (+ quest "daycare"): p.dc.lady() (deposit / withdraw: Shadow POKeMON, Eggs
--     and the last POKeMON refused; fee 100 + 100 per level) and p.dc.man() (the egg, the residents' news,
--     the compatibility line) - injected into the quest's scripts as assets/Buildings injects p.mart.
--   * THE YARD: the residents walk the pens of plus:agate_daycare as their disc battle models (.pkx, idle).
--   * EGGS in the party / PC: name EGG; the party slot hides level, HP and gender and shows no face; the
--     summary opens an EGG page (the disc's egg model pkx_egg, by reference) with the egg's stage line;
--     battles leave eggs out (BattleApp.new gets the party without them).
--   * THE HATCH SCENE (when a cycle-0 egg's step comes): "Oh?" box, the egg model wobbling (3 shakes, each
--     stronger), a white flash, the hatched species' own disc model with its idle motion and its cry, the
--     "hatched" box. RECONSTRUCTED: the whole scene (Colosseum has none); timings 3.0 s wobble, 0.5 s
--     flash in / out; the jingle is the disc's item jingle 0x3CA.
-- Hooks: PlusBoot.lua "-- dex2" lines (tick after HmGround, draw / keypressed / gamepadpressed).
-- State: the + store (store.doc.daycare = { slots = { { mon, steps, level } x2 }, egg, counter, met }).

local R = require("src.colosseum.plus.daycare.DayCareRules")

local M = {}
M.ROOM = "plus:agate_daycare"
M.QUEST = "daycare"
M.STEP_UNITS = 7.0
M.EGG_ARCHIVE = "pkx_egg"
M.JINGLE = 0x3CA
M.stats = { steps = 0, footSteps = 0, rideSteps = 0, eggsMade = 0, hatched = 0, deposits = 0, withdrawals = 0,
  rolls = 0, yard = 0, eggSlots = 0, eggSummaries = 0, battlesFiltered = 0 }
M.OFF = false

-- ---- data -------------------------------------------------------------------------------------
local dataCache = setmetatable({}, { __mode = "k" })
function M.data(f)
  local cache = f and f.cache
  if not cache then return nil end
  local d = dataCache[cache]
  if d then return d end
  local eggs = require("src.colosseum.plus.daycare.EggImport").load(cache)
  local learn, evo, abilities, gender = {}, {}, {}, {}
  pcall(function() learn = require("src.colosseum.battle.Battle19").data(f).learn or {} end)
  pcall(function() evo = require("src.colosseum.field.Evo30").doc(f).evo or {} end)
  pcall(function()
    local BA = require("src.colosseum.battle.BattleApp").data(f)
    for sp, row in pairs(BA.summary and BA.summary.species or {}) do abilities[sp] = row.a end
  end)
  pcall(function() for _, r in ipairs(require("src.colosseum.Round41Import").load(cache).gender or {}) do if type(r) == "table" and r[1] then gender[r[1]] = r[2] end end end)
  d = R.data({ eggs = eggs, learn = learn, evo = evo, abilities = abilities, gender = gender })
  d.noEggColumns = eggs == nil
  dataCache[cache] = d
  return d
end

local function shopOf(f) return f and f.scripts and f.scripts.shop end
local function partyOf(f) local s = shopOf(f); return s and s.st and s.st.party or {} end
function M.store()
  local s = M.session
  local doc = s and s.store and s.store.doc
  if not doc then return nil end
  if type(doc.daycare) ~= "table" then doc.daycare = { slots = {}, counter = 0, met = {} } end
  doc.daycare.slots = doc.daycare.slots or {}
  return doc.daycare
end
local function dirty() local s = M.session; if s and s.store then s.store.dirty = true end end
local function saveParty(f) local s = shopOf(f); if s then pcall(s.save, s) end end

function M.speciesName(f, sp)
  local ok, m = pcall(function() return require("src.colosseum.field.FieldParty").member(f, sp, 5) end)
  return ok and m and m.name or ("#" .. tostring(sp))
end
function M.itemName(f, id)
  local s = shopOf(f)
  local ok, n = pcall(function() return s and s:itemName(id) end)
  if not (ok and n) then return nil end
  return (tostring(n):upper():gsub("[^%w]+", "_"):gsub("^_", ""):gsub("_$", ""))
end
local function deps(f, sp)
  local BA = require("src.colosseum.battle.BattleApp")
  local d = BA.data(f)
  local srow = d and d.summary and d.summary.species and d.summary.species[sp]
  return {
    expFor = require("src.colosseum.SummaryImport").expFor,
    growth = srow and srow.g or 0,
    base = d and d.party and d.party.species and d.party.species[sp] and d.party.species[sp].b,
    movesAt = function(lv)
      local ok, mv = pcall(function() return require("src.colosseum.Battle19Import").movesAt(require("src.colosseum.battle.Battle19").data(f), sp, lv) end)
      return ok and mv or {}
    end,
  }
end
M.deps = deps

-- ---- the egg ----------------------------------------------------------------------------------
function M.newEgg(f, a, b, rand)
  local data = M.data(f)
  if not data then return nil end
  local ids = {}
  pcall(function() local i = require("src.colosseum.online.ColoGen3").myIds(f); ids.otId, ids.otSid = i.tid, i.sid end)
  if not ids.otId then local p1 = partyOf(f)[1]; ids.otId, ids.otSid = p1 and p1.otId, p1 and p1.otSid end
  local made6
  pcall(function() made6 = require("src.colosseum.online.ColoMake").VERSION end)
  local learnDoc
  pcall(function() learnDoc = require("src.colosseum.battle.Battle19").data(f) end)
  local egg = R.makeEgg(data, a, b, rand or function(n) return math.random(0, n - 1) end, {
    learnMoves = function(sp, lv) return require("src.colosseum.field.Gift27").defaultMoves(learnDoc, sp, lv) end,
    itemName = function(id) return M.itemName(f, id) end,
    ids = ids, made6 = made6,
  })
  if egg then
    egg.hatchName = M.speciesName(f, egg.species)
    -- an egg carries its level-5 stats like any record (the field's HUD / heal / PC code reads hp and max);
    -- it never fights (BattleApp gets the party without eggs) and its slot hides them
    local dp = deps(f, egg.species)
    if dp.base then
      local st = require("src.colosseum.battle.Battle20").statsFor(dp.base, egg.level, egg.nature, egg.ivs, egg.evs)
      egg.stats = { st.hp, st.atk, st.def, st.spa, st.spd, st.spe }
      egg.hp, egg.max = st.hp, st.hp
    else egg.hp, egg.max = 1, 1 end
    egg.exp = dp.expFor and dp.expFor(dp.growth or 0, egg.level) or 0
  end
  return egg
end

-- eg1: can this egg hatch at all? (an unknown species has no name and no stats: the egg waits, nothing breaks)
M.stepState = { bad = setmetatable({}, { __mode = "k" }) }
function M.canHatch(f, m)
  if type(m) ~= "table" or type(m.species) ~= "number" then return false end
  local ok, all = pcall(function() return require("src.colosseum.battle.BattleApp").data(f).party.species end)
  return not (ok and type(all) == "table" and next(all)) or all[m.species] ~= nil
end

-- ---- steps ------------------------------------------------------------------------------------
function M.step(f)
  local dc = M.store()
  if not dc then return end
  M.stats.steps = M.stats.steps + 1
  local hadEgg = dc.egg -- road4
  local s1, s2 = dc.slots[1], dc.slots[2]
  for _, s in ipairs(dc.slots) do s.steps = (s.steps or 0) + 1 end
  if s1 and s2 and not dc.egg then
    local data = M.data(f)
    local score = data and R.score(data, s1.mon, s2.mon, function(id) return M.itemName(f, id) end) or 0
    if (s2.steps or 0) % R.EGG_PERIOD == R.EGG_PERIOD - 1 and score > 0 then M.stats.rolls = M.stats.rolls + 1 end
    if R.eggRoll(score, s2.steps, function() return math.random(0, 65535) end) then
      local ok, egg = pcall(M.newEgg, f, s1.mon, s2.mon)
      if ok and egg then dc.egg = egg; M.stats.eggsMade = M.stats.eggsMade + 1; M.lastEgg = egg else M.lastError = tostring(egg) end
    end
  end
  dc.counter = dc.counter or 0
  local foot = require("src.colosseum.field.OnFoot").is(f) -- onfoot1: an egg in the party counts steps on foot only (the residents' own growth still counts a ride)
  local hatch
  if foot then
    local st = M.stepState; st.counter = dc.counter -- eg1: (one table)
    hatch = R.eggStep(st, partyOf(f))
    if hatch and not M.canHatch(f, hatch) then st.bad[hatch] = true; hatch = nil end -- eg1
    dc.counter = st.counter
    if dc.counter == 255 then saveParty(f) end
  end
  -- road4 (the seabed's / roads' 0.3-4 s update spikes): a step marked the + state dirty, so PlusSaveRules wrote it to disk
  -- (a synced write) every second Wes walked with POKeMON in the Day-Care. Step counters now stay in memory (softDirty:
  -- written with the next real + write or at quit); a new egg or the 255 counter still writes.
  if dc.egg ~= hadEgg or (foot and dc.counter == 255) then dirty() else local s = M.session; if type(s) == "table" and s.store then s.store.softDirty = true end end
  if hatch and not M.scene then M.startHatch(f, hatch) end
end

local function busy(f)
  return f.battle or (f.events and (f.events.phase or f.events.box or f.events.choiceBox)) or M.scene
    or (shopOf(f) and shopOf(f).ui) or false
end

function M.countSteps(f, dt)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  local p = f.player
  if not p then return end
  if st and st.f == f and st.mode == "ride" then
    local rs = st.rideSteps or 0
    if M.lastRide and rs > M.lastRide and not busy(f) then
      for _ = 1, math.min(50, rs - M.lastRide) do M.stats.rideSteps = M.stats.rideSteps + 1; M.step(f) end
    end
    M.lastRide = rs
    M.lastPos = nil
    return
  end
  M.lastRide = nil
  local lp = M.lastPos
  M.lastPos = { p.x, p.z, f.rec }
  if not lp or lp[3] ~= f.rec or busy(f) then return end
  local dx, dz = p.x - lp[1], p.z - lp[2]
  local d = math.sqrt(dx * dx + dz * dz)
  if d <= 0 or d >= 50 then return end
  M.walk = (M.walk or 0) + d
  while M.walk >= M.STEP_UNITS do
    M.walk = M.walk - M.STEP_UNITS
    M.stats.footSteps = M.stats.footSteps + 1
    M.step(f)
    if M.scene then M.walk = 0; break end
  end
end

-- ---- the yard: the residents as their disc models -------------------------------------------
M.PENS = { { 78, -78, 300 }, { 120, -44, 60 } } -- in plus:agate_daycare (x, z, facing)
function M.archiveOf(f, sp, pid)
  local S = require("src.colosseum.field.FieldSummary17")
  return S.archiveFor(S.data(f), sp, pid)
end
local function modelFor(f, archive)
  local S = require("src.colosseum.field.FieldSummary17")
  local rec = S.record(f, archive)
  if not rec then return nil end
  local ok, m = pcall(require("src.colosseum.field.FieldActor").model, f, rec)
  return ok and m and m.mesh and m or nil
end
-- fgait4: a resident strolls about its pen on the followers' walk (follow/FollowWild): it stands a while, turns to a spot near
-- its place (stepping round), walks there; it waits while Wes is close or something is in the way
M.STROLL = not (os and os.getenv and os.getenv("DCSTROLL") == "0")
M.STROLL_R, M.STROLL_V = 13, 11 -- u from its place, u/s
function M.stroll(f, a, dt)
  local W = require("src.colosseum.follow.FollowWild")
  local p, c = f.player, f.coll
  a.dcX, a.dcZ = a.dcX or a.x, a.dcZ or a.z
  local near = p and (p.x - a.x) ^ 2 + (p.z - a.z) ^ 2 < 20 * 20
  local v = 0
  if a.dcTo and not near then
    local dx, dz = a.dcTo[1] - a.x, a.dcTo[2] - a.z
    local d = math.sqrt(dx * dx + dz * dz)
    local want = math.deg(math.atan2(dx, dz))
    local turn = (want - a.facing + 180) % 360 - 180
    local step = 110 * dt
    a.facing = a.facing + math.max(-step, math.min(step, turn))
    if d < 1 then a.dcTo, a.dcRest = nil, 3 + math.random() * 4
    elseif math.abs(turn) < 25 then
      v = M.STROLL_V
      local nx, nz = a.x + dx / d * v * dt, a.z + dz / d * v * dt
      local ok = true
      if c and c.floorAt and c.pushWalls then
        local fy = c:floorAt(nx, nz, a.y + 6, 6)
        ok = type(fy) == "number" and math.abs(fy - a.y) < 3
        if ok then local ox, oz = c:pushWalls(nx, a.y, nz, 6, 14); ok = not (type(ox) == "number" and (ox - nx) ^ 2 + (oz - nz) ^ 2 > 0.01) end
      end
      if ok then for _, q in ipairs(f.npcs) do if q ~= a and q.x and not q.hidden and (q.x - nx) ^ 2 + (q.z - nz) ^ 2 < 12 * 12 and (q.x - a.x) ^ 2 + (q.z - a.z) ^ 2 > (q.x - nx) ^ 2 + (q.z - nz) ^ 2 then ok = false end end end
      if ok then a.x, a.z = nx, nz else v = 0; a.dcTo, a.dcRest = nil, 1 + math.random() * 2 end
    end
  elseif not a.dcTo then
    a.dcRest = (a.dcRest or 2) - dt
    if a.dcRest <= 0 then
      local r, t = M.STROLL_R * (0.5 + 0.5 * math.random()), math.random() * 2 * math.pi
      a.dcTo = { a.dcX + math.sin(t) * r, a.dcZ + math.cos(t) * r }
    end
  end
  W.step(a, a.dcGait, v > 0 and "walk" or "idle", v, dt)
end
function M.yard(f)
  local dc = M.store()
  if not (dc and f.rec and f.rec.name == M.ROOM and f.npcs) then return end
  local key = {}
  for i, s in ipairs(dc.slots) do key[#key + 1] = tostring(s.mon and s.mon.species) .. ":" .. tostring(s.mon and s.mon.pid) end
  key = table.concat(key, ",")
  local present = false
  for _, a in ipairs(f.npcs) do if a.dcYard then present = true; break end end
  if #dc.slots > 0 and not present then f._dcYard = nil end -- the + layer re-injected its actors (PlusField:inject keeps only non-+ ones)
  if f._dcYard == key and f._dcYardRec == f.rec then
    for _, a in ipairs(f.npcs) do if a.dcYard then
      a.dcT = (a.dcT or 0) + 1 / 60
      if a.dcGait then local ok, e = pcall(M.stroll, f, a, 1 / 60); if not ok then a.dcGait = nil; M.lastError = "stroll: " .. tostring(e) end -- fgait4
      else a.facing = a.dcBase + math.sin(a.dcT * 0.4) * 50 end
    end end
    return
  end
  local keep = {}
  for _, a in ipairs(f.npcs) do if not a.dcYard then keep[#keep + 1] = a end end
  f.npcs = keep
  f._dcYard, f._dcYardRec = key, f.rec
  local A = require("src.colosseum.field.FieldActor")
  local S = require("src.colosseum.field.FieldSummary17")
  for i, s in ipairs(dc.slots) do
    local pen = M.PENS[i]
    local archive = pen and s.mon and M.archiveOf(f, s.mon.species, s.mon.pid)
    local mdl = archive and modelFor(f, archive)
    if mdl then
      local a = A.new(mdl, nil, pen[1], 0, pen[2], pen[3])
      local info = S.data(f) and S.data(f).models and S.data(f).models[archive]
      if info and info.idle and mdl.anims and info.idle + 1 <= #mdl.anims.clips then a.clipIx = info.idle + 1; a.clip = A.clip(mdl, a.clipIx) or false end
      -- the battle model's height brought to a yard size (14..26 u: a field character is ~17)
      local h = (mdl.rec and mdl.rec.bmax and mdl.rec.bmin) and (mdl.rec.bmax[2] - mdl.rec.bmin[2]) or 17
      local sc = math.max(0.2, math.min(2.5, math.max(14, math.min(26, h)) / math.max(1, h)))
      a.dcScale = sc
      a.world = function(self)
        local r = math.rad(self.facing)
        local c, sn = math.cos(r) * sc, math.sin(r) * sc
        return { c, 0, sn, self.x, 0, sc, 0, self.y, -sn, 0, c, self.z, 0, 0, 0, 1 }
      end
      if M.STROLL then local okG, h = pcall(function() return require("src.colosseum.follow.FollowWild").attach(a, s.mon.species) end); a.dcGait = okG and h or nil end -- fgait4: the followers' walk
      a.radius, a.dcYard, a.dcBase = 7, i, pen[3] -- (no `plus` record: PlusField would not keep it, the press-A talk ignores it)
      f.npcs[#f.npcs + 1] = a
      M.stats.yard = M.stats.yard + 1
    end
  end
end

-- ---- the party slot / summary / battle for eggs ------------------------------------------------
function M.installUi()
  if M._ui then return end
  M._ui = true
  -- the party page's slot (front/Party4 over field/FieldPartyWindows)
  pcall(function() require("src.colosseum.front.Party4").install() end) -- eggui1: it SETS PW.drawSlot at the first battle; installed later, it put the plain slot back over this one (the egg's face, level, HP)
  local okW, PW = pcall(require, "src.colosseum.field.FieldPartyWindows")
  if okW and PW.drawSlot then
    local o = PW.drawSlot
    PW.drawSlot = function(bag, W, ui, b, m, sel)
      if not (m and m.egg) then return o(bag, W, ui, b, m, sel) end
      M.stats.eggSlots = M.stats.eggSlots + 1
      local P4 = package.loaded["src.colosseum.front.Party4"]
      local saved = P4 and P4.EL
      if P4 then
        local el = {}
        for k, v in pairs(saved) do el[k] = v end
        -- level / HP / bar / face / status / item: hidden (the "none" rows draw nothing)
        local none = {}
        for _, k in ipairs({ "none", "level", "hp", "bar", "face", "status", "item" }) do for id in pairs(saved[k] or {}) do none[id] = true end end
        el.level, el.hp, el.bar, el.face, el.status, el.item, el.none = {}, {}, {}, {}, {}, {}, none
        P4.EL = el
      end
      local proxy = { name = "EGG", species = nil, hp = 0, max = 0, egg = true }
      local ok, r = pcall(o, bag, W, ui, b, proxy, sel)
      if P4 then P4.EL = saved end
      -- the egg model's picture in the face corner
      if ok and r then pcall(M.slotEgg, bag, ui, b, m) end -- eg1: + m
      return ok and r
    end
  end
  -- the summary: an EGG page
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  if okB and type(B) == "table" and B.draw then
    local o = B.draw
    B.draw = function(self, L)
      local u = self.ui
      local m = u and u.kind == "summary" and self.party and self:party()[u.mon]
      if m and m.egg then
        local ok, err = pcall(M.drawEggSummary, self, L, m)
        if ok then return end
        M.lastError = tostring(err)
      end
      return o(self, L)
    end
  end
  -- battles: the party without its eggs
  local BA = require("src.colosseum.battle.BattleApp")
  local oNew = BA.new
  BA.new = function(f, id, opts)
    if type(opts) == "table" and type(opts.party) == "table" then
      local has = false
      for _, m in ipairs(opts.party) do if m.egg then has = true end end
      if has then
        local o2, list = {}, {}
        for k, v in pairs(opts) do o2[k] = v end
        for _, m in ipairs(opts.party) do if not m.egg then list[#list + 1] = m end end
        o2.party = list
        opts = o2
        M.stats.battlesFiltered = M.stats.battlesFiltered + 1
      end
    end
    return oNew(f, id, opts)
  end
end

-- a view of a pkx archive (FieldSummary17's view, any archive): { model, clip, cam, frame, t }
function M.view(f, holder, key, archive, sp)
  if holder[key] and holder[key].archive == archive and holder[key].sp == sp then return holder[key] end
  local S = require("src.colosseum.field.FieldSummary17")
  local A = require("src.colosseum.field.FieldActor")
  local d = S.data(f)
  local rec = S.record(f, archive)
  local st = { archive = archive, sp = sp, rec = rec, frame = 0, t = love.timer.getTime() }
  holder[key] = st
  if not (d and rec) then return st end
  local okm, model = pcall(A.model, f, rec)
  if not (okm and model and model.mesh) then return st end
  st.model = model
  local info = d.models and d.models[archive]
  local idle = info and info.idle
  st.clipIx = (idle and model.anims and idle + 1 <= #model.anims.clips) and idle + 1 or A.roleClip(model, nil, "idle")
  st.clip = st.clipIx and A.clip(model, st.clipIx) or nil
  st.cam = S.frame(d, rec, sp, S.RT_W / S.RT_H)
  return st
end

-- eggui1: the egg model's picture at (x, y), sz wide (the PC box, its preview); false = no model
function M.eggPicture(f, holder, ui, x, y, w, h, a, m)
  do local ok, r = pcall(function() return require("src.colosseum.plus.egg.EggLook").picture(f, m, ui, x, y, w, h, a) end); if ok and r then return true end end -- eg1: the shell painted after its type
  local st = M.view(f, holder, "eggpic", M.EGG_ARCHIVE, nil)
  if not (st.model and st.cam) then return false end
  local s = math.min(2, ui.s or 1)
  local cv = require("src.colosseum.field.FieldSummary17").render(st, math.floor(w * s), math.floor(h * s))
  love.graphics.setColor(1, 1, 1, a or 1)
  love.graphics.draw(cv, x, y, 0, w / cv:getWidth(), h / cv:getHeight())
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

function M.slotEgg(bag, ui, b, m)
  local f = bag.f
  do local big = b.h >= 80; local z = big and 46 or 48; local ok, r = pcall(function() return require("src.colosseum.plus.egg.EggLook").picture(f, m, ui, b.x + (big and 4 or 6), b.y + (big and 3 or (b.h - z) / 2), z, z) end); if ok and r then return end end -- eg1
  bag._dcViews = bag._dcViews or {}
  local st = M.view(f, bag._dcViews, "slot", M.EGG_ARCHIVE, nil)
  if not (st.model and st.cam) then return end
  local S = require("src.colosseum.field.FieldSummary17")
  local s = math.min(2, ui.s or 1)
  local sz = b.h >= 80 and 64 or 44
  local cv = S.render(st, math.floor(sz * s), math.floor(sz * s))
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(cv, b.x + 6, b.y + (b.h - sz) / 2, 0, sz / cv:getWidth(), sz / cv:getHeight())
end

function M.text(key, vars)
  local s = M.session
  local c = s and s.watcher and s.watcher.content
  local ok, t = pcall(function() return require("src.colosseum.plus.PlusContent").text(c, M.QUEST, key, "en") end)
  if not ok or t == nil then return { key } end
  t = type(t) == "table" and t or { t }
  local out = {}
  for i, l in ipairs(t) do out[i] = (tostring(l):gsub("{(%w+)}", function(k) return vars and vars[k] and tostring(vars[k]) or "{" .. k .. "}" end)) end
  return out
end

function M.drawEggSummary(bag, L, m)
  local f = bag.f
  local g = love.graphics
  local ui = require("src.colosseum.field.GameUi").get(f)
  local K = require("src.colosseum.field.FieldSkin")
  M.stats.eggSummaries = M.stats.eggSummaries + 1
  g.push("all"); g.origin(); g.setScissor()
  g.setColor(0.07, 0.13, 0.20, 1)
  g.rectangle("fill", 0, 0, g.getDimensions())
  g.pop()
  ui:begin(L)
  K.window(ui, 40, 40, 560, 52)
  ui:text(K.F_MENU, "EGG", 60, 55, { color = { 1, 0.86, 0.35, 1 }, shadow = { 0, 0, 0, 0.6 } })
  K.window(ui, 40, 104, 250, 230)
  bag._dcViews = bag._dcViews or {}
  local mine
  do -- eg1: the painted egg, turning a little; near its time it stirs
    local s, t, E = math.min(2, ui.s or 1), love.timer.getTime(), require("src.colosseum.plus.egg.EggLook")
    local u, c = t % 3.2, tonumber(m.eggCycles) or R.DEFAULT_CYCLES
    local stir = c <= 10 and u < 0.7 and (c <= 5 and 0.16 or 0.07) * math.sin(u / 0.7 * math.pi * 4) * (1 - u / 0.7) or 0
    bag._egLive = bag._egLive or {}; bag._egO = bag._egO or { zoom = 0.92, life = true }
    bag._egO.yaw, bag._egO.roll = math.sin(t * 0.7) * 0.45, stir
    local ok, cv = pcall(E.live, f, bag._egLive, E.of(f, m), math.floor(220 * s), math.floor(200 * s), bag._egO)
    if ok and cv then mine = true; g.setColor(1, 1, 1, 1); g.draw(cv, 55, 118, 0, 220 / cv:getWidth(), 200 / cv:getHeight()) end
  end
  local st = mine and {} or M.view(f, bag._dcViews, "sum", M.EGG_ARCHIVE, nil)
  if st.model and st.cam then
    local S = require("src.colosseum.field.FieldSummary17")
    local s = math.min(2, ui.s or 1)
    st.cam.rotY = (st.cam.rotY0 or st.cam.rotY or 0)
    st.cam.rotY0 = st.cam.rotY0 or st.cam.rotY
    st.cam.rotY = st.cam.rotY0 + math.sin(love.timer.getTime() * 1.4) * 0.12
    local cv = S.render(st, math.floor(220 * s), math.floor(200 * s))
    g.setColor(1, 1, 1, 1)
    g.draw(cv, 55, 118, 0, 220 / cv:getWidth(), 200 / cv:getHeight())
  end
  K.window(ui, 300, 104, 300, 230)
  local lines = M.text(R.eggStage(m.eggCycles))
  local y = 124
  for _, l in ipairs(lines) do
    for seg in tostring(l):gmatch("[^\n]+") do ui:text(K.F_MENU, seg, 318, y, { color = { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 }, w = 270 }); y = y + 26 end
  end
  if bag:party()[1] == m then for _, l in ipairs(M.text("egg_warm")) do ui:text(K.F_MENU, l, 318, y + 8, { color = { 1, 0.80, 0.45, 1 }, shadow = { 0, 0, 0, 0.6 }, w = 270 }); y = y + 26 end end -- eg1: carried first
  if not m.eggGift then -- eggui1: a gift egg is not from the Day-Care
    local info = M.text("egg_from", { place = "AGATE DAY-CARE" })
    local tw = ui:textWidth(K.F_SMALL, info[1] or "")
    local sc = tw > 268 and 268 / tw or 1 -- eggui1: it ran out of the window
    g.push(); g.translate(318, 300); g.scale(sc, 1)
    ui:text(K.F_SMALL, info[1] or "", 0, 0, { color = { 0.8, 0.85, 0.9, 1 }, shadow = { 0, 0, 0, 0.6 } })
    g.pop()
  end
  ui:finish()
end

-- ---- the hatch scene ---------------------------------------------------------------------------
M.T = { wobble = 3.0, flashIn = 0.5, flashOut = 0.5 }
function M.startHatch(f, egg)
  if busy(f) and not M.scene then M.pending = egg; return end
  M.pending = nil
  M.scene = { f = f, egg = egg, phase = "oh", t = 0, views = {}, lines = M.text("hatch_oh") }
  pcall(function() M.scene.shell = require("src.colosseum.plus.egg.EggLook").of(f, egg) end) -- eg1 (kept: the record is no egg any more half way)
  M.stats.hatchStarts = (M.stats.hatchStarts or 0) + 1
  if f then M.lockSaved = f.autoMove; f.autoMove = { 0, 0, 0, false } end
end
function M.finishHatch()
  local sc = M.scene
  if not sc then return end
  local f = sc.f
  if f and f.autoMove and f.autoMove[4] == false and f.autoMove[1] == 0 then f.autoMove = M.lockSaved end
  M.scene = nil
  saveParty(f)
  dirty()
end
local function applyHatch(sc)
  local f, m = sc.f, sc.egg
  local dp = deps(f, m.species)
  R.hatch(m, m.hatchName or M.speciesName(f, m.species), dp.base, require("src.colosseum.battle.Battle20").statsFor, dp.expFor, dp.growth)
  m.hatchName = nil
  M.stats.hatched = M.stats.hatched + 1
  M.lastHatch = { species = m.species, name = m.name, level = m.level, moves = m.moves }
  local cry
  pcall(function() cry = require("src.colosseum.field.Evo30").doc(f).cry[m.species] end)
  if cry then pcall(function() require("src.colosseum.ColosseumAudio").play(cry, f.cache) end) end
  saveParty(f)
end
function M.advance()
  local sc = M.scene
  if not sc then return false end
  if sc.phase == "oh" then sc.phase, sc.t = "wobble", 0
  elseif sc.phase == "done" then M.finishHatch() end
  return true
end
function M.updateScene(dt)
  local sc = M.scene
  if not sc then return end
  sc.t = sc.t + dt
  if sc.phase == "oh" and sc.t > 6 then M.advance()
  elseif sc.phase == "wobble" and sc.t >= M.T.wobble then sc.phase, sc.t = "flash", 0; pcall(function() require("src.colosseum.ColosseumAudio").play(M.JINGLE, sc.f.cache) end)
  elseif sc.phase == "flash" and sc.t >= M.T.flashIn then sc.phase, sc.t = "reveal", 0; pcall(applyHatch, sc); sc.lines = M.text("hatch_done", { mon = sc.egg.name })
  elseif sc.phase == "reveal" and sc.t >= M.T.flashOut then sc.phase, sc.t = "done", 0
  elseif sc.phase == "done" and sc.t > 8 then M.finishHatch() end
end
function M.drawScene()
  local sc = M.scene
  if not sc then return end
  local f = sc.f
  local g = love.graphics
  local W, H = g.getDimensions()
  g.push("all"); g.origin(); g.setScissor()
  g.setColor(0.03, 0.05, 0.08, 0.86)
  g.rectangle("fill", 0, 0, W, H)
  local hatched = sc.phase == "reveal" or sc.phase == "done"
  local okE, drawn = pcall(function() return sc.shell and require("src.colosseum.plus.egg.EggHatch").back(f, sc, W, H, M.T) end) -- eg1: the painted egg, its cracks, light and pieces
  if not okE then M.lastError = tostring(drawn); drawn = nil end
  if hatched or not drawn then
  local archive = hatched and M.archiveOf(f, sc.egg.species, sc.egg.pid) or M.EGG_ARCHIVE
  local st = M.view(f, sc.views, hatched and "mon" or "egg", archive, hatched and sc.egg.species or nil)
  if st.model and st.cam then
    local S = require("src.colosseum.field.FieldSummary17")
    st.cam.rotY0 = st.cam.rotY0 or st.cam.rotY or 0
    st.cam.rotX0 = st.cam.rotX0 or st.cam.rotX or 0
    if sc.phase == "wobble" then
      -- three shakes, each stronger, with rests between
      local k = math.floor(sc.t / 1.0)
      local u = sc.t % 1.0
      local amp = u < 0.55 and (0.12 + 0.1 * k) * math.sin(u / 0.55 * math.pi * 4) or 0
      st.cam.rotY = st.cam.rotY0 + amp
      st.cam.rotX = st.cam.rotX0 + amp * 0.5
    else st.cam.rotY, st.cam.rotX = st.cam.rotY0, st.cam.rotX0 end
    local sz = math.floor(math.min(W, H) * 0.55)
    local ok, cv = pcall(S.render, st, sz, sz)
    if ok and cv then g.setColor(1, 1, 1, 1); g.draw(cv, (W - sz) / 2, H * 0.40 - sz / 2) end
  end
  end
  if drawn then pcall(function() require("src.colosseum.plus.egg.EggHatch").front(f, sc, W, H, M.T) end) end -- eg1
  if sc.phase == "flash" or sc.phase == "reveal" then
    local a = sc.phase == "flash" and (drawn and (sc.t / M.T.flashIn) ^ 2.2 or sc.t / M.T.flashIn) or 1 - sc.t / M.T.flashOut
    g.setColor(1, 1, 1, math.max(0, math.min(1, a)))
    g.rectangle("fill", 0, 0, W, H)
  end
  g.pop()
  if sc.phase == "oh" or sc.phase == "done" then
    local ui = require("src.colosseum.field.GameUi").get(f)
    local K = require("src.colosseum.field.FieldSkin")
    local L = f.layout and f:layout()
    if ui and L then
      ui:begin(L)
      K.window(ui, 40, 360, 560, 92)
      local y = 378
      for _, l in ipairs(sc.lines or {}) do ui:text(K.F_MSG, l, 64, y, { color = { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.6 } }); y = y + 30 end
      ui:finish()
    end
  end
  g.setColor(1, 1, 1, 1)
end
local A_KEYS = { ["return"] = true, space = true, z = true, kpenter = true, a = true }
function M.keypressed(key)
  if not M.scene then return false end
  if A_KEYS[key] then M.advance() end
  return true -- nothing else reaches the field while the scene runs
end
function M.gamepadpressed(b)
  if not M.scene then return false end
  if b == "a" then M.advance() end
  return true
end
function M.draw(session) if M.scene then pcall(M.drawScene) end end

-- ---- the quest's people (p.dc, injected into quest "daycare"'s scripts) ------------------------
local function waitChoice(p, host, pages, labels)
  local res
  host.choice(pages, labels, function(i) res = i end)
  for _ = 1, 60 * 60 * 30 do if res then break end; p.wait(0) end
  return res
end
function M.api(p, runner)
  local host = runner and runner.host
  local dc = {}
  local function F() return M.field end
  local function residents() local d = M.store(); return d and d.slots or {} end
  local function pages(key, vars) return require("src.colosseum.plus.PlusScript").pages(M.text(key, vars), { player = host and host.playerName and host.playerName() or "WES" }) end
  function dc.count() return #residents() end
  function dc.hasEgg() local d = M.store(); return d and d.egg ~= nil or false end
  function dc.deposit()
    local f = F()
    if #residents() >= 2 then p.say("full"); return false end
    local party = partyOf(f)
    local labels = {}
    for i, m in ipairs(party) do labels[i] = m.egg and "EGG" or ("%s Lv%d"):format(m.name or "?", m.level or 1) end
    labels[#labels + 1] = "CANCEL"
    local i = waitChoice(p, host, pages("which_deposit"), labels)
    if not i or i > #party then p.say("cancelled"); return false end
    local why = R.canDeposit(party, i, #residents())
    if why then p.say("no_" .. why, { mon = party[i].name }); return false end
    local m = table.remove(party, i)
    local d = M.store()
    d.slots[#d.slots + 1] = { mon = m, steps = 0, level = m.level }
    M.stats.deposits = M.stats.deposits + 1
    saveParty(f); dirty()
    p.say("deposited", { mon = m.name })
    return true
  end
  function dc.withdraw()
    local f = F()
    local rs = residents()
    if #rs == 0 then p.say("none_here"); return false end
    local labels = {}
    for i, s in ipairs(rs) do
      local gr = R.grown(s, deps(f, s.mon.species))
      labels[i] = ("%s Lv%d"):format(s.mon.name or "?", gr.level)
    end
    labels[#labels + 1] = "CANCEL"
    local i = waitChoice(p, host, pages("which_withdraw"), labels)
    if not i or i > #rs then p.say("cancelled"); return false end
    local party = partyOf(f)
    if #party >= 6 then p.say("party_full"); return false end
    local s = rs[i]
    local dp = deps(f, s.mon.species)
    local gr = R.grown(s, dp)
    if not p.yesno("fee", { mon = s.mon.name, fee = gr.fee, levels = gr.gained }) then p.say("cancelled"); return false end
    local shop = shopOf(f)
    if not (shop and (shop.st.money or 0) >= gr.fee) then p.say("no_money"); return false end
    shop.st.money = shop.st.money - gr.fee
    local m = s.mon
    m.level, m.exp, m.moves = gr.level, gr.exp, gr.moves
    if dp.base then
      local st = require("src.colosseum.battle.Battle20").statsFor(dp.base, m.level, m.nature ~= 255 and m.nature or nil, m.ivs, m.evs)
      local grow = st.hp - (m.max or st.hp)
      m.max = st.hp
      m.hp = math.min(m.max, math.max(1, (m.hp or 0) + math.max(0, grow)))
      m.stats = { st.hp, st.atk, st.def, st.spa, st.spd, st.spe }
    end
    table.remove(rs, i)
    party[#party + 1] = m
    M.stats.withdrawals = M.stats.withdrawals + 1
    saveParty(f); dirty()
    p.say("returned", { mon = m.name, levels = gr.gained })
    return true
  end
  -- Della inside: deposit / withdraw / cancel
  function dc.lady()
    local d = M.store()
    p.speaker("della")
    if not (d.met and d.met.della) then d.met = d.met or {}; d.met.della = true; p.say("della_first") else p.say("della_hello") end
    while true do
      local k = p.ask("della_ask", { "opt_deposit", "opt_withdraw", "opt_cancel" })
      if k == 1 then dc.deposit() elseif k == 2 then dc.withdraw() else p.say("della_bye"); break end
      if not p.yesno("della_more") then p.say("della_bye"); break end
    end
  end
  -- Orwin in the yard: the egg, the news, the compatibility
  function dc.man()
    local f = F()
    local d = M.store()
    p.speaker("orwin")
    if d.egg then
      p.say("egg_found")
      if p.yesno("egg_take") then
        local party = partyOf(f)
        if #party >= 6 then p.say("egg_no_room"); return end
        party[#party + 1] = d.egg
        d.egg = nil
        saveParty(f); dirty()
        p.say("egg_got")
        p.say("egg_care")
      else
        d.egg = nil; dirty()
        p.say("egg_keep")
      end
      return
    end
    local rs = d.slots
    if #rs == 0 then p.say("orwin_idle"); return end
    for _, s in ipairs(rs) do
      local gr = R.grown(s, deps(f, s.mon.species))
      p.say("growing", { mon = s.mon.name, levels = gr.gained })
    end
    if #rs == 2 then
      local data = M.data(f)
      local sc = data and R.score(data, rs[1].mon, rs[2].mon, function(id) return M.itemName(f, id) end) or 0
      p.say(R.scoreLine(sc), { a = rs[1].mon.name, b = rs[2].mon.name })
      if data and data.noEggColumns then p.say("no_egg_columns") end
    end
  end
  return dc
end

function M.wrapStart(owner)
  local start = owner.start
  owner.start = function(self, ref, opts)
    opts = opts or {}
    local ns, name = tostring(ref):match("^([^%.]+)%.(.+)$")
    local q = ns and self.content and self.content.quests and self.content.quests[ns]
    local fn = opts.fn or (q and q.scripts and q.scripts[name])
    if type(fn) == "function" and q and q.dayCareApi == true then
      local o = {}
      for k, v in pairs(opts) do o[k] = v end
      local runner = self
      o.fn = function(p, arg)
        p.dc = M.api(p, runner)
        return fn(p, arg)
      end
      opts = o
    end
    return start(self, ref, opts)
  end
end
function M.installScript(session)
  local okS, PS = pcall(require, "src.colosseum.plus.PlusScript")
  if okS and type(PS) == "table" and PS.Runner and not PS.Runner._dex2 then PS.Runner._dex2 = true; M.wrapStart(PS.Runner) end
  local r = session and session.runner
  if r and rawget(r, "start") and not rawget(r, "_dex2") then rawset(r, "_dex2", true); M.wrapStart(r) end
end

-- ---- per frame (PlusBoot) -------------------------------------------------------------------------
function M.tick(session, f, dt)
  if M.OFF then return end
  M.session, M.field = session, f
  -- an egg record without hp / max (made before they were given) gets them, so no HUD formats a nil
  for _, m in ipairs(f and partyOf(f) or {}) do if m.egg and not (m.hp and m.max) then m.hp, m.max = 1, 1 end end
  pcall(M.installScript, session)
  pcall(M.installUi)
  if not (f and f.player) then return end
  do local ok, e = pcall(require("src.colosseum.plus.egg.EggCarry").tick, f, dt or 1 / 60); if not ok then M.carryError = tostring(e) end end -- eg1: the first of the party an egg: WES carries it
  if M.scene then M.updateScene(dt or 1 / 60); return end
  if M.pending and not busy(f) then M.startHatch(f, M.pending) end
  M.countSteps(f, dt)
  pcall(M.yard, f)
end

return M
