-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE PARTNER'S VIEW OF A LIFT RIDE (PLAYTEST-O1C, -- pt_o1). No disc data here.
--
-- FOUND (two-client run o1lift2, Pyrite building lift 3F 140 <-> 1F 138): the rider's client runs models/LiftDoors
-- (OPEN clip, walk in, turn, CLOSE clip, ride, warp; on arrival ride, OPEN, walk out, CLOSE), but the other player's
-- client only sees the rider's ghost glide into the capsule and vanish - the capsule doors stay shut, so the ghost walks
-- through them (and walks out through them on arrival). The wire carries position + busy only (no lift phase), and an
-- older client could not send one anyway.
-- NOW (switch M.ON): each frame, for every lift link's door set in the viewer's room (not the one the viewer's own ride
-- is using), the ghosts' reported spots drive the same clips the rider's own client plays:
--   * a ghost coming within R_IN of the car spot: OPEN (the rider's doors open before he walks in);
--   * that ghost standing inside (R_STILL) for STILL s (the rider's 0.5 s turn): CLOSE; it then vanishes at the warp;
--   * a ghost first seen inside the car (it arrived from the other floor): shut, then OPEN after the arrival ride's
--     length (or as soon as it moves), and CLOSE once it has walked out past R_OUT;
--   * a ghost that leaves the room / the area with the doors open: CLOSE.
-- Cosmetic only: the doors' collision and every flag stay as they are (the viewer's own lift rides are LiftDoors').
-- RECONSTRUCTED: the radii / times are the port's (from the rider's own log: the walk-in starts 30 u out, the car spot
-- is the door row's joint, the walk-out ends 25-30 u out).

local M = {}
M.ON = true
M.R_IN = 22        -- u from the car spot: a ghost this close is walking in (doors open)
M.R_STILL = 8      -- u: inside the car
M.R_OUT = 24       -- u: walked out (doors close); > R_IN
M.STILL = 0.5      -- s standing inside before the doors close (LiftDoors' turn, M.TURN_TIME)
M.MOVED = 3        -- u: an arrived ghost moving this far has started its walk out
M.LEAD = 0.15      -- s: the arrival's doors open this much before the ride clip's end (the first sighting lags)
M.ARR_HOLD = 1.7  -- s after the first sighting: the rider's arrival holds the doors for the fade-in + floor load too
                   -- (run o1c_on: 2.3-2.6 s from his room load, his first spot reaches the viewer ~0.6 s after it)
M.SOUND = true
M.stats = { opens = 0, closes = 0, arrivals = 0, departures = 0 }

local function LD() return require("src.colosseum.models.LiftDoors") end
local function PA() return require("src.colosseum.models.PropAnim") end
local function LP() return require("src.colosseum.models.LiftPath1") end

local seen = setmetatable({}, { __mode = "k" }) -- ghost -> true (sighted before)

-- the room's lift door sets: { a, row, dir, J = {x, z} }
local function lifts(f)
  local c = f._liftView1
  if c and c.models == f.models and c.rec == f.rec then return c.list end
  local list = {}
  local okL, links = pcall(function() return f.events:links(f.rec) end)
  for _, k in ipairs(okL and links or {}) do
    local d = k.k == "lift" and f.props and f.props.doors and f.props.doors[k.lift]
    local a = d and d.a
    local row = a and a.doorRow
    if row and row.joint and row.open and row.open >= 0 and row.close and row.close >= 0 then
      pcall(LP().prepare, a) -- the car's real spot (the bake is 70 u off in 3F; models/LiftPath1)
      local open = LP().clipOf(a, row.open)
      local x, z
      if open then
        local tmp = { m = a.m, clip = open, frame = 0, x = a.x, y = a.y, z = a.z, facing = a.facing }
        local ok, jx, _, jz = pcall(LD().jointPos, tmp, row.joint)
        if ok then x, z = jx, jz end
        local mesh = a.m and a.m.mesh
        if a.clip and mesh then pcall(mesh.setPose, mesh, a.clip, a.frame or 0) end
      end
      if x then
        -- the arrival into this lift travels the other way from this link's departure (0 = up, 1 = down)
        local arr = (k.dir or 0) == 0 and row.clip6 or row.clip5
        local ac = LP().clipOf(a, arr) or LP().clipOf(a, row.clip5) or LP().clipOf(a, row.clip6)
        local alen = ac and math.max(0, (ac.frames or 1) - 1) / (LD().RATE or 30) or 2
        list[#list + 1] = { a = a, row = row, J = { x, z }, alen = alen, v = { state = "shut" } }
      end
    end
  end
  f._liftView1 = { models = f.models, rec = f.rec, list = list }
  return list
end

local function play(f, L, k)
  PA().hold(L.a, k, false)
  if M.SOUND then pcall(PA().sound, f, LD().SND.DOOR) end
  if k == L.row.open then M.stats.opens = M.stats.opens + 1 else M.stats.closes = M.stats.closes + 1 end
end

local function dist(g, L)
  if not (g and g.tx and g.tz) then return math.huge end
  local dx, dz = g.tx - L.J[1], g.tz - L.J[2]
  return math.sqrt(dx * dx + dz * dz)
end

local function alive(ghosts, g)
  for _, h in pairs(ghosts) do if h == g then return true end end
  return false
end

-- one frame (ColoOnline:postUpdate, after the ghosts moved)
function M.step(f, dt)
  if not M.ON or not (f and f.rec and f.props and f.events) then return end
  local ghosts = require("src.colosseum.online.ColoPresence").ghosts(f)
  local fresh = {}
  for _, g in pairs(ghosts) do if not seen[g] then seen[g] = true; fresh[g] = true end end
  local list = lifts(f)
  local mine = f._lift6 and f._lift6.a
  for _, L in ipairs(list) do
    local v = L.v
    if mine == L.a then
      L.v = { state = "shut" } -- the viewer's own ride owns these doors
    elseif v.state == "shut" then
      local best, bd = nil, math.huge
      for _, g in pairs(ghosts) do
        local d = dist(g, L)
        if fresh[g] and d <= M.R_STILL then
          L.v = { state = "arrive", g = g, t = 0, x0 = g.tx, z0 = g.tz }; best = nil
          M.stats.arrivals = M.stats.arrivals + 1
          break
        end
        if d <= M.R_IN and d < bd then best, bd = g, d end
      end
      if best then
        play(f, L, L.row.open)
        L.v = { state = "open", g = best, still = 0, lx = best.tx, lz = best.tz }
        M.stats.departures = M.stats.departures + 1
      end
    elseif v.state == "arrive" then
      local g = v.g
      if not alive(ghosts, g) then L.v = { state = "shut" }
      else
        v.t = v.t + (dt or 0)
        local mv = math.sqrt((g.tx - v.x0) ^ 2 + (g.tz - v.z0) ^ 2)
        if v.t >= math.max(0, math.max(L.alen, M.ARR_HOLD) - M.LEAD) or mv >= M.MOVED then
          play(f, L, L.row.open)
          L.v = { state = "out", g = g }
        end
      end
    elseif v.state == "open" then
      local g = v.g
      local d = alive(ghosts, g) and dist(g, L) or math.huge
      if d > M.R_OUT then
        play(f, L, L.row.close); L.v = { state = "shut" }
      else
        if math.abs(g.tx - v.lx) + math.abs(g.tz - v.lz) > 0.5 then v.still, v.lx, v.lz = 0, g.tx, g.tz
        else v.still = v.still + (dt or 0) end
        if d <= M.R_STILL and v.still >= M.STILL then
          play(f, L, L.row.close); L.v = { state = "rode", g = g }
        end
      end
    elseif v.state == "rode" then
      local g = v.g
      local d = alive(ghosts, g) and dist(g, L) or math.huge
      if d == math.huge then L.v = { state = "shut" } -- the warp: gone with the car
      elseif d > M.R_STILL + 6 then play(f, L, L.row.open); L.v = { state = "out", g = g } -- back out without riding
      end
    elseif v.state == "out" then
      local g = v.g
      local d = alive(ghosts, g) and dist(g, L) or math.huge
      if d > M.R_OUT then play(f, L, L.row.close); L.v = { state = "shut" } end
    end
  end
end

function M.hudLine()
  local s = M.stats
  return ("liftview1 open %d close %d arr %d dep %d"):format(s.opens, s.closes, s.arrivals, s.departures)
end

return M
