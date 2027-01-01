-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 7 (COLOSSEUM_PLUS.md 43.41): A CLAIM CLEARS ITS PLOT. User: "if you place a claim remove the
-- grass or shrubbery in the claim area". While a road has a base, its plot (the claim's square, D.RULES.plot each way, a
-- small pad round it) is cleared of:
--   * the road's DECOR pieces standing in it (road/RoadDecor + road/RoadBiomeDecor actors: bushes, ferns, flowers, grass
--     clumps, small trees and rocks; never the outpost's own pieces or its gathering nodes): not drawn, and their circle
--     colliders parked (kept, restored when the claim goes);
--   * the GROUND COVER tufts baked into the terrain chunks (road/RoadOffroad1's cover part): the segment's coverClear list
--     (main thread) and the record's obClear (the next worker thread) skip the plot, and the chunks under it that already
--     have a full-detail mesh are rebuilt once on this thread (a chunk the worker sends later is rebuilt the same way, unless
--     the worker was started with the same clear list).
-- Picking up the last piece (the claim) removes the base: the decor and the cover come back the same way.
-- Pure helpers (M.boxes / M.inside / M.keyOf) + M.apply(st) (the field side, called from Outpost.tick3).

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")

local M = {}
M.ON = true
M.PAD = 6
M.VISITED = true -- obase2: also clear the plots of visited bases standing on this road (outpost/OutpostVisitSolid1.list)
M.stats = { applies = 0, hidden = 0, restored = 0, circles = 0, rebuilds = 0 }

-- the cleared boxes of a road: { { x0, z0, x1, z1 }, ... } in road units (pure)
function M.boxes(base, plot, pad)
  if not base then return {} end
  local P = (plot or tonumber(base.plot) or D.RULES.plot) + (pad or M.PAD) -- (base.plot: a bigger claim's own half size, if a later round adds one)
  return { { base.x - P, base.z - P, base.x + P, base.z + P } }
end
function M.inside(boxes, x, z, pad)
  pad = pad or 0
  for i = 1, #(boxes or {}) do
    local b = boxes[i]
    if x >= b[1] - pad and x <= b[3] + pad and z >= b[2] - pad and z <= b[4] + pad then return true end
  end
  return false
end
function M.keyOf(boxes)
  local t = {}
  for _, b in ipairs(boxes or {}) do t[#t + 1] = ("%.0f,%.0f,%.0f,%.0f"):format(b[1], b[2], b[3], b[4]) end
  return table.concat(t, ";")
end

-- the decor piece is the road's (not the outpost's own piece / node)?
local function isDecor(a) return a and (a.roadDecor or a.biomeDecor) and not a.outpost end

local function hide(st, a, on)
  if on == (a.obCleared == true) then return end
  if not a.obClearWrap then
    a.obClearWrap = true
    local d0 = a.draw
    rawset(a, "draw", function(self, ...) if self.obCleared then return 0 end return d0(self, ...) end)
  end
  a.obCleared = on or nil
  -- its circle collider (RoadDecor added it at the actor's spot)
  for _, c in ipairs(st.coll and st.coll.circles or {}) do
    if on and c.r and c.r > 0 and math.abs(c.x - a.x) < 0.05 and math.abs(c.z - a.z) < 0.05 then
      c.obR, c.r = c.r, 0; M.stats.circles = M.stats.circles + 1
    elseif not on and c.obR and math.abs(c.x - a.x) < 0.05 and math.abs(c.z - a.z) < 0.05 then
      c.r, c.obR = c.obR, nil
    end
  end
  if on then M.stats.hidden = M.stats.hidden + 1 else M.stats.restored = M.stats.restored + 1 end
end

-- the chunk keys (cx, cz) a set of road-unit boxes touch
local function chunksOf(st, boxes, out)
  local C = require("src.colosseum.plus.road.Terrain").CHUNK
  out = out or {}
  for _, b in ipairs(boxes or {}) do
    local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
    for _, c in ipairs({ { b[1], b[2] }, { b[3], b[2] }, { b[1], b[4] }, { b[3], b[4] } }) do
      local wx, wz = st.frame:toWorld(c[1], c[2])
      x0, z0, x1, z1 = math.min(x0, wx), math.min(z0, wz), math.max(x1, wx), math.max(z1, wz)
    end
    for cz = math.floor(z0 / C), math.floor(z1 / C) do
      for cx = math.floor(x0 / C), math.floor(x1 / C) do out[cx .. "," .. cz] = { cx, cz } end
    end
  end
  return out
end

-- the road's MERGED decor groups (road/RoadMerge bakes the static pieces into one mesh per cell group at the enter): a group
-- with a cleared member is baked again without it (its first bake kept to restore); a group left empty draws nothing
local EMPTY = { parts = {}, vertices = 0, triangles = 0, draw = function() return 0 end }
function M.rebake(st)
  local mg = st and st.merge
  if not (mg and mg.groups) then return 0 end
  local RM = require("src.colosseum.plus.road.RoadMerge")
  local n = 0
  for _, g in ipairs(mg.groups) do
    if g.members then
      local keep, sig = {}, {}
      for i, a in ipairs(g.members) do if a.obCleared then sig[#sig + 1] = i else keep[#keep + 1] = a end end
      local s = table.concat(sig, ",")
      if (g.obSig or "") ~= s then
        g.obOrig = g.obOrig or g.obj
        if #keep == #g.members then
          if g.obj ~= g.obOrig and g.obj ~= EMPTY then pcall(function() g.obj.mesh:release() end) end
          g.obj = g.obOrig
        elseif #keep == 0 then
          if g.obj ~= g.obOrig and g.obj ~= EMPTY then pcall(function() g.obj.mesh:release() end) end
          g.obj = EMPTY
        else
          local ok, obj = pcall(RM.bakeMulti, keep)
          if ok and obj then
            if g.obj ~= g.obOrig and g.obj ~= EMPTY then pcall(function() g.obj.mesh:release() end) end
            g.obj = obj
            for _, a in ipairs(keep) do local r = (a.merged == false or a.merged == "dn") and obj.memberAt and obj.memberAt[a]; if r then RM.sink1(obj.mesh, r, a); obj.memberAt[a] = nil end end -- roadspeed2: a harvested piece draws by itself: not in here as well
          end
        end
        g.obSig = s
        n = n + 1
      end
    end
  end
  M.stats.rebakes = (M.stats.rebakes or 0) + n
  return n
end

-- the field side: once per change of the road's base (and per newly streamed chunk under it)
function M.apply(st, base)
  if not (M.ON and st and st.seg and st.frame) then return end
  local boxes = M.boxes(base)
  do local VS = package.loaded["src.colosseum.plus.outpost.OutpostVisitSolid1"]; if M.VISITED and VS and VS.st == st then for _, e in ipairs(VS.list or {}) do for _, b in ipairs(M.boxes(e.base)) do boxes[#boxes + 1] = b end end end end -- obase2: visited (solid) bases' plots are cleared too (no tufts / shrubs poking through their floors)
  local key = M.keyOf(boxes)
  local c = st.obClear
  if not c then
    -- the worker (if any) was handed the record as it was at the road's enter: its own clear list
    c = { key = nil, workerKey = M.keyOf(st.segDef and st.segDef.obClear), boxes = {}, clean = {}, watch = {}, mine = setmetatable({}, { __mode = "k" }) }
    st.obClear = c
  end
  if c.key ~= key then
    M.stats.applies = M.stats.applies + 1
    local old = c.boxes
    c.key, c.boxes = key, boxes
    st.seg.coverClear = boxes
    if st.segDef then st.segDef.obClear = (#boxes > 0) and boxes or nil end
    -- decor
    for _, a in ipairs(st.decor or {}) do
      if isDecor(a) and a.x then
        local lx, lz = st.frame:toLocal(a.x, a.z)
        local inNew = M.inside(boxes, lx, lz)
        if inNew or a.obCleared then hide(st, a, inNew) end
      end
    end
    M.rebake(st)
    -- cover: every chunk under the old or the new plot is due a rebuild
    c.watch = chunksOf(st, boxes, chunksOf(st, old))
    c.clean = {}
  end
  -- rebuild the full-detail chunks under the plot whose mesh still has the old cover (one a frame)
  local stream = st.stream
  if not stream then return end
  for k, cc in pairs(c.watch) do
    local m = stream.meshes and stream.meshes[k]
    if m and stream.lod[k] == 1 and c.clean[k] ~= m then
      if c.workerKey == key and not c.mine[m] and stream.worker then
        c.clean[k] = m -- (the worker's own mesh: it already had this clear list)
      else
        local ok, m2 = pcall(stream.build, stream, cc[1], cc[2], 1)
        c.clean[k] = ok and m2 or m
        if ok and m2 then c.mine[m2] = true end
        M.stats.rebuilds = M.stats.rebuilds + 1
        return
      end
    end
  end
end

return M
