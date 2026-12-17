-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 2: ITEMS by the road (user request 2026-12-16: "visible ITEM BALLS/boxes and
-- HIDDEN items" on every segment).
--
-- A room (a road segment in ROAD units, any other + room in its own units) may list
--   finds = { { id, x, z, item = <disc item id>, n?, hidden?, piece? ("theme.id": the box / crate / sack seen),
--               f?, scale? } }
-- A visible find is a library piece (a crate, a sack, a barrel - the disc's own models cut by the asset library,
-- by reference) set on the ground; A in front of it opens it once. A HIDDEN find has no model: A on the spot
-- (within HIDDEN_R) finds it, as the other games' hidden items. Taken = the + flag `roads2._find_<id>` (saved
-- with the + state); a taken box stays (opened) but gives nothing again. PlusField.pressA asks here after the
-- field obstacles ("-- road2" line); on a road the pieces are placed by RoadPatch's decor pass (place()).

local M = {}
M.NS = "roads2"
M.REACH = 16           -- u in front of Wes for a box
M.BOX_R = 7            -- road3: a box's collider radius (Wes stands ~11 u from its centre, inside the reach)
M.FACE_DEG = 55
M.HIDDEN_R = 12        -- u around a hidden spot
M.PIECE = "outskirt.crate_weathered_b"
M.stats = { taken = 0, empty = 0, placed = 0 }

function M.flag(id) return M.NS .. "._find_" .. tostring(id) end

-- pure: the find Wes is at / facing (p = { x, z, facing }), list in the field's units; taken(id) -> bool
function M.pick(list, p, taken)
  local best, bd
  for _, e in ipairs(list or {}) do
    if type(e.x) == "number" and type(e.z) == "number" and e.item then
      local dx, dz = e.x - p.x, e.z - p.z
      local d = math.sqrt(dx * dx + dz * dz)
      local ok
      if e.hidden then ok = d <= M.HIDDEN_R
      else
        local bearing = math.deg(math.atan2(dx, dz))
        local diff = math.abs((bearing - (p.facing or 0) + 540) % 360 - 180)
        ok = d <= M.REACH and (d < 6 or diff <= M.FACE_DEG)
      end
      if ok and (not bd or d < bd) then best, bd = e, d end
    end
  end
  if best and taken and taken(best.id) then return best, true end
  return best, false
end

-- A pressed (PlusField): true when a find took the press
function M.pressA(s, f, set)
  if not (s and f and f.player and set and set.finds) then return false end
  local store = s.store
  local e, done = M.pick(set.finds, f.player, function(id) return store:flag(M.flag(id)) end)
  if not e then return false end
  if done then
    if e.hidden then return false end -- (a spot already searched: nothing to say)
    M.stats.empty = M.stats.empty + 1
    s.runner:start(M.NS .. ".find_empty", { interactive = true })
    return true
  end
  M.stats.taken = M.stats.taken + 1
  local id = e.id
  local chest = not e.hidden and M.actors[id] -- road4: the disc's item box (t_box_00) placed for this find
  if chest and not (chest.m and chest.m.anims) then chest = nil end
  s.runner:start(M.NS .. ".find_" .. (e.hidden and "hidden" or "box"), { interactive = true, fn = function(p)
    if chest and chest.boxMode ~= "open" then
      -- road4: the box OPENS first, as the disc's boxes do (models/BoxOpen11: clip 1 at 0.5 a tick + sound 0x3C2,
      -- Wes facing it and held still until the clip has run to its end), then the lines / item
      local BO = require("src.colosseum.models.BoxOpen11")
      local pl = f.player
      if pl then pl.facing = math.deg(math.atan2(chest.x - pl.x, chest.z - pl.z)) end
      p.lock()
      local done = false
      BO.start(chest, f.cache, function() done = true end)
      M.stats.opened = (M.stats.opened or 0) + 1
      local guard = 0
      repeat p.wait(1 / 60); guard = guard + 1 until done or guard > 600 or chest.boxMode ~= "opening"
      if not done then BO.hold(chest, true) end
      p.unlock()
    end
    if e.hidden then p.say("find_hidden") else p.say("find_box") end
    if p.giveItem(e.item, e.n or 1) then p.setFlag("_find_" .. id) end
  end })
  return true
end

-- the road's decor pass (RoadPatch.enterSegment via RoadDecor.build's "-- road2" line): the visible boxes as
-- library pieces on the terrain (road units)
-- road4: the disc's own ITEM BOX (Box25 kind 1, t_box_00: character file 0x377, its open clips) as a field model, by
-- reference (the player's cache) - nil when the disc model cannot be found (the round-2 crate piece stays then)
M.CHEST_FILE = 0x377
function M.chestModel(f)
  if not (f and f.index and f.modelRec) then return nil end
  local okI, BI = pcall(require, "src.colosseum.Box25Import")
  local file = okI and BI.MODEL_FILE and BI.MODEL_FILE[1] or M.CHEST_FILE
  for _, row in pairs(f.index.characters or {}) do
    if row.file == file and row.name then
      local okR, rec = pcall(f.modelRec, f, row.name, "field_common")
      if okR and rec then
        local okM, m = pcall(require("src.colosseum.field.FieldActor").model, f, rec)
        if okM and m and m.mesh and m.anims and #(m.anims.clips or {}) >= 3 then return m, row end
      end
    end
  end
  return nil
end

M.actors = {}
function M.place(st, f, content)
  local D = require("src.colosseum.plus.road.RoadDecor")
  local def = st.f and st.f.rec and st.f.rec.plusRoom
  M.actors = {}
  st.finds = {}
  local chestM, chestRow
  if M.CHEST ~= false then local okC, m, row = pcall(M.chestModel, f); if okC then chestM, chestRow = m, row end end
  local store = st.session and st.session.store
  for _, e in ipairs(def and def.finds or {}) do
    if not e.hidden and type(e.x) == "number" then
      local a
      if chestM and not e.piece then
        -- road4: the disc's item box, shut or (taken) held open - its clips run on RoadFinds.update
        local wx, wz = st.frame:toWorld(e.x, e.z)
        local y = st.coll:sample(wx, wz)
        a = require("src.colosseum.field.FieldActor").new(chestM, chestRow, wx, y, wz, st.frame:facingToWorld(e.f or 0))
        a.row = nil
        a.radius, a.roadDecor, a.lodKeep, a.drawFar = 0, true, true, 2600
        local okT, taken = pcall(store.flag, store, M.flag(e.id))
        pcall(require("src.colosseum.models.BoxOpen11").hold, a, okT and taken or false)
        st.decor[#st.decor + 1] = a
        M.stats.chests = (M.stats.chests or 0) + 1
      else
        -- road3: the crate's own collider (its cut box, r 27) kept Wes beyond the 16 u reach - no box could be opened; a small circle
        a = D.place(st, f, content, e.piece or M.PIECE, e.x, e.z, e.f or 0, e.scale or 1, false)
      end
      if a then
        a.find = e.id -- road4 (never merged: road/RoadMerge)
        M.actors[e.id] = a
        st.finds[#st.finds + 1] = a
        M.stats.placed = M.stats.placed + 1
        st.coll:addCircle(a.x, a.z, M.BOX_R)
      end
    end
  end
end

-- road4: the boxes' clips step (RoadPatch.updateSegment; decor actors are not field people, nothing else updates them)
function M.update(st, dt)
  for _, a in ipairs(st and st.finds or {}) do
    if a.update and a.m and a.m.anims and not a.hidden then pcall(a.update, a, dt) end
  end
end

return M
