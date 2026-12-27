-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 10: R13 THE STAR TRAIL joined to its two + places (data/rooms/road_r13.lua, quests/r13.lua).
--
-- R13 runs from WATCHTOWER MESA's foot (R3's STAR TRAIL mouth) to STARFALL BASIN (plus:e8_basin). Neither end is a
-- world-map place, so the road room names the Outskirt Stand at both ends only for RoadNet.validate (as the Northreach's
-- R15 does); this module:
--   * hands the road's ENDS to the + places: riding (or walking) through the a gate -> R3 at the trail mouth's way-back
--     entry ("r13:to_road_r13", legends/LegendEntries); through the b gate -> STARFALL BASIN's east gate entry
--     ("r13:basin_east", the quest's roomAdds) - road/RoadPatch.arrive wrapped once, a plain room warp (no town dissolve);
--   * keeps RoadNet.between off this road (no DRIVE pick lands on it: it has no world-map place);
--   * leaves out the two town VISTAS (road/RoadVista: the Stand's mesh would stand at both ends) - the ends are the
--     mesa and the basin rim, dressed by the road's own decor.
-- The ways in are doors: R3's trail mouth -> entry 4 (on foot, the bike waits), the basin's east gate -> entry 5; FLY to
-- the stargazers' van (entry 3). Installed from the content pass (postgame/CellKit's umbral list), once.

local M = {}
M.ROAD = "plus:road_r13"
M.ENDS = {
  a = { room = "plus:road_r3", key = "r13:to_road_r13" },
  b = { room = "plus:e8_basin", key = "r13:basin_east" },
}
M.OFF = false
M.FLIP = { [5] = true } -- entries whose waiting bike faces the a end
M.stats = { applied = 0, handoffs = 0, betweenSkips = 0, vistaSkips = 0, errors = 0 }
-- postgame13: every road joined this way (its ends that are + places; an end not listed is the road's own world-map place)
M.JOINS = {
  ["plus:road_r13"] = { ends = M.ENDS, flip = M.FLIP, vista = "none" },
  ["plus:road_r7"] = { ends = { b = { room = "plus:lq03_depot", key = "r7:depot_rail" } }, flip = { [5] = true }, vista = "a" }, -- R7 THE RAIL LINE: Pyrite (a, native) -> Ironhollow
  ["plus:road_r10"] = { ends = { b = { room = "plus:e4_rim", key = "r10:caldera_road" } }, flip = { [5] = true }, vista = "a" }, -- postgame15: R10 THE CALDERA ROAD: Mt. Battle (a, native) -> the caldera's rim
  ["plus:road_r11"] = { ends = { b = { room = "plus:saltwind_cove", key = "r11:cove_west" } }, flip = { [5] = true }, vista = "a" }, -- postgame15: R11 THE COAST ROAD: Phenac (a, native) -> Saltwind Cove's west gate
  ["plus:road_r12"] = { ends = { b = { room = "plus:e6_camp", key = "r12:camp_east" } }, flip = { [5] = true }, vista = "a" }, -- postgame15: R12 THE HIGHMESA CLIMB: Agate (a, native) -> the Windward Camp's east gate
  ["plus:road_r14"] = { ends = { a = { room = "plus:road_r1", key = "r14:to_road_r14" }, b = { room = "plus:e14_flats", key = "r14:flats_south" } }, flip = { [5] = true }, vista = "none" }, -- postgame15: R14 THE GLASS FLATS: R1's mouth -> the labyrinth flats (both + places, as R13)
  ["plus:road_r15"] = { ends = { a = { room = "plus:road_r1", key = "r15:to_road_r15" }, b = { room = "plus:aerie_ruins", key = "r15:ruins_east" } }, flip = { [5] = true }, vista = "none" }, -- cpcred1: R15 THE CRASH ROAD: R1's mouth -> THE AERIE WRECK's ruins (both + places, as R14)
  ["plus:road_r16"] = { ends = { a = { room = "plus:road_r4", key = "r16:to_road_r16" }, b = { room = "plus:i9_claim", key = "r16:claim_south" } }, flip = { [5] = true }, vista = "none" }, -- cpmine2: R16 THE BRIGHTVEIN CUT: R4's mouth -> the BRIGHTVEIN's claim yard (both + places, as R15)
}
function M.joinOf(st) local n = st and st.f and st.f.rec and st.f.rec.name; return n and M.JOINS[n] or nil, n end

-- the entry number an end's key has in the loaded content (nil: not joined)
function M.endEntry(c, which, road)
  local J = M.JOINS[road or M.ROAD]
  local e = J and J.ends[which]
  local r = e and c and c.rooms and c.rooms[e.room]
  return r and r._entryKeys and r._entryKeys[e.key] or nil
end

-- the content pass: check the joins (the keyed entries exist) and install the runtime wraps
function M.apply(c)
  if not (c and c.rooms and c.rooms[M.ROAD]) then return false, "no road" end
  M.stats.applied = M.stats.applied + 1
  M.entries = { a = M.endEntry(c, "a"), b = M.endEntry(c, "b") }
  for w, ix in pairs(M.entries) do
    if not ix and c.warnings then c.warnings[#c.warnings + 1] = "r13: the " .. w .. " end has no entry " .. M.ENDS[w].key end
  end
  pcall(M.install)
  return true
end

local function isR13(st)
  return st and st.f and st.f.rec and st.f.rec.name == M.ROAD
end

-- leave R13 at an end: a room warp to the end's + place (the road's own R.arrive bookkeeping: speed 0, spot cleared)
function M.arrive(st, which, RP, road)
  road = road or M.ROAD
  local f = st.f
  local ev = f and f.events
  if not ev or ev.phase then return false end
  local s = st.session
  local content = s and s.field and s.field.content and s.field:content()
  local e = M.JOINS[road].ends[which]
  local entry = content and M.endEntry(content, which, road)
  local ix = e and entry and s.field:roomIndex(f, e.room)
  if not ix then M.stats.errors = M.stats.errors + 1; return false end
  st.v = 0
  pcall(RP.saveSpot, st, true)
  ev.phase, ev.fade = "out", 0
  ev.target = { ix = ix, entry = entry, from = f.rec and f.rec.archive, trig = -1 }
  ev.armed = false
  ev.warps = (ev.warps or 0) + 1
  s.field.lastWarp = { room = e.room, entry = entry } -- (an original-geometry room - the basin, hm/HmGround - spawns Wes itself by this; as PlusField:warp / HmFlyCamps)
  st.arriving = which
  M.stats.handoffs = M.stats.handoffs + 1
  M.last = { which = which, room = e.room, entry = entry }
  pcall(function() require("src.core.Logger").info("colosseum+ %s: the %s end -> %s entry %d", road, which, e.room, entry) end)
  return true
end

-- postgame11: FOG NIGHTS (COLOSSEUM_PLUS.md 16.4 "DEFOG ... R13's fog nights"): on alternate nights (the device clock's day of
-- the year, even) the basin's cold air rolls over the trail - while the road's light is NIGHT the road gets hm/HmObstacles'
-- fog-room fog (a clear circle of 120 u round Wes: riding stays possible, the land past it is lost); DEFOG clears it until Wes
-- leaves the road (the fog room's own offer on arrival / A: hm.use_fog). M.FORCE = true | false overrides the schedule (tests).
M.FOG = { radius = 120, density = 0.8 }
M.FORCE = nil
function M.fogNight(phase, yday)
  if M.FORCE ~= nil then return M.FORCE end
  return phase == "night" and (tonumber(yday) or 0) % 2 == 0
end
function M.fogTick(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if M.OFF or not (st and st.f == f and isR13(st)) then return end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if not (hs and hs.f == f and st.light) then return end
  if st._r13Fog == nil then
    local okD, t = pcall(os.date, "*t")
    st._r13Fog = M.fogNight(st.light.phase, okD and t and t.yday) and true or false
    if st._r13Fog then
      st._r13FogT = { r = M.FOG.radius, density = M.FOG.density, a = 1, aTo = 1, cleared = false, asked = false, t = 0 }
      M.stats.fogNights = (M.stats.fogNights or 0) + 1
      pcall(function() require("src.core.Logger").info("colosseum+ r13: a FOG NIGHT on the trail (DEFOG clears it)") end)
    end
  end
  if not st._r13Fog then return end
  local fg = st._r13FogT
  -- (hm/HmObstacles rebuilds its state on condition changes: the same fog record is put back until DEFOG cleared it)
  if hs.fog ~= fg and not hs.fog then hs.fog = fg end
  M.fogF = f -- drawn in the road's canvas after its weather layer (weather/Weather.draw3d wrapped in M.install)
end
-- postgame14: a road's RAILWAY as one continuous mesh (road/RoadTrack; segment.track), built once per visit, drawn with the
-- road's water meshes (released with them)
function M.trackTick(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if M.OFF or not (st and st.f == f and st.isSegment and st.segDef and st.segDef.track and st.waterMeshes) or st._trackDone then return end
  st._trackDone = true
  local okT, mesh = pcall(function() return require("src.colosseum.plus.road.RoadTrack").build(st.seg, st.segDef.track) end)
  if okT and mesh then
    st.waterMeshes.waters = st.waterMeshes.waters or {}
    table.insert(st.waterMeshes.waters, mesh)
    M.stats.tracks = (M.stats.tracks or 0) + 1
  else M.trackErr = tostring(mesh) end
end

function M.install()
  if M._installed then return true end
  local okRP, RP = pcall(require, "src.colosseum.plus.road.RoadPatch")
  if not okRP or type(RP) ~= "table" or not RP.arrive then return false end
  M._installed = true
  pcall(function()
    local W = require("src.colosseum.plus.weather.Weather")
    local oD = W.draw3d
    W.draw3d = function(st, field, vp, view, vw, vh, ...)
      local n = oD(st, field, vp, view, vw, vh, ...)
      if not M.OFF and M.fogF == field and isR13(st) then
        local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
        local okF, eF = pcall(function() local hs = HO.state; if hs and hs.f == field and hs.fog then HO.drawFog(field, vp, vw, vh) end end)
        M.stats.fogDraws = (M.stats.fogDraws or 0) + 1
        if not okF then M.fogErr = tostring(eF) end
      end
      return n
    end
  end)
  local oTick = RP.tick
  if type(oTick) == "function" then
    RP.tick = function(sess, f, dt, ...)
      local r = oTick(sess, f, dt, ...)
      pcall(M.fogTick, f)
      pcall(M.trackTick, f)
      return r
    end
  end
  local oArrive = RP.arrive
  RP.arrive = function(st, which, ...)
    local J, road = M.joinOf(st)
    if not M.OFF and J and J.ends[which] then return M.arrive(st, which, RP, road) end
    return oArrive(st, which, ...)
  end
  pcall(function()
    local Net = require("src.colosseum.plus.road.RoadNet")
    local oB = Net.between
    Net.between = function(roads, from, to, ...)
      if M.OFF then return oB(roads, from, to, ...) end
      local list = {}
      for _, r in ipairs(roads or {}) do if not M.JOINS[r.room] then list[#list + 1] = r else M.stats.betweenSkips = M.stats.betweenSkips + 1 end end
      return oB(list, from, to, ...)
    end
  end)
  pcall(function()
    local RV = require("src.colosseum.plus.road.RoadVista")
    local oV = RV.build
    RV.build = function(st, f, sess, ...)
      local J = M.joinOf(st)
      if M.OFF or not J then return oV(st, f, sess, ...) end
      -- in on foot from the far end's door (R13: the basin's east gate): the waiting bike faces back toward the a end (the
      -- way the rider is going; RoadPatch parks every entry's bike facing the b end, a few hundred u from the b gate)
      local want = f and (f._plusEntryWanted or f.entryIx)
      if J.flip and J.flip[want] and st.restored and st.restored.entry == f.entryIx and not st._r13Flip then
        st._r13Flip = true
        st.heading = (st.heading or 0) + math.pi
        if st.restored.bh then st.restored.bh = st.restored.bh + math.pi end
        M.stats.flipped = (M.stats.flipped or 0) + 1
      end
      M.stats.vistaSkips = M.stats.vistaSkips + 1
      if J.vista == "a" then -- (the a end is a real place: its town vista stays; the b end's is left out)
        local def = st.segDef
        st.segDef = setmetatable({ b = false }, { __index = def })
        local ok, r = pcall(oV, st, f, sess, ...)
        st.segDef = def
        st.vista = (ok and type(r) == "table") and r or (st.vista or {})
        st.vista.b = { none = true }
        return st.vista
      end
      st.vista = { a = { none = true }, b = { none = true } }
      return st.vista
    end
  end)
  return true
end

return M
