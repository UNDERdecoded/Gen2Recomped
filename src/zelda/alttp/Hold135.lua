-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 135: NO MENU WHILE A DUNGEON SUBMODULE HOLDS THE ROOM.
--
-- The item menu's SELECT test (0x0806CE54: newly pressed & 4 -> module 0x0E)
-- sits in the dungeon's submodule 0 (the dispatch table at the literal of
-- 0x08070758, entry 0 = 0x0806CE1C, which also runs the sprites). A torch lit
-- or burnt out sets submodule 0x0B in the sprite / ancilla code of that frame
-- (Dark133 / Dark134: the approach 0x0806DFFC with the room held), a spiral
-- stair submodule 0x0F (Stair135), so from the next frame on no menu test runs
-- until the submodule is back at 0 -- a press in between is lost (it is not
-- newly pressed any more).
--
-- Found: G:update asked G:menuWanted before G:updateRoom, where those holds
-- live, so the menu opened on the frame after Ganon's first torch went out
-- (the r107 bot's lamp press) and BLDY's steps waited behind it for 110
-- frames; the spiral stairs' module and Dark133's steps let it open too. Now
-- the menu (and the dungeon map, and the port's START menu) is refused while
-- one of those holds runs or a torch change is about to start one.
--
-- No ROM reads; no import data.

local M = { NAME = "hold135" }

function M.extract(rom, R, check) return {} end

local function litNow(game) return (game.litTorches and game:litTorches()) or 0 end

-- is a dungeon submodule (not 0) holding the room, or starting this frame?
function M.held(game)
  if M.disabled or not game or game.state ~= "room" or not game.interior then return false end
  if game.spiral135 then return true end
  local okD4, D4 = pcall(require, "src.zelda.alttp.Dark134")
  if okD4 and D4.ganonRoom and D4.ganonRoom(game) then
    local st = game.dark134g
    return (st and (st.held or (st.n ~= nil and litNow(game) ~= st.n))) and true or false
  end
  local okD3, D3 = pcall(require, "src.zelda.alttp.Dark133")
  if okD3 and D3.sync and not D3.disabled then
    local ok, st = pcall(D3.sync, game)
    if ok and st and st.level ~= st.target then return true end
  end
  return false
end

function M.install(G)
  if G.hold135Installed then return end
  G.hold135Installed = true
  local mw0 = G.menuWanted
  function G:menuWanted(...)
    if M.held(self) then
      self.hold135Refused = (self.hold135Refused or 0) + 1
      return false
    end
    return mw0(self, ...)
  end
end

return M
