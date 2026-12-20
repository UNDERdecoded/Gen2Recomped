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

return D
