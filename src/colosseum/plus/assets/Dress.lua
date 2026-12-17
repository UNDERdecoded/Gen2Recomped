-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ INTERIORS round 1: DRESS records (COLOSSEUM_PLUS.md 17.14) - room dressing kept in its OWN data files,
-- applied over + rooms after the content has loaded, so a room owned by another round (the ROAD agent's outposts,
-- Driftwood) is dressed without editing its file. Files are listed in data/dress/index.lua
-- (`return { kind = "dress_index", files = { "dress/<name>.lua", ... } }`); each returns
--
--   { kind = "dress", room = "plus:<id>",
--     size = { w, d, wallH? },        -- a generated interior (hm/HmGround "hall") re-sized: bounds, entry, exit, porch
--     surface = "<preset>" | { floor, wall, band?, trim?, plate? },   -- the floor / walls (assets/Furnish.SURFACES,
--                                     -- else assets/Buildings.DRESS presets; disc atlases by reference)
--     perim = u?,                      -- the drawn wall thickness (default 3 for halls: the disc's thin walls)
--     furnish = "<style>" | { style | look + kind, host = "<npc id>"?, keep = { {x0,z0,x1,z1} }? },  -- assets/Furnish
--     keepProps = bool?,               -- furnishing drops the room's earlier props unless true
--     remove = { ids }, move = { [npc id] = { x, z, f } },
--     props = { ... }, npcs = { ... }, obstacles = { ... }, walls = { {x0,z0,x1,z1,h} }, plates = { ... } }
--
-- Pure data (the content sandbox loads it); everything here only edits the loaded room records.

local M = {}
M.INDEX = "dress/index.lua"
M.stats = { files = 0, rooms = 0, props = 0, errors = 0 }
M.last = {}   -- [room] = { log lines } (the furnishing's dropped pieces, for the tests / the editor)
M.HALL_PERIM = 3

local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end

-- validate one dress record -> list of messages
function M.validate(d, file)
  local errs = {}
  local function err(s) errs[#errs + 1] = ("%s: %s"):format(file or "?", s) end
  if type(d) ~= "table" then return { (file or "?") .. ": not a table" } end
  if d.kind ~= "dress" then err("kind must be \"dress\"") end
  if type(d.room) ~= "string" or d.room:sub(1, 5) ~= "plus:" then err("room must be \"plus:<id>\" (disc rooms take overlays)") end
  if d.size ~= nil and (type(d.size) ~= "table" or type(d.size.w) ~= "number" or type(d.size.d) ~= "number" or d.size.w < 40 or d.size.d < 40) then err("size = { w >= 40, d >= 40, wallH? }") end
  if d.furnish ~= nil then
    local fu = d.furnish
    local Fn = require("src.colosseum.plus.assets.Furnish")
    local name = type(fu) == "string" and fu or (type(fu) == "table" and (fu.style or Fn.styleFor(fu.look, fu.kind)))
    if not (name and Fn.STYLES[name]) then err("furnish: unknown style " .. tostring(name)) end
  end
  if d.surface ~= nil and type(d.surface) ~= "table" then
    local Fn = require("src.colosseum.plus.assets.Furnish")
    local okB, B = pcall(require, "src.colosseum.plus.assets.Buildings")
    if not (Fn.SURFACES[d.surface] or (okB and B.DRESS[d.surface])) then err("surface: unknown preset " .. tostring(d.surface)) end
  end
  for _, l in ipairs({ "props", "npcs", "obstacles", "remove", "walls", "plates" }) do
    if d[l] ~= nil and type(d[l]) ~= "table" then err(l .. " must be a list") end
  end
  for i, p in ipairs(type(d.props) == "table" and d.props or {}) do
    if type(p) ~= "table" or type(p.id) ~= "string" or type(p.x) ~= "number" or type(p.z) ~= "number" then err(("props[%d]: { id, piece | model, x, z }"):format(i)) end
  end
  if d.move ~= nil and type(d.move) ~= "table" then err("move = { [npc id] = { x, z, f } }") end
  return errs
end

local function surfaceOf(name)
  if type(name) == "table" then return copy(name) end
  local Fn = require("src.colosseum.plus.assets.Furnish")
  if Fn.SURFACES[name] then return copy(Fn.SURFACES[name]) end
  local okB, B = pcall(require, "src.colosseum.plus.assets.Buildings")
  return okB and copy(B.DRESS[name]) or nil
end

-- resize a hall interior (a generated one: entry 1 by the doorway, the exit on the porch)
function M.resize(rec, size)
  local g = rec.ground
  if not (type(g) == "table" and g.kind == "hall") then return false end
  local w, d = size.w, size.d
  g.x0, g.z0, g.x1, g.z1 = -w / 2, -d / 2, w / 2, d / 2
  if size.wallH then g.wallH = size.wallH end
  local porch = (type(g.south) == "table" and g.south.porch) or 28
  rec.entries = rec.entries or {}
  rec.entries[1] = { 0, 0, d / 2 - 8, 180 }
  for _, dr in ipairs(rec.doors or {}) do
    if dr.id == "exit" then dr.x, dr.z = 0, d / 2 + porch - 6 end
  end
  return true
end

-- one dress record onto its room
function M.applyOne(c, d, file)
  local rec = c.rooms[d.room]
  if not rec then return { ("%s: room %s is not loaded"):format(file, tostring(d.room)) } end
  local errs = {}
  local g = rec.ground
  local Fn = require("src.colosseum.plus.assets.Furnish")
  local fu0 = type(d.furnish) == "table" and d.furnish or (d.furnish and { style = d.furnish }) or nil
  local st0 = fu0 and Fn.STYLES[fu0.style or Fn.styleFor(fu0.look, fu0.kind) or ""] or nil
  local size = d.size or (st0 and st0.size)
  if size then M.resize(rec, size) end
  if type(g) == "table" then
    local surf = d.surface or (st0 and st0.surface)
    if surf then g.dress = surfaceOf(surf) or g.dress end
    if g.kind == "hall" then g.perim = d.perim or g.perim or M.HALL_PERIM end
    for _, w in ipairs(d.walls or {}) do g.walls = g.walls or {}; g.walls[#g.walls + 1] = copy(w) end
    for _, p in ipairs(d.plates or {}) do g.plates = g.plates or {}; g.plates[#g.plates + 1] = copy(p) end
  end
  -- removals
  local gone = {}
  for _, id in ipairs(d.remove or {}) do gone[id] = true end
  if d.furnish and not d.keepProps then for _, p in ipairs(rec.props or {}) do if not tostring(p.id):match("^bld_") then gone[p.id] = true end end end
  for _, l in ipairs({ "props", "npcs", "obstacles" }) do
    if type(rec[l]) == "table" then
      local keep = {}
      for _, e in ipairs(rec[l]) do if not gone[e.id] then keep[#keep + 1] = e end end
      rec[l] = keep
    end
  end
  -- NPCs stay inside a resized hall
  if type(g) == "table" and g.kind == "hall" then
    for _, n in ipairs(rec.npcs or {}) do
      n.x = math.max(g.x0 + 7, math.min(g.x1 - 7, n.x or 0))
      n.z = math.max(g.z0 + 7, math.min(g.z1 - 12, n.z or 0))
    end
  end
  -- CAMERA RULE turns: { [prop / npc id] = f } (a doorless building's shell is the prop "bld_<id>")
  for id, f in pairs(type(d.turn) == "table" and d.turn or {}) do
    for _, l in ipairs({ "props", "npcs", "obstacles" }) do
      for _, e in ipairs(rec[l] or {}) do if e.id == id then e.f = f end end
    end
  end
  for id, m in pairs(d.move or {}) do
    for _, n in ipairs(rec.npcs or {}) do if n.id == id then n.x, n.z = m.x or m[1] or n.x, m.z or m[2] or n.z; n.f = m.f or m[3] or n.f end end
  end
  -- furnishing
  if d.furnish and type(g) == "table" and g.x0 then
    local Fn = require("src.colosseum.plus.assets.Furnish")
    local fu = type(d.furnish) == "table" and d.furnish or { style = d.furnish }
    local name = fu.style or Fn.styleFor(fu.look, fu.kind)
    local st = Fn.STYLES[name]
    local host = fu.host
    if st and st.host and not host then
      for _, n in ipairs(rec.npcs or {}) do host = host or n.id end
    end
    -- residents standing against the north wall (where the furniture goes) step out onto the open floor,
    -- beside the walk, facing the camera (the disc's people stand in the room, not in its furniture)
    local side = 1
    for _, n in ipairs(rec.npcs or {}) do
      if n.id ~= host and not (d.move and d.move[n.id]) and n.z < g.z0 + 34 then
        n.x, n.z, n.f = side * 20, g.z0 + (g.z1 - g.z0) * 0.84, 0
        side = -side
      end
    end
    local npcs = {}
    for _, n in ipairs(rec.npcs or {}) do npcs[#npcs + 1] = { x = n.x, z = n.z, id = n.id } end
    local keepZones = copy(fu.keep) or {}
    for _, p in ipairs(d.props or {}) do
      local w, dd = Fn.dims(p.piece or "")
      if w and (p.y or 0) < 6 then keepZones[#keepZones + 1] = { p.x - w / 2, p.z - dd / 2, p.x + w / 2, p.z + dd / 2 } end
    end
    local props, moves, log, blocks = Fn.layout({ x0 = g.x0, z0 = g.z0, x1 = g.x1, z1 = g.z1, npcs = npcs, keep = keepZones }, name,
      { host = host, prefix = "fn_" })
    M.last[d.room] = log
    rec.props = rec.props or {}
    for _, p in ipairs(props) do rec.props[#rec.props + 1] = p end
    for id, m in pairs(moves) do
      for _, n in ipairs(rec.npcs or {}) do
        if n.id == id and not (d.move and d.move[id]) then n.x, n.z, n.f = m.x, m.z, m.f end
        if n.id == id and m.across then n.across = m.across end -- interiors1c: talk across the counter (assets/Counter)
      end
    end
    -- interiors1c: the counters' solid bands, collision only (hm/HmGround `blocks`)
    for _, b in ipairs(blocks or {}) do g.blocks = g.blocks or {}; g.blocks[#g.blocks + 1] = b end
    M.stats.props = M.stats.props + #props
  end
  -- explicit additions
  for _, l in ipairs({ "props", "npcs", "obstacles" }) do
    for _, e in ipairs(d[l] or {}) do rec[l] = rec[l] or {}; rec[l][#rec[l] + 1] = copy(e) end
  end
  M.stats.props = M.stats.props + #(d.props or {})
  rec._dressed = (rec._dressed or 0) + 1
  return errs
end

-- PlusContent.load (one "-- interiors1" line before its cross-check): read the index, apply every dress file
function M.apply(c, fs, base, PC)
  M.stats = { files = 0, rooms = 0, props = 0, errors = 0 }
  M.last = {}
  local function addErr(e) c.errors[#c.errors + 1] = e; M.stats.errors = M.stats.errors + 1 end
  local src = fs.read(base .. M.INDEX)
  if not src then return end
  local fn, lerr = load(src, "=" .. M.INDEX, "t", {})
  local ok, idx = false, lerr
  if fn then ok, idx = pcall(fn) end
  if not ok or type(idx) ~= "table" or type(idx.files) ~= "table" then addErr(M.INDEX .. ": " .. tostring(idx)); return end
  for _, rel in ipairs(idx.files) do
    local path = base .. rel
    local s = fs.read(path)
    if c.mtimes then c.mtimes[path] = fs.mtime and fs.mtime(path) or nil end
    if not s then addErr(rel .. ": listed in " .. M.INDEX .. " but missing") else
      local f2, e2 = load(s, "=" .. rel, "t", {})
      local ok2, d = false, e2
      if f2 then ok2, d = pcall(f2) end
      if not ok2 then addErr(rel .. ": " .. tostring(d)) else
        local list = (type(d) == "table" and d.kind == "dress_list") and d.list or { d }
        for _, one in ipairs(list) do
          local errs = M.validate(one, rel)
          if #errs > 0 then for _, e in ipairs(errs) do addErr(e) end else
            for _, e in ipairs(M.applyOne(c, one, rel)) do addErr(e) end
            M.stats.rooms = M.stats.rooms + 1
            -- the dressed room is validated again as a whole (ids, entities, pieces)
            if PC and PC.validate and c.rooms[one.room] then
              local v = PC.validate(c.rooms[one.room], rel .. " -> " .. one.room)
              for _, e in ipairs(v.errors or {}) do addErr(e) end
            end
          end
        end
        M.stats.files = M.stats.files + 1
      end
    end
  end
end

return M
