-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX ROUND 11 FOR THE CACHE: which battle-mode row a battle uses (the camera's mirror flag, battle/fx/Side10 /
-- Side11). Needs a cacheVersion bump (the coordinator / STORY owns the number); an older cache has no file and the
-- run time keeps round 10's flag 1. No love.*.
--
-- FROM CODE (start.dol, USA), common_rel's tables:
--   * the battle set-up 0x8020D698 makes the two teams (0x801F02AC sub-index 4 = the player's, 5 = the foe's) and
--     sets each team's +0x00 (0x801F7480 -> 0x801F78AC) to 0x801F54A4(0, style, 3, side) = the TEAM-STYLE row's
--     +0x14 (side 0) / +0x16 (side 1) u16 (0x801F5568 -> 0x801F66EC; rows of 0x18 bytes at r13 - 0x78D4, count at
--     r13 - 0x78D8); the style index is the BATTLE row's +0x04 u16 (0x8020E0B0; 0x38-byte rows at r13 - 0x78CC,
--     0x8020E0F8, by the current battle id r13 - 0x524A);
--   * the layout set-up 0x8020D1FC reads one team's +0x00 (0x801F76B8 kind 5 -> 0x801F793C) - the battle's MODE -
--     and 0x801F72B0 takes the mode table's row +0x00 u16 as the flag (0x801F7870: 0x14-byte rows at r13 - 0x78E4,
--     count r13 - 0x78E8) for every side.
-- USA disc: every battle's style row has modes 2 / 1 (the player's team mode 2: flag 1) except battle 0
-- (style row 0: modes 0 / 0, flag 0 - set up at run time). Battle Mode / link battles are built by script natives
-- (0x80135D10 -> 0x801F75F8 can set kind 5) - not traced; they keep flag 1 (Dolphin's BATTLE NOW).
-- Written: colosseum_side11.lua = { version, modes = { [row] = flag }, styles = { [row] = { mode0, mode1 } },
--   battles = { [battle id] = style row }, counts }.

local M = {}
M.PATH = "data/generated/colosseum_side11.lua"
M.VERSION = 1
local R13 = 0x80480820
M.SLOT = { modes = R13 - 0x78E4, styles = R13 - 0x78D4, battles = R13 - 0x78CC }
M.ROW = { modes = 0x14, styles = 0x18, battles = 0x38 }

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end

function M.build(rel)
  local doc = { version = M.VERSION, modes = {}, styles = {}, battles = {}, counts = { modes = 0, styles = 0, battles = 0 } }
  if type(rel) ~= "string" then return doc end
  local Rel = require("src.colosseum.RelModule")
  local m = Rel.parse(rel)
  local tabs = m and Rel.prologTables(m)
  if not tabs then return doc end
  local function tab(slot, row, cap)
    local o, n = Rel.table(m, tabs, slot)
    if o and n and n > 0 and n < cap and o + n * row <= #rel then return o, n end
  end
  local mo, mn = tab(M.SLOT.modes, M.ROW.modes, 64)
  if mo then for i = 0, mn - 1 do doc.modes[i] = u16(rel, mo + i * M.ROW.modes) end; doc.counts.modes = mn end
  local so, sn = tab(M.SLOT.styles, M.ROW.styles, 1024)
  if so then
    for i = 0, sn - 1 do local p = so + i * M.ROW.styles; doc.styles[i] = { u16(rel, p + 0x14), u16(rel, p + 0x16) } end
    doc.counts.styles = sn
  end
  local bo, bn = tab(M.SLOT.battles, M.ROW.battles, 8192)
  if bo then for i = 0, bn - 1 do doc.battles[i] = u16(rel, bo + i * M.ROW.battles + 4) end; doc.counts.battles = bn end
  return doc
end

-- the mode flag of a battle (the player's team's mode row +0x00), or nil when unknown
function M.flagOf(doc, battleId)
  if type(doc) ~= "table" or not doc.battles then return nil end
  local st = doc.battles[battleId]
  local row = st and doc.styles and doc.styles[st]
  local mode = row and row[1]
  local f = mode and doc.modes and doc.modes[mode]
  return f
end

function M.write(imp)
  local doc = M.build(imp.commonRel)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then imp.stats.side11 = doc.counts.battles end
  return doc
end

-- run time: the cache's document (nil on an older cache)
function M.load(f)
  if not (f and f.cache) then return nil end
  if f._side11 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, M.PATH)
    f._side11 = ok and type(v) == "table" and v or false
  end
  return f._side11 or nil
end

return M
