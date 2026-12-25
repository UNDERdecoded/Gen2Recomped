-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE DOOR TABLE IN THE FIELD (round 3). No love.* here.
--
-- common_rel's door table (XdFloors.findDoors; docs/xd/FORMATS.md "Door
-- table"): 0x18-byte rows { u32 0xFFFFFF01, u32 the door's index in its room
-- (0xFFFF none), u16 the room id, u16 its flag, u32 0, u16 the room
-- archive's id, u16 0x1000 + k, u16 1, u16 0xFFFF }. The 0x1000 + k part
-- names the room model's prop SET k + 1 (the import's rec.props: the sets
-- are the room model's animated parts; checked on the rooms with two
-- identical door models, which are the two sets the rows name). The import
-- keeps a room's rows as rec.field.doors = { { index, flag, set } }.
--
-- In the field (FieldProps: a door prop opens with clip 1 as the player
-- comes near, closes with clip 2): the rows' sets ARE the room's doors - a
-- door link (the interaction table's come-near door) pairs with the nearest
-- of them, not with any prop; a row's flag keeps its door shut until the
-- flag is set (RECONSTRUCTED: the flags are sequential ids the scripts set
-- as the story opens those rooms).

local St = require("src.xd.XdState")

local D = {}

local function dist2(a, x, y, z)
  local c = a.prop and (a.prop.center or a.prop.c)
  if not c then
    local mn, mx = a.prop and a.prop.bmin, a.prop and a.prop.bmax
    if mn and mx then c = { (mn[1] + mx[1]) / 2, (mn[2] + mx[2]) / 2, (mn[3] + mx[3]) / 2 } end
  end
  if not c then return math.huge end
  local dx, dy, dz = c[1] - x, c[2] - y, c[3] - z
  return dx * dx + dy * dy + dz * dz
end

-- after the room's props load: mark the table's doors, pair the door links with them,
-- lock the ones whose flag is clear. Returns the count of table doors found.
function D.apply(props, st, rows)
  for _, d in pairs(D.HOLD8 ~= false and props and props.doors or {}) do local a = d.a; if a and (a.loop or a.state == "loop") then a.loop, a.clip, a.clipIx, a.frame, a.state = nil, false, nil, 0, "closed" end end -- xd8: a come-near door is not looped either
  if not (props and rows) then return 0 end
  local doors = {}
  for _, r in ipairs(rows) do
    if r.set then
      for _, a in ipairs(props.list or {}) do
        if a.prop and a.prop.set == r.set then a.xdDoor = r; doors[#doors + 1] = a end
      end
    end
  end
  if #doors == 0 then return 0 end
  for _, a in ipairs(D.HOLD8 ~= false and doors or {}) do if a.loop or a.state == "loop" then a.loop, a.clip, a.clipIx, a.frame, a.state = nil, false, nil, 0, "closed" end end -- xd8: PropAnim loops every set Colosseum's door table does not name; an XD table door is held shut until opened (it cycled open / shut)
  for _, d in pairs(props.doors or {}) do
    if not (d.a and d.a.xdDoor) then
      local best, bd
      for _, a in ipairs(doors) do
        local v = dist2(a, d.x, d.y, d.z)
        if not bd or v < bd then best, bd = a, v end
      end
      if best then best.door = d.a and d.a.door; d.a = best end
    end
  end
  D.refresh(doors, st)
  props.xdDoors = doors
  return #doors
end

-- a door whose flag is clear stays shut (closed if it was open)
function D.refresh(doors, st)
  for _, a in ipairs(doors or {}) do
    local r = a.xdDoor
    local lock = r and r.flag and r.flag > 0 and St.flag(st, r.flag) == 0 or false
    if lock ~= (a.locked == true) then a.locked = lock or nil end
  end
end

-- xd39s: A DOOR'S COLLISION OBJECT FOLLOWS ITS OPEN FLAG. XD's door rows keep Colosseum's layout (field/Door23:
-- +0x0A s16 = the collision object the door hides when it opens, native 96 / 0x8010C844; XD's row +0x08 u32 reads
-- 0x0000000k for a room's doors, 0x0100FFFF for "none"): an opened door's object leaves the collision, a shut one's
-- comes back (field/Field21.setObject, the same call as Colosseum's native 118). The port never touched it: a door
-- with no warp behind it (HQ Lab 2F's sim-room door, a come-near door: Xd13Door) opened and still stood as an
-- invisible wall (user report 2026-12-23); the warp doors only got through because Xd13Door's walk-on skips walls.
-- Driven by the flag (set by Xd13Door.begin / 38.24 / the save, cleared by Xd13Door.leave), checked every update.
D.COLL39 = true
function D.collObject(row)
  local ix = row and row.index
  if type(ix) ~= "number" or ix < 0 then return nil end
  local k = ix % 65536
  if k == 0xFFFF then return nil end
  return k
end

-- (rows: the room's door rows { index, open }; flag(id) -> bool) -> { [object] = hidden } for the rows that have one
function D.wanted(rows, flag)
  local out = {}
  for _, r in pairs(rows or {}) do
    local k = D.collObject(r)
    if k and r.open and r.open > 0 then out[k] = (out[k] or false) or flag(r.open) == true end
  end
  return out
end

function D.syncCollision(scripts)
  if not D.COLL39 then return 0 end
  local f = scripts and scripts.f
  local coll = f and f.coll
  local rid = scripts.rec and scripts.rec.field and scripts.rec.field.rid
  if not (coll and coll.decoded and rid) then return 0 end
  local cache = f._coll39
  if not cache or cache.coll ~= coll then
    local doc = scripts.r5 and scripts:r5()
    local rows = {}
    for _, r in pairs(doc and doc.doorRows or {}) do if r.room == rid then rows[#rows + 1] = r end end
    cache = { coll = coll, rows = rows, hidden = {} }
    f._coll39 = cache
  end
  if #cache.rows == 0 then return 0 end
  local n = 0
  local want = D.wanted(cache.rows, function(id) return St.flag(scripts.state, id) == 1 end)
  local F21 = require("src.colosseum.field.Field21")
  for k, hide in pairs(want) do
    if (cache.hidden[k] == true) ~= hide then
      if F21.setObject(f, k, not hide) then n = n + 1; if scripts.log then pcall(scripts.log, scripts, ("xd39s: door collision object %d %s"):format(k, hide and "off (open)" or "on (shut)")) end end
      cache.hidden[k] = hide
    end
  end
  return n
end

return D
