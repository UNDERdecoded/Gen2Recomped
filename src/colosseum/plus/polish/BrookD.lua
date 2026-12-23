-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH D round 2 (2026-12-21; user: "all water placed is animated"): a TYPE PUZZLE gap of WATER (puzzle/TypePuzzle's
-- gapFloor: the vine bridge over LQ15's brook, the ice walk's channel) is a flat coloured slab baked into the puzzle's
-- model - still water. This lays the DISC'S OWN MOVING WATER (plus/water/DiscWater "pool": the material and its tracks,
-- by reference) over the gap: a separate, non-colliding actor the size of the gap, just above the slab, turned with the
-- obstacle. The puzzle, its collision and its model are untouched (a wrapper: no TypePuzzle edit). Driven from
-- hm/HmGround's tick (one "-- polishD" line); built once per room, kept in the field's actor list.
local M = {}
M.OFF = false
M.Y = 0.45            -- over gapFloor's slab top (0.25)
M.stats = { built = 0, failed = 0 }
M.cur = nil           -- { rec, list = { actor } }

-- pure: the quad's vertices (DiscWater's 12-number layout) for a w x d gap centred on the origin
function M.rectVerts(w, d, y, tile, colour)
  local c = colour or { 255, 255, 255, 255 }
  local v = {}
  local function put(x, z)
    local i = #v
    v[i + 1], v[i + 2], v[i + 3] = x, y, z
    v[i + 4], v[i + 5] = x / tile, z / tile
    v[i + 6], v[i + 7], v[i + 8], v[i + 9] = c[1], c[2], c[3], c[4] or 255
    v[i + 10], v[i + 11], v[i + 12] = 0, 1, 0
  end
  local hw, hd = w / 2, d / 2
  put(-hw, -hd); put(hw, hd); put(hw, -hd)
  put(-hw, -hd); put(-hw, hd); put(hw, hd)
  return v
end

-- pure: the water gaps of an obstacle list -> { { o, w, d } }
function M.gaps(list)
  local out = {}
  for _, o in ipairs(list or {}) do
    if o.kind == "type" and o.def and o.def.gap == "water" then
      local okA, a = pcall(function() return require("src.colosseum.plus.puzzle.Puzzle14").actorArg(o) end)
      local w = (okA and type(a) == "table" and a[1]) or o.def.w or 30
      local d = (okA and type(a) == "table" and a[2]) or o.def.d or 48
      out[#out + 1] = { o = o, w = w, d = d }
    end
  end
  return out
end

local function build(f, g)
  local DW = require("src.colosseum.plus.water.DiscWater")
  local spec = DW.SPECS and DW.SPECS.pool
  local cm = DW.build(f, { { verts = M.rectVerts(g.w, g.d, M.Y, spec and spec.tile or 24), water = "pool" } })
  if not cm then return nil end
  local HM = require("src.colosseum.plus.hm.HmModels")
  local m = { rec = { file = "plus_brookD", name = "plus_brookD", archive = "plus", plus = true, bmin = { -g.w / 2, 0, -g.d / 2 }, bmax = { g.w / 2, 1, g.d / 2 }, lights = HM.LIGHTS },
    mesh = cm, clips = {}, speeds = {} }
  local FA = require("src.colosseum.field.FieldActor")
  local a = FA.new(m, nil, g.o.x, g.o.y or 0, g.o.z, (g.o.def.f or 0) + (g.o.rot or 0))
  a.radius = 0
  a.brookD = true
  return a
end

function M.tick(f)
  if M.OFF or not (f and f.rec and f.npcs) then return end
  local HO = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local st = HO and HO.state
  if not (st and st.f == f and st.list) then return end
  local cur = M.cur
  if not cur or cur.rec ~= f.rec or cur.st ~= st then
    cur = { rec = f.rec, st = st, list = {} }
    M.cur = cur
    for _, g in ipairs(M.gaps(st.list)) do
      local ok, a = pcall(build, f, g)
      if ok and a then cur.list[#cur.list + 1] = a; M.stats.built = M.stats.built + 1 else M.stats.failed = M.stats.failed + 1 end
    end
  end
  if #cur.list == 0 then return end
  -- keep the water in the field's actor list (it may be rebuilt by a + injection)
  if cur.npcs ~= f.npcs or cur.count ~= #f.npcs then
    local have = {}
    for _, a in ipairs(f.npcs) do have[a] = true end
    for _, a in ipairs(cur.list) do if not have[a] then f.npcs[#f.npcs + 1] = a end end
    cur.npcs, cur.count = f.npcs, #f.npcs
  end
end

return M
