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
-- cpzf2: MEASURED in the real app: two layers M.SUB = 0.125 apart (2 depth steps) still flashed - triangles cut differently round by more
-- than that (desert_ruin's meander on its trim: 22,800 pixels). A room has 10 layers as a rule (19 at the 90th percent), so the step is as
-- wide as M.SPREAD allows: 0.3 (5 depth steps) up to 40 layers, never under 0.125. No wider: what is drawn a hair over the floor (blob
-- shadows, wear, frost) must stay in front of the layers (a median room's top layer: 0.03 u at 100 u from the eye, 0.1 u at 200 u)
M.SUB_MAX = 0.3
M.SPREAD = 12
M.PROP = 0.5      -- a model of ours standing in a room against the bare floor / wall in its own plane (a pedestal let into a deck, a climb's landing)
M.FLAT_RANK = 15  -- a rug, a mat, a grate: over every layer of the floor (was 3)
M.BASE = { floor = 0, wall = 0, band = 1, trim = 1.5, plate = 2 } -- cpzf2: was 1 / 1 / 1: a plate on a band flashed
M.stats = { meshes = 0, parts = 0, ranked = 0, misses = 0, pieces = 0 }

-- the ranks of a dressed room's parts, in build order: the class rank + M.SUB x the part's place among the layers
-- above the base (so a later layer always lies over an earlier one)
function M.layer(p) return type(p) == "table" and M.BASE[p.surface or ""] == nil end -- cpzf2: a layer over the base
function M.ranks(parts)
  local out, k = {}, 0
  local n = 0 -- cpzf2: the step for this room's number of layers
  for _, p in ipairs(parts or {}) do if M.layer(p) then n = n + 1 end end
  local sub = math.max(M.SUB, math.min(M.SUB_MAX, M.SPREAD / math.max(n, 1)))
  for i, p in ipairs(parts or {}) do
    local r = M.rankOf(p)
    if M.layer(p) then -- cpzf2 (was M.SUB, r >= 2); a part FloorTex1 split has its rank already (zRank) and only takes its place in the count
      if not p.zRank then r = r + sub * math.min(k, M.MAX_SUB) end
      k = k + 1
    end
    out[i] = r
  end
  return out
end

function M.rankOf(part)
  if type(part) ~= "table" then return 0 end
  if part.zRank then return part.zRank end
  local r = M.BASE[part.surface or ""]
  if r then return r end
  if part.translucent then return 3.5 end -- cpzf2: + 0.5 each (the plate is 2 now)
  return 2.5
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

-- cpzf2: a standing model of ours: a hair over the bare floor / wall it is let into (r = another rank). Never for a game model of its own room
function M.prop(cm, r)
  if not (cm and cm.parts) then return false end
  local y0 = cm.info and cm.info.bmin and cm.info.bmin[2]
  for _, q in ipairs(cm.parts) do
    -- (a see-through part down at its feet = the soft shadow it brings along: over the floor's layers like a rug, the league lobby's counter)
    local soft = q.translucent and y0 and q.centroid and q.centroid[2] and q.centroid[2] - y0 < 0.6
    q.zBias = q.zBias or (soft and M.FLAT_RANK or r or M.PROP) * M.UNIT
  end
  return true
end

-- a library piece's model (assets/Pieces): flat ones (a rug, a mat, a grate) sit ON the floor - rank M.FLAT_RANK
function M.piece(cm, height)
  if not (cm and cm.parts) or not height then return false end
  if height >= M.FLAT then M.prop(cm); return false end -- cpzf2
  for _, q in ipairs(cm.parts) do q.zBias = M.FLAT_RANK * M.UNIT end -- cpzf2 (was 3)
  M.stats.pieces = M.stats.pieces + 1
  return true
end

return M
