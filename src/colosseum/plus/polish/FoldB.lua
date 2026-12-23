-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH B round 2 (2026-12-22; coordinator: "the choir rooms' stretched rock shards"): the ocean rooms' rock (ocean/
-- OceanRock over light/LightCave's shell) throws two strips OUTWARD from every face run along the run's normals - the
-- CROWN over a tall face's top (70-160 u) and the ROCK CAP on the ground beyond a low run (260 u). Where a run bends
-- inward (a concave corner of the walk's outline: the cave's bays, the lake's coves) neighbouring normals converge and
-- cross well inside that depth, so the strips fold over each other and over the walk: long flat shards across the floor.
-- Per sample of a run's polyline (LightCave.sample's { x, z, nx, nz, s }), the outward reach is limited
--   * to 85 % of where its normal ray meets a neighbour's ray (samples within `win` either side) - no fold;
--   * for a cap on the ground, to stop 4 u short of the first walkable cell its ray reaches (ocean/OceanShape's grid) -
--     a cap never lays rock over a floor Wes walks on (another bay of the same cave).
-- The limit is stored on the sample (s.reach); OceanRock.capVerts / LightCave.shellVerts read it (one tagged line each).
-- Pure Lua.

local M = {}
M.OFF = false
M.WIN = 10
M.stats = { runs = 0, limited = 0 }

-- where two 2D rays a + t na and b + u nb meet (t, u) or nil
local function meet(ax, az, nax, naz, bx, bz, nbx, nbz)
  local den = nax * nbz - naz * nbx
  if math.abs(den) < 1e-6 then return nil end
  local dx, dz = bx - ax, bz - az
  local t = (dx * nbz - dz * nbx) / den
  local u = (dx * naz - dz * nax) / den
  return t, u
end
M.meet = meet

-- S = sampled polyline, depth = the strip's full reach; grid (optional) = OceanShape's raster (walk cells)
function M.limit(S, depth, grid, walkable)
  if M.OFF or type(S) ~= "table" then return S end
  M.stats.runs = M.stats.runs + 1
  local n = #S
  for i = 1, n do
    local s = S[i]
    local lim = depth
    for j = 1, n do -- (every sample of the run: a cove's far arm folds onto this one too)
      if j ~= i then
        local o = S[j]
        local t, u = meet(s[1], s[2], s[3], s[4], o[1], o[2], o[3], o[4])
        if t and u and t > 0.5 and u > 0.5 and t < lim / 0.85 then lim = math.min(lim, t * 0.85) end
      end
    end
    if grid and walkable then
      local c = grid.c or 8
      local d = c
      while d < lim do
        if walkable(grid, s[1] + s[3] * d, s[2] + s[4] * d) then lim = math.max(0, d - c * 0.5 - 4); break end
        d = d + c * 0.5
      end
    end
    if lim < depth - 1e-6 then M.stats.limited = M.stats.limited + 1 end
    s.reach = lim
  end
  return S
end

return M
