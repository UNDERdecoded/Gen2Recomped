-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ HIDDEN-ITEM FX round 1 (2026-12-22, user: "Ensure hidden items shows as the game shows hidden items like a
-- sparkle on the ground with the game art"). Every Colosseum+ HIDDEN find shows THE GAME'S OWN GROUND SPARKLE.
--
-- WHAT THE GAME USES (read from the user's disc at run time; nothing of it is in the repo):
--   * The treasure table (Box25Import, colosseum_box25.lua) has three object kinds: 1 = the item box (character file
--     0x377 "t_box_00"), 2 = the GROUND SPARKLE (character file 0x378 "kirari", field_common), 3 = the e-file (0x379
--     "bbook"). 23 rows of the disc's table are kind 2: items lying on the floor (the key items in the Cipher labs, the
--     garages, the police office...). XD's field_common carries the very same "kirari" model (file 761, same bytes).
--   * kirari: a flat glitter on the floor (bounds 6.8 x 0.2 x 6.8 u), 6 joints, ONE 42-frame joint clip + its material
--     clip (MatAnim: the material clip follows the joint clip), 4 materials over one 32x32 blue ramp texture; drawn
--     with the materials' own GX blend (CmdlMesh). No collider (radius 1), no "!" in the game.
--   * The floor load (0x80112FEC -> 0x80116164 (obj, 1)) starts the clip and loops it at the field rate 0.5 a 60 Hz tick
--     (0x8018B76C) = 30 clip frames a second: one twinkle cycle = 42 / 30 = 1.4 s. Taken: the object is hidden at
--     once (0x80116164 (obj, 2) for kind 2: the TAKEN flag, hide, then the give - no open sound; the "found" jingle 0x3CA).
--   * No sound plays near a sparkle in the game.
-- So a + hidden find gets exactly that: the disc's kirari actor on the floor at the find's spot, its own clip at the
-- game's rate, its own materials / blend, hidden the moment the find is taken, and never again (the + flag
-- `roads2._find_<id>`, saved with the + state).
--
-- ONE SYSTEM FOR EVERY HIDDEN FIND: whatever wrote it (a room's `finds`, items/placement's extra rows, RoadHm1Sites,
-- JumpSites, DesertLink's zones, StrengthLink34...), every find ends up in PlusField:roomSet(f).finds (road segments:
-- RoadFrame.worldSet's world copies) or in the placement's `finds[room id]` - the two lists RoadFinds.pressA reads.
-- This module reads the same two lists (M.collect), so a hidden find anywhere gets the sparkle.
--
-- THE A PRESS (consistent for every hidden find; the KYOGRE bug: Smuggler's Cove's hidden RARE CANDY took no plain A):
--   * RoadFinds.pick (wrapped): a TAKEN hidden spot no longer hides an untaken find beside it; a hidden find is reached
--     within HIDDEN_R (12 u) of Wes OR within FRONT_R (20 u) in front of him (FACE_DEG) - a spot at a rock's / cliff's
--     foot that Wes cannot stand on is reached by facing it.
--   * PlusField:pressA (wrapped): a hidden find in reach is taken BEFORE the HM obstacles (a SURF / ROCK SMASH offer in
--     front of Wes took the press first: the cove's candy lies on the beach at the lagoon's edge) and before people.
--   * ObjectPrompts (wrapped): a hidden find is an interactable like a box - the "!" near it, the green A when A takes it,
--     the item badge (ObjectHints.forFind gives hidden finds the box's hint; `uxHint = false` on a find still opts out).
--
-- PERFORMANCE (phones): ONE shared model (FieldActor.model caches the mesh per room), a POOL of M.POOL actors re-used
-- for the nearest live finds within M.FAR (re-picked every M.REFRESH s), each drawn only inside the view frustum.
-- NIGHT: the sparkle keeps the disc model's own light set (the road's night light set is never given to it), so it
-- glints on the dark ground as by day. WALLS: drawn depth-tested after the room and the actors (never through a wall).
--
-- HOOKS (one tagged line each): PlusBoot S:update (M.tick), Field.draw3d / HmGround.draw3d / RoadPatch's draw (M.draw3d).
-- Vanilla: nothing here runs outside a + session (the tick is the + session's; the draw needs this module's state for
-- that very field); the disc's own kind-2 sparkles stay Box25's.

local M = {}
M.OFF = false
M.POOL = 12          -- actors at most (the nearest live finds)
M.FAR = 900          -- u from Wes: beyond, no sparkle
M.REFRESH = 0.25     -- s between two selection passes
M.HIDDEN_R = 12      -- u around Wes (RoadFinds.HIDDEN_R)
M.FRONT_R = 20       -- u in front of Wes (a spot he cannot stand on)
M.FACE_DEG = 55      -- (RoadFinds.FACE_DEG)
M.KIND = 2           -- the treasure table's sparkle kind (Box25Import.MODEL_FILE[2] = 0x378)
M.FILE = 0x378       -- fallback when Box25Import is not there
M.NAME = "kirari"
M.RATE = 0.5         -- clip frames a 60 Hz tick (0x8018B76C)
M.LIFT = 0.15        -- u above the floor (the model's own base sits at 0.07)
M.MARGIN = 1.25      -- frustum test margin (clip-space x / y)
M.stats = { ticks = 0, rooms = 0, finds = 0, live = 0, active = 0, drawn = 0, culled = 0, far = 0, taken = 0, noModel = 0,
  picks = 0, early = 0, frames = 0 }
M.state = nil

local function NS() return require("src.colosseum.plus.road.RoadFinds") end
local function sqrt(x) return math.sqrt(x) end

-- ---- the lists ---------------------------------------------------------------------------------------------------------
-- the hidden finds of the field's room, in the field's units: { { e = row, x, z, y? } } (pure but for the requires)
function M.collect(pf, f)
  local out, seen = {}, {}
  local set = pf and pf.roomSet and pf:roomSet(f)
  local function add(e)
    if type(e) == "table" and e.hidden and type(e.x) == "number" and type(e.z) == "number" and e.item and e.id ~= nil
      and e.sparkle ~= false and not seen[e.id] then
      seen[e.id] = true
      out[#out + 1] = { e = e, id = e.id, x = e.x, z = e.z, y = type(e.y) == "number" and e.y or nil }
    end
  end
  for _, e in ipairs(set and set.finds or {}) do add(e) end
  local okP, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  local pl = okP and PI and PI.placement and PI.placement()
  local def = f and f.rec and f.rec.plusRoom
  for _, e in ipairs(pl and pl.finds and def and pl.finds[def.id] or {}) do add(e) end
  return out
end

-- ---- THE REGISTRY (one answer for the sparkle, the A press and the DOWSING MCHN: research/Research.hiddenHere) ----------
-- every hidden find of the room Wes is in, taken or not, in the FIELD's units (road segments: world, not road units):
--   M.hiddenFinds(session, f) -> { { id, x, z, y?, e = the find row, hidden = true, taken = bool } }
--   M.liveHidden(session, f)  -> the same rows, only those still there (not taken, not being picked up now)
-- `session` = the + session (its .field = PlusField, .store = the + flags); f = the field.
function M.hiddenFinds(session, f)
  local pf = session and session.field
  if not (pf and f and f.rec and f.rec.plusRoom) then return {} end
  local store = session.store
  local RF = NS()
  local st = M.state
  local out = {}
  for _, h in ipairs(M.collect(pf, f)) do
    local okT, taken = pcall(function() return store and store:flag(RF.flag(h.id)) end)
    out[#out + 1] = { id = h.id, x = h.x, z = h.z, y = h.y, e = h.e, hidden = true, item = h.e.item,
      taken = (okT and taken) and true or false, gone = (st and st.f == f and st.gone[h.id]) and true or false }
  end
  return out
end
function M.liveHidden(session, f)
  local out = {}
  for _, h in ipairs(M.hiddenFinds(session, f)) do if not (h.taken or h.gone) then out[#out + 1] = h end end
  return out
end

-- ---- the disc's model ----------------------------------------------------------------------------------------------------
-- the kirari character row / model record of this field (the player's cache), or nil
function M.modelRec(f)
  if not (f and f.index and f.modelRec) then return nil end
  local okI, BI = pcall(require, "src.colosseum.Box25Import")
  local file = okI and BI and BI.MODEL_FILE and BI.MODEL_FILE[M.KIND] or M.FILE
  local row
  for _, r in pairs(f.index.characters or {}) do
    if type(r) == "table" and r.file == file and r.name then row = r; break end
  end
  local name = row and row.name or M.NAME
  local okR, rec = pcall(f.modelRec, f, name, "field_common")
  if okR and rec then return rec, row end
  return nil
end

function M.model(f)
  local rec, row = M.modelRec(f)
  if not rec then return nil end
  local okM, m = pcall(require("src.colosseum.field.FieldActor").model, f, rec)
  if okM and m and m.mesh then return m, row end
  return nil
end

-- ---- the pick (RoadFinds.pick, wrapped) ---------------------------------------------------------------------------------
-- pure: the find Wes reaches (p = { x, z, facing }); taken(id) -> bool. A taken HIDDEN find is gone (skipped); a hidden
-- one is reached at Wes's feet (HIDDEN_R) or in front of him (FRONT_R, FACE_DEG); a box as RoadFinds always did.
function M.pick(list, p, taken, RF)
  RF = RF or NS()
  local best, bd
  for _, e in ipairs(list or {}) do
    if type(e) == "table" and type(e.x) == "number" and type(e.z) == "number" and e.item then
      local dx, dz = e.x - p.x, e.z - p.z
      local d = sqrt(dx * dx + dz * dz)
      local bearing = math.deg(math.atan2(dx, dz))
      local diff = math.abs((bearing - (p.facing or 0) + 540) % 360 - 180)
      local ok
      if e.hidden then
        ok = (d <= M.HIDDEN_R or (d <= M.FRONT_R and diff <= M.FACE_DEG)) and not (taken and taken(e.id))
      else
        ok = d <= (RF.REACH or 16) and (d < 6 or diff <= (RF.FACE_DEG or 55))
      end
      if ok and (not bd or d < bd) then best, bd = e, d end
    end
  end
  if best and taken and taken(best.id) then return best, true end
  return best, false
end

-- every find RoadFinds.pressA reads for this room (boxes and hidden: the room's list + the placement's extra rows)
function M.allFinds(pf, f, set)
  set = set or (pf and pf.roomSet and pf:roomSet(f))
  local list = {}
  for _, e in ipairs(set and set.finds or {}) do list[#list + 1] = e end
  local okP, PI = pcall(require, "src.colosseum.plus.items.PlusItems")
  local pl = okP and PI and PI.placement and PI.placement()
  local def = f and f.rec and f.rec.plusRoom
  for _, e in ipairs(pl and pl.finds and def and pl.finds[def.id] or {}) do list[#list + 1] = e end
  return list
end

-- the live HIDDEN find A would take now (RoadFinds' own pick over the same lists: a box nearer than it wins), or nil
function M.hiddenAt(pf, f, set)
  if not (pf and f and f.player) then return nil end
  local store = pf.s and pf.s.store
  local RF = NS()
  local list = M.allFinds(pf, f, set)
  if #list == 0 then return nil end
  local e, done = M.pick(list, f.player, store and function(id) return store:flag(RF.flag(id)) end or nil, RF)
  if e and e.hidden and not done then return e end
  return nil
end

-- ---- install (idempotent; from the tick) --------------------------------------------------------------------------------
function M.install()
  local RF = NS()
  if not RF._hidfx1 then
    RF._hidfx1 = true
    local pick0 = RF.pick
    RF.pick = function(list, p, taken)
      if M.OFF then return pick0(list, p, taken) end
      local e, done = M.pick(list, p, taken, RF)
      local R = package.loaded["src.colosseum.plus.research.Research"] -- (its own pick wrap records the pick for a dowse: keep it told when this wrap is the outer one)
      if type(R) == "table" then R._lastPick, R._lastDone = e, done end
      return e, done
    end
    local o = RF.pressA
    RF.pressA = function(s, f, set, ...)
      local st = M.state
      local e = (not M.OFF and st and st.f == f and f and f.player) and M.hiddenAt(st.pf, f, set) or nil
      local r = o(s, f, set, ...)
      -- the game hides a kind-2 object the moment it is opened (before the lines): the sparkle goes now; the flag
      -- (set by the find's script once the item is in the bag) keeps it gone
      if r and e and st then st.gone[e.id] = true; st.pending = st.pending or {}; st.pending[e.id] = true; M.stats.taken = M.stats.taken + 1 end
      return r
    end
  end
  local P = package.loaded["src.colosseum.plus.PlusField"]
  if type(P) == "table" and type(P.pressA) == "function" and not P._hidfx1 then
    P._hidfx1 = true
    local o = P.pressA
    P.pressA = function(self, ...)
      if not M.OFF then
        local okF, f = pcall(self.field, self)
        if okF and f and self.idle and self:idle(f) then
          local okH, e = pcall(M.hiddenAt, self, f)
          if okH and e then
            local okT, took = pcall(RF.pressA, self.s, f, self:roomSet(f))
            if okT and took then M.stats.early = M.stats.early + 1; return true end
          end
        end
      end
      return o(self, ...)
    end
  end
  local OH = package.loaded["src.colosseum.plus.ux.ObjectHints"]
  if type(OH) == "table" and OH.forFind and not OH._hidfx1 then
    OH._hidfx1 = true
    local o = OH.forFind
    OH.forFind = function(e, ...)
      local h = o(e, ...)
      if h == nil and not M.OFF and type(e) == "table" and e.hidden and e.uxHint == nil then return { icon = "item", y = 14 } end
      return h
    end
  end
  local OP = package.loaded["src.colosseum.plus.ux.ObjectPrompts"]
  if type(OP) == "table" and OP.aTarget and not OP._hidfx1 then
    OP._hidfx1 = true
    local o = OP.aTarget
    OP.aTarget = function(session, f, entries, ...)
      -- PlusField:pressA's order as wrapped above: a hidden find in reach first
      if not M.OFF and session and f then
        local pf = session.field
        local okI, idle = pcall(function() return pf and pf.idle and pf:idle(f) end)
        if okI and idle then
          local okH, e = pcall(M.hiddenAt, pf, f)
          if okH and e then return { kind = "find", ref = e } end
        end
      end
      return o(session, f, entries, ...)
    end
  end
end

-- ---- per frame (PlusBoot's "-- hidfx1" line) ------------------------------------------------------------------------------
-- csys2: a road segment's ground as DRAWN at (x, z): the full-detail chunk mesh's triangle there (road/Terrain.mesh: cell
-- (i, j) = triangles (i,j)(i,j+1)(i+1,j) and (i+1,j)(i,j+1)(i+1,j+1)), from the collision's own chunk grid; nil when no grid
M.ROAD_LIFT = 0.35 -- u over the drawn ground on a road (the ground cover's blend overlay / pebble decals sit a hair above it)
function M.meshY(coll, x, z)
  if not (coll and coll.chunkAt) then return nil end
  local ch = coll:chunkAt(x, z)
  if not (ch and ch.h and ch.x0) then return nil end
  local T = require("src.colosseum.plus.road.Terrain")
  local N, S = T.N, T.STEP
  local fx, fz = (x - ch.x0) / S, (z - ch.z0) / S
  local i, j = math.floor(fx), math.floor(fz)
  if i < 0 or j < 0 or i > N - 2 or j > N - 2 then return nil end
  local tx, tz = fx - i, fz - j
  local h = ch.h
  local a, b = h[j * N + i + 1], h[j * N + i + 2]
  local c, d = h[(j + 1) * N + i + 1], h[(j + 1) * N + i + 2]
  if not (a and b and c and d) then return nil end
  if tx + tz <= 1 then return a + (b - a) * tx + (c - a) * tz end
  return d + (c - d) * (1 - tx) + (b - d) * (1 - tz)
end
local function floorY(f, x, z, y0)
  -- a road segment: its own terrain (RoadFinds' boxes stand on st.coll:sample; the field's floorAt there can answer the
  -- base room's floor under the terrain - the sparkle sat 3 u under R10's ground, hidden by the depth test)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  if rs and rs.f == f and rs.coll and rs.coll.sample then
    local ok, y = pcall(rs.coll.sample, rs.coll, x, z)
    if ok and type(y) == "number" then
      -- csys2: the DRAWN ground is the chunk's triangles (road/Terrain.mesh: two a 32 u cell), the sample is bilinear - on a
      -- dune they part by a unit or more and the flat glitter (0.2 u high, LIFT 0.15) sat under the drawn sand, never seen
      -- (DAYNIGHT's R1 star shard, kit csys2 g7: invisible at +0 / +0.15, seen at +6). The glint stands on the higher of the two.
      local okT, ty = pcall(M.meshY, rs.coll, x, z)
      if okT and type(ty) == "number" and ty > y then y = ty end
      return y + M.ROAD_LIFT
    end
  end
  local c = f.coll
  if c and c.floorAt then
    local ok, y = pcall(c.floorAt, c, x, z, (y0 or 0) + 60, 400)
    if ok and type(y) == "number" then return y end
  end
  if c and c.sample then local ok, y = pcall(c.sample, c, x, z); if ok and type(y) == "number" then return y end end
  return y0 or 0
end

-- cphome3: opt-outs - M.skip = { fn(session, f, h) -> true: no floor twinkle for that find (it stays a find: A, dowsing) }
M.skip = M.skip or {}
function M.skipped(session, f, h)
  for _, fn in ipairs(M.skip) do
    local ok, v = pcall(fn, session, f, h)
    if ok and v then M.stats.skipped = (M.stats.skipped or 0) + 1; return true end
  end
  return false
end -- cphome3

function M.tick(session, f, dt)
  M.stats.ticks = M.stats.ticks + 1
  if M.OFF then M.state = nil; return end
  pcall(M.install)
  local pf = session and session.field
  if not (f and f.player and pf and f.rec and f.rec.plusRoom) then M.state = nil; return end
  local st = M.state
  if not st or st.f ~= f or st.rec ~= f.rec or st.models ~= f.models then
    -- a new room (or the room's models were released): the list, the model, a fresh pool
    local m, row = M.model(f)
    st = { f = f, rec = f.rec, models = f.models, pf = pf, session = session, m = m, row = row, list = {}, pool = {}, active = {},
      gone = {}, t = M.REFRESH, frame = 0 }
    M.state = st
    M.stats.rooms = M.stats.rooms + 1
    local okC, list = pcall(M.collect, pf, f)
    st.list = okC and list or {}
    M.stats.finds = #st.list
    if not m and #st.list > 0 then M.stats.noModel = M.stats.noModel + 1 end
  end
  if not st.m or (#st.list == 0 and not (M.extra and #M.extra > 0)) then st.active = {}; return end
  -- the clip: the game's 0.5 a tick, one phase for every sparkle (the floor load starts them together)
  local c = st.m.anims and require("src.colosseum.field.FieldActor").clip(st.m, 1)
  if c then st.frame = (st.frame + (dt or 0) * 60 * M.RATE) % math.max(1, c.frames) end
  st.clip = c
  st.t = st.t + (dt or 0)
  if st.t < M.REFRESH then return end
  st.t = 0
  local p = f.player
  local store = session.store
  local RF = NS()
  -- a find whose script ended without the item (no flag): its sparkle comes back
  if st.pending and not (session.runner and session.runner.busy and session.runner:busy()) then
    for id in pairs(st.pending) do
      local okT, taken = pcall(store.flag, store, RF.flag(id))
      if not (okT and taken) then st.gone[id] = nil end
      st.pending[id] = nil
    end
  end
  local cand = {}
  local live = 0
  for _, h in ipairs(st.list) do
    local okT, taken = pcall(store.flag, store, RF.flag(h.id))
    if okT and taken then st.gone[h.id] = true end
    if not st.gone[h.id] and not M.skipped(session, f, h) then -- cphome3: M.skip opt-outs (a floating gem over its find)
      live = live + 1
      local dx, dz = h.x - p.x, h.z - p.z
      local d2 = dx * dx + dz * dz
      if d2 <= M.FAR * M.FAR then cand[#cand + 1] = { h = h, d2 = d2 } else M.stats.far = M.stats.far + 1 end
    end
  end
  -- daynight3: other spots that show the same sparkle (M.extra: fn(session, f) -> { { id, x, z, y? } } live this pass, field
  -- units; no A, no flag here - the caller stops returning a spot once it is gone)
  for _, fn in ipairs(M.extra or {}) do
    local okE, spots = pcall(fn, session, f)
    for _, sp in ipairs(okE and type(spots) == "table" and spots or {}) do
      if type(sp) == "table" and type(sp.x) == "number" and type(sp.z) == "number" then
        local key = "extra:" .. tostring(sp.id)
        st.extraY = st.extraY or {}
        local h = { id = key, x = sp.x, z = sp.z, y = type(sp.y) == "number" and sp.y or st.extraY[key], e = sp }
        local dx, dz = h.x - p.x, h.z - p.z
        local d2 = dx * dx + dz * dz
        if d2 <= M.FAR * M.FAR then live = live + 1; cand[#cand + 1] = { h = h, d2 = d2, extra = key } end
      end
    end
  end
  table.sort(cand, function(a, b) return a.d2 < b.d2 end)
  M.stats.live = live
  local A = require("src.colosseum.field.FieldActor")
  local act = {}
  for i = 1, math.min(M.POOL, #cand) do
    local h = cand[i].h
    -- the floor under the spot: the find's own y, else the collision's (re-read when Wes changed level)
    if not h.y or (h.yFrom and math.abs(h.yFrom - (p.y or 0)) > 30 and not h.e.y) then
      h.y = floorY(f, h.x, h.z, h.e.y or p.y)
      h.yFrom = p.y or 0
      if cand[i].extra then st.extraY[cand[i].extra] = h.y end
    end
    local a = st.pool[i]
    if not a then
      a = A.new(st.m, st.row, h.x, h.y, h.z, 0)
      a.row = nil
      a.radius = 0
      st.pool[i] = a
    end
    a.x, a.y, a.z = h.x, h.y + M.LIFT, h.z
    a.findId = h.id
    act[#act + 1] = a
  end
  st.active = act
  M.stats.active = #act
end

-- ---- the draw (Field.draw3d / HmGround.draw3d / RoadPatch: one "-- hidfx1" line each, after the actors) ----------------
local function inView(vp, x, y, z)
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 0.01 then return false end
  local k = cw * M.MARGIN + 8 -- (+ a few units: the glitter's own half-size)
  return cx >= -k and cx <= k and cy >= -k and cy <= k
end

function M.draw3d(f, vp, view, opts)
  local st = M.state
  if M.OFF or not (st and st.f == f and st.m and vp and view) then return 0 end
  if f.rec ~= st.rec then return 0 end
  local n = 0
  local o = opts or { flipY = -1, texMatrix = true }
  for _, a in ipairs(st.active) do
    if not st.gone[a.findId] then
      if inView(vp, a.x, a.y, a.z) then
        a.clip, a.clipIx, a.frame = st.clip or a.clip, 1, st.frame
        local ok = pcall(a.draw, a, vp, view, o)
        if ok then n = n + 1 end
      else
        M.stats.culled = M.stats.culled + 1
      end
    end
  end
  M.stats.drawn = n -- (this frame's; drawnTotal counts every frame)
  M.stats.drawnTotal = (M.stats.drawnTotal or 0) + n
  M.stats.frames = M.stats.frames + 1
  return n
end

-- csys3: the sparkles whose spot falls inside screen rect r = { x0, y0, x1, y1 } (layout view Lw) drawn again - after
-- ObjectPrompts' green bubble over Wes (a billboard drawn with no depth test), which covered R3's star shard glint in front
-- of him. Depth-tested against the scene as before (never through a wall); only the covered ones (the additive glitter is
-- not doubled elsewhere). Returns the count.
function M.drawOver(f, vp, view, r, Lw)
  local st = M.state
  if M.OFF or not (st and st.f == f and st.m and vp and view and r and Lw) or f.rec ~= st.rec then return 0 end
  local n = 0
  for _, a in ipairs(st.active) do
    if not st.gone[a.findId] then
      local cx = vp[1] * a.x + vp[2] * a.y + vp[3] * a.z + vp[4]
      local cy = vp[5] * a.x + vp[6] * a.y + vp[7] * a.z + vp[8]
      local cw = vp[13] * a.x + vp[14] * a.y + vp[15] * a.z + vp[16]
      if cw > 0.01 then
        local sx = Lw.x + (cx / cw * 0.5 + 0.5) * Lw.w
        local sy = Lw.y + (0.5 - cy / cw * 0.5) * Lw.h
        local m = 12
        if sx >= r[1] - m and sx <= r[3] + m and sy >= r[2] - m and sy <= r[4] + m then
          a.clip, a.clipIx, a.frame = st.clip or a.clip, 1, st.frame
          if pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true }) then n = n + 1 end
        end
      end
    end
  end
  M.stats.over = (M.stats.over or 0) + n
  return n
end

function M.hudLine()
  local s = M.stats
  return ("hidfx1 finds %d live %d active %d drawn %d culled %d early %d noModel %d"):format(s.finds, s.live, s.active, s.drawn, s.culled, s.early, s.noModel)
end

return M
