-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ROOM EDITOR (developer tool, foundation round 1).
--
-- Gated: only when a developer created colosseum_plus/dev/editor.txt in the
-- save folder (or COLOPLUS_EDITOR=1), and only inside a COLOSSEUM+ run. It
-- edits the + entities of the room on screen - a disc room's OVERLAY or a
-- + room's own list - while Wes walks the real room (geometry, collision,
-- disc NPCs as they are). Saving writes the room's record in the + data format
-- to colosseum_plus/dev/overlays/<room>.lua; the content loader picks it up
-- (hot reload) on top of the repo's data. Copy a saved file into
-- src/colosseum/plus/data/ (and the manifest) to make it part of the repo.
--
-- Round 2: EDIT LAYERS (ALL, NPC, TRIGGER, DOOR, PROP, ZONE = + encounter
-- zones): the layer picks what is shown, selected and made; a PICKER for the
-- selected entity (an NPC's script or + trainer, a trigger's script, a zone's
-- encounter table, a door's destination); EXPORT straight into the repo's
-- src/colosseum/plus/data (overlays/<room>.lua or rooms/<id>.lua + the
-- manifest), refused unless the record validates (original + data only:
-- positions, ids and references - nothing of the disc); a HELP page with both
-- layouts (E.HELP_KEYS / E.HELP_PAD, drawn on screen).
--
--   keyboard  F8 editor on / off      Tab / Shift+Tab select     0 all layers, 1-5 layer (NPC TRIGGER DOOR PROP ZONE)
--             N / Insert new at Wes   M move selected to Wes     arrows nudge (Shift: x5; Wes stops)
--             U / O lower / raise     , / . turn 15 deg          [ ] trigger / door / zone size
--             P / Shift+P picker      C / Shift+C character row  Delete delete (twice)
--             Ctrl+S / F5 save (dev)  Ctrl+E / F9 export to the repo's data   F1 help   WASD walk Wes
--   gamepad   R3 editor on / off      LB / RB select             X layer    A new at Wes   Y delete (twice)
--             D-pad nudge (Wes stops) LB held + D-pad: up/down raise/lower, left/right turn
--             L3 picker               B deselect / close         START save   LB held + START export   BACK help
--   mouse     click a marker to select, drag to move it on the ground
--
-- Round 3: UNDO (Ctrl+Z / pad LB held + B; 50 steps per room), a MODEL / STAGE
-- picker (G / Shift+G, pad LB held + L3: a prop's cache model, a zone's battle
-- stage; C still steps an NPC's character row, the panel names its model),
-- ENTRY POINTS of a + room (E adds one at Wes, Shift+E removes the last; pad LB
-- held + A), the PEOPLE list (F2 / pad LB held + BACK: every + entity of the room
-- and why it is shown or absent), and the dev overlay is saved as a DIFF over
-- the repo's (changed / new entities + `removed`), so a newer repo NPC is never
-- hidden by an older editor file.

local Save = require("src.colosseum.plus.PlusSave")
local Content = require("src.colosseum.plus.PlusContent")

local E = {}
E.__index = E
E.TYPES = { "npcs", "triggers", "doors", "props", "zones", "stops", "revents", "obstacles" }
E.TYPE_LABEL = { npcs = "NPC", triggers = "TRIGGER", doors = "DOOR", props = "PROP", zones = "ZONE", stops = "STOP", revents = "ROAD EVENT",
  obstacles = "OBSTACLE" }
-- round 7: layer 8 OBSTACLE (COLOSSEUM_PLUS.md 16.5) - field obstacles (hm/HmObstacles): N makes one at
-- Wes, P cycles its kind, [ ] its width (gate / climb) or radius (water / deep)
E.OBSTACLE_KINDS = { "crack", "boulder", "switch", "gate", "climb", "water", "deep", "sign" }
-- round 6: the ROAD layer (layers 6 / 7) - a road segment's STOPS and ROAD EVENTS, kept in its
-- `segment` record; only in road rooms. A road room's entities are AUTHORED in road units
-- (road/RoadFrame: z along the road, x across); the editor shows and moves them in the world
-- and writes road units back (dataOf), so a turned segment edits like any room.
E.ROAD_TYPES = { stops = true, revents = true }
E.HELP_KEYS = {
  "F8 editor on/off   Tab / Shift+Tab select   0 all layers   1-8 layer: NPC TRIGGER DOOR PROP ZONE STOP ROAD-EVENT OBSTACLE",
  "N new at Wes   M move to Wes   arrows nudge (Shift x5)   U/O lower/raise   , . turn   [ ] size",
  "P / Shift+P picker (script, trainer, table, door target)   C / Shift+C character row   Del delete (twice)",
  "Ctrl+S / F5 save (dev overlay)   Ctrl+E / F9 export to the repo data   F1 this help   WASD walk",
  "Ctrl+Z undo   G / Shift+G model (prop) / stage (zone) picker   E / Shift+E + room entry add / remove   F2 people list",
  "K the KIT picker (an assembled room's surfaces: one disc atlas sub-texture each, by reference; round 8)",
  "B the asset LIBRARY (pieces by theme / search, Enter place, - = scale, Ctrl+G snap, Ctrl+C collision, Ctrl+I KIT hand-off; assets1)",
}
E.HELP_PAD = {
  "R3 editor on/off   LB / RB select   X layer   A new at Wes   Y delete (twice)   B deselect / close",
  "D-pad nudge   LB held + D-pad: up/down raise/lower, left/right turn   L3 picker",
  "START save (dev overlay)   LB held + START export to the repo data   BACK this help   stick walks Wes",
  "LB held + B undo   LB held + L3 model / stage picker   LB held + A + room entry at Wes   LB held + BACK people list",
  "LB held + X the KIT picker (X surface, Y room, L3 material, RB island, D-pad move / LB size, A apply, B close)",
}
E.DEFAULT_CHAR = 25
E.PICK_PX = 26

function E.new(session)
  local self = setmetatable({ s = session, active = false, typeIx = 1, layer = 0, sel = nil, saves = 0, edits = 0, exports = 0, msg = nil, help = false }, E)
  self.kit = require("src.colosseum.plus.PlusKitPicker").new(self) -- round 8: the KIT picker (K / pad LB+X)
  self.library = require("src.colosseum.plus.assets.PropsBrowser").new(self) -- assets1: the asset library's PROPS browser (B / pad LB+Y; L is the online LINK key)
  return self
end

function E:field() return self.s.field:field() end

local function copyList(l)
  local out = {}
  for i, e in ipairs(l or {}) do
    local c = {}
    for k, v in pairs(e) do
      if type(v) == "table" then local t = {}; for k2, v2 in pairs(v) do t[k2] = v2 end; c[k] = t else c[k] = v end
    end
    out[i] = c
  end
  return out
end

-- the room's editable record (a working copy, put back into the live content)
function E:work(f)
  f = f or self:field()
  if not (f and f.rec) then return nil end
  local name = f.rec.name
  self.works = self.works or {}
  local w = self.works[name]
  if w then return w end
  local c = self.s.watcher.content
  if f.rec.plusRoom then
    local def = c.rooms[name] or f.rec.plusRoom
    w = { kind = "room", id = name, base = def.base, title = def.title, entries = copyList(def.entries) }
    -- round 6: every other key of the room survives an export (round 5's road rooms lost `segment`)
    for k, v in pairs(def) do
      if w[k] == nil and type(k) == "string" and k:sub(1, 1) ~= "_" and k ~= "entries" then
        local isList = false
        for _, l in ipairs(E.TYPES) do if l == k then isList = true end end
        if not isList then w[k] = E.deep(v) end
      end
    end
    if type(def.segment) == "table" then w._frame = require("src.colosseum.plus.road.RoadFrame").of(def, f) end
  else
    w = { kind = "overlay", room = name }
  end
  local src = f.rec.plusRoom and (c.rooms[name] or f.rec.plusRoom) or c.overlays[name] or {}
  for _, l in ipairs(E.TYPES) do if not E.ROAD_TYPES[l] then w[l] = copyList(src[l]) end end
  if w._frame then
    -- the road room: world copies of its entities, its segment's stops / events
    w.stops = copyList(w.segment.stops)
    w.revents = copyList(w.segment.events)
    for _, l in ipairs(E.TYPES) do E.listToWorld(w._frame, w[l], f) end
  else
    w.stops, w.revents = {}, {}
  end
  -- round 3: the repo's own entities of this room (the dev file is saved as a diff over them)
  if w.kind == "overlay" then
    local repo = (c.repoOverlays and c.repoOverlays[name]) or (not (c.overlays[name] and c.overlays[name].dev) and c.overlays[name]) or {}
    w._repo = {}
    for _, l in ipairs(E.TYPES) do w._repo[l] = copyList(repo[l]) end
  end
  self.works[name] = w
  return w
end

-- round 6: deep copy of plain data
function E.deep(v)
  if type(v) ~= "table" then return v end
  local o = {}
  for k, x in pairs(v) do if not (type(k) == "string" and k:sub(1, 1) == "_") then o[k] = E.deep(x) end end
  return o
end

-- round 6: road units <-> world for a list (x, z, f; a box's w / d stay in road units: the
-- world draw uses the frame); y = the ground under a stop / event for the markers
function E.listToWorld(fr, list, f)
  for _, e in ipairs(list or {}) do
    if type(e.x) == "number" and type(e.z) == "number" then
      e.x, e.z = fr:toWorld(e.x, e.z)
      if e.f then e.f = fr:facingToWorld(e.f) end
      if e.y == nil then
        e._noY = true
        local ok, y = pcall(function() return f and f.coll and f.coll:floorAt(e.x, e.z, 1e4, 2e4) end)
        e.y = ok and type(y) == "number" and y or (f and f.player and f.player.y) or 0
      end
    end
  end
end
local function r1(v) return math.floor(v * 10 + 0.5) / 10 end
function E.listToData(fr, list)
  local out = copyList(list)
  for _, e in ipairs(out) do
    if type(e.x) == "number" and type(e.z) == "number" then
      e.x, e.z = fr:toLocal(e.x, e.z)
      e.x, e.z = r1(e.x), r1(e.z)
      if e.f then e.f = math.floor((e.f - math.deg(fr.dir)) % 360 + 0.5) % 360 end
      if e._noY then e.y = nil end
    end
    e._noY = nil
  end
  return out
end

-- the room / overlay record as data (road rooms: road units, stops / events into `segment`)
function E:dataOf(w)
  local rec = {}
  for k, v in pairs(w) do if type(k) ~= "string" or k:sub(1, 1) ~= "_" then rec[k] = v end end
  for _, l in ipairs(E.TYPES) do rec[l] = w[l] end
  rec.stops, rec.revents = nil, nil
  if w._frame then
    for _, l in ipairs(E.TYPES) do if not E.ROAD_TYPES[l] then rec[l] = E.listToData(w._frame, w[l]) end end
    rec.segment = E.deep(w.segment)
    rec.segment.stops = E.listToData(w._frame, w.stops)
    rec.segment.events = #w.revents > 0 and E.listToData(w._frame, w.revents) or nil
  end
  return rec
end

-- push the working copy into the live content and re-place the actors
function E:apply()
  local f = self:field()
  local w = f and self:work(f)
  if not w then return end
  local c = self.s.watcher.content
  if w.kind == "room" then
    local data = self:dataOf(w)
    c.rooms[w.id] = data
    -- a live road: its stops / events follow the edit at once
    local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
    if RP and RP.state and RP.state.rec and RP.state.rec.name == w.id and data.segment then RP.state.segDef = data.segment end
  else
    local o = c.overlays[w.room] or { room = w.room, files = {} }
    for _, l in ipairs(E.TYPES) do o[l] = w[l] end
    c.overlays[w.room] = o
  end
  self.s.field.dirty = true
  self.edits = self.edits + 1
end

-- ---- round 3: undo ------------------------------------------------------------------------
E.UNDO_CAP = 50
local function snap(w)
  local out = {}
  for _, l in ipairs(E.TYPES) do out[l] = copyList(w[l]) end
  if w.entries then out.entries = copyList(w.entries) end
  return out
end
-- remember the room's entities before a change
function E:remember()
  local f = self:field()
  local w = f and self:work(f)
  if not w then return end
  self.undo = self.undo or {}
  local st = self.undo[f.rec.name] or {}
  self.undo[f.rec.name] = st
  st[#st + 1] = { s = snap(w), sel = self.sel }
  if #st > E.UNDO_CAP then table.remove(st, 1) end
end
function E:undoLast()
  local f = self:field()
  local w = f and self:work(f)
  local st = f and self.undo and self.undo[f.rec.name]
  if not (w and st and #st > 0) then self:say("nothing to undo"); return false end
  local u = table.remove(st)
  for _, l in ipairs(E.TYPES) do w[l] = u.s[l] end
  if u.s.entries then w.entries = u.s.entries end
  self.sel = u.sel
  self.undos = (self.undos or 0) + 1
  self:apply()
  self:say(("undone (%d left)"):format(#st))
  return true
end

function E:toggle()
  self.active = not self.active
  local f = self:field()
  if not self.active and f and f.autoMove == self.lockMove then f.autoMove = nil end
  self.sel, self.armDelete = nil, nil
  if self.library and not self.active then self.library.open = false; pcall(self.library.typing, self.library) end -- assets1
  self:say(self.active and "EDITOR ON" or "editor off")
end

function E:say(s) self.msg, self.msgT = s, 2.5 end

function E:selected()
  local w = self:work()
  if not (w and self.sel) then return nil end
  for _, l in ipairs(E.TYPES) do
    for i, e in ipairs(w[l]) do if e.id == self.sel then return e, l, i end end
  end
  return nil
end

function E:all()
  local w = self:work()
  local out = {}
  if not w then return out end
  for i, l in ipairs(E.TYPES) do
    if self.layer == 0 or self.layer == i then for _, e in ipairs(w[l] or {}) do out[#out + 1] = { e = e, l = l } end end
  end
  return out
end

-- round 2: the edit layer (0 = all); a layer also sets the type N makes
function E:setLayer(i)
  self.layer = i
  if i > 0 then self.typeIx = i end
  local e, l = self:selected()
  if e and i > 0 and E.TYPES[i] ~= l then self.sel = nil end
  self:say("layer " .. (i == 0 and "ALL" or E.TYPE_LABEL[E.TYPES[i]]))
end

function E:cycle(d)
  local list = self:all()
  if #list == 0 then self.sel = nil; return end
  local ix = 0
  for i, it in ipairs(list) do if it.e.id == self.sel then ix = i end end
  ix = (ix - 1 + d) % #list + 1
  self.sel = list[ix].e.id
  self.armDelete = nil
end

function E:freshId(prefix)
  local w = self:work()
  local used = {}
  local w = self:work()
  for _, l in ipairs(E.TYPES) do for _, e in ipairs(w and w[l] or {}) do used[e.id] = true end end
  local n = 1
  while used[prefix .. "_" .. n] do n = n + 1 end
  return prefix .. "_" .. n
end

-- a script any + trigger may name by default (the first quest's first script)
function E:defaultScript()
  local c = self.s.watcher.content
  local ids = {}
  for id, q in pairs(c.quests) do if q.scripts and next(q.scripts) then ids[#ids + 1] = id end end
  table.sort(ids)
  local q = ids[1] and c.quests[ids[1]]
  if not q then return nil end
  local names = {}
  for n in pairs(q.scripts) do names[#names + 1] = n end
  table.sort(names)
  return ids[1] .. "." .. names[1]
end

function E:newAt()
  local f = self:field()
  local w = self:work(f)
  if not (f and w and f.player) then return end
  self:remember()
  local p = f.player
  local l = E.TYPES[self.typeIx]
  local fx, fz = math.sin(math.rad(p.facing)), math.cos(math.rad(p.facing))
  local x, z = math.floor((p.x + fx * 14) * 10 + 0.5) / 10, math.floor((p.z + fz * 14) * 10 + 0.5) / 10
  local e = { x = x, y = math.floor(p.y * 10 + 0.5) / 10, z = z, f = math.floor((p.facing + 180) % 360) }
  if l == "npcs" then e.id = self:freshId("npc"); e.char = self.lastChar or E.DEFAULT_CHAR
  elseif l == "triggers" then
    e.id = self:freshId("trigger"); e.w, e.d, e.h, e.f = 8, 8, 20, nil
    e.script = self:defaultScript()
    if not e.script then self:say("no + script to point a trigger at"); return end
    e.once = true
  elseif l == "doors" then e.id = self:freshId("door"); e.r = 6; e.f = nil; e.to = { room = f.rec.name, entry = 1 }
  elseif l == "props" then e.id = self:freshId("prop"); e.model = self.lastModel or "t_box_00"; e.solid = true
  elseif E.ROAD_TYPES[l] then
    if not w._frame then self:say("stops and road events belong to road rooms (plus:road_...)"); return end
    e.f = nil
    if l == "stops" then e.id = self:freshId("stop"); e.title = "NEW STOP"; e.r = 200
    else
      local tr = {}
      for ref in pairs(self.s.watcher.content.trainers or {}) do tr[#tr + 1] = ref end
      table.sort(tr)
      e.id = self:freshId("event"); e.kind = "roadblock"; e.r = 260; e.trainer = tr[1]
    end
  elseif l == "obstacles" then -- round 7
    local kind = self.lastObstacle or "crack"
    e.id = self:freshId(kind); e.kind = kind
    if kind == "gate" or kind == "climb" then e.w = 40 elseif kind == "water" or kind == "deep" then e.r = 30 end
  elseif l == "zones" then
    local tables = self:choices("zones")
    if #tables == 0 then self:say("no + encounter table for a zone"); return end
    e.id = self:freshId("zone"); e.w, e.d, e.h, e.f = 10, 10, 20, nil
    e.table, e.rate = tables[1], 0.1
  end
  w[l][#w[l] + 1] = e
  self.sel = e.id
  self:apply()
  self:say("new " .. E.TYPE_LABEL[l] .. " " .. e.id)
end

function E:nudge(dx, dy, dz, df)
  local e, l = self:selected()
  if not e then return end
  self:remember()
  local f = self:field()
  -- x / z in camera space: "up" moves away from the camera
  if (dx ~= 0 or dz ~= 0) and f then
    local yaw = f.camYaw or 0
    local rx, rz = math.cos(yaw), -math.sin(yaw)
    local fx, fz = -math.sin(yaw), -math.cos(yaw)
    local wx, wz = rx * dx + fx * dz, rz * dx + fz * dz
    e.x = math.floor((e.x + wx) * 10 + 0.5) / 10
    e.z = math.floor((e.z + wz) * 10 + 0.5) / 10
  end
  if dy ~= 0 then e.y = math.floor((e.y + dy) * 10 + 0.5) / 10 end
  if df ~= 0 and l ~= "triggers" and l ~= "doors" and l ~= "zones" and not E.ROAD_TYPES[l] then e.f = math.floor(((e.f or 0) + df) % 360) end
  self:apply()
end

function E:resize(d)
  local e, l = self:selected()
  if not e then return end
  self:remember()
  if l == "triggers" or l == "zones" then e.w, e.d = math.max(1, e.w + d), math.max(1, e.d + d)
  elseif l == "doors" then e.r = math.max(1, (e.r or 6) + d)
  elseif E.ROAD_TYPES[l] then e.r = math.max(20, (e.r or 200) + d * 10) -- round 6: a stop's / event's circle
  elseif l == "obstacles" then -- round 7: a gate's / climb face's width, a water patch's radius
    if e.kind == "gate" or e.kind == "climb" then e.w = math.max(8, (e.w or 40) + d * 4)
    elseif e.kind == "water" or e.kind == "deep" then e.r = math.max(8, (e.r or 30) + d * 4) end
  end
  self:apply()
end

function E:moveToPlayer()
  local e = self:selected()
  local f = self:field()
  if not (e and f and f.player) then return end
  self:remember()
  e.x, e.y, e.z = math.floor(f.player.x * 10 + 0.5) / 10, math.floor(f.player.y * 10 + 0.5) / 10, math.floor(f.player.z * 10 + 0.5) / 10
  self:apply()
end

function E:delete()
  local e, l, i = self:selected()
  if not e then return end
  if self.armDelete ~= e.id then self.armDelete = e.id; self:say("delete " .. e.id .. "? press again"); return end
  self:remember()
  table.remove(self:work()[l], i)
  self.sel, self.armDelete = nil, nil
  self:apply()
  self:say("deleted " .. e.id)
end

-- the record as a + data file (validated before it is written)
local function clean(list)
  local out = copyList(list)
  for _, e in ipairs(out) do e._src = nil end
  return out
end
local function same(a, b)
  if type(a) ~= type(b) then return false end
  if type(a) ~= "table" then return a == b end
  for k, v in pairs(a) do if k ~= "_src" and not same(v, b[k]) then return false end end
  for k in pairs(b) do if k ~= "_src" and a[k] == nil then return false end end
  return true
end
E.same = same

-- the full record (export) or, with diff = true, an overlay's change over the repo's
-- (round 3: the dev file; changed / new entities + `removed` repo ids)
function E:record(diff)
  local w = self:work()
  if not w then return nil end
  local rec = {}
  local data = w.kind == "room" and self:dataOf(w) or w
  for k, v in pairs(data) do if k:sub(1, 1) ~= "_" then rec[k] = v end end
  for _, l in ipairs(E.TYPES) do rec[l] = clean(data[l]) end
  rec.stops, rec.revents = nil, nil
  if diff and w.kind == "overlay" and w._repo then
    local removed = {}
    for _, l in ipairs(E.TYPES) do
      local byId = {}
      for _, e in ipairs(w._repo[l] or {}) do byId[e.id] = e end
      local keep, here = {}, {}
      for _, e in ipairs(rec[l] or {}) do
        here[e.id] = true
        if not (byId[e.id] and same(e, byId[e.id])) then keep[#keep + 1] = e end
      end
      for id in pairs(byId) do if not here[id] then removed[#removed + 1] = id end end
      rec[l] = keep
    end
    table.sort(removed)
    rec.removed = #removed > 0 and removed or nil
  end
  rec.removed = diff and rec.removed or nil
  for _, l in ipairs(E.TYPES) do if rec[l] and #rec[l] == 0 then rec[l] = nil end end
  return rec
end

function E.fileName(roomName) return (roomName:gsub("[^%w_]", "_")) .. ".lua" end

function E:save()
  local rec = self:record(true)
  if not rec then return false end
  local v = Content.validate(rec, "editor")
  if #v.errors > 0 then self:say("not saved: " .. v.errors[1]); return false, v.errors end
  local dir = require("src.colosseum.plus.PlusMode").DEV_DIR .. "/overlays"
  pcall(love.filesystem.createDirectory, dir)
  local name = rec.kind == "room" and rec.id or rec.room
  local path = dir .. "/" .. E.fileName(name)
  local text = Save.serialize(rec, "-- COLOSSEUM+ room editor output: original + data (no disc data). Room " .. name .. "\n")
  local ok, err = pcall(Save.rawWrite, path, text)
  if not ok then self:say("save failed: " .. tostring(err)); return false end
  self.saves = self.saves + 1
  self.lastSaved = path
  self:say("saved " .. path)
  return true, path
end

-- ---- round 2: the picker -------------------------------------------------------------------
-- the values the picker cycles for a layer (sorted refs from the live content)
function E:choices(l)
  local c = self.s.watcher.content
  local out = {}
  if l == "npcs" or l == "triggers" then
    for id, q in pairs(c.quests) do for n, fn in pairs(q.scripts or {}) do if type(fn) == "function" then out[#out + 1] = id .. "." .. n end end end
    table.sort(out)
    if l == "npcs" then
      local tr = {}
      for ref in pairs(c.trainers or {}) do tr[#tr + 1] = "trainer:" .. ref end
      table.sort(tr)
      for _, r in ipairs(tr) do out[#out + 1] = r end
      table.insert(out, 1, "none")
    end
  elseif l == "zones" then
    for ref in pairs(c.encounters or {}) do out[#out + 1] = ref end
    table.sort(out)
  elseif l == "revents" then -- round 6: the + trainer a road event stops Wes for
    for ref in pairs(c.trainers or {}) do out[#out + 1] = ref end
    table.sort(out)
  elseif l == "stops" then
    out = { "camp", "ruins", "cave", "oasis", "relay", "cafe", "overlook", "checkpoint" }
  elseif l == "obstacles" then out = E.OBSTACLE_KINDS -- round 7
  elseif l == "doors" then
    local f = self:field()
    for id in pairs(c.rooms) do out[#out + 1] = id end
    table.sort(out)
    if f and f.rec then
      local base = f.rec.plusBase or f.rec.name
      if base and base:sub(1, 5) ~= "plus:" then table.insert(out, 1, base) end
    end
  end
  return out
end

-- the selected entity's current pick (as the picker lists it)
function E.current(e, l)
  if l == "npcs" then return e.trainer and ("trainer:" .. e.trainer) or e.talk or "none" end
  if l == "triggers" then return e.script end
  if l == "zones" then return e.table end
  if l == "doors" then return e.to and e.to.room end
  if l == "revents" then return e.trainer end
  if l == "stops" then return e.kind end
  if l == "obstacles" then return e.kind end
  return nil
end

function E:pick(d)
  local e, l = self:selected()
  if not e then self:say("select something first (Tab / LB RB)"); return end
  self:remember()
  local list = self:choices(l)
  if #list == 0 then self:say("nothing to pick for a " .. E.TYPE_LABEL[l]); return end
  local cur = E.current(e, l)
  local ix = 0
  for i, v in ipairs(list) do if v == cur then ix = i end end
  ix = (ix - 1 + (d or 1)) % #list + 1
  local v = list[ix]
  if l == "npcs" then
    e.talk, e.trainer = nil, nil
    if v:sub(1, 8) == "trainer:" then e.trainer = v:sub(9); e.sight = e.sight or 30
    elseif v ~= "none" then e.talk = v end
  elseif l == "triggers" then e.script = v
  elseif l == "zones" then e.table = v
  elseif l == "doors" then e.to = { room = v, entry = (e.to and e.to.entry) or 1 }
  elseif l == "revents" then e.trainer = v
  elseif l == "stops" then e.kind = v
  elseif l == "obstacles" then e.kind = v; self.lastObstacle = v end
  self:apply()
  self:say(("%s %s -> %s"):format(E.TYPE_LABEL[l], e.id, v))
end

function E:charStep(d)
  local e, l = self:selected()
  if not (e and l == "npcs") then self:say("select an NPC to change its character row"); return end
  self:remember()
  e.char = math.max(0, (e.char or E.DEFAULT_CHAR) + d)
  self.lastChar = e.char
  self:apply()
  local f = self:field()
  local row = f and f.character and f:character(e.char)
  self:say(("NPC %s: character row %d (%s)"):format(e.id, e.char, tostring(row and row.name or "no row")))
end

-- ---- round 3: the model / stage picker, + room entry points, the people list -------------------
-- a prop's cache model names (the room's own archive first), a zone's battle stages (*_bf)
function E:modelChoices(l, f)
  f = f or self:field()
  local out = {}
  if not f then return out end
  if l == "props" then
    local idx = f.index
    local own, rest, seen = {}, {}, {}
    local arch = f.rec and (f.rec.plusBase or f.rec.archive)
    for _, m in ipairs(idx and idx.models or {}) do
      local n = m.name
      if type(n) == "string" and not seen[n] then
        seen[n] = true
        if m.archive == arch then own[#own + 1] = n else rest[#rest + 1] = n end
      end
    end
    table.sort(own); table.sort(rest)
    do -- round 4: the original Blender models (models records) come first
      local pm = {}
      for id in pairs(self.s.watcher.content.models or {}) do pm[#pm + 1] = "plus:" .. id end
      table.sort(pm)
      for _, n in ipairs(pm) do out[#out + 1] = n end
    end
    for _, n in ipairs(own) do out[#out + 1] = n end
    for _, n in ipairs(rest) do out[#out + 1] = n end
  elseif l == "zones" then
    local b18
    pcall(function() b18 = require("src.colosseum.battle.BattleApp").data(f).b18 end)
    local own = f.rec and ((f.rec.plusBase or f.rec.archive) .. "_bf")
    for _, fr in pairs(b18 and b18.fields or {}) do if type(fr.archive) == "string" then out[#out + 1] = fr.archive end end
    table.sort(out)
    table.insert(out, 1, "table")  -- = the encounter table's own stage
    for i, n in ipairs(out) do if n == own and i > 1 then table.remove(out, i); table.insert(out, 2, n); break end end
  end
  return out
end

function E:pickModel(d)
  local e, l = self:selected()
  if not e or (l ~= "props" and l ~= "zones" and l ~= "npcs") then self:say("select a PROP (model), a ZONE (battle stage) or an NPC (character row)"); return end
  if l == "npcs" then return self:charStep(d or 1) end
  local list = self:modelChoices(l)
  if #list == 0 then self:say("no " .. (l == "props" and "models" or "stages") .. " in the cache"); return end
  self:remember()
  local cur = l == "props" and e.model or (e.stage or "table")
  local ix = 0
  for i, v in ipairs(list) do if v == cur then ix = i end end
  ix = (ix - 1 + (d or 1)) % #list + 1
  if l == "props" then e.model = list[ix]; self.lastModel = e.model
  else e.stage = list[ix] ~= "table" and list[ix] or nil end
  self:apply()
  self:say(("%s %s: %s %s (%d/%d)"):format(E.TYPE_LABEL[l], e.id, l == "props" and "model" or "stage", list[ix], ix, #list))
end

-- + room entry points ({ x, y, z, f }) at Wes / remove the last
function E:entryAdd()
  local f = self:field()
  local w = f and self:work(f)
  if not (w and w.kind == "room" and f.player) then self:say("entry points belong to + rooms (plus:...)"); return end
  self:remember()
  local p = f.player
  w.entries[#w.entries + 1] = { math.floor(p.x * 10 + 0.5) / 10, math.floor(p.y * 10 + 0.5) / 10, math.floor(p.z * 10 + 0.5) / 10, math.floor(p.facing or 0) }
  self:apply()
  self:say(("entry %d at Wes"):format(#w.entries))
end
function E:entryRemove()
  local f = self:field()
  local w = f and self:work(f)
  if not (w and w.kind == "room") then self:say("entry points belong to + rooms (plus:...)"); return end
  if #w.entries <= 1 then self:say("a + room keeps at least one entry"); return end
  self:remember()
  table.remove(w.entries)
  self:apply()
  self:say(("entries: %d"):format(#w.entries))
end

-- ---- round 2: export into the repo's data ---------------------------------------------------
-- the repo folder: COLOPLUS_REPO, else colosseum_plus/dev/repo.txt (one line), else the game's source folder
function E.repoRoot()
  local env = os.getenv and os.getenv("COLOPLUS_REPO")
  local cands = {}
  if env and env ~= "" then cands[#cands + 1] = env end
  local okR, txt = pcall(function() return love.filesystem.read(require("src.colosseum.plus.PlusMode").DEV_DIR .. "/repo.txt") end)
  if okR and type(txt) == "string" then cands[#cands + 1] = (txt:gsub("%s+$", "")) end
  local okS, src = pcall(function() return love.filesystem.getSource() end)
  if okS and type(src) == "string" then cands[#cands + 1] = src end
  for _, r in ipairs(cands) do
    r = r:gsub("\\", "/"):gsub("/$", "")
    local fh = io.open(r .. "/src/colosseum/plus/data/manifest.lua", "rb")
    if fh then fh:close(); return r end
  end
  return nil
end

-- original + data only: a validated record whose strings are ids / references / model names
E.MAX_STRING = 80
function E.originalCheck(rec)
  local v = Content.validate(rec, "export")
  if #v.errors > 0 then return false, v.errors[1] end
  local bad
  local function walk(t, path)
    for k, x in pairs(t) do
      if type(x) == "table" then walk(x, path .. "." .. tostring(k))
      elseif type(x) == "string" and (#x > E.MAX_STRING or x:find("[%c\128-\255]")) then bad = path .. "." .. tostring(k)
      elseif type(x) == "function" then bad = path .. "." .. tostring(k) .. " (code)" end
    end
  end
  walk(rec, "record")
  if bad then return false, "not plain + data: " .. bad end
  return true
end

-- the manifest with `rel` listed (inserted at the end of its files list)
function E.manifestWith(src, rel)
  if src:find('"' .. rel:gsub("%p", "%%%0") .. '"') then return src, false end
  local a, b = src:find("files%s*=%s*{")
  if not a then return nil end
  local depth, i = 1, b + 1
  while i <= #src and depth > 0 do
    local ch = src:sub(i, i)
    if ch == "{" then depth = depth + 1 elseif ch == "}" then depth = depth - 1 end
    i = i + 1
  end
  local close = i - 1
  local before = src:sub(1, close - 1):gsub("%s*$", "")
  if not before:match("[,{]$") then before = before .. "," end
  return before .. '\n    "' .. rel .. '",\n  ' .. src:sub(close), true
end

function E:export()
  local rec = self:record()
  if not rec then return false end
  local ok, why = E.originalCheck(rec)
  if not ok then self:say("not exported: " .. tostring(why)); return false, why end
  local root = E.repoRoot()
  if not root then self:say("not exported: no repo folder (set COLOPLUS_REPO or colosseum_plus/dev/repo.txt)"); return false end
  local name = rec.kind == "room" and rec.id:gsub("^plus:", "") or rec.room
  local rel = (rec.kind == "room" and "rooms/" or "overlays/") .. E.fileName(name)
  local dir = root .. "/src/colosseum/plus/data/"
  local text = Save.serialize(rec, "-- COLOSSEUM+ " .. rec.kind .. " (room editor export): original + data, disc assets by reference only. " .. name .. "\n")
  local fh = io.open(dir .. rel, "wb")
  if not fh then self:say("not exported: cannot write " .. dir .. rel); return false end
  fh:write(text); fh:close()
  local mh = io.open(dir .. "manifest.lua", "rb")
  local msrc = mh and mh:read("*a"); if mh then mh:close() end
  local added = false
  if msrc then
    local nsrc, did = E.manifestWith(msrc, rel)
    if nsrc and did then
      local mw = io.open(dir .. "manifest.lua", "wb")
      if mw then mw:write(nsrc); mw:close(); added = true end
    end
  end
  self.exports = self.exports + 1
  self.lastExport = dir .. rel
  self:say(("exported %s%s"):format(rel, added and " (+ manifest)" or ""))
  return true, dir .. rel
end

-- ---- input ----------------------------------------------------------------------------
function E:keypressed(key)
  if key == "f8" then self:toggle(); return true end
  if not self.active then return false end
  local shift = love.keyboard and love.keyboard.isDown("lshift", "rshift")
  local ctrl = love.keyboard and love.keyboard.isDown("lctrl", "rctrl")
  -- round 8: the KIT picker takes its keys first (export / save / help stay the editor's)
  if self.kit and self.kit.open and not (key == "f9" or key == "f5" or key == "f1" or ctrl) and self.kit:keypressed(key) then return true end
  if self.library and (self.library.open or key == "b") and not (key == "f9" or key == "f5" or key == "f1") and self.library:keypressed(key, ctrl, shift) then return true end -- assets1
  if key == "k" and self.kit and not ctrl then self.kit:toggle(); return true end
  local st = shift and 5 or 1
  if key == "tab" then self:cycle(shift and -1 or 1)
  elseif key == "0" then self:setLayer(0)
  elseif key:match("^[1-8]$") then self:setLayer(tonumber(key))
  elseif key == "n" or key == "insert" then self:newAt()
  elseif key == "m" then self:moveToPlayer()
  elseif key == "p" then self:pick(shift and -1 or 1)
  elseif key == "c" then self:charStep(shift and -1 or 1)
  elseif key == "up" then self:nudge(0, 0, st, 0)
  elseif key == "down" then self:nudge(0, 0, -st, 0)
  elseif key == "left" then self:nudge(-st, 0, 0, 0)
  elseif key == "right" then self:nudge(st, 0, 0, 0)
  elseif key == "u" then self:nudge(0, -st, 0, 0)
  elseif key == "o" then self:nudge(0, st, 0, 0)
  elseif key == "," then self:nudge(0, 0, 0, -15)
  elseif key == "." then self:nudge(0, 0, 0, 15)
  elseif key == "[" then self:resize(-1)
  elseif key == "]" then self:resize(1)
  elseif key == "delete" then self:delete()
  elseif (key == "s" and ctrl) or key == "f5" then self:save()
  elseif (key == "e" and ctrl) or key == "f9" then self:export()
  elseif key == "f1" then self.help = not self.help
  elseif key == "z" and ctrl then self:undoLast()
  elseif key == "g" then self:pickModel(shift and -1 or 1)
  elseif key == "e" and not ctrl then if shift then self:entryRemove() else self:entryAdd() end
  elseif key == "f2" then self.people = not self.people
  elseif key == "escape" then if self.help then self.help = false elseif self.sel then self.sel = nil else self:toggle() end
  else return false end -- walking keys, room keys etc. go to the field
  return true
end

local function padDown(b)
  local ok, sticks = pcall(love.joystick.getJoysticks)
  if not ok then return false end
  for _, j in ipairs(sticks) do if j:isGamepad() and j:isGamepadDown(b) then return true end end
  return false
end
E.padDown = padDown

function E:gamepadpressed(b)
  if b == "rightstick" then self:toggle(); return true end
  if not self.active then return false end
  local lb = E.padDown("leftshoulder")
  -- round 8: the KIT picker (LB held + X opens it; START still exports)
  if self.kit and self.kit.open and b ~= "start" and self.kit:gamepadpressed(b, lb) then return true end
  if b == "x" and lb and self.kit then self.kit:toggle(); return true end
  if self.library and b ~= "start" and self.library:gamepadpressed(b, lb) then return true end -- assets1: LB held + Y opens the library
  if b == "leftshoulder" then self:cycle(-1)
  elseif b == "rightshoulder" then self:cycle(1)
  elseif b == "x" then self:setLayer((self.layer + 1) % (#E.TYPES + 1))
  elseif b == "a" then if lb then self:entryAdd() else self:newAt() end
  elseif b == "y" then self:delete()
  elseif b == "start" then if lb then self:export() else self:save() end
  elseif b == "back" then if lb then self.people = not self.people else self.help = not self.help end
  elseif b == "b" then if lb then self:undoLast() elseif self.help then self.help = false elseif self.sel then self.sel = nil else self:toggle() end
  elseif b == "leftstick" then if lb then self:pickModel(1) else self:pick(1) end
  elseif b == "dpup" then if lb then self:nudge(0, 1, 0, 0) else self:nudge(0, 0, 1, 0) end
  elseif b == "dpdown" then if lb then self:nudge(0, -1, 0, 0) else self:nudge(0, 0, -1, 0) end
  elseif b == "dpleft" then if lb then self:nudge(0, 0, 0, -15) else self:nudge(-1, 0, 0, 0) end
  elseif b == "dpright" then if lb then self:nudge(0, 0, 0, 15) else self:nudge(1, 0, 0, 0) end
  end
  return true
end

-- ---- mouse / touch: pick + drag -------------------------------------------------------
function E:project(f, x, y, z)
  local vp = f.viewProj
  if not vp then return nil end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 0.01 then return nil end
  local L = f:layout()
  return L.view.x + (cx / cw + 1) / 2 * L.view.w, L.view.y + (1 - cy / cw) / 2 * L.view.h
end

function E:touchpressed(id, x, y)
  if not self.active then return false end
  local f = self:field()
  if not f then return false end
  local best, bd
  for _, it in ipairs(self:all()) do
    local sx, sy = self:project(f, it.e.x, it.e.y + (it.l == "npcs" and 8 or 2), it.e.z)
    if sx then
      local d = math.sqrt((sx - x) ^ 2 + (sy - y) ^ 2)
      if d < E.PICK_PX and (not bd or d < bd) then best, bd = it, d end
    end
  end
  if not best then return false end
  self.sel = best.e.id
  self.drag = { id = id, x = x, y = y }
  return true
end

function E:touchmoved(id, x, y)
  local d = self.drag
  if not (d and d.id == id) then return false end
  local f = self:field()
  if not f then return true end
  local L = f:layout()
  local upp = 2 * (f.camDistEff or f.camDist or 80) * math.tan(math.rad(22.5)) / math.max(1, L.view.h)
  self:nudge((x - d.x) * upp, 0, -(y - d.y) * upp, 0)
  d.x, d.y = x, y
  return true
end

function E:touchreleased(id)
  if self.drag and self.drag.id == id then self.drag = nil; return true end
  return false
end

function E:update(dt)
  if self.msgT then self.msgT = self.msgT - dt; if self.msgT <= 0 then self.msg, self.msgT = nil, nil end end
  local f = self:field()
  if not f then return end
  if self.kit and self.kit.open then pcall(self.kit.update, self.kit, dt, f) end -- round 8
  -- round 4: HOT RELOAD of + models while editing: a re-exported .glb is converted again and
  -- every actor using it is rebuilt in place (PlusModelImport.changed / PlusBoot's poll does the same outside the editor)
  self.modelPollT = (self.modelPollT or 0) + dt
  if self.modelPollT >= 1 then
    self.modelPollT = 0
    local MI = require("src.colosseum.plus.PlusModelImport")
    local okC, changed, id = pcall(MI.changed, self.s.watcher.content)
    if okC and changed then
      local okR = pcall(self.s.watcher.reload, self.s.watcher)
      if okR then self.s.runner.content = self.s.watcher.content end
      self.s.field.dirty = true
      self.modelReloads = (self.modelReloads or 0) + 1
      self:say("model " .. tostring(id) .. " re-exported: reloaded (" .. self.modelReloads .. ")")
    end
  end
  -- a held D-pad / arrow key nudges, so it must not walk Wes too (WASD / the stick still walk)
  local held = love.keyboard and love.keyboard.isDown("up", "down", "left", "right") or false
  local ok, sticks = pcall(love.joystick.getJoysticks)
  if ok then
    for _, j in ipairs(sticks) do
      if j:isGamepad() and j:isGamepadDown("dpup", "dpdown", "dpleft", "dpright") then held = true end
    end
  end
  if held then self.lockMove = self.lockMove or { 0, 0, 0, false }; f.autoMove = self.lockMove
  elseif f.autoMove == self.lockMove and self.lockMove then f.autoMove = nil end
end

-- ---- drawing ----------------------------------------------------------------------------
E.COLORS = { npcs = { 0.3, 0.85, 1 }, triggers = { 1, 0.75, 0.2 }, doors = { 0.5, 1, 0.45 }, props = { 0.85, 0.6, 1 }, zones = { 1, 0.45, 0.4 },
  stops = { 1, 0.9, 0.35 }, revents = { 1, 0.3, 0.75 }, obstacles = { 0.95, 0.55, 0.25 } }

function E:draw()
  local f = self:field()
  if not (f and self.active) then
    if self.msg and f then
      love.graphics.setColor(1, 1, 0.6, 1); love.graphics.print(self.msg, 12, f:layout().top + 8)
    end
    return
  end
  local g = love.graphics
  local L = f:layout()
  local fnt = f:font(12 * L.u)
  g.setFont(fnt)
  g.setLineWidth(2)
  for _, it in ipairs(self:all()) do
    local e, l = it.e, it.l
    local c = E.COLORS[l]
    local selected = e.id == self.sel
    g.setColor(c[1], c[2], c[3], selected and 1 or 0.75)
    if l == "triggers" or l == "zones" then
      local pts = {}
      for _, k in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
        local sx, sy = self:project(f, e.x + k[1] * e.w, e.y, e.z + k[2] * e.d)
        if sx then pts[#pts + 1] = sx; pts[#pts + 1] = sy end
      end
      if #pts == 8 then g.polygon("line", pts) end
    elseif l == "doors" or E.ROAD_TYPES[l] then
      local pts = {}
      for i = 0, 15 do
        local a = i / 16 * math.pi * 2
        local sx, sy = self:project(f, e.x + math.cos(a) * (e.r or 6), e.y, e.z + math.sin(a) * (e.r or 6))
        if sx then pts[#pts + 1] = sx; pts[#pts + 1] = sy end
      end
      if #pts >= 6 then g.polygon("line", pts) end
    end
    local sx, sy = self:project(f, e.x, e.y + (l == "npcs" and 8 or 2), e.z)
    if sx then
      g.circle(selected and "fill" or "line", sx, sy, selected and 7 or 6)
      local r, gg, b, a = g.getColor()
      g.setColor(0, 0, 0, 0.8)
      g.print(e.id, sx + 10, sy - fnt:getHeight() / 2 + 1)
      g.setColor(r, gg, b, a)
      g.print(e.id .. (l == "stops" and ("  " .. tostring(e.title)) or ((l == "revents" or l == "obstacles") and ("  " .. tostring(e.kind) .. (l == "revents" and (" " .. tostring(e.trainer)) or "")) or "")), sx + 9, sy - fnt:getHeight() / 2)
    end
  end
  -- the panel
  local e, l = self:selected()
  local w = self:work()
  local pickTxt = e and E.current(e, l)
  local lines = {
    ("ROOM EDITOR  %s  (%s)   layer: %s   new: %s   entities %d   saves %d   exports %d"):format(f.rec.name, w and w.kind or "-",
      self.layer == 0 and "ALL" or E.TYPE_LABEL[E.TYPES[self.layer]], E.TYPE_LABEL[E.TYPES[self.typeIx]], #self:all(), self.saves, self.exports),
    e and ("selected %s %s  x %.1f y %.1f z %.1f%s%s"):format(E.TYPE_LABEL[l], e.id, e.x, e.y, e.z,
      e.f and (" f " .. e.f) or (e.w and (" size %d x %d"):format(e.w, e.d) or (e.r and (" r " .. e.r) or "")),
      (pickTxt and ("  [" .. pickTxt .. "]") or "") .. (e.char and ("  char " .. e.char) or "")) or "nothing selected",
    "keys: Tab select  0-8 layer (6 STOP 7 ROAD EVENT 8 OBSTACLE)  N new  M to Wes  P picker  C char  G model/stage  E entry  arrows/U O nudge  , . turn  [ ] size  Del  Ctrl+Z undo  Ctrl+S save  Ctrl+E export  F1 help  F2 people",
    "pad: LB/RB select  X layer  A new  L3 picker  D-pad nudge (LB: height/turn)  Y delete  LB+B undo  START save  LB+START export  BACK help",
  }
  if e and l == "npcs" and f.character then
    local row = f:character(e.char or 0)
    lines[2] = lines[2] .. "  model " .. tostring(row and row.name or "-") .. "  status " .. tostring(self.s.field.why and self.s.field.why[e.id] or "-")
  elseif e and l == "props" then lines[2] = lines[2] .. (e.piece and ("  piece " .. tostring(e.piece) .. (e.scale and (" x" .. e.scale) or "")) or ("  model " .. tostring(e.model))) -- assets1: piece
  elseif e and l == "zones" then lines[2] = lines[2] .. "  stage " .. tostring(e.stage or "(table's)") end
  if w and w.kind == "room" then lines[1] = lines[1] .. ("   entries %d"):format(#(w.entries or {})) end
  if w and w._frame then -- round 6: the road layer's own line (road units of the selection, the frame)
    local rx, rz = 0, 0
    if e and e.x then rx, rz = w._frame:toLocal(e.x, e.z) end
    table.insert(lines, 2, ("ROAD %s  heading a->b %d deg (%s, %s)  stops %d  road events %d%s"):format(tostring(w.segment and w.segment.id),
      math.floor(math.deg(w._frame.dir) + 0.5), require("src.colosseum.plus.road.RoadFrame").compass(w._frame.dir), w._frame.src or "?",
      #w.stops, #w.revents, e and (("   selection in road units: x %.0f z %.0f"):format(rx, rz)) or ""))
  end
  if self.msg then lines[#lines + 1] = self.msg end
  local lh = fnt:getHeight() + 2
  local h = #lines * lh + 10
  local y0 = L.view.y + L.view.h - h
  g.setColor(0.03, 0.05, 0.1, 0.82)
  g.rectangle("fill", L.view.x, y0, L.view.w, h)
  g.setColor(0.95, 0.72, 0.18, 1)
  g.print(lines[1], L.view.x + 8, y0 + 5)
  g.setColor(1, 1, 1, 1)
  for i = 2, #lines do g.print(lines[i], L.view.x + 8, y0 + 5 + (i - 1) * lh) end
  g.setLineWidth(1)
  -- round 3: a + room's entry points (white, numbered)
  if w and w.kind == "room" then
    for i, en in ipairs(w.entries or {}) do
      local ex, ey, ez = en[1], en[2], en[3]
      if ex then
        local sx, sy = self:project(f, ex, (ey or 0) + 2, ez)
        if sx then g.setColor(1, 1, 1, 0.9); g.rectangle("line", sx - 6, sy - 6, 12, 12); g.print("E" .. i, sx + 8, sy - 8) end
      end
    end
  end
  if self.people then self:drawPeople(L, fnt) end
  if self.help then self:drawHelp(L, fnt) end
  if self.kit and self.kit.open then local okK, eK = pcall(self.kit.draw, self.kit, f); if not okK then self:say("KIT draw: " .. tostring(eK)) end end -- round 8
  if self.library and self.library.open then local okB, eB = pcall(self.library.draw, self.library, f); if not okB then self:say("LIBRARY draw: " .. tostring(eB)) end end -- assets1
end

-- round 3: every + entity of the room, shown or why absent (PlusField.statusList)
function E:drawPeople(L, fnt)
  local g = love.graphics
  local list = self.s.field:statusList()
  local rows = { "PEOPLE AND THINGS OF THIS ROOM  (F2 / LB+BACK closes)" }
  for _, it in ipairs(list) do
    rows[#rows + 1] = ("%-8s %-14s %s%s"):format(E.TYPE_LABEL[it.kind] or it.kind, it.id, tostring(it.status), it.src and ("   [" .. it.src .. "]") or "")
  end
  if #list == 0 then rows[#rows + 1] = "(no + entities here)" end
  local lh = fnt:getHeight() + 3
  local w = 0
  for _, r in ipairs(rows) do w = math.max(w, fnt:getWidth(r)) end
  w = math.min(L.view.w - 20, w + 30)
  local h = #rows * lh + 16
  local x, y = L.view.x + 10, L.view.y + 40
  g.setColor(0.02, 0.04, 0.09, 0.9); g.rectangle("fill", x, y, w, h, 8, 8)
  g.setColor(0.95, 0.72, 0.18, 1); g.rectangle("line", x, y, w, h, 8, 8)
  for i, r in ipairs(rows) do
    local absent = r:find("absent") ~= nil
    g.setColor(i == 1 and 0.95 or (absent and 1 or 0.85), i == 1 and 0.72 or (absent and 0.55 or 1), i == 1 and 0.18 or (absent and 0.5 or 0.85), 1)
    g.print(r, x + 12, y + 8 + (i - 1) * lh)
  end
  g.setColor(1, 1, 1, 1)
end

-- the help page: both layouts
function E:drawHelp(L, fnt)
  local g = love.graphics
  local lh = fnt:getHeight() + 4
  local rows = { "ROOM EDITOR HELP  (F1 / pad BACK closes)", "", "KEYBOARD" }
  for _, l in ipairs(E.HELP_KEYS) do rows[#rows + 1] = "  " .. l end
  rows[#rows + 1] = ""
  rows[#rows + 1] = "GAMEPAD"
  for _, l in ipairs(E.HELP_PAD) do rows[#rows + 1] = "  " .. l end
  rows[#rows + 1] = ""
  rows[#rows + 1] = "MOUSE / TOUCH  click a marker to select it, drag it on the ground"
  rows[#rows + 1] = "Layers: NPC (cyan) TRIGGER (amber) DOOR (green) PROP (violet) ZONE (red: + wild encounters)"
  local w = 0
  for _, r in ipairs(rows) do w = math.max(w, fnt:getWidth(r)) end
  w = math.min(L.view.w - 20, w + 30)
  local h = #rows * lh + 20
  local x, y = L.view.x + (L.view.w - w) / 2, L.view.y + 40
  g.setColor(0.02, 0.04, 0.09, 0.93)
  g.rectangle("fill", x, y, w, h, 10, 10)
  g.setColor(0.95, 0.72, 0.18, 1)
  g.rectangle("line", x, y, w, h, 10, 10)
  for i, r in ipairs(rows) do
    g.setColor(i == 1 and 0.95 or 1, i == 1 and 0.72 or 1, i == 1 and 0.18 or 1, 1)
    g.print(r, x + 15, y + 10 + (i - 1) * lh)
  end
  g.setColor(1, 1, 1, 1)
end

return E
