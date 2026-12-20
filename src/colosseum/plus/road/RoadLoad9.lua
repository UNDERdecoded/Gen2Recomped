-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, round 9: THE DRIVE FREEZE (user bug 2026-12-17: "freezes and long waits going from
-- OUTSKIRT STAND to PHENAC by choosing DRIVE").
--
-- Measured in the real app (R1, MEDIUM, JIT on): DRIVE -> first road frame 4.5 s, one frozen frame of ~4 s.
-- Where it went: 18 chunk grids built on the main thread by the roadside pieces' height lookups (1.3 s; fixed in
-- TerrainCollision.fastSample + the worker's grids, RoadWorker / RoadStream), the terrain detail maps (0.4 s) and the
-- decal atlas (first draw) generated on the first frame (now a prewarm thread, TerrainTex.prewarm), the disc PIECE
-- CUTS of every roadside piece re-cut from their source rooms on every visit (this module: the cut bytes are kept for
-- the session), and the whole enter in ONE frame (RoadPatch's staged enter: a step per frame behind the held fade,
-- with a progress bar).
--
-- Pieces.cut(g, def, opts) is pure (source room geometry + the piece record + scale -> .cmdl bytes + info): its
-- result is memoised per (geometry, record, scale) - weak keys, so a flushed room geometry or a reloaded content
-- record drops its cuts. The GPU mesh is still made per room (it needs that room's TexCache).
-- No game data in this file.

local M = {}
M.stats = { cutHits = 0, cutMisses = 0, cutMs = 0 }
M.CUT_CACHE = true

function M.installCutCache()
  local ok, P = pcall(require, "src.colosseum.plus.assets.Pieces")
  if not (ok and type(P) == "table" and type(P.cut) == "function") or P._road9cut then return false end
  local orig = P.cut
  P._road9cut = orig
  local byGeo = setmetatable({}, { __mode = "k" })
  P.cut = function(g, def, opts)
    if not (M.CUT_CACHE and type(g) == "table" and type(def) == "table") then return orig(g, def, opts) end
    local scale = (opts and opts.scale) or 1
    local okeys = 0
    for _ in pairs(opts or {}) do okeys = okeys + 1 end
    if okeys > 1 then return orig(g, def, opts) end -- (only the scale option is understood here)
    local gk = type(g.rec) == "table" and g.rec or g -- (the room's index record: a re-decoded geometry of the same room hits too)
    local byDef = byGeo[gk]
    if not byDef then byDef = setmetatable({}, { __mode = "k" }); byGeo[gk] = byDef end
    local byScale = byDef[def]
    if not byScale then byScale = {}; byDef[def] = byScale end
    local hit = byScale[scale]
    if hit then M.stats.cutHits = M.stats.cutHits + 1; return hit[1], hit[2] end
    local t0 = os.clock()
    local bytes, info = orig(g, def, opts)
    M.stats.cutMs = M.stats.cutMs + (os.clock() - t0) * 1000
    M.stats.cutMisses = M.stats.cutMisses + 1
    if bytes then byScale[scale] = { bytes, info } end
    return bytes, info
  end
  return true
end

function M.uninstall()
  local ok, P = pcall(require, "src.colosseum.plus.assets.Pieces")
  if ok and P._road9cut then P.cut = P._road9cut; P._road9cut = nil end
end

-- Pieces.select for the "islands" pick: the source room's triangles listed per island once (per geometry), so a
-- piece visits only the islands inside its box instead of every triangle of the room (the same list, same order:
-- the result is sorted by material, then triangle number, exactly as Pieces.select sorts it)
M.SELECT_FAST = true
local function setOf(list)
  if type(list) ~= "table" then return nil end
  local s = {}
  for _, v in ipairs(list) do s[v] = true end
  return next(s) and s or nil
end
function M.installSelect()
  local ok, P = pcall(require, "src.colosseum.plus.assets.Pieces")
  if not (ok and type(P) == "table" and type(P.select) == "function" and P.inBox) or P._road9sel then return false end
  local orig = P.select
  P._road9sel = orig
  local inBox = P.inBox
  P.select = function(g, def)
    local box = type(def) == "table" and def.box
    if not (M.SELECT_FAST and type(g) == "table" and g.island and g.islands and g.triMat and type(box) == "table" and #box == 6
      and (def.pick or "islands") == "islands") then return orig(g, def) end
    local byIsl = g._road9isl
    if not byIsl then
      byIsl = {}
      local isl = g.island
      for t = 0, g.nt - 1 do
        local k = isl[t]
        local l = byIsl[k]
        if not l then l = {}; byIsl[k] = l end
        l[#l + 1] = t
      end
      g._road9isl = byIsl
    end
    local tol = def.tol or P.TOL
    local mats, dropMats = setOf(def.mats), setOf(def.dropMats)
    local drop = def.drop
    local px, py, pz, ix = g.px, g.py, g.pz, g.ix
    local out = {}
    for _, isl in ipairs(g.islands) do
      local bn, bx = isl.bmin, isl.bmax
      if inBox(box, bn[1], bn[2], bn[3], tol) and inBox(box, bx[1], bx[2], bx[3], tol) and not (def.minTris and isl.n < def.minTris) then
        for _, t in ipairs(byIsl[isl.index] or {}) do
          local mi = g.triMat[t]
          if (not mats or mats[mi]) and not (dropMats and dropMats[mi]) then
            local okT = true
            if drop then
              local a, b, c = ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]
              local cx, cy, cz = (px[a] + px[b] + px[c]) / 3, (py[a] + py[b] + py[c]) / 3, (pz[a] + pz[b] + pz[c]) / 3
              for _, d in ipairs(drop) do if inBox(d, cx, cy, cz, 0) then okT = false; break end end
            end
            if okT then out[#out + 1] = t end
          end
        end
      end
    end
    if type(def.also) == "table" and not def._also then -- polish12: the piece's `also` selections (a borrowed pine's leaf sprays: assets/Pieces.select)
      local have = {}
      for _, t in ipairs(out) do have[t] = true end
      for _, a2 in ipairs(def.also) do
        for _, t in ipairs(P.select(g, { box = a2.box, mats = a2.mats, dropMats = a2.dropMats, pick = a2.pick, tol = a2.tol or def.tol, minTris = a2.minTris, _also = true }) or {}) do
          if not have[t] then have[t] = true; out[#out + 1] = t end
        end
      end
    end
    table.sort(out, function(p, q) local mp, mq = g.triMat[p], g.triMat[q]; if mp ~= mq then return mp < mq end return p < q end)
    M.stats.fastSelects = (M.stats.fastSelects or 0) + 1
    return out
  end
  return true
end

-- the source rooms' parsed geometry kept: a road's pieces come from ~12 disc rooms and Pieces kept 6, so every visit
-- (and the same visit, room after room) parsed them again (~100 ms JIT on). Desktop keeps M.KEEP_ROOMS (phones as they were).
M.KEEP_ROOMS = 14
function M.installKeep()
  local ok, P = pcall(require, "src.colosseum.plus.assets.Pieces")
  if not (ok and type(P) == "table" and type(P.MAX_ROOMS) == "number") then return false end
  local os_ = love and love.system and love.system.getOS and love.system.getOS()
  if os_ == "Android" or os_ == "iOS" then return false end
  if P.MAX_ROOMS < M.KEEP_ROOMS then P.MAX_ROOMS = M.KEEP_ROOMS end
  return true
end

function M.install()
  M.installCutCache()
  M.installSelect()
  M.installKeep()
end

return M
