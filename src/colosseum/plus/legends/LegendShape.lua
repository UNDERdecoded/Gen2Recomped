-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 12: THE LEGENDS ROOMS RESHAPED (user 2026-12-18: "we need more rooms like the pyrite caves, a
-- lot of the new rooms are just square boxes"; COLOSSEUM_PLUS.md 22 DENSITY STANDARD + 23 ROOM SHAPE STANDARD).
-- Round 11's generator scattered small dressing and the rooms still read empty; this pass is STRUCTURAL and uses POLISH's
-- shared builder (polish/PolishShape): per room an ORGANIC FLOOR (an outline and / or winding passages, chambers, nooks,
-- rock pillars left standing, a jagged edge) -> the rock outside it as stepped boxes (ledge / shoulder / full: depth),
-- raised levels (terraces, shelves, daises) with flights of steps. Applied at content load (one "-- legends13" line in
-- PlusContent, before polish/PolishEdge so the camera cut and the rock faces take the new walls too).
--   M.ROOMS["plus:<id>"] = {           (the specs: legends/LegendShapeRooms.lua)
--     cave = { PolishShape.cave spec; bounds / wallH default to the room's ground },
--     levels = { { x0, z0, x1, z1, h } }, ramps = { { x0, z0, x1, z1, h0, h1, axis = } }, walls = { ... }  -- extra records
--     camCut = { h = 12 } | nil,       -- a camera cut for rooms that had none (tall rock south of the walk drawn low)
--     add = { prop records }, drop = { "<prop id>" }, move = { ["<prop id>"] = { x, z, f, scale } },
--     keepProps = { "<prop id or Lua pattern>" },  -- props that stay even when the new rock covers them (cliff models, landmarks)
--   }
-- Every door, trigger, entry, person and obstacle of the room gets a KEEP rectangle (forced floor) automatically, so the
-- shape can never bury one; the walk between them is the spec's own outline / paths (checked by the BFS in
-- tests/colosseum_legends13_test.lua). Props and floor decals whose spot the new rock covers are dropped (their count
-- goes to rec._shape12). Pure Lua (no love.*).

local M = {}
M.stats = { rooms = 0, walls = 0, levels = 0, ramps = 0, dropped = 0, decals = 0, added = 0 }
local okR, ROOMS = pcall(require, "src.colosseum.plus.legends.LegendShapeRooms")
M.ROOMS = okR and type(ROOMS) == "table" and ROOMS or {}

-- the cliff segments round 10's gen/cliffs.py stood along the old walls ("rw_w0", "yn_s5", "rn2_w1"): kept, they stand in
-- the new rock as its far faces
M.CLIFF = "^%a[wen]%d?_[ws]%d+$"
-- generated dressing (round 11's scatter) is dropped where the rock covers it; a room's own named props SNAP to the
-- nearest floor edge instead (clustered against the new rock, clear of every door / trigger / person / obstacle)
M.GENERATED = "^l11_"
M.RISE = 0.4 -- legends13: the sculpted rock's camera-side slope in the shaped rooms (PolishSculpt `rise`)

local function copy(t) local c = {}; for k, v in pairs(t) do c[k] = v end; return c end

-- the forced-open rectangles round every point of interest (doors, triggers, entries, people, obstacles)
function M.autoKeep(rec, pad)
  pad = pad or 0
  local K = {}
  local function box(x, z, hx, hz) if x and z then K[#K + 1] = { x - hx - pad, z - hz - pad, x + hx + pad, z + hz + pad } end end
  for _, d in ipairs(rec.doors or {}) do box(d.x, d.z, (d.r or 10) + 8, (d.r or 10) + 8) end -- (legends13: 12 -> 8, the density pass)
  for _, t in ipairs(rec.triggers or {}) do box(t.x, t.z, math.min(24, (t.w or 10) / 2 + 6), math.min(24, (t.d or 10) / 2 + 6)) end -- (a long stop line needs the walk to cross it, not a 200 u strip of floor; legends13: 28 / +8 -> 24 / +6)
  for _, e in ipairs(rec.entries or {}) do box(e[1], e[3], 12, 12) end
  for _, p in ipairs(rec.npcs or {}) do box(p.x, p.z, 16, 16) end
  for _, o in ipairs(rec.obstacles or {}) do box(o.x, o.z, 20, 20) end
  for _, b in ipairs(rec.buildings or {}) do if b.x and b.w then box(b.x, b.z, b.w / 2 + 10, (b.d or b.w) / 2 + 10) end end -- (a building's footprint + its porch)
  return K
end

-- is (x, z) on the new floor or within r of it (props / decals keep their spot when they touch the floor)
local function floorAt(S, spec, x, z)
  if spec._multi then
    local any = false
    for _, sp in ipairs(spec._multi) do
      if x >= sp.x0 and x <= sp.x1 and z >= sp.z0 and z <= sp.z1 then any = true; if S.inside(sp, x, z) then return true end end
    end
    return not any
  end
  return S.inside(spec, x, z)
end
local function touches(S, spec, x, z, r)
  if floorAt(S, spec, x, z) then return true end
  for k = 0, 7 do
    local a = k * math.pi / 4
    if floorAt(S, spec, x + math.cos(a) * r, z + math.sin(a) * r) then return true end
  end
  return false
end

-- the nearest spot (rings of 8 u out to 160 u) where a prop touches the floor without standing on it (the rock's foot),
-- 28 u or more from every point of interest's centre
function M.snapSpot(S, spec, x, z, keep)
  local function clear(px, pz)
    for _, k in ipairs(keep or {}) do
      local cx, cz = (k[1] + k[3]) / 2, (k[2] + k[4]) / 2
      if (px - cx) ^ 2 + (pz - cz) ^ 2 < 28 * 28 then return false end
    end
    return true
  end
  for r = 8, 160, 8 do
    local n = math.max(8, math.floor(r / 4))
    for k = 0, n - 1 do
      local a = k * 2 * math.pi / n
      local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
      if px > spec.x0 + 6 and px < spec.x1 - 6 and pz > spec.z0 + 6 and pz < spec.z1 - 6
        and not floorAt(S, spec, px, pz) and touches(S, spec, px, pz, 10) and clear(px, pz) then return px, pz end
    end
  end
  return nil
end

-- FRONT CAP: rock that stands SOUTH of the walk (between the north-looking camera and Wes) is a low shelf for the
-- first 60 u (12 u at the floor's edge rising to 18: the camera cut's shelf, POLISH's audit "c SOUTH" wants it under 20 u
-- over Wes there), then its full height - the rock reads as shelves toward the camera and full cliffs behind the walk
-- (the camera cut's look, without flattening the shape's small boxes)
M.FRONT = { h0 = 12, k = 0.1, reach = 60, step = 6, slice = 12 }  -- (POLISH's audit "c SOUTH": < 20 u over Wes within 60 u south of him)
function M.frontCap(S, spec, walls)
  local F = M.FRONT
  local out = {}
  for _, w in ipairs(walls) do
    local dN
    for d = 0, F.reach, F.step do
      local z = w[2] - 3 - d
      for _, x in ipairs({ w[1] + 2, (w[1] + w[3]) / 2, w[3] - 2 }) do
        if z > spec.z0 and S.inside(spec, x, z) then dN = d; break end
      end
      if dN then break end
    end
    local h = w[5]
    if not dN or h <= F.h0 + F.k * dN then out[#out + 1] = w
    else
      -- sliced north -> south: each strip as high as its distance from the floor allows, the rest one box
      local z = w[2]
      while z < w[4] do
        local d = dN + (z - w[2])
        local cap = math.floor(F.h0 + F.k * d + 0.5)
        local c = {}; for k, v in pairs(w) do c[k] = v end
        if cap >= h or d >= F.reach then c[2] = z; out[#out + 1] = c; break end
        local z2 = math.min(w[4], z + F.slice)
        c[2], c[4], c[5], c.front12 = z, z2, cap, true
        out[#out + 1] = c
        z = z2
      end
    end
  end
  for i = #walls, 1, -1 do walls[i] = nil end
  for i, w in ipairs(out) do walls[i] = w end
end

-- the room's shape specs: `cave` (one) or `caves` (several, e.g. one per terrace of a tiered room: each with its own
-- bounds and `base` = the floor height its rock stands on - PolishShape's heights are from 0)
function M.specs(rec)
  local p = rec and rec.id and M.ROOMS[rec.id]
  if not (p and type(rec.ground) == "table") then return {} end
  local list = p.caves or (p.cave and { p.cave }) or {}
  if p.plan then return {} end
  local g = rec.ground
  local auto = p.autoKeep ~= false and M.autoKeep(rec) or {}
  local out = {}
  for _, c in ipairs(list) do
    local spec = copy(c)
    spec.x0, spec.z0, spec.x1, spec.z1 = spec.x0 or g.x0, spec.z0 or g.z0, spec.x1 or g.x1, spec.z1 or g.z1
    spec.wallH = spec.wallH or g.wallH or 48
    if spec.wscale then -- (one knob for a room's passage widths / chamber sizes)
      local k = spec.wscale
      local paths = {}
      for _, pa in ipairs(spec.paths or {}) do
        local w = pa.w
        if type(w) == "table" then local t = {}; for i, v in ipairs(w) do t[i] = v * k end; w = t else w = (w or 40) * k end
        paths[#paths + 1] = { pts = pa.pts, w = w }
      end
      spec.paths = paths
      local function sc(list) local t = {}; for i, c in ipairs(list or {}) do t[i] = { c[1], c[2], c[3] * (0.5 + 0.5 * k) } end; return t end
      spec.chambers = sc(spec.chambers)
    end
    local keep = {}
    for _, k in ipairs(spec.keep or {}) do keep[#keep + 1] = k end
    for _, k in ipairs(auto) do keep[#keep + 1] = k end
    spec.keep = keep
    out[#out + 1] = spec
  end
  return out
end
function M.spec(rec) return M.specs(rec)[1] end


function M.apply(rec)
  local p = rec and rec.id and M.ROOMS[rec.id]
  if not p or rec._shape12 then return false end
  local g = rec.ground
  if type(g) ~= "table" then return false end
  local S = require("src.colosseum.plus.polish.PolishShape")
  local info = { dropped = 0, droppedDecals = 0 }
  rec._shape12 = info
  local specs = M.specs(rec)
  local spec = specs[1] and { _multi = specs, x0 = g.x0, z0 = g.z0, x1 = g.x1, z1 = g.z1 } or nil
  info.specs = specs
  local mine = {}
  for _, sp in ipairs(specs) do
    local out = S.cave(sp)
    local base = sp.base or 0
    for _, key in ipairs({ "walls", "levels", "ramps" }) do for _, w in ipairs(out[key] or {}) do w.l12 = true end end
    if p.frontCap ~= false then M.frontCap(S, sp, out.walls) end
    for _, lw in ipairs(sp.low or {}) do -- legends13: `low = { { x0, x1, h } }` - the rock in that x strip stands at most h (a low shelf)
      for _, w in ipairs(out.walls) do if w[1] >= lw[1] - 1 and w[3] <= lw[2] + 1 and w[5] > lw[3] then w[5] = lw[3] end end
    end
    if base ~= 0 then for _, w in ipairs(out.walls) do w[5] = w[5] + base end end
    S.apply(g, out)
    for _, w in ipairs(out.walls) do mine[w] = true end
    M.stats.walls = M.stats.walls + #out.walls
  end
  -- the room's camera cut leaves the shaped rock alone (frontCap already keeps it low where it stands south of the walk;
  -- the cut would flatten every small greedy box to its 12 u shelf)
  if g.camCut and next(mine) then
    local cc = type(g.camCut) == "table" and copy(g.camCut) or { h = 12 }
    local keep = {}
    for _, i in ipairs(cc.keep or {}) do keep[#keep + 1] = i end
    for i, w in ipairs(g.walls) do if mine[w] then keep[#keep + 1] = i end end
    cc.keep = keep
    g.camCut = cc
  end
  for _, key in ipairs({ "walls", "levels", "ramps" }) do
    for _, w in ipairs(p[key] or {}) do
      local c = copy(w); c.l12 = true
      g[key] = g[key] or {}
      g[key][#g[key] + 1] = c
      M.stats[key] = M.stats[key] + 1
    end
  end
  if p.plan then -- a built interior's non-rectangular plan (PolishShape.plan; `cut` = solid bites taken out of it)
    local sp = copy(p.plan)
    sp.x0, sp.z0, sp.x1, sp.z1 = sp.x0 or g.x0, sp.z0 or g.z0, sp.x1 or g.x1, sp.z1 or g.z1
    -- legends13: every door / trigger / entry / person / obstacle keeps its floor in a plan too (its KEEP rectangle joins
    -- the plan's rooms), and a solid bite (`cut`) never lands on one
    local keeps = p.autoKeep ~= false and M.autoKeep(rec) or {}
    local rooms = {}
    for _, r in ipairs(sp.rooms or {}) do rooms[#rooms + 1] = r end
    for _, k in ipairs(keeps) do rooms[#rooms + 1] = { math.max(sp.x0, k[1]), math.max(sp.z0, k[2]), math.min(sp.x1, k[3]), math.min(sp.z1, k[4]) } end
    sp.rooms = rooms
    local out = S.plan(sp)
    for _, c in ipairs(sp.cut or {}) do
      -- the bite minus every keep rectangle (rectangle differences; slivers under 6 u dropped)
      local pieces = { { c[1], c[2], c[3], c[4] } }
      for _, k in ipairs(keeps) do
        local nxt = {}
        for _, r in ipairs(pieces) do
          if r[1] < k[3] and r[3] > k[1] and r[2] < k[4] and r[4] > k[2] then
            info.cutTrimmed = (info.cutTrimmed or 0) + 1
            if k[1] > r[1] then nxt[#nxt + 1] = { r[1], r[2], k[1], r[4] } end
            if k[3] < r[3] then nxt[#nxt + 1] = { k[3], r[2], r[3], r[4] } end
            local ax0, ax1 = math.max(r[1], k[1]), math.min(r[3], k[3])
            if k[2] > r[2] then nxt[#nxt + 1] = { ax0, r[2], ax1, k[2] } end
            if k[4] < r[4] then nxt[#nxt + 1] = { ax0, k[4], ax1, r[4] } end
          else nxt[#nxt + 1] = r end
        end
        pieces = nxt
      end
      for _, r in ipairs(pieces) do
        if r[3] - r[1] >= 6 and r[4] - r[2] >= 6 then out.walls[#out.walls + 1] = { r[1], r[2], r[3], r[4], c[5] or sp.wallH or 40, l13cut = true } end
      end
    end
    for _, key in ipairs({ "walls", "levels", "ramps" }) do for _, w in ipairs(out[key] or {}) do w.l12 = true end end
    S.apply(g, out)
    info.plan = out
    M.stats.walls = M.stats.walls + #out.walls
  end
  if p.camCut and not g.camCut then g.camCut = copy(p.camCut) end
  -- legends13: the sculpted rock's PICTURE. polish/PolishSculpt.extend picks it from { polish.rock, dress.wall, dress.trim,
  -- dress.floor } with ipairs, which stops at a nil FIRST entry: a room without polish.rock drew no rock at all (the boxes
  -- are left out of the box drawing once sculpted) - the shaped rooms read as flat floor. The room's own rock picture is
  -- named here (dress.wall, else trim), so the sculpted surface is drawn.
  -- legends13 (POLISH r12's audit: "c SOUTH" camera-side screen-fill where the sculpted rock rises south of the walk): the
  -- camera-side slope of the sculpted rock per room (polish/PolishSculpt `rise`, default 0.8; ice_cave2 uses 0.45)
  if g.sculpt == nil then g.sculpt = { rise = p.rise or M.RISE } elseif type(g.sculpt) == "table" and g.sculpt.rise == nil then g.sculpt.rise = p.rise or M.RISE end
  if type(p.sculpt) == "table" and type(g.sculpt) == "table" then for k, v in pairs(p.sculpt) do g.sculpt[k] = v end end -- (per-room knobs: polish13's frame rule `over`, ...)
  if type(g.polish) == "table" and g.polish.rock == nil and type(g.dress) == "table" and (g.dress.wall or g.dress.trim) then
    g.polish.rock = g.dress.wall or g.dress.trim
    info.rockPicture = true
  end
  -- props / decals the new rock covers
  rec.props = rec.props or {}
  local function kept(id)
    if not id then return false end
    if id:find(M.CLIFF) then return true end
    for _, pat in ipairs(p.keepProps or {}) do if id == pat or id:find(pat) then return true end end
    return false
  end
  local dropIds = {}
  for _, id in ipairs(p.drop or {}) do dropIds[id] = true end
  local keepL = {}
  for _, pr in ipairs(rec.props) do
    local gone = pr.id and dropIds[pr.id]
    if not gone and spec and pr.x and pr.z and not kept(pr.id) and not touches(S, spec, pr.x, pr.z, p.touch or 10) then gone = true end
    if gone and not (pr.id and dropIds[pr.id]) and p.snap ~= false and not tostring(pr.id or ""):find(M.GENERATED) then
      local sx, sz = M.snapSpot(S, spec, pr.x, pr.z, M.autoKeep(rec))
      if sx then pr.x, pr.z = sx, sz; gone = false; info.snapped = (info.snapped or 0) + 1 end
    end
    if gone then info.dropped = info.dropped + 1; info.droppedIds = info.droppedIds or {}; info.droppedIds[#info.droppedIds + 1] = tostring(pr.id or pr.piece) else keepL[#keepL + 1] = pr end
  end
  rec.props = keepL
  for id, set in pairs(p.move or {}) do
    for _, pr in ipairs(rec.props) do if pr.id == id then for k, v in pairs(set) do pr[k] = v end end end
  end
  for _, a in ipairs(p.add or {}) do rec.props[#rec.props + 1] = copy(a); M.stats.added = M.stats.added + 1 end
  local look = rec.look
  if spec and type(look) == "table" and type(look.decals) == "table" then
    local keep = {}
    for _, d in ipairs(look.decals) do
      if d[1] and d[2] and not touches(S, spec, d[1], d[2], 4) then info.droppedDecals = info.droppedDecals + 1 else keep[#keep + 1] = d end
    end
    look.decals = keep
  end
  if p.look then
    rec.look = rec.look or {}
    for k, v in pairs(p.look) do
      local cur = rec.look[k]
      if type(v) == "table" and type(v[1]) == "table" then
        if type(cur) ~= "table" then cur = {}; rec.look[k] = cur end
        for _, e in ipairs(v) do cur[#cur + 1] = e end
      elseif cur == nil then rec.look[k] = v end
    end
  end
  M.stats.dropped = M.stats.dropped + info.dropped
  M.stats.decals = M.stats.decals + info.droppedDecals
  M.stats.rooms = M.stats.rooms + 1
  return true
end

return M
