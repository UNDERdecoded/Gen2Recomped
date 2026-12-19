-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- DOORS AS THE GAME RUNS THEM (round 23).
-- From start.dol (FORMATS.md "Doors"; the table: Door23Import):
--   * NATIVE 96 (room, door, state), 0x80116958, one row of the global door
--     table: state 0 = open (animated; returns 0 at once when the door's open
--     flag is already set, returns 1 and stays shut when the row's needed flag
--     is not set), 1 = open at once, 2 = close (animated; nothing when the
--     open flag is clear), 3 = close at once. Opening SETS the open flag and
--     HIDES the row's collision object (the same call as native 118: 0x8010C844),
--     closing clears the flag and shows it again. The animated states wait
--     for the door's clip before the script goes on.
--   * THE FLOOR LOAD (0x80113B84) puts every door of the room in its place:
--     kinds 1 / 3 open at once when their open flag is set, else closed at
--     once; kind 2 always closed.
--   * A door row of the interaction table (method 2, "come near") calls the
--     common script's function 5 = native 96 (room, door, 0) when the player
--     touches its plane. Nothing in start.dol closes a door by itself: an
--     opened door stays open (its flag is kept in the save).
--     -- models r15: WRONG - the open flags live in the flag table's temporary areas 1 / 2, cleared by the floor
--     start (0x801129CC); models/DoorArea15 clears the door flags at each room load.
-- Round 8's doors (FieldProps) opened within 30 units and closed past 40 and
-- never touched the collision: a door with a collision object (the Pyrite
-- police's inner doors) stayed a wall. Round 8 also read state 1 as "locked".
-- RECONSTRUCTED: "touches the plane" = the player's trigger contacts (Field's
-- touching list); the wait for an animated state = the matched prop's clip
-- length (none when no prop matched).

local M = {}
M.N = { DOOR = 96 }
M.stats = { opened = 0, closed = 0, refused = 0, restored = 0, touched = 0, waits = 0 }

local function num(v) return type(v) == "number" and v or 0 end

function M.table(f)
  if not (f and f.cache) then return nil end
  if f.door23 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Door23Import").PATH)
    f.door23 = ok and type(v) == "table" and v.doors or false
  end
  return f.door23 or nil
end

local function flags(f) return f.scripts and f.scripts.flags or f.flags end

local function setObj(f, row, on)
  if row.obj and row.obj >= 0 then
    local F21 = require("src.colosseum.field.Field21")
    local sc = f.scripts
    if sc and sc.objects21 then sc.objects21[row.obj] = on end
    pcall(F21.setObject, f, row.obj, on)
  end
end

-- the matched prop of a door (FieldProps), kept away from round 8's distance rule
local function prop(f, id)
  local d = f.props and f.props.doors and f.props.doors[id]
  local a = d and d.a
  if a then a.held = true end
  return a
end

-- the game's native 96; returns the native's result and the frames to wait (animated states)
function M.set(f, id, state)
  local doors = M.table(f)
  local row = doors and doors[id]
  if not row then return -1, 0 end
  local fl = flags(f)
  local isOpen = fl and row.flag and row.flag > 0 and fl:test(row.flag)
  local a = prop(f, id)
  local P = f.props
  if state == 0 or state == 1 then
    if state == 0 then
      if isOpen then return 0, 0 end
      if row.req and row.req > 0 and fl and not fl:test(row.req) then M.stats.refused = M.stats.refused + 1; return 1, 0 end
    end
    if fl and row.flag and row.flag > 0 then fl:set(row.flag, 1) end
    setObj(f, row, false)
    M.stats.opened = M.stats.opened + 1
    if a and P then
      if state == 1 then a.state, a.clip, a.frame = "open", false, 0
        local Actor = require("src.colosseum.field.FieldActor")
        local c = Actor.clip(a.m, P.OPEN_CLIP)
        if c then a.clip, a.clipIx, a.frame, a.after = c, P.OPEN_CLIP, math.max(0, c.frames - 1), "open" end
      else
        P:open(a)
        local c = a.clip
        if c then return 0, math.floor(c.frames + 0.5) end
      end
    end
    return 0, 0
  elseif state == 2 or state == 3 then
    if state == 2 and not isOpen then return 0, 0 end
    if fl and row.flag and row.flag > 0 then fl:clear(row.flag) end
    setObj(f, row, true)
    M.stats.closed = M.stats.closed + 1
    if a and P then
      if state == 3 then a.state, a.clip, a.frame = "closed", false, 0
      else
        P:close(a)
        local c = a.clip
        if c then return 0, math.floor(c.frames + 0.5) end
      end
    end
    return 0, 0
  end
  return 0, 0
end

-- the floor load: every door of this room in its saved place
function M.restore(f)
  local doors = M.table(f)
  local rid = f.rec and f.rec.field and f.rec.field.rid
  if not (doors and rid) then return 0 end
  local fl = flags(f)
  local n = 0
  for id, row in pairs(doors) do
    if row.room == rid and row.kind and row.kind >= 1 and row.kind <= 3 then
      local open = row.kind ~= 2 and fl and row.flag and row.flag > 0 and fl:test(row.flag)
      M.set(f, id, open and 1 or 3)
      n = n + 1
    end
  end
  M.stats.restored = M.stats.restored + n
  return n
end

-- the room's "come near" door rows: touching the plane opens the door (common function 5)
function M.touch(f)
  do local DH = package.loaded["src.colosseum.field.DoorHold66"]; if DH and DH.ON then return end end -- story66: come-near rows run in the plane pass (FieldEvents -> DoorHold66)
  local touching = f.touching
  if not (touching and #touching > 0 and f.rec and f.rec.field) then return end
  local ev = f.events
  if ev and ev.phase then return end
  for _, t in ipairs(touching) do
    for _, k in ipairs(f.rec.field.links or {}) do
      if k.k == "door" and k.m == 2 and k.t == t.id and k.door then
        local doors = M.table(f)
        local row = doors and doors[k.door]
        local fl = flags(f)
        if row and not (fl and row.flag and row.flag > 0 and fl:test(row.flag)) then
          M.stats.touched = M.stats.touched + 1
          M.set(f, k.door, 0)
        end
      end
    end
  end
end

function M.install(scripts, t)
  local f = scripts and scripts.f
  if not f or not M.table(f) then return end
  local H = require("src.colosseum.ScriptNatives").HANDLED
  t[M.N.DOOR] = function(_, th, a)
    local r, wait = M.set(f, num(a[3]), num(a[4]))
    if wait and wait > 0 and th then th.wait, th.state = wait, "wait"; M.stats.waits = M.stats.waits + 1 end
    return r
  end
  H[M.N.DOOR] = true
  pcall(function() require("src.colosseum.field.DoorWalk64").install(scripts, t) end) -- story64: no walls / characters for Wes + Rui while a door moves (0x8012BCA4)
  pcall(function() require("src.colosseum.field.Link23").install() end) -- items used on a spot (method 4)
  pcall(function() require("src.colosseum.field.Talk23").install() end) -- one message window, one talk at a time
  -- the floor load (natives are made before the room's setup functions run)
  pcall(M.restore, f)
  if not f._door23 then
    f._door23 = true
    local F = getmetatable(f) and getmetatable(f).__index or {}
    local orig = f.update or F.update
    f.update = function(self, dt, ...)
      local r = orig(self, dt, ...)
      if not self.battle then pcall(M.touch, self) end
      return r
    end
  end
end

function M.hudLine()
  local s = M.stats
  return ("doors23 opened %d closed %d refused %d restored %d touched %d"):format(s.opened, s.closed, s.refused, s.restored, s.touched)
end

return M
