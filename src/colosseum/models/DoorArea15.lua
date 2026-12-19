-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHY A DOOR IS SHUT AGAIN WHEN WES COMES BACK (models round 15, user bug 2026-12-18: "many of the doors just
-- SIT OPEN ... rather than waiting for Wes to get close"). No disc data here.
--
-- FROM CODE (start.dol, FORMATS.md "Door open flags are temporary"):
--   * A door's open flag (door row +0x0E, field/Door23) is an ordinary flag of the FLAG TABLE (common_rel,
--     r13 - 0x7884, 8-byte rows by flag id): row byte 0 bits 6-7 = the flag's AREA, bits 0-5 its width
--     (0x801902E0 test / 0x80190528 set: (byte >> 6) * 8 + 4 into the area table r13 - 0x7934 = the area's
--     words; 0x801909A8 gives areas 1 / 2 / 3 their memory at boot).
--   * 0x801908D4 (area) zeroes an area's words. Its only callers: 0x801129CC - the floor's start (not for a
--     floor coming back from the floor stack: the floor entry's +0x0B / +0x0A bytes, 0x800FF548 / 0x800FF554,
--     and not while r13 - 0x5B5C is set, 0x800FF52C) - which clears AREA 1 on EVERY floor change and AREA 2
--     when the new floor's AREA BYTE (floor row +0x01, 0x80115B90; Floor21's `area`) differs from the previous
--     floor's (a floor whose row byte 0 bits 5-7 = 2 skips that test: the 34 BATTLE floors - the *_bf stages
--     and the colosseum rooms, whose area byte is their town's but for two; the port does not test it: leaving
--     such a floor compares the next room with it as the game does); and 0x80129094
--     (the new game: areas 1, 2, 3).
--   * On the USA disc 146 of the 152 flagged door rows keep their flag in AREA 2 and 5 in AREA 1 (one in area
--     3): a door opened in Phenac stays open while Wes is in Phenac and its houses (same area byte), and is shut
--     at the floor load (0x80113B84 -> native 96 state 3) once he has been elsewhere - the world map, another
--     town. The port kept every door flag in the save for good: after the first visit every town door stood open.
-- THE PORT NOW: Door23Import keeps each row's flag area (`farea`, from the flag table at import). At each room
-- load (FieldProps:load, before the room's setup runs native 96 / the floor load) the door rows' flags of area 1
-- are cleared, and those of area 2 when the room's area byte differs from the previous room's. Only DOOR flags
-- are touched here (the other area-1 / area-2 flags belong to the story code). RECONSTRUCTED: a room with no floor
-- row (a COLOSSEUM+ room) counts as an area of its own (as the world map between towns does); the first room
-- after a start / continue counts as an area change (the game comes from the title floor). A cache from before
-- this round has no `farea`: nothing is cleared (the old behaviour) until the next import.

local M = {}
M.OFF = false
M.FLAG_SLOT = 0x80480820 - 0x7884 -- the flag table (common_rel)
M.FLAG_ROW = 8
M.NO_FLOOR = -1
M.stats = { annotated = 0, changes = 0, cleared = 0, kept = 0, noArea = 0 }

-- import: every door row's open-flag area from the flag table (bits 6-7 of the row's byte 0)
function M.annotate(doc, rel, m, tabs)
  local off = tabs and tabs[M.FLAG_SLOT]
  if not (doc and doc.doors and type(rel) == "string" and off) then return 0 end
  local n = 0
  for _, row in pairs(doc.doors) do
    local fl = row.flag
    if type(fl) == "number" and fl > 0 then
      local b = string.byte(rel, off + fl * M.FLAG_ROW + 1)
      if b then row.farea = math.floor(b / 64); n = n + 1 end
    end
  end
  doc.fareas = n
  M.stats.annotated = n
  return n
end

local function flagsOf(f) return f and (f.scripts and f.scripts.flags or f.flags) end

-- the room's floor area byte (Floor21), M.NO_FLOOR when the room has no floor row
function M.areaOf(f, rec)
  local ok, fl = pcall(function() return require("src.colosseum.field.Field21").floorOf(f, rec) end)
  local a = ok and fl and fl.area
  return type(a) == "number" and a or M.NO_FLOOR
end

-- pure: which door flags a floor change clears. rows = { [id] = row }, area / prevArea the floor areas
-- (prevArea nil = coming from the title). Returns a list of flag ids.
function M.toClear(rows, area, prevArea)
  local out = {}
  for _, row in pairs(rows or {}) do
    local fa, fl = row.farea, row.flag
    if type(fl) == "number" and fl > 0 and (fa == 1 or (fa == 2 and area ~= prevArea)) then out[#out + 1] = fl end
  end
  table.sort(out)
  return out
end

-- a room was loaded (FieldProps:load): the game's floor start
function M.floorChange(f)
  if M.OFF or type(f) ~= "table" then return 0 end
  local fl = flagsOf(f)
  if not (fl and fl.clear and fl.test) then return 0 end
  local rec = f.rec
  local rid = rec and rec.field and rec.field.rid
  local key = rid or (rec and (rec.name or rec.archive)) or "?"
  if fl._dr15room == key then return 0 end -- the same room again (a reload, not a floor change)
  local area = rid and M.areaOf(f, rec) or M.NO_FLOOR
  local prev = fl._dr15area
  fl._dr15room, fl._dr15area = key, area
  M.stats.changes = M.stats.changes + 1
  do local okF, nF = pcall(function() return require("src.colosseum.field.FlagArea62").floorChange(f, fl, rid, area, prev) end); if okF and nF then M.stats.cleared = M.stats.cleared + nF; M.last = { room = key, area = area, prev = prev, cleared = nF }; return nF end end -- story62: every area-1 / area-2 flag (field/FlagArea62), doors included
  local ok, rows = pcall(function() return require("src.colosseum.field.Door23").table(f) end)
  if not (ok and rows) then return 0 end
  local any = false
  for _, row in pairs(rows) do if row.farea then any = true; break end end
  if not any then M.stats.noArea = M.stats.noArea + 1; return 0 end
  local n = 0
  for _, id in ipairs(M.toClear(rows, area, prev)) do
    if fl:test(id) then fl:clear(id); n = n + 1 end
  end
  M.stats.cleared = M.stats.cleared + n
  M.last = { room = key, area = area, prev = prev, cleared = n }
  return n
end

-- dolphin1 (2026-12-18, Dolphin vs port, Phenac's house C door): the world map closed with B (or the town picked
-- again) puts Wes back in the town through a FLOOR LOAD on the disc - he walks back in from the map edge and the
-- door he had opened is SHUT (dolphin1 e11 / e12: open before the map, closed after the cancel). The port does not
-- reload the room there (WorldMapScreen.finish), so it showed the door still open while its flag was already clear.
-- Here: the town's floor start again (area 1, and area 2 against the world map's area) and the floor load's door
-- pass (Door23.restore: every door at once in its flag's place).
function M.worldMapBack(f)
  if M.OFF or type(f) ~= "table" then return 0 end
  local n = M.floorChange(f)
  pcall(function() require("src.colosseum.field.Door23").restore(f) end)
  M.stats.mapBacks = (M.stats.mapBacks or 0) + 1
  return n
end

function M.hudLine()
  local s, l = M.stats, M.last
  return ("doorarea15 changes %d cleared %d%s"):format(s.changes, s.cleared,
    l and (" last %s area %s prev %s -%d"):format(tostring(l.room), tostring(l.area), tostring(l.prev), l.cleared) or "")
end

return M
