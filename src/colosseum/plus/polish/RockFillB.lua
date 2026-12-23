-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH B round 2 (2026-12-22; coordinator: "the choir rooms' stretched rock shards"): in the ocean rooms (ocean/
-- OceanShape + OceanRock) the room's own flat floor runs under the whole ground, and the rock between the walks is only
-- COVERED by strips thrown out from each face run (the crowns, the rock caps). Where a run bends outward the strips fan
-- apart and the floor shows between them as long pale wedges ("shards") - and where it bends inward they fold (polish/
-- FoldB). This lays a ROCK FILL under the strips: every raster cell that is rock (no walk tier), at least one cell clear
-- of any walk cell (the face shells stand on the outline), gets a dark rock quad just above the floor (row runs of up to
-- three cells, the crown's picture, its UVs folded as LightCave's). The floor never shows through the rock again.
-- One anchored line in OceanRock.extend appends it. Pure Lua (vertices: 12 numbers - x, y, z, u, v, r, g, b, a, n).

local M = {}
M.OFF = false
M.Y = 0.35         -- over the room's floor (0), under every cap (foot + 0.6)
M.RUN = 3          -- cells per quad at most
M.stats = { builds = 0, quads = 0 }

-- is cell (i, j) rock with no walk cell within `pad` cells
function M.deep(grid, i, j, pad)
  local H = grid.H
  if H[i] == nil or H[i][j] ~= nil then return false end
  for di = -pad, pad do
    for dj = -pad, pad do
      local col = H[i + di]
      if col and col[j + dj] ~= nil then return false end
    end
  end
  return true
end

function M.verts(grid, rect, tile, dark, pad)
  if M.OFF or type(grid) ~= "table" or not grid.H or type(rect) ~= "table" then return nil end
  local LC = require("src.colosseum.plus.light.LightCave")
  local v = {}
  local c, x0, z0 = grid.c, grid.x0, grid.z0
  tile = tile or 60
  pad = pad or 1
  local k = math.floor(math.min(255, (dark or 70) * 0.9))
  local function put(x, z)
    local u, vv = LC.uvOf(rect, x / tile, z / tile)
    v[#v + 1] = x; v[#v + 1] = M.Y; v[#v + 1] = z; v[#v + 1] = u; v[#v + 1] = vv
    v[#v + 1] = k; v[#v + 1] = k; v[#v + 1] = math.min(255, k + 6); v[#v + 1] = 255
    v[#v + 1] = 0; v[#v + 1] = 1; v[#v + 1] = 0
  end
  for j = 1, grid.nz do
    local i = 1
    while i <= grid.nx do
      if M.deep(grid, i, j, pad) then
        local i1 = i
        while i1 + 1 <= grid.nx and i1 - i + 1 < M.RUN and M.deep(grid, i1 + 1, j, pad) do i1 = i1 + 1 end
        local ax, bx = x0 + (i - 1) * c, x0 + i1 * c
        local az, bz = z0 + (j - 1) * c, z0 + j * c
        put(ax, bz); put(bx, bz); put(bx, az)
        put(ax, bz); put(bx, az); put(ax, az)
        M.stats.quads = M.stats.quads + 1
        i = i1 + 1
      else
        i = i + 1
      end
    end
  end
  M.stats.builds = M.stats.builds + 1
  return v
end

return M
