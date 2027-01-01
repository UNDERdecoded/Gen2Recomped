-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SAVE: a separate save for a + run, and the + flag / var namespace.
--
-- 1. THE REDIRECT. The port keeps its run in a dozen files at the save root
--    (colosseum_field_state.lua, colosseum_card.lua, colosseum_pc33.lua, ...),
--    written by many field modules. Rather than touch each of them, a + run
--    turns on a path map in love.filesystem: a root name "colosseum_<x>" (no
--    folder) becomes "colosseum_plus/slot<N>/colosseum_<x>". Settings that
--    belong to the player, not the run (graphics, options, textures) stay
--    shared (M.SHARED). The wrappers are installed once, the first time a +
--    run starts, and pass every call through unchanged while no + run is
--    active - a vanilla run in the same process sees the original paths.
--    SaveQueue42 (the story agent's off-thread room-entry save) wraps
--    love.filesystem.write too: it is installed FIRST so this map sits outside
--    it and the worker thread receives already-mapped names.
--
-- 2. THE + STATE (plus_state.lua in the slot): + flags, + vars and quest
--    state. Keys are "<namespace>.<name>" strings (a quest or chapter id, then
--    the name): they can never collide with the disc's numbered flags, which
--    live in a different table in a different file. Only + scripts reach this
--    store (PlusScript's api); disc scripts and natives never see it.

local M = {}

M.SHARED = { colosseum_options = true, colosseum_gfx = true, colosseum_tex = true, colosseum_front = true } -- (round 2: the front end's launcher option is a setting too)
M.KEY_PATTERN = "^[%a_][%w_]*%.[%a_][%w_%.]*$"
M.FUNCS = { "read", "write", "append", "getInfo", "remove", "newFile", "lines", "load", "getRealDirectory" }

local state = { installed = false, active = nil, orig = {}, maps = 0 }
M._state = state

-- the mapped path of a save name, or the name itself
function M.map(name)
  local dir = state.active
  if not dir or type(name) ~= "string" then return name end
  if name:find("[/\\]") or name:sub(1, 10) ~= "colosseum_" then return name end
  if name:sub(1, 14) == "colosseum_plus" then return name end
  local stem = name:match("^([^%.]+)")
  if M.SHARED[stem] then return name end
  state.maps = state.maps + 1
  return dir .. "/" .. name
end

function M.install(fsys)
  fsys = fsys or (love and love.filesystem)
  if state.installed or not fsys then return state.installed end
  -- the story agent's queued writer first (see the top); its own guard keeps it single
  pcall(function() require("src.colosseum.field.SaveQueue42").installWrite() end)
  for _, fn in ipairs(M.FUNCS) do
    local orig = fsys[fn]
    if type(orig) == "function" then
      state.orig[fn] = orig
      fsys[fn] = function(name, ...) return orig(M.map(name), ...) end
    end
  end
  state.installed, state.fs = true, fsys
  return true
end

-- turn the map on for a slot folder (created if missing)
function M.activate(dir, fsys)
  fsys = fsys or (love and love.filesystem)
  if fsys and fsys.createDirectory then fsys.createDirectory(dir) end
  M.install(fsys)
  state.active = dir
end

-- back to vanilla paths (the + run ended); queued writes go out first
function M.deactivate()
  if not state.active then return end
  pcall(function() require("src.colosseum.field.SaveQueue42").flush() end)
  state.active = nil
end

function M.activeDir() return state.active end
-- an unmapped write / read (the + state file, the editor's overlays)
function M.rawWrite(path, data)
  local f = state.orig.write or (love and love.filesystem and love.filesystem.write)
  return f(path, data)
end
function M.rawRead(path)
  local f = state.orig.read or (love and love.filesystem and love.filesystem.read)
  return f(path)
end

-- ---- serialisation ----------------------------------------------------------------
local function ser(v, out, indent)
  local t = type(v)
  if t == "number" then out[#out + 1] = (v == math.floor(v) and v > -2^53 and v < 2^53) and ("%d"):format(v) or ("%.14g"):format(v)
  elseif t == "string" then out[#out + 1] = ("%q"):format(v)
  elseif t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "table" then
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b)
      if type(a) == type(b) then return a < b end
      return type(a) == "number"
    end)
    out[#out + 1] = "{\n"
    local pad = indent .. "  "
    for _, k in ipairs(keys) do
      out[#out + 1] = pad
      if type(k) == "string" and k:match("^[%a_][%w_]*$") then out[#out + 1] = k .. " = "
      elseif type(k) == "number" then out[#out + 1] = ("[%d] = "):format(k)
      else out[#out + 1] = ("[%q] = "):format(tostring(k)) end
      ser(v[k], out, pad)
      out[#out + 1] = ",\n"
    end
    out[#out + 1] = indent .. "}"
  else out[#out + 1] = "nil" end
end
-- stable, readable Lua ("return { ... }"): sorted keys so diffs are small
function M.serialize(t, header)
  local out = { header or "", "return " }
  ser(t, out, "")
  out[#out + 1] = "\n"
  return table.concat(out)
end

-- ---- the + state --------------------------------------------------------------------
local Store = {}
Store.__index = Store
M.Store = Store

function M.fresh()
  return { version = 1, flags = {}, vars = {}, quests = {}, time = 0, room = nil, questsDone = 0 }
end

function M.validKey(k) return type(k) == "string" and k:match(M.KEY_PATTERN) ~= nil end

-- round 5: only the known shape of the road record survives a load
local function roomName(v) return type(v) == "string" and #v <= 64 and v:match("^[%w_:]+$") ~= nil end
function M.cleanRoad(r)
  local out = { visited = {}, odometer = tonumber(r.odometer) or 0, rideSteps = tonumber(r.rideSteps) or 0,
    migrated = r.migrated == true or nil, migratedPlaces = tonumber(r.migratedPlaces) }
  if type(r.visited) == "table" then for k, v in pairs(r.visited) do if roomName(k) and v == true then out.visited[k] = true end end end
  if type(r.stops) == "table" then
    out.stops = {}
    for k, v in pairs(r.stops) do if type(k) == "string" and k:match("^[%w_]+$") and v == true then out.stops[k] = true end end
  end
  local s = r.spot
  if type(s) == "table" and roomName(s.room) and type(s.bx) == "number" and type(s.bz) == "number" then
    out.spot = { room = s.room, mode = s.mode == "foot" and "foot" or "ride", bx = s.bx, bz = s.bz, bh = tonumber(s.bh) or 0,
      px = tonumber(s.px), pz = tonumber(s.pz), from = roomName(s.from) and s.from or nil }
  end
  local rt = r.route -- roadroute1: a ride over several roads, saved on the way
  if type(rt) == "table" and roomName(rt.from) and roomName(rt.via) and roomName(rt.to) then out.route = { from = rt.from, via = rt.via, to = rt.to } end
  return out
end

-- io = { read = fn(path), write = fn(path, data) } (tests pass their own)
function M.open(path, io_)
  local self = setmetatable({ path = path, io = io_ or { read = M.rawRead, write = M.rawWrite }, writes = 0 }, Store)
  local doc = require("src.colosseum.plus.PlusMode").readTable(path, self.io.read)
  self.doc = M.fresh()
  if doc then
    for _, k in ipairs({ "flags", "vars" }) do
      if type(doc[k]) == "table" then
        for key, v in pairs(doc[k]) do if M.validKey(key) then self.doc[k][key] = v end end
      end
    end
    if type(doc.quests) == "table" then
      for id, v in pairs(doc.quests) do if type(id) == "string" and id:match("^[%a_][%w_]*$") then self.doc.quests[id] = v end end
    end
    self.doc.time = tonumber(doc.time) or 0
    self.doc.room = type(doc.room) == "table" and doc.room or nil
    self.doc.questsDone = tonumber(doc.questsDone) or 0
    self.doc.start = type(doc.start) == "string" and doc.start or nil
    -- round 3: + mail ids (PlusMail) and the + catches (PlusCatch / PlusBattle)
    if type(doc.mailIds) == "table" then
      self.doc.mailIds = {}
      for ref, id in pairs(doc.mailIds) do if type(ref) == "string" and type(id) == "number" then self.doc.mailIds[ref] = id end end
    end
    if type(doc.caught) == "table" then
      self.doc.caught = {}
      for _, c in ipairs(doc.caught) do if type(c) == "table" then self.doc.caught[#self.doc.caught + 1] = c end end
    end
    -- round 5: the open road's record (road/RoadNet: visited places, odometer, the saved spot, stops seen)
    if type(doc.road) == "table" then self.doc.road = M.cleanRoad(doc.road) end
    do local okC, PC = pcall(require, "src.colosseum.plus.PlusContinue"); if okC then self.doc.cont = PC.clean(doc.cont) end end -- legends r2: the continue twin record
    if type(doc.daycare) == "table" then local okD, dc = pcall(require("src.colosseum.plus.daycare.DayCareRules").cleanStore, doc.daycare); if okD then self.doc.daycare = dc end end -- dex2: the Agate Day-Care (residents, Orwin's egg, the egg counter)
    if type(doc.trades) == "table" then local okT, tr = pcall(require("src.colosseum.plus.trade.FieldTrade").cleanLog, doc.trades); if okT then self.doc.trades = tr end end -- legends28: the in-field trades' log (plus/trade/FieldTrade)
    if type(doc.btHold) == "table" then local okH, hd = pcall(require("src.colosseum.plus.facility.BattleHall").cleanHold, doc.btHold); if okH then self.doc.btHold = hd end end -- legends29: a party held by the BATTLE HALL's rental format
    do pcall(function() require("src.colosseum.plus.summon.SummonField").registerOutpost() end); if type(doc.summon) == "table" then local okS, sm = pcall(require("src.colosseum.plus.summon.SummonState").clean, doc.summon); if okS then self.doc.summon = sm end end end -- summon1: the SIGNAL / BLANK TOME known to OutpostState.clean (below), the summon record (plus/summon)
    if type(doc.outpost) == "table" then local okO, op = pcall(require("src.colosseum.plus.outpost.OutpostState").clean, doc.outpost); if okO then self.doc.outpost = op end end -- build1: ORRE OUTPOSTS (bag, tools, kits, nodes, bases; plus/outpost/OutpostState.clean)
    self.loaded = true
  end
  return self
end

local function checkKey(k)
  if not M.validKey(k) then error("COLOSSEUM+ flag / var names are \"namespace.name\": " .. tostring(k), 3) end
end

function Store:flag(k) checkKey(k); return self.doc.flags[k] == true end
function Store:setFlag(k, v)
  checkKey(k)
  v = v == nil and true or (v and true or false)
  self.doc.flags[k] = v or nil
  self.dirty = true
end
function Store:var(k) checkKey(k); return self.doc.vars[k] end
function Store:setVar(k, v)
  checkKey(k)
  local t = type(v)
  if v ~= nil and t ~= "number" and t ~= "string" and t ~= "boolean" then error("a + var holds a number, string or boolean", 2) end
  self.doc.vars[k] = v
  self.dirty = true
end
function Store:quest(id) return self.doc.quests[id] end
function Store:setQuest(id, st)
  checkKey(id .. ".state")
  local was = self.doc.quests[id]
  self.doc.quests[id] = st
  if st == "done" and was ~= "done" then self.doc.questsDone = (self.doc.questsDone or 0) + 1 end
  self.dirty = true
end

function Store:save()
  self.doc.savedAt = os.time and os.time() or nil
  local ok, err = pcall(self.io.write, self.path, M.serialize(self.doc, "-- COLOSSEUM+ save state (generated)\n"))
  if ok then self.writes = self.writes + 1; self.dirty = false end
  return ok, err
end

return M
