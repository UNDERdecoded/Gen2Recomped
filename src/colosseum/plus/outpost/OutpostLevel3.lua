-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- OUTPOST-BUILD-3 (-- obuild3; user: "placing like walls, floors etc should snap at the same height"): LEVEL THIS BUILDING, for
-- bases built before pieces snapped to one height. An editor command (the EDIT section's button for mouse / touch / the pad's
-- panel focus, and the radial's MORE page): the building around the selected piece (or the one nearest the crosshair) is
-- brought to one level, as ONE undo step (OutpostEdit.run: UNDO gives every piece its old height back, REDO levels it again).
--   * KIT pieces (seated on the land one by one): floors, walls and roofs of the building take one level - the middle one of
--     its floors (of its walls when it has none), raised just enough that no floor lies under the land anywhere; a level
--     the editor's own floors in the building already have is taken over. Things standing on those floors come along; a stair
--     flight on the land, and anything beside the building, stays on the land.
--   * EDITOR pieces: storeys stay storeys. Floors (then walls, then roofs) whose heights are within TOL of each other become
--     the height most of them have; what stands on a floor that moved moves with it.
-- Pure: heights in, changed copies out. Nothing here is saved in a new shape: a kit piece's `seatY` is OUTPOST-BUILD-2's.

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")
local E = require("src.colosseum.plus.outpost.OutpostEdit")

local M = {}
M.ON = true
M.TOL = 2.5     -- u: editor heights this close are meant to be one height
M.GAP = 6       -- u: footprints this close belong to one building (OutpostPlace.SNAP2_NEAR)
M.RAISE = 10    -- u: ... and never raised more than this over the middle one (OutpostPlace.SNAP2_MAX)
M.REACH_Y = 12 -- u: ... when their heights overlap by this slack
M.stats = { runs = 0, moved = 0 }
local floor, abs, max, min, huge = math.floor, math.abs, math.max, math.min, math.huge
local LAYERS = { floor = true, wall = true, roof = true }

local function r2(v) return floor(v * 100 + 0.5) / 100 end
local function median(t) table.sort(t); return t[floor((#t + 1) / 2)] end
local function straight(p) return not (p.rx or p.rz) end

-- a kit piece's level above the datum: its seat (kept, or where the field put it: OutpostEdit.seat) less its lift
function M.kitLevel(base, p, lift)
  if p.seatY then return p.seatY end
  local s = E.seat[p.n]
  if not s then return nil end
  return s - 0.5 - (lift and lift(base, p, D.BUILD[p.b]) or 0) - (p.y or 0)
end

-- the building around piece n: { piece numbers }
function M.building(base, n)
  local start = E.pieceAt(base, n)
  if not start or start.b == "claim" then return {} end
  local list = {}
  for _, p in ipairs(base.pieces) do
    local bd = D.BUILD[p.b]
    if bd and p.b ~= "claim" and not (p.dy and p.dy >= 2000) then -- (a room behind a door is no part of the house's outside)
      local y = E.T(p).y
      list[#list + 1] = { p = p, fp = S.footprint(bd, p.x, p.z, p.r, p), y0 = y, y1 = y + (bd.h or 2) * (p.sy or 1), main = LAYERS[bd.layer] }
    end
  end
  local out, seen, queue = {}, {}, {}
  for _, e in ipairs(list) do if e.p.n == n then queue[1], seen[n] = e, true end end
  while #queue > 0 do
    local a = table.remove(queue)
    out[#out + 1] = a.p.n
    for _, b in ipairs(list) do
      if not seen[b.p.n] then
        local gap = (a.main and b.main) and M.GAP or 0 -- (a bench beside the wall is not the wall's building; one on its floor is)
        if a.fp[1] - gap <= b.fp[3] and b.fp[1] - gap <= a.fp[3] and a.fp[2] - gap <= b.fp[4] and b.fp[2] - gap <= a.fp[4]
          and a.y0 - M.REACH_Y <= b.y1 and b.y0 - M.REACH_Y <= a.y1 then seen[b.p.n] = true; queue[#queue + 1] = b end
      end
    end
  end
  table.sort(out)
  return out
end

-- the level most of `ys` have (within 0.05 u); ties: the one nearest their middle
local function common(ys)
  local mid = median({ unpack(ys) })
  local best, bn = nil, 0
  for _, y in ipairs(ys) do
    local n = 0
    for _, z in ipairs(ys) do if abs(z - y) < 0.05 then n = n + 1 end end
    if n > bn or (n == bn and abs(y - mid) < abs(best - mid)) then best, bn = y, n end
  end
  return best
end

-- opts.lift(base, p, bd) = Outpost.liftAt; opts.land(x, z) = the land above the datum, opts.top(p) = its model's top -> { [n] = changed copy }, info
function M.plan(base, n, opts)
  opts = opts or {}
  local ns = M.building(base, n)
  local after, info = {}, { pieces = #ns, moved = 0 }
  local kit, ed = {}, {}
  for _, k in ipairs(ns) do
    local p = E.pieceAt(base, k)
    local bd = D.BUILD[p.b]
    if p.dy then ed[#ed + 1] = { p = p, bd = bd, y = p.dy, y0 = p.dy }
    else
      local lv = M.kitLevel(base, p, opts.lift)
      if lv then kit[#kit + 1] = { p = p, bd = bd, y = lv } end
    end
  end
  -- the editor's pieces: one height per storey and layer
  local floors = {}
  for _, layer in ipairs({ "floor", "wall", "roof" }) do
    local l = {}
    for _, e in ipairs(ed) do if e.bd.layer == layer and straight(e.p) then l[#l + 1] = e end end
    table.sort(l, function(a, b) return a.y < b.y end)
    local i = 1
    while i <= #l do
      local j = i
      while j < #l and l[j + 1].y - l[i].y <= M.TOL do j = j + 1 end
      local ys = {}
      for k = i, j do ys[#ys + 1] = l[k].y end
      local want = common(ys)
      for k = i, j do l[k].y = want end
      i = j + 1
    end
    if layer == "floor" then floors = l end
  end
  for _, e in ipairs(ed) do -- what stands on a floor that moved
    if not LAYERS[e.bd.layer] then
      for _, fl in ipairs(floors) do
        local fp = S.footprint(fl.bd, fl.p.x, fl.p.z, fl.p.r, fl.p)
        local top = fl.y0 + (fl.bd.walkH or fl.bd.h or 0) * (fl.p.sy or 1)
        if e.p.x >= fp[1] and e.p.x <= fp[3] and e.p.z >= fp[2] and e.p.z <= fp[4] and abs(e.y0 - top) < 1 then e.y = e.y0 + fl.y - fl.y0; break end
      end
    end
  end
  for _, e in ipairs(ed) do
    if abs(e.y - e.y0) > 0.004 then local q = E.copy(e.p); q.dy = r2(e.y); after[q.n] = q; info.moved = info.moved + 1 end
  end
  -- the kit's pieces: one level
  local fs, ws, need = {}, {}, -huge
  for _, e in ipairs(kit) do
    if e.bd.layer == "floor" then
      fs[#fs + 1] = e.y
      local fp = S.footprint(e.bd, e.p.x, e.p.z, e.p.r, e.p)
      local thick = e.bd.walkH or e.bd.h or 2
      thick = min(thick, opts.top and opts.top(e.p) or thick) -- (the plank floor's boards are thinner than its row's h)
      for i = 0, 2 do -- the highest land anywhere under it (its middle alone left a plank floor's uphill half in the slope)
        for j = 0, 2 do
          local land = opts.land and opts.land(fp[1] + 1 + (fp[3] - fp[1] - 2) * i / 2, fp[2] + 1 + (fp[4] - fp[2] - 2) * j / 2)
          if land then need = max(need, land - thick + 0.3) end
        end
      end
    elseif LAYERS[e.bd.layer] then ws[#ws + 1] = e.y end
  end
  if #fs + #ws > 0 then
    local mid = median(#fs > 0 and { unpack(fs) } or { unpack(ws) })
    need = min(need, mid + M.RAISE)
    local want = max(mid, need)
    for _, fl in ipairs(floors) do if abs(fl.y - mid) <= 4 and fl.y >= need then want = fl.y; break end end
    want = r2(want)
    info.level = want
    for _, e in ipairs(kit) do
      local on = LAYERS[e.bd.layer] or (opts.lift and opts.lift(base, e.p, e.bd) > 0)
      if on and (abs(e.y - want) > 0.004 or e.p.seatY ~= want) then
        local q = E.copy(e.p)
        q.seatY = want
        after[q.n] = q
        if abs(e.y - want) > 0.004 then info.moved = info.moved + 1 end
      end
    end
  end
  return after, info
end

-- the editor's command: the selected piece's building, else the one nearest (x, z) -> ok, why | pieces moved
function M.run(ed, opts)
  opts = opts or {}
  local n = ed.sel[1]
  if not n and opts.x then
    local bd2
    for _, p in ipairs(ed.base.pieces) do
      local bd = D.BUILD[p.b]
      if bd and LAYERS[bd.layer] and p.b ~= "claim" then
        local d = (p.x - opts.x) ^ 2 + (p.z - opts.z) ^ 2
        if d < 80 * 80 and (not bd2 or d < bd2) then n, bd2 = p.n, d end
      end
    end
  end
  if not n then return false, "NO BUILDING HERE" end
  local after, info = M.plan(ed.base, n, opts)
  if info.pieces == 0 then return false, "NO BUILDING HERE" end
  if info.moved == 0 then return false, "THIS BUILDING IS LEVEL ALREADY" end
  for _, q in pairs(after) do
    if q.dy then local ok, why = E.check(ed, q); if not ok then return false, why end end
  end
  local ok, w = E.run(ed, "LEVEL THIS BUILDING", after)
  if not ok then return false, w end
  M.stats.runs = M.stats.runs + 1
  M.stats.moved = M.stats.moved + info.moved
  return true, info.moved
end

return M
