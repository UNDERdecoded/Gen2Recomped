-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ IN THE FIELD: overlays on disc rooms, + rooms, and the script host.
--
-- Runs only in a COLOSSEUM+ run (PlusBoot). It never edits the field's code:
-- each frame it looks at the running field (host.game.screen) and
--   * OVERLAYS: adds the room's + NPCs and props as ordinary field actors (so
--     they draw, collide and can be faced with the field's own code), and
--     watches its + triggers and + doors (boxes / circles in room units);
--   * + ROOMS: a "plus:<name>" room is a room record that points at a disc
--     room's geometry and collision BY REFERENCE (the same cache files) with
--     the disc room's NPC rows, links and script left out, plus its own
--     entry points and + entities. Nothing is copied;
--   * TALK: A on a + NPC (keyboard / pad / the touch A button) starts its
--     script; everything else goes to the field as before;
--   * the SCRIPT HOST: what PlusScript's api asks for, done with the field's
--     own message box, YES / NO and choice list, bag, party, battles, warps.

local Content = require("src.colosseum.plus.PlusContent")

local P = {}
P.__index = P

P.TRIGGER_H = 20     -- default trigger half height
P.DOOR_R = 6         -- default door radius
P.WALK_SPEED = 30    -- + NPC scripted walk (units / s)
P.A_KEYS = { ["return"] = true, space = true, z = true, kpenter = true }

function P.new(session)
  return setmetatable({ s = session, injected = 0, talks = 0, triggers = 0, doors = 0, warps = 0, fadeA = 0 }, P)
end

-- the running field, or nil (viewer, battle, error screen)
function P:field()
  local h = self.s.host
  local g = h and h.game
  if not (g and g.mode == "field" and g.screen) then return nil end
  return g.screen
end

function P:content() return self.s.watcher.content end

-- ---- conditions ---------------------------------------------------------------------
function P:storyPoint(f)
  f = f or self:field()
  local fl = f and f.flags
  if not fl then return 0 end
  -- round 3: the milestones themselves (StoryFlags:storyPoint). `fl.story` is only the value
  -- of the last setStory (a story jump / the dev start) and goes stale as the story moves on:
  -- reading it first made story gates wrong in a normally played game.
  local ok, v = pcall(function() if fl.storyPoint then return fl:storyPoint() end return fl.story end)
  return ok and tonumber(v) or 0
end

function P:cond(c, f)
  if not c then return true end
  if c.clock ~= nil or c.phase ~= nil or c.raid ~= nil then return require("src.colosseum.plus.PlusCond").test(c, self:condCtx(f)) end -- daynight1: clock / phase / raid (plus/daynight/DayClock)
  -- round 8 (D-G1 / D-G6): compound and place conditions (plus/PlusCond)
  if c.all or c.any or c.credits ~= nil or c.visited or c.badges or c.discFlag or c.dev ~= nil then
    return require("src.colosseum.plus.PlusCond").test(c, self:condCtx(f))
  end
  if c.flag then
    local v = self.s.store:flag(c.flag)
    if c.is == false then return not v end
    return v
  end
  if c.story then return self:storyPoint(f) >= c.story end
  return true
end

-- round 8: what PlusCond reads (the + store, the disc story / flags, the visited places)
function P:condCtx(f)
  local me = self
  f = f or self:field()
  local kept = self._ctx602 -- droid602: one table a field (was a new table + five functions for every condition asked: 45 KB a frame in Phenac)
  if kept and self._ctxF602 == f then return kept end
  local ctx = {
    flag = function(k) return me.s.store:flag(k) end,
    story = function() return me:storyPoint(f) end,
    discFlag = function(id) local fl = f and f.flags; return fl and fl.test and fl:test(id) or false end,
    visited = function(room)
      local d = me.s.store.doc
      return type(d.road) == "table" and type(d.road.visited) == "table" and d.road.visited[room] == true
        or (f and f.rec and f.rec.name == room) or false
    end,
    badges = function() return require("src.colosseum.plus.hm.HmCore").badgeCount(me.s.store) end,
    dev = function() local okM, PM = pcall(require, "src.colosseum.plus.PlusMode"); return okM and PM.editorEnabled() or false end, -- polish6
  }
  self._ctx602, self._ctxF602 = ctx, f -- droid602
  return ctx
end

-- round 3: a condition in words (the editor's status list, the journal): nil when it holds
function P:condWhy(c, f)
  if not c or self:cond(c, f) then return nil end
  if c.clock ~= nil or c.phase ~= nil or c.raid ~= nil then return require("src.colosseum.plus.PlusCond").why(c, self:condCtx(f)) end -- daynight1
  if c.all or c.any or c.credits ~= nil or c.visited or c.badges or c.discFlag or c.dev ~= nil then
    return require("src.colosseum.plus.PlusCond").why(c, self:condCtx(f))
  end
  if c.flag then return ("needs + flag %s %s"):format(c.flag, c.is == false and "unset" or "set") end
  if c.story then return ("needs story point %d (now %d)"):format(c.story, self:storyPoint(f)) end
  return "condition not met"
end

-- round 3: CHARACTER DISTANCE (render/gfx Gfx.lodSkip) leaves out people far from the
-- camera; a + NPC is placed for a reason (a quest giver, a trainer), so it is always
-- drawn when its conditions hold. Wrapped from here once (no shared-file edit).
function P.installLod()
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  if type(Gfx) ~= "table" or type(Gfx.lodSkip) ~= "function" or Gfx._plusLod then return Gfx ~= nil and Gfx._plusLod end
  local o = Gfx.lodSkip
  Gfx.lodSkip = function(a, ...)
    if type(a) == "table" and a.plus and not P.lodOff then return false end
    return o(a, ...)
  end
  Gfx._plusLod = true
  return true
end

-- ---- + rooms ------------------------------------------------------------------------
-- the field's room index of a disc room name or a "plus:" id (+ rooms are
-- appended to the field's room list the first time they are needed)
function P:roomIndex(f, name)
  if type(name) ~= "string" then return nil end
  if name:sub(1, 5) ~= "plus:" then
    for i, rec in ipairs(f.rooms) do if rec.name == name and rec.archive == name then return i end end
    for i, rec in ipairs(f.rooms) do if rec.name == name or rec.archive == name then return i end end
    return nil
  end
  for i, rec in ipairs(f.rooms) do if rec.plusRoom and rec.name == name then return i end end
  local def = self:content().rooms[name]
  if not def then return nil end
  local base
  for _, rec in ipairs(f.rooms) do if rec.name == def.base then base = rec; break end end
  if not base then return nil end
  local rec = {}
  for k, v in pairs(base) do rec[k] = v end -- references only: file, ccd, archive, bounds
  local entries = {}
  local baseEntries = base.field and base.field.entries or {}
  for i, e in ipairs(def.entries) do
    local b = e.base and baseEntries[e.base]
    if b then entries[i] = { b[1], b[2], b[3], f = b.f or 0 }
    else entries[i] = { e[1] or 0, e[2] or 0, e[3] or 0, f = e[4] or e.f or 0 } end
  end
  rec.name, rec.plusRoom, rec.plusBase = name, def, base.name
  rec.field = { entries = entries, npcs = {}, links = {}, rid = nil }
  f.rooms[#f.rooms + 1] = rec
  return #f.rooms
end

-- the entity set of the room on screen
function P:roomSet(f)
  local rec = f.rec
  if not rec then return nil end
  if rec.plusRoom then
    local def = self:content().rooms[rec.name] or rec.plusRoom
    if not def._unbury1 then local okU, eU = pcall(function() require("src.colosseum.plus.polish.Unbury1").room(def) end); if not okU then rawset(def, "_unbury1", true); self.unburyErr = tostring(eU) end end -- unbury1: loose pieces standing inside the rock go to its foot
    -- round 6: a road segment's people / zones / doors are in road units: their world copies
    if type(def.segment) == "table" then
      local RF = require("src.colosseum.plus.road.RoadFrame")
      local okW, set = pcall(RF.worldSet, def, RF.of(def, f))
      if okW then return set end
    end
    return def
  end
  return self:content().overlays[rec.name]
end

-- ---- overlay actors -----------------------------------------------------------------
function P:removeActors(f)
  local keep = {}
  for _, a in ipairs(f.npcs or {}) do if not a.plus then keep[#keep + 1] = a end end
  f.npcs = keep
end

function P:modelFor(f, e)
  if e.piece then return require("src.colosseum.plus.assets.PiecesField").model(self, f, e) end -- assets1: a library piece (assets/Pieces)
  local Actor = require("src.colosseum.field.FieldActor")
  if e.char then
    local row = f:character(e.char)
    local rec = row and f:modelRec(row.name, f.rec.archive)
    if not rec then return nil, nil, "character row " .. tostring(e.char) .. " has no model" end
    return Actor.model(f, rec), row
  end
  if type(e.model) == "string" and e.model:sub(1, 5) == "plus:" then -- round 4: an original Blender model (PlusModelImport)
    local MI = require("src.colosseum.plus.PlusModelImport")
    local okM, m, why = pcall(MI.fieldModel, f, e.model, self:content())
    if not okM then return nil, nil, "plus model " .. e.model .. ": " .. tostring(m) end
    if not m then return nil, nil, tostring(why) end
    return m, nil
  end
  local rec = f:modelRec(e.model, f.rec.archive)
  if not rec then return nil, nil, "model " .. tostring(e.model) .. " is not in the cache" end
  return Actor.model(f, rec), nil
end

function P:inject(f)
  f._plusCut = true -- cptc1: this field belongs to a Heart of Orre session (polish/CutAway1)
  self:removeActors(f)
  local set = self:roomSet(f)
  local prev1 = self.npcIndex or {}
  self.npcIndex = {}
  self.lastErrors = {}
  self.why = {}       -- round 3: entity id -> "shown" | why it is absent (editor / journal)
  self.missing = 0
  if not set then return end
  local Actor = require("src.colosseum.field.FieldActor")
  local FC = require("src.colosseum.field.FieldCollision")
  for _, list in ipairs({ "npcs", "props" }) do
    for _, e in ipairs(set[list] or {}) do
      local whyNot = self:condWhy(e.when, f)
      if whyNot and e._leave1 and prev1[e.id] and self.s.runner:busy() then whyNot = nil end -- leave1: never in the middle of a scene
      if whyNot then self.why[e.id] = "absent: " .. whyNot end
      if not whyNot then
        local m, row, err = self:modelFor(f, e)
        if m and m.mesh then
          local a = Actor.new(m, row, e.x, e.y, e.z, e.f or 0)
          do local sp = list == "npcs" and self.sightPost; if sp and sp.id == e.id and sp.room == (f.rec and f.rec.name) then a.x, a.y, a.z, a.facing = sp.x, sp.y or a.y, sp.z, sp.facing or a.facing end end -- sight2: after the battle he still stands by Wes
          local y = f.coll and f.coll:floorAt(a.x, a.z, a.y + FC.STEP, FC.STEP * 2)
          if e.piece == "original.lily_pads" then y = nil end -- lily1: they swim (the floor under them is the pond's bed)
          if y and math.abs(y - a.y) < FC.STEP * 2 then a.y = y end
          a.plus = e
          a.plusKind = list
          a.plusId = e.id
          if list == "props" and e.solid == false then a.radius = 0 end
          if e.piece then pcall(require("src.colosseum.plus.assets.PiecesField").place, f, e, a) end -- assets1: the piece's collision
          f.npcs[#f.npcs + 1] = a
          self.npcIndex[e.id] = a
          self.injected = self.injected + 1
          self.why[e.id] = "shown"
        else
          local why = tostring(err or (m and m.err) or "no mesh")
          self.lastErrors[#self.lastErrors + 1] = ("%s %s: %s"):format(list, e.id, why)
          self.why[e.id] = "absent: model - " .. why
          self.missing = self.missing + 1
        end
      end
    end
  end
end

-- round 3: did any entity's `when` flip since the last injection? (a quest flag set by a
-- script, the story moving on): the entity appears / goes without a room change
P.RECHECK = 1.0
function P:condsChanged(f)
  local set = self:roomSet(f)
  if not set then return false end
  for _, list in ipairs({ "npcs", "props" }) do
    for _, e in ipairs(set[list] or {}) do
      local shown = self.npcIndex and self.npcIndex[e.id] ~= nil
      local ok = self:cond(e.when, f)
      if ok ~= shown and not (shown and e._leave1 and self.s.runner:busy()) and not (ok and self.why and self.why[e.id] and self.why[e.id]:find("model")) then return true end
    end
  end
  return false
end

-- round 3: every + entity of the room and its status (the editor's list, the journal, logs)
function P:statusList(f)
  f = f or self:field()
  local out = {}
  local set = f and self:roomSet(f)
  if not set then return out end
  for _, list in ipairs({ "npcs", "props", "triggers", "doors", "zones" }) do
    for _, e in ipairs(set[list] or {}) do
      local st = self.why and self.why[e.id]
      if list ~= "npcs" and list ~= "props" then st = self:condWhy(e.when, f) and ("off: " .. self:condWhy(e.when, f)) or "on" end
      out[#out + 1] = { id = e.id, kind = list, status = st or "not placed yet", src = e._src }
    end
  end
  return out
end

-- ---- per frame ----------------------------------------------------------------------
function P:idle(f)
  local ev = f.events
  if f.battle or not ev or ev:busy() then return false end
  if f.bag and f.bag.ui then return false end
  if self.s.runner:busy() then return false end
  return true
end

local function insideBox(t, p)
  return math.abs(p.x - t.x) <= t.w and math.abs(p.z - t.z) <= t.d and math.abs(p.y - t.y) <= (t.h or P.TRIGGER_H)
end

function P:update(dt)
  local f = self:field()
  if f ~= self.f then self.f, self.npcsRef, self.roomRef = f, nil, nil; self.restored = self.restored end
  if not f or not f.player then return end
  -- a continued + run that was in a + room goes back there (once)
  if not self.restored then
    self.restored = true
    local r = self.s.store.doc.room
    local okC = pcall(function() return require("src.colosseum.plus.PlusContinue").restore(self, f) end) -- legends r2: + room continue by the twin record (plus/PlusContinue)
    if okC then r = nil end -- legends r2
    if type(r) == "table" and type(r.id) == "string" and r.id:sub(1, 5) == "plus:" then
      local ix = self:roomIndex(f, r.id)
      if ix then self.lastWarp = { room = r.id, entry = r.entry or 1 }; f:loadRoom(ix, r.entry or 1) end
    end
  end
  pcall(function() local PC = require("src.colosseum.plus.PlusContinue"); PC.watch(self, f); if self.contPlace then PC.place(self, f) end end) -- legends r2: the twin continue record
  -- round 3: + people are exempt from CHARACTER DISTANCE (once Gfx is loaded)
  if not self.lodDone then self.lodDone = P.installLod() end
  -- round 3: a + entity whose model was not ready / a condition that changed: look again every P.RECHECK s
  self.recheckT = (self.recheckT or 0) + dt
  if self.recheckT >= P.RECHECK then
    self.recheckT = 0
    if (self.missing or 0) > 0 or self:condsChanged(f) then self.dirty = true end
  end
  -- the room or its actor list was rebuilt (placeNpcs makes a new table): inject again
  if f.npcs ~= self.npcsRef or f.rec ~= self.roomRef or self.dirty then
    local roomChanged = f.rec ~= self.roomRef
    self:inject(f)
    self.npcsRef, self.roomRef, self.dirty = f.npcs, f.rec, false
    if roomChanged then
      self.inside = {}
      self.armedDoors = false
      local st = self.s.store
      st.doc.room = { id = f.rec.name, entry = f.entryIx or 1 }
      st.dirty = true
      if self.pendingWarp and self.pendingWarp.to == f.rec.name then
        -- round 8: a + door's arrival spot in a disc room (`to.at = { x, z, f }`: outside the gym's door)
        local at = self.pendingWarp.at
        if at and f.player then
          local p = f.player
          p.x, p.z, p.facing = at[1], at[2], at[3] or p.facing
          local y = f.coll and f.coll.floorAt and f.coll:floorAt(at[1], at[2], (p.y or 0) + 60, 120)
          if y then p.y = y end
          f.camTarget = { p.x, p.y + 9, p.z }
          if f.partner then f.partner.x, f.partner.y, f.partner.z = p.x, p.y, p.z + 8 end
          if self.lastWarp and self.lastWarp.room == f.rec.name then self.lastWarp.at = at end -- play1: an original-geometry room spawns Wes again (hm/HmGround), which lost this spot
        end
        local cb = self.pendingWarp.cb
        self.pendingWarp = nil
        if cb then self.afterWarpCb = cb end
      end
    end
  end
  -- e14fin: a SAME-ROOM warp (E14's folding room: p.warp to the room Wes stands in) never changes f.rec, so the branch
  -- above never handed on its afterWarp - the script thread hung and Wes stayed locked (found in play). Hand it on once
  -- that warp's fade has run.
  do
    local pw = self.pendingWarp
    if pw and f.rec and f.events and pw.to == f.rec.name and f.rec == self.roomRef then
      if f.events.phase then pw.seen = true
      elseif pw.seen then self.pendingWarp = nil; if pw.cb then self.afterWarpCb = pw.cb end end
    end
  end
  -- a warp finished (the fade-in ended)
  if self.afterWarpCb and not (f.events and f.events.phase) then
    local cb = self.afterWarpCb
    self.afterWarpCb = nil
    cb()
  end
  self:updateWalks(dt, f)
  self:updateFade(dt)
  -- round 7: field obstacles of this room (hm/HmObstacles: rocks, boulders, switches, gates, dark rooms)
  do local okH, eH = pcall(require("src.colosseum.plus.hm.HmObstacles").update, self.s, f, dt); if not okH then self.hmError = tostring(eH) end end
  pcall(require("src.colosseum.plus.assets.PiecesField").frame, f) -- assets1: library pieces' box colliders in the current collision -- townfit3: .tick -> .frame (also drops the boxes of pieces that went)
  pcall(require("src.colosseum.plus.town.TownSpawn").tick, self, f) -- town1: + people of the disc towns (and Wes's arrival) out of walls / buildings / props (plus/town/TownSpawn)
  pcall(require("src.colosseum.plus.PlusShadow").install, f) -- r11: + Shadow rows for the party's purification (field side)
  do local U = require("src.colosseum.plus.PlusUnder11"); pcall(U.install); pcall(U.tick, self.s, f) end -- r11: the Under as a + FAST TRAVEL place once visited
  -- round 8: the game's own door models on + doors (`look`, hm/HmDoor: open clip + sound on approach)
  do
    local me = self
    local okD, eD = pcall(require("src.colosseum.plus.hm.HmDoor").update, self.s, f, self:roomSet(f), function(c) return me:cond(c, f) end)
    if not okD then self.doorError = tostring(eD) end
  end
  pcall(require("src.colosseum.plus.polish.DoorStepB").update, self, f, self:roomSet(f), dt) -- polishB: stop -> open -> walk in at a `stepIn` door (polish/DoorStepB)
  pcall(require("src.colosseum.plus.polish.DoorHall").update, self, f, self:roomSet(f), dt) -- cpdoor1: Wes walks over the threshold / out of the door he came through (polish/DoorHall)
  pcall(require("src.colosseum.plus.polish.SceneClearA").tick, self, f) -- polishA: a disc scene in a disc town plays without the + overlay pieces (the Stand truck drove into gym 2; polish/SceneClearA)
  pcall(require("src.colosseum.plus.sewer.Sewer").tick, self, f, dt) -- sewer1: Phenac's water off while I2's Waterworks are broken (drained / refilled on screen), the Waterworks' falls (plus/sewer)
  pcall(require("src.colosseum.plus.ux.TouchText").tick, self, f) -- touchtext1: no text on walking into a thing (A only), no SURF ask on bumping water (ux/TouchText)
  do local okRM, eRM = pcall(require("src.colosseum.plus.road.RoadMore1").tick, self.s, f, dt); if not okRM then self.roadMoreError = tostring(eRM) end end -- roadkit1: places found, trees chopped, timed runs (road/RoadMore1)
  pcall(require("src.colosseum.plus.road.RoadHm1").tick, self.s, f, dt) -- roadhm1: an unbroken road crack / drift keeps Wes out (road/RoadHm1)
  -- triggers and doors: entered this frame, field idle
  local set = self:roomSet(f)
  if set and not self.editing and self:idle(f) then
    local p = f.player
    self.inside = self.inside or {}
    for _, t in ipairs(set.triggers or {}) do
      local now = self:cond(t.when, f) and insideBox(t, p)
      do local okT, TT = pcall(require, "src.colosseum.plus.ux.TouchText"); if okT then local okG, g = pcall(TT.gate, self, t, f, now); if okG then now = g end end end -- touchtext1: looks open on A only; contact events re-arm only clear of the box (ux/TouchText)
      local onceKey = t.once and (t.script:match("^([^%.]+)") .. "._once_" .. t.id) or nil
      if now and not self.inside[t.id] and not (onceKey and self.s.store:flag(onceKey)) then
        self.triggers = self.triggers + 1
        if onceKey then self.s.store:setFlag(onceKey, true) end
        self.s.runner:start(t.script, { interactive = true, arg = { trigger = t.id } })
      end
      self.inside[t.id] = now
    end
    local any = false
    for _, d in ipairs(set.doors or {}) do
      local dx, dz = p.x - d.x, p.z - d.z
      local inD = self:cond(d.when, f) and dx * dx + dz * dz <= (d.r or P.DOOR_R) ^ 2 and math.abs(p.y - d.y) < (d.h or P.TRIGGER_H) -- round 8: d.h (a road door on uneven terrain)
      if inD and d.look then local okW, rdy = pcall(require("src.colosseum.plus.polish.PolishDoorWalkC").ready, d, f); if okW and rdy == false then inD = false; any = true; d = { x = d.x, y = d.y, z = d.z } end end -- polishC: stop -> the panel opens -> walk in (d: a stand-in, no locked lines while held)
      if d.look then local okG, g = pcall(require("src.colosseum.plus.polish.DoorHall").gate, d, f, inD and self.armedDoors); if okG and g == true then inD = true elseif okG and g == false then inD = false; any = true; d = { x = d.x, y = d.y, z = d.z } end end -- cpdoor1: over the threshold first - the room change comes once Wes is in the hall (polish/DoorHall)
      -- round 10 (user): a LOCKED gym's door says why (once per approach): "The ... is locked." + what opens it
      if not inD and d.when ~= nil and dx * dx + dz * dz <= (d.r or P.DOOR_R) ^ 2 and math.abs(p.y - d.y) < (d.h or P.TRIGGER_H) then
        local pages = self:lockedLines(d, f)
        if pages then
          any = true
          if self.armedDoors then
            self.armedDoors = false
            self.lockedShown = (self.lockedShown or 0) + 1
            local h = self.hostApiCache or self:hostApi()
            self.hostApiCache = h
            h.text(pages, function() end)
          end
        end
      end
      if inD then
        any = true
        if self.armedDoors then
          self.doors = self.doors + 1
          self.armedDoors = false
          self:warp(d.to.room, d.to.entry or 1)
          if self.pendingWarp and type(d.to.at) == "table" then self.pendingWarp.at = d.to.at end
          -- round 9: `to.building` = an asset-library building's id: come out of its door wherever it now stands
          if self.pendingWarp and type(d.to.building) == "string" then
            local okB, B = pcall(require, "src.colosseum.plus.assets.Buildings")
            local ex = okB and B.exits and B.exits[d.to.building]
            if ex then self.pendingWarp.at = { ex[1], ex[2], ex[3] } end
          end
          -- round 8: an underwater room's way up: Wes comes back riding (hm/HmSurf)
          if d.surface then pcall(function() require("src.colosseum.plus.hm.HmSurf").surface(self.s, nil, d.to.room) end) end
          break
        end
      end
    end
    if not any then self.armedDoors = true end
    self:updateZones(dt, f, set)
    -- kyogre9 (PLUSUX's SPEED 6 report, played: LQ06's yard): a trigger that started a scene THIS frame holds the sight check -
    -- COLE's sight fired in the same frame as the yard's reveal and his thread hung blocked forever (runner busy for good)
    if not self.s.runner:busy() then self:updateSight(f, set) end
  end
end

-- round 10: the lines of a locked gym door (nil for any other door): the gym whose hall the door leads to;
-- `closed_badge` while the badge before it is missing, else `closed` (the story point it waits for)
function P:lockedLines(d, f)
  local to = d.to and d.to.room
  if not to then return nil end
  local c = self:content()
  for id, g in pairs(c.gyms or {}) do
    if g.room == to then
      local Core = require("src.colosseum.plus.hm.HmCore")
      local have = 0
      for n = 1, 8 do if Core.hasBadge(self.s.store, n) then have = have + 1 end end
      local key = ((g.order or 1) > 1 and have < (g.order or 1) - 1) and "closed_badge" or "closed"
      local Content = require("src.colosseum.plus.PlusContent")
      local s = Content.text(c, id, key, "en") or Content.text(c, id, "closed", "en")
      if type(s) == "string" then s = { s } end
      if type(s) ~= "table" then s = { ("The %s is closed."):format(g.title or "GYM") } end
      return require("src.colosseum.plus.PlusScript").pages(s, {})
    end
  end
  return nil
end

-- round 2: + ENCOUNTER ZONES (boxes in room units): walking inside one rolls for a wild battle
P.ZONE_H = 20
function P:updateZones(dt, f, set)
  local p = f.player
  local last = self.lastPos
  self.lastPos = { x = p.x, z = p.z, room = f.rec }
  self.zoneCool = math.max(0, (self.zoneCool or 0) - dt)
  if not (last and last.room == f.rec) or f.battle or self.zoneCool > 0 then return end
  local dist = math.sqrt((p.x - last.x) ^ 2 + (p.z - last.z) ^ 2)
  if dist <= 0 or dist > 20 then return end
  for _, z in ipairs(set.zones or {}) do
    if self:cond(z.when, f) and math.abs(p.x - z.x) <= z.w and math.abs(p.z - z.z) <= z.d and math.abs(p.y - z.y) <= (z.h or P.ZONE_H) then
      self.zoneState = self.zoneState or {}
      local st = self.zoneState[z.id] or {}
      self.zoneState[z.id] = st
      local B = require("src.colosseum.plus.PlusBattle")
      if B.roll(st, dist, z.rate, self.random or math.random) then
        self:startWild(z.table, z.id, z.stage)
      end
      return
    end
  end
end

function P:startWild(ref, zoneId, stage)
  do local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; local rs = RP and RP.state; if rs and rs.isSegment and (rs.mode == "ride" or (rs.v and math.abs(rs.v) > 1)) then self.zoneCool = 1; return false end end -- road3 (user bug): never a wild battle on the bike (zone boxes / water rolled while riding)
  local c = self:content()
  ref = require("src.colosseum.plus.dex.DexRoute").route(ref, c) -- dex: each road / area rolls its own dex table
  local tbl = c.encounters[ref]
  local f = self:field()
  if not (tbl and f) then self.s:toast("no + encounter table " .. tostring(ref), 4); return false end
  local B = require("src.colosseum.plus.PlusBattle")
  local mon = B.pick(tbl, self.random or math.random)
  if not mon then return false end
  local h = self.hostApiCache or self:hostApi()
  self.hostApiCache = h
  local spec = B.wildSpec(ref, tbl, mon, h.speciesName(mon.species))
  if stage then spec.stage = stage end -- round 3: the zone's own battle stage (editor's stage picker)
  self.wilds = (self.wilds or 0) + 1
  f.autoMove = nil
  local ok, err = B.start(f, spec, function(result)
    self.zoneCool = B.WILD_COOLDOWN
    self.lastWild = { ref = ref, zone = zoneId, result = result, species = mon.species, level = mon.level }
    self.dirty = true
  end, { content = c, store = self.s.store })
  if not ok then self.s:toast("wild battle: " .. tostring(err), 5); self.zoneCool = B.WILD_COOLDOWN end
  return ok
end

-- round 2: a + trainer NPC (trainer = "ns.id", sight = units) sees Wes in front of it
P.SIGHT_CONE = 22
function P:sightBusy(f) return self.sightWait ~= nil or (f.autoMove ~= nil and f.autoMove == self.sightLock) end -- sight2: one trainer at a time
function P:updateSight(f, set)
  if self:sightBusy(f) then return end
  local p = f.player
  do local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; local rs = RP and RP.state; if rs and rs.f == f and rs.mode == "ride" then return end end -- road2: a road trainer spots Wes on foot, never the moving bike
  for _, e in ipairs(set.npcs or {}) do
    if e.trainer and e.sight and e.sight > 0 then
      local t = self:content().trainers[e.trainer]
      local ns = e.trainer:match("^([^%.]+)")
      local a = self.npcIndex and self.npcIndex[e.id]
      self.sightSeen = self.sightSeen or {}
      local seen = false
      if t and a and not self.s.store:flag(ns .. ".beat_" .. t.id) then
        local dx, dz = p.x - a.x, p.z - a.z
        local d = math.sqrt(dx * dx + dz * dz)
        if d <= e.sight and math.abs(p.y - a.y) < 12 then
          local bearing = math.deg(math.atan2(dx, dz))
          local diff = (bearing - (a.facing or e.f or 0) + 540) % 360 - 180
          seen = math.abs(diff) <= P.SIGHT_CONE
          if seen then -- pt_c2: no sight through walls (the disc's 169 wall test, field/SightWall)
            local okW, wall = pcall(function() return require("src.colosseum.field.SightWall").blockedFor(f, a, p) end)
            if okW and wall then seen = false end
          end
          if seen and self.sightSeen[e.id] then seen = false; self.sightSeen[e.id] = true
          elseif seen then
            self.sightSeen[e.id] = true
            a.facing = bearing
            f.autoMove = nil
            self.sights = (self.sights or 0) + 1
            -- sight2 (user 2026-12-31): he NOTICES first: the "!" and its sound, a beat, Wes held still; then the walk
            self.sightLock = { 0, 0, 0, false }
            f.autoMove = self.sightLock
            pcall(function() require("src.colosseum.plus.space.SpaceScene").alertOn(f, a) end)
            self.sightWait = { t = P.NOTICE, a = a, e = e, f = f }
            return
          end
          if math.abs(diff) > P.SIGHT_CONE then self.sightSeen[e.id] = nil end
        else self.sightSeen[e.id] = nil end
      end
    end
  end
end

-- sight2: after the "!": round 7's walk up to Wes, then the talk
P.NOTICE = 0.8      -- s between the "!" and the first step
P.POST_WAIT = 0.7   -- s he stays after the talk before he walks back
function P:sightGo(w)
  local f, a, e = w.f, w.a, w.e
  local p = f.player
  local dx, dz = p.x - a.x, p.z - a.z
  local dd = math.sqrt(dx * dx + dz * dz)
  local function post() self.sightPost = { id = e.id, room = f.rec and f.rec.name, x = a.x, y = a.y, z = a.z, facing = a.facing, hx = e.x, hz = e.z, hf = e.f or 0, t = 0 } end
            if dd > 20 then
              local tx, tz = p.x - dx / dd * 14, p.z - dz / dd * 14
              self.sightLock = { 0, 0, 0, false }
              f.autoMove = self.sightLock
              self.walks = self.walks or {}
              self.walks[a] = { x = tx, z = tz, done = function()
                if f.autoMove == self.sightLock then f.autoMove = nil end
                a.facing = math.deg(math.atan2(p.x - a.x, p.z - a.z))
                post()
                self:startNpc(e, "sight")
              end }
            else
              if f.autoMove == self.sightLock then f.autoMove = nil end
              self:startNpc(e, "sight")
            end
end
-- the notice's clock, and the walk back to his place once the talk (and the battle) is over
-- the mark's clock: a + room has no disc script VM to run it (as in fishing/Fishing): stuck on its first frame the "!" is unseen.
-- Advance the entry only when nobody else did since the last frame, then let Spot60 drop what has run its time.
function P:sightMark(dt, f)
  local cut = f.scripts and f.scripts.cut
  if not (cut and cut.spot60) then return end
  for _, s in ipairs(cut.spot60) do
    if s.a and s.a.plus and s.a.plus.trainer then
      if s._sightT == s.t then s.t = s.t + dt end
      s._sightT = s.t
    end
  end
  pcall(require("src.colosseum.field.Spot60").update, cut, 0)
end
function P:updateSight2(dt, f)
  self:sightMark(dt, f)
  local w = self.sightWait
  if w then
    if w.f ~= f or not (self.npcIndex and self.npcIndex[w.e.id] == w.a) then
      if w.f and w.f.autoMove == self.sightLock then w.f.autoMove = nil end
      self.sightWait = nil
    else w.t = w.t - dt; if w.t <= 0 then self.sightWait = nil; self:sightGo(w) end end
    return
  end
  local sp = self.sightPost
  if not sp then return end
  if sp.room ~= (f.rec and f.rec.name) then self.sightPost = nil; return end
  local a = self.npcIndex and self.npcIndex[sp.id]
  if not a then sp.t = 0; if self.why and tostring(self.why[sp.id]):find("absent") then self.sightPost = nil end; return end
  if self.s.runner:busy() or f.battle or (f.events and (f.events.box or f.events.choiceBox or f.events.phase)) then sp.t = 0; return end
  sp.t = sp.t + dt
  if sp.t < P.POST_WAIT then return end
  self.sightPost = nil
  if (a.x - sp.hx) ^ 2 + (a.z - sp.hz) ^ 2 < 9 then a.x, a.z, a.facing = sp.hx, sp.hz, sp.hf; return end
  self.walks = self.walks or {}
  self.walks[a] = { x = sp.hx, z = sp.hz, done = function() a.facing = sp.hf end }
end

-- ---- talk ---------------------------------------------------------------------------
-- A pressed: a + NPC in front of Wes starts its script (true = taken)
function P:pressA()
  local f = self:field()
  if not f or not self:idle(f) then return false end
  if self:sightBusy(f) then return true end
  -- round 7: a field obstacle in front of Wes (ROCK SMASH / STRENGTH / FLASH, hm/HmObstacles) first
  do local okH, took = pcall(require("src.colosseum.plus.hm.HmObstacles").pressA, self.s); if okH and took then return true end end
  do local okF, took = pcall(require("src.colosseum.plus.road.RoadFinds").pressA, self.s, f, self:roomSet(f)); if okF and took then return true end end -- road2: item boxes / hidden items
  do local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]; if OP then local okO, took = pcall(OP.pressA, self.s, f); if okO and took then return true end end end -- build1: a gathering node / an outpost piece in front (plus/outpost)
  local n = f.events:facingNpc()
  if not (n and n.plus and n.plusKind == "npcs" and (n.plus.talk or n.plus.trainer)) then local okC, cn = pcall(require("src.colosseum.plus.assets.Counter").facing, f); if okC and cn then n = cn end end -- interiors1c: talk across a counter
  if not (n and n.plus and n.plusKind == "npcs" and (n.plus.talk or n.plus.trainer)) then return false end
  local p = f.player
  n.facing = math.deg(math.atan2(p.x - n.x, p.z - n.z))
  self.talks = self.talks + 1
  self:startNpc(n.plus)
  return true
end

-- round 2: the speaker of an NPC's lines (its name plate + portrait)
function P:speakerOf(e)
  if not e then return nil end
  local name
  if e.name then
    local s = Content.text(self:content(), nil, e.name, "en")
    name = type(s) == "table" and table.concat(s, " ") or s
  end
  if not name and not e.face then return { npc = e.id } end
  return { name = name, npc = e.id, face = e.face }
end

-- handin1 (user 2027-01-01: "can't give Corra the notebook"): a quest's things are handed over through a walk-in box beside the person
-- (script "<quest>.hand_in"), and talking to them never looked at it. A live one whose quest names this person -> its script
function P:handInFor(e)
  local f = self:field()
  local set = f and self:roomSet(f)
  local quests = self:content().quests or {}
  for _, t in ipairs(set and set.triggers or {}) do
    local ns = type(t.script) == "string" and t.script:match("^([^%.]+)%.hand_in$")
    local q = ns and quests[ns]
    if q and self:cond(t.when, f) then
      for _, sp in pairs(q.speakers or {}) do if sp.npc == e.id then return t.script, t.id end end
    end
  end
  return nil
end

-- talk to a + NPC: its script, or the generic trainer flow (trainer = "ns.id")
function P:startNpc(e, why)
  local runner = self.s.runner
  local sp = self:speakerOf(e)
  pcall(function() require("src.colosseum.plus.ux.QuestGivers").noteTalk(self.s, e) end) -- cpqflow1: talking to a quest's person gives it (the journal lists it from now: ux/QuestGivers)
  do local okH, hs, hid = pcall(self.handInFor, self, e); if okH and hs then return runner:start(hs, { interactive = true, npc = e.id, speaker = sp, arg = { trigger = hid } }) end end -- handin1
  if e.talk then return runner:start(e.talk, { interactive = true, npc = e.id, speaker = sp }) end
  local t = self:content().trainers[e.trainer]
  if not t then self.s:toast("no + trainer " .. tostring(e.trainer), 4); return nil end
  local B = require("src.colosseum.plus.PlusBattle")
  local ns = e.trainer:match("^([^%.]+)")
  return runner:start(ns .. ".trainer_" .. t.id, { interactive = true, npc = e.id, speaker = sp, fn = B.trainerScript(e.trainer, t), arg = { sight = why == "sight" } })
end

function P:keypressed(key)
  if P.A_KEYS[key] then return self:pressA() end
  -- round 8: FLY from anywhere outdoors (hm/HmFly; F, pad Y)
  if key == "f" then local okF, took = pcall(require("src.colosseum.plus.hm.HmFly").trigger, self.s); return okF and took or false end
  return false
end

function P:gamepadpressed(b)
  if b == "a" then return self:pressA() end
  if b == "y" then local okF, took = pcall(require("src.colosseum.plus.hm.HmFly").trigger, self.s); return okF and took or false end
  return false
end

function P:touchpressed(x, y)
  local f = self:field()
  if not f or not f.events then return false end
  local L = f:layout()
  local b = f.events:aButton(L)
  if x >= b.x and y >= b.y and x < b.x + b.w and y < b.y + b.h then return self:pressA() end
  return false
end

-- ---- the script host (PlusScript's api lands here) -------------------------------------
function P:hostApi()
  local me = self
  local h = {}
  local function F() return me:field() end
  function h.log(s) pcall(function() require("src.core.Logger").info("colosseum+ %s", s) end) end
  function h.lang() return "en" end
  function h.playerName()
    return require("src.colosseum.PlayerName").get() -- myname1
  end
  function h.text(pages, done, speaker)
    local f = F()
    if not (f and f.events) or #pages == 0 then return done() end
    f.events.box = { pages = pages, page = 1, shown = 0, onClose = done, plus = true, plusSpeaker = speaker }
  end
  function h.plusBattle(spec, done)
    local f = F()
    if not f then return false, "no field" end
    return require("src.colosseum.plus.PlusBattle").start(f, spec, done, { content = me:content(), store = me.s.store })
  end
  function h.speciesName(sp)
    local f = F()
    local ok, m = pcall(function() return require("src.colosseum.field.FieldParty").member(f, sp, 5) end)
    return ok and m and m.name or ("#" .. tostring(sp))
  end
  h.random = math.random
  h.deferSave = true -- PlusSaveRules writes + state at rest
  function h.choice(pages, labels, done)
    local f = F()
    if not (f and f.events) then return done(#(labels or { 1, 2 })) end
    local ev = f.events
    local function open()
      ev.choiceBox = { sel = 1, opts = labels or ev.CHOICES or { "YES", "NO" }, cb = function(i) done(i + 1) end, plus = true }
    end
    if pages and #pages > 0 then
      ev.box = { pages = pages, page = 1, shown = 0, onClose = open, plus = true }
    else open() end
  end
  function h.giveItem(id, n)
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    if not shop then return nil end
    shop:add(id, n)
    local name = shop:itemName(id)
    return name and tostring(name) or ("item " .. tostring(id))
  end
  -- round 5: a road stop's rest and save point
  function h.heal()
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    if not (shop and shop.heal) then return false end
    local ok = pcall(shop.heal, shop)
    return ok
  end
  function h.save()
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    if not shop then return false end
    local okR, SR = pcall(require, "src.colosseum.field.SaveRules43")
    local ok, r
    if okR and SR and SR.explicit then ok, r = pcall(SR.explicit, function() return shop:save() end)
    else ok, r = pcall(shop.save, shop) end
    pcall(function() me.s.store:save() end)
    return ok and r ~= false
  end
  function h.itemCount(id)
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    return shop and shop.st and shop.st.bag[id] or 0
  end
  function h.givePokemon(species, level)
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    local party = shop and shop.st and shop.st.party
    if not party then return false end
    local m = require("src.colosseum.field.FieldParty").member(f, species, level)
    if not m then return false end
    pcall(function() require("src.colosseum.field.Gift26").fill(f, m) end)
    pcall(function() require("src.colosseum.runmodes.Shiny1").plusGift(f, m) end) -- shiny: SHINY ODDS roll for a + gift
    if #party >= 6 then shop.st.box19 = shop.st.box19 or {}; shop.st.box19[#shop.st.box19 + 1] = m; shop:save(); return "pc" end -- legends r6: six along -> the PC (as a snag: Battle19 box19 -> field/Pc33)
    party[#party + 1] = m
    shop:save()
    return true
  end
  pcall(function() require("src.colosseum.plus.legends.LegendEgg").host(h, F) end) -- legends r8: h.giveEgg / h.giveCoupons (I1's gift eggs, SQ09's coupons)
  pcall(function() require("src.colosseum.plus.trade.FieldTrade").host(h, F, me) end) -- legends28: in-field trades (h.tradeState / h.tradeBuild; plus/trade/FieldTrade)
  pcall(function() require("src.colosseum.plus.facility.BattleHall").host(h, F, me) end) -- legends29: the ORRE BATTLE HALL (h.btState; plus/facility/BattleHall)
  pcall(function() require("src.colosseum.plus.research.Research").host(h, F, me) end) -- legends30: FIELD RESEARCH (h.store; the DOWSING MCHN's find hook; plus/research/Research)
  pcall(function() require("src.colosseum.plus.research.ResearchBoard"); require("src.colosseum.plus.raid.RaidDen"); require("src.colosseum.plus.raid.RaidNet").install() end) -- legends31: the field panels (research board, raid den) + the SHADOW RAID wire on the co-op team (plus/raid)
  pcall(function() require("src.colosseum.plus.umbral.UmbralScript").host(h, F) end) -- umbral1: the party / PC for the Light checks (read only)
  function h.battle(id, done)
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    if not shop then return false, "no field" end
    local B18 = require("src.colosseum.field.FieldBattle18")
    local BA = require("src.colosseum.battle.BattleApp")
    local ok, b, err = pcall(BA.new, f, id, { party = shop.st.party, onDone = function(result, battle)
      f.battle = nil
      pcall(battle.release, battle)
      done(result == "won" and "won" or "lost")
    end })
    if not ok or not b then return false, tostring(ok and err or b) end
    B18.hookField(f)
    f.battle = b
    return true
  end
  function h.warp(room, entry) me:warp(room, entry) end
  function h.afterWarp(cb) if me.pendingWarp then me.pendingWarp.cb = cb else cb() end end
  function h.camera(t)
    local f = F()
    if not f then return end
    if t == nil then
      if me.camSaved then f.camYaw, f.camPitch, f.camDist = me.camSaved[1], me.camSaved[2], me.camSaved[3]; me.camSaved = nil end
      return
    end
    me.camSaved = me.camSaved or { f.camYaw, f.camPitch, f.camDist }
    if t.yaw then f.camYaw = math.rad(t.yaw) end
    if t.pitch then f.camPitch = math.rad(t.pitch) end
    if t.dist then f.camDist = t.dist end
  end
  function h.fade(dir, s, done) me.fade = { dir = dir, s = math.max(0.01, s), done = done } end
  function h.face(id, to)
    local f = F()
    local a = me.npcIndex and me.npcIndex[id]
    if not (f and a) then return end
    if to == "player" then a.facing = math.deg(math.atan2(f.player.x - a.x, f.player.z - a.z))
    elseif type(to) == "number" then a.facing = to end
  end
  function h.walk(id, x, z, done)
    local a = me.npcIndex and me.npcIndex[id]
    if not a then return false end
    me.walks = me.walks or {}
    me.walks[a] = { x = x, z = z, done = done }
    return true
  end
  function h.lock(on)
    local f = F()
    if not f then return end
    if on then me.lockMove = { 0, 0, 0, false }; f.autoMove = me.lockMove
    elseif f.autoMove == me.lockMove then f.autoMove = nil; me.lockMove = nil end
  end
  function h.storyPoint() return me:storyPoint() end
  function h.discFlag(id)
    local f = F()
    return f and f.flags and f.flags.test and f.flags:test(id) or false
  end
  function h.changed() me.dirty = true end
  function h.scriptError(ref, err) me.s:toast(("script %s: %s"):format(ref, tostring(err)), 6) end
  -- round 7: the party for HM teaching (p.teachHm), move names, species types, saving the party
  function h.party()
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    return shop and shop.st and shop.st.party or {}
  end
  function h.moveName(id) return require("src.colosseum.plus.hm.HmObstacles").moveName(F(), id) end
  function h.speciesTypes(sp)
    local f = F()
    local ok, t = pcall(function()
      local d = require("src.colosseum.battle.BattleApp").data(f)
      local row = d and d.summary and d.summary.species and d.summary.species[sp]
      return row and row.t
    end)
    return ok and t or nil
  end
  function h.partySaved()
    local f = F()
    local shop = f and f.scripts and f.scripts.shop
    if shop then pcall(shop.save, shop) end
  end
  return h
end

function P:warp(room, entry)
  local f = self:field()
  if not (f and f.events) then return false end
  local ix = self:roomIndex(f, room)
  if not ix then self.s:toast("room " .. tostring(room) .. " is not in the cache", 4); return false end
  local ev = f.events
  ev.phase, ev.fade, ev.target = "out", 0, { ix = ix, entry = entry or 1, from = f.rec and f.rec.archive, trig = -1 }
  ev.armed = false
  pcall(require("src.colosseum.field.Warp82").kill, f, "room change plus") -- r85: the room's disc script threads end with the room change, as the game's (field/Warp82); + scripts (plus.runner) untouched
  self.warps = self.warps + 1
  self.pendingWarp = { to = f.rooms[ix].name }
  self.lastWarp = { room = f.rooms[ix].name, entry = entry or 1 } -- round 7: an original-geometry room spawns Wes itself (hm/HmGround)
  return true
end

function P:updateWalks(dt, f)
  self:updateSight2(dt, f)
  if not self.walks then return end
  for a, w in pairs(self.walks) do
    local dx, dz = w.x - a.x, w.z - a.z
    local d = math.sqrt(dx * dx + dz * dz)
    local step = P.WALK_SPEED * dt
    if d <= step then
      a.x, a.z = w.x, w.z
      a:setRole("idle")
      self.walks[a] = nil
      if w.done then w.done() end
    else
      a.x, a.z = a.x + dx / d * step, a.z + dz / d * step
      a.facing = math.deg(math.atan2(dx, dz))
      a:setRole("walk")
      local y = f.coll and f.coll:floorAt(a.x, a.z, a.y + 5, 10)
      if y then a.y = y end
    end
  end
end

function P:updateFade(dt)
  local fd = self.fade
  if not fd then return end
  local rate = dt / fd.s
  if fd.dir == "out" then self.fadeA = math.min(1, self.fadeA + rate) else self.fadeA = math.max(0, self.fadeA - rate) end
  if (fd.dir == "out" and self.fadeA >= 1) or (fd.dir == "in" and self.fadeA <= 0) then
    self.fade = nil
    if fd.done then fd.done() end
  end
end

-- ---- drawing ------------------------------------------------------------------------
function P:draw()
  local f = self:field()
  if not f then return end
  local g = love.graphics
  local L = f:layout()
  if not f.battle then
    local okD, errD = pcall(require("src.colosseum.plus.PlusDialogue").draw, self, f, L) -- round 2: speaker plate + portrait
    if not okD then self.dialogueError = tostring(errD) end
  end
  pcall(require("src.colosseum.plus.hm.HmObstacles").draw, self.s, f, L) -- round 7: field-move effects, STRENGTH / FLASH chip
  pcall(require("src.colosseum.plus.research.Research").draw, self.s, f, L) -- legends30: FIELD RESEARCH banners + the DOWSING MCHN panel
  do local PP = package.loaded["src.colosseum.plus.ui.PlusPanels"]; if PP then pcall(PP.draw, self.s, f, L) end end -- legends31: the + field panels (research board, raid den), drawn last
  if self.fadeA > 0 then
    g.setColor(0, 0, 0, self.fadeA)
    g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  end
  -- the mode chip in the top bar
  if L.barShown == false then return end -- bar: the top bar is hidden (Field.barShown)
  local fnt = f:font(13 * L.u)
  g.setFont(fnt)
  local label = "HEART OF ORRE" -- cprename1: the mode chip (short form)
  local w = fnt:getWidth(label) + 16 * L.u
  local x1 = L.w
  for _, b in ipairs(L.buttons) do if b.id ~= "back" and b.x < x1 then x1 = b.x end end
  -- after the field's title when it fits there, else just left of the buttons
  local title = "COLOSSEUM FIELD  " .. tostring(f.rec and f.rec.name or "")
  local x = L.buttons[1].w + 10 + f:font(14 * L.u):getWidth(title) + 10 * L.u
  if x + w > x1 - 4 then x = x1 - w - 8 * L.u end
  local y = (L.top - fnt:getHeight()) / 2 - 3 * L.u
  g.setColor(0.95, 0.72, 0.18, 1)
  g.rectangle("fill", x, y, w, fnt:getHeight() + 6 * L.u, 5, 5)
  g.setColor(0.1, 0.06, 0.02, 1)
  g.print(label, x + 8 * L.u, y + 3 * L.u)
  g.setColor(1, 1, 1, 1)
end

function P:hudLine()
  local live = 0
  for _ in pairs(self.npcIndex or {}) do live = live + 1 end
  return ("plus: room %s  actors %d (placed %d)  talks %d  triggers %d  doors %d  warps %d  scripts %d  wild %d  sights %d"):format(
    tostring(self.f and self.f.rec and self.f.rec.name), live, self.injected, self.talks, self.triggers, self.doors, self.warps,
    #self.s.runner.threads, self.wilds or 0, self.sights or 0)
end

P.Content = Content
return P
