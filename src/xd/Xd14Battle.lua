-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE SIM BATTLES' STAGE (round 14). No game data here.
--
-- The opening sim battle (battle kind 15), the tutorial (kind 14) and the kind-10 battles all name
-- battle field 3, whose floor is the Pyrite colosseum's (the field rows 0..4 and 31 share it; the
-- Pyrite battles, kinds 3 / 5 on field 31, are drawn there). The game draws the opening sim battle on
-- another stage - rock cliffs round a stone ring (Dolphin, round 11 frames s6 / s7): the floor
-- start.dol's battle runner loads (0x8006495C `li r3, floor`, Xd14Import.battleFloor). Here those
-- kinds take that floor's stage.
-- RECONSTRUCTED: the code that swaps the stage for those kinds is not read; kinds 15 is the one
-- checked against the game's frames, 14 and 10 share its field and are taken the same way.

local M = { ON = true }
M.KINDS = { [10] = true, [14] = true, [15] = true }
M.stats = { swapped = 0 }

-- (pure) the stage archive for battle row `row`: the runner's floor for the sim kinds, else nil
function M.stageFor(row, floor)
  if not (M.ON and row and floor and floor.archive) then return nil end
  if M.KINDS[row.kind or -1] then return floor.archive end
  return nil
end

function M.install()
  local XB = require("src.xd.XdBattle")
  if XB._xd14 then return end
  XB._xd14 = true
  local oNew = XB.new
  XB.new = function(f, id, opts, ...)
    local okD, d = pcall(XB.data, f)
    local row = okD and d and d.b18 and d.b18.battles and d.b18.battles[id]
    local doc = row and require("src.xd.Xd14Import").load(f.cache)
    local a = doc and M.stageFor(row, doc.battleFloor)
    local fr = a and d.b18.fields[row.field]
    if not fr then return oNew(f, id, opts, ...) end
    local old = fr.archive
    fr.archive = a
    M.stats.swapped = M.stats.swapped + 1
    local r = { pcall(oNew, f, id, opts, ...) }
    fr.archive = old
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2)
  end
end

return M
