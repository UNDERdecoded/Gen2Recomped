-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 114: the hookshot and doorways (r113's Terminate113 only tested the
-- open quarter edge). No ROM reads.
--
--   The hook's own tile test (Ancilla1F_Hookshot, GBA 0x0811CE24..0x0811CE50):
--   (R14 (+0x97C) >> 4 | R14 | the stair bits +0x1713 | R12 +0x978) & 3 while
--   it flies out -> it turns back (and clinks). TileDetect puts every door
--   attribute (0x80-0x8F, 0x90-0x9F, 0xA0-0xA5, 0xA8-0xAF) in R14's bits 4-5
--   (TileHandlerIndoor_80 / _82, TileBehavior_Entrance, the shutter / toggle
--   doors), so the hook never flies through a doorway: it turns at the door
--   tiles. The port's hook used the ancilla class table (kAncilla_TileColl0,
--   0x1719F8: 0x80-0x87 / 0x8E / 0x90-0xAF are class 0 there) and flew
--   through most doorways; Hook100.stair (asked for each probe indoors) now
--   also answers the door attributes. So a hook never catches anything across
--   a doorway and Link (who cannot use an item while standing in one) is
--   never pulled through one; the pull's doorway handling below is kept as
--   the cartridge's order in case a pull ends on door tiles.
--
--   LinkState_Hookshotting (GBA state 0x13): while Link is pulled,
--   Link_MovePosition, then TileDetect_MainHandler(5) -- which marks him as
--   standing in a doorway on the door attributes (0x80-0x8F, 0x90-0xAF, the
--   handlers Doors.lua mirrors) -- and HandleIndoorCameraAndDoors: in a
--   doorway HandleDoorTransitions (the GBA's 0x0809B0DC: the same +28 / -18
--   / +21 / -8 page tests on link_direction_last), elsewhere the camera.
--   So a hook that caught something across a doorway carries Link through
--   it and the intra-room (or inter-room) transition starts from the pull,
--   as walking does; the crossing then ends the hookshot (Terminate113).
--
-- OURS: the doorway test reads the attribute under Link's centre column
-- (x + 8 at y + 8 / y + 20) instead of TileDetect's mode-5 points; the
-- direction is the hook's.

local bit = require("bit")
local band = bit.band

local M = { NAME = "hook114" }

M.DIRBITS = { [0] = 8, 4, 2, 1 }   -- hook dir (up, down, left, right) -> link_direction_last

local function liveHook(game)
  for _, a in ipairs(game.anc or {}) do if a.kind == "hook" and not a.gone then return a end end
  return nil
end

-- the doorway state for a pull in hook direction d (1 north / south, 2 east / west, 0 none)
function M.doorway(game, d)
  local D = require("src.zelda.alttp.Doors")
  local lk, inside = game.link, game.interior
  local a1 = inside:attrAt(lk.x + 8, lk.y + 8)
  local a2 = inside:attrAt(lk.x + 8, lk.y + 20)
  if not (D.DOOR[a1 or -1] or D.DOOR[a2 or -1]) then return 0 end
  return d <= 1 and 1 or 2
end

-- after the pull's step: HandleDoorTransitions; returns the direction started
function M.after(game, h)
  local lk = game.link
  local D = require("src.zelda.alttp.Doors")
  local d = h.dir or 0
  local dw = M.doorway(game, d)
  lk.doorway = dw
  if dw == 0 then return nil end
  local keep = lk.dirLast
  lk.dirLast = M.DIRBITS[d]
  local dir = D.doorTransition(game)
  lk.dirLast = keep
  if not dir then return nil end
  local x0, y0, x1, y1 = game.interior:area()
  local leaves = (dir == "up" and y0 == 0) or (dir == "down" and y1 == 512)
                 or (dir == "left" and x0 == 0) or (dir == "right" and x1 == 512)
  local sh = D.START_SHIFT[dir]
  lk.x, lk.y = lk.x + sh[1], lk.y + sh[2]
  game.hook114 = (game.hook114 or 0) + 1
  game.doorScroll = true
  game:startRoomScroll(dir, leaves)
  game.doorScroll = nil
  -- the transition ends the hookshot either way (Ancilla_TerminateSelectInteractives)
  for _, a in ipairs(game.anc or {}) do if a.kind == "hook" then a.gone = true end end
  game.hookUse = nil
  lk.doorway = 0
  return dir
end

-- the hook's own test: door attributes are walls for it (R14 >> 4)
function M.doorWall(game, at)
  if M.disabled or not game.interior or at == nil then return false end
  return require("src.zelda.alttp.Doors").DOOR[at] ~= nil
end

function M.install(G)
  if G.hook114Installed then return end
  G.hook114Installed = true
  -- Tools.hookTiles asks Hook100.stair for each probe indoors (while the hook flies out)
  local H100 = require("src.zelda.alttp.Hook100")
  local stair0 = H100.stair
  function H100.stair(game, at)
    if stair0(game, at) then return true end
    if M.doorWall(game, at) then
      game.hook114Doors = (game.hook114Doors or 0) + 1
      return true
    end
    return false
  end
  local if0 = G.itemFrame
  if not if0 then return end
  function G:itemFrame(inp, ...)
    local pulling = self.hookUse and self.state == "room" and self.interior and not self.roomScroll
    local h = pulling and liveHook(self)
    local wasPull = h and h.pull
    local r = if0(self, inp, ...)
    if not M.disabled and h and wasPull and h.pull and not h.gone and self.state == "room" and self.interior and not self.roomScroll then
      pcall(M.after, self, h)
    end
    return r
  end
end

function M.extract() return {} end

M.band = band
return M
