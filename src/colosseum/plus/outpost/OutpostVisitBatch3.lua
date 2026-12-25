-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ONLINE-BASES-3 (COLOSSEUM_PLUS.md 43.51, tag "-- obase3"): THE PHONE BUDGET FOR SOLID VISITED BASES.
-- Since obase1 a visited base is SOLID: every piece is its own road decor actor (one draw call each), so a road with a few
-- visited bases cost hundreds of calls - on a phone the visit budget (OutpostVisit.PHONE_BUDGET) had to cut bases short.
-- Now each visited base's STATIC pieces are baked into per-base batches (road/RoadMerge.bakeMulti, grouped exactly like your
-- own base: OutpostChunks.batches - cell, storey band, LOD class, tint) over frames inside the device's bake budget
-- (OutpostPerf / OutpostData4.BUDGETS bakeMs), and drawn one call per material, culled by the view frustum and the LOD
-- class's distance. The member actors are marked `merged` (the road's decor draw skips them) only while their batch draws.
-- Never batched (they stay their own actors): door pieces + warp doors (the hinged leaves / OutpostDoor14), room furniture
-- in the pocket (draws only inside its room), basement pieces, mirrored pieces, machines / powered pieces, game objects,
-- the size marker. INDOORS (OutpostIndoor14 cuts a house's ceiling / roof per actor): a batch touching the house's box
-- (IN.box + PAD) draws its members one by one again while Wes is inside, so the cut still works.
-- M.ON = false = obase1's single draws. The planning (M.eligible / M.plan) is pure and tested.

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.ON = true
M.MIN = 2     -- fewer members than this in a group: left as single draws
M.CELL = 4096 -- the grouping cell (u): a whole plot (OutpostChunks' 64 u cells are for re-baking one edit's cell)
M.PAD = 8     -- u around the indoor box that un-merges a batch
M.stats = { bases = 0, batches = 0, members = 0, single = 0, bakes = 0, bakeMs = 0, bakeMsMax = 0, calls = 0, culled = 0, lodSkip = 0, split = 0, err = nil }

local max, min = math.max, math.min
local function now() if love and love.timer then return love.timer.getTime() end return os.clock() end
local function CH() return require("src.colosseum.plus.outpost.OutpostChunks") end

-- pure: may this visited piece be batched? (p = the owner's piece, bd = its build def, dy = actor height - datum)
function M.eligible(p, bd, dy, a)
  if not (p and bd and a) then return false end
  if bd.machine or bd.game or (D.POWER and D.POWER.use and D.POWER.use[bd.id]) then return false end
  if p.mx then return false end
  local id = tostring(bd.id or p.b or "")
  if id:find("door", 1, true) or bd.door then return false end
  local D14 = require("src.colosseum.plus.outpost.OutpostData14")
  if id == D14.SIZE_ID or D14.isWarp(id) then return false end
  if type(dy) == "number" and (dy >= (D14.POCKET or 2600) - 50 or dy < -1) then return false end
  return a.m ~= nil
end

-- pure: the base's bake groups -> { { recs, tint, cls } } (OutpostChunks.batches' cells flattened), + the count left single
function M.plan(items, budget)
  local recs = {}
  for _, it in ipairs(items or {}) do
    if M.eligible(it.p, it.bd, it.dy, it.a) then recs[#recs + 1] = { p = it.p, bd = it.bd, actor = it.a } end
  end
  local out, single = {}, 0
  -- a visited base never re-bakes per edit (it is rebuilt whole), so its groups are coarse: the whole plot is one cell and
  -- storeys are not split (only LOD class + tint, then maxMembers / maxVerts) - a small hut is 1-3 calls, not one per storey
  local B2 = {}
  for k, v in pairs(budget or CH().budget()) do B2[k] = v end
  B2.band = false
  local C = CH()
  local cell0 = C.CELL
  C.CELL = M.CELL
  local okP, cells = pcall(C.batches, recs, B2)
  C.CELL = cell0
  if not okP then error(cells, 0) end
  local keys = {}
  for k in pairs(cells) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    for _, sub in ipairs(cells[k]) do
      if #sub.recs >= M.MIN then out[#out + 1] = sub else single = single + #sub.recs end
    end
  end
  return out, single
end

-- OutpostVisit.build's "-- obase3" lines: g.vb3 = { { a, p, bd, dy } } collected while the base spawned -> the bake queue
function M.queue(g)
  if not (M.ON and g and g.vb3) then return end
  local ok, B = pcall(function() return require("src.colosseum.plus.outpost.OutpostPerf").budget() end)
  local plan, single = M.plan(g.vb3, ok and B or nil)
  g.vbQ, g.vbBatches, g.vbSingle = plan, {}, single
  M.stats.bases = M.stats.bases + 1
end

function M.release(g)
  if not g then return end
  for _, b in ipairs(g.vbBatches or {}) do
    for _, a in ipairs(b.members) do a.merged = nil end
    if b.obj and b.obj.mesh then pcall(b.obj.mesh.release, b.obj.mesh); b.obj.mesh = nil end
  end
  g.vbBatches, g.vbQ = {}, nil
end

-- per frame (OutpostVisit.tick): bake within the device's budget (always at least one group)
function M.bakeStep(ghosts, st, ms)
  if not M.ON then return 0 end
  if not ms then local ok, B = pcall(function() return require("src.colosseum.plus.outpost.OutpostPerf").budget() end); ms = (ok and B and B.bakeMs) or 4 end
  local t0, n = now(), 0
  local RM = require("src.colosseum.plus.road.RoadMerge")
  for _, g in ipairs(ghosts or {}) do
    while g.vbQ and #g.vbQ > 0 do
      if n > 0 and (now() - t0) * 1000 >= ms then return n end
      local sub = table.remove(g.vbQ, 1)
      local members = {}
      local lx0, lz0, lx1, lz1 = math.huge, math.huge, -math.huge, -math.huge
      for _, r in ipairs(sub.recs) do
        local a = r.actor
        members[#members + 1] = a
        local lx, lz = a.x or 0, a.z or 0
        if st and st.frame then lx, lz = st.frame:toLocal(lx, lz) end
        lx0, lz0, lx1, lz1 = min(lx0, lx), min(lz0, lz), max(lx1, lx), max(lz1, lz)
      end
      local tb = now()
      local ok, obj, box = pcall(RM.bakeMulti, members)
      if ok and obj then
        g.vbBatches[#g.vbBatches + 1] = { obj = obj, box = box, members = members, m = members[1].m, tint = sub.tint, cls = sub.cls, lbox = { lx0 - 24, lz0 - 24, lx1 + 24, lz1 + 24 } }
        M.stats.bakes = M.stats.bakes + 1
      else M.stats.err = tostring(obj) end
      local d = (now() - tb) * 1000
      M.stats.bakeMs, M.stats.bakeMsMax = d, max(M.stats.bakeMsMax, d)
      n = n + 1
    end
  end
  return n
end

-- does the batch touch the indoor box (road-local)?
local function touchesIndoor(b, IN, FP)
  local x = IN and IN.inside and IN.box
  if not x then return false end
  if FP and FP.shown and FP.shown() then return false end -- (first person: OutpostFirst16 cuts nothing)
  local l, P = b.lbox, M.PAD
  return not (l[3] < x[1] - P or l[1] > x[3] + P or l[4] < x[2] - P or l[2] > x[4] + P)
end

-- the 3D pass (OutpostVisit.draw3d): the merged batches; members marked merged only while their batch draws
function M.draw(ghosts, vp, view, opts)
  if not M.ON then return 0 end
  local C = CH()
  local okB, B = pcall(function() return require("src.colosseum.plus.outpost.OutpostPerf").budget() end)
  B = (okB and B) or C.budget()
  local ex, ey, ez = C.eyeOf(view)
  local P = (B.cull ~= false) and C.planes(vp) or nil
  local IN = package.loaded["src.colosseum.plus.outpost.OutpostIndoor14"]
  local o = {}
  for k, v in pairs(opts or {}) do o[k] = v end
  o.view, o.noSort = view, true
  local G = love.graphics
  local calls, culled, lodSkip, split, nb, nm, single = 0, 0, 0, 0, 0, 0, 0
  for _, g in ipairs(ghosts or {}) do
    single = single + (g.vbSingle or 0)
    for _, bt in ipairs(g.vbBatches or {}) do
      nb, nm = nb + 1, nm + #bt.members
      local sp = touchesIndoor(bt, IN, package.loaded["src.colosseum.plus.outpost.OutpostFirst16"])
      for _, a in ipairs(bt.members) do a.merged = (not sp) or nil end
      if sp then split = split + 1
      elseif bt.obj and bt.box then
        local b = bt.box
        local far = C.farOf(B, bt.cls)
        local skip = false
        if ex then
          local dx = max(b[1] - ex, 0, ex - b[4])
          local dy = max(b[2] - ey, 0, ey - b[5])
          local dz = max(b[3] - ez, 0, ez - b[6])
          if dx * dx + dy * dy + dz * dz > far * far then lodSkip = lodSkip + 1; skip = true end
        end
        if not skip and P and C.boxOut(P, b) then culled = culled + 1; skip = true end
        if not skip then
          for _, p in ipairs(bt.obj.parts) do local s = p.src; if s then p.diffuseLit, p.diffuse, p.image = s.diffuseLit, s.diffuse, s.image end end
          o.lights = bt.m and bt.m.rec and bt.m.rec.lights
          if bt.tint then G.setColor(bt.tint[1], bt.tint[2], bt.tint[3], 1) end
          local okD, nC = pcall(bt.obj.draw, bt.obj, vp, o)
          if bt.tint then G.setColor(1, 1, 1, 1) end
          if not okD then M.stats.err = tostring(nC) end
          calls = calls + ((okD and tonumber(nC)) or 0)
        end
      end
    end
  end
  M.stats.calls, M.stats.culled, M.stats.lodSkip, M.stats.split, M.stats.batches, M.stats.members, M.stats.single = calls, culled, lodSkip, split, nb, nm, single
  return calls
end

return M
