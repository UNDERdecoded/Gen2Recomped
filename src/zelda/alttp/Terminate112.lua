-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 112: Ancilla_TerminateSelectInteractives on a quarter crossing (no
-- ROM reads), traced with the r112 kit.
--
--   The intra-room transition (submodule 1, sub-submodule table 0x0814CB54
--   entry 4 = 0x08070D28, r90) calls 0x0807166C, which starts with
--   `bl 0x080AB73C` (0x0807166E): for the six ancilla slots from 5 down,
--   type 0x3E (`cmp r0, #0x3e` 0x080AB76A) is kept; type 0x2C, the Somaria
--   block (`cmp r0, #0x2c` 0x080AB788), clears the block-on-a-switch byte
--   (`=0x03002DF4`, +0xBC4) and a block push (+0x16FA & 0x80 -> +0x16FA /
--   +0x1719 = 0); then the slot is emptied, unless Link carries (+0x1791 < 0)
--   that very ancilla (+0x177A == slot + 1), which stays in his hands.
--   So arrows in flight or stuck in a wall, bombs (lit or not), the lamp's
--   flame, the powder, the Byrna's spin and the Somaria block / its bullets
--   end when Link crosses into another quarter of the room.
--
-- Before this round the port kept every ancilla through a quarter crossing
-- (r89 / r90: the Somaria block lived on for some frames into the next
-- quarter); a room change already empties the list (Items.lua).
-- OURS: the rising crystal (0x3E) is not an entry of the port's list, so
-- nothing is kept but a carried Somaria block; the boomerang / hookshot, which
-- the port keeps outside game.anc, are not ended here; the other bytes the routine
-- clears after the loop (+0x1886, +0x1780, +0x17F0, +0x1894, the +0x180C & 0x10
-- case) are not mirrored here.

local M = { NAME = "terminate112" }

-- the entries of an ancilla list that survive a quarter crossing
function M.filter(list)
  local keep, gone = {}, 0
  for _, a in ipairs(list or {}) do
    if a.held and not a.gone then keep[#keep + 1] = a
    else
      if not a.gone then gone = gone + 1 end
      a.gone = true
    end
  end
  return keep, gone
end

function M.terminate(game)
  local list = game.anc
  if not list or #list == 0 then return 0 end
  local somaria = false
  for _, a in ipairs(list) do if a.kind == "somaria" and not a.gone then somaria = true end end
  local keep, gone = M.filter(list)
  game.anc = keep
  if somaria then game.somariaSwitch = 0 end
  game.term112 = (game.term112 or 0) + gone
  return gone
end

function M.install(G)
  if G.terminate112Installed then return end
  G.terminate112Installed = true
  local srs0 = G.startRoomScroll
  if not srs0 then return end
  function G:startRoomScroll(dir, leavesRoom, stairRoom, ...)
    local r = srs0(self, dir, leavesRoom, stairRoom, ...)
    -- an intra-room crossing: no new room (Items.lua empties the list then)
    if not M.disabled and self.interior and self.roomScroll and not leavesRoom and not stairRoom then
      pcall(M.terminate, self)
    end
    return r
  end
end

function M.extract() return {} end

return M
