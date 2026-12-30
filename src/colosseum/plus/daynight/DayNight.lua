-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DAYNIGHT round 1 (2026-12-22): DAY / NIGHT LIFE in the + world (COLOSSEUM_PLUS.md 44).
-- User request: "NPC schedules (shops open/close, people go home, night-only NPCs/trainers), night-only wild POKeMON
-- tables, night lighting already exists - integrate; a few night-only quests/events; Cipher raids in towns on a
-- schedule; roaming Shadow POKeMON on the roads and weather zones (rare, flee after a turn, tracked in the journal,
-- snaggable). Vanilla Colosseum untouched."
--
--   M.apply(c)        PlusContent.load's hook (one "-- daynight1" line): DayData's schedules written into the LOADED
--                     content - `when` clock conditions on the listed people, the shops' CLOSED boards, the night people
--                     and their lanterns, the road trainers' night shifts, the zones' night tables, DN1's star shards.
--                     Another author's room file is never edited; nothing changes outside a + run.
--   M.install(s)      PlusBoot's "-- daynight1" line: run-time wraps (PlusField.update -> M.tick; PlusField.startWild ->
--                     the roamers; PlusBattle.trainerSpec -> the raid parties' levels; Battle19.snagged -> a snagged
--                     roamer keeps its Shadow id).
--   M.drawJournal     the journal's WORLD tab (PlusJournal's "-- daynight1" lines).
-- The clock is the road's (DayClock); the night LOOK is the lights' (plus/lights, plus/road) - this module adds life.

local M = {}
M.stats = { applied = 0, shops = 0, home = 0, night = 0, shifts = 0, zones = 0, shards = 0, wraps = 0, roamRolls = 0, raidScaled = 0 }

local function copy(t) local o = {}; for k, v in pairs(t or {}) do o[k] = v end; return o end
local function both(a, b) if a == nil then return b end; return { all = { a, b } } end
local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end return nil end
local function clock(h, D) local t = D.HOURS[h]; return { clock = { t[1], t[2] } } end

-- ---- the content hook ---------------------------------------------------------------------------------------------
function M.apply(c)
  if type(c) ~= "table" or type(c.rooms) ~= "table" then return 0 end
  local D = require("src.colosseum.plus.daynight.DayData")
  local n = 0
  local function room(name)
    local d = c.rooms[name]
    if not d or d._dn1 == c then return d, false end
    return d, true
  end
  local touched = {}
  local function mark(name, d) touched[name] = d end
  -- shops: the clerk keeps hours; at night a CLOSED board on the counter (A reads it)
  for _, s in ipairs(D.SHOPS) do
    local d = room(s.room)
    local e = d and byId(d.npcs, s.npc)
    if e and not e._dn1 then
      e._dn1 = true
      e.when = both(e.when, clock("shop", D))
      local closed = { clock = { D.HOURS.shop[2], D.HOURS.shop[1] } }
      d.props = d.props or {}
      d.props[#d.props + 1] = { id = "dn_closed_" .. s.npc, piece = "signage.chalkboard", x = e.x, y = e.y or 0, z = e.z, f = e.f or 0, scale = 0.45, solid = false, when = closed }
      d.triggers = d.triggers or {}
      d.triggers[#d.triggers + 1] = { id = "dn_closed_t_" .. s.npc, x = e.x, y = e.y or 0, z = e.z, w = 16, d = 46, h = 40, script = "dn.shop_closed", when = closed, -- cpmap5: d 46 (was 26: the deep counters of DRIFTWOOD, HOLLOWMERE and the canal shop kept Wes 8 u short of the CLOSED board)
        uxHint = { icon = "clue" } }
      M.stats.shops = M.stats.shops + 1; n = n + 1; mark(s.room, d)
    end
  end
  -- townsfolk go home at night; people with their own hours
  for rn, ids in pairs(D.HOME) do
    local d = room(rn)
    for _, id in ipairs(ids) do
      local e = d and byId(d.npcs, id)
      if e and not e._dn1 then e._dn1 = true; e.when = both(e.when, clock("folk", D)); M.stats.home = M.stats.home + 1; n = n + 1; mark(rn, d) end
    end
  end
  for rn, map in pairs(D.DAYHOURS) do
    local d = room(rn)
    for id, h in pairs(map) do
      local e = d and byId(d.npcs, id)
      if e and not e._dn1 then e._dn1 = true; e.when = both(e.when, clock(h, D)); n = n + 1; mark(rn, d) end
    end
  end
  -- night people on a spot a day person leaves
  for _, s in ipairs(D.NIGHT_NPCS) do
    local d = room(s.room)
    local spot = d and byId(d.npcs, s.spot)
    if spot and not byId(d.npcs, s.id) then
      local w = clock(s.hours, D)
      d.npcs[#d.npcs + 1] = { id = s.id, char = s.char, x = spot.x, y = spot.y or 0, z = spot.z, f = spot.f or 0, talk = s.talk, name = s.name, when = w, across = s.across or spot.across }
      d.props = d.props or {}
      for i, p in ipairs(s.props or {}) do
        d.props[#d.props + 1] = { id = s.id .. "_p" .. i, piece = p.piece, x = spot.x + (p.dx or 0), y = spot.y or 0, z = spot.z + (p.dz or 0), f = p.f or 0, scale = p.scale or 1, solid = false, when = w }
      end
      M.stats.night = M.stats.night + 1; n = n + 1; mark(s.room, d)
    end
  end
  -- the road trainers' shifts (the night trainer's party: the day trainer's top level + 1)
  for _, s in ipairs(D.SHIFTS) do
    local d = room(s.room)
    local day = d and byId(d.npcs, s.day)
    if day and not byId(d.npcs, s.id) then
      day.when = both(day.when, clock("roadDay", D))
      d.npcs[#d.npcs + 1] = { id = s.id, char = s.char, x = day.x, y = day.y, z = day.z, f = day.f, trainer = s.trainer, sight = day.sight or 70, name = s.name,
        when = clock("roadNight", D) }
      local dt, nt = c.trainers and c.trainers[day.trainer], c.trainers and c.trainers[s.trainer]
      if dt and nt and not nt._dn1 then
        nt._dn1 = true
        nt.model, nt.stage = nt.model or dt.model, nt.stage or dt.stage
        local top = 0
        for _, m in ipairs(dt.mons or {}) do top = math.max(top, m.level or 0) end
        if top > 0 then for i, m in ipairs(nt.mons or {}) do m.level = math.max(2, math.min(100, top + (i == #nt.mons and 1 or 0))) end end
      end
      M.stats.shifts = M.stats.shifts + 1; n = n + 1; mark(s.room, d)
    end
  end
  -- night tables for the zones that had one table
  for rn, map in pairs(D.NIGHT_ZONES) do
    local d = room(rn)
    for zid, tbl in pairs(map) do
      local z = d and byId(d.zones, zid)
      if z and z.night == nil and c.encounters and c.encounters[tbl] then z.night = tbl; M.stats.zones = M.stats.zones + 1; n = n + 1; mark(rn, d) end
    end
  end
  -- DN1's star shards (road units): a glint at night once LIO asked, until picked up
  for _, s in ipairs(D.SHARDS) do
    local d = room(s.room)
    if d and not byId(d.triggers, "dn_shard_t_" .. s.id) then
      local w = { all = { { phase = "night" }, { flag = "dn.asked" }, { flag = "dn.shard_" .. s.id, is = false } } }
      d.props = d.props or {}
      d.props[#d.props + 1] = { id = "dn_shard_" .. s.id, piece = "legends.crystal_cluster", x = s.x, y = 18, z = s.z, f = 0, scale = 0.14, solid = false, when = w }
      d.triggers = d.triggers or {}
      d.triggers[#d.triggers + 1] = { id = "dn_shard_t_" .. s.id, x = s.x, y = 0, z = s.z, w = 14, d = 14, h = 4000, script = "dn.shard", when = w, uxHint = { icon = "item", y = 44 } } -- csys3: the bubble over the crystal's top (at its default height it hid R3's ground glint)
      M.stats.shards = M.stats.shards + 1; n = n + 1; mark(s.room, d)
    end
  end
  for name, d in pairs(touched) do d._dn1 = c end
  M.stats.applied = M.stats.applied + 1
  c.daynight = { changes = n }
  return n
end

-- ---- run time -----------------------------------------------------------------------------------------------------
local function wrapStartWild()
  local okP, PF = pcall(require, "src.colosseum.plus.PlusField")
  if not okP or type(PF) ~= "table" or type(PF.startWild) ~= "function" then return end
  if PF.startWild == M._startWild then return end
  local o = PF.startWild
  local mine
  mine = function(self, ref, zoneId, stage)
    local R = require("src.colosseum.plus.daynight.Roamers")
    local f = self:field()
    if f and not f.battle then
      local okH, def = pcall(R.here, self.s, f)
      if okH and def then
        M.stats.roamRolls = M.stats.roamRolls + 1
        R.stats.rolls = R.stats.rolls + 1
        local rnd = (self.random or math.random)()
        if R.force == def.id or rnd < R.CHANCE then
          local okB, started = pcall(R.battle, self, def, stage)
          if okB and started then return true end
          if not okB then M.lastError = tostring(started) end
        end
      end
    end
    return o(self, ref, zoneId, stage)
  end
  PF.startWild = mine
  M._startWild = mine
  M.stats.wraps = M.stats.wraps + 1
end

-- a roamer snagged in a WILD battle keeps its Shadow id (PlusCatch clears it for plain wild catches)
function M.ensureSnag()
  local B19 = package.loaded["src.colosseum.battle.Battle19"]
  if not (B19 and B19._plusCatch) or B19._dnRoam then return end
  B19._dnRoam = true
  local o = B19.snagged
  B19.snagged = function(self, m, item)
    local sid = m and m.shadowId
    local r = o(self, m, item)
    if self and self.plusSpec and self.plusSpec.roamer and self.snaggedList then
      local mem = self.snaggedList[#self.snaggedList]
      if mem and sid then mem.shadow = sid end
    end
    return r
  end
end

function M.install(session)
  M.session = session
  require("src.colosseum.plus.daynight.CipherRaid").session = session
  require("src.colosseum.plus.daynight.DayClock").store = session and session.store -- daynight2: the game clock lives in the save
  M.installClock()
  if M._installed then return end
  M._installed = true
  local okP, PF = pcall(require, "src.colosseum.plus.PlusField")
  if okP and type(PF) == "table" then
    local oU = PF.update
    PF.update = function(self, dt, ...)
      local r = oU(self, dt, ...)
      local ok, err = pcall(M.tick, self.s, self:field(), dt)
      if not ok then M.lastError = tostring(err) end
      return r
    end
  end
  -- the raid parties' levels follow Wes's party (a raid can come at any point of the game)
  local okB, B = pcall(require, "src.colosseum.plus.PlusBattle")
  if okB and type(B) == "table" then
    local oS = B.trainerSpec
    B.trainerSpec = function(ref, t, nameText, ...)
      local spec = oS(ref, t, nameText, ...)
      if type(ref) == "string" and ref:match("^dnraid%.") then pcall(M.scaleRaid, spec, t) end
      return spec
    end
  end
  wrapStartWild()
end

-- the raid party: around the party's top-three average (lookouts -3, the peon -2, the captain +1)
M.RAID_ADD = { lookout = -3, peon = -2, captain = 1 }
function M.partyLevel()
  local s = M.session
  local f = s and s.field and s.field:field()
  local party = f and f.scripts and f.scripts.shop and f.scripts.shop.st and f.scripts.shop.st.party
  local lv = {}
  for _, m in ipairs(party or {}) do lv[#lv + 1] = m.level or 1 end
  table.sort(lv, function(a, b) return a > b end)
  local sum, k = 0, 0
  for i = 1, math.min(3, #lv) do sum = sum + lv[i]; k = k + 1 end
  return k > 0 and math.floor(sum / k + 0.5) or 20
end
function M.scaleRaid(spec, t)
  local base = M.partyLevel()
  local add = M.RAID_ADD[t.role or "peon"] or 0
  for i, m in ipairs(spec.mons or {}) do m.level = math.max(12, math.min(78, base + add + (i - 1) % 2)) end
  M.stats.raidScaled = M.stats.raidScaled + 1
end

-- daynight2: road/RoadPatch.clockMinutes (the sky, the night lights, LightWild, Weather2, BUILD's look ...) reads DayClock
function M.installClock()
  local okR, RP = pcall(require, "src.colosseum.plus.road.RoadPatch")
  if not okR or type(RP) ~= "table" or RP._dnClock then return end
  RP._dnClock = true
  RP._clockWas = RP.clockMinutes
  RP.clockMinutes = function() return require("src.colosseum.plus.daynight.DayClock").minute() end
end

-- daynight2: switching DAY/NIGHT CYCLE mid-game - a short fade, the people / raid conditions re-checked at once
function M.modeTick(session, f)
  local DC = require("src.colosseum.plus.daynight.DayClock")
  local mode = DC.mode()
  if M._mode and M._mode ~= mode then
    M.stats.modeSwitches = (M.stats.modeSwitches or 0) + 1
    local pf = session.field
    if pf and not f.battle then
      pf.fade = { dir = "out", s = 0.25, done = function() pf.dirty = true; pf.fade = { dir = "in", s = 0.35 } end }
    elseif pf then pf.dirty = true end
    M.lastSwitch = { from = M._mode, to = mode, minute = DC.minute() }
  end
  M._mode = mode
end

function M.tick(session, f, dt)
  if not (session and f) then return end
  if M.OFF then return end
  do local DC = require("src.colosseum.plus.daynight.DayClock"); DC.store = session.store; DC.advance(session.store) end -- daynight2: the game clock runs
  pcall(M.modeTick, session, f) -- daynight2
  wrapStartWild()
  M.ensureSnag()
  do local nt = require("src.colosseum.plus.daynight.DayClock").phase() == "night"; local st = session.store; if st and st:var("dn.night") ~= nt then st:setVar("dn.night", nt) end end -- (the quest scripts read it: no require there)
  pcall(M.smokeTick, session, f) -- daynight2
  pcall(function() require("src.colosseum.plus.daynight.DiscCap").tick(f) end) -- csys2: the cut wall under the STAND diner's open south edge (daynight/DiscCap)
  pcall(M.registerSparkle) -- daynight3: the shards use HIDDEN-ITEM FX's ground sparkle (finds/FindSparkle) - no glow of our own
  pcall(require("src.colosseum.plus.daynight.CipherRaid").tick, session, f)
  pcall(require("src.colosseum.plus.daynight.Roamers").tick, session, f, dt)
end

-- daynight2: the raid captain's SMOKE BALL - his script sets + var "dnraid.smoke" = target (scripts have no require); a
-- smoke burst (hm/HmAnim's "smoke" kind, drawn over disc rooms) at his feet
M.stats.smokes = 0
M.SMOKE_DELAY = 2.2 -- s after the script asks (the shot's glide + hold + shake come first)
M.SMOKE_DELAY_AT = { stand_diner = 0.45 } -- csys2: the diner's captain keeps the room's camera (quests/dnraid scene(): a 0.6 s shake, then the line) - the burst lands with the line, not 1.6 s after it
function M.smokeTick(session, f)
  local st = session.store
  local now = love and love.timer and love.timer.getTime() or os.clock()
  local v = st and st:var("dnraid.smoke")
  if v then st:setVar("dnraid.smoke", false); M._smokeAt = { tgt = v, t = now + (M.SMOKE_DELAY_AT[v] or M.SMOKE_DELAY) } end -- daynight3: burst with the smoke line, not before the shot
  local pend = M._smokeAt
  if not pend or now < pend.t then return end
  M._smokeAt = nil
  local tgt = pend.tgt
  local pf = session.field
  local a = pf and pf.npcIndex and pf.npcIndex["dnr_" .. tostring(tgt) .. "_captain"]
  if not a then return end
  local Anim = require("src.colosseum.plus.hm.HmAnim")
  if Anim.busy() then Anim.stop() end
  local an = Anim.start(f, nil, { a.x, a.y, a.z }, "smoke")
  an.t = Anim.HIT_AT - 0.05
  an.untilT = Anim.HIT_AT + 3.4 -- (the billows hang through the line)
  M.stats.smokes = M.stats.smokes + 1
end

-- daynight3: the STAR SHARDS sparkle like every hidden find - the game's own ground sparkle ("kirari", finds/FindSparkle by
-- HIDDEN-ITEM FX). r2's custom cool light is gone. The shards are no finds (no item row), so they are offered through
-- FindSparkle.extra (a list of fn(session, f) -> { { id, x, z, y } } live spots in field units) when that hook exists.
-- csys2: the glint's spot = M.SPARKLE_OFF u from the crystal toward the road's line (the side Wes and the road camera come
-- from; r3's fixed +7 / +4 sat on the crystal's far side, behind its faces), else r3's offset
M.SPARKLE_OFF = 13
function M.sparkleAt(a, f, s)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and st.frame and st.frame.toWorld and s then
    local ok, rx, rz = pcall(st.frame.toWorld, st.frame, 0, s.z)
    if ok and type(rx) == "number" then
      local dx, dz = rx - a.x, rz - a.z
      local d = math.sqrt(dx * dx + dz * dz)
      if d > 1 then return a.x + dx / d * M.SPARKLE_OFF, a.z + dz / d * M.SPARKLE_OFF end
    end
  end
  return a.x + 7, a.z + 4
end
function M.shardSpots(session, f)
  local out = {}
  local pf = session and session.field
  if not (pf and f and f.rec) then return out end
  for _, s in ipairs(require("src.colosseum.plus.daynight.DayData").SHARDS) do
    local a = s.room == f.rec.name and pf.npcIndex and pf.npcIndex["dn_shard_" .. s.id]
    if a and not a.hidden then local sx, sz = M.sparkleAt(a, f, s); out[#out + 1] = { id = "dn_shard_" .. s.id, x = sx, z = sz } end -- csys2: on the road's side of the crystal; y from FindSparkle (the drawn ground: its meshY) -- daynight3: beside the crystal (its faces hid a sparkle under it), y from the road floor (FindSparkle)
  end
  M.stats.sparkles = #out
  return out
end
function M.registerSparkle()
  if M._sparkleReg then return end
  local FS = package.loaded["src.colosseum.plus.finds.FindSparkle"]
  if type(FS) ~= "table" then return end
  FS.extra = FS.extra or {}
  table.insert(FS.extra, M.shardSpots)
  M._sparkleReg = true
end
-- ---- the journal's WORLD tab ---------------------------------------------------------------------------------------
function M.lines(session)
  local DC = require("src.colosseum.plus.daynight.DayClock")
  local D = require("src.colosseum.plus.daynight.DayData")
  local m = DC.minute()
  local ph = DC.phase(m)
  local out = {}
  out[#out + 1] = { head = true, text = ("ORRE  %s  -  %s"):format(DC.hhmm(m), ph:upper()) }
  out[#out + 1] = { text = DC.mode() == "real" and "Cycle: REAL CLOCK (your device's time)" or ("Cycle: NORMAL - game day %d (a day passes in 3 real hours)"):format(DC.dayIndex() + 1), dim = true } -- daynight2
  local shopOpen = DC.within(m, D.HOURS.shop[1], D.HOURS.shop[2])
  out[#out + 1] = { text = shopOpen and ("Town shops open until %s (roadside marts never close)"):format(D.HOURS.shop[2])
    or ("Town shops closed until %s - roadside marts and PYRITE's NIGHT MARKET are open"):format(D.HOURS.shop[1]), on = not shopOpen }
  local night = DC.within(m, D.HOURS.roadNight[1], D.HOURS.roadNight[2])
  out[#out + 1] = { text = night and "Night trainers are out on R2, R3, R5, R8 and R9" or ("Night people come out at %s"):format(D.HOURS.night[1]), on = night }
  out[#out + 1] = { head = true, text = "CIPHER RAIDS" }
  for _, l in ipairs(require("src.colosseum.plus.daynight.CipherRaid").lines(session)) do out[#out + 1] = l end
  out[#out + 1] = { head = true, text = "ROAMING SHADOWS" }
  for _, l in ipairs(require("src.colosseum.plus.daynight.Roamers").lines(session)) do out[#out + 1] = l end
  return out
end

M.JOURNAL_SCALE = 0.82
function M.drawJournal(session, f, ui, a, th)
  local lines = M.lines(session)
  local DIM, GOLD, GREEN, WHITE = { 0.65, 0.75, 0.68, a }, { 1, 0.86, 0.35, a }, { 0.12, 0.94, 0, a }, { 1, 1, 1, a }
  local sc = M.JOURNAL_SCALE
  local y, bottom = 148, 430
  local lh = math.floor(th * sc) + 1
  for _, l in ipairs(lines) do
    local col = l.head and GREEN or (l.on and GOLD or (l.done and WHITE or DIM))
    local parts = ui:wrap(1, (l.head and "" or (l.on and "* " or (l.done and "+ " or ""))) .. l.text, math.floor(570 / sc)) or { l.text }
    for i, s in ipairs(parts) do
      if y + lh > bottom then return true end
      ui:text(1, (i > 1 and "   " or "") .. s, 42, y, { color = col, scale = sc })
      y = y + lh
    end
    if l.head then y = y + 2 end
  end
  return true
end

return M
