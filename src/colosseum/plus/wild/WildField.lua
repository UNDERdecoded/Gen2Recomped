-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ WILDMON round 1: POKeMON IN THE FIELD (COLOSSEUM_PLUS.md 33; user 2026-12-19: "more Pokemon in the road
-- areas and new areas etc moving around swimming around, that can be interacted with and battled, in towns if they're
-- claimed they shouldn't be battled though").
--
--   * WILD: in a + wild area (a road segment, a + room with encounter zones, a SURF pool / the sea, the seabed) a few
--     wild POKeMON stand, graze, wander, swim, fly and dive, each rolled from the area's OWN encounter table at its
--     spot (the road's biome under it + the clock's night table, a zone's table, the water's `wild` table, the seabed
--     region's table; DexRoute as every wild start). Touch one (walk into it) or press A facing it: the battle with
--     THAT POKeMON (species / level) through the + wild battle (PlusBattle.wildSpec / start: intro, catch, RUN);
--     afterwards it is gone. Never a Shadow. Never on the bike. A REPEL keeps weaker ones away. They despawn far from
--     Wes and respawn out of view; a hard cap per room (phone: lower); all hidden while a scene camera holds the view.
--   * CLAIMED: in towns and camps (WildRules.TOWNS) people's POKeMON (wild/WildClaimed) walk by their owners; A =
--     their cry + a line naming the owner + "you can't battle it". Never a battle.
--   * RANDOM ENCOUNTERS in a room with visible spawns: kept at WildRules.RANDOM (the startWild wrap below).
-- No shared file is edited beyond one PlusBoot line: PlusField's pressA / startWild are wrapped once at run time.
-- Models are the species' disc battle models BY REFERENCE (FieldSummary17, as the Day-Care yard); the walk cycles plug
-- in through wild/WildAnim (the FOLLOW agent's seam).

local Rules = require("src.colosseum.plus.wild.WildRules")
local Anim = require("src.colosseum.plus.wild.WildAnim")

local M = {}
M.OFF = false
M.SPAWN_EVERY = 0.4   -- s between two spawn attempts
M.TRIES = 4           -- candidate spots per attempt
M.GRACE = 1.5         -- s after a room load with no touch battle
M.COOL = 3.0          -- s after a field battle with no touch battle
M.FLY_H = 30          -- a flyer's height over the ground (u)
M.FLY_LOW = 10        -- cphover1: a wild wings-out flyer's flight base (u); its lowest point = this + its fly gap (8-12 u) + 0-6
M.LOADS_PER_TICK = 1  -- new species models loaded per tick (the first fill spreads over a few frames)
M.ATTACH_PER_TICK = 1 -- round 2: walk-cycle attaches (wild/WildAnim -> follow/FollowWild's rig build) per tick
M.stats = { spawned = 0, despawned = 0, battles = 0, touched = 0, aBattles = 0, talks = 0, claimed = 0, randomSkipped = 0,
  randomKept = 0, sceneHidden = 0, repelled = 0, rejected = 0, missing = 0, swims = 0, flies = 0, dives = 0, results = {} }
M.state = nil
M.last = nil

local sqrt, sin, cos, pi, abs, min, max = math.sqrt, math.sin, math.cos, math.pi, math.abs, math.min, math.max
local function rnd() return (M.random or math.random)() end
local function now() return love and love.timer and love.timer.getTime() or os.clock() end
local function log(fmt, ...) local a = { ... }; pcall(function() require("src.core.Logger").info("colosseum+ wildmon: " .. fmt, unpack(a)) end) end

-- ---- context ----------------------------------------------------------------------------------------------------
local function roadState(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and st.isSegment and st.coll and st.seg then return st end
  return nil
end
local function hmState(f)
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local hs = HO and HO.state
  if hs and hs.f == f then return hs end
  return nil
end
-- the water defs as hm/HmSurf reads them ({ kind, x, z, r, def, o })
local function waterList(f)
  local hs = hmState(f)
  local out = {}
  for _, o in ipairs(hs and hs.list or {}) do
    if o.kind == "water" then out[#out + 1] = { kind = "water", x = o.x, z = o.z, r = o.def and o.def.r or 24, def = o.def, o = o } end
  end
  return out
end
local function inWater(list, x, z)
  local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
  if not (HS and HS.inWater) or #list == 0 then return nil end
  local ok, w = pcall(HS.inWater, list, x, z)
  return ok and w or nil
end
function M.sceneActive(f)
  local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]
  if SC and (SC.skippable ~= nil or SC.tourOn ~= nil) then return true end
  if SC and SC.holds then local ok, h = pcall(SC.holds, f); if ok and h then return true end end
  local SS = package.loaded["src.colosseum.plus.space.SpaceScene"]
  if SS and SS.f == f and (SS.owned ~= nil or SS.path ~= nil) then return true end
  local cut = f.scripts and f.scripts.cut
  if cut and cut.locked then return true end
  return false
end
local function busy(session, f)
  if f.battle or (f.events and (f.events.phase or f.events.box or f.events.choiceBox)) then return true end
  if f.bag and f.bag.ui then return true end
  if session.runner and session.runner.busy and session.runner:busy() then return true end
  local DC = package.loaded["src.colosseum.plus.daycare.DayCarePlus"]
  if DC and DC.scene then return true end
  return false
end
local function phone()
  if os.getenv and os.getenv("PHONE") == "1" then return true end
  local ok, VM = pcall(require, "src.core.VideoMode")
  if ok and VM and VM.isMobile then local okM, v = pcall(VM.isMobile); return okM and v or false end
  return false
end
local function phaseNow(st)
  if st and st.light and st.light.phase then return st.light.phase end
  local ok, LW = pcall(require, "src.colosseum.plus.light.LightWild")
  return ok and LW.phase() or "day"
end
local function repelInfo(session, f)
  local ok, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  if not ok then return 0, nil end
  local steps = 0
  pcall(function() steps = PI.rec(session.store).repel or 0 end)
  local lead
  pcall(function() lead = PI.leadLevel(f.scripts.shop.st.party) end)
  return steps, lead
end

-- the species' disc battle model (cached per field; false = none)
local function modelFor(f, sp)
  if f._wildModelsOf ~= f.models then f._wildModels, f._wildAsked, f._wildModelsOf = nil, nil, f.models end -- follow3: a room change released the meshes (Field:unloadRoom): no cached model from the old room (the e6_camp "released" crash)
  f._wildModels = f._wildModels or {}
  local c = f._wildModels[sp]
  if c ~= nil then return c or nil end
  local out = false
  local t0 = now()
  pcall(function()
    local S = require("src.colosseum.field.FieldSummary17")
    local d = S.data(f)
    local archive = d and S.archiveFor(d, sp, 0)
    local rec = archive and S.record(f, archive)
    if rec then
      local tm = now()
      local m = require("src.colosseum.field.FieldActor").model(f, rec)
      M.stats.meshMs = (now() - tm) * 1000
      if m and m.mesh then out = { m = m, archive = archive, info = d and d.models and d.models[archive] } end
    end
  end)
  f._wildModels[sp] = out
  local ms = (now() - t0) * 1000
  M.stats.loads = (M.stats.loads or 0) + 1
  if ms > (M.stats.loadMsMax or 0) then M.stats.loadMsMax = ms; M.stats.loadMaxSp = sp end
  if ms > 200 then log("slow model load: species %s %.0f ms (mesh + clips %.0f ms)", tostring(sp), ms, M.stats.meshMs or -1) end
  return out or nil
end

-- round 3: the species' model WITHOUT a hitch - FOLLOW's background loader (follow/FollowLoad: a thread inflates and
-- decodes, one main-thread step a frame; the model lands in field.models as FieldActor.model would make it). -> the model
-- entry when ready, else nil (requested). Without FollowLoad: the synchronous loader (modelFor) - the caller's budget rules.
function M.loader()
  if M.ASYNC == false then return nil end
  local ok, Load = pcall(require, "src.colosseum.follow.FollowLoad")
  if ok and type(Load) == "table" and Load.request and Load.ready then return Load end
  return nil
end
function M.modelReady(f, sp)
  if f._wildModelsOf ~= f.models then f._wildModels, f._wildAsked, f._wildModelsOf = nil, nil, f.models end -- follow3: a room change released the meshes (Field:unloadRoom): no cached model from the old room (the e6_camp "released" crash)
  f._wildModels = f._wildModels or {}
  local c = f._wildModels[sp]
  if c ~= nil then return c or nil end
  local Load = M.loader()
  if not Load then return nil end
  f._wildRecs = f._wildRecs or {}
  local r = f._wildRecs[sp]
  if r == nil then
    r = false
    pcall(function()
      local S17 = require("src.colosseum.field.FieldSummary17")
      local d = S17.data(f)
      local archive = d and S17.archiveFor(d, sp, 0)
      local rec = archive and S17.record(f, archive)
      if rec then r = rec end
    end)
    f._wildRecs[sp] = r
  end
  if not r then f._wildModels[sp] = false; return nil end
  if Load.ready(f, r) then M.stats.asyncReady = (M.stats.asyncReady or 0) + 1; return modelFor(f, sp) end -- (cached by now: no load)
  if not (f._wildAsked and f._wildAsked[sp]) then
    f._wildAsked = f._wildAsked or {}
    f._wildAsked[sp] = true
    Load.request(f, r)
    M.stats.asyncRequests = (M.stats.asyncRequests or 0) + 1
  end
  return nil
end
-- is a species' model there (or known to be missing)? requests it in the background when it can
local function haveModel(f, sp)
  if f._wildModelsOf ~= f.models then f._wildModels, f._wildAsked, f._wildModelsOf = nil, nil, f.models end -- follow3: a room change released the meshes (Field:unloadRoom): no cached model from the old room (the e6_camp "released" crash)
  if f._wildModels and f._wildModels[sp] ~= nil then return true end
  if M.loader() then return M.modelReady(f, sp) ~= nil or (f._wildModels and f._wildModels[sp] == false) end
  return false
end
M.haveModel = haveModel

-- ---- the room's spawn sources -----------------------------------------------------------------------------------
local function doorsNear(set, x, z)
  for _, d in ipairs(set and set.doors or {}) do
    if (x - d.x) ^ 2 + (z - d.z) ^ 2 < Rules.NEAR_DOOR ^ 2 then return true end
  end
  for _, t in ipairs(set and set.triggers or {}) do
    if abs(x - t.x) <= (t.w or 0) + 12 and abs(z - t.z) <= (t.d or 0) + 12 then return true end
  end
  return false
end
local function blocked(coll, x, y, z)
  if not (coll and coll.pushWalls) then return false end
  local ok, nx, nz = pcall(coll.pushWalls, coll, x, y, z, 4, 17)
  if not ok or not nx then return false end
  return (nx - x) ^ 2 + (nz - z) ^ 2 > 0.25
end
local function floorY(f, x, z, yRef, range)
  if not (f.coll and f.coll.floorAt) then return nil end
  local ok, y = pcall(f.coll.floorAt, f.coll, x, z, (yRef or 0) + (range or 60), (range or 60) * 2)
  return ok and y or nil
end

-- the + content table for a ref (DexRoute) and the night swap of a zone (LightWild)
local function tableFor(c, ref)
  local okR, DR = pcall(require, "src.colosseum.plus.dex.DexRoute")
  if okR then ref = DR.route(ref, c) end
  return c.encounters and c.encounters[ref], ref
end

-- a candidate spot on a road segment: { x, y, z, ref, stage, surface }
local function roadSpot(S, f, x, z)
  local st = S.road
  local lx, lz = x, z
  if st.frame then lx, lz = st.frame:toLocal(x, z) end
  local b = st.bounds
  if b and (lx < b[1] or lx > b[3] or lz < b[2] or lz > b[4]) then return nil, "bounds" end
  local RZ = require("src.colosseum.plus.road.RoadZones")
  if RZ.stopAt(st.segDef, lx, lz) then return nil, "stop" end
  local seg = st.seg
  if not S.underwater and seg.waterAt then
    local okW, cls, L = pcall(seg.waterAt, x, z)
    if okW and cls == "deep" and L then
      local w = inWater(S.water, x, z)
      local def = w and w.def
      local ref = def and def.wild
      if not ref and st.segDef and st.segDef.sea then ref = st.segDef.sea.wild end
      if not ref then return nil, "dry water" end
      return { x = x, y = L, z = z, ref = ref, stage = def and def.stage or (st.segDef.sea and st.segDef.sea.stage), surface = "water", water = L }
    end
    if okW and cls == "shallow" then return nil, "shallow" end
  end
  local zone = st.coll.zoneAt and st.coll:zoneAt(x, z) or 0
  local region = seg.regionAt and seg.regionAt(lx, lz) or nil
  if zone == 0 and not (region and region.biomes) then return nil, "road" end
  if zone == 5 and not S.underwater then return nil, "water kind" end
  local e = RZ.biome(st.segDef, zone == 0 and 1 or zone, S.phase, region)
  if not (e and e.table) then return nil, "no biome table" end
  local okY, y = pcall(st.coll.sample, st.coll, x, z)
  if not okY or type(y) ~= "number" then return nil, "no ground" end
  return { x = x, y = y, z = z, ref = e.table, stage = e.stage or st.segDef.stage, surface = S.underwater and "deep" or "land", region = region and region.id }
end

-- a candidate inside a + zone box
local function zoneSpot(S, f, z)
  local x = z.x + (rnd() * 2 - 1) * z.w * 0.9
  local zz = z.z + (rnd() * 2 - 1) * z.d * 0.9
  local y = floorY(f, x, zz, z.y or 0, (z.h or 20) + 20)
  if not y then return nil, "no floor" end
  if abs(y - (z.y or y)) > (z.h or 20) + 4 then return nil, "zone height" end
  if inWater(S.water, x, zz) then return nil, "zone water" end
  local ref = z.table
  local okL, LW = pcall(require, "src.colosseum.plus.light.LightWild")
  if okL and (z.night or z.dusk or z.dawn) then ref = LW.tableFor(z, S.phase) or ref end
  return { x = x, y = y, z = zz, ref = ref, stage = z.stage, surface = S.underwater and "deep" or "land", zone = z }
end

-- a candidate on a SURF pool (not the sea: the road sampler has it)
local function poolSpot(S, f, w)
  local d = w.def or {}
  local r = d.r or 24
  local x, z
  if d.poly then
    local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
    for _, p in ipairs(d.poly) do x0, z0, x1, z1 = min(x0, p[1]), min(z0, p[2]), max(x1, p[1]), max(z1, p[2]) end
    x, z = x0 + rnd() * (x1 - x0), z0 + rnd() * (z1 - z0)
  else
    local a, rr = rnd() * 2 * pi, sqrt(rnd()) * r * 0.85
    x, z = w.x + sin(a) * rr, w.z + cos(a) * rr
  end
  local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
  if not (HS and HS.inShape and HS.inShape(w, x, z)) then return nil, "pool edge" end
  local y = floorY(f, x, z, d.y or (w.o and w.o.y) or 0, 40) or d.y or 0
  return { x = x, y = y, z = z, ref = d.wild, stage = d.stage, surface = "water", water = y, pool = w }
end

-- round 2: a WildZones row -> boxes (as + zones) round the room's entry points, its people and the row's own `at` spots;
-- each kept only where the floor is there (floorAt), its height the floor's at its centre
function M.areaZones(S, f, row)
  local out, cs = {}, {}
  local r = row.r or 150
  local function add(x, y, z)
    if type(x) ~= "number" or type(z) ~= "number" then return end
    for _, c in ipairs(cs) do if (c[1] - x) ^ 2 + (c[3] - z) ^ 2 < (r * 0.6) ^ 2 then return end end
    cs[#cs + 1] = { x, y or 0, z }
  end
  local def = S.def or {}
  for _, e in ipairs(def.entries or {}) do add(e[1], e[2], e[3]) end
  for _, n in ipairs(def.npcs or {}) do add(n.x, n.y, n.z) end
  for _, a in ipairs(row.at or {}) do add(a[1], a[3] and a[2] or nil, a[3] or a[2]) end
  for i, c in ipairs(cs) do
    local y = floorY(f, c[1], c[3], c[2], 80)
    if y then
      out[#out + 1] = { id = "wz" .. i, x = c[1], y = y, z = c[3], w = r, d = r, h = row.h or 24, table = row.table, night = row.night,
        stage = row.stage, fieldOnly = true }
    end
  end
  M.stats.areaZones = (M.stats.areaZones or 0) + #out
  return out
end

-- the room's sources (rebuilt on entry and every few seconds): road / zones / pools
function M.sources(S, session, f)
  local pf = session.field
  local set = pf:roomSet(f)
  S.set = set
  S.road = roadState(f)
  S.water = waterList(f)
  S.zones, S.pools = {}, {}
  for _, z in ipairs(set and set.zones or {}) do
    if z.table and pf:cond(z.when, f) and not (S.road and z.id and z.id:find("^stop")) then S.zones[#S.zones + 1] = z end
  end
  for _, w in ipairs(S.water) do
    local d = w.def or {}
    local RSea = package.loaded["src.colosseum.plus.road.RoadSea"]
    local sea = RSea and RSea.isSea and RSea.isSea(w)
    if d.wild and not sea and w.o and w.o.alive ~= false then S.pools[#S.pools + 1] = w end
  end
  -- round 2: a + room with no encounter zone of its own may have FIELD-ONLY areas (wild/WildZones): visible POKeMON only
  S.extra = nil
  if #S.zones == 0 and not S.road then
    local okZ, WZ = pcall(require, "src.colosseum.plus.wild.WildZones")
    local row = okZ and type(WZ) == "table" and WZ[S.name]
    if row and pf:cond(row.when, f) then
      S.extra = row
      if row.table then
        S.areaZones = S.areaZones or M.areaZones(S, f, row)
        for _, z in ipairs(S.areaZones) do S.zones[#S.zones + 1] = z end
      end
    end
  end
  -- round 2: AMBIENT life (never a battle): the open sea's WINGULL, a wild cave's ZUBAT
  S.ambientKind = S.extra and S.extra.ambient or nil
  if not S.ambientKind and S.road and S.road.segDef and S.road.segDef.sea and not S.underwater then S.ambientKind = "sea" end
  if not S.ambientKind and not S.road and #S.zones > 0 and type(S.def) == "table" and type(S.def.ground) == "table" and S.def.ground.kind == "cave" and not S.underwater then S.ambientKind = "cave" end
  S.phase = phaseNow(S.road)
  S.has = S.road ~= nil or #S.zones > 0 or #S.pools > 0
  S.target = 0
  local cap = Rules.cap(phone())
  if S.road then S.target = Rules.ROAD_TARGET end
  S.target = S.target + Rules.zoneTarget(S.zones, cap) + min(2, #S.pools)
  if S.road and S.road.segDef and S.road.segDef.sea then S.target = S.target + 1 end -- the open sea: one more swimmer
  local w = S.def and S.def.wildmon
  if type(w) == "table" and type(w.count) == "number" then S.target = w.count end
  if S.extra and type(S.extra.count) == "number" then S.target = S.extra.count end
  S.target = min(cap, S.target)
  S.cap = cap
  -- the WATER QUOTA: swimmers keep their slots (a sea route's land zones would fill the cap before the sea got one)
  local roadWater = false
  if S.road then
    if S.road.segDef and S.road.segDef.sea then roadWater = 3 end
    for _, w2 in ipairs(S.water) do if w2.def and w2.def.wild and not roadWater then roadWater = 1 end end
  end
  S.waterTarget = min(S.target - 1, (roadWater or 0) + min(2, #S.pools))
  if S.underwater then S.waterTarget = 0 end
end

-- one candidate spot (or nil, why)
local function candidate(S, session, f)
  local p = f.player
  local pick = rnd()
  local nz, np = #S.zones, #S.pools
  if S.road and (pick < 0.75 or nz + np == 0) then
    local a = rnd() * 2 * pi
    local r = Rules.RING[1] + rnd() * (Rules.RING[2] - Rules.RING[1])
    return roadSpot(S, f, p.x + sin(a) * r, p.z + cos(a) * r)
  end
  if nz + np == 0 then return nil, "no source" end
  -- zones by area, pools by count
  local total = 0
  for _, z in ipairs(S.zones) do total = total + z.w * z.d end
  local poolW = total > 0 and total * 0.25 or 1
  total = total + poolW * np
  local r = rnd() * total
  for _, z in ipairs(S.zones) do r = r - z.w * z.d; if r < 0 then return zoneSpot(S, f, z) end end
  if np > 0 then return poolSpot(S, f, S.pools[1 + math.floor(rnd() * np) % np]) end
  return nil, "no pick"
end

-- ---- actors -----------------------------------------------------------------------------------------------------
local function makeActor(f, mdl, x, y, z, facing, sc)
  local A = require("src.colosseum.field.FieldActor")
  local a = A.new(mdl.m, nil, x, y, z, facing)
  local info = mdl.info
  if info and info.idle and mdl.m.anims and info.idle + 1 <= #mdl.m.anims.clips then a.clipIx = info.idle + 1; a.clip = A.clip(mdl.m, a.clipIx) or false end
  a.world = function(self)
    local r = math.rad(self.facing)
    local c, s = cos(r) * sc, sin(r) * sc
    return { c, 0, s, self.x, 0, sc, 0, self.y, -s, 0, c, self.z, 0, 0, 0, 1 }
  end
  a.radius = 0
  a.frame = rnd() * 40
  return a
end
local function modelHeight(mdl)
  if mdl._mh then return mdl._mh end
  local r = mdl.m.rec
  local h = (r and r.bmax and r.bmin) and (r.bmax[2] - r.bmin[2]) or 17
  -- water2: the record's box is the model's rest pose; where that is too low to be true (WAILMER 4 of 20 u: the H_MIN rule blew
  -- it up to a boat) the follower's own measure of the standing model counts (follow/Follow.rigOf)
  pcall(function()
    local A, F = require("src.colosseum.field.FieldActor"), require("src.colosseum.follow.Follow")
    local info = mdl.info
    local clip = info and info.idle and mdl.m.anims and info.idle + 1 <= #mdl.m.anims.clips and A.clip(mdl.m, info.idle + 1) or nil
    local rig = F.rigOf(mdl.m, clip, nil)
    local ph = rig and tonumber(rig.height)
    if ph and ph > h * 1.35 and h < Rules.H_MIN then M.stats.remeasured = (M.stats.remeasured or 0) + 1; h = ph end
  end)
  mdl._mh = h
  return h
end
M.modelHeight = modelHeight
-- water2: a small POKeMON is drawn at least H_MIN tall; a flat, wide one (LOTAD's leaf) got as wide as a boat that way: never wider than W_MAX
local function fieldScale(mdl, sp)
  local sc = Rules.scaleFor(modelHeight(mdl))
  local dh = sp and Rules.DEX_U[sp]; if dh and modelHeight(mdl) * sc < dh then sc = dh / modelHeight(mdl) end -- (the disc's MANECTRIC crouches: 12 u for 1.5 m)
  local w = mdl._mw
  if not w then
    local r = mdl.m.rec
    w = (r and r.bmax and r.bmin) and max(r.bmax[1] - r.bmin[1], r.bmax[3] - r.bmin[3]) or 0
    mdl._mw = w
  end
  if sc > 1 and w * sc > Rules.W_MAX then sc = max(1, Rules.W_MAX / w) end -- (nothing is ever drawn smaller for its width)
  return sc
end
M.fieldScale = fieldScale
-- cphover1: the seat of a field POKeMON (follow/FollowHover: levitate / fly / ground by its idle) -> the world-unit lift
-- over the floor for the model origin (0 when unknown), the seat (nil when unknown)
function M.seatOf(mdl, sp, sc)
  local okH, Hov = pcall(require, "src.colosseum.follow.FollowHover")
  if not (okH and mdl and mdl.m) or Hov.OFF or M.SEAT == false then return 0, nil end
  local A = require("src.colosseum.field.FieldActor")
  local info, clip = mdl.info, nil
  if info and info.idle and mdl.m.anims and info.idle + 1 <= #mdl.m.anims.clips then clip = A.clip(mdl.m, info.idle + 1) end
  local dex = require("src.colosseum.follow.FollowPlans").national(sp)
  local ok, seat = pcall(Hov.ofModel, mdl.m, clip, dex)
  if not (ok and seat) then return 0, nil end
  local _, lift = Hov.capped(seat, sc)
  return lift * (sc or 1), seat
end
-- cphover1: keep the seat on the record (the tick places the body: land / hover at ground + seatU, fly at base + flyU)
function M.applySeat(rec, seat, seatU)
  if not seat then return end
  rec.seat, rec.seatU = seat, seatU
  if rec.plan == "fly" then rec.flyU = seatU end
  M.stats.seated = (M.stats.seated or 0) + 1
end

local function addActor(f, a) f.npcs = f.npcs or {}; f.npcs[#f.npcs + 1] = a end
local function dropActor(f, a)
  if not (f and f.npcs and a) then return end
  for i = #f.npcs, 1, -1 do if f.npcs[i] == a then table.remove(f.npcs, i) end end
end

local walkable -- (defined with the movement below; spawnAt's herds use it)
-- a new field POKeMON at spot s (wild: rolled from s.ref) -> the record or nil, why
function M.spawnAt(S, session, f, s, forced)
  local c = session.field:content()
  local tbl, ref = tableFor(c, s.ref)
  if not tbl then return nil, "no table " .. tostring(s.ref) end
  local B = require("src.colosseum.plus.PlusBattle")
  local mon = forced or B.pick(tbl, rnd)
  if not mon then return nil, "empty table" end
  if not Rules.fits(mon.species, s.surface) then return nil, "does not fit " .. s.surface end
  local steps, lead = repelInfo(session, f)
  if Rules.repelled(steps, mon.level, lead) then M.stats.repelled = M.stats.repelled + 1; return nil, "repel" end
  -- round 3: a species whose model is not loaded is not spawned now - it is queued for the preload (loaded while the
  -- screen is black: the room's fade-in, M.preloadTick) or, failing that, at most one a PLAY_LOAD_S s (logged)
  local cached = haveModel(f, mon.species)
  if not cached then
    M.queueLoad(S, mon.species)
    if M.loader() then return nil, "loading in the background" end -- (spawned once its model is ready)
    if not M.playLoadOk(S) then return nil, "queued for the preload" end
    S.playLoadT = now()
    M.stats.playLoads = (M.stats.playLoads or 0) + 1
  end
  local mdl = modelFor(f, mon.species)
  if not mdl then M.stats.missing = M.stats.missing + 1; return nil, "no model" end
  local plan = Rules.plan(mon.species, s.surface)
  local sc = fieldScale(mdl, mon.species)
  local h = modelHeight(mdl) * sc
  local seatU, seat = M.seatOf(mdl, mon.species, sc) -- cphover1
  if plan == "fly" and seat and seat.cls == "ground" then plan = "walk"; if s.surface == "water" and s.water then plan = "swim" end end -- cphover1: wings folded = it walks on the ground (water2: on water it swims: a PELIPPER walked over the sea)
  local baseY = s.y
  if plan == "swim" then baseY = (s.water or s.y) - h * Rules.sinkOf(mon.species)
  elseif plan == "fly" then baseY = s.y + (seat and (M.FLY_LOW + rnd() * 6) or (M.FLY_H + rnd() * 10)) -- cphover1: low, wings out
  elseif plan == "hover" then baseY = s.y + (s.surface == "water" and 3 or 0) + seatU -- cphover1 (was + 6 / + 3 over the battle height)
  elseif plan == "dive" then baseY = s.y + 6 + rnd() * 14 end -- (the seabed camera looks down steeply: low swimmers stay in its frame)
  local rec = { kind = "wild", sp = mon.species, level = mon.level, ref = ref, tbl = tbl, stage = s.stage, surface = s.surface,
    plan = plan, temper = Rules.temper(mon.species), x = s.x, y = baseY, z = s.z, baseY = baseY, ground = s.y, water = s.water,
    homeX = s.x, homeZ = s.z, zone = s.zone, pool = s.pool, facing = rnd() * 360, t = rnd() * 10, mode = "idle",
    idleT = 0.5 + rnd() * 2, h = h, sc = sc, born = now(), region = s.region }
  rec.diveH = plan == "dive" and (baseY - s.y) or nil
  M.applySeat(rec, seat, seatU) -- cphover1
  rec.actor = makeActor(f, mdl, rec.x, rec.y, rec.z, rec.facing, sc)
  rec.actor.wildMon = rec
  rec.needAttach = true -- (the walk cycle attaches later, one a tick: a rig build is not free on a phone)
  addActor(f, rec.actor)
  S.mons[#S.mons + 1] = rec
  M.stats.spawned = M.stats.spawned + 1
  -- round 3: asleep (a "Z" over it until Wes comes near), or a HERD (1-2 more of its kind follow it about)
  if s.herdOf then
    rec.leader = s.herdOf
    rec.offX, rec.offZ = s.x - s.herdOf.x, s.z - s.herdOf.z
    rec.asleep = s.herdOf.asleep
  elseif Rules.maySleep(rec.temper, plan) and rnd() < Rules.SLEEP_CHANCE then
    rec.asleep = true
    M.stats.asleep = (M.stats.asleep or 0) + 1
  end
  if Rules.HERD[mon.species] and not s.herdOf and (plan == "walk" or plan == "hop") then
    local n = Rules.HERD_SIZE[1] + math.floor(rnd() * (Rules.HERD_SIZE[2] - Rules.HERD_SIZE[1] + 1)) - 1
    for k = 1, n do
      if #S.mons >= (S.target or 0) then break end
      local a = rnd() * 2 * pi
      local x, z = s.x + sin(a) * (14 + rnd() * 10), s.z + cos(a) * (14 + rnd() * 10)
      local gy = walkable(S, f, rec, x, z)
      if gy then
        local s2 = { x = x, y = gy, z = z, ref = s.ref, stage = s.stage, surface = s.surface, zone = s.zone, region = s.region, herdOf = rec }
        local lv = math.max(1, (mon.level or 5) + math.floor(rnd() * 3) - 1)
        if M.spawnAt(S, session, f, s2, { species = mon.species, level = lv }) then M.stats.herd = (M.stats.herd or 0) + 1 end
      end
    end
  end
  if plan == "swim" then M.stats.swims = M.stats.swims + 1 elseif plan == "fly" then M.stats.flies = M.stats.flies + 1 elseif plan == "dive" then M.stats.dives = M.stats.dives + 1 end
  return rec
end

function M.remove(S, f, rec, why)
  dropActor(f, rec.actor)
  for i = #S.mons, 1, -1 do if S.mons[i] == rec then table.remove(S.mons, i) end end
  M.stats.despawned = M.stats.despawned + 1
  rec.gone = why or true
end

-- one spawn attempt (initial = the room's first fill: in view allowed)
-- a candidate on the water only (the water quota): the road's sea / river water, else a pool
local function waterCandidate(S, session, f)
  local p = f.player
  if S.road then
    local a = rnd() * 2 * pi
    local r = Rules.RING[1] + rnd() * (Rules.RING[2] - Rules.RING[1])
    local s, why = roadSpot(S, f, p.x + sin(a) * r, p.z + cos(a) * r)
    if s and s.surface ~= "water" then return nil, "not water" end
    if s or #S.pools == 0 then return s, why end
  end
  if #S.pools > 0 then return poolSpot(S, f, S.pools[1 + math.floor(rnd() * #S.pools) % #S.pools]) end
  return nil, "no water"
end
function M.counts(S)
  local w = 0
  for _, r in ipairs(S.mons) do if r.surface == "water" then w = w + 1 end end
  return w, #S.mons - w
end

function M.trySpawn(S, session, f, initial)
  local p = f.player
  local nW, nL = M.counts(S)
  local wantWater = nW < (S.waterTarget or 0)
  local landFull = nL >= (S.target or 0) - (S.waterTarget or 0)
  if landFull and not wantWater then return nil end
  for _ = 1, M.TRIES do
    local s, why
    if wantWater and (landFull or rnd() < 0.6) then s, why = waterCandidate(S, session, f) else s, why = candidate(S, session, f) end
    if s and landFull and s.surface ~= "water" then s, why = nil, "land full" end
    if s then
      local d2 = (s.x - p.x) ^ 2 + (s.z - p.z) ^ 2
      if d2 < Rules.NEAR_WES ^ 2 then why = "near Wes"
      elseif d2 > (Rules.DESPAWN * 0.8) ^ 2 then why = "far"
      elseif doorsNear(S.set, s.x, s.z) then why = "door"
      elseif s.surface ~= "water" and blocked(f.coll, s.x, s.y, s.z) then why = "wall"
      elseif not initial and Rules.inView(f.viewProj, s.x, s.y + 8, s.z, 0.08) then why = "in view"
      else
        local rec, w2 = M.spawnAt(S, session, f, s)
        if rec then return rec end
        why = w2
      end
    end
    M.stats.rejected = M.stats.rejected + 1
    S.lastReject = why
  end
  return nil
end

-- ---- movement ---------------------------------------------------------------------------------------------------
-- may rec stand at (x, z)? -> ground y or nil
walkable = function(S, f, rec, x, z)
  if doorsNear(S.set, x, z) then return nil end
  if rec.kind == "claimed" then
    local okF, y = pcall(f.coll.floorAt, f.coll, x, z, rec.ground + 5, 10)
    if not okF or not y or abs(y - rec.ground) > 5 or blocked(f.coll, x, y, z) then return nil end
    return y
  end
  if rec.surface == "water" then
    if rec.pool then
      local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
      if not (HS and HS.inShape(rec.pool, x, z)) then return nil end
      return rec.ground
    end
    local st = S.road
    if st and st.seg.waterAt then local ok, cls, L = pcall(st.seg.waterAt, x, z); if ok and cls == "deep" then return rec.ground, L end end
    return nil
  end
  if S.road and not rec.zone then
    local s = roadSpot(S, f, x, z)
    if not s or s.surface == "water" then return nil end
    if abs(s.y - rec.ground) > 6 then return nil end
    return s.y
  end
  if rec.zone then
    local z0 = rec.zone
    if abs(x - z0.x) > z0.w or abs(z - z0.z) > z0.d then return nil end
  end
  local okF, y = pcall(f.coll.floorAt, f.coll, x, z, rec.ground + 5, 10)
  if not okF or not y or abs(y - rec.ground) > 5 then return nil end
  if inWater(S.water, x, z) then return nil end
  return y
end

local function newTarget(rec, r)
  local a = rnd() * 2 * pi
  local d = (0.3 + rnd() * 0.7) * (r or Rules.LEASH)
  rec.tx, rec.tz = rec.homeX + sin(a) * d, rec.homeZ + cos(a) * d
end

-- step one wild / claimed POKeMON (frozen: the field busy)
function M.stepMon(S, session, f, rec, dt, frozen, steps, lead)
  local p = f.player
  rec.t = rec.t + dt
  local a = rec.actor
  local mode, speed = "idle", 0
  if not frozen then
    local dx, dz = p.x - rec.x, p.z - rec.z
    local d = sqrt(dx * dx + dz * dz)
    local react
    if not rec.dexSeen and d < 130 then rec.dexSeen = true; pcall(function() require("src.colosseum.field.Memo2").meet(rec.sp, false) end) end -- dexw1: a POKeMON met up close in the field counts as SEEN in the Strategy Memo
    if rec.kind == "wild" then
      rec.repelled = Rules.repelled(steps, rec.level, lead)
      -- a shy one runs FLEE_MAX s, then rests FLEE_REST s (looking back) before it runs again
      if rec.restT then rec.restT = rec.restT - dt; if rec.restT <= 0 then rec.restT = nil end end
      react = Rules.react(rec.temper, d, rec.repelled, rec.fleeing, rec.restT ~= nil)
      if react == "flee" then
        rec.fleeT = (rec.fleeT or 0) + dt
        if rec.fleeT > Rules.FLEE_MAX then rec.fleeT, rec.restT, react = 0, Rules.FLEE_REST, nil; rec.facing = Rules.bearing(dx, dz) end
      else rec.fleeT = 0 end
      local RP = S.road
      if react == "approach" and RP and RP.mode == "ride" then react = nil end -- (never chase the bike)
    end
    -- round 3: asleep - it does not move or react until Wes comes near (an aggressive one wakes sooner)
    if rec.asleep then
      local wr = Rules.WAKE_R * (rec.temper == "aggro" and 1.4 or 1)
      if d < wr then rec.asleep = false; rec.wokeT = now(); M.stats.woke = (M.stats.woke or 0) + 1
        if rec.leader == nil then for _, o in ipairs(S.mons) do if o.leader == rec then o.asleep = false; o.wokeT = now() end end end
      else react = nil end
    end
    rec.fleeing = react == "flee"
    if rec.asleep then
      -- (still: the idle clip slowly, no step)
      mode, speed = "idle", 0
    elseif rec.plan == "fly" then
      -- circle above home; an aggressive flyer's circle drifts toward Wes
      if react == "approach" then rec.homeX, rec.homeZ = rec.homeX + dx / max(1, d) * 20 * dt, rec.homeZ + dz / max(1, d) * 20 * dt end
      if react == "flee" or react == "keep" then rec.homeX, rec.homeZ = rec.homeX - dx / max(1, d) * 40 * dt, rec.homeZ - dz / max(1, d) * 40 * dt end
      -- round 2: a claimed flyer LANDS by its owner when Wes comes near (A can reach it) and takes off when he leaves
      if rec.kind == "claimed" then
        local dh = sqrt((p.x - rec.homeX) ^ 2 + (p.z - rec.homeZ) ^ 2)
        if dh < Rules.LAND_R then rec.landing = true elseif dh > Rules.LIFT_R then rec.landing = false end
        local R0 = rec.R0 or 30
        local g0 = rec.ground0 or rec.ground
        local top = g0 + M.FLY_H - 6
        if rec.landing then
          rec.circleR = max(0, (rec.circleR or R0) - 30 * dt); rec.baseY = max(g0, rec.baseY - 18 * dt)
        else
          rec.circleR = min(R0, (rec.circleR or R0) + 20 * dt); rec.baseY = min(top, rec.baseY + 14 * dt)
        end
      end
      local R = rec.circleR or (26 + (rec.sp % 5) * 6)
      rec.circleR = R
      if R < 1 then
        -- perched: at its spot, turned to Wes
        rec.x, rec.z = rec.homeX, rec.homeZ
        rec.facing = Rules.turn(rec.facing, Rules.bearing(dx, dz), 180 * dt)
        rec.perched = rec.baseY <= (rec.ground0 or rec.ground) + 0.5
        mode, speed = rec.perched and "idle" or "fly", 0
      else
        rec.perched = false
        rec.ang = (rec.ang or rnd() * 2 * pi) + Rules.SPEED.fly / R * dt
        local nx, nz = rec.homeX + sin(rec.ang) * R, rec.homeZ + cos(rec.ang) * R
        rec.facing = Rules.bearing(nx - rec.x, nz - rec.z)
        rec.x, rec.z = nx, nz
        mode, speed = "fly", Rules.SPEED.fly
      end
    else
      local tx, tz, v
      local L0 = rec.leader
      if L0 and (L0.gone or L0.battling or (rec.stuckN or 0) > 5) then rec.leader, L0 = nil, nil end -- (a wall between: it goes its own way)
      if react == "flee" or react == "keep" then
        tx, tz, v = rec.x - dx / max(1, d) * 40, rec.z - dz / max(1, d) * 40, Rules.SPEED.flee
      elseif react == "approach" then
        tx, tz, v = p.x, p.z, Rules.SPEED.approach
      elseif L0 and ((rec.x - L0.x) ^ 2 + (rec.z - L0.z) ^ 2) > Rules.HERD_GAP ^ 2 then
        -- round 3: a herd follower walks back to its leader's side
        tx, tz, v = L0.x + (rec.offX or 12), L0.z + (rec.offZ or 12), (Rules.SPEED[rec.plan] or Rules.SPEED.walk) * 1.3
        rec.idleT = nil
      else
        if rec.idleT and rec.idleT > 0 then
          rec.idleT = rec.idleT - dt
          if rec.idleT <= 0 then rec.idleT = nil; newTarget(rec, rec.wander) end
        end
        if not rec.idleT and rec.tx then tx, tz, v = rec.tx, rec.tz, Rules.SPEED[rec.plan] or Rules.SPEED.walk end
      end
      if tx then
        local ex, ez = tx - rec.x, tz - rec.z
        local ed = sqrt(ex * ex + ez * ez)
        if ed < 3 and not react then
          rec.tx, rec.tz = nil, nil
          rec.idleT = (rec.temper == "idle" and 6 or 1.5) + rnd() * 4
        elseif ed > 0.01 then
          local stepL = min(ed, v * dt)
          local nx, nz = rec.x + ex / ed * stepL, rec.z + ez / ed * stepL
          local gy, L = walkable(S, f, rec, nx, nz)
          if gy then
            rec.stuckN = 0
            rec.x, rec.z, rec.ground = nx, nz, gy
            if L then rec.water = L end
            rec.facing = Rules.turn(rec.facing, Rules.bearing(ex, ez), 360 * dt)
            mode, speed = (v > 45) and "run" or (rec.plan == "swim" and "swim" or rec.plan == "dive" and "dive" or rec.plan == "hover" and "hover" or "walk"), v
          else
            -- blocked (round 3): steer - the first of 8 directions with walkable ground 10 u away becomes the way on
            rec.tx, rec.tz = nil, nil
            rec.blockedN = (rec.blockedN or 0) + 1
            rec.stuckN = (rec.stuckN or 0) + 1
            local a0 = rnd() * 2 * pi
            for k = 0, 7 do
              local a = a0 + k * pi / 4
              -- (the whole first stretch must be open - a cell 10 u off behind a thin wall is no way on)
              if walkable(S, f, rec, rec.x + sin(a) * 1.5, rec.z + cos(a) * 1.5) and walkable(S, f, rec, rec.x + sin(a) * 5, rec.z + cos(a) * 5)
                and walkable(S, f, rec, rec.x + sin(a) * 10, rec.z + cos(a) * 10) then
                rec.tx, rec.tz = rec.x + sin(a) * 30, rec.z + cos(a) * 30
                M.stats.steered = (M.stats.steered or 0) + 1
                break
              end
            end
            if not rec.tx then rec.idleT = 0.3 + rnd() end
            -- (also one that only jitters at an edge: many blocks within 10 s, a step now and then in between)
            local tn = now()
            if not rec.blkT0 or tn - rec.blkT0 > 10 then rec.blkT0, rec.blkN = tn, 0 end
            rec.blkN = rec.blkN + 1
            local far = ((rec.x - p.x) ^ 2 + (rec.z - p.z) ^ 2) > 150 * 150
            if rec.kind == "wild" and (rec.stuckN >= Rules.STUCK or rec.blkN > 3 * Rules.STUCK) and (far or not Rules.inView(f.viewProj, rec.x, rec.y + 8, rec.z, 0.08)) then
              rec.stuckGone = true -- (nowhere to go: tickInner moves it - gone, a new one appears out of view)
            end
          end
        end
      end
      -- a fish leaps now and then (an arc over the water)
      if rec.plan == "swim" and Rules.LEAP[rec.sp] then
        rec.leapT = (rec.leapT or (5 + rnd() * 8)) - dt
        if rec.leapT <= 0 then rec.leap = 0; rec.leapT = 7 + rnd() * 9 end
      end
    end
    -- touched: the battle (wild, on foot, not under a REPEL, the field free, past the grace / cooldown)
    if rec.kind == "wild" and not rec.repelled and not rec.battling then
      local reach = rec.plan == "fly" and (Rules.TOUCH_R + 4) or Rules.TOUCH_R
      local d2 = (p.x - rec.x) ^ 2 + (p.z - rec.z) ^ 2
      local dy = abs((rec.plan == "fly" and rec.ground or rec.y) - p.y)
      if d2 <= reach * reach and dy < 26 and M.canBattle(S, session, f) and not S.pending then
        M.stats.touched = M.stats.touched + 1
        M.beginBattle(S, session, f, rec, "touch")
      end
    end
  end
  -- the body: base height + the seam's bob (+ a leap)
  local bob = Anim.step(a, rec.handle, rec.plan, mode, speed, rec.t, dt)
  local base = rec.baseY
  if rec.plan == "swim" and rec.water then base = rec.water - rec.h * Rules.sinkOf(rec.sp) end
  if rec.plan == "fly" then base = rec.baseY + (rec.flyU or 0) -- cphover1: (the lowest point a low gap over the flight base)
  elseif rec.plan == "dive" then base = rec.ground + (rec.diveH or 18)
  elseif rec.seatU and not (rec.plan == "swim" and rec.water) then base = rec.ground + rec.seatU + ((rec.plan == "hover" and rec.surface == "water") and 3 or 0) -- cphover1
  elseif rec.plan ~= "swim" then base = rec.ground + (rec.plan == "hover" and (rec.surface == "water" and 6 or 3) or 0) end
  if rec.leap then
    rec.leap = rec.leap + dt
    local k = rec.leap / 1.1
    if k >= 1 then rec.leap = nil else bob = bob + sin(k * pi) * ((rec.h > 16 or Rules.HEAVY[rec.sp]) and rec.h * 0.16 or rec.h * 0.9 + 5) end --[[ ocean1: a WAILMER's leap took it 35 u up, a ball hanging in the sky over the horizon: the big ones breach, half out of the water ]]
  end
  rec.y = base + bob
  a.x, a.y, a.z, a.facing = rec.x, rec.y, rec.z, rec.facing
  rec.mode = mode
end

-- ---- battles / talk ---------------------------------------------------------------------------------------------
function M.canBattle(S, session, f)
  if M.OFF or f.battle or busy(session, f) then return false end
  if now() < (S.graceUntil or 0) or now() < (M.coolUntil or 0) then return false end
  if S.road and S.road.mode == "ride" then return false end -- never on the bike (decision OR2)
  if S.pending then return false end
  if M.sceneActive(f) then return false end
  return true
end

function M.battle(S, session, f, rec, why)
  local pf = session.field
  local c = pf:content()
  local h = pf.hostApiCache or pf:hostApi()
  pf.hostApiCache = h
  local B = require("src.colosseum.plus.PlusBattle")
  local spec = B.wildSpec(rec.ref, rec.tbl, { species = rec.sp, level = rec.level }, h.speciesName(rec.sp))
  if rec.stage then spec.stage = rec.stage end
  if rec.surface == "deep" or S.underwater then spec.stage = Rules.stageFor("deep", spec.stage, true) end -- round 2: the seabed's own stage, not Phenac
  spec.fieldMon = true
  rec.battling = true
  f.autoMove = nil
  local p = f.player
  p.facing = Rules.bearing(rec.x - p.x, rec.z - p.z)
  rec.facing = Rules.bearing(p.x - rec.x, p.z - rec.z)
  local info = { sp = rec.sp, level = rec.level, ref = rec.ref, surface = rec.surface, plan = rec.plan, why = why, room = f.rec and f.rec.name,
    surfing = package.loaded["src.colosseum.plus.hm.HmSurf"] and package.loaded["src.colosseum.plus.hm.HmSurf"].state ~= nil or false }
  local tB = now()
  local ok, err = B.start(f, spec, function(result)
    M.coolUntil = now() + M.COOL
    pf.zoneCool = math.max(pf.zoneCool or 0, B.WILD_COOLDOWN or 3)
    info.result = result
    M.last = info
    M.stats.results[#M.stats.results + 1] = ("%s:%d:%s:%s"):format(tostring(rec.sp), rec.level or 0, rec.surface, tostring(result))
    local cur = M.state
    if cur and cur.f == f then M.remove(cur, f, rec, "battled") else dropActor(f, rec.actor) end
    log("battle over %s Lv%d (%s, %s): %s", tostring(rec.sp), rec.level or 0, rec.surface, why, tostring(result))
  end, { content = c, store = session.store })
  if not ok then
    rec.battling = false
    M.coolUntil = now() + M.COOL
    pcall(function() session:toast("wild battle: " .. tostring(err), 5) end)
    return false
  end
  local msB = (now() - tB) * 1000
  M.stats.battleStartMs = msB
  if msB > (M.stats.battleStartMsMax or 0) then M.stats.battleStartMsMax = msB end
  M.stats.battles = M.stats.battles + 1
  if why == "A" then M.stats.aBattles = M.stats.aBattles + 1 end
  info.started = true
  M.last = info
  log("battle %s Lv%d (%s, %s)", tostring(rec.sp), rec.level or 0, rec.surface, why)
  return true
end

function M.talk(S, session, f, rec)
  local pf = session.field
  local h = pf.hostApiCache or pf:hostApi()
  pf.hostApiCache = h
  local name = h.speciesName(rec.sp)
  local row = rec.row
  local p = f.player
  rec.facing = Rules.bearing(p.x - rec.x, p.z - rec.z)
  p.facing = Rules.bearing(rec.x - p.x, rec.z - p.z)
  pcall(function() require("src.colosseum.field.Evo31").cry(f, rec.sp) end)
  local PS = require("src.colosseum.plus.PlusScript")
  local lines = { row.line or ("It's " .. tostring(row.owner) .. "'s " .. name .. "."),
    ("(It's %s's POKeMON. No battle.)"):format(row.owner or "someone") } -- round 3: short enough for one box line (the long one lost its ")")
  M.stats.talks = M.stats.talks + 1
  M.lastTalk = { id = row.id, sp = rec.sp, owner = row.owner, room = f.rec and f.rec.name }
  rec.talking = true
  h.text(PS.pages(lines, {}), function() rec.talking = false end, { name = name })
  return true
end

-- A pressed (PlusField.pressA, the field idle): the field POKeMON in front of Wes -> true when taken
-- the field POKeMON A would answer now (the exact test pressA uses; plus/ux's prompt reads it through M.interactables)
-- THE PICKER (round 2, for plus/ux's ObjectPrompts.aTarget and anything else that asks "what would A do here?"):
--   M.inFront(st, p) -> rec, d   the field POKeMON A faces now (st = WildField.state, p = Wes; nil = none). The SAME test
--   pressA uses (heights within 30 u, TALK_R + 10 u for flyers, TALK_CONE), the nearest one wins; ambient life never.
--   M.aWouldAct(session, f, rec) -> "talk" | "battle" | nil   whether A on that POKeMON would DO something now (a claimed
--   one always talks; a wild one battles unless REPEL keeps it away or the field / bike / scene / cooldown forbids it).
function M.inFront(st, p)
  if M.OFF or not (st and p) then return nil end
  local best, bd
  for _, list in ipairs({ st.mons or {}, st.claimed or {} }) do
    for _, rec in ipairs(list) do
      if not rec.battling and not rec.gone and abs((rec.plan == "fly" and rec.ground or rec.y or 0) - (p.y or 0)) < 30 then
        local ok, d = Rules.inFront(p.x, p.z, p.facing, rec.x, rec.z, Rules.TALK_R + (rec.plan == "fly" and 10 or 0), Rules.TALK_CONE)
        if ok and (not bd or d < bd) then best, bd = rec, d end
      end
    end
  end
  return best, bd
end

function M.aWouldAct(session, f, rec)
  if not rec then return nil end
  if rec.kind == "claimed" then return "talk" end
  if rec.kind ~= "wild" or rec.repelled then return nil end
  local S = M.state
  if not (S and S.f == f) or not M.canBattle(S, session, f) then return nil end
  return "battle"
end

-- the field POKeMON A would answer now (the room's state, Wes)
function M.facingRec(f)
  local S = M.state
  if M.OFF or not (S and f and S.f == f and f.player) then return nil end
  return (M.inFront(S, f.player))
end

function M.pressA(session)
  local S = M.state
  local pf = session.field
  local f = pf:field()
  if M.OFF or not (S and f and S.f == f and f.player) then return false end
  local best = M.facingRec(f)
  local act = M.aWouldAct(session, f, best)
  if act == "talk" then return M.talk(S, session, f, best) end
  if act == "battle" then return M.beginBattle(S, session, f, best, "A") end
  return false
end

-- ---- claimed POKeMON --------------------------------------------------------------------------------------------
function M.claimedRows(name)
  local ok, rows = pcall(require, "src.colosseum.plus.wild.WildClaimed")
  local out = {}
  for _, r in ipairs(ok and rows or {}) do if r.room == name then out[#out + 1] = r end end
  return out
end

local function claimedBase(S, session, f, row)
  if row.near then
    local a = session.field.npcIndex and session.field.npcIndex[row.near]
    if not a then return nil end
    local o = row.off or { 14, 10 }
    return a.x + o[1], a.y, a.z + o[2]
  end
  if row.at then return row.at[1], row.at[3] and row.at[2] or nil, row.at[3] or row.at[2] end
  return nil
end

function M.claimedTick(S, session, f)
  local pf = session.field
  -- spawn the rows whose owner stands here
  if not S.claimedDone or (now() - (S.claimedT or 0)) > 1.0 then
    S.claimedT = now()
    for _, row in ipairs(S.claimedRows) do
      local have
      for _, r in ipairs(S.claimed) do if r.row == row then have = r end end
      local okC = pf:cond(row.when, f)
      local bx, by, bz = claimedBase(S, session, f, row)
      if have and (not okC or not bx) then
        dropActor(f, have.actor)
        for i = #S.claimed, 1, -1 do if S.claimed[i] == have then table.remove(S.claimed, i) end end
      elseif not have and okC and bx and #S.claimed < Rules.CLAIMED_CAP then
        local cachedC = haveModel(f, row.sp)
        if not cachedC and M.loader() then M.queueLoad(S, row.sp); S.claimedT = 0; break end
        if not cachedC then -- round 3: the preload loads it under the black fade-in; in play at most one a PLAY_LOAD_S s
          M.queueLoad(S, row.sp)
          if (S.loadsThisTick or 0) >= M.LOADS_PER_TICK or not M.playLoadOk(S) then S.claimedT = 0; break end
          S.playLoadT = now(); M.stats.playLoads = (M.stats.playLoads or 0) + 1
          S.loadsThisTick = (S.loadsThisTick or 0) + 1
        end
        local mdl = modelFor(f, row.sp)
        local gy = floorY(f, bx, bz, by or f.player.y, 80)
        if mdl and gy then
          local plan = row.plan or Rules.plan(row.sp, "land")
          local sc = fieldScale(mdl, row.sp)
          local seatUc, seatC = M.seatOf(mdl, row.sp, sc) -- cphover1
          if plan == "fly" and seatC and seatC.cls == "ground" then plan = "walk" end -- cphover1: a perched bird stays on the ground
          local rec = { kind = "claimed", row = row, sp = row.sp, plan = plan, temper = "calm", x = bx, y = gy, z = bz, ground = gy,
            baseY = plan == "fly" and gy + M.FLY_H - 6 or gy, homeX = bx, homeZ = bz, wander = row.wander or 24, facing = rnd() * 360,
            t = rnd() * 10, idleT = 1 + rnd() * 2, h = modelHeight(mdl) * sc, sc = sc, surface = "land" }
          rec.ground0 = gy
          M.applySeat(rec, seatC, seatUc) -- cphover1
          rec.actor = makeActor(f, mdl, bx, gy, bz, rec.facing, sc)
          rec.actor.wildMon = rec
          rec.needAttach = true
          rec.R0 = 26 + (row.sp % 5) * 6
          -- the OBJECT HINT (plus/ux reads actor.hint / M.interactables): talk, its own height
          local hint = {}
          for k, v in pairs(Rules.CLAIMED_HINT) do hint[k] = v end
          hint.y = rec.h + 6
          rec.actor.hint, rec.actor.uxHint, rec.actor.hintId, rec.hint = hint, hint, "wild:" .. row.id, hint -- (uxHint: PLUSUX r2's field name)
          addActor(f, rec.actor)
          S.claimed[#S.claimed + 1] = rec
          M.stats.claimed = M.stats.claimed + 1
        elseif not mdl then M.stats.missing = M.stats.missing + 1 end
      elseif have and bx and have.row.near then
        have.homeX, have.homeZ = bx, bz -- (the owner may walk: the leash follows)
      end
    end
    S.claimedDone = true
  end
end

-- ---- round 2: ambient life ---------------------------------------------------------------------------------------
function M.ambientTick(S, session, f)
  S.ambient = S.ambient or {}
  local cfg = Rules.AMBIENT[S.ambientKind]
  if not cfg then return end
  local p = f.player
  for i = #S.ambient, 1, -1 do
    local r = S.ambient[i]
    if ((r.x - p.x) ^ 2 + (r.z - p.z) ^ 2) > Rules.DESPAWN ^ 2 then dropActor(f, r.actor); table.remove(S.ambient, i); r.gone = true end
  end
  S.ambT = (S.ambT or 0) - 1 / 60
  local want = min(Rules.AMBIENT_CAP, #cfg.species)
  if #S.ambient >= want or S.ambT > 0 then return end
  S.ambT = 1.0
  local sp = cfg.species[#S.ambient + 1]
  local cached = haveModel(f, sp)
  if not cached and M.loader() then M.queueLoad(S, sp); S.ambWhy = "loading in the background"; return end
  if not cached then
    M.queueLoad(S, sp)
    if (S.loadsThisTick or 0) >= M.LOADS_PER_TICK or not M.playLoadOk(S) then S.ambWhy = "queued for the preload"; return end
    S.playLoadT = now(); M.stats.playLoads = (M.stats.playLoads or 0) + 1
    S.loadsThisTick = (S.loadsThisTick or 0) + 1
  end
  local x, z, gy
  for _ = 1, 4 do -- (a few tries a second: from an island most of the ring is land)
    local a = rnd() * 2 * pi
    local rr = cfg.ring[1] + rnd() * (cfg.ring[2] - cfg.ring[1])
    x, z = p.x + sin(a) * rr, p.z + cos(a) * rr
    if S.ambientKind == "sea" then
      local st = S.road
      if st and st.seg and st.seg.waterAt then local ok, cls, L = pcall(st.seg.waterAt, x, z); if ok and cls == "deep" and L then gy = L end end
    else
      gy = floorY(f, x, z, p.y, 40)
      if gy and blocked(f.coll, x, gy, z) then gy = nil end
    end
    if gy then break end
  end
  if not gy then S.ambWhy = "no spot"; return end
  if #S.ambient > 0 and Rules.inView(f.viewProj, x, gy + cfg.h, z, 0.08) then S.ambWhy = "in view"; return end
  local mdl = modelFor(f, sp)
  if not mdl then S.ambWhy = "no model"; return end
  local sc = fieldScale(mdl, sp)
  local rec = { kind = "ambient", sp = sp, plan = "fly", temper = "calm", x = x, z = z, ground = gy, ground0 = gy, baseY = gy + cfg.h + rnd() * 8,
    homeX = x, homeZ = z, circleR = cfg.r[1] + rnd() * (cfg.r[2] - cfg.r[1]), facing = rnd() * 360, t = rnd() * 10, h = modelHeight(mdl) * sc, sc = sc,
    surface = "air" }
  rec.y = rec.baseY
  rec.actor = makeActor(f, mdl, x, rec.y, z, rec.facing, sc)
  rec.actor.wildMon = rec
  rec.needAttach = true
  addActor(f, rec.actor)
  S.ambient[#S.ambient + 1] = rec
  M.stats.ambient = (M.stats.ambient or 0) + 1
end

-- ---- round 2: for plus/ux (the "!" / A prompt over Wes and the distance icons) ---------------------------------
-- the claimed POKeMON of the room as interactables: { id, kind = "claimed", x, y, z, hint, species, owner, actor,
-- canA = function() -> true when A would talk to it now (M.facingRec: the same test pressA uses) }.
-- Wild POKeMON (a battle, not an object) and ambient life are never listed.
function M.interactables(f)
  local S = M.state
  local out = {}
  if M.OFF or not (S and f and S.f == f) or M.sceneActive(f) then return out end
  local face = M.facingRec(f)
  for _, r in ipairs(S.claimed or {}) do
    if not r.gone then
      out[#out + 1] = { id = "wild:" .. r.row.id, kind = "claimed", x = r.x, y = (r.plan == "fly" and not r.perched) and r.y or r.ground, z = r.z,
        hint = r.hint or Rules.CLAIMED_HINT, species = r.sp, owner = r.row.owner, actor = r.actor, canA = function() return M.facingRec(f) == r end,
        facing = face == r }
    end
  end
  return out
end

-- ---- round 3: the PRELOAD ------------------------------------------------------------------------------------------
M.PRELOAD = true
M.PLAY_LOAD_S = 2.0   -- (a species missed by the preload: at most one load this often in play, logged as playLoads)
function M.queueLoad(S, sp)
  S.preload = S.preload or {}
  S.queued = S.queued or {}
  if S.queued[sp] then return end
  S.queued[sp] = true
  S.preload[#S.preload + 1] = sp
end
function M.playLoadOk(S)
  if not M.PRELOAD then return true end
  -- a room entered with no fade at all (a direct room load: CONTINUE behind the front end, a dev warp) has nothing to hide
  -- the loads behind: one a tick, as round 2 did (counted as noFadeLoads)
  if not S.sawFade and (now() - (S.enterT or 0)) > 0.5 then M.stats.noFadeLoads = (M.stats.noFadeLoads or 0) + 1; return true end
  return (now() - (S.playLoadT or 0)) >= M.PLAY_LOAD_S and (now() - (S.holdT0 or S.enterT or 0)) > Rules.PRELOAD_MAX + 1
end
-- every species this room can show: claimed rows, its zones' / pools' / road biomes' / regions' / sea tables (day + night), ambient
function M.preloadList(S, session, f)
  local c = session.field:content()
  local out, seen = {}, {}
  local function sp(n) if type(n) == "number" and not seen[n] then seen[n] = true; out[#out + 1] = n end end
  local function ref(r) if type(r) ~= "string" then return end local t = tableFor(c, r); for _, m in ipairs(t and t.mons or {}) do sp(m.species) end end
  for _, r in ipairs(S.claimedRows or {}) do sp(r.sp) end
  local phase = S.phase
  for _, z in ipairs(S.zones or {}) do if phase == "night" and z.night then ref(z.night); ref(z.table) else ref(z.table); ref(z.night) end end
  for _, w in ipairs(S.pools or {}) do ref(w.def and w.def.wild) end
  -- a road segment's tables straight from the room's own record (its road state is ready only after its staged enter -
  -- by then the fade-in is over; the record is there from the first frame)
  local st = S.road
  local sd0 = (st and st.segDef) or (type(S.def) == "table" and type(S.def.segment) == "table" and S.def.segment) or nil
  if sd0 then
    local sd = sd0
    if sd.sea then ref(sd.sea.wild) end
    for _, b in pairs(sd.biomes or {}) do if type(b) == "table" then ref(phase == "night" and b.night or b.table); ref(b.table); ref(b.night) end end
    for _, rg in pairs(sd.regions or (type(sd.seabed) == "table" and sd.seabed.regions) or (st and st.seg and st.seg.regions) or {}) do
      if type(rg) == "table" then for _, b in pairs(rg.biomes or {}) do if type(b) == "table" then ref(b.table); ref(b.night) end end end
    end
  end
  if S.ambientKind and Rules.AMBIENT[S.ambientKind] then for _, n in ipairs(Rules.AMBIENT[S.ambientKind].species) do sp(n) end end
  while #out > Rules.PRELOAD_CAP do table.remove(out) end
  return out
end
-- per tick: while the room's fade-in can be held black (the first PRELOAD_MAX s), load the queue PRELOAD_FRAME_MS a frame
function M.preloadTick(S, session, f)
  if not M.PRELOAD then return end
  -- (re)built when the room's sources change: a road segment's state is ready only after its staged enter
  local key = tostring(S.road ~= nil) .. ":" .. #(S.zones or {}) .. ":" .. #(S.pools or {}) .. ":" .. tostring(S.ambientKind)
  if (S.srcDone or #(S.claimedRows or {}) > 0 or (type(S.def) == "table" and S.def.segment)) and S.preloadKey ~= key then
    S.preloadKey = key
    S.preloadBuilt = true
    for _, n in ipairs(M.preloadList(S, session, f)) do M.queueLoad(S, n) end
    S.preloadN = #(S.preload or {})
  end
  local ev = f.events
  if ev and ev.phase and (now() - (S.enterT or 0)) < 0.5 then S.sawFade = true end
  local q = S.preload
  if not (q and #q > 0) then if S.holding then S.holding = false end return end
  -- the window runs from the first frame there is something to load (a road's own staged enter may take seconds first)
  S.holdT0 = S.holdT0 or now()
  local within = (now() - S.holdT0) < Rules.PRELOAD_MAX
  if not (ev and within and (ev.phase == "in" or ev.phase == "out" or S.holding)) then
    if S.holding then S.holding = false end
    if M.loader() then for i = #q, 1, -1 do if haveModel(f, q[i]) then table.remove(q, i) end end end -- (in play: background only)
    return
  end
  -- hold the screen black (as the road's staged enter does) and load
  if ev.phase ~= "out" then ev.phase = "in"; ev.fade = 1; S.holding = true end
  local Load = M.loader()
  if Load then
    -- (FOLLOW's background loader: every queued species requested, the black held until they are all ready)
    for i = #q, 1, -1 do if haveModel(f, q[i]) then table.remove(q, i); M.stats.preloaded = (M.stats.preloaded or 0) + 1 end end
    pcall(Load.tick, f) -- (one more step a frame while the screen is black; FOLLOW's own tick does one too)
    M.stats.preloadHeldMs = (now() - S.holdT0) * 1000
    if #q == 0 then S.holding = false; M.stats.preloadDone = (M.stats.preloadDone or 0) + 1 end
    return
  end
  local t0 = now()
  while #q > 0 and (now() - t0) * 1000 < Rules.PRELOAD_FRAME_MS do
    local n = table.remove(q, 1)
    if not (f._wildModels and f._wildModels[n] ~= nil) then modelFor(f, n); M.stats.preloaded = (M.stats.preloaded or 0) + 1 end
  end
  M.stats.preloadHeldMs = (now() - S.holdT0) * 1000
  if #q == 0 then S.holding = false; M.stats.preloadDone = (M.stats.preloadDone or 0) + 1 end
end

-- ---- round 3: the battle under a flash ---------------------------------------------------------------------------------
M.flash = 0
function M.beginBattle(S, session, f, rec, why)
  if S.pending or rec.battling then return false end
  rec.battling = true
  S.pending = { rec = rec, why = why, t = 0 }
  S.pendLock = { 0, 0, 0, false }
  f.autoMove = S.pendLock -- (Wes stands still under the flash)
  local p = f.player
  p.facing = Rules.bearing(rec.x - p.x, rec.z - p.z)
  rec.facing = Rules.bearing(p.x - rec.x, p.z - rec.z)
  return true
end
function M.pendingTick(S, session, f, dt)
  local P = S.pending
  if not P then return end -- (the flash falls in M.draw: during a battle this tick may not run)
  P.t = P.t + dt
  if not P.started then
    M.flash = min(1, P.t / Rules.FLASH_IN)
    if M.flash >= 1 then
      P.started = true
      if f.autoMove == S.pendLock then f.autoMove = nil end
      P.rec.battling = false
      local ok = M.battle(S, session, f, P.rec, P.why) -- (the battle's load: at full white)
      if not ok then P.rec.battling = false end
      S.pending = nil
    end
  end
end
-- over the field (PlusBoot.draw): the flash, the sleepers' "Z"
function M.draw()
  local g = love and love.graphics
  if not g then return end
  local S = M.state
  if (M.flash or 0) > 0 and not (S and S.pending) then
    local dt = (love.timer and love.timer.getDelta and love.timer.getDelta()) or (1 / 60)
    M.flash = max(0, M.flash - min(0.05, dt) / Rules.FLASH_OUT)
  end
  if (M.flash or 0) > 0 then
    local w, h = g.getDimensions()
    g.setColor(1, 1, 1, M.flash); g.rectangle("fill", 0, 0, w, h); g.setColor(1, 1, 1, 1)
  end
  if not S or M.OFF then return end
  local f = S.f
  if not f or f.battle or not f.viewProj or M.sceneActive(f) or (f.events and (f.events.phase or f.events.box or f.events.choiceBox)) then return end
  local okL, L = pcall(f.layout, f)
  local view = okL and L and L.view
  if not view then return end
  local t = now()
  local font = g.getFont()
  for _, r in ipairs(S.mons) do
    if r.asleep or (r.wokeT and t - r.wokeT < 1.0) then
      local vp = f.viewProj
      local x, y, z = r.x, r.y + (r.h or 12) + 4, r.z
      local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
      local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
      local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
      if cw > 0.01 and math.abs(cx / cw) < 1.05 and math.abs(cy / cw) < 1.05 then
        local sx = view.x + (cx / cw * 0.5 + 0.5) * view.w
        local sy = view.y + (0.5 - cy / cw * 0.5) * view.h
        local u = (L.u or 1)
        if r.asleep then
          for k = 0, 2 do
            local ph = (t * 0.6 + k / 3) % 1
            local sc = (1.5 + k * 0.45) * u
            local zx, zy = sx + (6 + k * 9 + ph * 10) * u, sy - (ph * 30 + k * 8) * u
            g.setColor(0.05, 0.08, 0.2, 0.7 * (1 - ph)); g.print("Z", zx + 1.5 * u, zy + 1.5 * u, 0, sc, sc)
            g.setColor(1, 1, 1, 0.95 * (1 - ph)); g.print("Z", zx, zy, 0, sc, sc)
          end
        else
          g.setColor(0.2, 0.1, 0, 0.8); g.print("!", sx - 3 * u + 2, sy - 30 * u + 2, 0, 2.6 * u, 2.6 * u)
          g.setColor(1, 0.85, 0.2, 1); g.print("!", sx - 3 * u, sy - 30 * u, 0, 2.6 * u, 2.6 * u)
        end
      end
    end
  end
  g.setColor(1, 1, 1, 1)
end

-- ---- per frame --------------------------------------------------------------------------------------------------
function M.enter(session, f)
  local pf = session.field
  local name = f.rec and f.rec.name
  local def = f.rec and f.rec.plusRoom or (pf:content().overlays or {})[name]
  local S = { f = f, rec = f.rec, name = name, def = def, mons = {}, claimed = {}, t = 0, spawnT = 0, srcT = 0,
    graceUntil = now() + M.GRACE, initial = true, enterT = now() }
  S.underwater = type(def) == "table" and def.underwater == true or false
  S.wild = Rules.wildArea(name, def)
  S.claimedRows = M.claimedRows(name)
  S.town = Rules.TOWNS[name]
  M.state = S
  M.stats.rooms = (M.stats.rooms or 0) + 1
  return S
end

function M.clear(S, f)
  for _, r in ipairs(S.mons) do dropActor(f or S.f, r.actor) end
  for _, r in ipairs(S.claimed) do dropActor(f or S.f, r.actor) end
  for _, r in ipairs(S.ambient or {}) do dropActor(f or S.f, r.actor) end
  S.mons, S.claimed, S.ambient = {}, {}, {}
  S.claimedDone = false
end

-- the actors still in the field's list (a room rebuild / PlusField re-inject may make a new list)
local function keepListed(S, f)
  if f.npcs == S.npcsRef then return end
  local have = {}
  for _, a in ipairs(f.npcs or {}) do have[a] = true end
  for _, list in ipairs({ S.mons, S.claimed, S.ambient or {} }) do for _, r in ipairs(list) do if not have[r.actor] then addActor(f, r.actor) end end end
  S.npcsRef = f.npcs
end

function M.tick(session, f, dt)
  local t0 = now()
  M.tickInner(session, f, dt)
  -- the cost (ms per tick, a running mean; the harness / the phone budget read it)
  local ms = (now() - t0) * 1000
  M.stats.ticks = (M.stats.ticks or 0) + 1
  M.stats.ms = (M.stats.ms or 0) * 0.98 + ms * 0.02
  if ms > (M.stats.msMax or 0) then M.stats.msMax = ms end
end

function M.tickInner(session, f, dt)
  dt = dt or 1 / 60
  if M.OFF or not (session and f and f.player and f.rec) then return end
  M.install()
  local S = M.state
  if S and (S.f ~= f or S.rec ~= f.rec) then
    if S.f == f then M.clear(S, f) end
    S = nil
    M.state = nil
  end
  if S and S.f == f and S.modelsOf and S.modelsOf ~= f.models then M.clear(S, f); S = nil; M.state = nil end -- follow3: the same room loaded again (its meshes released): the old walkers go, new ones spawn
  if not S then S = M.enter(session, f) end
  S.modelsOf = S.modelsOf or f.models -- follow3
  if not S.wild and #S.claimedRows == 0 then return end
  -- a scene camera / a locked cutscene: nobody in the shot (they come back after; wild ones respawn out of view)
  if M.sceneActive(f) then
    if #S.mons > 0 or #S.claimed > 0 or #(S.ambient or {}) > 0 then M.clear(S, f); M.stats.sceneHidden = M.stats.sceneHidden + 1 end
    S.hiddenScene = true
    return
  end
  if S.hiddenScene then S.hiddenScene = false; S.graceUntil = now() + M.GRACE end
  keepListed(S, f)
  S.t = S.t + dt
  S.loadsThisTick = 0
  -- sources every 3 s (a quest flag / the clock may change a zone or a table)
  S.srcT = S.srcT - dt
  if S.wild and S.srcT <= 0 then
    local t1 = now()
    pcall(M.sources, S, session, f); S.srcT = S.has and 3 or 0.5; S.srcDone = true
    local ms = (now() - t1) * 1000
    if ms > (M.stats.srcMsMax or 0) then M.stats.srcMsMax = ms end
  end
  pcall(M.preloadTick, S, session, f)
  pcall(M.pendingTick, S, session, f, dt)
  local frozen = busy(session, f)
  local steps, lead = repelInfo(session, f)
  -- despawn far ones
  local p = f.player
  for i = #S.mons, 1, -1 do
    local r = S.mons[i]
    if not r.battling and ((r.x - p.x) ^ 2 + (r.z - p.z) ^ 2) > Rules.DESPAWN ^ 2 then M.remove(S, f, r, "far")
    elseif r.stuckGone and not r.battling then M.remove(S, f, r, "stuck"); M.stats.stuckMoved = (M.stats.stuckMoved or 0) + 1 end
  end
  -- spawn
  if S.wild and S.has and not frozen then
    S.spawnT = S.spawnT - dt
    if S.initial then
      -- the first fill (in view allowed) over a few ticks: one new model load a tick
      for _ = 1, S.target * 3 do if #S.mons >= S.target then break end; M.trySpawn(S, session, f, true) end
      S.fillTicks = (S.fillTicks or 0) + 1
      if #S.mons >= S.target or S.fillTicks >= 12 then S.initial = false end
    elseif S.spawnT <= 0 then
      S.spawnT = M.SPAWN_EVERY
      -- the water quota: a room full of land POKeMON gives its farthest land one up (out of view) for a swimmer
      local nW = M.counts(S)
      if #S.mons >= S.target and nW < (S.waterTarget or 0) then
        local far, fd
        for _, r in ipairs(S.mons) do
          if r.surface ~= "water" and not r.battling and not Rules.inView(f.viewProj, r.x, r.y + 8, r.z, 0.08) then
            local d = (r.x - p.x) ^ 2 + (r.z - p.z) ^ 2
            if not fd or d > fd then far, fd = r, d end
          end
        end
        if far then M.remove(S, f, far, "quota") end
      end
      if #S.mons < S.target then pcall(M.trySpawn, S, session, f, false) end
    end
  end
  if #S.claimedRows > 0 then pcall(M.claimedTick, S, session, f) end
  if S.wild and S.ambientKind and not frozen then pcall(M.ambientTick, S, session, f) end
  local attachLeft = M.ATTACH_PER_TICK
  for _, list in ipairs({ S.mons, S.claimed, S.ambient or {} }) do
    for i = #list, 1, -1 do
      local r = list[i]
      if r and r.needAttach and attachLeft > 0 then
        attachLeft = attachLeft - 1
        r.needAttach = nil
        local ta = now()
        r.handle = Anim.attach(r.actor, r.sp, r.plan, ta)
        local ms = (now() - ta) * 1000
        if ms > (M.stats.attachMsMax or 0) then M.stats.attachMsMax = ms; M.stats.attachMaxSp = r.sp end
        if ms > 200 then log("slow walk-cycle attach: species %s %.0f ms", tostring(r.sp), ms) end
      end
      if r and not r.gone then
        local ok, e = pcall(M.stepMon, S, session, f, r, dt, frozen or r.battling or r.talking, steps, lead)
        if not ok then M.lastError = tostring(e) end
      end
    end
  end
end

-- ---- the wraps (once) -------------------------------------------------------------------------------------------
function M.install()
  if M._installed then return true end
  local ok, PF = pcall(require, "src.colosseum.plus.PlusField")
  if not ok or type(PF) ~= "table" then return false end
  M._installed = true
  -- A: the field POKeMON in front of Wes first (a battle / a claimed one's line)
  local oA = PF.pressA
  PF.pressA = function(self, ...)
    local f = self:field()
    if f and self:idle(f) then
      local okP, took = pcall(M.pressA, self.s)
      if okP and took then return true end
      if not okP then M.lastError = tostring(took) end
    end
    return oA(self, ...)
  end
  -- random encounters beside visible spawns: kept at WildRules.RANDOM (fishing untouched)
  local oW = PF.startWild
  PF.startWild = function(self, ref, zoneId, stage)
    local S = M.state
    local f = self:field()
    if not M.OFF and S and f and S.f == f and S.wild and S.has then
      local kind = Rules.startKind(zoneId, S.underwater)
      local keep = Rules.randomKeep(kind, S.def)
      if keep < 1 and rnd() >= keep then
        M.stats.randomSkipped = M.stats.randomSkipped + 1
        self.zoneCool = math.max(self.zoneCool or 0, 1)
        return false
      end
      M.stats.randomKept = M.stats.randomKept + 1
    end
    -- round 2: a random battle on the seabed / under water takes the underwater stage too
    if not M.OFF and S and f and S.f == f and S.underwater then stage = Rules.stageFor("deep", stage, true); M.stats.uwStage = (M.stats.uwStage or 0) + 1 end
    return oW(self, ref, zoneId, stage)
  end
  return true
end

-- a line for logs / the harness
function M.dump()
  local S = M.state
  local t = {}
  for _, r in ipairs(S and S.mons or {}) do t[#t + 1] = ("%d:L%d:%s:%s@%.0f,%.0f,%.0f%s"):format(r.sp, r.level or 0, r.plan, r.mode or "?", r.x, r.y, r.z, (r.blockedN or 0) > 0 and ("!b" .. r.blockedN) or "") end
  local c = {}
  for _, r in ipairs(S and S.claimed or {}) do c[#c + 1] = ("%s:%d@%.0f,%.0f,%.0f"):format(r.row.id, r.sp, r.x, r.y, r.z) end
  local am = {}
  for _, r in ipairs(S and S.ambient or {}) do am[#am + 1] = ("%d@%.0f,%.0f,%.0f"):format(r.sp, r.x, r.y, r.z) end
  return ("room %s wild %s has %s target %s | mons [%s] | claimed [%s] | ambient %s [%s] | reject %s"):format(tostring(S and S.name), tostring(S and S.wild),
    tostring(S and S.has), tostring(S and S.target), table.concat(t, " "), table.concat(c, " "), tostring(S and S.ambientKind), table.concat(am, " ") .. (S and S.ambWhy and (" why " .. S.ambWhy) or ""), tostring(S and S.lastReject))
end

return M
