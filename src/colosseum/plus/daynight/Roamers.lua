-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ DAYNIGHT round 1: ROAMING SHADOW POKeMON (COLOSSEUM_PLUS.md 44.6).
--
-- Three Shadow POKeMON slipped Cipher's cages and roam the open roads and the weather zones. Each is a + SHADOW ROSTER
-- row (data/shadow/roster.lua sh161..sh163 - one Shadow per species, plus/dex/ShadowUnique) and can be SNAGGED like any
-- other; until then it:
--   * ROAMS: it sits on one of its places for HOP_MIN minutes of the clock (the save's seed picks which), and moves on at
--     once after every meeting;
--   * keeps its own hours: LINOONE runs by day, HYPNO sleepwalks the roads at night, CASTFORM rides the weather zones
--     while their weather blows (plus/weather/Weather2.cur);
--   * meets Wes as a RANDOM encounter there (any + wild roll in that room: road biomes, zones, surf; CHANCE of the roll);
--   * FLEES after FLEE_TURNS turns (its line, the battle ends) unless snagged; the HP it lost stays lost;
--   * is tracked in the journal's WORLD tab (last seen where / when, HP, meetings, snagged).
-- Engine side, all run-time wraps (DayNight.install): PlusField.startWild (outermost: the roamer replaces the roll),
-- the battle app's runTurn (the flight), Battle19.snagged (a roamer snagged in a WILD battle keeps its Shadow id:
-- PlusCatch clears it for plain wild catches) - nothing of the disc is written.

local M = {}
M.HOP_MIN = 45
M.CHANCE = 0.34
M.FLEE_TURNS = 1
M.GATE_FLAG = "road_r2.block_cleared"
M.stats = { rolls = 0, meets = 0, fled = 0, snagged = 0, hops = 0, toasts = 0 }

M.LIST = {
  { id = "linoone", key = "sh161", species = 289, name = "LINOONE", level = 34, hours = "day",
    rooms = { "plus:road_r1", "plus:road_r2", "plus:road_r3", "plus:road_r4", "plus:road_r6" },
    line = "roam_linoone", rumour = "rumour_linoone" },
  { id = "hypno", key = "sh162", species = 97, name = "HYPNO", level = 38, hours = "night",
    rooms = { "plus:road_r3", "plus:road_r5", "plus:road_r6", "plus:road_r8", "plus:road_r9" },
    line = "roam_hypno", rumour = "rumour_hypno" },
  { id = "castform", key = "sh163", species = 385, name = "CASTFORM", level = 42, hours = "weather",
    zones = { "scorch_wash", "glare_flats", "ember_rim", "tobin_highlands", "rainwood", "hailfield", "glacier_tongue" },
    line = "roam_castform", rumour = "rumour_castform" },
}
for _, r in ipairs(M.LIST) do M[r.id] = r end

local function hashOf(...) return require("src.colosseum.plus.daynight.CipherRaid").hash(...) end

-- the save's record of one roamer
function M.rec(store, id)
  local CR = require("src.colosseum.plus.daynight.CipherRaid")
  local d = CR.rec(store)
  if not d then return nil end
  d.roam = type(d.roam) == "table" and d.roam or {}
  local r = d.roam[id]
  if type(r) ~= "table" then r = { hp = 1, seen = 0, hop = 0 }; d.roam[id] = r end
  return r, d
end

-- pure: the place (room or weather zone id) of roamer `def` for this seed at real time `now` (s) and hop offset
function M.placeAt(def, seed, now, hop)
  local slot = math.floor((now or os.time()) / (M.HOP_MIN * 60)) + (hop or 0)
  local list = def.rooms or def.zones
  local h = hashOf(seed or 1, slot, #def.id * 131 + def.species)
  return list[(h % #list) + 1], slot
end

-- the room a weather zone lies in
local function zoneRoom(zoneId)
  local okZ, Z = pcall(require, "src.colosseum.plus.weather.WeatherZones2")
  if not okZ then return nil end
  for room, list in pairs(Z.ZONES or {}) do for _, z in ipairs(list) do if z.id == zoneId then return room, z end end end
  for _, r in ipairs(Z.all and Z.all() or {}) do if r.zone and r.zone.id == zoneId then return r.room, r.zone end end
  return nil
end
M.zoneRoom = zoneRoom

-- is the roamer about (its hours / its weather) right now?
function M.awake(def, roomName)
  local DC = require("src.colosseum.plus.daynight.DayClock")
  if def.hours == "day" then local ph = DC.phase(); return ph == "day" or ph == "dawn" or ph == "dusk" end
  if def.hours == "night" then return DC.phase() == "night" end
  if def.hours == "weather" then
    local W2 = package.loaded["src.colosseum.plus.weather.Weather2"]
    local cur = W2 and W2.cur
    return cur and cur.zone and (cur.k or 0) > 0.25 and cur.zone.id or false
  end
  return true
end

-- where it is now: (roomName, zoneId|nil)
function M.where(store, def)
  local r, d = M.rec(store, def.id)
  if not r then return nil end
  local place = M.placeAt(def, d.seed, os.time(), r.hop)
  if def.zones then local room = zoneRoom(place); return room, place end
  return place, nil
end

-- the roamer met in this room now (nil = none): the first awake, unsnagged one placed here
function M.here(session, f)
  if M.off then return nil end
  local store = session and session.store
  if not (store and f and f.rec) then return nil end
  if not M.force and not store:flag(M.GATE_FLAG) then return nil end
  for _, def in ipairs(M.LIST) do
    if not store:flag("shadow.snag_" .. def.key) and not (M.force and M.force ~= def.id) then
      local room, zone = M.where(store, def)
      if M.force == def.id then room = f.rec.name; zone = zone end
      if room == f.rec.name then
        local aw = M.awake(def, room)
        if M.force == def.id or (aw and (not def.zones or aw == zone)) then return def end
      end
    end
  end
  return nil
end

-- the + text of a roamer line (ns dn)
local function line(c, key, vars)
  local Content = require("src.colosseum.plus.PlusContent")
  local s = Content.text(c, "dn", key, "en")
  if type(s) == "table" then s = table.concat(s, " ") end
  s = tostring(s or key)
  for k, v in pairs(vars or {}) do s = s:gsub("{" .. k .. "}", tostring(v)) end
  return s
end
M.line = line

-- start the roamer battle (instead of the wild roll)
function M.battle(pf, def, stage)
  local f = pf:field()
  local c = pf:content()
  local store = pf.s.store
  local B = require("src.colosseum.plus.PlusBattle")
  local tbl = { mons = { { species = def.species, min = def.level, max = def.level, catch = 45 } }, stage = def.stage }
  local spec = B.wildSpec("dn.roam_" .. def.id, tbl, { species = def.species, level = def.level, shadow = def.key }, def.name)
  spec.stage = def.stage or stage
  spec.roamer = def.id
  spec.flee = true
  local r = M.rec(store, def.id)
  f.autoMove = nil
  M.stats.meets = M.stats.meets + 1
  local ok, err = B.start(f, spec, function(result)
    pf.zoneCool = B.WILD_COOLDOWN
    M.after(pf.s, def, result)
  end, { content = c, store = store })
  if not ok then pf.s:toast("roamer battle: " .. tostring(err), 4); return false end
  local app = f.battle
  if app then pcall(M.dress, app, def, r, c) end
  r.seen = (r.seen or 0) + 1
  r.lastRoom, r.lastAt = f.rec and f.rec.name, os.time()
  store.dirty = true
  M.last = { id = def.id, room = r.lastRoom, hp = r.hp }
  return true
end

-- the battle's roamer rules: its HP as left last time, its lines, the flight after FLEE_TURNS turns
function M.dress(app, def, r, c)
  local foe = app.b and app.b.sides[2] and app.b.sides[2].active[1]
  if foe and foe.max and (r.hp or 1) < 1 then foe.hp = math.max(1, math.floor(foe.max * r.hp + 0.5)); foe.disp = foe.hp end -- (disp: the HP the HUD shows, Battle19)
  M.lastFoe = foe and { hp = foe.hp, max = foe.max } or nil
  app.plusRoamer = def.id
  local fight = app.ctx and app.ctx.fight
  if fight then
    rawset(fight, "plus_wild", line(c, def.line, { mon = def.name }))
    rawset(fight, "plus_roamfled", line(c, "roam_fled", { mon = def.name }))
  end
  local oRun = app.runTurn
  app.runTurn = function(self, ...)
    local res = oRun(self, ...)
    local q = self.queue
    local turns = self.stats and self.stats.turns or 0
    local fo = self.b.sides[2].active[1]
    if fo then M.lastFoe = { hp = fo.hp, max = fo.max } end
    if not self.b.over and turns >= M.FLEE_TURNS and fo and (fo.hp or 0) > 0 and q and q[#q] and q[#q].t == "command" then
      table.remove(q, #q)
      q[#q + 1] = { t = "msg", id = "plus_roamfled" }
      q[#q + 1] = { t = "finish" }
      self.result = "fled"
      self.plusRoamFled = true
      M.stats.fled = M.stats.fled + 1
    end
    return res
  end
end

-- after the battle: the HP it keeps, snagged, the hop away
function M.after(session, def, result)
  local store = session.store
  local r = M.rec(store, def.id)
  local f = session.field and session.field:field()
  local B = require("src.colosseum.plus.PlusBattle")
  local last = B.last
  if store:flag("shadow.snag_" .. def.key) then
    r.snagged = os.time(); M.stats.snagged = M.stats.snagged + 1
  else
    local fo = M.lastFoe
    if fo and fo.max and fo.max > 0 then r.hp = math.max(0.05, math.min(1, (fo.hp or fo.max) / fo.max)) end
    if result == "won" then r.hp = 1 end -- knocked out: it recovers and roams on (as the old roamers did)
  end
  r.hop = (r.hop or 0) + 1
  r.result = result
  M.stats.hops = M.stats.hops + 1
  store.dirty = true
end

-- journal lines
function M.lines(session)
  local store = session and session.store
  local out = {}
  if not store then return out end
  if not store:flag(M.GATE_FLAG) and not M.force then
    out[#out + 1] = { text = "No sightings yet.", dim = true }
    return out
  end
  local c = session.watcher and session.watcher.content
  for _, def in ipairs(M.LIST) do
    local r = M.rec(store, def.id)
    if store:flag("shadow.snag_" .. def.key) then
      out[#out + 1] = { text = ("SHADOW %s - SNAGGED"):format(def.name), done = true }
    elseif (r.seen or 0) > 0 then
      local where = r.lastRoom and (M.roomTitle(r.lastRoom) or r.lastRoom) or "?"
      out[#out + 1] = { text = ("SHADOW %s  HP %d%%  met %d"):format(def.name, math.floor((r.hp or 1) * 100 + 0.5), r.seen), on = true }
      out[#out + 1] = { text = ("  last seen: %s.  %s"):format(where, c and line(c, def.rumour) or ""), dim = true }
    else
      out[#out + 1] = { text = ("??? - %s"):format(c and line(c, def.rumour) or "a rumour"), dim = true }
    end
  end
  return out
end

M.TITLES = { ["plus:road_r1"] = "R1", ["plus:road_r2"] = "R2", ["plus:road_r3"] = "R3", ["plus:road_r4"] = "R4", ["plus:road_r5"] = "R5",
  ["plus:road_r6"] = "R6", ["plus:road_r8"] = "R8", ["plus:road_r9"] = "R9", ["plus:ice_road"] = "the Northreach" }
function M.roomTitle(room) return M.TITLES[room] end

-- a hint when Wes comes onto the road a roamer is on (once per hop)
function M.tick(session, f, dt)
  if not (session and f and f.rec) then return end
  local store = session.store
  if f.rec ~= M._room then
    M._room = f.rec
    local def = M.here(session, f)
    if def then
      local r = M.rec(store, def.id)
      local key = def.id .. ":" .. tostring(select(2, M.placeAt(def, select(2, M.rec(store, def.id)).seed, os.time(), r.hop)))
      if M._toasted ~= key then
        M._toasted = key
        M.stats.toasts = M.stats.toasts + 1
        local c = session.watcher and session.watcher.content
        session:toast(c and line(c, "roam_near", { mon = (r.seen or 0) > 0 and ("SHADOW " .. def.name) or "Shadow POKeMON" }) or "A dark aura lingers here...", 4)
      end
    end
  end
end

return M
