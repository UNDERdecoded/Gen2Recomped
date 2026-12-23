-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMONING SIGNAL, round 2 (COLOSSEUM_PLUS.md 45.12-45.14): WHERE things are.
--   * stageAt: the battle stage of a summon = the stage the place's OWN wild battles use (road/RoadZones' rule: the
--     region's / surface biome's stage, else the segment's `stage`; in a room, the encounter zone around the spot), else
--     nil (PlusBattle then takes the room's own "<room>_bf");
--   * spot: a piece-local point (x right, z back, h up) -> world, through the piece's turn and the road frame;
--   * THE ROADSIDE ALTARS (SummonData.ALTARS): their prop + A-only trigger added to R1-R3's content at run time (no road
--     file edited, LegendKeys.roomAdd's way), their world records and collision (the standing stones, the lectern) when
--     Wes is on that road, and the placement check (off the plots, the gathering grounds, the stops, the jump sites).
-- Pure where it can be: addAltars / altarLocal / altarCheck take plain tables.

local D = require("src.colosseum.plus.summon.SummonData")

local M = {}
M.stats = { altarsAdded = 0, altarsBuilt = 0, stages = 0 }
M.altars = {}      -- live altar records on the current road: [id] = { id, def, x, y, z, fdeg, lx, lz, key, circles }
M.altarSt = nil

local sin, cos, rad, floor, sqrt, abs = math.sin, math.cos, math.rad, math.floor, math.sqrt, math.abs

-- ---- the battle stage ------------------------------------------------------------------------------------------------------
function M.stageAt(f, wx, wz)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  local stage
  if st and st.isSegment and st.f == f and st.segDef then
    local lx, lz = wx, wz
    if st.frame then lx, lz = st.frame:toLocal(wx, wz) end
    local zone = (st.coll and st.coll.zoneAt) and st.coll:zoneAt(wx, wz) or 0
    local region = st.seg and st.seg.regionAt and st.seg.regionAt(lx, lz) or nil
    local okZ, RZ = pcall(require, "src.colosseum.plus.road.RoadZones")
    local b = okZ and RZ.biome(st.segDef, zone, st.light and st.light.phase, region) or nil
    stage = (b and b.stage) or st.segDef.stage
  else
    local B = package.loaded["src.colosseum.plus.PlusBoot"]
    local s = B and B.active
    local pf = s and s.field
    local okS, set = pcall(function() return pf:roomSet(f) end)
    for _, z in ipairs(okS and set and set.zones or {}) do
      if z.stage and abs(wx - z.x) <= (z.w or 0) + 60 and abs(wz - z.z) <= (z.d or 0) + 60 then stage = z.stage; break end
    end
  end
  M.stats.stages = M.stats.stages + 1
  M.lastStage = stage or "(room default)"
  return stage
end

-- ---- piece-local -> world ---------------------------------------------------------------------------------------------------
-- (bx, bz) = the piece's centre in road units, turn = degrees (the piece's facing), (sx, sz) = the local offset
function M.toRoad(bx, bz, turn, sx, sz)
  local r = rad(turn or 0)
  return bx + sx * cos(r) + sz * sin(r), bz - sx * sin(r) + sz * cos(r)
end
function M.spotWorld(st, bx, bz, by, turn, spot)
  local lx, lz = M.toRoad(bx, bz, turn, spot[1], spot[2])
  local wx, wz = lx, lz
  if st and st.frame then wx, wz = st.frame:toWorld(lx, lz) end
  return wx, (by or 0) + (spot[3] or 0), wz
end
-- a placed signal's record (Outpost.pieces) -> its turn in degrees
function M.turnOf(rec)
  local p = rec and rec.p or {}
  if p.ry then return p.ry end
  return (p.r or 0) * 90
end
-- the spot of a summon place: rec = a placed SIGNAL (rec.p) or an ALTAR record (rec.altar); which = a SPOTS name or a
-- { x, z, h } point of its own
function M.spot(rec, which)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  local kind = rec.altar and "altar" or "signal"
  local sp = type(which) == "table" and which or D.SPOTS[kind][which]
  if not (sp and st and st.frame) then return rec.x, (rec.y or 0) + (sp and sp[3] or 0), rec.z end
  if rec.altar then local k = D.ALTAR_SCALE or 1; return M.spotWorld(st, rec.lx, rec.lz, rec.y, rec.fdeg, { sp[1] * k, sp[2] * k, (sp[3] or 0) * k }) end
  return M.spotWorld(st, rec.p.x, rec.p.z, rec.y, M.turnOf(rec), sp)
end

-- ---- the roadside altars ------------------------------------------------------------------------------------------------------
-- the altar's road-unit centre and facing (the lectern toward the road); rx = the road's centre x at z (Terrain.curve)
function M.altarLocal(def, rx)
  local x = rx(def.z) + def.off
  return x, def.z, def.off < 0 and 90 or 270 -- (the front, local +z, turned toward the road)
end

local function curveOf(room)
  local seg = room and room.segment
  if type(seg) ~= "table" then return nil end
  local okT, T = pcall(require, "src.colosseum.plus.road.Terrain")
  if not okT then return nil end
  return T.curve(seg.curve or { { 0, 0 } })
end

-- add every altar's prop + trigger to its road's content (once per content)
function M.addAltars(c)
  if not (c and c.rooms) then return 0 end
  local n = 0
  for _, def in ipairs(D.ALTARS) do
    local room = c.rooms[def.room]
    local rx = curveOf(room)
    if room and rx then
      room._summonAltars = room._summonAltars or {}
      if not room._summonAltars[def.id] then
        room._summonAltars[def.id] = true
        local x, z, fdeg = M.altarLocal(def, rx)
        -- (the altar's model is a road decor actor seated on the land when Wes is on that road: M.tickAltars)
        room.triggers = room.triggers or {}
        room.triggers[#room.triggers + 1] = { id = "sm_altar_" .. def.id .. "_a", x = floor(x + 0.5), y = 0, z = z, w = 22, d = 22, h = 4000,
          script = "summon.altar", walkIn = false, uxHint = { icon = "hand", verb = "SUMMON", y = 28 } }
        n = n + 1
      end
    end
  end
  M.stats.altarsAdded = M.stats.altarsAdded + n
  return n
end

-- pure: is an altar spot clear of the outpost plots, the gathering grounds, the stops and the jump sites? -> ok, why
-- seg = { stops = {...} } (the road room's segment), grounds = OutpostData.GROUNDS[room], sites = JumpSites.ROADS (road units)
function M.altarCheck(def, x, z, roadX, seg, grounds, sites, plotMin, room)
  local off = x - roadX
  if abs(off) + 15 * (D.ALTAR_SCALE or 1) >= (plotMin or 212) then return false, "plot" end
  for _, s in ipairs(seg and seg.stops or {}) do
    local r = (s.r or 200) + 30
    if (x - s.x) ^ 2 + (z - s.z) ^ 2 < r * r then return false, "stop:" .. tostring(s.id) end
  end
  for _, g in ipairs(grounds or {}) do
    local gx = roadX + (g.side or 1) * (g.off or 0)
    if (x - gx) ^ 2 + (z - g.z) ^ 2 < (150 + 60) ^ 2 then return false, "ground:" .. tostring(g.id) end
  end
  for _, s in ipairs(sites or {}) do
    if s.road == def.room and abs(z - s.z) < 450 then return false, "jump:" .. tostring(s.id) end
  end
  -- summon2 (run g: R3's first spot stood by CIPHER CHECKPOINT #1): the road's story EVENTS (roadblocks, chases) along the road
  for _, e in ipairs(seg and seg.events or {}) do
    if e.z and abs(z - e.z) < (e.r or 200) + 300 then return false, "event:" .. tostring(e.id) end
  end
  -- the road room's people, doors and finds (room = the content room, optional)
  for _, l in ipairs({ "npcs", "doors", "finds", "obstacles" }) do
    for _, e in ipairs(room and room[l] or {}) do
      if e.x and e.z and (x - e.x) ^ 2 + (z - e.z) ^ 2 < 140 * 140 then return false, l .. ":" .. tostring(e.id) end
    end
  end
  return true
end

-- the live records on the road Wes is on (Outpost's road state); built once per road state
function M.tickAltars(st)
  if st == M.altarSt then return M.altars end
  M.altarSt, M.altars = st, {}
  if not (st and st.frame and st.rec) then return M.altars end
  local room = st.rec.name
  local rx = st.seg and st.seg.roadX
  for _, def in ipairs(D.ALTARS) do
    if def.room == room and rx then
      local lx, lz, fdeg = M.altarLocal(def, rx)
      lx = floor(lx + 0.5)
      local wx, wz = st.frame:toWorld(lx, lz)
      local wy = st.coll and st.coll:sample(wx, wz) or 0
      local a = { id = def.id, def = def, lx = lx, lz = lz, fdeg = fdeg, x = wx, y = wy, z = wz, altar = true, key = "altar:" .. def.id, circles = {} }
      -- the model: a road decor actor (road/RoadDecor.place seats it on the land, as the outposts' pieces), never merged
      pcall(function()
        local RD = require("src.colosseum.plus.road.RoadDecor")
        local B = package.loaded["src.colosseum.plus.PlusBoot"]
        local content = B and B.active and B.active.watcher and B.active.watcher.content
        local act, why = RD.place(st, st.f, content, D.ALTAR_PIECE, lx, lz, fdeg, D.ALTAR_SCALE or 1, false)
        if act then act.noMerge, act.summonAltar, act.lodKeep, act.drawFar = true, def.id, true, 2600; act.y = act.y + (D.ALTAR_LIFT or 0); a.actor = act; a.y = act.y; M.stats.altarActors = (M.stats.altarActors or 0) + 1
        else M.lastError = "altar " .. def.id .. ": " .. tostring(why) end
      end)
      for _, c in ipairs(D.SPOTS.altar.solid or {}) do
        local k = D.ALTAR_SCALE or 1
        local cx, cz = M.toRoad(lx, lz, fdeg, c[1] * k, c[2] * k)
        local cwx, cwz = st.frame:toWorld(cx, cz)
        if st.coll and st.coll.addCircle then st.coll:addCircle(cwx, cwz, c[3] * k); a.circles[#a.circles + 1] = st.coll.circles and st.coll.circles[#st.coll.circles] end
      end
      M.altars[def.id] = a
      M.stats.altarsBuilt = M.stats.altarsBuilt + 1
    end
  end
  return M.altars
end

return M
