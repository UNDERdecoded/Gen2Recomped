-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 4 (user bug 2026-12-16: "Zapdos doesn't have a 3D model in its summary"): the summary's
-- POKeMON picture (field/FieldSummary17) frames the model by the cache's BIND-POSE box (`rec.bmin / bmax`), as the game
-- measures it at run time (FieldSummary17's RECONSTRUCTED note). For most species the bind box and the posed model
-- agree; for a few battle models whose joints carry a large root offset / scale (the legendary birds: ZAPDOS hovers,
-- its bind box sits round the origin while the posed body is far above it) the camera looked at empty space and only a
-- claw tip showed at the top edge - for any member of that species, Shadow or purified, + or disc.
-- Here: the POSED box (the skin's own CPU buffers - CmdlSkin keeps the bind vertices and weights - skinned with the
-- skeleton's palette for the picture's clip at frame 0) and, when it is far from the bind box, the camera re-framed on it
-- with the same rule (FieldSummary17.frame). Models whose posed box agrees keep the game's framing untouched.
-- One "-- legends r4" line in FieldSummary17.view calls M.reframe.

local M = {}
M.stats = { checked = 0, reframed = 0 }
M.TOL = 0.6 -- the posed box's centre may sit this share of the bind size away (and grow up to 1.8 x)

local ok, ffi = pcall(require, "ffi")

-- the posed box of a skinned CmdlMesh at (clip, frame) -> bmin, bmax | nil
function M.posedBounds(mesh, clip, frame, step)
  local sk = mesh and mesh.skin
  if not (ok and sk and sk.basePtr and sk.skinPtr and sk.skeleton and sk.n and sk.n > 0) then return nil end
  local pal = sk.skeleton:pose(clip, frame or 0)
  if type(pal) ~= "table" and type(pal) ~= "cdata" then return nil end
  local bf = ffi.cast("float*", sk.basePtr)
  local skin = sk.skinPtr
  local huge = math.huge
  local mn, mx = { huge, huge, huge }, { -huge, -huge, -huge }
  step = step or (sk.n > 4000 and 3 or 1)
  for v = 0, sk.n - 1, step do
    local fo = v * 7
    local x, y, z = bf[fo], bf[fo + 1], bf[fo + 2]
    local px, py, pz, wsum = 0, 0, 0, 0
    local so = v * 8
    for k = 0, 3 do
      local w = skin[so + 4 + k]
      if w > 0 then
        w = w / 255
        local b = skin[so + k] * 12 + 1
        px = px + w * (pal[b] * x + pal[b + 1] * y + pal[b + 2] * z + pal[b + 3])
        py = py + w * (pal[b + 4] * x + pal[b + 5] * y + pal[b + 6] * z + pal[b + 7])
        pz = pz + w * (pal[b + 8] * x + pal[b + 9] * y + pal[b + 10] * z + pal[b + 11])
        wsum = wsum + w
      end
    end
    if wsum > 0 then
      if px < mn[1] then mn[1] = px end; if py < mn[2] then mn[2] = py end; if pz < mn[3] then mn[3] = pz end
      if px > mx[1] then mx[1] = px end; if py > mx[2] then mx[2] = py end; if pz > mx[3] then mx[3] = pz end
    end
  end
  if mn[1] == huge then return nil end
  return mn, mx
end

-- pure: does the posed box disagree with the bind box enough to re-frame?
function M.far(bmin, bmax, pmin, pmax)
  local function size(a, b) return math.max(b[1] - a[1], b[2] - a[2], 1e-3) end
  local sb, sp = size(bmin, bmax), size(pmin, pmax)
  local dx = ((pmin[1] + pmax[1]) - (bmin[1] + bmax[1])) / 2
  local dy = ((pmin[2] + pmax[2]) - (bmin[2] + bmax[2])) / 2
  local off = math.sqrt(dx * dx + dy * dy) / sb
  local ratio = sp / sb
  return off > M.TOL or ratio > 1.8, off, ratio -- (a smaller posed box is left alone: rigid, unweighted parts are not in it)
end

-- FieldSummary17.view's hook: st = the view state (model, clip, rec, cam); S = FieldSummary17; d = its data
function M.reframe(S, d, st, m)
  if not (st and st.model and st.model.mesh and st.rec and st.rec.bmin and st.cam) then return end
  M.stats.checked = M.stats.checked + 1
  local pmin, pmax = M.posedBounds(st.model.mesh, st.clip, 0)
  if not pmin then return end
  local far, off, ratio = M.far(st.rec.bmin, st.rec.bmax, pmin, pmax)
  st.posed = { pmin, pmax, off = off, ratio = ratio }
  if not far then return end
  local rec2 = setmetatable({ bmin = pmin, bmax = pmax }, { __index = st.rec })
  local cam = S.frame(d, rec2, m and m.species, S.RT_W / S.RT_H)
  if cam then st.cam = cam; st.reframed = true; M.stats.reframed = M.stats.reframed + 1 end
end

return M
