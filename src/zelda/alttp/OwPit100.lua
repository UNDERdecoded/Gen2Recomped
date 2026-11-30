-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 100: an overworld pit takes Link the way it does indoors.
--
-- The cartridge's Link runs the same state machine outdoors: LinkState_Default
-- moves him and Player_TileDetectNearby (0x0809EDA4) notes the pit tiles
-- (TileBehavior_Pit, attribute 0x20) under his four points (Tables74's
-- points: bits 8 / 4 / 2 / 1), which hands him to the pit state; on the next
-- frame that state reads the four points again: all four on a pit (0x0F)
-- start the fall, some of them pull him towards it (kFallHolePitDirs /
-- kFallHoleDirs2, RomTables d26.fallPit / fallDirs2 -- Dungeons26.pitCheck
-- and Pit81 are the indoor copy). The port's overworld (Escape.lua) took the
-- fall from ONE point (x + 8, y + 16): the bird's landing spot on the
-- pyramid (the GBA's bird spot 9) has that point on the new hole's rim
-- while his other points are on the ledge, and Link fell the moment the
-- bird let him go. Here the single-point test only fires when the four
-- points agree (the fall itself, Hole60's key, stays Escape.lua's), and a
-- partial pit pulls him one pixel a frame towards it. No ROM reads.

local bit = require("bit")
local band, bor, rshift = bit.band, bit.bor, bit.rshift

local M = { NAME = "owpit100" }

function M.extract(rom, R, check) return {} end

-- the four points' pit bits (8 x0 y0, 4 x1 y0, 2 x0 y1, 1 x1 y1)
function M.bits(game, x, y)
  local P = require("src.zelda.alttp.Tables74").get("points")
  if not (P and P[4]) then return nil end
  local w = game.link.world
  local b = 0
  for i = 1, 4 do
    if game.ow:attrAt(w, x + P[i][1], y + P[i][2]) == 0x20 then b = bor(b, bit.lshift(1, 4 - i)) end
  end
  return b
end

-- the pull towards the pit (kFallHolePitDirs / kFallHoleDirs2): dx, dy
function M.pull(bits)
  local RT = require("src.zelda.alttp.RomTables")
  local FP, FD = RT.get("d26.fallPit"), RT.get("d26.fallDirs2")
  if not (FP and FD) then return 0, 0 end
  local i
  for j = 3, 0, -1 do if bits == FP[j] then i = j + 4 end end
  if not i then
    i = 3
    local p = bits
    while p ~= 0 and band(p, 1) == 0 do i = i - 1; p = rshift(p, 1) end
  end
  local d = FD[i] or 0
  local dx = (band(d, 1) ~= 0 and 1 or 0) - (band(d, 2) ~= 0 and 1 or 0)
  local dy = (band(d, 4) ~= 0 and 1 or 0) - (band(d, 8) ~= 0 and 1 or 0)
  return dx, dy
end

function M.install(G)
  if G.owpit100Installed then return end
  G.owpit100Installed = true
  local O = require("src.zelda.alttp.Overworld")
  local at0 = O.attrAt
  function O:attrAt(world, x, y)
    local m = self.pitMask100
    if m and x == m[1] and y == m[2] then return 0 end
    return at0(self, world, x, y)
  end
  local esc0 = G.escapeOwFrame
  function G:escapeOwFrame(inp)
    local lk = self.link
    if not (lk and self.ow and self.state == "play" and not self.interior and (lk.z or 0) == 0 and not lk.hop) then
      return esc0(self, inp)
    end
    if self.bird34 and self.bird34.step ~= 0 then
      -- the bird has him (Link is in the air: no tile detection)
      self.owPitState100 = nil
      self.ow.pitMask100 = { lk.x + 8, lk.y + 16 }
      local ok, r = pcall(esc0, self, inp)
      if self.ow then self.ow.pitMask100 = nil end
      if not ok then error(r, 0) end
      return r
    end
    local bits = M.bits(self, lk.x, lk.y)
    if bits == nil then return esc0(self, inp) end
    local mask = nil
    if bits == 0 then
      self.owPitState100 = nil
    elseif not self.owPitState100 then
      -- the first frame: into the pit state only
      self.owPitState100 = true
      self.owPitEntries100 = (self.owPitEntries100 or 0) + 1
      if bits == 0x0F then mask = true end
    elseif bits ~= 0x0F then
      local dx, dy = M.pull(bits)
      lk.x, lk.y = lk.x + dx, lk.y + dy
      self.owPitPulls100 = (self.owPitPulls100 or 0) + 1
      mask = true
    end
    if bits ~= 0x0F then mask = true end
    if mask then self.ow.pitMask100 = { lk.x + 8, lk.y + 16 } end
    local ok, r = pcall(esc0, self, inp)
    if self.ow then self.ow.pitMask100 = nil end
    if not ok then error(r, 0) end
    return r
  end
end

return M
