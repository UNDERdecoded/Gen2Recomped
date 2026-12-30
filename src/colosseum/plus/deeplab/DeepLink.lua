-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ REGISTEEL round 1: RUSTGATE's DEEP LAB joined to the loaded content (LQ12 "The Deep Lab", COLOSSEUM_PLUS.md 28).
-- One "-- registeel1" line in PlusContent.load (before LegendRoad / LegendKeys, so the key's lock finds the doors):
--   * the DEEP LAB's rooms (plus:lq12_*): their organic shapes (plus/lava/LavaShape -> polish/PolishShape cave, the rock
--     drawn sculpted by plus/lava/LavaRock) before anything else reads their collision; the MAGNET GALLERY's stope (the
--     grid's GAP cells) joins the room's blocks;
--   * LEGENDS r7's DEEP LAB (plus:i3_lab, the mine's fifth room - its file is not edited): the old FREIGHT STAIR on the
--     boring floor south of the drill's bed, chained until the WINDING KEY (lq12k.key; LegendKeys ANDs its HAVE in) - a second way down for a
--     player who walked the mine (the upper floor's west stair), and a keyed entry for the way back up (LegendEntries,
--     key "registeel1:lq12_stair").
-- Idempotent (a second apply changes nothing). Original code and placement; the pieces are the disc's / the library's.

local M = {}
M.MINE = "plus:i3_lab"
M.UPPER = "plus:lq12_upper"
M.KEY = "registeel1:lq12_stair"
M.STAIR = { x = -84, z = -110 } -- (clear of LEGENDS r13's west mezzanine over the boring floor, x -150..-96)
M.OUT = { -64, 0, -110, 90 } -- back up the stair: on the boring floor, facing east
M.stats = { applied = 0, gaps = 0 }

local function find(list, id) for i, e in ipairs(list or {}) do if e.id == id then return i, e end end return nil end
local function add(room, list, e)
  room[list] = room[list] or {}
  if not find(room[list], e.id) then room[list][#room[list] + 1] = e end
end

function M.apply(c)
  local DF = require("src.colosseum.plus.deeplab.DeepField")
  for id, room in pairs(c and c.rooms or {}) do
    if tostring(id):find("^plus:lq12_") then
      -- the stope's drop: the magnet grid's GAP cells are blocks (a repel ride carries Wes over them)
      local d = room.deep
      if d and d.magnet and not room._deepGaps and room.ground then
        room._deepGaps = true
        room.ground.blocks = room.ground.blocks or {}
        for _, r in ipairs(DF.gapRects(d.magnet)) do room.ground.blocks[#room.ground.blocks + 1] = r; M.stats.gaps = M.stats.gaps + 1 end
        -- the grid's own rock cells too (the shape's rough rock edge must never open a way round the plates)
        for _, r in ipairs(DF.gapRects(d.magnet, "rock")) do room.ground.blocks[#room.ground.blocks + 1] = r end
      end
      if room.shape then pcall(require("src.colosseum.plus.lava.LavaShape").apply, room) end
    end
  end
  local mine = c and c.rooms and c.rooms[M.MINE]
  if not mine then return false, "no mine lab" end
  local entry
  if mine._deep1 then entry = mine._deep1 else
    local okE, LE = pcall(require, "src.colosseum.plus.legends.LegendEntries")
    if okE then entry = LE.add(mine, M.MINE, M.KEY, M.OUT) else mine.entries = mine.entries or {}; mine.entries[#mine.entries + 1] = M.OUT; entry = #mine.entries end
    mine._deep1 = entry
  end
  local S = M.STAIR
  add(mine, "doors", { id = "lq12_stair", x = S.x, y = 0, z = S.z, r = 8, to = { room = M.UPPER, entry = 2 }, when = { flag = "lq12k.key" }, _deep1 = true })
  add(mine, "triggers", { id = "lq12_stair_at", x = S.x + 14, y = 0, z = S.z, w = 10, d = 26, script = "lq12k.stair", when = { flag = "lq12k.key", is = false } })
  -- the freight stair's head: a chained grate in a steel frame, a work lamp
  add(mine, "props", { id = "lq12_stair_frame", piece = "cipher_lab.pipe_post_b", x = S.x + 6, y = 0, z = S.z - 16, f = 90 })
  add(mine, "props", { id = "lq12_stair_frame2", piece = "cipher_lab.pipe_post_b", x = S.x + 6, y = 0, z = S.z + 16, f = 90 })
  local S6 = require("src.colosseum.plus.polish.SunkStair6") -- cpmap6: real steps down stand there now (the grate stays only without them)
  if not (S6.ON and S6.ROOMS[M.MINE]) then add(mine, "props", { id = "lq12_stair_vent", piece = "cipher_lab.floor_vent", x = S.x, y = 0.3, z = S.z, f = 90, solid = false, scale = 1.1 }) end
  add(mine, "props", { id = "lq12_stair_lamp", piece = "lights.red_light_bar", x = S.x + 6, y = 34, z = S.z, f = 90, solid = false })
  -- the upper floor's west stair lands on the new entry
  local up = c.rooms[M.UPPER]
  local _, back = find(up and up.doors, "to_mine")
  if back and back.to then back.to.room = M.MINE; back.to.entry = entry end
  M.stats.applied = M.stats.applied + 1
  return true, entry
end

return M
