-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FLOOR TABLE AND THE NEW GAME AT IMPORT (round 21, cacheVersion 20).
-- No love.* here. Read from the player's disc (FORMATS.md "Floors"):
--   * THE FLOOR TABLE (common_rel, 0x4C-byte rows; start.dol's getters are
--     named "floorDataBiosGet...": +0x04 FileGroupID, +0x0C FloorID, +0x24
--     PlaceName, +0x28 / 0x2C / 0x30 / 0x34 / 0x38 the Sound / Modify / Pre /
--     Main / Post script ids (0x0100xxxx = the room script's function xxxx),
--     +0x3C / 0x40 / 0x44 native Pre / Main / Post functions). The FloorID is
--     the game's ROOM ID (the interaction table's, the warps'); the file
--     group id is the room archive's fsys id (+0x08 of the .fsys). Found by
--     shape: a run of rows whose +0x28 / +0x2C read 0x01000000 / 0x01000001,
--     extended both ways while the group id names an archive.
--   * THE NEW GAME (start.dol, the function the new-game native runs): three
--     state words set by one setter (`li r4,K; li r5,V; bl`, K = 5 the floor
--     to load, 7 / 8 the entry), and the bag (`li r4,item; li r5,n; li r6,-1;
--     bl add`, eight in a row on the USA disc). Found by that code shape.
--   The floor manager runs Sound + Modify at the load, Pre (threads) before
--   the fade-in, Main as the room's loop, Post when the floor is left; a floor
--   pushed for a battle comes back without Pre (its threads resume).
-- Written: colosseum_floor21.lua = { floors = { [floor id] = { archive,
--   place, area, sct = { sound, modify, pre, main, post } } },
--   newGame = { floor, entry, k8, archive, bag = { { item, n } } }, counts }

local F = {}

F.PATH = "data/generated/colosseum_floor21.lua"
F.ROW = 0x4C
F.OFF = { GROUP = 0x04, FLOOR = 0x0C, PLACE = 0x24, SOUND = 0x28, MODIFY = 0x2C, PRE = 0x30, MAIN = 0x34, POST = 0x38 }
F.ROOM_FN = 0x0100 -- high half of a room-script function id
F.STATE = { FLOOR = 5, ENTRY = 7, ENTRY2 = 8 }

local byte = string.byte
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end

local function fn(v)
  if v and math.floor(v / 65536) == F.ROOM_FN then return v % 65536 end
  return nil
end

-- rows of the floor table: aidName = { [archive id] = name }; returns { rows }, start offset
function F.findTable(rel, aidName)
  if type(rel) ~= "string" then return {}, nil end
  local seed
  for o = 0, #rel - F.ROW, 4 do
    if u32(rel, o + F.OFF.SOUND) == 0x01000000 and u32(rel, o + F.OFF.MODIFY) == 0x01000001 and aidName[u32(rel, o + F.OFF.GROUP)] then
      seed = o; break
    end
  end
  if not seed then return {}, nil end
  local start = seed
  while start - F.ROW >= 0 and aidName[u32(rel, start - F.ROW + F.OFF.GROUP)] do start = start - F.ROW end
  local rows, o = {}, start
  local blank = string.rep("\0", F.ROW)
  while o + F.ROW <= #rel do
    local g = u32(rel, o + F.OFF.GROUP)
    if not aidName[g] then
      -- an empty row inside the table is skipped; anything else ends it
      if rel:sub(o + 1, o + F.ROW) ~= blank or not aidName[u32(rel, o + F.ROW + F.OFF.GROUP) or -1] then break end
      o = o + F.ROW
      g = u32(rel, o + F.OFF.GROUP)
    end
    rows[#rows + 1] = { at = o, group = g, archive = aidName[g], floor = u32(rel, o + F.OFF.FLOOR),
      area = byte(rel, o + 2), place = u32(rel, o + F.OFF.PLACE),
      sct = { sound = fn(u32(rel, o + F.OFF.SOUND)), modify = fn(u32(rel, o + F.OFF.MODIFY)), pre = fn(u32(rel, o + F.OFF.PRE)),
        main = fn(u32(rel, o + F.OFF.MAIN)), post = fn(u32(rel, o + F.OFF.POST)) } }
    o = o + F.ROW
  end
  return rows, start
end

-- ---- the new game (start.dol code shape) ----------------------------------------------
local function li(w, reg) -- addi rD, 0, simm
  if not w or math.floor(w / 67108864) ~= 14 then return nil end
  local d, a = math.floor(w / 2097152) % 32, math.floor(w / 65536) % 32
  if d ~= reg or a ~= 0 then return nil end
  local v = w % 65536
  return v >= 32768 and v - 65536 or v
end
local function blTarget(w, at) -- bl (relative, link): the target file offset
  if not w or math.floor(w / 67108864) ~= 18 or w % 4 ~= 1 then return nil end
  local d = w % 67108864 - 1
  if d >= 33554432 then d = d - 67108864 end
  return at + d
end

-- { floor, entry, k8, bag = { { item, n } } } or nil
function F.newGame(dol)
  if type(dol) ~= "string" or #dol < 0x100 then return nil end
  -- the text sections (DOL header: 7 text offsets / sizes)
  local found
  for sec = 0, 6 do
    local off, size = u32(dol, sec * 4), u32(dol, 0x90 + sec * 4)
    if off and size and size > 0 and off + size <= #dol then
      local o = off
      while o + 12 <= off + size and not found do
        local k, v, t = li(u32(dol, o), 4), li(u32(dol, o + 4), 5), blTarget(u32(dol, o + 8), o + 8)
        if k == F.STATE.FLOOR and v and t then
          -- 7 and 8 set by the same setter within the next 12 instructions
          local got = { [5] = v }
          for p = o + 12, o + 60, 4 do
            local k2, v2, t2 = li(u32(dol, p), 4), li(u32(dol, p + 4), 5), blTarget(u32(dol, p + 8), p + 8)
            if (k2 == F.STATE.ENTRY or k2 == F.STATE.ENTRY2) and t2 == t then got[k2] = v2 end
          end
          if got[7] and got[8] then
            -- the bag: >= 4 adds (li r4 / li r5 / li r6,-1 / bl) to one function within 0x200 bytes
            local bag, target = {}, nil
            for p = o, math.min(off + size - 16, o + 0x200), 4 do
              local item, n, m1 = li(u32(dol, p), 4), li(u32(dol, p + 4), 5), li(u32(dol, p + 8), 6)
              local t3 = blTarget(u32(dol, p + 12), p + 12)
              if item and n and m1 == -1 and t3 and (not target or target == t3) and item > 0 and n > 0 then
                target = t3
                bag[#bag + 1] = { item, n }
              end
            end
            if #bag >= 4 then found = { floor = got[5], entry = got[7], k8 = got[8], bag = bag } end
          end
        end
        o = o + 4
      end
    end
  end
  return found
end

-- the import: imp.commonRel, imp.disc, list = the field rooms ({ name, aid })
function F.build(rel, dol, list, names)
  local aidName = {}
  for aid, name in pairs(names or {}) do aidName[aid] = name end
  for _, r in ipairs(list or {}) do if r.aid and r.name then aidName[r.aid] = aidName[r.aid] or r.name end end
  local rows = F.findTable(rel, aidName)
  local doc = { version = 1, floors = {}, counts = { rows = #rows } }
  for _, r in ipairs(rows) do
    doc.floors[r.floor] = { archive = r.archive, place = r.place, area = r.area, sct = r.sct }
  end
  local ng = F.newGame(dol)
  if ng then
    ng.archive = doc.floors[ng.floor] and doc.floors[ng.floor].archive
    doc.newGame = ng
  end
  doc.counts.bag = ng and #ng.bag or 0
  return doc
end

-- room id -> archive name from the floor table (the importer's map is replaced
-- where the table names the room; returns the new map and how many changed)
function F.remap(doc, map)
  local out, changed = {}, 0
  for rid, name in pairs(map or {}) do out[rid] = name end
  local byName = {}
  for rid, name in pairs(out) do byName[name] = rid end
  for id, fl in pairs(doc.floors or {}) do
    if out[id] ~= fl.archive then
      local displaced = out[id]
      if displaced and byName[displaced] == id then byName[displaced] = nil end
      local old = byName[fl.archive]
      if old and old ~= id and out[old] == fl.archive then out[old] = nil end
      out[id] = fl.archive
      byName[fl.archive] = id
      changed = changed + 1
    end
  end
  return out, changed
end

function F.write(imp, list)
  local dol = imp.disc and imp.disc.readDol and imp.disc:readDol()
  local doc = F.build(imp.commonRel, dol, list, imp.archiveNames) -- archiveNames: BattleImport.collect
  imp:_write(F.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.floorRows = doc.counts.rows
  imp.stats.newGameBag = doc.counts.bag
  return doc
end

return F
