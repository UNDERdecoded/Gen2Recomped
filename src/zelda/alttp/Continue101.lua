-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 101: a file saved in the Dark World continues on the pyramid.
--
-- Module05_LoadFile (zelda3 0x828136; the GBA keeps the module): with
-- savegame_is_darkworld set and Link not indoors (SAVE AND QUIT clears the
-- death continue), dungeon_room_index = 0x20 and module 8 -- the overworld
-- is loaded through room 0x20's exit (Agahnim's tower top), which the exit
-- table puts on the pyramid (area 0x5B). The Light World keeps its starting
-- points (which_starting_point / the location menu). This is how the
-- cartridge lets Link out of Ganon's room before the fight: save and quit,
-- continue on the pyramid.
-- The port's G:save wrote the starting point (the sanctuary) for every
-- file, so a Dark World save continued in the Light World. Now a Dark
-- World save stores room 0x20's exit spot (read from the import's exit
-- table) and no starting point. OURS: the GBA site of the 0x20 store was
-- not found (zelda3's order is kept); the location menu is not drawn.

local M = { NAME = "continue101", ROOM = 0x20 }

function M.extract(rom, R, check) return {} end

-- the spot a Dark World file continues at (room 0x20's exit), or nil
function M.spot(data)
  local ex = require("src.zelda.alttp.Interior").exitFor(data, M.ROOM)
  if ex and ex.world == "dw" then return ex end
  return nil
end

function M.apply(game, s)
  if M.disabled or type(s) ~= "table" or type(s.alttp) ~= "table" then return s end
  if game.link and game.link.world == "dw" then
    local ex = M.spot(game.data)
    if ex then
      local a = s.alttp
      a.world, a.x, a.y, a.facing, a.resume = "dw", ex.x, ex.y, 2, nil
      M.applied = (M.applied or 0) + 1
    end
  end
  return s
end

function M.install(G)
  if G.continue101Installed then return end
  G.continue101Installed = true
  local save0 = G.save
  function G:save(...)
    return M.apply(self, save0(self, ...))
  end
end

return M
