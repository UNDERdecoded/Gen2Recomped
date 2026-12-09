-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 135: A PALACE LEFT AFTER ITS PRIZE COMES OUT AT THE ENTRANCE ROOM'S EXIT.
--
-- PrepareDungeonExitFromBossFight (0x08075804) looks the boss room up in
-- kDungeonExit_From (the literal of 0x0807582A, `ldrh` room vs `ldrb` entry)
-- and stores kDungeonExit_To's entry (the literal of 0x08075838) into the
-- room index (+0x9DA, `strh` 0x08075846) before the exit module runs; the
-- exit then reads the exit table by that room. Both tables are Ganon100's
-- import (data.t.ganon100.exit.from / .to, checked there).
--
-- Found: G:leaveRoom asked Interior.exitFor for the boss room itself, which
-- has no exit row, so every pendant / crystal exit fell back to the door
-- spot (the door's 8 px cell + 20) -- the Palace of Darkness put Link 16 px
-- right of its stairs on the solid edge (he could step left only), Turtle
-- Rock put him at another of its doors. Now a room with no exit row that is
-- in kDungeonExit_From takes its kDungeonExit_To room's row (Agahnim 2's
-- room maps to itself and keeps its own path).
--
-- No ROM reads of its own (Ganon100's tables); no import data.

local M = { NAME = "exit135" }

function M.extract(rom, R, check) return {} end

-- the room PrepareDungeonExitFromBossFight puts in the room index, or nil
function M.exitRoom(data, room)
  if M.disabled or type(room) ~= "number" or room >= 0x100 then return nil end
  local t = data and data.t and data.t.ganon100
  local ex = t and t.exit
  if not (ex and ex.from and ex.to) then return nil end
  for i = #ex.from, 1, -1 do
    if ex.from[i] == room then
      local to = ex.to[i]
      if to and to ~= room then return to end
      return nil
    end
  end
  return nil
end

function M.install(G)
  if G.exit135Installed then return end
  G.exit135Installed = true
  local I = require("src.zelda.alttp.Interior")
  local exitFor0 = I.exitFor
  function I.exitFor(data, room, cached)
    local out = exitFor0(data, room, cached)
    if out then return out end
    local to = M.exitRoom(data, room)
    if to then
      out = exitFor0(data, to, cached)
      if out then out.bossExit135 = room end
    end
    return out
  end
end

return M
