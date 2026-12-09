-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 116: THE SOMARIA BLOCK DURING A HURRICANE SPIN.
--
--   SomariaBlock_HandlePlayerInteraction (0x0811E908) reads its pad from the
--   held keys +0x545 (literal of 0x0811E914) -- unless +0x17A8 (literal of
--   0x0811E91A, the Hurricane Spin's flag, Hurricane115) is set: then from
--   +0x1727 (literal of 0x0811E924), link_direction, which the repeats' walk
--   sets from the held d-pad or keeps (Hurricane115.steer's vdir). So a
--   block in the hurricane's walk is pushed the way Link spins along, d-pad
--   or not; while the first spin stands still (no walk yet) the pad is
--   the last direction (0 at first: no push).
--
-- OURS: link_direction outside the walk is 0 here (the cartridge keeps the
-- byte from Link's last walk; nothing reads it then but this).

local bit = require("bit")
local band = bit.band

local M = { NAME = "somaria116" }
M.LIT = { keys = 0x0811E914, flag = 0x0811E91A, dir = 0x0811E924 }

function M.extract(rom, R, check)
  if not rom then return {} end
  local lit = require("src.zelda.alttp.Ambient113").lit
  local k, f, d = lit(rom, M.LIT.keys), lit(rom, M.LIT.flag), lit(rom, M.LIT.dir)
  -- the test between: ldrb r0, [r0]; cmp r0, #0; beq over the dir load
  local ok = k == 0x545 and f == 0x17A8 and d == 0x1727 and rom:u16(0x0811E920 - 0x08000000) == 0x2800
             and band(rom:u16(0x0811E922 - 0x08000000), 0xFF00) == 0xD000
  check(ok, "somaria116: the block's pad under the hurricane (literals, the test)")
  if not ok then return {} end
  return { keys = k, flag = f, dir = d }
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.dir and t
end
M.T = T

-- the pad the block reads: nil = the held keys (Somaria82's own)
function M.pad(game)
  if M.disabled or not T(game) then return nil end
  local h = game.hur115
  if not h or (h.flag or 0) == 0 then return nil end
  game.somariaHurPads116 = (game.somariaHurPads116 or 0) + 1
  return h.vdir or 0
end

function M.install(G)
  if G.somaria116Installed then return end
  G.somaria116Installed = true
  require("src.zelda.alttp.Somaria82").padHook = M.pad
end

return M
