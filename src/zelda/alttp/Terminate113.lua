-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 113: the boomerang and the hookshot on a quarter crossing (r112's
-- Terminate112 follow-up; no ROM reads), traced with the r113 kit.
--
--   r112's note that the port keeps the boomerang / hookshot outside
--   game.anc was wrong: Tools.lua's "boom" / "hook" entries are in game.anc,
--   so Terminate112's filter already ends them with the other ancillae.
--   What it did not mirror is the rest of 0x080AB73C after the slot loop:
--     +0x180C & 0x10 (`movs r0, #0x10` 0x080AB7F0) -> +0x16F8 = 0, +0x180C = 0;
--     +0x1886, +0xBC0 (`movs r2, #0xbc; lsls #5`), +0x17F0, +0x1894, +0x180D,
--     +0x1895, +0x17F1 = 0;
--     Link's state +0x1718 == 0x13 (the hookshot, `cmp r0, #0x13`
--     0x080AB838) -> 0 (the default state), +0x16E8 &= 0xBF, +0x1705 &= 0xFE.
--   So a hookshot that was pulling Link (or still flying) when the crossing
--   started leaves him free in the new quarter: here game.hookUse (the
--   port's state 0x13) ends with the hook.
--   The pull itself: in state 0x13 the dungeon's frame still runs the
--   camera / quarter test after Link's handler, so a pull that carries Link
--   out of his quarter starts the intra-room transition there (the port
--   returned from the item frame and tested the edge only after the pull).
--
-- OURS: +0x1886 (the boomerang's "in place" flag) and the others have no
-- port state besides game.anc / hookUse; the pull's crossing is tested with
-- the port's open-quarter edge (Interior:edge), not in a doorway.

local M = { NAME = "terminate113" }

local function liveHook(game)
  for _, a in ipairs(game.anc or {}) do if a.kind == "hook" and not a.gone then return a end end
  return nil
end
M.liveHook = liveHook

-- after Terminate112's filter: the hookshot state ends with its hook
function M.after(game, hadHook)
  if hadHook and not liveHook(game) then
    game.hookUse = nil
    game.term113Hooks = (game.term113Hooks or 0) + 1
    return true
  end
  return false
end

function M.install(G)
  if G.terminate113Installed then return end
  G.terminate113Installed = true
  local srs0 = G.startRoomScroll
  if srs0 then
    function G:startRoomScroll(dir, leavesRoom, stairRoom, ...)
      local had = self.hookUse and liveHook(self) ~= nil
      local r = srs0(self, dir, leavesRoom, stairRoom, ...)
      if not M.disabled and self.interior and self.roomScroll and not leavesRoom and not stairRoom then
        pcall(M.after, self, had)
      end
      return r
    end
  end
  local if0 = G.itemFrame
  if if0 then
    function G:itemFrame(inp, ...)
      local pulling = self.hookUse and self.state == "room" and self.interior and not self.roomScroll
      local h = pulling and liveHook(self)
      local r = if0(self, inp, ...)
      if not M.disabled and h and h.pull and not h.gone and self.state == "room" and self.interior and not self.roomScroll then
        local lk = self.link
        local edge, leaves = self.interior:edge(lk.x, lk.y)
        if edge and not leaves then
          self.term113Pulls = (self.term113Pulls or 0) + 1
          self.doorScroll = true
          self:startRoomScroll(edge, false)
          self.doorScroll = nil
        end
      end
      return r
    end
  end
end

function M.extract() return {} end

return M
