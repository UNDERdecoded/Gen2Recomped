-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CONTINUE IN A + ROOM (LEGENDS round 2, shared + core).
--
-- THE BUG (players' saves): CONTINUE after saving inside a + room put Wes in
-- that room's BASE disc room (M1_houseA_1F, a Phenac house). Two causes:
--   1. the port's "continue where saved" record (field/Field22, the file
--      colosseum_field22.lua beside the save) keeps the room's ARCHIVE - for a
--      + room that is its base disc room - so the vanilla field restore opens the
--      base room and puts Wes at the + room's coordinates inside it;
--   2. PlusField's own restore went by the + state's `room`, which is written on
--      a different beat (PlusSaveRules: at rest) than the disc save: a save made
--      in a + room could sit beside a + state that still named the previous
--      room (a whiteout's diner) - no + room was restored. The reverse also
--      happened: a disc-room save beside a stale "+ room" sent Wes back into it.
--
-- THE FIX: every time the port's save writes its continue record (Field22 sets
-- scripts.at22, a new table, after each real save), the + state gets a twin
-- record `cont` = { room (the field's room NAME, "plus:..." for a + room), base
-- (the archive Field22 wrote), entry, x, y, z, f } and is written AT ONCE. On
-- CONTINUE the two are compared: when they describe the same save (same base
-- room, same spot) the + room is the truth -> load it and put Wes on the saved
-- spot; when they differ, the disc save is the newer one -> stay where the
-- vanilla restore put him - except when the disc record sits in the + room's own
-- base room (the base room's spawn autosave, made while CONTINUE opened it before
-- the + room was restored): the twin wins. Saves recorded in the first seconds
-- after a restore (QUIET_S) are not taken as the + room's. Old saves without
-- `cont`: a disc record in a + base room with the + state elsewhere (round 1's
-- report) goes to the + state's room ("stale"); with the + state naming that + room,
-- to the + room ("legacy"). A + room that no longer exists sends Wes to the port's
-- restart place (Field22's floor/entry) instead of a stranger's house. Road rooms
-- keep their own bike-spot restore (road/RoadPatch): only the room is restored
-- here, not the spot.

local M = {}
M.SAVE = "colosseum_field22.lua" -- field/Field22.SAVE (read through PlusSave's slot map)
M.EPS = 0.05
M.QUIET_S = 4 -- s after a restore in which a disc save is not recorded as the + room's
M.stats = { recorded = 0, restored = 0, legacy = 0, stale = 0, base = 0, record = 0, disc = 0, fallback = 0, placed = 0 }

local function num(v) return type(v) == "number" and v or nil end

-- the disc continue record (Field22's file in the slot); nil when there is none
function M.readAt(read)
  read = read or (love and love.filesystem and love.filesystem.read)
  if not read then return nil end
  local ok, src = pcall(read, M.SAVE)
  local chunk = ok and type(src) == "string" and loadstring(src)
  if not chunk then return nil end
  setfenv(chunk, {})
  local ok2, doc = pcall(chunk)
  if not (ok2 and type(doc) == "table") then return nil end
  local at = doc.at
  if type(at) ~= "table" or type(at.room) ~= "string" then return nil, doc end
  -- the + room written into the SAME record by the same save (M.installWrite): the strongest witness
  local pr = doc.plus
  if type(pr) == "table" and type(pr.room) == "string" and pr.room:match("^plus:[%w_]+$") then
    at.plusRoom, at.plusEntry = pr.room, tonumber(pr.entry) or 1
  end
  return at, doc
end

-- the + room goes INTO the port's continue record (field/Field22's file), written by the same save in one write - the
-- + state's own twin can lose a write the disc record did not (played 2026-12-16: a rename of plus_state's .tmp55
-- failed and the old twin stayed). Only while a + run maps the slot (PlusSave.activeDir): vanilla files never change.
function M.installWrite()
  local okF, F22 = pcall(require, "src.colosseum.field.Field22")
  if not okF or F22._plusCont then return end
  F22._plusCont = true
  local orig = F22.writeFile
  F22.writeFile = function(scripts, ...)
    local PS = package.loaded["src.colosseum.plus.PlusSave"]
    local f = scripts and scripts.f
    local at = scripts and scripts.at22
    local name = f and f.rec and f.rec.name
    if not (PS and PS.activeDir and PS.activeDir() and at and type(name) == "string" and name:sub(1, 5) == "plus:" and f.rec.archive == at.room
      and love and love.filesystem) then
      return orig(scripts, ...)
    end
    -- the ROOM-ENTRY autosave runs inside the field's loadRoom, before hm/HmGround has built the + room and spawned Wes
    -- on it: his spot is still the BASE room's entry (played 2026-12-16: (-19, -0.04) of M1_houseA_1F written for
    -- Frostvein Hollow) - the + room's own entry is written instead
    local G = package.loaded["src.colosseum.plus.hm.HmGround"]
    local built = G and G.state and G.state.f == f and G.state.rec == f.rec
    local e = f.rec.plusRoom and f.rec.plusRoom.entries and f.rec.plusRoom.entries[tonumber(f.entryIx) or 1]
    if not built and type(e) == "table" and type(e[1]) == "number" then
      at = { room = at.room, x = e[1], y = e[2] or 0, z = e[3] or 0, f = e[4] or 0 }
      M.stats.entrySpot = (M.stats.entrySpot or 0) + 1
    end
    -- the same text as Field22.writeFile, plus the + room (Field22.continueAt reads only `at`)
    local r = scripts.restart22 or {}
    local s = ("return { floor = %s, from = %s, entry = %s"):format(tostring(r.floor), tostring(r.from), tostring(r.entry))
    s = s .. (", at = { room = %q, x = %.3f, y = %.3f, z = %.3f, f = %.1f }"):format(at.room, at.x, at.y, at.z, at.f)
    s = s .. (", plus = { room = %q, entry = %d }"):format(name, tonumber(f.entryIx) or 1)
    pcall(love.filesystem.write, F22.SAVE, s .. " }\n")
    M.stats.inRecord = (M.stats.inRecord or 0) + 1
  end
end

-- the + state's `cont` record, cleaned (PlusSave.open keeps only this shape)
function M.clean(c)
  if type(c) ~= "table" then return nil end
  local function name(v) return type(v) == "string" and #v <= 64 and v:match("^[%w_:]+$") ~= nil end
  if not (name(c.room) and name(c.base)) then return nil end
  local x, y, z = num(c.x), num(c.y), num(c.z)
  if not (x and y and z) then return nil end
  return { room = c.room, base = c.base, entry = num(c.entry) or 1, x = x, y = y, z = z, f = num(c.f) or 0 }
end

-- do the + record and the disc record describe the same save?
function M.same(cont, at)
  if not (cont and at) then return false end
  if cont.base ~= at.room then return false end
  local function near(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= M.EPS end
  return near(cont.x, at.x) and near(cont.y, at.y) and near(cont.z, at.z)
end

-- what to do on CONTINUE: { room = "plus:..", entry, place = cont|nil, why } or nil (keep the vanilla restore)
--   cont   = the + state's `cont` (may be nil: an old save)
--   room   = the + state's `room` ({ id, entry } as PlusField writes it)
--   at     = the disc record (Field22's `at`, may be nil: no save yet)
--   baseOf = fn(plusId) -> its base disc room (nil when the + room is unknown)
--   isBase = fn(discRoom) -> true when some + room is built on that disc room (M1_houseA_1F, S1_out ...)
function M.decide(cont, room, at, baseOf, isBase)
  if at and at.plusRoom then
    -- the room from the record; the spot from the twin when it names the same room (played 2026-12-16: the port's queued
    -- writes landed out of order - the room-entry save's spot over a later SAVE's - while the twin held the later one)
    local place = (cont and cont.room == at.plusRoom) and cont or { x = at.x, y = at.y, z = at.z, f = at.f }
    return { room = at.plusRoom, entry = at.plusEntry or 1, place = place, why = "record" }
  end
  if at and cont and M.same(cont, at) then
    if cont.room:sub(1, 5) == "plus:" then return { room = cont.room, entry = cont.entry, place = cont, why = "match" } end
    return nil -- a disc-room save: the vanilla restore is right
  end
  -- the disc record sits in the + room's base room but elsewhere: the base room's own spawn autosave (made while a
  -- CONTINUE opened the base room, before the + room was restored - played 2026-12-16) - the twin is the real save
  if at and cont and cont.base == at.room and cont.room:sub(1, 5) == "plus:" then
    return { room = cont.room, entry = cont.entry, place = cont, why = "base" }
  end
  local rid = type(room) == "table" and type(room.id) == "string" and room.id or nil
  -- an OLD save (no twin) whose disc record sits in a + room's base room while the + state names another room: the
  -- save was made inside a + room the + state never heard of (round 1's report) - the + state's room is the sane place
  if rid and at and not cont and rid ~= at.room and rid:sub(1, 5) ~= "plus:" and isBase and isBase(at.room) then
    return { room = rid, entry = room.entry or 1, why = "stale" }
  end
  if not (rid and rid:sub(1, 5) == "plus:") then return nil end
  if not at then return { room = rid, entry = room.entry or 1, why = "nosave" } end
  -- an old save (no twin record) or a + state behind the disc save: only the + room's own base room says "in here"
  local base = baseOf and baseOf(rid)
  if base and at.room == base and not cont then return { room = rid, entry = room.entry or 1, why = "legacy" } end
  if base == nil and at.room == "M1_houseA_1F" then return { room = rid, entry = room.entry or 1, why = "gone" } end
  return nil
end

-- the room a save was made in, taken AT the save (the outermost wrapper of the field's shop.save): a + room and the disc
-- room it is built on share an archive, and a warp can follow the save in the same frame (played 2026-12-16: a save
-- made in one + room was recorded as the next + room's)
function M.attach(pf, f)
  local sc = f and f.scripts
  local shop = sc and sc.shop
  if not shop or rawget(shop, "_l2cont") then return end
  rawset(shop, "_l2cont", true)
  local orig = shop.save
  shop.save = function(sh, ...)
    local name, entry, before = f.rec and f.rec.name, f.entryIx, sc.at22
    local G = package.loaded["src.colosseum.plus.hm.HmGround"]
    local built = G and G.state and G.state.f == f and G.state.rec == f.rec
    local e = not built and f.rec and f.rec.plusRoom and f.rec.plusRoom.entries and f.rec.plusRoom.entries[tonumber(entry) or 1]
    local r = { orig(sh, ...) }
    if sc.at22 ~= before and sc.at22 then pf.contPending = { at = sc.at22, room = name, entry = entry, spot = type(e) == "table" and e or nil } end
    return unpack(r)
  end
end

-- PlusField:update, every frame: record the twin of a fresh disc continue record
function M.watch(pf, f)
  pcall(M.installWrite)
  pcall(M.attach, pf, f)
  local sc = f and f.scripts
  local at = sc and sc.at22
  if not at or at == pf.contSeen then return end
  pf.contSeen = at
  -- the first seconds after a + room was restored: the base room's leftover setup (its script places Wes, the port
  -- autosaves) is not a save of the + room (played 2026-12-16: a CONTINUE recorded the base house's spot)
  local now = love and love.timer and love.timer.getTime and love.timer.getTime() or 0
  if pf.contQuiet and now < pf.contQuiet then M.stats.quiet = (M.stats.quiet or 0) + 1; return end
  local store = pf.s and pf.s.store
  if not (store and store.doc and f.rec) then return end
  local room, entry
  local pend = pf.contPending
  if pend and pend.at == at and pend.room then
    room, entry = pend.room, pend.entry
  else
    -- a save that went round the wrapper (a held save replayed): only when Wes still stands on its spot in this room
    local p = f.player
    if not (p and f.rec.archive == at.room and math.abs((p.x or 0) - (at.x or 0)) < 1 and math.abs((p.z or 0) - (at.z or 0)) < 1) then
      M.stats.unsure = (M.stats.unsure or 0) + 1
      return
    end
    room, entry = f.rec.name, f.entryIx
  end
  local sp = pend and pend.at == at and pend.spot -- (a room-entry save made before the + room was built: its entry)
  pf.contPending = nil
  if sp and type(sp[1]) == "number" then
    store.doc.cont = { room = room, base = at.room, entry = entry or 1, x = sp[1], y = sp[2] or 0, z = sp[3] or 0, f = sp[4] or 0, entrySpot = true }
  else
    store.doc.cont = { room = room, base = at.room, entry = entry or 1, x = at.x, y = at.y, z = at.z, f = at.f or 0 }
  end
  store.dirty = true
  pcall(function() store:save() end)
  M.stats.recorded = M.stats.recorded + 1
end

local function restartIx(f)
  local okF, F22 = pcall(require, "src.colosseum.field.Field22")
  local r = okF and f.scripts and F22.restart(f.scripts)
  if not (r and type(r.floor) == "number") then return nil end
  for i, rec in ipairs(f.rooms or {}) do
    if rec.field and rec.field.rid == r.floor and rec.name == rec.archive then return i, (r.entry or 0) + 1 end
  end
  return nil
end

-- PlusField:update, once per continued run (replaces round 1's doc.room-only restore)
function M.restore(pf, f)
  local store = pf.s.store
  local doc = store.doc
  local at = M.readAt()
  local content = pf:content()
  local function baseOf(id) local d = content.rooms and content.rooms[id]; return d and (d.base or "?") or nil end
  local function isBase(name)
    for id, r in pairs(content.rooms or {}) do if r.base == name and type(id) == "string" and id:sub(1, 5) == "plus:" then return true end end
    return false
  end
  local d = M.decide(doc.cont, doc.room, at, baseOf, isBase)
  pf.contWhy = d and d.why or "disc"
  if not d then M.stats.disc = M.stats.disc + 1; return false end
  local known = d.room:sub(1, 5) ~= "plus:" or baseOf(d.room) ~= nil
  local ix = known and pf:roomIndex(f, d.room)
  if not ix then
    -- the + room is gone (a removed area): the port's restart place, not the base room's house
    local rix, rentry = restartIx(f)
    M.stats.fallback = M.stats.fallback + 1
    pf.contWhy = "fallback"
    if rix then f:loadRoom(rix, rentry) end
    return rix ~= nil
  end
  pf.lastWarp = { room = d.room, entry = d.entry or 1 }
  pf.contSeen = f.scripts and f.scripts.at22 -- a save the base room made before this restore is not the + room's
  pf.contQuiet = (love and love.timer and love.timer.getTime and love.timer.getTime() or 0) + M.QUIET_S
  f:loadRoom(ix, d.entry or 1)
  if d.why == "legacy" or d.why == "stale" or d.why == "base" or d.why == "record" then M.stats[d.why] = M.stats[d.why] + 1 end
  M.stats.restored = M.stats.restored + 1
  -- the saved spot (not on a road: road/RoadPatch restores the bike's spot itself)
  local road = doc.road and doc.road.spot
  if d.place and not (type(road) == "table" and road.room == d.room) then
    pf.contPlace = { room = d.room, x = d.place.x, y = d.place.y, z = d.place.z, f = d.place.f, n = 3 }
    M.place(pf, f)
  end
  return true
end

-- put Wes on the saved spot (a few frames: an original-geometry room spawns him again once it is built)
function M.place(pf, f)
  local c = pf.contPlace
  if not c then return end
  if not (f and f.rec and f.rec.name == c.room and f.player) then pf.contPlace = nil; return end
  local p = f.player
  -- an assembled + room (hm/HmGround) swaps in its own collision only once it is built: wait for it (a few frames)
  if f.rec.plusRoom and f.rec.plusRoom.ground then
    local G = package.loaded["src.colosseum.plus.hm.HmGround"]
    if not (G and G.state and G.state.f == f and G.state.rec == f.rec) then
      c.wait = (c.wait or 0) + 1
      if c.wait > 600 then pf.contPlace = nil end
      return
    end
  end
  local y = f.coll and f.coll.floorAt and f.coll:floorAt(c.x, c.z, c.y + 20, 60)
  if f.coll and f.coll.floorAt and not y then pf.contPlace = nil; M.stats.noFloor = (M.stats.noFloor or 0) + 1; return end -- no floor there: the entry stays
  p.x, p.y, p.z, p.facing = c.x, y or c.y, c.z, c.f
  f.camTarget = { p.x, p.y + 9, p.z }
  if f.partner then f.partner.x, f.partner.y, f.partner.z = p.x, p.y, p.z + 8 end
  c.n = c.n - 1
  if c.n <= 0 then pf.contPlace = nil end
  M.stats.placed = M.stats.placed + 1
end

return M
