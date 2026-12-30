-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SCENES round 1: THE SHOT-BASED SCENE CAMERA (user bug 2026-12-19: "the newly added cutscenes seem to all
-- orbit around the players normal camera sometimes pointing at nothing").
--
-- The game's own field scenes place their camera as an EYE + a TARGET (field/FieldCutscene's script camera); this module
-- picks both from a SUBJECT - the thing the line talks about - instead of orbiting Wes:
--   * a subject is a person or a prop of the room (its live actor: any + npc / prop id), any entity of the room's data with
--     an id (obstacles, triggers, doors, finds, a road's stops / turn-offs: world copies through the road frame), "player"
--     (Wes), "rui" (the partner), a point { x, y, z } / { x =, z =, y? , road = true }, or a LIST of them (a frame that
--     keeps them all in view);
--   * a shot = a subject + a FRAMING preset (wide / medium / close / two / ots / high / low), a bearing (`from`, degrees:
--     0 = the eye south of the subject, the side the field camera looks from), easing over `secs`, a `hold`, a push-in
--     (`push` = the distance factor at the end) or a reveal pan (`pan` = a second subject the camera glides on to);
--   * every eye is GUARDED: the line from the subject to the eye is marched against the room's geometry (polish/
--     PolishCamGuard over hm/HmGround rooms, lava/LavaCam's shells, ocean/OceanField's crater, the disc room's own
--     triangles through field/CamWalls, a road's terrain) and pulled in before the first solid point; a bearing that
--     leaves less than half the distance is swapped for the clearest of a few others;
--   * a shot whose subject does not resolve falls back to Wes + the nearest subject of the room (never empty space);
--   * a LEGACY shot (an eye / at pair without a subject) is checked too: its target snaps to the room's nearest subject
--     within SNAP_R, else the fallback frames Wes + the nearest subject from the same side;
--   * a line spoken by a named person while a scene camera is on gets an automatic SPEAKER shot when that person is
--     not already in view (the quest's `speakers[id].npc`, else an npc id ending in "_<id>"; "rui" = the partner).
-- Moves run on DEOXYS r2's plus/space/SpaceScene (p.sceneCam / p.scenePath / sceneEnd / bars / title / shake): this
-- module only decides WHERE the camera stands and looks.
--
-- Script api (one "-- scenes1" line in PlusScript, after SpaceScene's):
--   p.shot(spec)                    -> info | nil    move the scene camera to a shot (waits secs + hold unless wait = false)
--   p.scenePlay(flag, shots, opts)  -> played        a whole scene: lock, bars, (title), shots with lines / "!" / shakes,
--                                                     the camera back, unlock; once per save when `flag` is given
--   p.sceneSubject(spec)            -> x, y, z | nil where a subject is now
--   p.sceneCam / p.scenePath        (wrapped) a shot table may carry `on` (+ frame / from / ...): then it is a subject
--                                    shot; a bare eye / at is validated (snap / fallback) and guarded
-- Engine side: M.tick (one "-- scenes1" line in PlusBoot's update: SpaceScene's camera stepped in EVERY room - roads and
-- disc rooms had no tick before), the bars / title / skip hint drawn under the text box (FieldCutscene:drawOverlay,
-- wrapped once at run time), M.holds(f) (one "-- scenes1" line in road/RoadPatch: a scene stops the bike and its camera
-- takes the view), M.keypressed / M.gamepadpressed (START held = skip, for scenes that offer it).
-- Pure where it can be (M.shotFor / M.resolve take a plain field table; tests build them by hand). Original code.

local M = {}
M.stats = { shots = 0, legacy = 0, snapped = 0, fallbacks = 0, guarded = 0, rebearings = 0, speakers = 0, scenes = 0, skips = 0, ticks = 0 }
M.KEEP_R = 110        -- a legacy target this near a subject (xz) already frames it: kept (guarded)
M.SNAP_R = 260        -- farther, up to this: the target snaps onto that subject (the author's eye kept)
M.FAR_R = 260         -- farther than this from every subject: empty space -> the fallback (Wes + the nearest subject)
M.SKIP_HOLD = 0.6     -- seconds START is held to skip a skippable scene
M.SOUTH_REACH = 170   -- how far past an assembled room's open south edge an eye may stand
M.ROAD_WALL_H = 70    -- a road's collision circles (buildings, rocks) count as solid this high over the ground
M.ROAD_BLD_R = 46     -- a road kit building's reach (its `r` when it has none)
M.OCEAN_ELEV = 45     -- the lowest scene camera elevation (deg) in an underwater crater room
M.FALL_THICK = 8      -- scenes2: a lavafall sheet's half thickness for the guard (u)
M.RUI_NEAR = 160      -- scenes2: Rui gets a speaker shot only this near Wes
M.SPEAKER_REACH = 280 -- scenes2: any speaker farther than this from Wes gets no automatic shot
M.SHUTTER_H = 80      -- scenes2: a deep lab shutter's height for the guard (u, when its record has none)
M.EASE_K, M.EASE_MIN = 9, 120 -- scenes2: an orbit step turned shot stands at most max(EASE_MIN, subject size x EASE_K) away
M.SPEAKER_CONE = math.cos(math.rad(19))
M.SPEAKER_FAR = 340
M.MON5 = not (os and os.getenv and os.getenv("CPCANIM5") == "0") -- cpcanim5: captives framed by their own size
M.frame = 0

local sqrt, sin, cos, atan2, min, max, abs, rad, deg, pi = math.sqrt, math.sin, math.cos, math.atan2, math.min, math.max, math.abs, math.rad, math.deg, math.pi

-- framing presets: distance = clamp(size * k, lo, hi), elevation (deg); `size` = the subject's radius (a group's spread)
M.PRESETS = {
  wide = { k = 7, lo = 230, hi = 760, elev = 30 },
  establishing = { k = 7, lo = 230, hi = 760, elev = 30 },
  medium = { k = 4, lo = 95, hi = 340, elev = 18 },
  close = { k = 2.4, lo = 46, hi = 120, elev = 9 },
  two = { k = 2.2, lo = 70, hi = 300, elev = 15 },
  high = { k = 4.5, lo = 170, hi = 620, elev = 56 },
  low = { k = 3, lo = 70, hi = 260, elev = 5 },
  ots = { k = 1, lo = 0, hi = 0, elev = 12 },
}

-- ---- subjects -----------------------------------------------------------------------------------------------------
local function session() local PB = package.loaded["src.colosseum.plus.PlusBoot"]; return M.session or (PB and PB.session) end
local function roadState(f) local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; local st = RP and RP.state; if st and st.f == f and st.frame then return st end end
M.roadState = roadState

local function floorY(f, x, z, y0)
  local st = roadState(f)
  if st and st.coll and st.coll.sample then local ok, y = pcall(st.coll.sample, st.coll, x, z); if ok and y then return y end end
  local c = f and f.coll
  if c and c.floorAt then
    local ok, y = pcall(c.floorAt, c, x, z, (y0 or 0) + 120, 400)
    if ok and y then return y end
  end
  return y0 or 0
end
M.floorY = floorY

-- the entity set on screen (world copies on a road; an overlay in a disc room)
local function roomSet(f)
  if M.setOverride then return M.setOverride end
  local s = session()
  if s and s.field and s.field.roomSet then local ok, set = pcall(s.field.roomSet, s.field, f); if ok and set then return set end end
  return f and f.rec and f.rec.plusRoom or nil
end

local LISTS = { "npcs", "props", "obstacles", "triggers", "doors", "finds", "zones" }
-- every entity with an id and a place: id -> { x, y, z, r, h, kind }
function M.entities(f)
  local set = roomSet(f)
  local key = set
  if M._ents and M._ents.key == key and M._ents.f == f then return M._ents.list end
  local list = {}
  local function add(e, kind, conv)
    if type(e) ~= "table" or type(e.id) ~= "string" or type(e.x) ~= "number" or type(e.z) ~= "number" then return end
    if e.id:match("^l%d+_%d+$") then return end -- (generated ground dressing - shrubs, pebbles - is no subject)
    local x, z = e.x, e.z
    if conv then x, z = conv(x, z) end
    local r = e.r or (e.w and max(e.w, e.d or e.w) / 2) or (e.scale and 10 * e.scale) or 10
    local mon = M.MON5 and e.species and e.mh -- cpcanim5: a captive's record says how tall it stands (mh): it was framed like a person (r 10, its feet)
    if mon then r = e.r or mon / 2 end
    list[e.id] = list[e.id] or { x = x, y = e.y, z = z, r = min(r, 400), h = e.h or mon or nil, mon = mon or nil, kind = kind, id = e.id, title = e.title } -- cpcanim5: h, mon
  end
  if type(set) == "table" then
    for _, l in ipairs(LISTS) do for _, e in ipairs(rawget(set, l) or set[l] or {}) do add(e, l) end end
    -- a road's stops / pools (road units -> world)
    local def = f and f.rec and f.rec.plusRoom
    local st = roadState(f)
    local seg = def and def.segment
    if st and type(seg) == "table" then
      local conv = function(x, z) return st.frame:toWorld(x, z) end
      for _, e in ipairs(seg.stops or {}) do add(e, "stop", conv) end
      for _, e in ipairs(seg.pools or {}) do add(e, "pool", conv) end
      for _, e in ipairs(seg.landmarks or {}) do add(e, "landmark", conv) end
    end
    -- the room's own features (look / lava / ocean / space / umbral records: captives, coils, rigs, cages, lifts ...):
    -- by id, and every array member with a place as "<list>:<n>" (e.g. "coils:1", "captives:1"); a road's are in road
    -- units (only its stops / pools above)
    if def and not st then
      local seen = {}
      local function scan(t, depth)
        if depth > 3 or seen[t] then return end
        seen[t] = true
        for k, v in pairs(t) do
          if type(v) == "table" and not seen[v] and k ~= "ground" and k ~= "segment" and k ~= "decals" and k ~= "dress" then
            local isList = false
            for i, e in ipairs(v) do
              if type(e) == "table" and type(e.x) == "number" and type(e.z) == "number" then
                isList = true
                if type(k) == "string" and not list[k .. ":" .. i] then
                  add({ id = k .. ":" .. i, x = e.x, y = e.y, z = e.z, r = e.r or (e.mh and e.mh / 2), h = e.h or e.mh, title = e.title }, "feature")
                end
                if type(e.id) == "string" and not list[e.id] then add(e, "feature") end
              end
            end
            if not isList and type(k) == "string" and type(v.x) == "number" and type(v.z) == "number" and not list[k] then
              add({ id = k, x = v.x, y = v.y, z = v.z, r = v.r, h = v.h, title = v.title }, "feature") -- (one named record: the rocket, the cage, the rig)
            end
            if not isList and (depth == 0 or type(k) == "string") then scan(v, depth + 1) end
          end
        end
      end
      for _, l in ipairs(LISTS) do seen[def[l] or {}] = true end
      scan(def, 0)
    end
  end
  M._ents = { key = key, f = f, list = list }
  return list
end

local function actorById(f, id)
  local s = session()
  local ix = s and s.field and s.field.npcIndex
  local a = ix and ix[id]
  if a then return a end
  for _, n in ipairs(f and f.npcs or {}) do if n.plusId == id then return n end end
  return nil
end

-- one subject -> { x, y (aim height), z, r } or nil
local function one(f, spec)
  if spec == nil then return nil end
  local t = type(spec)
  if t == "string" then
    local id = spec:gsub("^npc:", ""):gsub("^prop:", ""):gsub("^door:", ""):gsub("^obstacle:", ""):gsub("^trigger:", "")
    if spec == "player" or spec == "wes" then
      local p = f and f.player
      if not p then return nil end
      return { x = p.x, y = (p.y or 0) + 13, z = p.z, r = 9, id = "player", person = true }
    end
    if spec == "rui" or spec == "partner" then
      local a = f and f.partner
      if a and a.x then return { x = a.x, y = (a.y or 0) + 12, z = a.z, r = 8, id = "rui", person = true } end
      return nil
    end
    local a = actorById(f, id)
    if a and a.x then
      local person = a.plusKind == "npcs"
      local e = a.plus or {}
      local h = e.h or (person and 16) or ((e.scale or 1) * 16)
      local r = person and 9 or max(8, (e.r or (e.scale or 1) * 12))
      return { x = a.x, y = (a.y or 0) + min(40, h * 0.62), z = a.z, r = r, id = id, person = person }
    end
    local ents = M.entities(f)
    local e = ents[id]
    if e then
      local y0 = e.y
      if e.kind == "stop" or e.kind == "pool" or e.kind == "landmark" or y0 == nil then y0 = floorY(f, e.x, e.z, e.y or (f and f.player and f.player.y) or 0) end
      local h = e.h or (e.kind == "stop" and 30) or 14
      if e.mon then return { x = e.x, y = y0 + 0.5 * h, z = e.z, r = max(8, e.r or 10), id = id, kind = e.kind } end -- cpcanim5: on the middle of its body
      return { x = e.x, y = y0 + min(40, max(6, h * 0.55)), z = e.z, r = max(8, e.r or 10), id = id, kind = e.kind }
    end
    return nil
  end
  if t == "table" then
    local x, y, z = spec.x or spec[1], spec.y or spec[2], spec.z or spec[3]
    if type(x) == "number" and type(z) == "number" and #spec ~= 2 then
      if spec.road then local st = roadState(f); if st then x, z = st.frame:toWorld(x, z) end; y = nil end
      if y == nil then y = floorY(f, x, z, f and f.player and f.player.y or 0) + (spec.h or 12) end
      return { x = x, y = y, z = z, r = spec.r or 12, id = spec.id or "point", point = true }
    end
  end
  return nil
end

-- a subject (or a list) -> { x, y, z, r, list = { ... } } or nil
function M.resolve(f, spec)
  if type(spec) == "table" and spec[1] ~= nil and type(spec[1]) ~= "number" then
    local L = {}
    for _, s in ipairs(spec) do local o = one(f, s); if o then L[#L + 1] = o end end
    if #L == 0 then return nil end
    if #L == 1 then return L[1] end
    local cx, cy, cz = 0, 0, 0
    for _, o in ipairs(L) do cx, cy, cz = cx + o.x, cy + o.y, cz + o.z end
    cx, cy, cz = cx / #L, cy / #L, cz / #L
    -- (members on different tiers: the mean height can sit inside the step between them - aim over the ground there)
    local gy = floorY(f, cx, cz, cy + 60)
    if gy and cy < gy + 10 then cy = gy + 10 end
    local R = 0
    for _, o in ipairs(L) do R = max(R, sqrt((o.x - cx) ^ 2 + (o.z - cz) ^ 2) + o.r * 0.6) end
    return { x = cx, y = cy, z = cz, r = max(10, R), list = L, id = L[1].id .. "+" .. #L - 1 }
  end
  return one(f, spec)
end
function M.subject(f, spec) local s = M.resolve(f, spec); if s then return s.x, s.y, s.z end end

-- the nearest subject to (x, z): live + actors first (people count double), then the room's entities
function M.nearest(f, x, z, opts)
  opts = opts or {}
  local best, bd
  local function try(id, sx, sz, w)
    if opts.skip and opts.skip[id] then return end
    local d = sqrt((sx - x) ^ 2 + (sz - z) ^ 2) / (w or 1)
    if not bd or d < bd then best, bd = id, d end
  end
  for _, a in ipairs(f and f.npcs or {}) do
    if a.plusId and not a.hidden and a.x and not tostring(a.plusId):match("^l%d+_%d+$") then try(a.plusId, a.x, a.z, a.plusKind == "npcs" and 1.6 or 1) end
  end
  for id, e in pairs(M.entities(f)) do if e.kind ~= "zones" and e.kind ~= "triggers" then try(id, e.x, e.z, 0.9) end end
  return best, bd
end

-- ---- the geometry guard -----------------------------------------------------------------------------------------
local function ctx(f)
  local c = { f = f }
  local okG, G = pcall(require, "src.colosseum.plus.polish.PolishCamGuard")
  if okG then c.def = G.roomOf(f); c.G = G end
  local room = f and f.rec and f.rec.plusRoom
  c.room = room
  if room and ((room.look and room.look.cave) or room._lavaRock) then local ok, L = pcall(require, "src.colosseum.plus.lava.LavaCam"); if ok then c.lava = L end end
  if room and room.ocean and room.ocean._grid then local ok, O = pcall(require, "src.colosseum.plus.ocean.OceanField"); if ok then c.ocean = O end end
  c.road = roadState(f)
  -- a road's kit buildings (huts, outposts: the room's `buildings`, road units) as solid round blocks for the guard
  -- (and its + props near the subject: crates, carts, sheds placed as pieces - solid ones only)
  if c.road then
    c.blds = c.blds or {}
    for _, a in ipairs(f.npcs or {}) do
      local e = a.plus
      if a.plusKind == "props" and e and e.solid ~= false and a.x then c.blds[#c.blds + 1] = { x = a.x, z = a.z, r = 8 + 12 * (e.scale or 1) } end
    end
  end
  if c.road and room and type(room.buildings) == "table" then
    local fr = c.road.frame
    c.blds = c.blds or {}
    for _, b in ipairs(room.buildings) do
      if type(b.x) == "number" and type(b.z) == "number" then
        local wx, wz = fr:toWorld(b.x, b.z)
        c.blds[#c.blds + 1] = { x = wx, z = wz, r = b.r or M.ROAD_BLD_R }
      end
    end
  end
  if not room and f and f.occ then c.occ = f.occ end
  -- scenes2: a room's LAVAFALLS / falling sheets (town/TownFx `fx.falls`: { x0, x1, z, y0, y1, face, reach }) hide what
  -- stands behind them (LQ04's KESSIT behind the rig's curtain): a slab the eye's line may not cross
  if room and type(room.fx) == "table" and type(room.fx.falls) == "table" and #room.fx.falls > 0 then c.falls = room.fx.falls end
  -- scenes2: a deep lab's STEEL SHUTTERS / vault door (deeplab/DeepField `deep.shutters`) while shut: solid slabs (LQ12's
  -- BRASK reveal put its second eye inside shutter C)
  if room and type(room.deep) == "table" and type(room.deep.shutters) == "table" then
    local s = session()
    local store = s and s.store
    for _, sh in ipairs(room.deep.shutters) do
      local open = false
      local cond = sh.open
      if type(cond) == "table" and cond.flag and store and store.flag then
        local ok, v = pcall(store.flag, store, cond.flag)
        v = ok and v or false
        if cond.is == nil then open = v and true or false else open = (v == cond.is) end
      end
      if not open and type(sh.x0) == "number" then c.slabs = c.slabs or {}; c.slabs[#c.slabs + 1] = sh end
    end
  end
  return c
end
M.ctx = ctx

local function solidAt(c, x, y, z)
  if c.def and c.G.solidAt(c.def, x, y, z, 1.5) then return true end
  if c.slabs then
    for _, sh in ipairs(c.slabs) do
      if x >= math.min(sh.x0, sh.x1) - 2 and x <= math.max(sh.x0, sh.x1) + 2 and z >= math.min(sh.z0, sh.z1) - 2 and z <= math.max(sh.z0, sh.z1) + 2
        and y <= (sh.h or M.SHUTTER_H) then return true end
    end
  end
  if c.falls then
    for _, fl in ipairs(c.falls) do
      local x0, x1, fz = fl[1], fl[2], fl[3]
      local y0, y1 = math.min(fl[4] or 0, fl[5] or 0), math.max(fl[4] or 0, fl[5] or 0)
      if type(x0) == "number" and type(x1) == "number" and type(fz) == "number" and x >= math.min(x0, x1) and x <= math.max(x0, x1)
        and abs(z - fz) <= M.FALL_THICK and y >= y0 - 4 and y <= y1 + 6 then return true end
    end
  end
  if c.lava and c.lava.solid(c.room, x, y, z) then return true end
  if c.ocean and c.ocean.solid(c.room, x, y, z) then return true end
  if c.road then
    local ok, h = pcall(c.road.coll.sample, c.road.coll, x, z)
    if ok and h and y < h + 6 then return true end
    -- the road's buildings / big props (TerrainCollision circles, no height: solid up to ROAD_WALL_H over the ground)
    if ok and h and y < h + M.ROAD_WALL_H then
      for _, q in ipairs(c.blds or {}) do if (x - q.x) ^ 2 + (z - q.z) ^ 2 < q.r * q.r then return true end end
      local co = c.road.coll
      local okG, gr = pcall(co.circleGrid, co)
      local TC = package.loaded["src.colosseum.plus.road.TerrainCollision"]
      local function hit(list) for i = 1, #(list or {}) do local q = list[i]; if (x - q.x) ^ 2 + (z - q.z) ^ 2 < (q.r + 2) ^ 2 then return true end end end
      if okG and gr and TC and TC.CELL then
        if hit(gr.b[math.floor(x / TC.CELL) * 65536 + math.floor(z / TC.CELL)]) or hit(gr.big) then return true end
      elseif hit(co.circles) then return true end
    end
  end
  return false
end
M.solidAt = solidAt

-- the farthest clear distance (<= dist) from the target along (yaw, elev): PolishCamGuard's rule (a hit counts only
-- after a clear sample - a subject standing against a wall is not "inside")
function M.clearDist(c, at, yaw, elev, dist)
  local ce = cos(elev)
  local dx, dy, dz = sin(yaw) * ce, sin(elev), cos(yaw) * ce
  if c.occ then
    local ok, t = pcall(require("src.colosseum.field.CamWalls").firstHit, c.occ, at[1], at[2], at[3], at[1] + dx * dist, at[2] + dy * dist, at[3] + dz * dist, "on")
    if ok and t then dist = max(10, t * dist - 3) end
  end
  local step = max(3, dist / 60)
  local clear = false
  local t = 6
  while t <= dist do
    if solidAt(c, at[1] + dx * t, at[2] + dy * t, at[3] + dz * t) then
      if clear then return max(10, t - step - 4) end
    else clear = true end
    t = t + step
  end
  return dist
end

-- ---- shots ------------------------------------------------------------------------------------------------------
local function wrapA(a) return (a + pi) % (2 * pi) - pi end

-- spec -> eye, at, info (pure over f). spec: on, with, frame, from (deg), elev (deg), dist, eye (a legacy hint)
function M.shotFor(f, spec)
  spec = spec or {}
  local info = { spec = spec }
  local subj = spec.on ~= nil and M.resolve(f, spec.with and { spec.on, spec.with } or spec.on) or nil
  if not subj and spec.on ~= nil then info.missing = spec.on end
  if not subj then
    -- the fallback: Wes + the nearest subject of the room (never empty space)
    local p = f and f.player
    local px, pz = p and p.x or 0, p and p.z or 0
    local near = M.nearest(f, px, pz, { skip = { player = true } })
    subj = M.resolve(f, near and { "player", near } or "player")
    info.fallback = true
    M.stats.fallbacks = M.stats.fallbacks + 1
    if not subj then return nil, nil, info end
  end
  info.subject = subj
  local frame = spec.frame or (subj.list and ((subj.r or 10) > 120 and "wide" or "two")) or (((subj.r or 10) > 40) and "wide") or "medium"
  local P = M.PRESETS[frame] or M.PRESETS.medium
  info.frame = frame
  local at = { subj.x, subj.y, subj.z }
  local yaw
  if spec.from then yaw = rad(spec.from)
  elseif spec.eye then yaw = atan2(spec.eye[1] - at[1], spec.eye[3] - at[3])
  else
    local p = f and f.player
    local d = p and sqrt((p.x - at[1]) ^ 2 + (p.z - at[3]) ^ 2) or 0
    if p and subj.id ~= "player" and d > 20 and d < 600 then yaw = wrapA(atan2(p.x - at[1], p.z - at[3])) * 0.5 else yaw = 0 end
  end
  local elev = rad(spec.elev or P.elev)
  local dist = spec.dist or min(P.hi, max(P.lo, (subj.r or 10) * P.k))
  if frame == "ots" then
    -- over the shoulder: behind `with` (default Wes), looking at `on`
    local s1 = M.resolve(f, spec.on) or subj
    local s2 = M.resolve(f, spec.with or "player")
    if s2 and s1 then
      local vx, vz = s2.x - s1.x, s2.z - s1.z
      local L = max(1, sqrt(vx * vx + vz * vz))
      vx, vz = vx / L, vz / L
      local eye = { s2.x + vx * 26 - vz * 10, s2.y + 10, s2.z + vz * 26 + vx * 10 }
      at = { s1.x, s1.y, s1.z }
      yaw = atan2(eye[1] - at[1], eye[3] - at[3])
      dist = sqrt((eye[1] - at[1]) ^ 2 + (eye[3] - at[3]) ^ 2)
      elev = atan2(eye[2] - at[2], dist)
      dist = sqrt(dist * dist + (eye[2] - at[2]) ^ 2)
    end
  end
  if spec.eye and spec.keepDist then dist = sqrt((spec.eye[1] - at[1]) ^ 2 + (spec.eye[2] - at[2]) ^ 2 + (spec.eye[3] - at[3]) ^ 2) end
  -- the guard: pull in; a bearing that keeps less than half the distance -> the clearest of a few others
  local c = ctx(f)
  -- an underwater crater room (ocean/OceanField): its solid test knows the tiers, not every overhang - look down from
  -- at least OCEAN_ELEV, over the rock lips (the frames that worked there all did)
  if c.ocean and frame ~= "ots" and elev < rad(M.OCEAN_ELEV) then elev = rad(M.OCEAN_ELEV) end
  local d = M.clearDist(c, at, yaw, elev, dist)
  if d < dist * 0.5 and not spec.fixed then
    local bestY, bestD = yaw, d
    for _, off in ipairs({ 35, -35, 70, -70, 110, -110, 150, -150, 180 }) do -- (scenes2: + the far side, a subject right behind a wall)
      local y2 = yaw + rad(off)
      local d2 = M.clearDist(c, at, y2, elev, dist)
      -- scenes2: in a disc room an eye must stand over the room's own floor (E3's yard: the far side was the void past
      -- its rim)
      if c.occ and f and f.coll and f.coll.floorAt then
        local ce2 = cos(elev)
        local ok, fy = pcall(f.coll.floorAt, f.coll, at[1] + sin(y2) * ce2 * d2, at[3] + cos(y2) * ce2 * d2, at[2] + 200, 600)
        if not (ok and fy) then d2 = -1 end
      end
      if d2 > bestD + 4 then bestY, bestD = y2, d2 end
      if d2 >= dist * 0.95 then break end
    end
    if bestY ~= yaw then M.stats.rebearings = M.stats.rebearings + 1 end
    yaw, d = bestY, bestD
  end
  -- scenes2: a shaped cave (ocean/OceanShape's tiers: the choir's caves, the trench) - an eye standing over solid ROCK
  -- looks down past a rock mass that fills the shot (OceanField.solid knows the faces only up to their height); swing to
  -- the nearest bearing whose eye stands over the open floor, still clear
  local grid = c.ocean and c.room and c.room.ocean and c.room.ocean._grid
  if grid and not spec.fixed and frame ~= "ots" then
    local Sh = package.loaded["src.colosseum.plus.ocean.OceanShape"]
    local faceH = ((c.room.ocean.shape or {}).face or {}).h or 160
    -- rock cells under the eye's line (past the subject's own cell) while the line is lower than the rock's face
    local function rock(y2, d2)
      local ce2, se2 = cos(elev), sin(elev)
      local n = 0
      local t = 14
      while t <= d2 do
        local x, z, y = at[1] + sin(y2) * ce2 * t, at[3] + cos(y2) * ce2 * t, at[2] + se2 * t
        if y < faceH + 10 and Sh.tierAt(grid, x, z) == nil then n = n + 1 end
        t = t + 8
      end
      if Sh.tierAt(grid, at[1] + sin(y2) * ce2 * d2, at[3] + cos(y2) * ce2 * d2) == nil then n = n + 2 end -- (the eye over rock)
      return n
    end
    if Sh and rock(yaw, d) > 0 then
      local bestY, bestN, bestD = yaw, rock(yaw, d), d
      for _, off in ipairs({ 30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180 }) do
        local y2 = yaw + rad(off)
        local d2 = M.clearDist(c, at, y2, elev, dist)
        if d2 >= d * 0.8 then
          local n = rock(y2, d2)
          if n < bestN then bestY, bestN, bestD = y2, n, d2 end
          if n == 0 then break end
        end
      end
      if bestY ~= yaw then yaw, d = bestY, bestD; info.overOpen = true; M.stats.overOpen = (M.stats.overOpen or 0) + 1 end
    end
  end
  -- an assembled + room: the eye stays over the room (its open south side: a camera's reach past the edge, as the
  -- field camera stands) - never out in the void past its rim
  local g = c.def
  if g and g.x0 and g.z1 then
    local ce0 = cos(elev)
    for _ = 1, 24 do
      local ex, ez = at[1] + sin(yaw) * ce0 * d, at[3] + cos(yaw) * ce0 * d
      if ex >= g.x0 - 30 and ex <= g.x1 + 30 and ez >= g.z0 + 10 and ez <= g.z1 + M.SOUTH_REACH then break end
      d = d * 0.9
      info.clamped = true
    end
  end
  if d < dist - 0.5 then info.guarded = dist - d; M.stats.guarded = M.stats.guarded + 1 end
  dist = d
  local ce = cos(elev)
  local eye = { at[1] + sin(yaw) * ce * dist, at[2] + sin(elev) * dist, at[3] + cos(yaw) * ce * dist }
  -- never under the floor at the eye
  local fy = floorY(f, eye[1], eye[3], at[2])
  if fy and eye[2] < fy + 5 and not c.def then eye[2] = fy + 5 end
  info.yaw, info.elev, info.dist = yaw, elev, dist
  M.stats.shots = M.stats.shots + 1
  return eye, at, info
end

-- a legacy eye / at pair -> a validated pair (its target snapped onto the nearest subject, or the fallback)
function M.legacy(f, eye, at)
  M.stats.legacy = M.stats.legacy + 1
  if not (eye and at) then return M.shotFor(f, {}) end
  local id, d = M.nearest(f, at[1], at[3])
  if id and d and d > M.KEEP_R and d <= M.SNAP_R then
    local s = M.resolve(f, id)
    if s then
      M.stats.snapped = M.stats.snapped + 1
      -- keep the author's eye; the target moves onto the subject (a shot that framed it already barely changes)
      local nat = { s.x, s.y, s.z }
      local yaw = atan2(eye[1] - nat[1], eye[3] - nat[3])
      local hz = sqrt((eye[1] - nat[1]) ^ 2 + (eye[3] - nat[3]) ^ 2)
      local elev = atan2(eye[2] - nat[2], max(1, hz))
      local dist = sqrt(hz * hz + (eye[2] - nat[2]) ^ 2)
      local dd = M.clearDist(ctx(f), nat, yaw, elev, dist)
      if dd < dist * M.LEGACY_KEEP then return M.rebear(f, eye, nat, dist, { snapped = id, subject = s }) end
      local k = dd / max(1, dist)
      return { nat[1] + (eye[1] - nat[1]) * k, nat[2] + (eye[2] - nat[2]) * k, nat[3] + (eye[3] - nat[3]) * k }, nat, { snapped = id, subject = s }
    end
  end
  if not id or (d or 1e9) > M.FAR_R then
    return M.shotFor(f, { eye = eye })
  end
  -- within KEEP_R of a subject: the author's frame stands (it shows its subject), guarded
  local yaw = atan2(eye[1] - at[1], eye[3] - at[3])
  local hz = sqrt((eye[1] - at[1]) ^ 2 + (eye[3] - at[3]) ^ 2)
  local elev = atan2(eye[2] - at[2], max(1, hz))
  local dist = sqrt(hz * hz + (eye[2] - at[2]) ^ 2)
  local dd = M.clearDist(ctx(f), at, yaw, elev, dist)
  if dd < dist * M.LEGACY_KEEP then return M.rebear(f, eye, at, dist, { kept = id }) end
  local k = dd / max(1, dist)
  return { at[1] + (eye[1] - at[1]) * k, at[2] + (eye[2] - at[2]) * k, at[3] + (eye[3] - at[3]) * k }, at, { kept = id }
end

-- scenes2: a legacy eye the guard would pull in to less than LEGACY_KEEP of its distance (E3's scaffold shot ended 30 u
-- off a wall) -> the same target, distance and elevation from the clearest nearby bearing (shotFor's rebearing)
M.LEGACY_KEEP = 0.45
function M.rebear(f, eye, at, dist, info0)
  local e, a, info = M.shotFor(f, { on = { x = at[1], y = at[2], z = at[3], id = "legacy_at" }, eye = eye, keepDist = true,
    elev = deg(atan2(eye[2] - at[2], max(1, sqrt((eye[1] - at[1]) ^ 2 + (eye[3] - at[3]) ^ 2)))) })
  M.stats.rebearLegacy = (M.stats.rebearLegacy or 0) + 1
  info = info or {}
  for k, v in pairs(info0 or {}) do info[k] = v end
  info.rebeared = true
  return e, a, info
end

-- is a point in the view of the scene camera now?
function M.inView(x, y, z)
  local SS = package.loaded["src.colosseum.plus.space.SpaceScene"]
  local cur = SS and SS.cur
  if not cur then return false end
  local e, a = cur.eye, cur.at
  local vx, vy, vz = a[1] - e[1], a[2] - e[2], a[3] - e[3]
  local L = sqrt(vx * vx + vy * vy + vz * vz)
  local tx, ty, tz = x - e[1], y - e[2], z - e[3]
  local T = sqrt(tx * tx + ty * ty + tz * tz)
  if L < 1e-6 or T < 1e-6 then return true end
  return (vx * tx + vy * ty + vz * tz) / (L * T) >= M.SPEAKER_CONE and T <= M.SPEAKER_FAR
end

-- the actor id that speaks for a quest speaker id
function M.speakerSubject(f, content, ns, sp)
  if type(sp) ~= "table" or sp.player then return nil end
  if sp.id == "rui" then return (f and f.partner) and "rui" or nil end
  local cands = {}
  if sp.npc then cands[#cands + 1] = sp.npc end
  if sp.id then cands[#cands + 1] = sp.id; cands[#cands + 1] = tostring(ns) .. "_" .. sp.id end
  for _, id in ipairs(cands) do if actorById(f, id) then return id end end
  if sp.id then
    local suf = "_" .. sp.id
    for _, a in ipairs(f and f.npcs or {}) do
      if a.plusKind == "npcs" and type(a.plusId) == "string" and a.plusId:sub(-#suf) == suf then return a.plusId end
    end
  end
  return nil
end

-- ---- the script side ------------------------------------------------------------------------------------------
function M.script(p, runner, th)
  if M.OFF or not p.sceneCam then return end
  local SS = require("src.colosseum.plus.space.SpaceScene")
  local rawCam0, rawPath0, rawSay = p.sceneCam, p.scenePath, p.say
  -- every camera move counts (M.serial): a line said right after a move was framed by its author (no speaker shot)
  local function rawCam(t) M.serial = (M.serial or 0) + 1; return rawCam0(t) end
  local function rawPath(l, fov) M.serial = (M.serial or 0) + 1; return rawPath0(l, fov) end
  local function F() return SS.f or M.f end
  local function resolveStep(s, first)
    local f = F()
    if not f then return s end
    local eye, at, info
    if s.on ~= nil or s.frame then eye, at, info = M.shotFor(f, s) else eye, at, info = M.legacy(f, s.eye, s.at) end
    if not eye then return s end
    M.last = { eye = eye, at = at, info = info, frame = M.frame }
    return { eye = eye, at = at, secs = s.secs }
  end
  function p.sceneCam(t)
    t = t or {}
    if not (t.eye and t.at) and t.on == nil and not t.frame then return 0 end
    if t.raw then return rawCam({ eye = t.eye, at = t.at, secs = t.secs, fov = t.fov }) end -- (a caller that placed its own subject: SceneTour's road spots)
    local s = resolveStep(t)
    return rawCam({ eye = s.eye, at = s.at, secs = t.secs, fov = t.fov })
  end
  function p.scenePath(list, fov)
    local out = {}
    for i, s in ipairs(list or {}) do out[i] = resolveStep(s, i == 1) end
    return rawPath(out, fov)
  end
  function p.sceneSubject(spec) local f = F(); if f then return M.subject(f, spec) end end
  -- PrologueScene's p.proCam family outside the prologue (its module is loaded only while the prologue runs): P2's road
  -- scenes (the convoy, the lead truck, the relay hut) on a later save - the same target / yaw / pitch / dist, as shots
  if not p.proCam then
    function p.proCam(t)
      local f = F()
      local st = f and roadState(f)
      if not (f and t) then return end
      local x, z = t.x, t.z
      if t.road and st and x and z then x, z = st.frame:toWorld(x, z) end
      local c = f.camTarget or { 0, 0, 0 }
      x, z = x or c[1], z or c[3]
      local y = t.y or (floorY(f, x, z, f.player and f.player.y or 0) + 12)
      local yaw = t.yaw and rad(t.yaw) or ((f.camYaw or 0) + rad(t.dyaw or 0))
      if not p._proScene then p._proScene = true; p.sceneBars(true) end
      M.stats.pro = (M.stats.pro or 0) + 1
      -- (a subject shot on the authored point: same bearing / pitch / distance, but re-bearing round a hut in the way)
      return p.shot({ on = { x = x, y = y, z = z, id = "pro_point" }, from = deg(yaw), elev = t.pitch or 30, dist = t.dist or 120, secs = tonumber(t.secs) or 1.2, wait = false })
    end
    function p.proCamEnd(secs)
      if p._proScene then p._proScene = nil; p.sceneEnd(tonumber(secs) or 0.8); p.wait((tonumber(secs) or 0.8) + 0.05); p.sceneBars(false) end
    end
    function p.proShake(amp, secs) if p._proScene and p.sceneShake then p.sceneShake(tonumber(amp) or 2, tonumber(secs) or 0.6) end end
  end
  -- a shot: spec + push / pan; waits its glide + hold unless wait == false
  function p.shot(spec)
    spec = spec or {}
    local f = F()
    if not f then return nil end
    local secs = spec.secs or 1.4
    local eye, at, info = M.shotFor(f, spec)
    if not eye then return nil end
    M.last = { eye = eye, at = at, info = info, frame = M.frame }
    if spec.pan ~= nil then
      local spec2 = setmetatable({ on = spec.pan, with = spec.panWith }, { __index = spec })
      local e2, a2 = M.shotFor(f, spec2)
      rawPath({ { eye = eye, at = at, secs = spec.cut ~= false and 0 or secs * 0.4 }, { eye = e2 or eye, at = a2 or at, secs = secs } })
    elseif spec.push then
      local far = {}
      for k, v in pairs(spec) do far[k] = v end
      far.dist, far.push = (info.dist or 100) / max(0.2, spec.push), nil
      local ef, af = M.shotFor(f, far)
      rawPath({ { eye = ef or eye, at = af or at, secs = spec.cut and 0 or secs * 0.35 }, { eye = eye, at = at, secs = secs } })
    else
      rawCam({ eye = eye, at = at, secs = secs, fov = spec.fov })
    end
    if spec.wait ~= false then p.wait((spec.push and secs * 1.35 or secs) + (spec.hold or 0)) end
    return info
  end
  -- the automatic speaker shot: a named person speaks while a scene camera is on and is not in view
  function p.say(keys, extra)
    local f = F()
    local framed = th._saySerial ~= M.serial -- (a move since the last line: this line has its author's shot)
    if M.autoSpeaker ~= false and f and (SS.owned or SS.path) and SS.runner == runner and th.speaker and not th.noAutoShot and not framed then
      local id = M.speakerSubject(f, runner.content, th.ns, th.speaker)
      local s = id and M.resolve(f, id)
      -- scenes2: Rui speaks at Wes's side; a partner left far behind (a warp, a lift) is not cut to across the room
      local p1 = f.player
      if s and id == "rui" and p1 and sqrt((p1.x - s.x) ^ 2 + (p1.z - s.z) ^ 2) > M.RUI_NEAR then s = nil end
      -- scenes2: a speaker far off (P1's BRISK calling from the canyon mouth, 390 u away) keeps the scene's framing
      if s and p1 and sqrt((p1.x - s.x) ^ 2 + (p1.z - s.z) ^ 2) > M.SPEAKER_REACH then s = nil; M.stats.farSpeakers = (M.stats.farSpeakers or 0) + 1 end
      if s and not M.inView(s.x, s.y, s.z) then
        M.stats.speakers = M.stats.speakers + 1
        local p0 = f.player
        local near = p0 and sqrt((p0.x - s.x) ^ 2 + (p0.z - s.z) ^ 2) < 150 and id ~= "rui"
        p.shot({ on = id, with = near and "player" or nil, frame = near and "two" or "close", secs = 0.7, hold = 0.05 })
      end
    end
    th._saySerial = M.serial
    return rawSay(keys, extra)
  end
  -- an orbit helper's step (the quests' old `ease(p, a, b, secs)` round Wes) turned into a SUBJECT shot: `on` = the
  -- subject (b's yaw / pitch / dist kept as the bearing, elevation and distance), false = the scene's end (the camera
  -- back to the field's), nil while a subject scene runs = back on Wes; nil otherwise = the old orbit (returns false)
  function p.easeShot(a, b, secs, on, home)
    if on == nil and not p._sceneShots then return false end
    if on == false or (on == nil and b == home) then
      if p._sceneShots then p._sceneShots = nil; p.sceneEnd(secs or 0.8); p.wait((secs or 0.8) + 0.05); p.sceneBars(false) end
      return true
    end
    if not p._sceneShots then p._sceneShots = true; p.sceneBars(true) end
    b = b or {}
    local dist = b.dist and math.max(60, math.min(560, b.dist * 0.8)) or nil
    -- scenes2: the old orbit distances were set round Wes - a small subject (a cage, a terminal) is framed closer, by its size
    local f = F()
    local sj = f and dist and M.resolve(f, on == nil and "player" or on)
    if sj and dist then dist = math.min(dist, math.max(M.EASE_MIN, (sj.r or 10) * M.EASE_K)) end
    p.shot({ on = on == nil and "player" or on, from = b.yaw or 0, elev = b.pitch or 24, dist = dist, secs = secs or 1.2 })
    return true
  end
  local rawReset = p.cameraReset
  if rawReset then
    function p.cameraReset()
      if p._sceneShots then p._sceneShots = nil; p.sceneEnd(0.8); p.wait(0.85); p.sceneBars(false) end
      return rawReset()
    end
  end
  -- a whole scene (the legends12 helper's contract: lock, bars, shots with lines, the camera back, unlock)
  function p.scenePlay(flag, shots, opts)
    opts = opts or {}
    if flag then
      if p.flag(flag) then return false end
      p.setFlag(flag)
    end
    M.stats.scenes = M.stats.scenes + 1
    p.lock(); p.wait(0.2); p.sceneBars(true)
    M.skippable = opts.skip and th or nil
    if opts.title and p.sceneTitle then p.sceneTitle(opts.title, opts.titleSecs) end
    for i, s in ipairs(shots or {}) do
      if M.skipNow and M.skippable == th then break end
      local spec = {}
      for k, v in pairs(s) do spec[k] = v end
      if i == 1 and spec.secs == nil then spec.secs = 0 end
      if spec.on == nil and not spec.frame and spec.eye and spec.at then
        -- a legacy pair inside a scene: validated + guarded
        local f = F()
        local e, a = M.legacy(f, spec.eye, spec.at)
        rawCam({ eye = e, at = a, secs = (i == 1) and 0 or (spec.secs or 1.6) })
        p.wait(((i == 1) and 0 or (spec.secs or 1.6)) + (spec.hold or 0.4))
      else
        spec.wait = true
        spec.secs = (i == 1) and 0 or (spec.secs or 1.6)
        spec.hold = spec.hold or 0.4
        p.shot(spec)
      end
      if s.alert and p.alert then p.alert(s.alert); p.wait(0.7) end
      if s.shake and p.sceneShake then p.sceneShake(s.shake, 0.8); p.wait(0.8) end
      if s.say then
        if s.who ~= nil then p.speaker(s.who) else p.speaker(nil) end
        th.noAutoShot = s.on ~= nil -- (the shot names its subject: the author framed the line)
        p.say(s.say)
        th.noAutoShot = nil
      end
    end
    p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false)
    if M.skippable == th then M.skippable, M.skipNow = nil, nil end
    p.unlock()
    return true
  end
end

-- PrologueScene's p.proCam on a road (P2's convoy / relay hut scenes): its target + yaw / pitch / dist as an eye / at
-- through p.sceneCam (validated + guarded like any legacy shot); `to` = { x, y, z, yaw, pitch, dist } (radians)
function M.proShot(p, to, secs)
  if not p._proScene then p._proScene = true; p.sceneBars(true) end
  M.stats.pro = (M.stats.pro or 0) + 1
  -- (a subject shot on the authored point: the same bearing / pitch / distance, re-bearing round a hut in the way)
  return p.shot({ on = { x = to[1], y = to[2], z = to[3], id = "pro_point" }, from = deg(to[4]), elev = deg(to[5]), dist = to[6], secs = secs, wait = false })
end

-- ---- engine side --------------------------------------------------------------------------------------------------
function M.install()
  if M._installed then return end
  M._installed = true
  local okS, SS = pcall(require, "src.colosseum.plus.space.SpaceScene")
  if okS then
    local t0, d0 = SS.tick, SS.drawScreen
    SS.tick = function(f, dt) M.ssTicked = M.frame; return t0(f, dt) end
    SS.drawScreen = function(...) M.ssDrawn = M.frame; return d0(...) end
  end
  local okC, C = pcall(require, "src.colosseum.field.FieldCutscene")
  if okC and C.drawOverlay then
    local o = C.drawOverlay
    C.drawOverlay = function(self, L)
      pcall(M.drawOverlay, self.f, L)
      return o(self, L)
    end
    pcall(function() require("src.colosseum.plus.ux.CineText").overlayLive = true end) -- cinetext1: scene titles / countdown drawn here in screen space (plus/ux/CineText)
  end
end

-- the scene holds the field (a road's bike stops, its chase camera gives the view up)
function M.holds(f)
  if M.OFF then return false end
  local SS = package.loaded["src.colosseum.plus.space.SpaceScene"]
  if M.tourOn and M.tourOn.f == f then return true end
  return SS ~= nil and SS.f == f and (SS.owned ~= nil or SS.path ~= nil) and SS.bars == true
end

-- SCENES round 2: a road flyover's stream focus (road/RoadPatch streams round this point, not the bike, while a
-- tour readies its next highlight: one "-- scenes2" line there)
function M.streamFocus(f)
  if M.OFF or not (M.tourOn and M.tourOn.f == f) then return nil end
  return M.tourFocus
end

-- SCENES round 2: the SCENE LIGHT in a dark room (ocean/OceanLook's dark pass cuts its lit holes round Wes, the glows
-- and the buoys only - a scene shot on anything else framed black, lq05's hatch): while a scene camera holds the view
-- its target is lit, a hole sized to the shot (one "-- scenes2" line in OceanLook.drawScreen). -> { x, y, z, r } or nil
M.LIGHT_K = 0.5       -- the hole's radius per unit of eye distance
M.LIGHT_MIN, M.LIGHT_MAX = 44, 170
function M.sceneLight(f)
  if M.OFF then return nil end
  local SS = package.loaded["src.colosseum.plus.space.SpaceScene"]
  if not (SS and SS.f == f and (SS.owned or SS.path) and SS.cur) then return nil end
  local e, a = SS.cur.eye, SS.cur.at
  local d = sqrt((e[1] - a[1]) ^ 2 + (e[2] - a[2]) ^ 2 + (e[3] - a[3]) ^ 2)
  M.stats.lights = (M.stats.lights or 0) + 1
  local r = min(M.LIGHT_MAX, max(M.LIGHT_MIN, d * M.LIGHT_K))
  -- (the dark pass sizes a hole by an offset across the FIELD camera's yaw; seen from the scene's eye that offset is
  -- foreshortened by the angle between them - the radius is grown back)
  local yaw = f and f.camYaw or 0
  local vx, vz = a[1] - e[1], a[3] - e[3]
  local L = sqrt(vx * vx + vz * vz)
  if L > 1e-3 then
    local dot = (cos(yaw) * vx - sin(yaw) * vz) / L
    r = r / max(0.35, sqrt(max(0, 1 - dot * dot)))
  end
  return { a[1], a[2], a[3], r }
end

function M.tick(s, f, dt)
  if M.OFF then return end
  M.install()
  M.session = s
  M.f = f
  M.stats.ticks = M.stats.ticks + 1
  local SS = package.loaded["src.colosseum.plus.space.SpaceScene"]
  -- SpaceScene's camera in every room (HmGround's SpaceLook steps it in + rooms only)
  if SS and M.ssTicked ~= M.frame then pcall(SS.tick, f, dt) end
  -- START held during a skippable scene
  if M.skippable or M.tourOn then
    local held = false
    pcall(function() held = love.keyboard.isDown("escape") end)
    pcall(function() for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() and j:isGamepadDown("start") then held = true end end end)
    if held then M.skipT = (M.skipT or 0) + dt else M.skipT = 0 end
    if M.skipT >= M.SKIP_HOLD and not M.skipNow then M.skipNow = true; M.stats.skips = M.stats.skips + 1 end
  else M.skipT, M.skipNow = 0, nil end
  pcall(function() require("src.colosseum.plus.scene.SceneTour").tick(s, f, dt) end)
  M.frame = M.frame + 1
end

-- START during a scene that this module runs: taken (held = skip; the START menu never opens over a scene)
function M.keypressed(key) return key == "escape" and (M.skippable ~= nil or M.tourOn ~= nil) end
function M.gamepadpressed(b) return b == "start" and (M.skippable ~= nil or M.tourOn ~= nil) end

-- bars / title (when SpaceScene's own drawScreen did not run in this room) + the skip hint, under the text box
function M.drawOverlay(f, L)
  local SS = package.loaded["src.colosseum.plus.space.SpaceScene"]
  if not (SS and L and L.view) then return end
  local g = love.graphics
  if M.ssDrawn ~= M.frame and M.ssDrawn ~= M.frame - 1 then
    g.push("all")
    g.translate(L.view.x, L.view.y)
    pcall(SS.drawScreen, nil, f, L.view.w, L.view.h)
    g.pop()
    M.ssDrawn = nil
  end
  do local okCT, CT = pcall(require, "src.colosseum.plus.ux.CineText"); if okCT then g.push("all"); pcall(CT.overlay, f, L, love.timer.getDelta and love.timer.getDelta()); g.pop() end end -- cinetext1: the scene title / countdown in screen space, smooth
  if (M.skippable or M.tourOn) and not M.skipNow then
    local u = L.u or 1
    local font = require("src.colosseum.plus.ux.CineText").font(12 * u, f) -- cinetext1: (linear filtered at its drawn size)
    g.setFont(font)
    local txt = "HOLD START: SKIP"
    local w = font:getWidth(txt)
    local k = min(1, (M.skipT or 0) / M.SKIP_HOLD)
    local x, y = L.view.x + L.view.w - w - 18 * u, L.view.y + L.view.h * 0.9 - font:getHeight() - 8 * u
    g.setColor(1, 1, 1, 0.75)
    g.print(txt, x, y)
    if k > 0 then g.setColor(0.95, 0.8, 0.3, 0.9); g.rectangle("fill", x, y + font:getHeight() + 2, w * k, 2) end
    g.setColor(1, 1, 1, 1)
  end
end

return M
