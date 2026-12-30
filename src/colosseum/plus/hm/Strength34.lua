-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STRENGTH r1 (COLOSSEUM_PLUS.md 34): STRENGTH BOULDERS IN ACTION - the kinds and the push's look on top of
-- hm/HmObstacles (anchored hooks there: build / update / push / landed / pressA / setCollider / facing).
--
--   crevice   { id, kind = "crevice", x, z, w = 24*n, d = 24*m, look? }  a crack in the floor made of 24 u cells; each
--             cell blocks Wes until a STRENGTH boulder is shoved into it: the boulder grinds in, DROPS (sink + dust +
--             thud + a light camera shake) and becomes flush floor. One filled cell is a 24 u bridge. Saved per room in
--             the + state (var str34.<room>.<id> = the filled cells), so a filled crevice stays filled.
--   stepslot  { id, kind = "stepslot", x, z, h, f }  the foot of a ledge whose stair has broken away (a stub of broken
--             steps is drawn): a boulder shoved onto it WEDGES, settles to a step and becomes a ramp up to the ledge
--             (h = the ledge's height; f = the bearing from the slot to the ledge). Saved like a crevice.
--   boulder   (HmObstacles') + `look` / hand prints and a scuffed ring on the floor = "this one moves"; the first time Wes
--             leans on one without STRENGTH in use, a hint ("It's a big boulder... STRENGTH could move it.").
-- Reset rule: unsolved boulders are back where they started on the next room load (HmObstacles builds them from the
-- data); a filled crevice / wedged step stays solved. A boulder that will not move (pushed into a corner): A on it
-- asks "Put the boulders back?" - every unsolved boulder returns to its start (no soft-lock, even before leaving).
-- Push look: Wes leans in (his walk clip slowed, a short shove forward), the boulder rolls / grinds across its cell
-- (disc sound by reference), dust at its foot, a light shake of the camera.

local Models = require("src.colosseum.plus.hm.HmModels")
local Anim = require("src.colosseum.plus.hm.HmAnim")

local M = {}
M.CELL = 24
M.DROP_S = 0.7          -- s a boulder takes to drop into a crevice cell
M.SETTLE_S = 0.45       -- s a wedged boulder takes to settle into a step
M.BOULDER_TOP = 20.5    -- u the boulder model's top (HmModels K.boulder: centre 10, radius 11)
M.STEP_TOP = 0.55       -- a wedged boulder settles until its crown is at this share of the ledge: the middle tread of the ramp
M.GRIND_SOUND = 0x44    -- the disc's heavy machinery grind (by reference; the lifts' / crates' sound)
M.THUD_SOUND = 0x2C     -- the disc's fall / break sound (by reference; GymMech14's falls)
M.SHAKE = 1.6           -- u of camera jitter on a push (x 2 on a drop)
M.PUSH_STEP_S = 0.35    -- s for one step of the braced stance (= HmObstacles.PUSH_S, the slide)
M.CONTACT = 11.2        -- u: a sliding boulder's collider half size (its rock's own radius 11: Wes stays at its face)
M.HINT_S = 0.45         -- s of leaning on a boulder before the first-time hint
M.HINT_FLAG = "str34.hint_seen"
M.stats = { builds = 0, fills = 0, wedges = 0, resets = 0, hints = 0, pushFx = 0, refused = 0, restored = 0 }

local sin, cos, rad, floor, abs = math.sin, math.cos, math.rad, math.floor, math.abs

local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ strength34: %s", s) end) end
local function sound(st, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, st.f and st.f.cache) end) end
-- (the fall row 0x2C loops: played, it kept rumbling - it is stopped after M.THUD_S)
M.THUD_S = 0.7

-- ---- models (original, built in code; HmModels' palette) ----------------------------------------------------------
local P = Models.PAL
local PIT = { 22, 18, 16 }
local PIT_WALL = { 70, 54, 44 }
local RIM = { 122, 98, 80 }
local PRINT = { 58, 44, 34 }
local SCUFF = { 168, 150, 124 }

-- a crevice cell: a dark pit 24 x 24 (sunk 14 u), its broken walls and a jagged rim of stones
Models.KINDS.s34_pit = function(B)
  local h = M.CELL / 2
  -- (the room's floor is one opaque surface at 0: the pit is painted ON it - the black hole, the far inner wall lit
  -- (the camera looks north), the side walls in shade, a few bands of strata going down)
  Models.box(B, 0, 0, 0.04, 0.10, h - 0.5, h - 0.5, PIT, 0, false)
  Models.box(B, 0, -h + 4.5, 0.10, 0.16, h - 1.5, 3.5, PIT_WALL, 0, false)
  Models.box(B, 0, -h + 8.5, 0.10, 0.15, h - 2.5, 0.6, { 52, 40, 33 }, 0, false)
  for s = -1, 1, 2 do Models.box(B, s * (h - 2.2), -2, 0.10, 0.15, 1.6, h - 4, { 40, 31, 26 }, 0, false) end
  -- the floor's broken lip: stones along the edges, some leaning in
  for i = 0, 7 do
    local t = -h + 1.5 + i * (2 * h - 3) / 7
    for s = -1, 1, 2 do
      local jx = ((i * 37) % 7 - 3) * 0.25
      Models.box(B, t, s * (h + 0.5) + jx, 0, 0.9 + (i % 3) * 0.4, 1.5, 1.2, RIM, i * 0.7)
      Models.box(B, s * (h + 0.5) - jx, t, 0, 0.8 + ((i + 1) % 3) * 0.4, 1.2, 1.5, RIM, i * 0.5)
    end
  end
end
-- a filled cell: the boulder's flattened crown flush with the floor, a ring of rubble and dust
Models.KINDS.s34_fill = function(B)
  local h = M.CELL / 2
  Models.box(B, 0, 0, -0.4, 0.15, h - 0.6, h - 0.6, P.graniteDark, 0)
  Models.blob(B, 0, -6.5, 0, 10.5, 5, 12, function(i, j) return ((i + j) % 3 == 0) and P.graniteDark or P.granite end, 0.62, 0.05)
  for i = 1, 12 do
    local a = i * 0.52
    Models.box(B, sin(a) * (h - 1), cos(a) * (h - 1), 0, 0.7 + (i % 3) * 0.3, 1.4, 1.1, RIM, a)
  end
end
-- a broken stair stub at a ledge's foot (the slot): three short treads, cracked off
Models.KINDS.s34_stub = function(B, a)
  local hgt = (type(a) == "table" and a[1]) or 16
  local h = M.CELL / 2
  -- local frame: the ledge lies toward +z; treads at the ledge side, crumbling toward -z
  for k = 0, 2 do
    local y1 = hgt * (0.22 + 0.2 * k)
    local z = h - 3 - k * 3.2
    Models.box(B, -h * 0.55 + k * 2, z, 0, y1 * 0.45, 3.5 - k * 0.5, 1.5, P.stoneDark, 0.08 * k)
  end
  for i = 1, 7 do
    local x = -h + 2 + ((i * 53) % 20)
    local z = -h + 3 + ((i * 29) % 18)
    Models.box(B, x, z, 0, 0.8 + (i % 3) * 0.5, 1.3, 1.0, RIM, i)
  end
end
-- the marks of a pushable boulder (strength3: the round-1/2 hand prints were flat squares standing off the rock - gone):
-- a scuffed, worn ring of crushed grit at its foot (low, broken, two tones) and a band of drag-cracks either side of
-- it on the four push axes - the floor shows it has been shoved before
Models.KINDS.s34_marks = function(B)
  local DARK, PALE = { 92, 78, 64 }, { 176, 160, 138 }
  for i = 1, 26 do
    local a = i / 26 * 2 * math.pi + ((i * 37) % 7) * 0.03
    local r = 11.6 + ((i * 53) % 5) * 0.45
    if (i * 7) % 5 ~= 0 then
      Models.box(B, sin(a) * r, cos(a) * r, 0, 0.08, 1.1 + ((i * 11) % 3) * 0.3, 0.35, (i % 3 == 0) and PALE or DARK, a, false)
    end
  end
  for q = 0, 3 do
    local a = q * math.pi / 2
    local nx, nz = sin(a), cos(a)
    local tx, tz = cos(a), -sin(a)
    for k = 0, 3 do
      local d = 13.5 + k * 2.4
      local off = ((q * 5 + k * 3) % 5 - 2) * 0.9
      Models.box(B, nx * d + tx * off, nz * d + tz * off, 0, 0.06, 0.25, 1.0 + (k % 2) * 0.5, DARK, a + ((k % 2) - 0.5) * 0.5, false)
    end
  end
end

local function actorOf(st, kind, arg, x, y, z, facing)
  local m = Models.model(st.f, kind, arg)
  if not (m and m.mesh) then return nil end
  local FA = require("src.colosseum.field.FieldActor")
  local a = FA.new(m, nil, x, y, z, facing or 0)
  a.radius = -4 -- cpmine5: was 0 - field/Move33 pushes Wes by his own radius (4) off a radius-0 actor, so a filled cell's
  -- crown (an actor at the cell's centre) stopped a straight walk along a causeway dead on its centre line (real app x7);
  -- -4 = never pushes (Move33: 4 + -4 = 0; Field.tryMove skips radius <= 0). The cells' colliders stay in HmGround.
  a.s34 = true
  return a
end
-- (each actor names its obstacle: HmObstacles.build drops the actors of an older build of the room - played: a second
-- build left the first build's hand prints standing where the boulder had started)
local function addActor(st, a, owner)
  if a then a.hmObstacle = owner or st.list[1] end
  if a and st.f and st.f.npcs then st.f.npcs[#st.f.npcs + 1] = a end
  if a and st.s34 then st.s34.all = st.s34.all or {}; st.s34.all[a] = true end -- (strength2: kept in a new npc list)
  return a
end
local function dropActor(st, a)
  if a and st.s34 and st.s34.all then st.s34.all[a] = nil end
  if a and st.s34 and st.s34.pitSet then st.s34.pitSet[a] = nil end
  if not (a and st.f and st.f.npcs) then return end
  for i = #st.f.npcs, 1, -1 do if st.f.npcs[i] == a then table.remove(st.f.npcs, i) end end
end

-- strength2: the look (hm/StrengthLook34: the room's own rock, procedural shapes); the round-1 kinds stay as fallbacks
local function lookActor(st, m, x, y, z, facing, owner)
  if not (m and m.mesh) then return nil end
  local FA = require("src.colosseum.field.FieldActor")
  local a = FA.new(m, nil, x, y, z, facing or 0)
  a.radius, a.s34 = -4, true -- cpmine5: was 0 (see actorOf: no push off a decoration actor)
  return addActor(st, a, owner)
end
local function Look() return require("src.colosseum.plus.hm.StrengthLook34") end
-- a crevice's cells drawn again from their state: an open cell = its pit (+ its broken lip), a filled one = the crown;
-- edges shared by two open cells are left open (the cells read as one chasm)
function M.drawCells(st, o)
  local L = Look()
  local w, d = o.def.w or M.CELL, o.def.d or M.CELL
  local nx = math.max(1, floor(w / M.CELL + 0.5))
  local nz = math.max(1, floor(d / M.CELL + 0.5))
  local function cellAt(i, j) if i < 0 or j < 0 or i >= nx or j >= nz then return nil end; return o.cells[j * nx + i + 1] end
  for idx, c in ipairs(o.cells) do
    for _, a in ipairs({ c.actor, c.rim }) do dropActor(st, a) end
    c.actor, c.rim = nil, nil
    local i, j = (idx - 1) % nx, floor((idx - 1) / nx)
    local id = o.id .. "#" .. idx
    if c.filled then
      c.actor = lookActor(st, L.fill(st.f, id), c.cx, o.y or 0, c.cz, 0, o)
        or addActor(st, actorOf(st, "s34_fill", nil, c.cx, o.y or 0, c.cz, 0), o)
    else
      local function op(n2) return n2 ~= nil and not n2.filled end
      local open = { n = op(cellAt(i, j - 1)), s = op(cellAt(i, j + 1)), w = op(cellAt(i - 1, j)), e = op(cellAt(i + 1, j)) }
      c.actor = lookActor(st, L.pit(st.f, id, open), c.cx, o.y or 0, c.cz, 0, o)
      if c.actor and c.actor.m and c.actor.m.ring then
        -- the opening first (depth pushed far inside it), then the pit's rock with the normal depth test
        local a0 = c.actor
        local base = a0.draw
        a0.draw = function(self, vp, view, opts)
          pcall(L.drawHole, self, vp)
          return base(self, vp, view, opts)
        end
      end
      if c.actor then c.rim = lookActor(st, L.rim(st.f, id, open), c.cx, o.y or 0, c.cz, 0, o)
      else c.actor = addActor(st, actorOf(st, "s34_pit", nil, c.cx, o.y or 0, c.cz, 0), o) end
    end
  end
  -- strength3: the chasm's actors draw last (pits first, then fills / rims): see M.update's "pits draw LAST"
  st.s34.pitSet = st.s34.pitSet or {}
  for _, c in ipairs(o.cells) do
    if c.actor and c.actor.m and c.actor.m.ring then st.s34.pitSet[c.actor] = 1 end
  end
  for _, c in ipairs(o.cells) do
    if c.actor and not (c.actor.m and c.actor.m.ring) then st.s34.pitSet[c.actor] = 2 end
    if c.rim then st.s34.pitSet[c.rim] = 2 end
  end
end

-- ---- the saved state ------------------------------------------------------------------------------------------------
-- (a + state name is "namespace.name" of word characters and dots: "plus:" and any other mark become "_")
function M.keyOf(roomName, id) return ("str34.%s.%s"):format(tostring(roomName or "?"):gsub("^plus:", ""):gsub("[^%w_]", "_"), tostring(id):gsub("[^%w_%.]", "_")) end
local function roomKey(st) return tostring(st.f and st.f.rec and st.f.rec.name or "?") end
function M.varKey(st, id) return M.keyOf(roomKey(st), id) end
local function getVar(st, id) local ok, v = pcall(st.session.store.var, st.session.store, M.varKey(st, id)); return ok and v or nil end
local function setVar(st, id, v) pcall(st.session.store.setVar, st.session.store, M.varKey(st, id), v) end
local function split(s) local t = {}; for w in tostring(s or ""):gmatch("[^,]+") do t[#t + 1] = w end; return t end

-- strength2: the `_done` flags (a record per site obstacle in the + state)
function M.setDone(st, id) pcall(st.session.store.setFlag, st.session.store, M.keyOf(roomKey(st), id .. "_done"), true) end
-- the PLUS UX registry (plus/ux/ObjectHints): the STRENGTH symbol over a crevice / a broken stair, by KIND (a boulder
-- is already there) - registered here, never through an obstacle's `hint` (that field is a room's TEXT KEY). A done
-- one is spent through the registry's own rule (`alive = false`): a crossable crevice, a wedged slot and its boulder.
do
  local okO, OH = pcall(require, "src.colosseum.plus.ux.ObjectHints")
  if okO and type(OH) == "table" and type(OH.KIND) == "table" then
    OH.KIND.crevice = OH.KIND.crevice or { icon = "hm", hm = "strength", y = 4 }
    OH.KIND.stepslot = OH.KIND.stepslot or { icon = "hm", hm = "strength", y = 14 }
  end
end
-- a crevice is crossable when one line of cells across it (along `cross`, default z) is all filled
function M.crossable(o)
  local w, d = o.def.w or M.CELL, o.def.d or M.CELL
  local nx, nz = math.max(1, floor(w / M.CELL + 0.5)), math.max(1, floor(d / M.CELL + 0.5))
  local alongZ = (o.def.cross or "z") == "z"
  for a = 0, (alongZ and nx or nz) - 1 do
    local all = true
    for b = 0, (alongZ and nz or nx) - 1 do
      local i, j = alongZ and a or b, alongZ and b or a
      local c = o.cells[j * nx + i + 1]
      if not (c and c.filled) then all = false end
    end
    if all then return true end
  end
  return false
end

-- the cells of a crevice: { cx, cz, n }
function M.cells(def)
  local w, d = def.w or M.CELL, def.d or M.CELL
  local nx, nz = math.max(1, floor(w / M.CELL + 0.5)), math.max(1, floor(d / M.CELL + 0.5))
  local out = {}
  for j = 0, nz - 1 do for i = 0, nx - 1 do
    out[#out + 1] = { cx = def.x - (nx * M.CELL) / 2 + (i + 0.5) * M.CELL, cz = def.z - (nz * M.CELL) / 2 + (j + 0.5) * M.CELL, n = #out + 1 }
  end end
  return out
end

-- the ramp a wedged boulder makes (shared with the checker)
function M.slotRamp(def) return require("src.colosseum.plus.hm.StrengthReach34").slotRamp(def) end

-- ---- colliders ------------------------------------------------------------------------------------------------------
local function applyColliders(st)
  local coll = st.coll
  if not coll then return end
  for _, o in ipairs(st.list) do
    if o.kind == "crevice" and o.cells then
      for _, c in ipairs(o.cells) do
        local h = M.CELL / 2
        coll:setDyn(("s34_%s_%d"):format(o.id, c.n), (not c.filled and not c.taking) and { c.cx - h, c.cz - h, c.cx + h, c.cz + h } or nil)
      end
    elseif o.kind == "stepslot" and o.wedged and coll.ramps then
      local have = false
      for _, r in ipairs(coll.ramps) do if r.s34 == o.id then have = true end end
      if not have then local r = M.slotRamp(o.def); r.s34 = o.id; coll.ramps[#coll.ramps + 1] = r end
    end
  end
  for _, b in ipairs(st.s34 and st.s34.boxes or {}) do coll:setDyn("s34f_" .. b.e.id, { x = b.e.x, z = b.e.z, r = 5 }) end
  st.s34coll = coll
end

-- ---- build (HmObstacles.build hook) --------------------------------------------------------------------------------
function M.build(st, session, f)
  st.s34 = { marks = {} }
  local any = false
  for _, o in ipairs(st.list) do
    if o.kind == "crevice" then
      any = true
      o.cells = M.cells(o.def)
      local filled = {}
      for _, n in ipairs(split(getVar(st, o.id))) do filled[tonumber(n) or -1] = true end
      for _, c in ipairs(o.cells) do c.filled = filled[c.n] or false end
      M.drawCells(st, o)
      if M.crossable(o) then o.alive = false end
      o.actor = nil
    elseif o.kind == "stepslot" then
      any = true
      local q = floor(((o.def.f or 0) % 360 + 45) / 90) % 4
      o.stub = lookActor(st, Look().ledge(st.f, o.id, o.def.w or 48, o.def.h or 16), o.x, o.y or 0, o.z, q * 90, o)
        or addActor(st, actorOf(st, "s34_stub", { o.def.h or 16 }, o.x, o.y or 0, o.z, q * 90), o)
      local by = getVar(st, o.id)
      if by then o.wedged = true; o.by = by end
    end
  end
  -- boulders: the ones a saved crevice swallowed are gone; a saved wedge's boulder sits in its slot as a step
  for _, o in ipairs(st.list) do
    if o.kind == "boulder" then
      for _, c in ipairs(st.list) do
        if c.kind == "crevice" then
          for _, n in ipairs(split(getVar(st, c.id .. ".by"))) do if n == o.id then o.alive = false; o.sunk = true end end
        elseif c.kind == "stepslot" and c.wedged and c.by == o.id then
          o.x, o.z, o.fixed = c.x, c.z, true
          o.alive, c.alive = false, false -- (strength2: spent - plus/ux's registry)
          if o.actor and st.s34 then st.s34.all = st.s34.all or {}; st.s34.all[o.actor] = true end
          if o.actor then o.actor.x, o.actor.z, o.actor.y = c.x, c.z, (o.y or 0) + (c.def.h or 16) * M.STEP_TOP - M.BOULDER_TOP end
        end
      end
      if o.sunk and o.actor then dropActor(st, o.actor); o.actor = nil end
      if st.coll and (o.sunk or o.fixed) then st.coll:setDyn("hm_" .. o.id, nil) end
      -- strength2: every boulder (but one wearing a disc piece) in the room's own rock - rounded, lumpy, textured
      if o.actor and not o.def.piece and o.def.look34 ~= false then
        local okB, mb = pcall(function() return Look().boulder(st.f, o.id) end)
        if okB and mb and mb.mesh then o.actor.m = mb; o.actor.clip = false; M.stats.skinnedBoulders = (M.stats.skinnedBoulders or 0) + 1 end
      end
      if o.alive and not o.fixed and o.def.marks ~= false and o.actor then
        local mk = addActor(st, actorOf(st, "s34_marks", nil, o.x, o.actor.y or o.y or 0, o.z, 0), o)
        if mk then st.s34.marks[o] = mk; any = true end
      end
    end
  end
  -- the sites' finds: the disc's own item box (road/RoadFinds' chest, by reference) at the spot, at the ledge's height
  -- for a shelf; registered with RoadFinds so A opens it with its clip (an + room draws no box for a plain find)
  local set = session.field and session.field.roomSet and session.field:roomSet(f)
  for _, e in ipairs(set and set.finds or {}) do
    if e.str34 and not e.hidden then
      pcall(function()
        local RF = require("src.colosseum.plus.road.RoadFinds")
        local m, row = RF.chestModel(f)
        if not (m and m.mesh) then return end
        local FA = require("src.colosseum.field.FieldActor")
        local a = FA.new(m, row, e.x, e.y or 0, e.z, e.f or 180)
        a.row, a.radius, a.s34 = nil, 0, true
        local taken = session.store:flag(RF.flag(e.id))
        pcall(require("src.colosseum.models.BoxOpen11").hold, a, taken or false)
        RF.actors = RF.actors or {}
        RF.actors[e.id] = a
        addActor(st, a)
        st.s34.boxes = st.s34.boxes or {}
        st.s34.boxes[#st.s34.boxes + 1] = { a = a, e = e }
        if st.coll then st.coll:setDyn("s34f_" .. e.id, { x = e.x, z = e.z, r = 5 }) end
        any = true
      end)
    end
  end
  if any then applyColliders(st) end
  st.s34.any = any
  M.stats.builds = M.stats.builds + 1
end

-- an obstacle the field must not push / face (a wedged or sunk boulder; crevice / slot handled here)
function M.inert(o) return o.fixed or o.sunk or false end

-- ---- the push (HmObstacles.push hook): nil = the normal rules; true / false = decided here ---------------------------
function M.push(st, o, tx, tz, dx, dz)
  if o.fixed or o.sunk then M.stats.refused = M.stats.refused + 1; return false end
  for _, c in ipairs(st.list) do
    if c.kind == "crevice" and c.cells then
      for _, cell in ipairs(c.cells) do
        if not cell.filled and not cell.taking and abs(cell.cx - tx) <= 6 and abs(cell.cz - tz) <= 6 then
          -- into the crevice: it slides to the cell's centre, then drops
          cell.taking = true
          o.fixed = true
          o.move = { fx = o.x, fz = o.z, tx = cell.cx, tz = cell.cz, t = 0, spin = (dx ~= 0) and dx or dz, fill = { c = c, cell = cell } }
          if st.coll then st.coll:setDyn("hm_" .. o.id, nil) end
          M.pushFx(st, o, dx, dz)
          log(("boulder %s -> crevice %s cell %d"):format(o.id, c.id, cell.n))
          return true
        end
      end
    end
  end
  return nil
end

-- the look of a push: Wes leans in, grind, dust, a light shake
function M.pushFx(st, o, dx, dz)
  M.stats.pushFx = M.stats.pushFx + 1
  sound(st, M.GRIND_SOUND)
  st.s34 = st.s34 or { marks = {} }
  st.s34.shake = { t = 0, d = 0.35, a = M.SHAKE }
  st.s34.lean = { t = 0, d = 0.5, dx = dx, dz = dz }
  st.s34.dust = (st.s34.dust or 0) + 1
  if not Anim.busy() then
    pcall(function()
      local a2 = Anim.start(st.f, nil, { o.x, o.y or 0, o.z }, "push")
      a2.t, a2.short = Anim.HIT_AT, true
    end)
  end
end

-- a boulder came to rest (HmObstacles.update hook; mv = the finished move)
function M.landed(st, o, mv)
  if mv and mv.fill then
    st.s34.drops = st.s34.drops or {}
    st.s34.drops[#st.s34.drops + 1] = { o = o, t = 0, c = mv.fill.c, cell = mv.fill.cell, y0 = o.actor and o.actor.y or (o.y or 0) }
    return
  end
  for _, s in ipairs(st.list) do
    if s.kind == "stepslot" and not s.wedged and (o.x - s.x) ^ 2 + (o.z - s.z) ^ 2 < 9 then
      s.wedged, s.by = true, o.id
      o.fixed = true
      if st.coll then st.coll:setDyn("hm_" .. o.id, nil) end
      st.s34.settles = st.s34.settles or {}
      st.s34.settles[#st.s34.settles + 1] = { o = o, s = s, t = 0, y0 = o.actor and o.actor.y or (o.y or 0) }
      setVar(st, s.id, o.id)
      M.setDone(st, s.id); M.setDone(st, o.id)
      s.alive = false; o.alive = false -- (spent: plus/ux's registry; the boulder's actor stays, Strength34 keeps it)
      if o.actor then st.s34.all = st.s34.all or {}; st.s34.all[o.actor] = true end
      applyColliders(st)
      M.stats.wedges = M.stats.wedges + 1
      sound(st, M.THUD_SOUND)
      st.s34.thudStop = M.THUD_S
      st.s34.shake = { t = 0, d = 0.4, a = M.SHAKE * 1.5 }
      log(("boulder %s wedged in %s (a step to %s u)"):format(o.id, s.id, tostring(s.def.h or 16)))
      pcall(function() st.session:toast(s.def.toast or "The boulder wedged into the broken stair - a step up!", 2.5) end)
      return
    end
  end
end

local function finishFill(st, d)
  local o, c, cell = d.o, d.c, d.cell
  cell.filled, cell.taking = true, nil
  o.alive, o.sunk = false, true
  if o.actor then dropActor(st, o.actor); o.actor = nil end
  local mk = st.s34.marks[o]; if mk then dropActor(st, mk); st.s34.marks[o] = nil end
  M.drawCells(st, c)
  local nums, bys = {}, split(getVar(st, c.id .. ".by"))
  for _, k in ipairs(c.cells) do if k.filled then nums[#nums + 1] = tostring(k.n) end end
  bys[#bys + 1] = o.id
  setVar(st, c.id, table.concat(nums, ","))
  setVar(st, c.id .. ".by", table.concat(bys, ","))
  if M.crossable(c) then M.setDone(st, c.id); c.alive = false end
  applyColliders(st)
  M.stats.fills = M.stats.fills + 1
  log(("crevice %s cell %d filled by %s"):format(c.id, cell.n, o.id))
  pcall(function() st.session:toast(c.def.toast or "The boulder dropped into the crevice and filled it!", 2.5) end)
end

-- pure: does an actor stand up from the floor (3), or lie on it (0: a plate, a rug, a decal)? pitfix1
M.FLAT_U = 2.5
function M.stands(a)
  local rec = a and a.m and a.m.rec
  local b1 = rec and rec.bmax
  return type(b1) == "table" and type(b1[2]) == "number" and b1[2] < M.FLAT_U and 0 or 3
end

-- ---- per frame (HmObstacles.update hook) ----------------------------------------------------------------------------
function M.update(session, f, st, dt)
  local s = st.s34
  if not s then local WP = package.loaded["src.colosseum.plus.hm.WesPush34"]; if WP then WP.w = 0 end; return end
  if s.any and st.coll and st.s34coll ~= st.coll then applyColliders(st); M.stats.restored = M.stats.restored + 1 end -- (a new collision object after a battle)
  if s.thudStop then s.thudStop = s.thudStop - dt; if s.thudStop <= 0 then s.thudStop = nil; pcall(function() require("src.colosseum.ColosseumAudio").stop(M.THUD_SOUND) end) end end
  -- strength2: our actors (pits, rims, fills, ledges, marks, boxes, a wedged boulder) back in a NEW npc list (a
  -- placeNpcs / + injection replaces f.npcs; HmObstacles keeps only live obstacles' actors)
  if s.all and f.npcs and s.npcsRef ~= f.npcs then
    local have = {}
    for _, a in ipairs(f.npcs) do have[a] = true end
    for a in pairs(s.all) do if not have[a] then f.npcs[#f.npcs + 1] = a; M.stats.readded = (M.stats.readded or 0) + 1 end end
    s.npcsRef = f.npcs
  end
  -- strength3: the pits draw LAST among the room's actors (their opening is cut in the depth buffer: a floor-level
  -- prop drawn after it showed over the chasm - played: the ore line's pale rail plates); Wes and Rui draw after anyway
  if s.pitSet and next(s.pitSet) and f.npcs and #f.npcs > 0 then
    -- in order: what lies flat on the floor (0), then the pits (1), then fills / rims (2), then all that STANDS (3) - pitfix1 (user
    -- 2026-12-30: "the pit the strength boulder is pushed into is the thing showing through the boulder"): a boulder, a person or a
    -- POKeMON drawn before a pit had the opening cut out of it wherever it stood in front of the hole
    local ok, seen2, last = true, false, 0
    for _, a2 in ipairs(f.npcs) do
      local r = s.pitSet[a2] or M.stands(a2)
      if r < last then ok = false; break end
      last = r
    end
    if not ok then
      local lists = { [0] = {}, {}, {}, {} }
      for _, a2 in ipairs(f.npcs) do local r = s.pitSet[a2] or M.stands(a2); local l = lists[r]; l[#l + 1] = a2 end
      for k = #f.npcs, 1, -1 do f.npcs[k] = nil end
      for r = 0, 3 do for _, a2 in ipairs(lists[r]) do f.npcs[#f.npcs + 1] = a2 end end
      M.stats.pitsLast = (M.stats.pitsLast or 0) + 1
    end
  end
  -- the marks follow their boulders
  for o, mk in pairs(s.marks) do
    if o.actor and o.alive and not o.fixed then mk.x, mk.z, mk.y = o.x, o.z, o.actor.y or mk.y; mk.hidden = o.actor.hidden
    else dropActor(st, mk); s.marks[o] = nil end
  end
  -- drops into a crevice
  for i = #(s.drops or {}), 1, -1 do
    local d = s.drops[i]
    d.t = d.t + dt
    local u = math.min(1, d.t / M.DROP_S)
    if d.o.actor then
      d.o.actor.y = d.y0 - 19 * u * u
      d.o.actor.facing = (d.o.actor.facing or 0) + dt * 90 * (1 - u)
    end
    if not d.thud and u >= 0.55 then
      d.thud = true
      sound(st, M.THUD_SOUND)
      s.thudStop = M.THUD_S
      s.shake = { t = 0, d = 0.5, a = M.SHAKE * 2 }
      pcall(function() local a2 = Anim.start(f, nil, { d.cell.cx, d.c.y or 0, d.cell.cz }, "smash"); a2.t, a2.short = Anim.HIT_AT, true end)
    end
    if u >= 1 then table.remove(s.drops, i); finishFill(st, d) end
  end
  -- wedged boulders settling into a step
  for i = #(s.settles or {}), 1, -1 do
    local d = s.settles[i]
    d.t = d.t + dt
    local u = math.min(1, d.t / M.SETTLE_S)
    local want = (d.o.y or 0) + (d.s.def.h or 16) * M.STEP_TOP - M.BOULDER_TOP
    if d.o.actor then d.o.actor.y = d.y0 + (want - d.y0) * u * u end
    if u >= 1 then table.remove(s.settles, i) end
  end
  -- strength2: Wes's PUSH POSE (hm/WesPush34: arms forward, leaning in - procedural, on his own skeleton) while he
  -- leans on a boulder with STRENGTH in use or one slides ahead of him; eased in / out
  local p = f.player
  local WP = require("src.colosseum.plus.hm.WesPush34")
  local want = 0
  if s.lean then s.lean.t = s.lean.t + dt; if s.lean.t < s.lean.d then want = 1 else s.lean = nil end end
  local sliding = false
  for _, o in ipairs(st.list) do
    if o.kind == "boulder" and o.move and not o.move.fill then sliding = true end
    -- contact distance: every free boulder's collider rides with the boulder itself, its rock's own size (round 1 put
    -- it at the push's target at once, and Wes walked into the rolling boulder - played: strip_i6dock frame 1; played
    -- round 2: synced only while sliding, the last frame's box stayed behind and closed a pocket's mouth)
    if o.kind == "boulder" and o.alive and not o.fixed and not o.sunk and st.coll and not (o.move and o.move.fill) then
      local h = M.CONTACT
      st.coll:setDyn("hm_" .. o.id, { o.x - h, o.z - h, o.x + h, o.z + h })
    end
  end
  if sliding then want = 1 end
  if want == 0 and st.strength and p and (f.speed or 0) > 0 and session.field:idle(f) then
    local HO = require("src.colosseum.plus.hm.HmObstacles")
    local o = HO.facing(st, p, { boulder = true }, 2.5)
    if o and not M.inert(o) then want = 1 end
  end
  if want > 0 and p and not s.poseReady then
    local okP, ready = pcall(function()
      local FA = require("src.colosseum.field.FieldActor")
      local idx = FA.roleClip(p.m, type(p.crow) == "table" and p.crow or nil, "idle")
      return WP.prepare(p, FA.clip(p.m, idx) or nil)
    end)
    s.poseReady = okP and ready and true or "no"
    log("push pose: " .. tostring(s.poseReady) .. " " .. tostring(WP.stats.why))
  end
  local w0 = WP.w or 0
  -- strength3: small steps in time with the slide (the feet trade places once per push); still while he only leans
  if sliding then s.stepT = (s.stepT or 0) + dt; WP.step = 0.5 - 0.5 * math.cos(math.min(1, s.stepT / M.PUSH_STEP_S) * math.pi + (s.stepFrom or 0) * math.pi)
  elseif s.stepT then s.stepFrom = ((s.stepFrom or 0) + 1) % 2; s.stepT = nil end
  local target = (want > 0 and s.poseReady == true) and 1 or 0
  WP.w = w0 + (target - w0) * math.min(1, dt * 9)
  if WP.w < 0.002 then WP.w = 0 end
  M.stats.poseW = math.max(M.stats.poseW or 0, WP.w)
  -- the light camera shake
  if s.shake and f.camTarget then
    s.shake.t = s.shake.t + dt
    if s.shake.t < s.shake.d then
      local k = (1 - s.shake.t / s.shake.d) * s.shake.a
      local ox, oy = (math.random() - 0.5) * k, (math.random() - 0.5) * k * 0.6
      f.camTarget = { f.camTarget[1] + ox - (s.shakeOx or 0), f.camTarget[2] + oy - (s.shakeOy or 0), f.camTarget[3] }
      s.shakeOx, s.shakeOy = ox, oy
      M.stats.shakeFrames = (M.stats.shakeFrames or 0) + 1
    else
      if s.shakeOx then f.camTarget = { f.camTarget[1] - s.shakeOx, f.camTarget[2] - (s.shakeOy or 0), f.camTarget[3] } end
      s.shake, s.shakeOx, s.shakeOy = nil, nil, nil
    end
  end
  -- the first-time hint: leaning on a boulder without STRENGTH in use
  if not st.strength and p and session.field:idle(f) and (f.speed or 0) > 0 then
    local HO = require("src.colosseum.plus.hm.HmObstacles")
    local o = HO.facing(st, p, { boulder = true }, 2.5)
    if o and not M.inert(o) and not (o.def and o.def.free) then -- cpmine5: a `free` boulder needs no STRENGTH (no hint)
      s.hintT = (s.hintT or 0) + dt
      if s.hintT >= M.HINT_S and not s.hinted then
        s.hinted = true
        local seen = false
        pcall(function() seen = session.store:flag(M.HINT_FLAG) end)
        if not seen then
          pcall(function() session.store:setFlag(M.HINT_FLAG, true) end)
          M.stats.hints = M.stats.hints + 1
          pcall(function() session:toast(M.HINT_TEXT, 4) end)
          log("first-time hint shown")
        end
      end
    else s.hintT = 0 end
  end
end
M.HINT_TEXT = "It's a big boulder... STRENGTH could move it. (A beside it)"

-- ---- a boulder that will not move (HmObstacles.pressA hook): offer to put every unsolved boulder back --------------
function M.stuck(session, f, st, o)
  local moved = false
  for _, b in ipairs(st.list) do
    if b.kind == "boulder" and b.alive and not b.fixed and ((b.x - b.def.x) ^ 2 + (b.z - b.def.z) ^ 2 > 1) then moved = true end
  end
  if not moved then pcall(function() session:toast("It won't budge that way.", 1.6) end); return end
  session.runner:start("hm.s34_reset", { interactive = true, fn = function(p)
    p.say("str34.stuck")
    if not p.yesno("str34.reset_ask") then return end
    M.reset(st)
    p.say("str34.reset_done")
  end })
end

-- every unsolved boulder back to its start (not one standing where Wes is)
function M.reset(st)
  local p = st.f and st.f.player
  local n = 0
  for _, b in ipairs(st.list) do
    if b.kind == "boulder" and b.alive and not b.fixed and not b.move then
      local hx, hz = b.def.x, b.def.z
      local onWes = p and abs((p.x or 0) - hx) < 15 and abs((p.z or 0) - hz) < 15
      if not onWes and ((b.x - hx) ^ 2 + (b.z - hz) ^ 2 > 1) then
        b.x, b.z = hx, hz
        if b.actor then b.actor.x, b.actor.z = hx, hz end
        if st.coll then st.coll:setDyn("hm_" .. b.id, { hx - 10.5, hz - 10.5, hx + 10.5, hz + 10.5 }) end
        n = n + 1
      end
    end
  end
  M.stats.resets = M.stats.resets + 1
  sound(st, M.GRIND_SOUND)
  log(("reset: %d boulders back"):format(n))
  pcall(require("src.colosseum.plus.hm.HmObstacles").checkSwitches, st)
  return n
end

-- the solved state for a room (journal / tests): { crevices = { id = { cells filled, of } }, steps = { id = by } }
function M.solved(store, roomName, room)
  local out = { crevices = {}, steps = {} }
  for _, o in ipairs(room and room.obstacles or {}) do
    local k = M.keyOf(roomName, o.id)
    if o.kind == "crevice" then local v = store:var(k); out.crevices[o.id] = { filled = #split(v), of = #M.cells(o) } end
    if o.kind == "stepslot" then out.steps[o.id] = store:var(k) end
  end
  return out
end

return M
