-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ZFIGHT round 1: DEPTH RANKS for the assembled rooms' layers (user 2026-12-19: flickering textures in the
-- + areas).
--
-- An assembled + room is ONE dressed mesh (hm/HmDress.mesh) built in layers: the base floor and walls, then the trims /
-- bands / plates, then every polish layer laid ON them (rock skins over the flat walls - polish/PolishTerrain -, the
-- halls' bands and panels - PolishHall -, the sculpted rock and its covers, the relief's patches, the ocean tiers' caps,
-- the doorway trims). Where a layer lies exactly on the one under it (the rock skin's tucked ends ON the wall, a band ON
-- the wall face, a cover ON the rock) the depth test cannot order the two and the winner changes per pixel and per
-- frame: the flicker. LÖVE has no polygon offset, so the room's mesh parts get a RANK and render/CmdlMesh pulls each
-- part's depth toward the camera by rank x M.UNIT (a constant in NDC, so like glPolygonOffset's units: an exact tie is
-- always won by the upper layer, from near and far). Vanilla models never get a rank (0 = the unchanged draw).
--   rank 0  floor, wall                                   (the base)
--   rank 1  band, trim, plate                             (the base's own dressing)
--   rank 2  every other opaque layer                      (polish / legends / town / ocean layers; + M.SUB per layer in
--                                                         build order: a later layer lies over an earlier one)
--   rank 3  translucent layers                            (patches, covers, foam, soft shade)
--   rank 3  a flat library piece (assets/Pieces: height under M.FLAT u - a rug, a mat, a grate, a stain): over the floor
-- One NDC unit step = 2e-6 (~16 depth steps of a 24-bit buffer): at 80 u from the camera that is ~0.003 u, at 300 u
-- ~0.05 u, at 1000 u ~0.5 u (near = 2) - far below anything one can see past, well above the ties' rounding.

local M = {}
M.UNIT = 2e-6
M.SUB = 0.125      -- each later layer of the same class a little higher still (2.5e-7 NDC = 2 depth steps): two polish
M.MAX_SUB = 400    -- layers (two ocean tiers' caps, a hall's band and its plate) tie no more either; the build order wins
                   -- (Hollowmere has 179 layers: its last sits ~1 u nearer at 300 u from the camera, ~0.25 u at 150 u)
M.FLAT = 1.5
M.BASE = { floor = 0, wall = 0, band = 1, trim = 1, plate = 1 }
M.stats = { meshes = 0, parts = 0, ranked = 0, misses = 0, pieces = 0 }

-- the ranks of a dressed room's parts, in build order: the class rank + M.SUB x the part's place among the layers
-- above the base (so a later layer always lies over an earlier one)
function M.ranks(parts)
  local out, k = {}, 0
  for i, p in ipairs(parts or {}) do
    local r = M.rankOf(p)
    if r >= 2 then r = r + M.SUB * math.min(k, M.MAX_SUB); k = k + 1 end
    out[i] = r
  end
  return out
end

function M.rankOf(part)
  if type(part) ~= "table" then return 0 end
  if part.zRank then return part.zRank end
  local r = M.BASE[part.surface or ""]
  if r then return r end
  if part.translucent then return 3 end
  return 2
end

-- cm = the CmdlMesh made from parts (HmDress.mesh: one material per input part, in order). Its parts are sorted
-- (opaque first, then by first index); they are matched back to the inputs by their order of `first` and their index
-- counts. -> how many parts got a rank
function M.apply(cm, parts)
  if not (cm and cm.parts and parts) then return 0 end
  M.stats.meshes = M.stats.meshes + 1
  local ins = {}
  local ranks = M.ranks(parts)
  for i, p in ipairs(parts) do
    local n = type(p.verts) == "table" and math.floor(#p.verts / 12) or 0
    if n > 0 then ins[#ins + 1] = { p = p, n = n, r = ranks[i] } end
  end
  local outs = {}
  for _, q in ipairs(cm.parts) do outs[#outs + 1] = q end
  table.sort(outs, function(a, b) return a.first < b.first end)
  if #outs ~= #ins then M.stats.misses = M.stats.misses + 1; return 0 end
  for k = 1, #ins do if outs[k].count ~= ins[k].n then M.stats.misses = M.stats.misses + 1; return 0 end end
  local n = 0
  for k = 1, #ins do
    local r = ins[k].r
    M.stats.parts = M.stats.parts + 1
    if r > 0 then outs[k].zBias = r * M.UNIT; n = n + 1 end
  end
  M.stats.ranked = M.stats.ranked + n
  return n
end

-- a library piece's model (assets/Pieces): flat ones (a rug, a mat, a grate) sit ON the floor - rank 3
function M.piece(cm, height)
  if not (cm and cm.parts) or not height or height >= M.FLAT then return false end
  for _, q in ipairs(cm.parts) do q.zBias = 3 * M.UNIT end
  M.stats.pieces = M.stats.pieces + 1
  return true
end

return M
