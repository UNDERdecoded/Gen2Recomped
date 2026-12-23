-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE SKY ALWAYS BEHIND, NEVER BLACK (XD round 23, user bug: "when adjusting the camera ... the skybox will go black
-- or will sit in front of some 3D models in the foreground; on the boat during battles and outside the starting lab").
-- No disc data here. Shared by Colosseum, COLOSSEUM+ and XD (the same runtime).
--
-- TWO CAUSES, both seen at SPEED 1 (kit xd/xd23):
--   1. BLACK: models/SkyFar moved every far plane to a FIXED 16,000. XD's ship-deck battle stage (D3_ship_deck_bf)
--      has its sky farther out: from most camera angles the dome's far side lay past 16,000, was clipped, and the
--      clear colour (black: models/ClearColour) showed as a black wedge in the sky; a far plane of 400,000 showed the
--      whole sky. Now the far plane holds the scene's own BOUNDS (the model header's full bmin / bmax, not the
--      import's 2..98 percentile room bounds): far = max(SkyFar.FAR, 2 x the half diagonal + MARGIN) - any eye
--      inside or near the bounds sees every vertex (M.farFor).
--   2. IN FRONT: translucent parts are drawn back to front by the view depth of their CENTROID (CmdlMesh). A sky /
--      backdrop ring round the room (M5_out's mountain panorama, centroid near the room's middle) sorted as NEAR, so
--      it was drawn after - and over - the tree cards and other XLU parts beyond it (they write no depth). The game
--      draws the backdrop first (its DObj order). Now a translucent part whose bounding sphere (centroid + the
--      farthest sampled vertex, CmdlMesh._centroids) holds the eye SURROUNDS the camera: it sorts as the farthest
--      (M.surrounds) - drawn before every other translucent part, its own depth test unchanged.
-- M.ON = false restores both old behaviours (comparisons).

local M = {}
M.ON = true
M.MARGIN = 2000
M.FAR_CAP = 2000000
M.stats = { far = 0, surround = 0 }

-- (pure) the far plane that holds a model's bounds from any eye inside / near them
function M.farFor(info, base)
  base = base or 16000
  if not M.ON or type(info) ~= "table" or not (info.bmin and info.bmax) then return base end
  local dx, dy, dz = info.bmax[1] - info.bmin[1], info.bmax[2] - info.bmin[2], info.bmax[3] - info.bmin[3]
  local diag = math.sqrt(dx * dx + dy * dy + dz * dz)
  if diag ~= diag or diag <= 0 then return base end
  return math.min(M.FAR_CAP, math.max(base, diag + M.MARGIN))
end

-- (pure) the eye of a rigid row-major view matrix
function M.eye(view)
  if type(view) ~= "table" then return nil end
  local tx, ty, tz = view[4], view[8], view[12]
  return { -(view[1] * tx + view[5] * ty + view[9] * tz), -(view[2] * tx + view[6] * ty + view[10] * tz), -(view[3] * tx + view[7] * ty + view[11] * tz) }
end

-- (pure) does a part's bounding sphere hold the eye?
function M.surrounds(p, eye)
  if not M.ON or not (p and (p.c23 or p.centroid) and p.extent and eye) then return false end
  local c = p.c23 or p.centroid
  local dx, dy, dz = eye[1] - c[1], eye[2] - c[2], eye[3] - c[3]
  return dx * dx + dy * dy + dz * dz < p.extent * p.extent
end

-- every part's sampled centre (p.c23), reach (p.extent) and nearest vertex (p.near23) from that centre; get(k) = the
-- k-th index's vertex x, y, z (0-based index position) or nil. A SHELL (a dome / panorama ring: every vertex far from
-- the middle) has near23 >= SHELL x extent; a floor or a cluster of trees has vertices near its middle.
M.SHELL = 0.3
M.MIN_EXTENT = 40
function M.measure(parts, get)
  for _, p in ipairs(parts or {}) do
    local step = math.max(1, math.floor((p.count or 0) / 96))
    local sx, sy, sz, n = 0, 0, 0, 0
    local last = (p.first or 1) - 2 + (p.count or 0)
    for k = (p.first or 1) - 1, last, step do
      local x, y, z = get(k)
      if x then sx, sy, sz, n = sx + x, sy + y, sz + z, n + 1 end
    end
    if n > 0 then
      local cx, cy, cz = sx / n, sy / n, sz / n
      local e2, m2 = 0, math.huge
      for k = (p.first or 1) - 1, last, step do
        local x, y, z = get(k)
        if x then
          local d2 = (x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2
          if d2 > e2 then e2 = d2 end
          if d2 < m2 then m2 = d2 end
        end
      end
      p.c23, p.extent, p.near23 = { cx, cy, cz }, math.sqrt(e2), math.sqrt(m2)
    end
  end
end

-- (pure) a sky / backdrop part for this eye: a shell round the eye
function M.isSky(p, eye)
  if not M.ON or not (p and p.c23 and p.extent and p.near23 and eye) then return false end
  if p.extent < M.MIN_EXTENT or p.near23 < M.SHELL * p.extent then return false end
  local c = p.c23
  local dx, dy, dz = eye[1] - c[1], eye[2] - c[2], eye[3] - c[3]
  return dx * dx + dy * dy + dz * dz < p.extent * p.extent
end

return M
