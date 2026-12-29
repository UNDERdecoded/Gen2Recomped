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
      if M.DOME then M.measureDome(p, get, step, last) end -- sky1
    end
  end
end

-- sky1 (SKY-SCREENDOOR-1, user 2026-12-28: "Skyboxes with the graphical improvements on look like they have a screen
-- door effect"): XD's M5_out sky is a DOME (a hemisphere over the room: 432 indices, reach 3,165). Its vertices' MEAN
-- centre sits high inside the cap, next to the apex (nearest vertex 425 = 0.13 x reach), so the shell test above called
-- it "not sky": NEXT-GEN lit it per pixel and built run-time surface maps (relief / parallax / AO) from the sky picture's
-- texels - a fine regular grid over the whole sky (the screen door), darker than the game's sky. The dome is a shallow
-- spherical CAP (rim 6,000 wide at y 0, apex 1,323 up): the sphere through rim and apex (R = (a^2 + h^2) / 2h = 4,063,
-- centre 2,740 below the ground) holds every vertex at R - a shell round the eye, which is inside that sphere.
-- Kept to big caps that open downward and whose samples all lie on that sphere (a ground / water plane, a hill or a
-- building does not), so floors stay lit. M.DOME = false = the old test only.
M.DOME = true
M.DOME_MIN = 1200   -- the smallest cap sphere of a sky (XD / Colosseum outdoor skies: 1,695 .. 13,534; rooms are smaller)
M.DOME_TALL = 0.1   -- the cap's height / its larger horizontal size at least (a hemisphere 0.5; M5_out 0.22; a plane 0)
M.DOME_TOL = 0.15   -- a sample may lie this share of the cap's height INSIDE the rim-apex sphere ...
M.DOME_BULGE = 0.45 -- ... or this much OUTSIDE it (M5_out's dome is flatter than a sphere cap: 0 .. 0.28 outside);
                    -- M.DOME_SHARE of the samples must (flat / sloped terrain lies inside, a box's corners far outside)
M.DOME_SHARE = 0.9
function M.measureDome(p, get, step, last)
  local x0, y0, z0, x1, y1, z1 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
  for k = (p.first or 1) - 1, last, step do
    local x, y, z = get(k)
    if x then
      if x < x0 then x0 = x end; if x > x1 then x1 = x end
      if y < y0 then y0 = y end; if y > y1 then y1 = y end
      if z < z0 then z0 = z end; if z > z1 then z1 = z end
    end
  end
  p.dome1 = nil
  if x1 < x0 then return end
  if M.DEBUG then p.bb1 = { x0, y0, z0, x1, y1, z1 } end -- (harness logs only)
  local wide = math.max(x1 - x0, z1 - z0)
  local h = y1 - y0
  if wide <= 0 or h <= 0 or h < M.DOME_TALL * wide then return end
  local a = wide / 2
  local R = (a * a + h * h) / (2 * h)
  if R < M.DOME_MIN then return end
  local cx, cy, cz = (x0 + x1) / 2, y1 - R, (z0 + z1) / 2
  local n, on = 0, 0
  for k = (p.first or 1) - 1, last, step do
    local x, y, z = get(k)
    if x then
      n = n + 1
      local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2 + (z - cz) ^ 2)
      local dev = (d - R) / h -- (in cap heights: a flat patch is up to 1 INSIDE at its middle)
      if dev >= -M.DOME_TOL and dev <= M.DOME_BULGE then on = on + 1 end
      if M.DEBUG then p._dev = p._dev or {}; p._dev[#p._dev + 1] = dev end
    end
  end
  if M.DEBUG and p._dev then table.sort(p._dev); local q = p._dev; p.domeDbg = ("R %.0f h %.0f on %d/%d dev/h min %.2f p10 %.2f p50 %.2f p90 %.2f max %.2f"):format(R, h, on, n, q[1], q[math.max(1, math.floor(#q * 0.1))], q[math.max(1, math.floor(#q * 0.5))], q[math.max(1, math.floor(#q * 0.9))], q[#q]); p._dev = nil end -- (harness logs only)
  if n >= 8 and on >= M.DOME_SHARE * n then p.dome1 = { cx, cy, cz, R, y1, h } end -- (sphere centre, radius, apex y, cap height)
end

-- sky1 (pure): does a measured cap { cx, cy, cz, R, apexY } hold the eye - inside its sphere AND well under its apex (a sky
-- is far over the camera; a terrain patch the camera looks down on never is)
M.DOME_ABOVE = 0.5 -- the apex at least this x the cap's height above the eye
function M.domeHolds(d1, eye)
  local dx, dy, dz = eye[1] - d1[1], eye[2] - d1[2], eye[3] - d1[3]
  if dx * dx + dy * dy + dz * dz >= d1[4] * d1[4] then return false end
  return (d1[5] or -math.huge) - eye[2] >= M.DOME_ABOVE * (d1[6] or 0)
end

-- (pure) a sky / backdrop part for this eye: a shell round the eye
function M.isSky(p, eye)
  if not M.ON or not (p and p.c23 and p.extent and p.near23 and eye) then return false end
  local d1 = M.DOME and p.dome1 -- sky1: a sky cap round the eye (M.measureDome)
  if d1 and M.domeHolds(d1, eye) then return true end
  if p.extent < M.MIN_EXTENT or p.near23 < M.SHELL * p.extent then return false end
  local c = p.c23
  local dx, dy, dz = eye[1] - c[1], eye[2] - c[2], eye[3] - c[3]
  return dx * dx + dy * dy + dz * dz < p.extent * p.extent
end

return M
