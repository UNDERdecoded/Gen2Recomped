-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE BATTLE CAMERA'S MODEL BOX FROM THE POSED VERTICES (round 39).
--
-- The game grows each battler's box from the vertices it draws (BattleCam36's
-- note); round 36 used the cached bind-pose box instead. For most models the
-- two agree, but a model whose bind space is not its standing pose (RAIKOU:
-- its DAT's rest pose is the faint's last frame, so its bind box lies on its
-- side) framed the shots wrong and put the eye inside the big legendaries.
-- Here the box is taken from the CPU-skinned vertices at the actor's current
-- clip frame (model space, before the actor's turn), every 4th vertex, when a
-- shot starts - not every frame.
--
-- RECONSTRUCTED: the sampling (when the box is grown); the formula is the
-- skinning the renderer uses (render/CmdlSkin).

local ffi = require("ffi")

local M = {}
M.stats = { boxes = 0, ms = 0 }
M.STEP = 4

function M.posedBox(a)
  local mesh = a and a.m and a.m.mesh
  local skin = mesh and mesh.skin
  if not (skin and skin.basePtr and skin.skinPtr and skin.skeleton) then return nil end
  local t0 = love and love.timer and love.timer.getTime() or os.clock()
  local sk = skin.skeleton
  sk:pose(a.clip, a.frame or 0)
  local pal = sk.pal
  local bf = ffi.cast("float*", skin.basePtr)
  local sp = skin.skinPtr
  local mn1, mn2, mn3, mx1, mx2, mx3 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
  for v = 0, skin.n - 1, M.STEP do
    local fo = v * 7
    local x, y, z = bf[fo], bf[fo + 1], bf[fo + 2]
    local so = v * 8
    local px, py, pz = 0, 0, 0
    for k = 0, 3 do
      local w = sp[so + 4 + k]
      if w > 0 then
        local b = sp[so + k] * 12
        local f = w / 255
        px = px + f * (pal[b + 1] * x + pal[b + 2] * y + pal[b + 3] * z + pal[b + 4])
        py = py + f * (pal[b + 5] * x + pal[b + 6] * y + pal[b + 7] * z + pal[b + 8])
        pz = pz + f * (pal[b + 9] * x + pal[b + 10] * y + pal[b + 11] * z + pal[b + 12])
      end
    end
    if px < mn1 then mn1 = px end; if px > mx1 then mx1 = px end
    if py < mn2 then mn2 = py end; if py > mx2 then mx2 = py end
    if pz < mn3 then mn3 = pz end; if pz > mx3 then mx3 = pz end
  end
  if mn1 > mx1 then return nil end
  M.stats.boxes = M.stats.boxes + 1
  M.stats.ms = ((love and love.timer and love.timer.getTime() or os.clock()) - t0) * 1000
  return { min = { mn1, mn2, mn3 }, max = { mx1, mx2, mx3 } }
end

-- wrap Cam36Battle.handler: the posed box replaces the bind-pose box
function M.install()
  local C = require("src.colosseum.battle.Cam36Battle")
  if C._box39 then return end
  C._box39 = true
  local orig = C.handler
  function C.handler(self, a, side, motionName)
    local h = orig(self, a, side, motionName)
    if h and not M.OFF then
      local ok, box = pcall(M.posedBox, a)
      if ok and box then h.box = box end
    end
    return h
  end
end

return M
