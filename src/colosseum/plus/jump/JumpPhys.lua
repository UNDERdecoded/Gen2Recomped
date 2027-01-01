-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ JUMP round 1 (COLOSSEUM_PLUS.md 46): WES's JUMP - the PLAN (pure: no love.*).
--
-- A jump has a FIXED shape: take-off -> a ballistic arc (peak M.H above the take-off, M.D u of ground covered on the flat
-- in M.T s) -> landing. The planner simulates it at 120 Hz on the room's own collision BEFORE Wes leaves the ground, so a
-- jump that would end in a wall, in water, off the map or in a pit is never started (it becomes a HOP in place):
--   * AREA mode (the take-off or the flat landing spot inside one of the room's JUMP AREAS - `room.jump.areas`): the body
--     is tested at its real height - a raised surface (an HmGround level / ramp / lift, a road JUMP BLOCK) only stops the
--     body when its top is above the feet, so Wes can jump UP a ledge (to M.MAX_UP) and ACROSS a gap; a wall box / circle,
--     a dynamic collider (boulders, gates, cracks), a person, the room's bounds and deep water stop him at any height.
--     Landing = the feet reach a walkable floor while falling; a landing more than M.MAX_DROP below the take-off (a pit,
--     a chasm) or in water = no jump.
--   * WALK mode (everywhere else): the jump follows the WALKING rules (walls at the floor's height, a floor within a step
--     at every point) - a hop forward over ground Wes could walk; it can never cross a fence, a counter, a STRENGTH
--     ledge, a ROCK CLIMB face or a puzzle's gap (nothing gated by another ability opens to the jump).
-- The result is a list of samples { t, x, y, z } Wes follows (WesJump), the landing, and why.

local M = {}

M.H = 30          -- u: the arc's peak over the take-off (flat)
M.D = 72          -- u: ground covered by a forward jump on the flat
M.T = 0.66        -- s: time in the air on the flat
M.VH = M.D / M.T                 -- u/s along the ground
M.G = 8 * M.H / (M.T * M.T)      -- u/s2
M.VY = 4 * M.H / M.T             -- u/s at take-off
M.MAX_UP = 26     -- the highest ledge a jump lands on (design rule: <= the peak - 4)
M.MAX_DROP = 36   -- the deepest drop a jump may land at (a chasm is deeper: no jump into it)
M.STEP = 5        -- the field's step (FieldCollision.STEP)
-- obuild2 (user 2026-12-28: "if I jump on some foundations it still makes me phase through them ... as if it's preferring the
-- ground over the foundations"): a WALK-mode jump followed the ground within a step only, so a built top more than a step up
-- (an outpost foundation / deck on lower land) was never landed on - the flight walked into its side at ground level or
-- stopped at it. BUILT_LAND2: while the arc's feet are above such a top (a floor the outpost walk index answers, ft.ob2), the
-- flight goes onto it and comes down on it - the highest walkable surface at / below the feet wins. Natural ground is unchanged.
M.BUILT_LAND2 = true
M.DT = 1 / 120
M.MAX_TIME = 1.8

local sqrt, abs, max, min, floor = math.sqrt, math.abs, math.max, math.min, math.floor

-- ---- collision kinds ------------------------------------------------------------------------------------------------
local function hmg() local ok, G = pcall(require, "src.colosseum.plus.hm.HmGround"); return ok and G or nil end
local function tcClass() local ok, T = pcall(require, "src.colosseum.plus.road.TerrainCollision"); return ok and T or nil end

-- "hmg" (an HmGround room), "road" (the open terrain), "disc" (a disc room / a proxy over one)
function M.kind(c)
  if type(c) ~= "table" then return "none" end
  local hb = rawget(c, "hmBase") -- jump2: a road's terrain behind HmGround's proxy (PiecesField wraps it when a piece has a box)
  if hb and M.kind(hb) == "road" then return "road" end
  local G = hmg()
  if G and G.Coll and getmetatable(c) == G.Coll then return "hmg" end
  local T = tcClass()
  if T and getmetatable(c) == T then return "road" end
  if c.circles and c.sample and c.chunkAt then return "road" end
  return "disc"
end

local function inBox(b, x, z, r)
  return x + r > b[1] and x - r < b[3] and z + r > b[2] and z - r < b[4]
end
-- does a circle (x, z, r) overlap box b { x0, z0, x1, z1 }?
local function circleBox(b, x, z, r)
  local cx = max(b[1], min(b[3], x))
  local cz = max(b[2], min(b[4], z))
  return (x - cx) ^ 2 + (z - cz) ^ 2 < r * r - 1e-6
end
M.circleBox = circleBox

-- JUMP BLOCKS (roads: plus/jump/JumpBlocks; world shapes { x, z, r, top } or { box = {x0,z0,x1,z1}, top, frame? })
local function blockHit(b, x, z, r)
  if b.r then return (x - b.x) ^ 2 + (z - b.z) ^ 2 < (b.r + r) ^ 2 end
  if b.frame then x, z = b.frame:toLocal(x, z) end
  return circleBox(b.box, x, z, r)
end
local function blockInside(b, x, z)
  if b.r then return (x - b.x) ^ 2 + (z - b.z) ^ 2 <= b.r * b.r end
  if b.frame then x, z = b.frame:toLocal(x, z) end
  local q = b.box
  return x >= q[1] and x <= q[3] and z >= q[2] and z <= q[4]
end
M.blockHit, M.blockInside = blockHit, blockInside

-- the body (feet at y, radius r, height h) at (x, z) in the AIR: true = blocked
function M.wall3D(c, x, y, z, r, h, env)
  local kind = M.kind(c)
  if kind == "hmg" then
    local b = c.bounds
    if b and (x - r < b[1] or x + r > b[3] or z - r < b[2] or z + r > b[4]) then return true, "bounds" end
    for _, w in ipairs(c.boxes or {}) do if circleBox(w, x, z, r) then return true, "wall" end end
    local G = hmg()
    for _, s in pairs(c.dyn or {}) do
      if s.r then if (x - s.x) ^ 2 + (z - s.z) ^ 2 < (s.r + r) ^ 2 then return true, "dyn" end
      elseif circleBox(s, x, z, r) then return true, "dyn" end
    end
    local hit
    local function surf(s, kind2)
      if hit then return end
      if circleBox(s, x, z, r) then
        local cx, cz = max(s[1], min(s[3], x)), max(s[2], min(s[4], z))
        local top = (kind2 == "level") and s[5] or G.heightOf(s, kind2, cx, cz)
        if top > y + 0.5 then hit = "ledge" end
      end
    end
    for _, l in ipairs(c.levels or {}) do surf(l, "level") end
    for _, l in pairs(c.lifts or {}) do surf(l, "level") end
    for _, l in ipairs(c.ramps or {}) do surf(l, "ramp") end
    if hit then return true, hit end
  elseif kind == "road" then
    local proxy = c
    c = rawget(c, "hmBase") or c
    for id, s in pairs(rawget(proxy, "dyn") or {}) do -- (the proxy's dynamic colliders: walls at any height; SURF's water blocks are water, not walls, in the air)
      if proxy ~= c and not tostring(id):match("^surf_") then
        if s.r then if (x - s.x) ^ 2 + (z - s.z) ^ 2 < (s.r + r) ^ 2 then return true, "dyn" end
        elseif circleBox(s, x, z, r) then return true, "dyn" end
      end
    end
    local T = tcClass()
    local push = (T and T.pushWalls) or c.pushWalls
    -- jump2: in the AIR the road's water / lava push-outs do not hold the body (a jump crosses a river, a lagoon's gaps);
    -- a LANDING in water is still refused (walkableT: the water / shallow kinds)
    local stream = rawget(c, "stream")
    if stream then c.stream = nil end
    local okP, px, pz = pcall(push, c, x, y, z, r, h)
    if stream then c.stream = stream end
    if not okP then return true, "wall" end
    if abs(px - x) > 0.05 or abs(pz - z) > 0.05 then return true, "wall" end
    for _, b in ipairs((c._jump1 and c._jump1.blocks) or {}) do
      if b.top > y + 0.5 and blockHit(b, x, z, r) then return true, "block" end
    end
  else
    local px, pz = c:pushWalls(x, y, z, r, h)
    if abs(px - x) > 0.05 or abs(pz - z) > 0.05 then return true, "wall" end
  end
  -- people / extra blockers (env.cyls = { { x, z, r, y, h } })
  for _, n in ipairs(env and env.cyls or {}) do
    if (x - n[1]) ^ 2 + (z - n[2]) ^ 2 < (n[3] + r) ^ 2 and y < (n[4] or -1e9) + (n[5] or 1e9) and y + h > (n[4] or -1e9) then return true, "person" end
  end
  return false
end

-- a floor triangle record walkable? (FieldCollision's rule; the road's water / shallow kinds are not ground)
function M.walkableT(t, kind)
  if not t then return true end
  if t.ny and t.ny < 0.5 then return false end
  if kind == "road" and (t.kind == 5 or t.kind == 6) then return false end
  return true
end

-- ---- the plan --------------------------------------------------------------------------------------------------------
-- env = { coll, x, y, z, facing (deg), r, h, move (true = forward), inArea(x, z) -> bool, cyls }
-- -> plan { mode = "area" | "walk" | "hop", pts = { { t, x, y, z }, ... }, T, land = { x, y, z }, up, drop, why }
local function hopPlan(env, why)
  local pts = {}
  local T = 2 * M.VY / M.G
  local n = max(2, floor(T / M.DT + 0.5))
  for i = 0, n do
    local t = T * i / n
    pts[#pts + 1] = { t, env.x, env.y + max(0, M.VY * t - 0.5 * M.G * t * t), env.z }
  end
  return { mode = "hop", pts = pts, T = T, land = { env.x, env.y, env.z }, up = 0, drop = 0, why = why, dist = 0 }
end
M.hopPlan = hopPlan

local function arcY(t) return M.VY * t - 0.5 * M.G * t * t end
M.arcY = arcY

-- jump2 (user 2026-12-23: "jump should allow you to control his position while in the air"): THE FLIGHT from any moment
-- of a jump - M.plan (the take-off) and WesJump's steering (a re-plan each frame the stick changes the velocity) both use
-- it, so the ring, the take-off and the steered flight follow one rule. The horizontal velocity (vx, vz) holds (momentum)
-- unless a wall / person stops it: then the body SLIDES along it (the blocked axis' velocity is dropped - no sticking to a
-- wall). The landing rules are round 1's (area: a walkable floor within MAX_UP / MAX_DROP of the take-off, clear to stand;
-- walk: the walking rules under the arc). A flight that would end badly returns false + why: WesJump keeps the last good
-- flight then, so Wes can never be steered into water, a pit, a wall's top or off the map.
-- env = { coll, r, h, cyls, area (bool), y0 (the take-off's height), dt? }
-- s   = { x, y, z, vx, vz, vy (area), t (s since the take-off), gy (walk: the ground under the arc) }
-- -> true, flight { mode, pts = { { t, x, y, z, vx, vz, vy }, ... }, T (the landing's t), land = { x, y, z }, why, stopped }
--  | false, why
local function slide(blocked, x, z, vx, vz, dt)
  local nx, nz = x + vx * dt, z + vz * dt
  if not blocked(nx, nz) then return nx, nz, vx, vz, false end
  if vx ~= 0 and not blocked(nx, z) then return nx, z, vx, 0, true end
  if vz ~= 0 and not blocked(x, nz) then return x, nz, 0, vz, true end
  return x, z, 0, 0, true
end
M.slide = slide

-- obuild3 (user's report in OUTPOST-BUILD-2: a jump high over an NPC stopped short of him): PEOPLE ARE JUMPED OVER when the feet
-- clear the head all the way across. A cylinder with `top` (the head's height, WesJump.cylinders) lets the flight in only when,
-- at the speed it has, the feet are still over the head as it leaves on the far side - so nobody is landed on; and only
-- somebody Wes could also WALK around (a guard who fills a passage still stops him: nothing gated opens to the jump).
M.OVER3 = true
M.HEAD_GAP3 = 0.5
function M.roundabout(c, n, r, h, gy)
  local R = (n[3] or 0) + r + 1.5
  for _, side in ipairs({ 1, -1 }) do
    local clear = true
    for k = 0, 6 do -- (half way round, from the side the flight comes in on to the far one)
      local a = n.inA + side * k * math.pi / 6
      local x, z = n[1] + math.sin(a) * R, n[2] + math.cos(a) * R
      local okP, px, pz = pcall(c.pushWalls, c, x, gy, z, r, h)
      local okF, fy = pcall(c.floorAt, c, x, z, gy + M.STEP, M.STEP)
      if not okP or abs(px - x) > 0.3 or abs(pz - z) > 0.3 or not okF or not fy or abs(fy - gy) > 2 * M.STEP then clear = false; break end
    end
    if clear then return true end
  end
  return false
end
-- does person n stop the flight going (ox, oz) -> (nx, nz)? feet(dt) = the feet's height dt s from now
function M.personStops(env, n, ox, oz, nx, nz, vx, vz, feet, gy)
  local R = (n[3] or 0) + (env.r or 4)
  local dx, dz = nx - n[1], nz - n[2]
  if dx * dx + dz * dz >= R * R then return false end
  local top = n.top + M.HEAD_GAP3
  if feet(0) < top then return true end
  if (ox - n[1]) ^ 2 + (oz - n[2]) ^ 2 < R * R then return false end -- (over him already: let in below)
  local v2 = vx * vx + vz * vz
  if v2 < 1 then return true end
  local b = dx * vx + dz * vz
  local out = (-b + sqrt(max(0, b * b - v2 * (dx * dx + dz * dz - R * R)))) / v2
  if feet(out) < top then return true end
  if n.around == nil then n.inA = math.atan2(ox - n[1], oz - n[2]); n.around = M.roundabout(env.coll, n, env.r or 4, env.h or 17, gy) end
  return not n.around
end
-- the flight; one that would come down ON somebody (steered, or slid along a wall over his head) is planned again with people
-- as walls - or, begun over his head already, refused (WesJump keeps the flight it had, which does clear him)
function M.fly(env, s)
  local cyls = env.cyls
  if not (M.OVER3 and cyls) then return M.fly0(env, s) end
  local any, inside = false, false
  for _, n in ipairs(cyls) do
    if n.top then any = true; if s.y >= n.top and (s.x - n[1]) ^ 2 + (s.z - n[2]) ^ 2 < ((n[3] or 0) + (env.r or 4)) ^ 2 then inside = true end end
  end
  if not any then return M.fly0(env, s) end
  env.over3 = true
  local ok, fl = M.fly0(env, s)
  env.over3 = nil
  if ok then
    for _, n in ipairs(cyls) do
      if n.top and (fl.land[1] - n[1]) ^ 2 + (fl.land[3] - n[2]) ^ 2 < ((n[3] or 0) + (env.r or 4) - 0.05) ^ 2 and abs(fl.land[2] - (n.y or fl.land[2])) < n.top - (n.y or 0) then ok, fl = false, "lands on somebody"; break end
    end
  end
  if ok or inside then return ok, fl end
  return M.fly0(env, s)
end

function M.fly0(env, s) -- obuild3: (was M.fly)
  local over3, wallEnv = env.over3, env -- obuild3
  if over3 then local rest = {}; for _, n in ipairs(env.cyls) do if not n.top then rest[#rest + 1] = n end end; wallEnv = { cyls = rest } end -- obuild3: (wall3D reads the people only)
  local c = env.coll
  if not (c and c.floorAt) then return false, "no collision" end
  local kind = M.kind(c)
  local r, h = env.r or 4, env.h or 17
  local dt = env.dt or M.DT
  local y0 = env.y0 or s.y
  local x, y, z, vx, vz = s.x, s.y, s.z, s.vx or 0, s.vz or 0
  local t = s.t or 0
  local stopped = false
  if env.area then
    local vy = s.vy or M.VY
    local pts = { { t, x, y, z, vx, vz, vy } }
    local t1 = t + M.MAX_TIME
    while t < t1 do
      t = t + dt
      local yPrev = y
      vy = vy - M.G * dt
      y = y + vy * dt
      if vx ~= 0 or vz ~= 0 then
        local hit
        x, z, vx, vz, hit = slide(function(nx, nz)
          if over3 then for _, n in ipairs(env.cyls) do if n.top and M.personStops(env, n, x, z, nx, nz, vx, vz, function(d) return y + vy * d - 0.5 * M.G * d * d end, n.y or y0) then return true end end end -- obuild3
          return M.wall3D(c, nx, y, nz, r, h, wallEnv)
        end, x, z, vx, vz, dt)
        stopped = stopped or hit
      end
      if vy < 0 then
        local okF, fy, ft = pcall(c.floorAt, c, x, z, yPrev + 0.01, 0)
        if okF and fy and fy >= y then
          -- touched down
          if not M.walkableT(ft, kind) then return false, "lands on a slope / water" end
          if fy < y0 - M.MAX_DROP then return false, "too deep" end
          if fy > y0 + M.MAX_UP + 0.5 then return false, "too high" end
          -- the landing spot must be clear for a standing body (walls at the floor, people)
          if M.wall3D(c, x, fy + 0.6, z, r * 0.9, h, wallEnv) then return false, "no room to land" end -- obuild3: wallEnv (M.fly checks the people)
          pts[#pts + 1] = { t, x, fy, z, vx, vz, vy }
          return true, { mode = "area", pts = pts, T = t, land = { x, fy, z }, why = "landed", stopped = stopped }
        end
      end
      -- falling past a ledge's top with the body's edge over it (the centre still off it): eased back off the rim, the way
      -- it came (else a landing "in" the ledge's side) - a steered flight brushes rims often
      if vy < 0 and M.wall3D(c, x, y, z, r, h, wallEnv) then -- obuild3: wallEnv
        local sp = sqrt(vx * vx + vz * vz)
        local ux, uz = 0, 0
        if sp > 1e-3 then ux, uz = -vx / sp, -vz / sp end
        local freed = false
        local dirs = (sp > 1e-3) and { { ux, uz } } or {}
        for a = 0, 315, 45 do dirs[#dirs + 1] = { math.sin(math.rad(a)), math.cos(math.rad(a)) } end
        for _, d in ipairs(dirs) do
          for k = 1, math.ceil(r + 1) * 2 do
            local nx, nz = x + d[1] * k * 0.5, z + d[2] * k * 0.5
            if not M.wall3D(c, nx, y, nz, r, h, wallEnv) then x, z, freed = nx, nz, true; break end
          end
          if freed then break end
        end
        if not freed then return false, "caught on a rim" end
        vx, vz, stopped = 0, 0, true
      end
      if y < y0 - M.MAX_DROP - 2 then return false, "falls too far" end
      pts[#pts + 1] = { t, x, y, z, vx, vz, vy }
    end
    return false, "never lands"
  end
  -- WALK mode: the ground Wes could walk, the arc drawn over it
  local T = 2 * M.VY / M.G
  local gy = s.gy or y0
  local STEP = M.STEP
  local ab, raisedOn = gy, false -- obuild2: the arc's own ground (BUILT_LAND2: it stays while Wes comes down onto a built top)
  local pts = { { t, x, gy + max(0, arcY(t)), z, vx, vz, M.VY - M.G * t } }
  local function builtTop(nx, nz, still) -- obuild2: a built top (an outpost foundation / floor / deck: floorAt's ft.ob2) under the arc's feet -> its y
    if not M.BUILT_LAND2 then return nil end
    local feet = ab + max(0, arcY(t))
    local over = still and 0.01 or STEP -- (a move: a top out of step reach - the walk rule has the rest; held still / a re-plan: any top above the arc's ground - a re-plan's ground is y less the arc, under a top Wes is already on)
    if feet <= gy + over then return nil end
    local okB, by, bt = pcall(c.floorAt, c, nx, nz, feet - 50, 50) -- (the highest floor at / below the feet; as one 50 u reach so the walk index's no-drop rule - a step, not a fall - does not refuse a top far under the apex)
    if okB and by and type(bt) == "table" and bt.ob2 and by > gy + over and by <= feet + 0.01 then
      local okP2, px2, pz2 = pcall(c.pushWalls, c, nx, by, nz, r, h) -- (clear to stand up there)
      if okP2 and abs(px2 - nx) <= 0.3 and abs(pz2 - nz) <= 0.3 then M.builtLand2 = (M.builtLand2 or 0) + 1; return by end
    end
    return nil
  end
  do local by0 = builtTop(x, z, true); if by0 then gy, raisedOn = by0, true end end -- obuild2: a re-plan made over a built top (the feet still above it)
  while t < T - 1e-9 do
    t = min(T, t + dt)
    local moved = false -- obuild2
    if vx ~= 0 or vz ~= 0 then
      local fyAt = {}
      local function blocked(nx, nz)
        local okP, px, pz = pcall(c.pushWalls, c, nx, gy, nz, r, h)
        local by = builtTop(nx, nz) -- obuild2 (BUILT_LAND2)
        if by then fyAt[1], fyAt[2], fyAt[3], fyAt[4] = nx, nz, by, true; return false end
        if not okP or abs(px - nx) > 0.3 or abs(pz - nz) > 0.3 then return true end
        local okF, fy, ft = pcall(c.floorAt, c, nx, nz, gy, STEP)
        if not okF or not fy or not M.walkableT(ft, kind) or fy < gy - 40 then return true end
        if kind == "road" and fy > gy and not (type(ft) == "table" and (ft.ob2 or ft.jumpTop)) and require("src.colosseum.plus.road.BikeSlope1").wall(c, x, z, nx, nz) then return true end -- roadkit1: no hop up a cliff
        for _, n in ipairs(env.cyls or {}) do
          if over3 and n.top then -- obuild3: over his head, by the feet's height on the arc (this read the ground's height only)
            if M.personStops(env, n, x, z, nx, nz, vx, vz, function(d) return max(gy, ab + max(0, arcY(t + d))) end, gy) then return true end
          elseif (nx - n[1]) ^ 2 + (nz - n[2]) ^ 2 < (n[3] + r) ^ 2 and abs((n[4] or gy) - gy) < (n[5] or h) then return true end
        end
        fyAt[1], fyAt[2], fyAt[3], fyAt[4] = nx, nz, fy, false -- obuild2: [4] = a BUILT_LAND2 raise
        return false
      end
      local hit
      x, z, vx, vz, hit = slide(blocked, x, z, vx, vz, dt)
      stopped = stopped or hit
      if fyAt[1] == x and fyAt[2] == z then
        local ny = fyAt[3]
        if M.BUILT_LAND2 then -- obuild2: the arc's ground follows the walked ground, not a built top it came down onto
          if fyAt[4] then raisedOn = true
          elseif raisedOn and ny <= ab + 0.01 then raisedOn, ab = false, ny -- (back down to the arc's own ground: no pop - a ground between it and the top keeps the arc as it is)
          elseif not raisedOn then ab = ny end
        else ab = ny end
        gy = ny
        moved = true
      end
    end
    if not moved and not raisedOn then -- obuild2: still (a stopped / steered-still flight) over a built top: it is the ground (else the arc fell through it to the land)
      local by = builtTop(x, z, true)
      if by then gy, raisedOn = by, true end
    end
    pts[#pts + 1] = { t, x, max(gy, ab + max(0, arcY(t))), z, vx, vz, M.VY - M.G * t } -- obuild2: (ab = gy unless raised: as before)
  end
  pts[#pts][3] = gy
  return true, { mode = "walk", pts = pts, T = t, land = { x, gy, z }, why = stopped and "stopped" or "walked", stopped = stopped }
end

-- the take-off's flight mode: AREA when the take-off / the flat landing / the middle lies in a jump area
function M.areaFor(env, hx, hz)
  if M.kind(env.coll) == "disc" then return false end
  local inArea = env.inArea or function() return false end
  local x0, z0 = env.x, env.z
  return (inArea(x0, z0) or inArea(x0 + hx * M.D, z0 + hz * M.D) or inArea(x0 + hx * M.D * 0.5, z0 + hz * M.D * 0.5)) and true or false
end

function M.plan(env)
  local c = env.coll
  if not (c and c.floorAt) then return hopPlan(env, "no collision") end
  if not env.move then return hopPlan(env, "standing") end
  local fr = math.rad(env.facing or 0)
  local hx, hz = math.sin(fr), math.cos(fr)
  local x0, y0, z0 = env.x, env.y, env.z
  local area = M.areaFor(env, hx, hz)
  local fenv = { coll = c, r = env.r, h = env.h, cyls = env.cyls, area = area, y0 = y0 }
  local ok, fl = M.fly(fenv, { x = x0, y = y0, z = z0, vx = hx * M.VH, vz = hz * M.VH, vy = M.VY, t = 0, gy = y0 })
  if not ok then return hopPlan(env, fl) end
  local lx, ly, lz = fl.land[1], fl.land[2], fl.land[3]
  local why = fl.why
  if fl.mode == "walk" then why = fl.stopped and "stopped" or "walked" end
  return { mode = fl.mode, pts = fl.pts, T = fl.T, land = fl.land, up = ly - y0, drop = y0 - ly, dist = sqrt((lx - x0) ^ 2 + (lz - z0) ^ 2), why = why, area = area }
end

-- the plan's point at time t -> x, y, z, u (0..1 of the flight); jump2: a flight may start mid-jump (pts[1][1] > 0)
function M.at(plan, t)
  local pts = plan.pts
  local t0 = pts[1][1]
  if t <= t0 then local p = pts[1]; return p[2], p[3], p[4], (plan.T > 0) and t0 / plan.T or 0 end
  if t >= plan.T then local p = pts[#pts]; return p[2], p[3], p[4], 1 end
  -- samples are (nearly) evenly spaced: a guess, then a walk
  local n = #pts
  local i = max(1, min(n - 1, floor((t - t0) / (plan.T - t0) * (n - 1)) + 1))
  while i > 1 and pts[i][1] > t do i = i - 1 end
  while i < n - 1 and pts[i + 1][1] < t do i = i + 1 end
  local a, b = pts[i], pts[i + 1]
  local k = (b[1] > a[1]) and (t - a[1]) / (b[1] - a[1]) or 1
  return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, a[4] + (b[4] - a[4]) * k, t / plan.T
end

-- jump2: the flight's velocity at time t -> vx, vz, vy (the sample at / before t; a hop plan's samples carry none: 0, 0, arc)
function M.velAt(plan, t)
  local pts = plan.pts
  local best = pts[1]
  for i = 1, #pts do if pts[i][1] <= t then best = pts[i] else break end end
  return best[5] or 0, best[6] or 0, best[7] or (M.VY - M.G * t)
end

-- the plan's apex height above its start (for the camera / tests)
function M.apex(plan)
  local y0, top = plan.pts[1][3], -1e9
  for _, p in ipairs(plan.pts) do if p[3] > top then top = p[3] end end
  return top - y0
end

-- is the straight ground between two points walkable (the companions just walk then)? coll, a {x,y,z}, b {x,y,z}
function M.walkable(c, a, b, r)
  if not (c and c.floorAt and c.pushWalls) then return false end
  local d = sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2)
  local n = max(1, math.ceil(d / 4))
  local gy = a[2]
  for i = 1, n do
    local k = i / n
    local x, z = a[1] + (b[1] - a[1]) * k, a[3] + (b[3] - a[3]) * k
    local okP, px, pz = pcall(c.pushWalls, c, x, gy, z, r or 4, 17)
    if not okP or abs(px - x) > 0.5 or abs(pz - z) > 0.5 then return false end
    local okF, fy = pcall(c.floorAt, c, x, z, gy, M.STEP)
    if not okF or not fy or abs(fy - gy) > M.STEP then return false end
    gy = fy
  end
  return abs(gy - b[2]) <= M.STEP
end

-- a companion's hop: an arc from a to b (peak over the higher end) -> fn(u) -> x, y, z
function M.arc(a, b, lift)
  local top = max(a[2], b[2]) + (lift or 12)
  return function(u)
    u = max(0, min(1, u))
    local x = a[1] + (b[1] - a[1]) * u
    local z = a[3] + (b[3] - a[3]) * u
    -- a parabola through a (u 0), the top near the middle and b (u 1)
    local base = a[2] + (b[2] - a[2]) * u
    local mid = top - (a[2] + b[2]) / 2
    return x, base + 4 * mid * u * (1 - u), z
  end
end

return M
