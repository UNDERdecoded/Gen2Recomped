-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH B (2026-12-21; user: "all water placed is animated"): the TIDE's water (puzzle/GymMech14 `tide`: the gym 4 /
-- waterworks / ice house water levels) was a still rectangle wearing Phenac's ripple texture with no motion. This builds
-- the same rectangle (the same side skirt under it, the same size and height) with the disc's own pool water through
-- plus/water/DiscWater: the material's two layers, additive, and its .cman tracks - it moves as Phenac's pools do.
-- One anchored line in GymMech14's waterModel swaps the mesh when this returns one (nil = the still skin stays).
-- Nothing from the disc is stored (DiscWater reads the player's cache by reference).

local M = {}
M.OFF = false
M.stats = { tides = 0, failed = 0 }

-- pure: the water quad's 12-number vertices (w x d at y, UV = world / tile)
function M.quadVerts(w, d, y, tile)
  local v = {}
  local c = { 230, 245, 255, 255 }
  local function put(x, z)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = x / tile, z / tile
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = c[1], c[2], c[3], c[4]
    v[i + 10], v[i + 11], v[i + 12] = 0, 1, 0
  end
  local x0, x1, z0, z1 = -w / 2, w / 2, -d / 2, d / 2
  put(x0, z1); put(x1, z1); put(x1, z0)
  put(x0, z1); put(x1, z0); put(x0, z0)
  return v
end

-- field, B = the tide's skirt buffer (HmModels.buf), w / d = the water's size -> an animated CmdlMesh or nil, why
function M.tide(field, B, w, d)
  if M.OFF then return nil, "off" end
  local DW = require("src.colosseum.plus.water.DiscWater")
  local spec = DW.SPECS.pool
  local cm, why = DW.build(field, {
    { verts = B.v, translucent = true },
    { verts = M.quadVerts(w, d, 0.2, spec.tile), water = "pool" },
  })
  if cm then M.stats.tides = M.stats.tides + 1 else M.stats.failed = M.stats.failed + 1 end
  return cm, why
end

return M
