-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap3 (CPLUS-MAPS-3, 2026-12-29; user: "double check each map looks well fitting its theme"): THE CAMERA STAYS IN THE MAP.
--
-- Every + room enters from the camera's side: Wes stands 20 - 40 u from the south edge and a third of the first picture
-- was what lies past it (a plain of the clear colour under the salvage canyons, a black band under the glass halls and
-- the old quarry). The disc's cameras stop at a room's end and let Wes walk toward the edge of the picture. The same
-- here: near the south, west and east ends of a room the point the camera follows stops, and what is gained is more of
-- the room itself. At most M.SHIFT of the visible ground, so Wes stays well inside the picture (and above a message box).
-- Only for the ordinary view (camera from the south, no scene camera, not on a road): numbers only, nothing drawn, no
-- table made per frame. M.ON = false: as before.

local M = {}
M.ON = true
M.PAST = 26     -- u of ground past the south edge that may show (the lip, a porch, a stair)
M.SIDE = 40     -- u past the west / east walls
M.SHIFT = 0.44  -- of the ground between Wes and the picture's lower edge
M.SIDE_SHIFT = 0.3
M.stats = { held = 0 }
-- rooms where the held camera drew more than before (kit cplus/maps3 out/ce1 + ce2, every + room measured off / on): left as they were
M.SKIP = {} -- (cpmap5: e9_shift is held again: its rock leans in over the side walks and filled the whole picture there)
for w in ([[aerie2_deck aerie2_lab_hall aerie2_lab_main aerie_core aerie_hall aerie_lab aerie_quarters choir_cave cinder_core desert_ruin
  e13_deck e13_engine e13_hold e13_keepers e13_vault e17_core e17_intake e4_flats e4_rim e6_camp e6_cave e8_basin es_steppe gem_altar
  gym5_ember i1_camp i4_echo i4_roots i5_vista i7_shed lq03_b4 lq04_core lq04_lab lq04_rig lq04_sluices lq05_ballast lq05_cage lq05_shelf
  lq05_spine lq05_trench lq09_dock lq09_gale lq09_root lq09_veil lq11_floor lq12_chamber lq12_lasers lq12_upper lq12_vault lq14_lab0
  mere_shrine oasis_r2 r3_rh_kiln r8_culvert relic_circle rl_ashen rl_stormplain sq56_wash tidewrack_atoll tidewrack_cave vr_exit vr_spring
  vr_sunken whirl_grotto e17_pumps]]):gmatch("%S+") do M.SKIP["plus:" .. w] = true end
local sin, cos, tan, min, max, abs, rad = math.sin, math.cos, math.tan, math.min, math.max, math.abs, math.rad

-- how far the ground runs from the followed point to the picture's lower edge (u)
function M.reach(dist, pitch, fov)
  local a = pitch + rad(fov or 45) / 2
  if a >= 1.5 then return dist * cos(pitch) end
  return max(0, dist * cos(pitch) - dist * sin(pitch) / tan(a))
end

-- pure: the shifted target for a room's rectangle
function M.shift(g, dist, pitch, yaw, fov, aspect, x, z)
  local face = cos(yaw or 0)
  if face < 0.86 or pitch > 1.3 or pitch < 0.2 then return x, z end
  local k = min(1, (face - 0.86) / 0.1) -- (eases out as the player turns the view)
  local south = M.reach(dist, pitch, fov)
  local over = z + south - (g.z1 + M.PAST)
  if over > 0 then z = z - min(over, south * M.SHIFT) * k end
  local half = dist * tan(rad(fov or 45) / 2) * (aspect or 1.78)
  local w, e = x - half - (g.x0 - M.SIDE), (g.x1 + M.SIDE) - (x + half) -- (negative = that much past the wall)
  if w < 0 and e > 0 then x = x + min(-w, e, half * M.SIDE_SHIFT) * k
  elseif e < 0 and w > 0 then x = x - min(-e, w, half * M.SIDE_SHIFT) * k end
  return x, z
end

local function groundOf(f)
  local r = f.rec and f.rec.plusRoom
  if type(r) ~= "table" then return nil end
  if r._camEdge3 == nil then
    local g = r.ground
    r._camEdge3 = type(g) == "table" and g.z1 and g.x0 and g.x1 and not tostring(r.id):find("^plus:road_") and not M.SKIP[r.id] and g or false
  end
  return r._camEdge3 or nil
end

-- the field's follow target (Field.lua's update, just before it eases)
function M.hold(f, x, z)
  if not M.ON then return x, z end
  local g = groundOf(f)
  if not g then f._camEdge3 = nil; return x, z end
  local asp = M.aspect
  if not asp and love and love.graphics then local w, h = love.graphics.getDimensions(); asp = w / max(1, h) end
  local nx, nz = M.shift(g, f.camDistEff or f.camDist or 95, f.camPitch or 0.5, f.camYaw, f.camFov, asp, x, z)
  local c = f.camTarget
  if f._camEdge3 ~= g then -- a new room: the first picture is already framed (no slide as the screen clears)
    f._camEdge3 = g
    if c then c[1], c[3] = nx, nz end
  end
  if nz ~= z or nx ~= x then M.stats.held = M.stats.held + 1 end
  return nx, nz
end

return M
