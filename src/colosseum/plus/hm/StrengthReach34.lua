-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STRENGTH r1 (COLOSSEUM_PLUS.md 34): the REACH CHECKER - pure Lua over a + room's own data (no love.*, tests and
-- scratch tools drive it). Two jobs:
--   1. M.reach(room, hms)    a flood fill of where Wes can walk in an ASSEMBLED room (ground = { ... }: the same
--                            HmGround collision the game uses - walls, blocks, levels, ramps, the south porch) with
--                            the room's HM obstacles in the way unless the HM set crosses them (crack: ROCK SMASH,
--                            boulder / crevice / step: STRENGTH, water: SURF, climb: ROCK CLIMB), from every entry.
--                            -> which doors / people / finds are reached. M.minHms(room) = the fewest HMs in badge
--                            order (0..8) that reach every door and person; dark / fog rooms add FLASH / DEFOG.
--   2. M.solve(room, goal)  a SOKOBAN search over the room's STRENGTH boulders (one 24 u push at a time, the game's
--                            rules: hm/HmObstacles.push + hm/Strength34): crevices filled, steps wedged, switches
--                            pressed. Proves a goal point can be reached, and (M.softlocks) that from EVERY state the
--                            search meets, Wes can still walk to a door (leaving the room resets the unsolved boulders).
-- Grid: 4 u cells; Wes's radius 4; a step of 5 u is walked (HmGround.STEP); a boulder is a 21 u square (r 10.5).

local G = require("src.colosseum.plus.hm.HmGround")

local M = {}
M.C = 4
M.WES_R = 4
M.BR = 10.5
M.CELL = 24
M.HM_ORDER = { "rock_smash", "strength", "flash", "surf", "rock_climb", "defog", "dive", "fly" }

local floor, abs, sqrt = math.floor, math.abs, math.sqrt

-- the HM set of the first n badges
function M.hmSet(n)
  local s = {}
  for i = 1, math.min(n or 0, #M.HM_ORDER) do s[M.HM_ORDER[i]] = true end
  return s
end

-- ---- the grid ----------------------------------------------------------------------------------------------------
-- a static grid of the room: free[k] / h[k] for every cell (k = i + j * nx, 0-based i, j)
function M.grid(room, extraRamps)
  local g = type(room.ground) == "table" and room.ground or nil
  if not g then return nil, "no assembled ground" end
  local def = g
  if extraRamps and #extraRamps > 0 then
    def = setmetatable({ ramps = {} }, { __index = g })
    for _, r in ipairs(g.ramps or {}) do def.ramps[#def.ramps + 1] = r end
    for _, r in ipairs(extraRamps) do def.ramps[#def.ramps + 1] = r end
  end
  local coll = G.newColl(def)
  coll.relief = nil
  local b = coll.bounds
  local C = M.C
  local x0, z0 = b[1], b[2]
  local nx, nz = math.max(1, floor((b[3] - b[1]) / C)), math.max(1, floor((b[4] - b[2]) / C))
  local gr = { room = room, coll = coll, x0 = x0, z0 = z0, nx = nx, nz = nz, free = {}, h = {} }
  for j = 0, nz - 1 do
    for i = 0, nx - 1 do
      local cx, cz = x0 + (i + 0.5) * C, z0 + (j + 0.5) * C
      local h = coll:floorAt(cx, cz, 1e9, 0)
      local px, pz = coll:pushWalls(cx, h, cz, M.WES_R)
      local k = i + j * nx
      gr.h[k] = h
      gr.free[k] = abs(px - cx) < 0.5 and abs(pz - cz) < 0.5
    end
  end
  return gr
end

function M.cellOf(gr, x, z)
  local i, j = floor((x - gr.x0) / M.C), floor((z - gr.z0) / M.C)
  if i < 0 or j < 0 or i >= gr.nx or j >= gr.nz then return nil end
  return i + j * gr.nx, i, j
end
function M.centre(gr, k) local i, j = k % gr.nx, floor(k / gr.nx); return gr.x0 + (i + 0.5) * M.C, gr.z0 + (j + 0.5) * M.C end

-- a blocker list -> a cell set (cells whose centre is within Wes's radius of the shape)
local function blockCells(gr, shapes)
  local set = {}
  local C, R = M.C, M.WES_R
  for _, s in ipairs(shapes) do
    local bx0, bz0, bx1, bz1
    if s.r then bx0, bz0, bx1, bz1 = s.x - s.r, s.z - s.r, s.x + s.r, s.z + s.r else bx0, bz0, bx1, bz1 = s[1], s[2], s[3], s[4] end
    local i0, j0 = floor((bx0 - R - gr.x0) / C), floor((bz0 - R - gr.z0) / C)
    local i1, j1 = floor((bx1 + R - gr.x0) / C), floor((bz1 + R - gr.z0) / C)
    for j = math.max(0, j0), math.min(gr.nz - 1, j1) do
      for i = math.max(0, i0), math.min(gr.nx - 1, i1) do
        local cx, cz = gr.x0 + (i + 0.5) * C, gr.z0 + (j + 0.5) * C
        local hit
        if s.r then hit = (cx - s.x) ^ 2 + (cz - s.z) ^ 2 < (s.r + R) ^ 2
        else
          local qx, qz = math.max(bx0, math.min(bx1, cx)), math.max(bz0, math.min(bz1, cz))
          hit = (cx - qx) ^ 2 + (cz - qz) ^ 2 < R * R
        end
        if hit then set[i + j * gr.nx] = true end
      end
    end
  end
  return set
end
M.blockCells = blockCells

-- flood from start cells over free cells not in `blocked` (heights within a step)
function M.flood(gr, starts, blocked, win)
  local seen, q, n = {}, {}, 0
  for _, k in ipairs(starts) do if k and gr.free[k] and not (blocked and blocked[k]) and not seen[k] then seen[k] = true; q[#q + 1] = k end end
  local head = 1
  local nx = gr.nx
  while head <= #q do
    local k = q[head]; head = head + 1; n = n + 1
    local i, j = k % nx, floor(k / nx)
    local hk = gr.h[k]
    for d = 1, 4 do
      local ii, jj = i, j
      if d == 1 then ii = i + 1 elseif d == 2 then ii = i - 1 elseif d == 3 then jj = j + 1 else jj = j - 1 end
      if ii >= (win and win[1] or 0) and jj >= (win and win[2] or 0) and ii <= (win and win[3] or nx - 1) and jj <= (win and win[4] or gr.nz - 1) then
        local kk = ii + jj * nx
        if not seen[kk] and gr.free[kk] and not (blocked and blocked[kk]) and abs(gr.h[kk] - hk) <= G.STEP + 0.5 then
          seen[kk] = true; q[#q + 1] = kk
        end
      end
    end
  end
  return seen, n
end

-- the nearest free, unblocked cell to (x, z) within rad u
function M.nearFree(gr, x, z, rad, blocked, seen)
  local best, bd
  local C = M.C
  for dz = -rad, rad, C do
    for dx = -rad, rad, C do
      local k = M.cellOf(gr, x + dx, z + dz)
      if k and gr.free[k] and not (blocked and blocked[k]) and (not seen or seen[k]) then
        local d = dx * dx + dz * dz
        if not bd or d < bd then best, bd = k, d end
      end
    end
  end
  return best
end

-- ---- obstacles by HM ------------------------------------------------------------------------------------------------
-- the shapes an HM obstacle blocks Wes with (the game's colliders: HmObstacles.shapeOf, Strength34)
local function obstacleShape(o)
  if o.kind == "crack" then return { x = o.x, z = o.z, r = 10 } end
  if o.kind == "boulder" then return { o.x - M.BR, o.z - M.BR, o.x + M.BR, o.z + M.BR } end
  if o.kind == "crevice" then local w, d = (o.w or 24) / 2, (o.d or 24) / 2; return { o.x - w, o.z - d, o.x + w, o.z + d } end
  if o.kind == "water" or o.kind == "deep" then return { x = o.x, z = o.z, r = o.r or 24 } end
  if o.kind == "gate" then
    local w, d = (o.w or 40) / 2, (o.d or 8) / 2
    if abs(math.sin(math.rad(o.f or 0))) > 0.7 then w, d = d, w end
    return { o.x - w, o.z - d, o.x + w, o.z + d }
  end
  return nil
end
M.obstacleShape = obstacleShape

-- which HM crosses an obstacle (nil = not an HM matter: quest gates / type puzzles open by play)
function M.needOf(room, o)
  if o.kind == "crack" then return "rock_smash" end
  if (o.kind == "boulder" or o.kind == "crevice") and o.free then return nil end -- cpmine5: `free` boulders / their crevice: a no-HM puzzle (mine/MineSluice5 proves it)
  if o.kind == "boulder" or o.kind == "crevice" then return "strength" end
  if o.kind == "water" then return "surf" end
  if o.kind == "deep" then return "surf" end
  if o.kind == "gate" then
    -- a gate a boulder's switch opens needs STRENGTH; any other gate opens by the quest / puzzle
    for _, s in ipairs(room.obstacles or {}) do
      if s.kind == "switch" and s.opens == o.id and not s.step then return "strength" end
    end
    return nil
  end
  return nil
end

-- the people / doors / finds of a room as targets { kind, id, x, z, required }
function M.targets(room)
  local t = {}
  for _, d in ipairs(room.doors or {}) do t[#t + 1] = { kind = "door", id = d.id, x = d.x, z = d.z, required = true, to = d.to } end
  for _, n in ipairs(room.npcs or {}) do t[#t + 1] = { kind = "npc", id = n.id, x = n.x, z = n.z, required = not n.optional } end
  for _, f in ipairs(room.finds or {}) do t[#t + 1] = { kind = "find", id = f.id, x = f.x, z = f.z, required = false } end
  -- triggers: quest steps (cairns, calls, the way-in beats) are required; an `aid` spot (the + heal / help points) is not
  for _, tr in ipairs(room.triggers or {}) do
    if tr.x and tr.z then t[#t + 1] = { kind = "trigger", id = tr.id, x = tr.x, z = tr.z, required = not tostring(tr.id):match("aid") } end
  end
  return t
end

-- the room's static blockers for an HM set (+ `solved`: crevices filled / steps wedged)
function M.blockers(room, hms, opts)
  local shapes = {}
  for _, o in ipairs(room.obstacles or {}) do
    local need = M.needOf(room, o)
    local s = obstacleShape(o)
    local crossed = need and hms[need]
    if o.kind == "gate" and not need then crossed = true end -- (a quest gate: open by play)
    if s and not crossed then shapes[#shapes + 1] = s end
  end
  if opts and opts.props then for _, p in ipairs(room.props or {}) do local sh = M.propShape(p); if sh then shapes[#shapes + 1] = sh end end end
  if opts and type(opts.extra) == "function" then for _, sh in ipairs(opts.extra(room, hms) or {}) do shapes[#shapes + 1] = sh end end -- ranger1: the no-HM ranger obstacles (relay / jet / bramble) block unless their call is held (ranger/RangerReach1)
  return shapes
end

-- a placed prop's collider, as assets/PiecesField makes it (the catalog's cut box stands in for the cut's bounds):
-- solid unless `solid = false`; "auto" = a cylinder 0.85 of the footprint's short half; { "cyl", r }; { "box", w, d }
function M.propShape(p)
  if p.solid == false or type(p.piece) ~= "string" then return nil end
  local okC, def = pcall(function() return require("src.colosseum.plus.assets.Catalog").get(p.piece) end)
  if not (okC and type(def) == "table") then return nil end
  local sc = tonumber(p.scale) or 1
  local c = p.coll ~= nil and p.coll or def.coll
  if c == "none" or c == false then return nil end
  if type(c) == "table" and c[1] == "cyl" then return { x = p.x, z = p.z, r = (c.r or 4) * sc } end
  if type(c) == "table" and c[1] == "box" and c.w then
    local w, d = (c.w or 4) * sc, (c.d or 4) * sc
    if floor(((p.f or 0) % 180 + 45) / 90) % 2 == 1 then w, d = d, w end
    local q, ox, oz = floor(((p.f or 0) + 45) / 90) % 4, (c.x or 0) * sc, (c.z or 0) * sc -- cpcoll1: the box's own middle, turned as assets/Pieces.boxAt turns it
    if q == 1 then ox, oz = oz, -ox elseif q == 2 then ox, oz = -ox, -oz elseif q == 3 then ox, oz = -oz, ox end
    return { p.x + ox - w, p.z + oz - d, p.x + ox + w, p.z + oz + d }
  end
  local b = def.box
  if type(b) ~= "table" or not b[6] then return { x = p.x, z = p.z, r = 4 } end
  local w, d = math.abs(b[4] - b[1]) / 2 * sc, math.abs(b[6] - b[3]) / 2 * sc
  return { x = p.x, z = p.z, r = math.max(1, math.min(40, math.min(w, d) * 0.85)) }
end

-- STEP sites need STRENGTH: the level they reach counts as walled off without it (its own slot's ramp is the way up)
local function stepRamps(room)
  local out = {}
  for _, o in ipairs(room.obstacles or {}) do
    if o.kind == "stepslot" then out[#out + 1] = M.slotRamp(o) end
  end
  return out
end

-- the ramp a wedged boulder makes: the slot's 24 u cell, rising toward the ledge (o.f = the bearing from the slot to the
-- ledge, snapped to quarter turns; o.h = the ledge's height)
function M.slotRamp(o)
  local q = floor(((o.f or 0) % 360 + 45) / 90) % 4
  local w = M.CELL / 2
  local x0, z0, x1, z1 = o.x - w, o.z - w, o.x + w, o.z + w
  local hh = o.h or 16
  if q == 0 then return { x0, z0, x1, z1 + 1, 0, hh, axis = "z" }      -- the ledge to +z
  elseif q == 2 then return { x0, z0 - 1, x1, z1, hh, 0, axis = "z" }  -- the ledge to -z
  elseif q == 1 then return { x0, z0, x1 + 1, z1, 0, hh, axis = "x" }  -- the ledge to +x
  end
  return { x0 - 1, z0, x1, z1, hh, 0, axis = "x" }                     -- the ledge to -x
end

-- reach with an HM set: { seen, targets = { t.reached } }
function M.reach(room, hms, opts)
  opts = opts or {}
  local ramps = (hms.strength and not opts.noSteps) and stepRamps(room) or nil
  local gr, why = M.grid(room, ramps)
  if not gr then return nil, why end
  local blocked = blockCells(gr, M.blockers(room, hms, opts))
  local starts = {}
  for _, e in ipairs(room.entries or {}) do starts[#starts + 1] = M.nearFree(gr, e[1], e[3], 16, blocked) end
  local seen = M.flood(gr, starts, blocked)
  -- ROCK CLIMB faces (with the set) and LIFTS (always: a lift is a machine, not an HM): the low and high spots join
  -- (repeat the flood from the far side until nothing new joins)
  local joins = {}
  for _, o in ipairs(room.obstacles or {}) do
    if o.kind == "climb" and hms.rock_climb then
      local r = math.rad(o.f or 0)
      local nx, nz = math.sin(r), math.cos(r)
      joins[#joins + 1] = { M.nearFree(gr, o.x + nx * 13, o.z + nz * 13, 12, blocked), M.nearFree(gr, o.x - nx * (o.d or 20), o.z - nz * (o.d or 20), 12, blocked) }
    elseif o.kind == "lift" then
      -- the cells round the lift's platform at its two heights
      local w, d = (o.w or 30) / 2 + 6, (o.d or 30) / 2 + 6
      local set = {}
      for _, yy in ipairs({ o.y0 or 0, o.y1 or 30 }) do
        for dz = -d, d, M.C do for dx = -w, w, M.C do
          local k = M.cellOf(gr, o.x + dx, o.z + dz)
          if k and gr.free[k] and not blocked[k] and abs(gr.h[k] - yy) <= G.STEP then set[#set + 1] = k end
        end end
      end
      joins[#joins + 1] = set
    end
  end
  for _ = 1, 6 do
    local more, grew = {}, false
    for _, set in ipairs(joins) do
      local any = false
      for _, k in pairs(set) do if seen[k] then any = true end end
      if any then for _, k in pairs(set) do if not seen[k] then grew = true end; more[#more + 1] = k end end
    end
    if not grew then break end
    for _, k in ipairs(starts) do more[#more + 1] = k end
    seen = M.flood(gr, more, blocked)
  end
  local out = { seen = seen, grid = gr, targets = {} }
  for _, t in ipairs(M.targets(room)) do
    -- a door stands in its exit band (often past the walls): reached if Wes gets within 26 u; a person within 18 u
    local rad = t.kind == "door" and 26 or 18
    t.reached = M.nearFree(gr, t.x, t.z, rad, blocked, seen) ~= nil
    out.targets[#out.targets + 1] = t
  end
  return out
end

-- the fewest HMs (badge order) for every required target; + the soft needs (dark: FLASH 3, fog: DEFOG 6)
function M.minHms(room, opts)
  local soft = 0
  if room.dark then soft = 3 end
  if room.fog then soft = math.max(soft, 6) end
  local missing
  for n = 0, #M.HM_ORDER do
    local r = M.reach(room, M.hmSet(n), opts)
    if not r then return nil, "no ground" end
    missing = {}
    for _, t in ipairs(r.targets) do if t.required and not t.reached then missing[#missing + 1] = t.kind .. ":" .. tostring(t.id) end end
    if #missing == 0 then return math.max(n, soft), n, soft end
  end
  return 99, 99, soft, missing
end

-- ---- the PROGRESSION AUDIT (the user's rule of 2026-12-19: HMs 1-4 reach and finish every pre-credits area) -----
-- The pre-credits + rooms by STAGE (the HMs a player can hold when the room's chapter is open; 16.2 / 16.3 / 3.3):
-- 0 = before badge 1 (P1-P2, I1-I3, gym 1), 1 = ROCK SMASH (I4, gym 2), 2 = + STRENGTH (I5, LQ01, gym 3, the
-- Northreach), 3 = + FLASH (I6, I6b, I7, LQ02, LQ03, gym 4), 4 = + SURF (I8; the roads' side caves and the quarry
-- trail, open any time before the credits). `main` = a chapter's own rooms (its way on must open by its stage);
-- the others are optional side areas (they may wait for a later HM, never past HM 4).
M.STAGES = {
  { "^plus:p1_", 0, true }, { "^plus:i1_", 0, true }, { "^plus:i2_", 0, true }, { "^plus:i3_", 0, true }, { "^plus:gym1_", 0, true },
  { "^plus:pyrite_market$", 0, false }, { "^plus:phenac_canal$", 0, false },
  { "^plus:i4_", 1, true }, { "^plus:relic_circle$", 1, true }, { "^plus:agate_daycare$", 1, false }, { "^plus:gym2_", 1, true },
  { "^plus:i5_", 2, true }, { "^plus:lq01_", 2, true }, { "^plus:gym3_", 2, true }, { "^plus:ice_", 2, false },
  { "^plus:i6_", 3, true }, { "^plus:i7_", 3, true }, { "^plus:lq02_", 3, true }, { "^plus:lq03_", 3, true }, { "^plus:annex_", 3, true },
  { "^plus:gym4_", 3, true },
  { "^plus:i8_", 4, true }, { "^plus:r%d_", 4, false }, { "^plus:hm_lab$", 4, false }, { "^plus:hm_cave$", 4, false },
}
function M.stageOf(id)
  for _, s in ipairs(M.STAGES) do if tostring(id):match(s[1]) then return s[2], s[3] end end
  return nil
end
-- -> rows { id, stage, main, hm5 = { targets that need HM 5-8 }, late = { main: targets past the stage's HMs },
--    unmodelled = { targets no HM set reaches: rides, lifts, puzzles this checker does not model } }
function M.audit(c)
  local rows = {}
  local ids = {}
  for id, r in pairs(c.rooms) do if M.stageOf(id) and type(r.ground) == "table" then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local room = c.rooms[id]
    local stage, main = M.stageOf(id)
    local function missing(n)
      local r = M.reach(room, M.hmSet(n))
      local out = {}
      for _, t in ipairs(r and r.targets or {}) do
        -- a door into a room that is not pre-credits (a later chapter's way in) is not this room's business
        local later = t.kind == "door" and t.to and type(t.to.room) == "string" and t.to.room:sub(1, 5) == "plus:" and not M.stageOf(t.to.room)
        if t.required and not later and not t.reached then out[t.kind .. ":" .. tostring(t.id)] = true end
      end
      return out
    end
    local m8, m4, mS = missing(8), missing(4), missing(stage)
    local row = { id = id, stage = stage, main = main, hm5 = {}, late = {}, unmodelled = {} }
    for k in pairs(m4) do if m8[k] then row.unmodelled[#row.unmodelled + 1] = k else row.hm5[#row.hm5 + 1] = k end end
    if main then for k in pairs(mS) do if not m4[k] then row.late[#row.late + 1] = k end end end
    -- soft needs: a dark room wants FLASH (3), a fog room DEFOG (6)
    if room.dark and stage < 3 and main then row.late[#row.late + 1] = "dark room (FLASH, HM 3)" end
    if room.fog then row.hm5[#row.hm5 + 1] = "fog room (DEFOG, HM 6)" end
    for _, l in ipairs({ row.hm5, row.late, row.unmodelled }) do table.sort(l) end
    rows[#rows + 1] = row
  end
  return rows
end

-- ---- the SOKOBAN search (STRENGTH puzzles) ----------------------------------------------------------------------
-- room's boulders / crevices / steps / switches / gates; goal = { x, z } (a point Wes must reach) or a function(state)
-- opts.maxStates (default 20000). Returns { solved, states, path, softlocks = { state keys with no door } }
function M.solve(room, goal, opts)
  opts = opts or {}
  local hms = opts.hms or M.hmSet(4)
  local boulders, crevices, slots, switches, gates = {}, {}, {}, {}, {}
  for _, o in ipairs(room.obstacles or {}) do
    if o.kind == "boulder" then boulders[#boulders + 1] = o
    elseif o.kind == "crevice" then
      -- one entry per 24 u cell (hm/Strength34.cells): each fills on its own
      local w, d = o.w or M.CELL, o.d or M.CELL
      local nx, nz = math.max(1, floor(w / M.CELL + 0.5)), math.max(1, floor(d / M.CELL + 0.5))
      for j = 0, nz - 1 do for i = 0, nx - 1 do
        crevices[#crevices + 1] = { id = o.id .. "#" .. (#crevices + 1), kind = "crevice", w = M.CELL, d = M.CELL,
          x = o.x - (nx * M.CELL) / 2 + (i + 0.5) * M.CELL, z = o.z - (nz * M.CELL) / 2 + (j + 0.5) * M.CELL }
      end end
    elseif o.kind == "stepslot" then slots[#slots + 1] = o
    elseif o.kind == "switch" and not o.step then switches[#switches + 1] = o
    elseif o.kind == "gate" then gates[o.id] = o end
  end
  -- static obstacles (all but boulders / crevices / switch gates, crossed by the HM set)
  local static = {}
  for _, o in ipairs(room.obstacles or {}) do
    if o.kind ~= "boulder" and o.kind ~= "crevice" then
      local need = M.needOf(room, o)
      local s = obstacleShape(o)
      if s and o.kind == "gate" then
        local bySwitch = false
        for _, sw in ipairs(switches) do if sw.opens == o.id then bySwitch = true end end
        if bySwitch then s = nil end -- (handled per state)
        if s and not need then s = nil end
      end
      if s and not (need and hms[need]) then static[#static + 1] = s end
    end
  end
  if opts.props ~= false then for _, p in ipairs(room.props or {}) do local sh = M.propShape(p); if sh then static[#static + 1] = sh end end end
  local grids = {}
  local function gridFor(wedged)
    local key = table.concat(wedged, ",")
    if grids[key] then return grids[key] end
    local ramps = {}
    for _, id in ipairs(wedged) do for _, s in ipairs(slots) do if s.id == id then ramps[#ramps + 1] = M.slotRamp(s) end end end
    local gr = M.grid(room, ramps)
    gr.static = blockCells(gr, static)
    grids[key] = gr
    return gr
  end
  -- a state: pos[i] = { x, z } | "fill:<crevice>" | "wedge:<slot>"; wes = a cell
  local function dynShapes(st)
    local sh = {}
    for i, b in ipairs(boulders) do local p = st.pos[i]; if type(p) == "table" then sh[#sh + 1] = { p[1] - M.BR, p[2] - M.BR, p[1] + M.BR, p[2] + M.BR } end end
    for _, c in ipairs(crevices) do if not st.filled[c.id] then sh[#sh + 1] = obstacleShape(c) end end
    for _, sw in ipairs(switches) do
      local g = gates[sw.opens]
      if g then
        local pressed = false
        for i = 1, #boulders do local p = st.pos[i]; if type(p) == "table" and (p[1] - sw.x) ^ 2 + (p[2] - sw.z) ^ 2 < 64 then pressed = true end end
        if not pressed and not st.latched[sw.id] then sh[#sh + 1] = obstacleShape(g) end
      end
    end
    return sh
  end
  local function wedgedList(st)
    local w = {}
    for i = 1, #boulders do local p = st.pos[i]; if type(p) == "string" and p:sub(1, 6) == "wedge:" then w[#w + 1] = p:sub(7) end end
    table.sort(w)
    return w
  end
  -- opts.window = { x0, z0, x1, z1 }: the search stays inside it (a site's corner of a big room); reaching its rim
  -- counts as reaching the rest of the room (the caller checks the rim is the room's open floor)
  local win
  local function winOf(gr)
    if not opts.window then return nil end
    local w = opts.window
    return { math.max(0, floor((w[1] - gr.x0) / M.C)), math.max(0, floor((w[2] - gr.z0) / M.C)),
      math.min(gr.nx - 1, floor((w[3] - gr.x0) / M.C)), math.min(gr.nz - 1, floor((w[4] - gr.z0) / M.C)) }
  end
  local function region(st)
    local gr = gridFor(wedgedList(st))
    win = win or winOf(gr)
    local dyn = blockCells(gr, dynShapes(st))
    local blocked = setmetatable({}, { __index = function(_, k) return gr.static[k] or dyn[k] end })
    local seen = M.flood(gr, { st.wes }, blocked, win)
    return seen, gr, blocked
  end
  local function atRim(seen, gr)
    if not win then return false end
    for k in pairs(seen) do
      local i, j = k % gr.nx, floor(k / gr.nx)
      if i == win[1] or i == win[3] or j == win[2] or j == win[4] then return true end
    end
    return false
  end
  local function key(st, seen)
    local parts = {}
    for i = 1, #boulders do local p = st.pos[i]; parts[i] = type(p) == "table" and (floor(p[1] + 0.5) .. ":" .. floor(p[2] + 0.5)) or p end
    local m
    for k in pairs(seen) do if not m or k < m then m = k end end
    local l = {}
    for id in pairs(st.latched) do l[#l + 1] = id end
    table.sort(l)
    return table.concat(parts, "|") .. "#" .. tostring(m) .. "#" .. table.concat(l, ",")
  end
  -- start
  local gr0 = gridFor({})
  local st0 = { pos = {}, filled = {}, latched = {}, wes = nil }
  for i, b in ipairs(boulders) do st0.pos[i] = { b.x, b.z } end
  do
    local dyn = blockCells(gr0, dynShapes(st0))
    local blocked = setmetatable({}, { __index = function(_, k) return gr0.static[k] or dyn[k] end })
    if opts.start then st0.wes = M.nearFree(gr0, opts.start[1], opts.start[2], 16, blocked)
    else local e = room.entries[opts.entry or 1]; st0.wes = M.nearFree(gr0, e[1], e[3], 16, blocked) end
  end
  local doors = {}
  for _, d in ipairs(room.doors or {}) do doors[#doors + 1] = d end
  local function reachedPoint(seen, gr, blocked, x, z, rad) return M.nearFree(gr, x, z, rad or 18, blocked, seen) ~= nil end
  local function isGoal(st, seen, gr, blocked)
    if type(goal) == "function" then return goal(st, seen, gr, blocked) end
    return reachedPoint(seen, gr, blocked, goal.x, goal.z, goal.r or 18)
  end
  local q, head, visited = { st0 }, 1, {}
  local outOf, parents, order = {}, {}, {}
  local res = { solved = false, states = 0, softlocks = {} }
  local maxS = opts.maxStates or 20000
  while head <= #q and res.states < maxS do
    local st = q[head]; head = head + 1
    local seen, gr, blocked = region(st)
    local k = key(st, seen)
    if st.parent then parents[k] = parents[k] or {}; parents[k][st.parent] = true end
    if not visited[k] then
      visited[k] = true
      order[#order + 1] = k
      res.states = res.states + 1
      -- a way out of the room from here? (leaving resets every unsolved boulder)
      local out = atRim(seen, gr)
      if not out then for _, d in ipairs(doors) do if reachedPoint(seen, gr, blocked, d.x, d.z, 26) then out = true; break end end end
      outOf[k] = out
      if not res.solved and isGoal(st, seen, gr, blocked) then res.solved = true; res.path = st.path or {}; if not opts.exhaust then break end end
      -- every push
      for i, b in ipairs(boulders) do
        local p = st.pos[i]
        if type(p) == "table" then
          for d = 1, 4 do
            local dx, dz = 0, 0
            if d == 1 then dx = 1 elseif d == 2 then dx = -1 elseif d == 3 then dz = 1 else dz = -1 end
            local sx, sz = p[1] - dx * (M.BR + M.WES_R + 2), p[2] - dz * (M.BR + M.WES_R + 2)
            local sk = M.cellOf(gr, sx, sz)
            if sk and seen[sk] then
              local tx, tz = p[1] + dx * M.CELL, p[2] + dz * M.CELL
              local ok, result = M.canPush(room, gr, st, boulders, i, tx, tz, crevices, slots, static, p)
              if ok and win then
                local ti, tj = floor((tx - gr.x0) / M.C), floor((tz - gr.z0) / M.C)
                if ti <= win[1] + 1 or tj <= win[2] + 1 or ti >= win[3] - 1 or tj >= win[4] - 1 then ok = false end
              end
              if ok then
                local ns = { pos = {}, filled = {}, latched = {}, wes = sk, path = {}, parent = k }
                for j2, v in ipairs(st.pos) do ns.pos[j2] = v end
                for id, v in pairs(st.filled) do ns.filled[id] = v end
                for id, v in pairs(st.latched) do ns.latched[id] = v end
                for n2, v in ipairs(st.path or {}) do ns.path[n2] = v end
                ns.path[#ns.path + 1] = ("%s %s"):format(b.id, (dx == 1 and "+x") or (dx == -1 and "-x") or (dz == 1 and "+z") or "-z")
                if result == "fill" then
                  for _, c in ipairs(crevices) do
                    if not st.filled[c.id] and abs(c.x - tx) <= 6 and abs(c.z - tz) <= 6 then ns.filled[c.id] = true; ns.pos[i] = "fill:" .. c.id end
                  end
                elseif type(result) == "string" and result:sub(1, 6) == "wedge:" then ns.pos[i] = result
                else ns.pos[i] = { tx, tz } end
                -- a switch with a flag latches
                for _, sw in ipairs(switches) do
                  if sw.flag and type(ns.pos[i]) == "table" and (tx - sw.x) ^ 2 + (tz - sw.z) ^ 2 < 64 then ns.latched[sw.id] = true end
                end
                -- Wes stands where the boulder stood (he walked after it)
                ns.wes = M.cellOf(gr, p[1], p[2]) or sk
                q[#q + 1] = ns
              end
            end
          end
        end
      end
    end
  end
  res.exhausted = head > #q
  -- soft-locks: explored states from which no chain of pushes leads to a state with a way out (a state at the
  -- search's frontier, never expanded, counts as fine)
  local good = {}
  local stack = {}
  for _, k in ipairs(order) do if outOf[k] then good[k] = true; stack[#stack + 1] = k end end
  for i = head, #q do -- (the frontier: queued, not expanded)
    local p = q[i].parent
    if p and not good[p] then good[p] = true; stack[#stack + 1] = p end
  end
  while #stack > 0 do
    local k = table.remove(stack)
    for pk in pairs(parents[k] or {}) do if not good[pk] then good[pk] = true; stack[#stack + 1] = pk end end
  end
  for _, k in ipairs(order) do if not good[k] then res.softlocks[#res.softlocks + 1] = k end end
  return res
end

-- can boulder i go to (tx, tz)? -> ok, "move" | "fill" | "wedge:<slot>"
function M.canPush(room, gr, st, boulders, i, tx, tz, crevices, slots, static, from)
  -- a crevice that takes it (the target cell is the crevice's own)
  for _, c in ipairs(crevices) do
    if not st.filled[c.id] and abs(c.x - tx) <= 6 and abs(c.z - tz) <= 6 then return true, "fill" end
  end
  local coll = gr.coll
  if not coll:clear(tx, tz, M.BR, nil, 0) then return false end
  -- other boulders, unfilled crevices, static obstacles
  for j, q in ipairs(boulders) do
    local p = st.pos[j]
    if j ~= i and type(p) == "table" and abs(p[1] - tx) < 2 * M.BR and abs(p[2] - tz) < 2 * M.BR then return false end
  end
  for _, c in ipairs(crevices) do
    if not st.filled[c.id] then
      local s = obstacleShape(c)
      if tx + M.BR > s[1] and tx - M.BR < s[3] and tz + M.BR > s[2] and tz - M.BR < s[4] then return false end
    end
  end
  for _, s in ipairs(static) do
    if s.r then if (tx - s.x) ^ 2 + (tz - s.z) ^ 2 < (s.r + M.BR) ^ 2 then return false end
    elseif tx + M.BR > s[1] and tx - M.BR < s[3] and tz + M.BR > s[2] and tz - M.BR < s[4] then return false end
  end
  for _, s in ipairs(slots) do
    local taken = false
    for j = 1, #boulders do if st.pos[j] == "wedge:" .. s.id then taken = true end end
    if not taken and (s.x - tx) ^ 2 + (s.z - tz) ^ 2 < 9 then return true, "wedge:" .. s.id end -- league2: the game's own rule (hm/Strength34.landed wedges within 3 u; the old +-6 u box let the solver wedge a boulder the game leaves standing - played: vr_gallery)
  end
  return true, "move"
end

return M
