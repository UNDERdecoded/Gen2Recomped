-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- Round 106: VAATI3_BACKGROUND_MANAGER ($2F), the scrolling BG3 behind Vaati's Wrath (was SIMPLIFIED: not drawn).
--
-- CARTRIDGE BEHAVIOUR (src/manager/vaati3BackgroundManager.c):
--   * action 0: ENT_PERSIST, PRIO_PLAYER_EVENT, RegisterTransitionHandler(OnEnterRoom) (or deleted when a handler is
--     already registered).
--   * OnEnterRoom: LoadGfxGroup($4C) -- one entry, the BG3 screen map at VRAM $F000 (the characters at $4000 are the
--     room tileset's) -- bg3.control $1E07, BG3 on, xOffset = scroll_x + bg3OffsetX.HI, yOffset = scroll_y +
--     bg3OffsetY.HI.
--   * every frame after: bg3OffsetX.WORD -= $4000, bg3OffsetY.WORD -= $2000 (a quarter / an eighth of a pixel), the
--     offsets as above (the picture drifts up-left against the camera).
-- The picture is built by Bg3.build from the import (the room's tileset + gfx group $4C); nothing is shipped.
local M = {}

M.ID, M.GROUP = 0x2F, 0x4C
M.KIND = "v3bg106"
M.STEP_X, M.STEP_Y = 0x4000, 0x2000

local function hi(word) -- (s16) WORD >> 16
  local v = math.floor(word / 65536) % 65536
  if v >= 32768 then v = v - 65536 end
  return v
end
M.hi = hi

function M.offsets(r, b, camX, camY)
  return r.x + camX + hi(b.wx), r.y + camY + hi(b.wy)
end

-- the room's BG3 (OnEnterRoom); returns the bg3 record or nil
function M.setup(f)
  local r = f and f.room
  if not r then return nil end
  if r.bg3 and r.bg3.kind == M.KIND then return r.bg3 end
  local ok, img = pcall(require("src.zelda.tmc.Bg3").build, r, 0, 0, M.GROUP)
  if not ok or not img then
    if not ok and f.game and f.game.log then pcall(f.game.log, f.game, "v3bg106: " .. tostring(img)) end
    return nil
  end
  local b = { img = img, kind = M.KIND, type = 0, off = 0, wx = 0, wy = 0, offsetsFn = M.offsets }
  r.bg3 = b
  return b
end

-- one frame of Vaati3BackgroundManager_Main (action 1)
function M.step(b)
  b.wx = (b.wx - M.STEP_X) % 0x100000000
  b.wy = (b.wy - M.STEP_Y) % 0x100000000
end

-- the manager from the room's list (BossVaati3.spawnManager)
function M.spawn(d, m)
  local f = d.field
  local b = M.setup(f)
  if not b then return true end
  local room = f.room
  return require("src.zelda.tmc.R26").ticker(d, function()
    if f.room == room and room.bg3 == b then M.step(b) end
  end, { id = M.ID }) and true
end

return M
