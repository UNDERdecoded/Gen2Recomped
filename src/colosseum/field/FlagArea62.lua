-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE TEMPORARY FLAGS (story round 62), from start.dol (FORMATS.md "Door open flags are temporary"):
--
--   * Every flag has a row in the FLAG TABLE (common_rel r13 - 0x7884, 8 bytes by flag id); byte 0 bits 6-7 =
--     the flag's AREA (bits 0-5 its width). Areas 1 and 2 are temporary: 0x801908D4(area) zeroes an area's words.
--   * 0x801129CC (the floor start) - skipped while a floor is pushed on the floor stack (r13 - 0x5B5C, the stack
--     depth: 0x800FF52C) or the entry comes back from it (+0x0B / +0x0A, 0x800FF548 / 0x800FF554, set when a
--     pushed floor - a battle - returns) - clears AREA 1, then, unless the NEW floor's row byte 0 bits 5-7 = 2 (the
--     34 battle floors), AREA 2 when the new floor's area byte (+0x01) differs from the previous floor's
--     (0x80407378 / +4, the two floor ids).
--   * 0x80129094 (new game) clears areas 1, 2 and 3; the save keeps area 3 only.
--
-- Models round 15 (models/DoorArea15) did this for the DOOR rows' open flags only. Now every area-1 / area-2
-- flag is cleared the same way: the import keeps the two areas' flag lists and the battle floors
-- (colosseum_flagarea62.lua); DoorArea15.floorChange (FieldProps:load, before the room's setup) hands the floor
-- change here (one story62 line) and returns. The port's battles do not change rooms (the field stays loaded, as
-- the game's pushed battle floor comes back without a clear), so they clear nothing.
-- StoryFlags.storyPoint (the debug story point, COLOSSEUM+'s story gate) skips the temporary milestones (1020,
-- 1053, 1104, 1134..1140, ... are not progress: the game zeroes them).
-- RECONSTRUCTED: as DoorArea15 (a room with no floor row is an area of its own; the first room after a start /
-- continue counts as a change). No disc data here.

local M = {}
M.PATH = "data/generated/colosseum_flagarea62.lua"
M.FLAG_SLOT = 0x80480820 - 0x7884 -- the flag table (common_rel)
M.FLAG_ROW = 8
M.FLOOR_SLOT = 0x80480820 - 0x7864 -- the floor table (0x4C-byte rows, +0x0C the floor id)
M.FLOOR_ROW = 0x4C
M.BATTLE_KIND = 2
M.MAX_FLAGS = 0x2000
M.OFF = false
M.stats = { changes = 0, cleared = 0, area1 = 0, area2 = 0, battleSkip = 0, noDoc = 0 }

-- ---- import ---------------------------------------------------------------------------------
-- pure: rel = common_rel bytes. { areas = { [1] = { ids }, [2] = { ids } }, battleFloors = { [floor id] = true }, counts }
function M.build(rel)
  local doc = { version = 1, areas = { [1] = {}, [2] = {} }, battleFloors = {}, counts = { flags = 0, area1 = 0, area2 = 0, battle = 0 } }
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return doc end
  local off, n = Rel.table(m, tabs, M.FLAG_SLOT)
  off = off or tabs[M.FLAG_SLOT]
  if not off then return doc end
  if not n or n <= 0 or n > M.MAX_FLAGS then n = math.floor((#rel - off) / M.FLAG_ROW) end
  n = math.min(n, M.MAX_FLAGS, math.floor((#rel - off) / M.FLAG_ROW))
  for id = 1, n - 1 do -- flag 0 is "none"
    local b = string.byte(rel, off + id * M.FLAG_ROW + 1)
    local a = b and math.floor(b / 64)
    if a == 1 or a == 2 then local t = doc.areas[a]; t[#t + 1] = id end
  end
  doc.counts.flags = n
  doc.counts.area1, doc.counts.area2 = #doc.areas[1], #doc.areas[2]
  local fo, fn = Rel.table(m, tabs, M.FLOOR_SLOT)
  if fo and fn and fn > 0 and fn < 4096 and fo + fn * M.FLOOR_ROW <= #rel then
    for i = 0, fn - 1 do
      local o = fo + i * M.FLOOR_ROW
      local b0 = string.byte(rel, o + 1)
      local a, b, c, d = string.byte(rel, o + 0x0C + 1, o + 0x0C + 4)
      if b0 and d and math.floor(b0 / 32) % 8 == M.BATTLE_KIND then
        doc.battleFloors[((a * 256 + b) * 256 + c) * 256 + d] = true
        doc.counts.battle = doc.counts.battle + 1
      end
    end
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp.commonRel)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.flagArea62 = doc.counts.area1 + doc.counts.area2
  return doc
end

-- ---- run time -------------------------------------------------------------------------------
function M.doc(f)
  if type(f) ~= "table" then return nil end
  if f.flagArea62 ~= nil then return f.flagArea62 or nil end
  local d
  if f.cache and f.cache.loadLua then
    local ok, v = pcall(f.cache.loadLua, f.cache, M.PATH)
    if ok and type(v) == "table" and v.areas then d = v end
  end
  f.flagArea62 = d or false
  if d then M.markStory(d) end
  return d
end

-- StoryFlags.storyPoint skips these (story62 line there)
function M.markStory(d)
  local ok, SF = pcall(require, "src.colosseum.StoryFlags")
  if not (ok and SF) then return end
  local t = {}
  for a = 1, 2 do for _, id in ipairs(d.areas[a] or {}) do t[id] = a end end
  SF.TEMP62 = t
end

-- pure: the flags a floor change clears. area / prev = floor area bytes (prev nil = from the title);
-- battle = the new floor is a battle floor (no area-2 test).
function M.toClear(d, area, prev, battle)
  local out = {}
  for _, id in ipairs(d and d.areas and d.areas[1] or {}) do out[#out + 1] = id end
  if not (d and d.areas) then return out, false end
  local two = (not battle) and area ~= prev
  if two then for _, id in ipairs(d.areas[2] or {}) do out[#out + 1] = id end end
  return out, two
end

-- DoorArea15.floorChange's floor change (fl = the flag store, rid = the new room id). Returns the number
-- cleared, or nil when there is no cache doc (DoorArea15 then clears its door flags as before).
function M.floorChange(f, fl, rid, area, prev)
  if M.OFF then return nil end
  local d = M.doc(f)
  if not d then M.stats.noDoc = M.stats.noDoc + 1; return nil end
  if not (fl and fl.test and fl.clear) then return 0 end
  local battle = rid ~= nil and d.battleFloors and d.battleFloors[rid] or false
  local ids, two = M.toClear(d, area, prev, battle)
  local n, list = 0, {}
  for _, id in ipairs(ids) do
    if fl:test(id) then fl:clear(id); n = n + 1; if #list < 24 then list[#list + 1] = id end end
  end
  M.stats.changes = M.stats.changes + 1
  M.stats.cleared = M.stats.cleared + n
  if two then M.stats.area2 = M.stats.area2 + 1 end
  if battle and area ~= prev then M.stats.battleSkip = M.stats.battleSkip + 1 end
  M.last = { room = rid, area = area, prev = prev, cleared = n, two = two, battle = battle and true or false, ids = list }
  return n
end

-- the world map opened (WorldMapScreen.open, one story62 line): the world map is a floor of its own (area
-- M.WORLD_AREA, models r15's reading; RECONSTRUCTED - no floor row in the port): area 1 is cleared, area 2 when
-- the town's area differs, and the next room compares with the world map (DoorArea15's keys).
M.WORLD_AREA = 9
function M.worldMap(f)
  if M.OFF or type(f) ~= "table" then return nil end
  local fl = f.scripts and f.scripts.flags or f.flags
  if not (fl and fl.test and fl.clear) then return nil end
  if fl._dr15room == "worldmap" then return 0 end
  local prev = fl._dr15area
  fl._dr15room, fl._dr15area = "worldmap", M.WORLD_AREA
  return M.floorChange(f, fl, nil, M.WORLD_AREA, prev)
end

function M.hudLine()
  local s, l = M.stats, M.last
  return ("flagarea62 changes %d cleared %d area2 %d%s"):format(s.changes, s.cleared, s.area2,
    l and (" last %s area %s prev %s%s -%d [%s]"):format(tostring(l.room), tostring(l.area), tostring(l.prev),
      l.battle and " battle" or "", l.cleared, table.concat(l.ids, ",")) or "")
end

return M
