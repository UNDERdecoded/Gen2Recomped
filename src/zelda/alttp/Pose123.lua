-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 123: LINK HOLDS A GIFT UP (link_pose_for_item).
--
-- Link_ReceiveItem (0x080A1588) keeps the item in +0x175D and, when the
-- receipt method (+0x1776) is 0 (a person's gift, `cmp r0, #0` 0x080A15C8)
-- or 3 (a falling prize, `cmp r0, #3` 0x080A15CC) -- not a chest (1) nor a
-- floor item (2) --, sets the pose byte +0x175F (its literal at 0x080A160E)
-- = `movs r1, #1` (0x080A1612), = `movs r0, #2` (0x080A1620) for item `cmp
-- r5, #n` (0x080A161C, the crystal). The receipt ancilla clears it when it
-- ends (0x081184F2: +0x175D = 0 and `adds r3, #2` -> +0x175F = 0), i.e. after
-- the item's message closed. While it is set, LinkOam_Main (pose selection,
-- the literal of 0x080A4280) draws row `movs r5, #n2` (0x080A4290) for 2
-- (`cmp r1, #2` 0x080A4292), else row `movs r5, #n1` (0x080A4298), at step 0
-- (+0x964 = 0) -- passed straight to the pose table (0x080A46DC), the same
-- rows the port's Weapon.lua indexes.
-- All read at import (data.t.pose123) and checked.
-- The port drew Link standing (or walking still) while he held a gift up.
-- Now while a person's / a prize's receipt holds (Gift121's held receipt, the
-- port's holdItem) Link's pose is that row; a chest's receipt keeps his
-- normal pose, as the cartridge.

local bit = require("bit")
local band = bit.band

local M = { NAME = "pose123" }

M.FIELD = 0x175F
M.SITES = {
  method0 = 0x080A15C8, method3 = 0x080A15CC, rcvLit = 0x080A160E, pose1 = 0x080A1612, bigCmp = 0x080A161C, pose2 = 0x080A1620,
  endLit = 0x081184F2, endAdd = 0x081184F8,
  oamLit = 0x080A4280, row2 = 0x080A4290, cmp2 = 0x080A4292, row1 = 0x080A4298,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    m0 = imm8(rom, S.method0, 0xF800, 0x2800), m3 = imm8(rom, S.method3, 0xF800, 0x2800),
    v1 = imm8(rom, S.pose1, 0xF800, 0x2000), v2 = imm8(rom, S.pose2, 0xF800, 0x2000),
    big = imm8(rom, S.bigCmp, 0xF800, 0x2800),
    row1 = imm8(rom, S.row1, 0xF800, 0x2000), row2 = imm8(rom, S.row2, 0xF800, 0x2000),
    cmp2 = imm8(rom, S.cmp2, 0xF800, 0x2800),
  }
  local base = lit(rom, S.endLit)
  local ok = t.m0 and t.m3 and t.v1 and t.v2 and t.big and t.row1 and t.row2 and t.cmp2 == t.v2 and t.v1 ~= t.v2
    and lit(rom, S.rcvLit) == M.FIELD and lit(rom, S.oamLit) == M.FIELD
    and base and imm8(rom, S.endAdd, 0xFF00, 0x3300) and base + imm8(rom, S.endAdd, 0xFF00, 0x3300) == M.FIELD
    and t.row1 < 40 and t.row2 < 40
  if not ok then check(false, "pose123: link_pose_for_item") return {} end
  check(true, "pose123: link_pose_for_item")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.row1 and t
end
M.T = T

-- the item held up now (a person's gift / a prize), else nil
function M.heldItem(game)
  local r = game.receipt
  if r and r.gift121 then return r.item end
  local h = game.holdItem
  if h and h.item then return h.item end
  return nil
end

-- the pose row while an item is held up (nil: none)
function M.row(game)
  local t = T(game)
  if M.disabled or not t then return nil end
  local it = M.heldItem(game)
  if not it then return nil end
  if (game.grovePose or 0) > 0 or game.bird34Pose then return nil end
  return (it == t.big) and t.row2 or t.row1
end

function M.install(G)
  if G.pose123Installed then return end
  G.pose123Installed = true
  local pose0 = G.linkPose
  function G:linkPose()
    local r = M.row(self)
    if r then
      self.poseFrames123 = (self.poseFrames123 or 0) + 1
      return r, 0
    end
    return pose0(self)
  end
end

return M
