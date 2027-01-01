-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 7: FIELD OBSTACLES and FIELD MOVES (COLOSSEUM_PLUS.md 16.3-16.5).
--
-- A room's (or overlay's) `obstacles` list and its room-wide `dark` key come
-- alive here while the room is on screen:
--   crack    ROCK SMASH breaks it (chips, dust); it may give an item or start
--            a wild battle; it is back on the next room load
--   boulder  STRENGTH: once in use, A (or walking into it 0.35 s) pushes it one
--            24 u cell the way Wes faces, if the cell is clear
--   switch   pressed while a boulder rests on it: opens its `opens` gate (for
--            good with `flag`); the ring lights up
--   gate     a slab across a gap; open while its `when` holds or its switch is
--            pressed (sinks into the floor)
--   climb    a stepped rock face (ROCK CLIMB, G-R3): described for now
--   dark     the room is black but for a small circle around Wes; FLASH opens
--            it to the whole room until he leaves
-- A on an obstacle in front of Wes (the talk press: keyboard / pad / touch,
-- taken before + NPC talk) runs a small + script: the obstacle's line, and,
-- with the badge AND a party POKeMON that knows the move, the game's YES / NO
-- ("This rock looks breakable. Use ROCK SMASH?") and the field-move
-- animation (hm/HmAnim). Obstacle state is the room's: a room load resets it
-- (16.7); only a switch with `flag` writes the + state.

local Core = require("src.colosseum.plus.hm.HmCore")
local Models = require("src.colosseum.plus.hm.HmModels")
local Anim = require("src.colosseum.plus.hm.HmAnim")

local M = {}
M.CELL = 24          -- a STRENGTH push (u)
M.PUSH_S = 0.35      -- s a push takes / s of walking into a boulder before it moves
M.REACH = 15         -- u beyond an obstacle's radius that A reaches
M.FACE_DEG = 55      -- the cone in front of Wes
M.NPC_FIRST_H2 = true -- pt_h2: a faced person nearer than the obstacle takes A first (false = obstacles always first)
M.R = { crack = 10, boulder = 10.5, climb = 8, switch = 0, gate = 0, sign = 5, water = 0, deep = 0, shaft = 0, lever = 5, turn = 0, lantern = 3, lift = 0 }
M.R.ice, M.R.fan, M.R.vent = -1, 7, -1 -- round 11: gyms 5-8 (hm/HmGym11): ice sheets and vents never block by this table, a fan housing does
M.TURN_S = 0.9       -- s a turntable takes for its quarter turn (round 9)
M.CLIMB_S = 3.4      -- s a ROCK CLIMB up or down a face takes (round 9; league4: 1.6 -> 3.4, a real climb up the face)
M.CLIMB_LEGS = { 0.18, 0.84 } -- league4: the share of the climb at which Wes reaches the face / tops it
M.DARK_R, M.FLASH_R = 22, 280
M.FOG_R = 30         -- u of sight in a fog room (16.4)
M.state = nil
M.stats = { builds = 0, smashed = 0, pushes = 0, switches = 0, gatesOpened = 0, flashes = 0, prompts = 0, refused = 0 }

local sin, cos, rad, deg, sqrt = math.sin, math.cos, math.rad, math.deg, math.sqrt

local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ hm: %s", s) end) end

-- the obstacle list of the room on screen (+ room or overlay)
local function roomDefs(session, f)
  local set = session.field:roomSet(f)
  return set and set.obstacles or {}, set
end

local function hmGround(f)
  local G = package.loaded["src.colosseum.plus.hm.HmGround"]
  local st = G and G.state
  return st and st.f == f and st.coll or nil
end

-- ---- building --------------------------------------------------------------------------------
-- round 9: an axis box of half extents (hw, hd) turned by deg (snapped to quarter turns)
local function quarterBox(x, z, hw, hd, deg)
  local q = math.floor(((deg or 0) % 360 + 45) / 90) % 2
  if q == 1 then hw, hd = hd, hw end
  return { x - hw, z - hd, x + hw, z + hd }
end
M.quarterBox = quarterBox

local function shapeOf(o)
  -- round 9: a turntable's rail section (turned by its lever) and a ROCK CLIMB face, both by their facing
  if o.kind == "turn" then return quarterBox(o.x, o.z, (o.def.w or 40) / 2, 4.5, (o.def.f or 0) + (o.rot or 0)) end
  if o.kind == "climb" then
    local w = (o.def.w or 48) / 2
    local r = rad(o.def.f or 0)
    -- the face's footprint: its width across, 12 u deep behind the face line (toward -facing)
    local cx, cz = o.x - sin(r) * 6, o.z - cos(r) * 6
    return quarterBox(cx, cz, w, 6, o.def.f or 0)
  end
  if o.kind == "gate" then
    local w, d = (o.def.w or 40) / 2, (o.def.d or 8) / 2
    local yaw = rad(o.def.f or 0)
    if math.abs(sin(yaw)) > 0.7 then w, d = d, w end
    return { o.x - w, o.z - d, o.x + w, o.z + d }
  end
  local r = M.R[o.kind]
  -- a boulder blocks as a square (cell-sized): walking into a flat face pushes it, a circle would slide Wes around it
  if o.kind == "boulder" then local h = M.R.boulder; return { o.x - h, o.z - h, o.x + h, o.z + h } end
  if r and r > 0 then return { x = o.x, z = o.z, r = r } end
  return nil
end

local function setCollider(st, o)
  if not st.coll then return end
  local blocking = o.alive and not (o.kind == "gate" and o.open) and (M.R[o.kind] or 0) >= 0
  if o.fixed or o.sunk then blocking = false end -- strength34: a wedged step / a boulder in a crevice is floor (hm/Strength34)
  if o.kind == "switch" then blocking = false end
  st.coll:setDyn("hm_" .. o.id, blocking and shapeOf(o) or nil)
end

local function modelKind(o)
  do local k11 = require("src.colosseum.plus.hm.HmGym11").modelKind(o); if k11 then return k11 end end -- round 11
  do local k14 = require("src.colosseum.plus.puzzle.Puzzle14").modelKind(o); if k14 then return k14 end end -- plus14: type puzzles / gym mechanics
  if o.kind == "switch" then return o.pressed and "switch_on" or "switch" end
  if o.kind == "lever" then return o.thrown and "lever_on" or "lever" end
  if o.kind == "lantern" then return o.lit and "lantern_on" or "lantern" end
  return o.kind
end

local function makeActor(st, o)
  local f = st.f
  if require("src.colosseum.plus.road.RoadMore1").makeActor(st, o) then return end -- roadkit1: woodbar; a climb up the land's own cliff is measured first
  if require("src.colosseum.plus.ranger.RangerObstacles").makeActor(st, o) then return end -- ranger3: relay / jet (plus/ranger/RangerObstacles)
  local arg = (o.kind == "lift" and { o.def.w or 30, o.def.d or 30 }) or (o.kind == "gate" or o.kind == "turn") and (o.def.w or nil) or (o.kind == "climb" and (o.def.h and { o.def.w or 48, o.def.h } or o.def.w)) or ((o.kind == "deep" or o.kind == "water" or o.kind == "shaft") and o.def.r or nil)
  if (o.kind == "deep" or o.kind == "water") then pcall(function() local PW = require("src.colosseum.plus.polish.PolishWater"); if PW.shaped(o.def) then arg = { o.def.r or 24, PW.sig(o.def) } end end) end -- polish12: an irregular shore (polish/PolishWater)
  if o.kind == "sign" then arg = o.def.color end
  if o.kind == "ice" then arg = require("src.colosseum.plus.hm.HmGym11").actorArg(o) end -- round 11
  do local a14 = require("src.colosseum.plus.puzzle.Puzzle14").actorArg(o); if a14 then arg = a14 end end -- plus14
  if o.def.model == false then return end -- polish7: drawn by the room itself (a fountain piece's own pool): no flat disc on top
  local m = Models.model(f, modelKind(o), arg)
  if o.kind == "sign" and o.def.piece then pcall(function() local pm = require("src.colosseum.plus.assets.Pieces").fieldModel(f, o.def.piece, tonumber(o.def.scale) or 1, st.session and st.session.watcher and st.session.watcher.content); if pm and pm.mesh then m = pm end end) end -- polish1: a sign may wear a disc signpost / board piece (the plain box board stays the fallback) -- polish2: + content passed (an ORIGINAL library model needs the models data)
  if o.kind == "crack" and not o.def.piece then local sm = require("src.colosseum.plus.hm.SmashRock").model(f, o.id, o); if sm and sm.mesh then m = sm end end -- smash2
  if o.kind == "boulder" and o.def.piece then pcall(function() local pm = require("src.colosseum.plus.assets.Pieces").fieldModel(f, o.def.piece, tonumber(o.def.scale) or 1); if pm and pm.mesh then m = pm end end) end -- legends: a STRENGTH boulder may wear a disc rock piece (lq01 trail)
  if o.kind == "gate" and o.def.piece then pcall(function() local pm = require("src.colosseum.plus.assets.Pieces").fieldModel(f, o.def.piece, tonumber(o.def.scale) or 1, st.session and st.session.watcher and st.session.watcher.content); if pm and pm.mesh then m = pm end end) end -- legends r3: a trail gate may wear a disc piece (legends/LegendRoad) -- polishE: + content (an ORIGINAL library model, the station shutter, needs the models data)
  if not (m and m.mesh) then o.err = m and m.err or "no mesh"; return end
  local FA = require("src.colosseum.field.FieldActor")
  local a = FA.new(m, nil, o.x, o.y, o.z, (o.def.f or 0) + (o.rot or 0))
  a.radius = st.coll and 0 or (M.R[o.kind] or 0)
  if st.coll and st.coll.hmBase and f.coll and f.coll.floorAt then
    -- on a disc kit: stand on its floor
    local y = f.coll:floorAt(o.x, o.z, o.y + 10, 30)
    if y then a.y, o.y = y, y end
  end
  a.hmObstacle = o
  o.actor = a
  if o.def.piece and (o.kind == "mirror" or o.kind == "receiver" or o.kind == "statue" or o.kind == "beam") then require("src.colosseum.plus.spire.GlassPieces").dress(st, f, o, a) end -- rayquaza7: a light-puzzle piece wears a library model (plus/spire/GlassPieces)
end

function M.build(session, f)
  local defs, set = roomDefs(session, f)
  local st = { f = f, rec = f.rec, npcsRef = nil, list = {}, byId = {}, session = session, strength = false,
    edits = session.editor and session.editor.edits or 0 }
  st.coll = hmGround(f)
  -- a disc-kit room (by reference): its own collision + our obstacles' colliders (HmGround.proxy)
  if not st.coll and f.coll and #defs > 0 then
    local G = require("src.colosseum.plus.hm.HmGround")
    if f.coll.hmBase then st.coll = f.coll else st.coll = G.proxy(f.coll); f.coll = st.coll end
  end
  for _, d in ipairs(defs) do
    -- `when`: a gate's OPEN condition; any other kind's "is it here" condition
    if d.kind == "gate" or session.field:cond(d.when, f) then
      local o = { id = d.id, kind = d.kind, def = d, x = d.x, y = d.y or 0, z = d.z, alive = true }
      if o.kind == "gate" then o.open = (d.when ~= nil and session.field:cond(d.when, f)) or (d.flag ~= nil and session.store:flag(d.flag)) or false end
      if o.kind == "turn" then o.rot = d.rot or 0 end -- round 9: a turntable starts as placed (room-local state)
      if o.kind == "lift" then o.h = (d.start == "high") and (d.y1 or 30) or (d.y0 or 0); o.y = o.h end
      if o.kind == "lantern" then o.lit = d.lit == true or (type(d.lit) == "table" and session.field:cond(d.lit, f)) or (type(d.lit) == "string" and session.store:flag(d.lit)) or false end
      st.list[#st.list + 1] = o
      st.byId[o.id] = o
    end
  end
  for _, o in ipairs(st.list) do
    if o.kind ~= "dark" then makeActor(st, o) end
    if o.kind == "gate" and o.open and o.actor then o.actor.y = o.y - 24; o.actor.hidden = true end
    setCollider(st, o)
  end
  -- switches already pressed (flagged for good)
  for _, o in ipairs(st.list) do
    if o.kind == "switch" and o.def.flag and session.store:flag(o.def.flag) then
      o.pressed = true; o.latched = true; M.refreshModel(st, o)
      pcall(M.act, st, o.def, true) -- round 9: a latched plate's turntables / lifts / lamps as left
      local g = o.def.opens and st.byId[o.def.opens]
      if g then g.bySwitch = true; g.open = true; if g.actor then g.actor.y = g.y - 24; g.actor.hidden = true end; setCollider(st, g) end
    end
  end
  -- a dark room (16.4): the circle's radius now and its target
  local dk = set and set.dark
  -- a dark DISC-KIT room: the darkness goes over the field's own 3D (its draw3d wrapped while here)
  if dk and not hmGround(f) then
    local F = getmetatable(f) and getmetatable(f).__index or {}
    local orig = rawget(f, "draw3d")
    local base = orig or F.draw3d
    st.unwrap = function() if rawget(f, "draw3d") == st.wrapped then f.draw3d = orig end end
    st.wrapped = function(self, L, ...)
      local r = base(self, L, ...)
      pcall(M.drawDark, self, self.viewProj, L.view.w, L.view.h, L.view.x, L.view.y)
      return r
    end
    f.draw3d = st.wrapped
  end
  if dk then
    st.dark = { r = (type(dk) == "table" and dk.radius) or M.DARK_R, rTo = (type(dk) == "table" and dk.radius) or M.DARK_R,
      flash = (type(dk) == "table" and dk.flash) or M.FLASH_R, lit = false, asked = false }
    -- round 9 (gym 3): LANTERN POOLS - fixed lit circles in a dark room { x, z, r, when? } (a pool whose
    -- `when` does not hold stays dark: the leader's dais lights when the three trainers are beaten)
    if type(dk) == "table" and type(dk.pools) == "table" then
      st.dark.pools = {}
      for _, q in ipairs(dk.pools) do
        st.dark.pools[#st.dark.pools + 1] = { id = q.id, x = q.x or q[1], z = q.z or q[2], r = q.r or q[3] or 30, y = q.y or 0, when = q.when,
          on = (q.off ~= true) and session.field:cond(q.when, f) and true or false, a = ((q.off ~= true) and session.field:cond(q.when, f)) and 1 or 0 }
      end
    end
  end
  -- round 9: a FOG room (DEFOG): near-zero visibility around Wes until DEFOG clears it (16.4)
  local fg = set and set.fog
  if fg then
    st.fog = { r = (type(fg) == "table" and fg.radius) or M.FOG_R, density = (type(fg) == "table" and fg.density) or 0.96,
      a = 1, aTo = 1, cleared = false, asked = false, t = 0 }
    if not hmGround(f) and not st.wrapped then
      local F = getmetatable(f) and getmetatable(f).__index or {}
      local orig = rawget(f, "draw3d")
      local base = orig or F.draw3d
      st.unwrap = function() if rawget(f, "draw3d") == st.wrapped then f.draw3d = orig end end
      st.wrapped = function(self, L, ...)
        local r = base(self, L, ...)
        pcall(M.drawFog, self, self.viewProj, L.view.w, L.view.h, L.view.x, L.view.y)
        return r
      end
      f.draw3d = st.wrapped
    end
  end
  st.def = set
  st.roomObj = f.room
  for _, o in ipairs(st.list) do if o.kind == "switch" and o.def.step then st.hasPlates = true end end
  pcall(require("src.colosseum.plus.hm.HmGym11").build, st, session, f) -- round 11: fans / vents
  do local ok14, e14 = pcall(require("src.colosseum.plus.puzzle.Puzzle14").build, st, session, f); if not ok14 then M.p14Error = tostring(e14) end end -- plus14
  do local ok34, e34 = pcall(require("src.colosseum.plus.hm.Strength34").build, st, session, f); if not ok34 then M.s34Error = tostring(e34) end end -- strength34: crevices, broken-stair steps, boulder marks (hm/Strength34)
  pcall(M.kitDoors, st, set)
  -- plus14 (played): the same room built again (after a battle / a double load) kept the OLD build's actors in the
  -- field's list - a solved crate / snow pile drew its old model over the new one. Drop actors of obstacles not in this build.
  if f.npcs then
    local mine = {}
    for _, o in ipairs(st.list) do mine[o] = true end
    for i = #f.npcs, 1, -1 do local a = f.npcs[i]; if a and a.hmObstacle and not mine[a.hmObstacle] then table.remove(f.npcs, i); M.stats.staleActors = (M.stats.staleActors or 0) + 1 end end
  end
  M.stats.builds = M.stats.builds + 1
  return st
end

function M.refreshModel(st, o)
  if not o.actor then return end
  local m = Models.model(st.f, modelKind(o))
  if m and m.mesh then o.actor.m = m end
  if o.def.piece and (o.kind == "mirror" or o.kind == "receiver" or o.kind == "statue" or o.kind == "beam") then require("src.colosseum.plus.spire.GlassPieces").dress(st, st.f, o, o.actor) end -- rayquaza7 (plus/spire/GlassPieces)
end

-- keep our actors in the field's list (a new list after placeNpcs / + injection)
local function ensureActors(st)
  local f = st.f
  if f.npcs == st.npcsRef and st.count == #f.npcs then return end
  local have = {}
  for _, a in ipairs(f.npcs) do have[a] = true end
  for _, o in ipairs(st.list) do
    if o.actor and o.alive and not have[o.actor] then f.npcs[#f.npcs + 1] = o.actor end
  end
  st.npcsRef, st.count = f.npcs, #f.npcs
end

local function removeActor(st, o)
  local f = st.f
  for i = #f.npcs, 1, -1 do if f.npcs[i] == o.actor then table.remove(f.npcs, i) end end
  st.count = #f.npcs
end

-- ---- the disc kit's own doors (a + room on a disc room kit, `kitDoors = "near"`) --------------
-- A + room leaves out its base room's door rows' scripts, so the kit's doors would stay shut (round 7:
-- Wes walked into Miror B's hall door in the gym kit). They open as the game's "come near" doors do -
-- the door prop's own open clip (FieldProps: animation + its sound) and the collision object hidden
-- (Field21) - WITHOUT the disc's door flag (a + room never writes a disc flag); a room load closes them.
M.KIT_DOOR_NEAR = 60
function M.kitDoors(st, set)
  local f = st.f
  if not (set and set.kitDoors) then return end
  local base
  for _, rec in ipairs(f.rooms or {}) do if rec.name == f.rec.plusBase then base = rec; break end end
  local rid = base and base.field and base.field.rid
  local okD, D = pcall(require, "src.colosseum.field.Door23")
  local doors = okD and D.table(f)
  st.kit = {}
  if not (rid and doors) then st.kitWhy = "no door table / rid"; return end
  for id, row in pairs(doors) do
    if row.room == rid then
      local d = f.props and f.props.doors and f.props.doors[id]
      st.kit[#st.kit + 1] = { id = id, row = row, a = d and d.a }
    end
  end
  local withProp = 0
  for _, k in ipairs(st.kit) do if k.a then withProp = withProp + 1 end end
  log(("kit doors of %s: %d (%d with a prop: %s)"):format(tostring(f.rec.plusBase), #st.kit, withProp,
    table.concat((function() local o = {} for _, k in ipairs(st.kit) do o[#o + 1] = k.a and ("%.0f,%.0f"):format(k.a.x, k.a.z) or "-" end return o end)(), " ")))
end

function M.updateKitDoors(st)
  local f, p = st.f, st.f.player
  for _, k in ipairs(st.kit or {}) do
    if not k.open then
      local a = k.a
      local near = a and ((a.x - p.x) ^ 2 + (a.z - p.z) ^ 2 <= M.KIT_DOOR_NEAR ^ 2)
      -- no matched prop (nothing to animate): its collision goes at once
      if near or not a or (st.def and st.def.kitDoors == "open") then
        k.open = true
        if k.row.obj and k.row.obj >= 0 then
          local sc = f.scripts
          if sc and sc.objects21 then sc.objects21[k.row.obj] = false end
          pcall(require("src.colosseum.field.Field21").setObject, f, k.row.obj, false)
        end
        if a and f.props then a.held = true; pcall(f.props.open, f.props, a) end
        M.stats.kitDoors = (M.stats.kitDoors or 0) + 1
        log("kit door " .. tostring(k.id) .. " opened (no disc flag)")
      end
    end
  end
end

-- ---- the party / the + state --------------------------------------------------------------------
local function party(f)
  local shop = f and f.scripts and f.scripts.shop
  return shop and shop.st and shop.st.party or {}
end

function M.canUse(session, f, hmId)
  return Core.canUse(session.store, session.watcher.content, party(f), hmId, { fainted = M.FAINTED_OK })
end
M.FAINTED_OK = nil -- kyogre2: nil = Gen 3's rule (a fainted POKeMON uses its field move); a run that forbids it sets false

-- an HM's title in + text
local function hmTitleOf(content, hm)
  if not hm then return "?" end
  local s = require("src.colosseum.plus.PlusContent").text(content, "hm", hm.title, "en")
  if type(s) == "table" then s = table.concat(s, " ") end
  return s or hm.title
end
M.hmTitleOf = hmTitleOf

local function moveName(f, id)
  local ok, n = pcall(function() return require("src.colosseum.field.Evo30").moveName(f, id) end)
  return ok and n and tostring(n) or ("MOVE " .. tostring(id))
end
M.moveName = moveName

-- ---- per frame ---------------------------------------------------------------------------------
function M.update(session, f, dt)
  Anim.update(dt)
  local st = M.state
  -- (round 8: an assembled room entered again - e.g. after a battle - has a NEW collision object: the
  -- obstacles' colliders must go onto it, else the pools stopped blocking after a wild battle)
  if st and f and st.f == f and st.coll and hmGround(f) and st.coll ~= hmGround(f) then
    st.coll = hmGround(f)
    for _, o in ipairs(st.list) do setCollider(st, o) end
    st.surfBlock = nil -- (hm/HmSurf puts the pools on the new collision again)
    M.stats.recollided = (M.stats.recollided or 0) + 1
  end
  if st and (not f or st.f ~= f or st.rec ~= f.rec or st.roomObj ~= f.room) then -- (round 9: the same room loaded again)
    if Anim.cur and Anim.cur.f == (st and st.f) then Anim.stop() end
    if st.unwrap then pcall(st.unwrap) end
    M.state = nil
    st = nil
  end
  if not f or not f.player or not f.rec then return end
  if not st then
    -- an original room swaps its collision first (HmGround); build after it
    local def = f.rec.plusRoom
    if def and type(def.ground) == "table" and not hmGround(f) then return end
    st = M.build(session, f)
    M.state = st
    if #st.list > 0 or st.dark then log(("room %s: %d obstacles%s"):format(tostring(f.rec.name), #st.list, st.dark and ", dark" or "")) end
  end
  -- the editor changed the room's obstacles (layer 8): build them again from the edit
  local ed = session.editor
  if ed and (st.edits or 0) ~= (ed.edits or 0) then
    for _, o in ipairs(st.list) do if o.actor then removeActor(st, o) end; if st.coll then st.coll:setDyn("hm_" .. o.id, nil) end end
    local keepDark = st.dark
    st = M.build(session, f)
    st.dark = st.dark and keepDark and { r = keepDark.r, rTo = keepDark.rTo, flash = keepDark.flash, lit = keepDark.lit, asked = true } or st.dark
    M.state = st
  end
  st.edits = ed and ed.edits or 0
  ensureActors(st)
  if st.kit then pcall(M.updateKitDoors, st) end
  local p = f.player
  -- boulders sliding
  for _, o in ipairs(st.list) do
    local mv = o.move
    if mv then
      mv.t = mv.t + dt
      local u = math.min(1, mv.t / M.PUSH_S)
      local e = u * u * (3 - 2 * u)
      o.x, o.z = mv.fx + (mv.tx - mv.fx) * e, mv.fz + (mv.tz - mv.fz) * e
      if o.actor then o.actor.x, o.actor.z = o.x, o.z; o.actor.facing = (o.actor.facing or 0) + dt * 260 * mv.spin end
      if u >= 1 then local mv34 = o.move; o.move = nil; pcall(require("src.colosseum.plus.hm.Strength34").landed, st, o, mv34); M.checkSwitches(st) end -- strength34: drops / wedges
    end
    if o.kind == "lift" then M.updateLift(st, o, dt) end
    -- round 9: a turntable turning its quarter turn
    local sp = o.spin
    if sp then
      sp.t = sp.t + dt
      local u = math.min(1, sp.t / M.TURN_S)
      local e = u * u * (3 - 2 * u)
      if o.actor then o.actor.facing = (o.def.f or 0) + sp.from + (sp.to - sp.from) * e end
      if u >= 1 then o.spin = nil; o.rot = sp.to % 360; setCollider(st, o) end
    end
    -- gates sinking / rising
    if o.kind == "gate" and o.actor then
      local want = o.open and (o.y - 24) or o.y
      local cy = o.actor.y
      if math.abs(cy - want) > 0.05 then
        local step = dt * 40
        o.actor.y = cy + math.max(-step, math.min(step, want - cy))
        o.actor.hidden = o.open and o.actor.y <= o.y - 23.5
      end
    end
  end
  -- gates whose condition flipped (a gym trainer beaten)
  st.condT = (st.condT or 0) + dt
  if st.condT > 0.5 then
    st.condT = 0
    for _, o in ipairs(st.list) do
      -- round 9: a lantern lit by a + flag / condition (a quest's relit lamps)
      if o.kind == "lantern" and type(o.def.lit) ~= "boolean" and o.def.lit ~= nil then
        local want = (type(o.def.lit) == "table" and session.field:cond(o.def.lit, f)) or (type(o.def.lit) == "string" and session.store:flag(o.def.lit)) or false
        if want ~= (o.lit or false) then o.lit = want; M.refreshModel(st, o) end
      end
      if o.kind == "gate" and o.def.when and not o.bySwitch then
        local want = session.field:cond(o.def.when, f) or (o.def.flag and session.store:flag(o.def.flag)) or false
        if want ~= o.open then M.setGate(st, o, want) end
      end
    end
  end
  -- STRENGTH: walking into a boulder pushes it
  if st.strength and session.field:idle(f) and not Anim.busy() then
    local o = M.facing(st, p, { boulder = true }, 2.5)
    if o and not o.move and (f.speed or 0) > 0 then
      st.pushT = (st.pushT or 0) + dt
      if st.pushT >= M.PUSH_S then st.pushT = 0; M.push(st, o, p.facing) end
    else st.pushT = 0 end
  end
  -- round 9: pressure plates react to Wes's feet
  if st.hasPlates then M.checkSwitches(st) end
  pcall(require("src.colosseum.plus.hm.SmashRock").update, dt) -- smash2
  -- round 9: ROCK CLIMB in progress (Wes up / down a face)
  if st.climb then M.updateClimb(st, f, dt) end
  do local ok11, e11 = pcall(require("src.colosseum.plus.hm.HmGym11").update, session, f, st, dt); if not ok11 then M.gym11Error = tostring(e11) end end -- round 11: ice / fans / vents
  do local ok14, e14 = pcall(require("src.colosseum.plus.puzzle.Puzzle14").update, session, f, st, dt); if not ok14 then M.p14Error = tostring(e14) end end -- plus14
  do local ok34, e34 = pcall(require("src.colosseum.plus.hm.Strength34").update, session, f, st, dt); if not ok34 then M.s34Error = tostring(e34) end end -- strength34
  do local okR3, eR3 = pcall(require("src.colosseum.plus.ranger.RangerObstacles").update, session, f, st, dt); if not okR3 then M.r3Error = tostring(eR3) end end -- ranger3: the jets' spray / ice
  -- round 9: a fog room: DEFOG rolls the fog away; it is offered once the room is up
  local fg = st.fog
  if fg then
    fg.t = fg.t + dt
    fg.a = fg.a + (fg.aTo - fg.a) * math.min(1, dt * 1.8)
    if not fg.asked and not (f.events and f.events.phase) and session.field:idle(f) then
      fg.asked = true
      M.offerDefog(session, f, st)
    end
  end
  -- a dark room: the circle eases to its target; FLASH is offered once the room is up
  local dk = st.dark
  if dk and dk.pools then
    dk.poolT = (dk.poolT or 0) + dt
    for _, q in ipairs(dk.pools) do
      if dk.poolT > 0.5 and q.when and not q.forced then q.on = session.field:cond(q.when, f) and true or false end
      q.a = q.a + ((q.on and 1 or 0) - q.a) * math.min(1, dt * 1.5)
    end
    if dk.poolT > 0.5 then dk.poolT = 0 end
  end
  if dk then
    dk.r = dk.r + (dk.rTo - dk.r) * math.min(1, dt * 2.2)
    if not dk.asked and not (f.events and f.events.phase) and session.field:idle(f) then
      dk.asked = true
      M.offerFlash(session, f, st)
    end
  end
  -- round 8: SURF (the pools block on foot; the rider; landing; water encounters)
  do local okS, eS = pcall(require("src.colosseum.plus.hm.HmSurf").update, session, f, st, dt); if not okS then M.surfError = tostring(eS) end end
end

-- the obstacle in front of Wes (kinds filter), within reach
function M.facing(st, p, kinds, extra)
  local best, bd
  for _, o in ipairs(st.list) do
    if o.alive and not o.fixed and (not kinds or kinds[o.kind]) and o.kind ~= "dark" and o.kind ~= "ice" and not (o.kind == "gate" and o.open) then -- (round 11: an ice sheet is floor; plus14: an OPEN gate is walked through - played: gym 8's open trial gate took A from the climb face behind it)
      local dx, dz, dist
      if o.kind == "gate" or o.kind == "climb" or o.kind == "turn" or o.p14box then -- plus14: our kinds' footprints
        local s = o.p14box or shapeOf(o) or { o.x - 20, o.z - 4, o.x + 20, o.z + 4 }
        local cx = math.max(s[1], math.min(s[3], p.x))
        local cz = math.max(s[2], math.min(s[4], p.z))
        dx, dz = cx - p.x, cz - p.z
        dist = sqrt(dx * dx + dz * dz)
      else
        dx, dz = o.x - p.x, o.z - p.z
        local rr = (o.kind == "water" or o.kind == "deep" or o.kind == "shaft") and (o.def.r or 24) or (M.R[o.kind] or 8)
        dist = sqrt(dx * dx + dz * dz) - rr
        if o.def.poly and (o.kind == "water" or o.kind == "deep") then -- kyogre2: an outline pool / patch: the water just ahead of Wes
          local HS = require("src.colosseum.plus.hm.HmSurf")
          local fr = math.rad(p.facing or 0)
          dx, dz = math.sin(fr), math.cos(fr)
          dist = HS.distTo(o.def, p.x, p.z, true) -- kyogre8: an island's shore counts (holes)
          if dist > 0 and not HS.inShape(o.def, p.x + dx * (dist + 2), p.z + dz * (dist + 2)) then dist = 1e9 end
        end
      end
      local reach = (extra and (p.radius or 4) + extra) or M.REACH
      if dist <= reach then
        local bearing = deg(math.atan2(dx, dz))
        local diff = math.abs((bearing - (p.facing or 0) + 540) % 360 - 180)
        if dist < 1 or diff <= ((extra and 35) or M.FACE_DEG) then
          if not bd or dist < bd then best, bd = o, dist end
        end
      end
    end
  end
  return best
end

-- ---- actions -----------------------------------------------------------------------------------
function M.smash(st, o)
  o.alive = false
  setCollider(st, o)
  if o.kind == "crack" and not o.def.piece then pcall(require("src.colosseum.plus.hm.SmashRock").burst, st, o) end -- smash2: it bursts
  removeActor(st, o)
  M.stats.smashed = M.stats.smashed + 1
  log("smashed " .. o.id)
  if o.def and o.def.flag then pcall(function() st.session.store:setFlag(o.def.flag, true) end) end -- roadhm1: a crack with `flag` stays broken (the roads' hidden gates / glints, road/RoadHm1)
end

-- push a boulder one cell along Wes's facing (snapped to the 4 axes); true = it moves
function M.push(st, o, facing)
  local a = math.floor(((facing or 0) % 360 + 45) / 90) % 4 * 90
  local dx, dz = math.floor(sin(rad(a)) + 0.5), math.floor(cos(rad(a)) + 0.5)
  local tx, tz = o.x + dx * M.CELL, o.z + dz * M.CELL
  do local ok34, r34 = pcall(require("src.colosseum.plus.hm.Strength34").push, st, o, tx, tz, dx, dz); if ok34 and r34 ~= nil then return r34 end end -- strength34: into a crevice / a fixed boulder
  local ok = true
  if st.coll then ok = st.coll:clear(tx, tz, M.R.boulder, "hm_" .. o.id, o.y)
  else
    local f = st.f
    local px, pz = f.coll:pushWalls(tx, o.y, tz, M.R.boulder, 17)
    ok = math.abs(px - tx) < 0.5 and math.abs(pz - tz) < 0.5
  end
  -- other obstacles (rocks, boulders) block too
  for _, q in ipairs(st.list) do
    if ok and q ~= o and q.alive and (q.kind == "crack" or q.kind == "boulder" or q.kind == "climb") then
      local ddx, ddz = q.x - tx, q.z - tz
      if ddx * ddx + ddz * ddz < (M.R.boulder + (M.R[q.kind] or 8)) ^ 2 then ok = false end
    end
  end
  if not ok then M.stats.refused = M.stats.refused + 1; log("boulder " .. o.id .. " blocked"); return false end
  o.move = { fx = o.x, fz = o.z, tx = tx, tz = tz, t = 0, spin = (dx ~= 0) and dx or dz }
  o.x, o.z = tx, tz
  setCollider(st, o)
  o.x, o.z = o.move.fx, o.move.fz
  M.stats.pushes = M.stats.pushes + 1
  pcall(require("src.colosseum.plus.hm.Strength34").pushFx, st, o, dx, dz) -- strength34: grind, lean, shake
  if not Anim.busy() then
    pcall(function()
      local a2 = Anim.start(st.f, nil, { o.move.fx, o.y, o.move.fz }, "push")
      a2.t, a2.short = Anim.HIT_AT, true -- dust at once, no POKeMON, short
    end)
  end
  return true
end

-- switches under boulders -> gates
function M.checkSwitches(st)
  for _, s in ipairs(st.list) do
    if s.kind == "switch" then
      local pressed = s.latched or false
      for _, b in ipairs(st.list) do
        if b.kind == "boulder" and b.alive and not b.move and (b.x - s.x) ^ 2 + (b.z - s.z) ^ 2 < 64 then pressed = true end
      end
      -- round 9: a PRESSURE PLATE (`step = true`) is pressed by Wes standing on it too
      local p = st.f and st.f.player
      if s.def.step and p and (p.x - s.x) ^ 2 + (p.z - s.z) ^ 2 < 100 and math.abs((p.y or 0) - s.y) < 4 then pressed = true end
      if pressed ~= (s.pressed or false) then
        s.pressed = pressed
        M.refreshModel(st, s)
        M.stats.switches = M.stats.switches + 1
        log(("switch %s %s"):format(s.id, pressed and "pressed" or "released"))
        if pressed and s.def.flag then st.session.store:setFlag(s.def.flag, true); s.latched = true end
        local g = s.def.opens and st.byId[s.def.opens]
        if g then g.bySwitch = true; M.setGate(st, g, pressed) end
        if pressed or not s.latched then M.act(st, s.def, pressed) end -- round 9: turns / toggles / lifts / lights
        if pressed then pcall(function() st.session:toast(s.def.toast or "Click! Something opened.", 2.5) end) end
      end
    end
  end
end

function M.setGate(st, o, open)
  o.open = open and true or false
  if o.open then M.stats.gatesOpened = M.stats.gatesOpened + 1 end
  if o.actor then o.actor.hidden = false end
  setCollider(st, o)
  log(("gate %s %s"):format(o.id, o.open and "open" or "closed"))
end

-- ---- the A press -------------------------------------------------------------------------------
-- true = taken (an obstacle in front, or FLASH offered in a dark room)
function M.pressA(session)
  local st = M.state
  local f = session.field:field()
  if not (st and f and st.f == f) or not session.field:idle(f) or Anim.busy() then return false end
  local p = f.player
  -- round 8: SURF / DIVE - while riding, A over a deep patch asks DIVE; the pools themselves ask nothing
  local Surf = require("src.colosseum.plus.hm.HmSurf")
  if Surf.surfing(f) then return Surf.pressA(session, f, st) end
  -- round 9: standing on a LIFT: A works its controls (up / down)
  for _, l in ipairs(st.list) do
    if l.kind == "lift" and not l.to then
      local bx = M.liftBox(l)
      if p.x >= bx[1] and p.x <= bx[3] and p.z >= bx[2] and p.z <= bx[4] and math.abs((p.y or 0) - l.h) <= 6 then
        local o = M.facing(st, p)
        if not o or o.kind == "lift" then
          M.stats.prompts = M.stats.prompts + 1
          session.runner:start("hm.use_lift", { interactive = true, fn = function(sp)
            local up = math.abs(l.h - (l.def.y1 or 30)) >= 0.5
            sp.say(l.def.look or "hm.lift_look")
            if l.def.power and not session.field:cond(l.def.power, f) then sp.say(l.def.dead or "hm.lift_dead"); return end
            if not sp.yesno(up and "hm.lift_up" or "hm.lift_down") then return end
            M.sendLift(st, l)
            sp.wait(math.abs((l.def.y1 or 30) - (l.def.y0 or 0)) / M.LIFT_SPEED + 0.3)
          end })
          return true
        end
      end
    end
  end
  -- round 8: standing in an underwater light shaft: SURFACE
  for _, sh in ipairs(st.list) do
    if sh.kind == "shaft" and sh.alive and (p.x - sh.x) ^ 2 + (p.z - sh.z) ^ 2 <= (sh.def.r or 14) ^ 2 then
      M.stats.prompts = M.stats.prompts + 1
      session.runner:start("hm.use_shaft", { interactive = true, fn = M.script(session, f, st, sh) })
      return true
    end
  end
  local o = M.facing(st, p)
  if o and (o.kind == "deep" or o.kind == "shaft") then o = nil end -- (a deep patch is reached on the water only)
  -- pt_h2 (PLAYTEST-H2F, switch M.NPC_FIRST_H2): a person Wes faces who stands NEARER than the obstacle is talked to
  -- first. Played: at WHIT (Pyrite, 18,224) A from the south read the braked ore cart's look - its 12 u footprint box
  -- (GymMech14 rider, 0..24 x 226..250) was 12 u ahead inside the cone while WHIT stood 6 u away - and I3 never started.
  if o and M.NPC_FIRST_H2 then
    local okN, n = pcall(function() return f.events and f.events.facingNpc and f.events:facingNpc() end)
    if okN and n and n.x and n.z then
      local dn = sqrt((n.x - p.x) ^ 2 + (n.z - p.z) ^ 2) - (n.radius or 4)
      local doo
      local s = o.p14box or ((o.kind == "gate" or o.kind == "climb" or o.kind == "turn") and (shapeOf(o) or { o.x - 20, o.z - 4, o.x + 20, o.z + 4 }))
      if s then
        local cx, cz = math.max(s[1], math.min(s[3], p.x)), math.max(s[2], math.min(s[4], p.z))
        doo = sqrt((cx - p.x) ^ 2 + (cz - p.z) ^ 2)
      else
        doo = sqrt((o.x - p.x) ^ 2 + (o.z - p.z) ^ 2) - (M.R[o.kind] or 8)
      end
      if dn < doo then M.stats.npcFirst = (M.stats.npcFirst or 0) + 1; return false end
    end
  end
  if o then
    if o.kind == "boulder" and (st.strength or o.def.free) then -- cpmine5: a `free` boulder (loose rubble, an ore cart on rails) moves by hand, no HM
      if not o.move and not M.push(st, o, p.facing) then pcall(require("src.colosseum.plus.hm.Strength34").stuck, session, f, st, o) end -- strength34: a stuck boulder offers the reset
      return true
    end
    M.stats.prompts = M.stats.prompts + 1
    session.runner:start("hm.use_" .. o.kind, { interactive = true, fn = M.script(session, f, st, o) })
    return true
  end
  -- round 10 (played: gym 3's leader stands in the dark): a person in front of Wes is talked to first - the
  -- FLASH / DEFOG offer is only for A with nothing in front
  if (st.dark and not st.dark.lit) or (st.fog and not st.fog.cleared) then
    local okN, n = pcall(function() return f.events and f.events.facingNpc and f.events:facingNpc() end)
    if okN and n then M.stats.talkFirst = (M.stats.talkFirst or 0) + 1; return false end
  end
  if st.dark and not st.dark.lit then M.offerFlash(session, f, st); return true end
  if st.fog and not st.fog.cleared then M.offerDefog(session, f, st); return true end
  return false
end

local function needsLine(p, u, hmTitle, badge)
  if u.why == "no_badge" then p.say("hm.needs_badge", { move = hmTitle, badge = badge })
  elseif u.why == "fainted" then p.say("hm.needs_awake", { move = hmTitle, mon = tostring(u.member and u.member.name) })
  elseif u.why == "no_mon" then p.say("hm.needs_mon", { move = hmTitle }) end
end

-- the + script of one obstacle (PlusScript runner; p = its api, ns "hm")
function M.script(session, f, st, o)
  local content = session.watcher.content
  do local s14 = require("src.colosseum.plus.puzzle.Puzzle14").script(session, f, st, o); if s14 then return s14 end end -- plus14
  do local sRM = require("src.colosseum.plus.road.RoadMore1").script(session, f, st, o); if sRM then return sRM end end -- roadkit1: woodbar
  do local sR3 = require("src.colosseum.plus.ranger.RangerObstacles").script(session, f, st, o); if sR3 then return sR3 end end -- ranger3: relay / jet
  return function(p)
    local kind = o.kind
    local hm = Core.forObstacle(content, kind)
    local hmTitle = hmTitleOf(content, hm)
    local look = o.def.look or ("hm." .. kind .. "_look")
    if kind == "switch" or kind == "sign" then p.say(look); return end
    -- round 9: a rail switch lever turns its turntables a quarter turn (gym 2's puzzle)
    if kind == "lever" then
      p.say(look)
      if not p.yesno(o.def.ask or "hm.lever_ask") then return end
      M.throwLever(st, o)
      p.wait(M.TURN_S + 0.1)
      return
    end
    if kind == "turn" then p.say(look); return end
    if kind == "fan" or kind == "vent" then p.say(look); return end -- round 11 (hm/HmGym11)
    if kind == "lantern" then p.say(o.lit and (o.def.litLook or look) or look); return end
    if kind == "gate" then p.say(look); return end
    -- round 8: a LIGHT SHAFT under water: SURFACE (DIVE back up to the dark-water spot above)
    if kind == "shaft" then
      local dive = Core.def(content, "dive")
      local u2 = dive and M.canUse(session, f, dive.id) or { ok = false }
      local title = dive and hmTitleOf(content, dive) or "DIVE"
      p.say("hm.shaft_look")
      if not u2.ok then local RC = require("src.colosseum.plus.ranger.RangerCall"); u2 = RC.standIn(session, f, p, "dive", u2, title) or u2; if u2.declined then return end; if not u2.ok then if dive then needsLine(p, u2, title, dive.badge) end; RC.hintHm(session, f, p, "dive"); return end end -- ranger4: DIVE's call surfaces too
      if not (u2.ranger or p.yesno("hm.surface_ask", { move = title, mon = tostring(u2.member.name) })) then return end -- ranger4
      local to = o.def.to
      if to and to.room then
        require("src.colosseum.plus.hm.HmSurf").surface(session, u2.member, to.room)
        session.field:warp(to.room, to.entry or 1)
      end
      return
    end
    if not hm then p.say(look); return end
    local u = M.canUse(session, f, hm.id)
    -- round 8: DIVE (a deep patch, asked while surfing over it)
    if kind == "deep" then
      local Surf = require("src.colosseum.plus.hm.HmSurf")
      if not Surf.surfing(f) then p.say("hm.deep_no_surf"); return end
      p.say(look)
      if not u.ok then local RC = require("src.colosseum.plus.ranger.RangerCall"); u = RC.standIn(session, f, p, hm.id, u, hmTitle, { o.x, o.y, o.z }) or u; if u.declined then return end; if not u.ok then needsLine(p, u, hmTitle, hm.badge); RC.hintHm(session, f, p, hm.id); return end end -- ranger4: the RANGER CALL DIVE (the partner stands in)
      local mon = tostring(u.member.name)
      if not (u.ranger or p.yesno("hm.deep_ask", { move = hmTitle, mon = mon })) then return end -- ranger4
      p.say("hm.used", { mon = mon, move = hmTitle })
      p.say("hm.dive_down", { mon = mon })
      Surf.dive(session, f, o, u.member)
      return
    end
    if kind == "climb" then
      -- round 9: ROCK CLIMB (G-R3): the POKeMON that knows it carries Wes up (or down) the stepped face
      p.say(look)
      if not u.ok then local RC = require("src.colosseum.plus.ranger.RangerCall"); u = RC.standIn(session, f, p, hm.id, u, hmTitle, { o.x, o.y, o.z }) or u; if u.declined then return end; if not u.ok then needsLine(p, u, hmTitle, hm.badge); RC.hintHm(session, f, p, hm.id); return end end -- ranger4: the RANGER CALL CLIMB (the partner stands in)
      local mon = tostring(u.member.name)
      local up = M.climbUp(st, o)
      if not (u.ranger or p.yesno(up and "hm.climb_ask" or "hm.climb_down_ask", { move = hmTitle, mon = mon })) then return end -- ranger4: (u.ranger: the call's question was asked)
      p.say("hm.used", { mon = mon, move = hmTitle })
      Anim.start(f, u.member, { o.x, o.y, o.z }, "push")
      p.wait(Anim.HIT_AT)
      Anim.stop() -- ride2: it is the one that climbs
      M.startClimb(st, f, o, up, u.member)
      p.wait(M.CLIMB_S + 0.1)
      Anim.stop()
      p.say(up and "hm.climb_done" or "hm.climb_down_done", { mon = mon })
      return
    end
    if not u.ok then p.say(look); local RC = require("src.colosseum.plus.ranger.RangerCall"); if RC.offer(session, f, st, o, p, u, hmTitle) then return end; needsLine(p, u, hmTitle, hm.badge); RC.hint(session, f, p, o); return end -- ranger1: the RANGER CALL when no party POKeMON can (plus/ranger, COLOSSEUM_PLUS.md 49)
    local mon = tostring(u.member.name)
    if not p.yesno("hm." .. kind .. "_ask", { move = hmTitle, mon = mon }) then return end
    p.say("hm.used", { mon = mon, move = hmTitle })
    Anim.start(f, u.member, { o.x, o.y, o.z }, kind == "crack" and "smash" or (kind == "water" and "surf" or "push"))
    p.wait(Anim.HIT_AT)
    if kind == "crack" then
      M.smash(st, o)
      p.wait(Anim.DURATION - Anim.HIT_AT)
      if o.def.item then p.giveItem(o.def.item, o.def.n or 1) end
      if o.def.wild and math.random() < (o.def.chance or 0.35) then p.wild(o.def.wild) end
    elseif kind == "boulder" then
      p.wait(Anim.DURATION - Anim.HIT_AT)
      st.strength = true
      p.say("hm.strength_on", { mon = mon })
    elseif kind == "water" then
      -- round 8: SURF - the POKeMON carries Wes onto the pool (hm/HmSurf)
      p.wait(Anim.DURATION - Anim.HIT_AT)
      Anim.stop()
      require("src.colosseum.plus.hm.HmSurf").start(session, f, st, o, u.member)
      p.say("hm.surf_on", { mon = mon })
    end
  end
end


-- round 9: what a lever / a switch does (def lists): `turns` (turntables a quarter turn), `toggles` (gates flip),
-- `lifts` (lifts go to their other end), `lights` (lanterns lit). A switch acts when pressed (`on`); a lever on
-- every throw (`throw`). Returns how many things moved.
function M.act(st, def, on, throw)
  local n = 0
  if throw or on then
    for _, id in ipairs(def.turns or {}) do
      local t = st.byId[id]
      if t and t.kind == "turn" and not t.spin then
        local from = t.rot or 0
        t.spin = { from = from, to = from + 90, t = 0 }
        t.rot = (from + 90) % 360
        setCollider(st, t)
        t.rot = from
        M.stats.turns = (M.stats.turns or 0) + 1
        n = n + 1
      end
    end
    for _, id in ipairs(def.toggles or {}) do
      local g2 = st.byId[id]
      if g2 and g2.kind == "gate" then g2.bySwitch = true; M.setGate(st, g2, not g2.open); n = n + 1 end
    end
    for _, id in ipairs(def.lifts or {}) do
      local l = st.byId[id]
      if l and l.kind == "lift" then M.sendLift(st, l); n = n + 1 end
    end
    n = n + (require("src.colosseum.plus.hm.HmGym11").act(st, def) or 0) -- round 11: `fans`
    do local ok14, n14 = pcall(require("src.colosseum.plus.puzzle.Puzzle14").act, st, def); if ok14 then n = n + (n14 or 0) end end -- plus14: belts / tides / cranes
    for _, id in ipairs(def.lights or {}) do
      local q = st.byId[id]
      if q and q.kind == "lantern" and not q.lit then q.lit = true; q.forced = true; M.refreshModel(st, q); n = n + 1 end
      if st.dark and st.dark.pools then for _, pl in ipairs(st.dark.pools) do if pl.id == id then pl.on = true; pl.forced = true end end end
    end
  end
  return n
end

-- ---- round 9: LIFTS (a platform that rides between y0 and y1; Wes standing on it rides along) -----------
M.LIFT_SPEED = 18 -- u/s
function M.liftBox(o) local w, d = (o.def.w or 30) / 2, (o.def.d or 30) / 2; return { o.x - w, o.z - d, o.x + w, o.z + d, o.h } end
function M.sendLift(st, o)
  o.to = (math.abs(o.h - (o.def.y1 or 30)) < 0.5) and (o.def.y0 or 0) or (o.def.y1 or 30)
  M.stats.lifts = (M.stats.lifts or 0) + 1
  pcall(function() require("src.colosseum.ColosseumAudio").play(o.def.sound or 0x44, st.f and st.f.cache) end)
  log(("lift %s -> %.0f"):format(o.id, o.to))
end
function M.updateLift(st, o, dt)
  local f = st.f
  if o.to and math.abs(o.to - o.h) > 0.01 then
    local p = f.player
    local box = M.liftBox(o)
    local riding = p and p.x >= box[1] and p.x <= box[3] and p.z >= box[2] and p.z <= box[4] and math.abs((p.y or 0) - o.h) <= 6
    local step = M.LIFT_SPEED * dt
    local nh = o.h + math.max(-step, math.min(step, o.to - o.h))
    o.h = nh
    if riding then p.y = nh; f.camTarget = { p.x, p.y + 9, p.z }; if f.partner then f.partner.y = nh; f.partner.x, f.partner.z = p.x, p.z + 4 end end
    if math.abs(o.to - o.h) <= 0.01 then
      o.h = o.to; o.to = nil
      pcall(function() require("src.colosseum.ColosseumAudio").play(o.def.sound or 0x44, f and f.cache) end)
    end
  end
  if o.actor then o.actor.y = o.h end
  if st.coll and st.coll.setLift then st.coll:setLift("hm_" .. o.id, M.liftBox(o)) end
end

-- ---- round 9: rail levers / turntables (gym 2), ROCK CLIMB, DEFOG ---------------------------------
-- a lever turns every turntable it names (`turns = { ids }`) a quarter turn; the lever's bar flips
function M.throwLever(st, o)
  o.thrown = not o.thrown
  M.refreshModel(st, o)
  if o.def.flag then pcall(function() st.session.store:setFlag(o.def.flag, true) end) end -- round 9: a lever that latches power
  M.stats.levers = (M.stats.levers or 0) + 1
  for _, id in ipairs({}) do
    local t = st.byId[id]
    if t and t.kind == "turn" and not t.spin then
      local from = t.rot or 0
      t.spin = { from = from, to = from + 90, t = 0 }
      -- the collider swaps at once (the rail swings through; Wes is never trapped inside it)
      t.rot = (from + 90) % 360
      setCollider(st, t)
      t.rot = from
      M.stats.turns = (M.stats.turns or 0) + 1
    end
  end
  M.act(st, o.def, true, true)
  pcall(function() require("src.colosseum.ColosseumAudio").play(o.def.sound or 0x44, st.f and st.f.cache) end)
  log(("lever %s thrown (%s)"):format(o.id, table.concat(o.def.turns or o.def.toggles or {}, ",")))
end

local function climbGeom(o)
  local r = rad(o.def.f or 0)
  local nx, nz = sin(r), cos(r)
  local depth = o.def.d or 20
  local top, base = (o.def.y or 0) + (o.def.h or 30), o.def.y or 0
  return { nx = nx, nz = nz, top = top, base = base,
    low = { o.x + nx * 13, base, o.z + nz * 13 }, high = { o.x - nx * depth, top, o.z - nz * depth } }
end
M.climbGeom = climbGeom

-- is Wes below the face (so ROCK CLIMB goes up)?
function M.climbUp(st, o)
  local g = climbGeom(o)
  local p = st.f.player
  return (p.y or 0) < g.top - 3
end

function M.startClimb(st, f, o, up, member) -- ride2: + the POKeMON that carries him
  local g = climbGeom(o)
  local p = f.player
  local from = { p.x, p.y, p.z }
  local to = up and g.high or g.low
  -- league4 (user: "teleports the player through instead of up a cliff"): a real climb - the FOOT of the face (just out
  -- from its front) and the LIP (the same line at the top); Wes walks to the foot, climbs the face hand over hand (the
  -- jump pose set's reach / tuck keys alternating), mantles onto the ledge; coming down is the same backwards
  -- (the obstacle's x / z is ON the face line: the foot 6 u out from it, the lip 5 u in on the ledge above)
  local foot = { o.x + g.nx * 6, g.base, o.z + g.nz * 6 }
  local lip = { o.x - g.nx * 5, g.top, o.z - g.nz * 5 }
  local Pose = require("src.colosseum.plus.jump.JumpPose")
  pcall(Pose.prepare, p, p.clip)
  st.climb = { from = from, to = to, t = 0, up = up, face = { o.x, o.z }, foot = foot, lip = lip,
    wall = deg(math.atan2(-g.nx, -g.nz)), -- (facing INTO the face)
    yaw = deg(math.atan2(to[1] - from[1], to[3] - from[3])) }
  M.stats.climbs = (M.stats.climbs or 0) + 1
  pcall(require("src.colosseum.plus.hm.Ride2").climbOn, st.climb, f, member) -- ride2
  log(("ROCK CLIMB %s %s: %.0f,%.0f,%.0f -> %.0f,%.0f,%.0f"):format(o.id, up and "up" or "down", from[1], from[2], from[3], to[1], to[2], to[3]))
end

function M.updateClimb(st, f, dt)
  local c = st.climb
  local p = f.player
  c.t = c.t + dt
  local u = math.min(1, c.t / M.CLIMB_S)
  local Pose = require("src.colosseum.plus.jump.JumpPose")
  local function lerp(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
  local function ease(k) k = math.max(0, math.min(1, k)); return k * k * (3 - 2 * k) end
  -- league4: three legs - walk to the face, CLIMB it (vertical, hugging the face), mantle over the lip (or the reverse)
  local A, B = M.CLIMB_LEGS[1], M.CLIMB_LEGS[2]
  local q
  if c.foot then
    local s0, s1 = c.up and c.foot or c.lip, c.up and c.lip or c.foot
    if u < A then -- the approach: to the foot (up) / to the lip (down), turning to the face
      q = lerp(c.from, s0, ease(u / A))
      p.facing = c.up and c.wall or c.yaw
      pcall(Pose.set, p, "crouch", "crouch", 0, 0)
      if c.ride2 then pcall(require("src.colosseum.plus.hm.Ride2").climbStep, c, "in", u / A, q, dt) end -- ride2
    elseif u < B then -- the face: hand over hand, a lift on each pull
      local k = (u - A) / (B - A)
      local pulls = math.max(2, math.floor(math.abs(s1[2] - s0[2]) / 10 + 0.5)) -- (one pull per ~10 u of face)
      local ph = k * pulls
      local step = (math.floor(ph) + ease((ph % 1) * 1.4)) / pulls -- (each pull: a quick lift, then a hold)
      q = lerp(s0, s1, math.min(1, step))
      p.facing = c.wall
      local sw = 0.5 + 0.5 * math.sin(ph * math.pi * 2)
      pcall(Pose.set, p, "launch", "tuck", sw, 0.85) -- (arms reaching up / knees drawn up, alternating)
      if c.ride2 then pcall(require("src.colosseum.plus.hm.Ride2").climbStep, c, "wall", math.min(1, step), q, dt, pulls) end -- ride2
    else -- the mantle over the lip onto the ledge (up) / the step back from the foot (down)
      local k = (u - B) / (1 - B)
      q = lerp(s1, c.to, ease(k))
      if c.up then q[2] = s1[2] + math.sin(math.min(1, k * 1.6) * math.pi) * 2 end
      p.facing = c.up and c.yaw or c.wall
      pcall(Pose.set, p, "land", "crouch", ease(k), 0.8 * (1 - ease(k)))
      if c.ride2 then pcall(require("src.colosseum.plus.hm.Ride2").climbStep, c, "over", k, q, dt) end -- ride2
    end
  else
    local e = ease(u)
    q = lerp(c.from, c.to, e)
    p.facing = c.yaw
  end
  p.x, p.y, p.z = q[1], q[2], q[3]
  f.camTarget = { p.x, p.y + 9, p.z }
  if u >= 1 then
    p.x, p.y, p.z = c.to[1], c.to[2], c.to[3]
    pcall(Pose.clear, p)
    pcall(require("src.colosseum.plus.hm.Ride2").climbOff, c) -- ride2
    if f.partner then f.partner.x, f.partner.y, f.partner.z = p.x, p.y, p.z end -- (Rui comes along)
    st.climb = nil
  end
end

-- DEFOG in a fog room (asked once on arrival, again with A)
function M.offerDefog(session, f, st)
  local fg = st.fog
  if not fg or fg.cleared then return end
  local content = session.watcher.content
  session.runner:start("hm.use_fog", { interactive = true, fn = function(p)
    local hm = Core.forObstacle(content, "fog")
    local hmTitle = hm and hmTitleOf(content, hm) or "DEFOG"
    local u = hm and M.canUse(session, f, hm.id) or { ok = false }
    p.say("hm.fog_look")
    if not u.ok then local RC = require("src.colosseum.plus.ranger.RangerCall"); u = RC.standIn(session, f, p, "defog", u, hmTitle) or u; if u.declined then return end; if not u.ok then if hm then needsLine(p, u, hmTitle, hm.badge) end; RC.hintHm(session, f, p, "defog"); return end end -- ranger4: the RANGER CALL GUST
    local mon = tostring(u.member.name)
    if not (u.ranger or p.yesno("hm.fog_ask", { move = hmTitle, mon = mon })) then return end -- ranger4
    p.say("hm.used", { mon = mon, move = hmTitle })
    local pl = f.player
    Anim.start(f, u.member, { pl.x, pl.y, pl.z }, "push")
    p.wait(Anim.HIT_AT)
    fg.cleared = true
    fg.aTo = 0
    M.stats.defogs = (M.stats.defogs or 0) + 1
    log("DEFOG: fog cleared")
    p.wait(Anim.DURATION - Anim.HIT_AT)
    p.say("hm.fog_on")
  end })
end

-- the fog of a fog room into the 3D canvas: pale drifting layers that leave a small clear circle around
-- Wes (FOG_R); DEFOG fades them out (a over ~1.5 s) and the circle widens as they go
function M.drawFog(f, vp, vw, vh, ox, oy)
  ox, oy = ox or 0, oy or 0
  local st = M.state
  local fg = st and st.f == f and st.fog
  if not fg or fg.a < 0.01 then return end
  local p = f.player
  local g = love.graphics
  if not vp then return end
  local sx, sy = Anim.project(vp, p.x, p.y + 9, p.z, vw, vh)
  local r = vw * 0.1
  local rr = fg.r + (1 - fg.a) * 400
  if sx then
    local yaw = f.camYaw or 0
    local ex, ey = Anim.project(vp, p.x + cos(yaw) * rr, p.y + 9, p.z - sin(yaw) * rr, vw, vh)
    if ex then r = math.max(6, sqrt((ex - sx) ^ 2 + (ey - sy) ^ 2)) end
  else sx, sy = vw / 2, vh / 2 end
  sx, sy = sx + ox, sy + oy
  fg.screen = { sx, sy, r }
  local N = 40
  local col = { 0.85, 0.82, 0.77 }
  local A = fg.density * fg.a
  local verts = {}
  local outer = (vw + vh) * 2
  -- the clear circle is not round: a slow wobble per angle (the fog drifts)
  local function ring(k, a)
    local out = {}
    for i = 0, N do
      local t = i / N * 2 * math.pi
      local w = 1 + 0.12 * math.sin(t * 3 + fg.t * 0.7) + 0.08 * math.sin(t * 5 - fg.t * 1.1)
      out[#out + 1] = { sx + cos(t) * k * w, sy + sin(t) * k * w, a }
    end
    return out
  end
  local r0, r1, r2 = ring(r * 0.55, 0), ring(r * 1.25, A * 0.92), ring(outer, A)
  local function band(P, Q)
    for i = 1, N do
      local a, b, c, d = P[i], P[i + 1], Q[i + 1], Q[i]
      for _, v in ipairs({ a, b, c, a, c, d }) do verts[#verts + 1] = { v[1], v[2], 0, 0, col[1], col[2], col[3], v[3] } end
    end
  end
  band(r0, r1)
  band(r1, r2)
  g.push("all")
  g.setDepthMode("always", false)
  g.origin()
  local mesh = M._fogMesh
  if not mesh or mesh:getVertexCount() ~= #verts then mesh = g.newMesh(#verts, "triangles", "stream"); M._fogMesh = mesh end
  mesh:setVertices(verts)
  g.setColor(1, 1, 1, 1)
  g.draw(mesh)
  -- drifting banks over it (soft bands that move with the clock)
  for i = 1, 5 do
    local y = (vh * (i / 6) + math.sin(fg.t * 0.3 + i) * 20)
    local x = ((fg.t * (8 + i * 3) + i * 137) % (vw + 400)) - 200
    -- postgame12: each bank a soft gradient (a fan mesh: opaque centre, clear rim) - hard-edged / nested ellipses read as stripes up close
    if not M._bankMesh then
      local bv = { { 0, 0, 0, 0, 1, 1, 1, 1 } }
      for q = 0, 32 do local t = q / 32 * 2 * math.pi; bv[#bv + 1] = { cos(t), sin(t), 0, 0, 1, 1, 1, 0 } end
      M._bankMesh = g.newMesh(bv, "fan", "static")
    end
    g.setColor(col[1] + 0.04, col[2] + 0.04, col[3] + 0.04, 0.22 * fg.a)
    g.draw(M._bankMesh, ox + x, oy + y, 0, vw * 0.42, vh * 0.1)
  end
  g.pop()
end

-- round 9: the darkness with holes (Wes's circle + lantern pools): soft edges 0.75..1.2 of each radius
M.DARK_GLSL = [[
uniform vec3 holes[16];
uniform int n;
vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
  float a = 0.985;
  for (int i = 0; i < 16; i++) {
    if (i >= n) break;
    float d = distance(sc, holes[i].xy) / max(1.0, holes[i].z);
    a = min(a, 0.985 * smoothstep(0.75, 1.2, d));
  }
  return vec4(0.0, 0.0, 0.0, a * c.a);
}
]]
function M.darkShader()
  if M._darkShader == nil then
    local ok, sh = pcall(love.graphics.newShader, M.DARK_GLSL)
    M._darkShader = ok and sh or false
    if not ok then log("dark shader: " .. tostring(sh)) end
  end
  return M._darkShader or nil
end

-- FLASH in a dark room (asked once on arrival, again with A)
function M.offerFlash(session, f, st)
  local dk = st.dark
  if not dk or dk.lit then return end
  local content = session.watcher.content
  session.runner:start("hm.use_dark", { interactive = true, fn = function(p)
    local hm = Core.forObstacle(content, "dark")
    local hmTitle = hm and hmTitleOf(content, hm) or "FLASH"
    local u = hm and M.canUse(session, f, hm.id) or { ok = false }
    p.say("hm.dark_look")
    if not u.ok then local RC = require("src.colosseum.plus.ranger.RangerCall"); if RC.offerLight(session, f, st, p, u, hmTitle) then return end; if hm then needsLine(p, u, hmTitle, hm.badge) end; RC.hintLight(session, f, p); return end -- ranger3: the RANGER CALL LIGHT when no party POKeMON can FLASH
    local mon = tostring(u.member.name)
    if not p.yesno("hm.dark_ask", { move = hmTitle, mon = mon }) then return end
    p.say("hm.used", { mon = mon, move = hmTitle })
    local pl = f.player
    Anim.start(f, u.member, { pl.x, pl.y, pl.z }, "flash")
    p.wait(Anim.HIT_AT)
    dk.lit = true
    dk.rTo = dk.flash
    M.stats.flashes = M.stats.flashes + 1
    log("FLASH: room lit")
    p.wait(Anim.DURATION - Anim.HIT_AT)
    p.say("hm.flash_on")
  end })
end

-- ---- drawing -----------------------------------------------------------------------------------
-- the darkness of a dark room into the 3D canvas (vw x vh) - HmGround.draw3d
function M.drawDark(f, vp, vw, vh, ox, oy)
  ox, oy = ox or 0, oy or 0
  local st = M.state
  local dk = st and st.f == f and st.dark
  if not dk then return end
  local p = f.player
  local g = love.graphics
  if not vp then return end
  local sx, sy = Anim.project(vp, p.x, p.y + 9, p.z, vw, vh)
  local r = vw
  if sx then
    local yaw = f.camYaw or 0
    local ex, ey = Anim.project(vp, p.x + cos(yaw) * dk.r, p.y + 9, p.z - sin(yaw) * dk.r, vw, vh)
    if ex then r = math.max(6, sqrt((ex - sx) ^ 2 + (ey - sy) ^ 2)) end
  else sx, sy = vw / 2, vh / 2 end
  sx, sy = sx + ox, sy + oy
  dk.screen = { sx, sy, r }
  -- round 9: lantern pools - every lit circle is a hole in the darkness (a small shader over the view)
  if dk.pools and not dk.lit then
    local holes = { { sx, sy, r } }
    for _, q in ipairs(dk.pools) do
      if q.a > 0.02 then
        local qx, qy = Anim.project(vp, q.x, q.y + 4, q.z, vw, vh)
        local yaw = f.camYaw or 0
        local ex, ey = Anim.project(vp, q.x + cos(yaw) * q.r, q.y + 4, q.z - sin(yaw) * q.r, vw, vh)
        if qx and ex then holes[#holes + 1] = { qx + ox, qy + oy, math.max(4, sqrt((ex - qx) ^ 2 + (ey - qy) ^ 2)) * q.a } end
      end
    end
    if #holes > 16 then for i = #holes, 17, -1 do holes[i] = nil end end
    local okS, sh = pcall(M.darkShader)
    if okS and sh then
      local flat = {}
      for i = 1, 16 do local h = holes[i] or { -1e4, -1e4, 1 }; flat[i] = { h[1], h[2], h[3] } end
      sh:send("holes", unpack(flat))
      sh:send("n", #holes)
      g.push("all")
      g.setDepthMode("always", false)
      g.origin()
      g.setShader(sh)
      g.setColor(1, 1, 1, 1)
      g.rectangle("fill", ox, oy, vw, vh)
      g.setShader()
      g.pop()
      dk.holes = #holes
      return
    end
  end
  local N = 48
  local verts = {}
  local outer = (vw + vh) * 2
  local function ring(rr, a)
    local out = {}
    for i = 0, N do local t = i / N * 2 * math.pi; out[#out + 1] = { sx + cos(t) * rr, sy + sin(t) * rr, a } end
    return out
  end
  local r0, r1, r2 = ring(r * 0.75, 0), ring(r * 1.2, 0.985), ring(outer, 1)
  local function band(A, B)
    for i = 1, N do
      local a, b, c, d = A[i], A[i + 1], B[i + 1], B[i]
      for _, v in ipairs({ a, b, c, a, c, d }) do verts[#verts + 1] = { v[1], v[2], 0, 0, 0, 0, 0, v[3] } end
    end
  end
  band(r0, r1)
  band(r1, r2)
  g.push("all")
  g.setDepthMode("always", false)
  g.origin()
  local mesh = M._darkMesh
  if not mesh or mesh:getVertexCount() ~= #verts then mesh = g.newMesh(#verts, "triangles", "stream"); M._darkMesh = mesh end
  mesh:setVertices(verts)
  g.setColor(1, 1, 1, 1)
  g.draw(mesh)
  g.pop()
end

-- over the field (PlusField:draw): the effect in disc rooms, a STRENGTH chip
function M.draw(session, f, L)
  Anim.draw2d(f, L)
  local st = M.state
  if not (st and st.f == f) or f.battle then return end
  if st.strength or (st.dark and st.dark.lit) or (st.fog and st.fog.cleared) then
    local g = love.graphics
    local fnt = f:font(13 * L.u)
    g.setFont(fnt)
    local label = st.strength and "STRENGTH" or ((st.dark and st.dark.lit) and "FLASH" or "DEFOG")
    local w = fnt:getWidth(label) + 16 * L.u
    local x, y = L.view.x + 10 * L.u, L.view.y + L.view.h - fnt:getHeight() - 22 * L.u
    g.setColor(0.08, 0.06, 0.04, 0.7)
    g.rectangle("fill", x, y, w, fnt:getHeight() + 6 * L.u, 4, 4)
    g.setColor(1, 0.86, 0.5, 1)
    g.print(label, x + 8 * L.u, y + 3 * L.u)
    g.setColor(1, 1, 1, 1)
  end
end

return M
