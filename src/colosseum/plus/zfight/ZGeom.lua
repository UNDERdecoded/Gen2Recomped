-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ZFIGHT round 1: coincident BOXES drawn into one layer (pure helpers, no love.*).
-- Depth ranks (plus/zfight/ZBias) order two LAYERS; boxes inside one layer that share a face still tie. Two kinds:
--   * a room's LEVELS (ground.levels { x0, z0, x1, z1, h }): a plinth on a deck flush with the deck's edge (E4's derrick
--     base on the deck: both north faces at z = -112), two terraces of the same height overlapping (their tops at one y).
--     M.levels(list) -> a DRAW copy where a later level's face that lies on an earlier one's same-facing face is set
--     back M.STEP u, and a top that lies on an earlier overlapping top of the same height is lifted M.STEP u. Only the
--     drawing uses the copy: the collision keeps the data (a 0.1 u setback is far below a step Wes could feel).
--   * a polish layer's boxes (PolishHall's bands meeting at a room's corner, a pilaster's base on the skirting):
--     M.grow(k) -> a tiny per-box growth (0 .. 0.2 u, eleven steps, scattered by the box's index) so two boxes' shared
--     faces stand apart by at least one step.

local M = {}
M.EPS = 0.05
M.STEP = 0.1
M.GROW = 0.02
M.OFF = false -- (true: the round-1 "before" - the raw data drawn as written; harness / comparisons only)

local abs, min, max = math.abs, math.min, math.max

local function overlap1(a0, a1, b0, b1) return min(a1, b1) - max(a0, b0) end

function M.levels(list)
  if M.OFF then return list or {} end
  local out = {}
  for k, l in ipairs(list or {}) do
    local x0, z0, x1, z1, h = l[1], l[2], l[3], l[4], l[5] or 30
    if x0 > x1 then x0, x1 = x1, x0 end
    if z0 > z1 then z0, z1 = z1, z0 end
    local c = { x0, z0, x1, z1, h }
    for j = 1, k - 1 do
      local o = out[j]
      local ox = overlap1(c[1], c[3], o[1], o[3])
      local oz = overlap1(c[2], c[4], o[2], o[4])
      local oy = min(c[5], o[5]) -- (both stand on the floor: their sides share 0 .. the lower top)
      -- the same-facing sides in one plane, overlapping
      if oz > 0.5 and oy > 0.5 then
        if abs(c[1] - o[1]) < M.EPS then c[1] = c[1] + M.STEP end
        if abs(c[3] - o[3]) < M.EPS then c[3] = c[3] - M.STEP end
      end
      if ox > 0.5 and oy > 0.5 then
        if abs(c[2] - o[2]) < M.EPS then c[2] = c[2] + M.STEP end
        if abs(c[4] - o[4]) < M.EPS then c[4] = c[4] - M.STEP end
      end
      -- the tops at one height, overlapping
      if ox > 0.5 and oz > 0.5 and abs(c[5] - o[5]) < M.EPS then c[5] = o[5] + M.STEP end
    end
    for key, v in pairs(l) do if type(key) ~= "number" then c[key] = v end end
    out[k] = c
  end
  return out
end

-- the boxes of `list` set apart from each other AND from the fixed boxes `fixed` (drawn first, left as they are):
-- the walls of a room against its perimeter. h = the default height (a box's 5th field). -> the adjusted copy of list
function M.after(fixed, list, h)
  if M.OFF then return list or {} end
  local all = {}
  for _, b in ipairs(fixed or {}) do all[#all + 1] = b end
  local nf = #all
  for _, b in ipairs(list or {}) do
    local c = { b[1], b[2], b[3], b[4], b[5] or h }
    for k, v in pairs(b) do if type(k) ~= "number" then c[k] = v end end
    all[#all + 1] = c
  end
  local out = M.levels(all)
  local res = {}
  for k = nf + 1, #out do res[#res + 1] = out[k] end
  return res
end

-- the growth of the k-th box of a layer (u)
function M.grow(k) if M.OFF then return 0 end return M.GROW * ((k * 7) % 11) end

return M
