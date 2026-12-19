-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ GROUDON round 1 (the LIGHT agent line): LQ04 "The Dry Season" - THE DEEP LAVA CAVERN under the INNER VOLCANO
-- (COLOSSEUM_PLUS.md 22). The PURE rules of its puzzles (no love, no field: the tests run them as they are):
--
--   CRUST TIMING (the Cinder Rift): plates of cooling crust on a lava river. Each plate runs its own cycle - crusted
--     (dark, walkable) for `solid` seconds, then molten (glowing, blocked) for the rest of `period`; `phase` shifts it.
--     The last `warn` seconds of the crust glow first. A plate melting under Wes drops him back to the last safe ground.
--   THE SLUICES (the Sluice Gallery): the magma from the gallery's fall runs through a NETWORK of sluice gates; at each
--     gate the gate's + var (0 / 1) picks a branch; the flow ends in ONE channel (or the drain). Exactly one channel is
--     ever hot, so an island always has a cool side (never a soft-lock). A channel the flow has left needs `cool`
--     seconds before its crust holds.
--   THE HEAT (the Obsidian Hall): a meter (0..100) that fills while Wes is on hot ground and drains in the cool seeps.
--     The LEAD changes how fast it fills: a LIGHT lead x0.6, RADIANT (or better) x0.45, a WATER-type lead x0.55, a
--     LIGHT or better WATER-type x0.4 (LightRules' tiers: tier >= 1 / >= 2, never == 2). At 100 the heat drives Wes back
--     to the last seep (10 % max HP from each standing POKeMON, never below 1 HP).
--   THE VALVES (the Magma Lab's intake): three lines of the heat drain, each with a gauge. "Vent the fullest line first":
--     opening the line that reads highest sets it to 0 and SPILLS into the next closed line (A -> B -> C -> A); opening a
--     lower one is a BLOWBACK (every valve shut again, the readings back to the start). All three vented = the drain stops.
-- Original code, no disc data.

local M = {}

-- ---- crust timing ------------------------------------------------------------------------------------------------
-- -> "crust" | "warn" | "molten", the seconds left in this state
function M.crustState(c, t)
  local period = c.period or 6
  local solid = c.solid or period * 0.6
  local warn = c.warn or 1.2
  local k = ((t or 0) + (c.phase or 0)) % period
  if k < solid - warn then return "crust", solid - warn - k end
  if k < solid then return "warn", solid - k end
  return "molten", period - k
end
function M.walkable(c, t) return M.crustState(c, t) ~= "molten" end
-- the first time >= t0 at which a plate is crust (for the tests: a crossing exists)
function M.nextCrust(c, t0)
  for i = 0, 2000 do local t = t0 + i * 0.05; if M.crustState(c, t) == "crust" then return t end end
  return nil
end
function M.inRect(x, z, r) return x >= math.min(r[1], r[3]) and x <= math.max(r[1], r[3]) and z >= math.min(r[2], r[4]) and z <= math.max(r[2], r[4]) end
-- a plate record's rect (list form { x0, z0, x1, z1 } or named fields)
function M.rect(c) return { c.x0 or c[1], c.z0 or c[2], c.x1 or c[3], c.z1 or c[4] } end

-- ---- the sluice network ------------------------------------------------------------------------------------------
-- net = { start = "g1", gates = { g1 = { var = "lq04.g1", [0] = "n", [1] = "g2" }, ... } }; nodes that are not gates
-- are channels (or "drain"). getVar(name) -> 0 / 1. Returns the channel the flow ends in and the gates it passed.
function M.flowEnd(net, getVar)
  local node, path = net.start, {}
  for _ = 1, 16 do
    local g = net.gates and net.gates[node]
    if not g then return node, path end
    path[#path + 1] = node
    local v = tonumber(getVar(g.var)) or 0
    node = g[v == 1 and 1 or 0]
  end
  return nil, path
end
-- every channel of a network (the gates' branches that are not gates)
function M.channels(net)
  local out, seen = {}, {}
  for _, g in pairs(net.gates or {}) do
    for _, b in ipairs({ g[0], g[1] }) do if b and not (net.gates[b]) and not seen[b] then seen[b] = true; out[#out + 1] = b end end
  end
  table.sort(out)
  return out
end

-- ---- the heat meter ----------------------------------------------------------------------------------------------
M.HEAT = { plain = 1.0, light = 0.6, radiant = 0.45, water = 0.55, lightWater = 0.4 }
-- tier = the lead's Light tier (0..3), water = the lead is WATER-type
function M.heatMult(tier, water)
  tier = tonumber(tier) or 0
  if water and tier >= 1 then return M.HEAT.lightWater end
  if tier >= 2 then return M.HEAT.radiant end
  if water then return M.HEAT.water end
  if tier >= 1 then return M.HEAT.light end
  return M.HEAT.plain
end
-- one step: h = 0..100, hot / cool = where Wes is, fill = seconds a plain lead takes from 0 to 100, cool = seconds a
-- seep takes from 100 to 0. Returns the new heat and true when it overflowed (100 reached)
function M.heatStep(h, dt, mult, hot, cool, fill, coolT)
  h = h or 0
  if cool then h = h - 100 * dt / (coolT or 2.5)
  elseif hot then h = h + 100 * dt * (mult or 1) / (fill or 5) end
  if h < 0 then h = 0 end
  if h >= 100 then return 100, true end
  return h, false
end
-- how far (u) Wes can run on hot ground from cold at `speed` u/s with a lead's multiplier
function M.reach(mult, fill, speed) return (fill or 5) / (mult or 1) * (speed or 70) end
-- the overheat's cost on one member: 10 % of its max HP, never below 1 (a fainted one is left alone)
function M.burn(m, frac)
  if type(m) ~= "table" or m.egg then return 0 end
  local hp, max = tonumber(m.hp) or 0, tonumber(m.max or m.maxHp) or 0
  if hp <= 1 or max <= 0 then return 0 end
  local d = math.max(1, math.floor(max * (frac or 0.1)))
  if hp - d < 1 then d = hp - 1 end
  return d
end

-- ---- the pressure valves -----------------------------------------------------------------------------------------
M.VALVES = { "A", "B", "C" }
M.VALVE_START = { A = 5, B = 6, C = 4 } -- the right order is B, C, A (the readings alone say B, A, C)
M.SPILL = 3
-- the readings after the valves in `order` (a string like "AB") were opened in that order
function M.pressure(order, start, spill)
  start = start or M.VALVE_START
  spill = spill or M.SPILL
  local P, open = {}, {}
  for _, v in ipairs(M.VALVES) do P[v] = start[v] end
  for i = 1, #(order or "") do
    local v = order:sub(i, i)
    open[v] = true
    P[v] = 0
    -- the spill runs on round the ring to the next line still shut
    local idx
    for j, w in ipairs(M.VALVES) do if w == v then idx = j end end
    for s = 1, #M.VALVES - 1 do
      local w = M.VALVES[(idx - 1 + s) % #M.VALVES + 1]
      if not open[w] then P[w] = P[w] + spill; break end
    end
  end
  return P, open
end
-- open valve v after `order`: -> "ok" (the new order) | "blowback" | "open" (already) | "done" (all three)
function M.openValve(order, v, start, spill)
  order = order or ""
  local P, open = M.pressure(order, start, spill)
  if open[v] then return "open", order end
  local hi = -1
  for _, w in ipairs(M.VALVES) do if not open[w] and P[w] > hi then hi = P[w] end end
  if P[v] < hi then return "blowback", "" end
  local o2 = order .. v
  if #o2 >= #M.VALVES then return "done", o2 end
  return "ok", o2
end
-- the one right order from the start (for the tests / the hint board)
function M.solution(start, spill)
  local order = ""
  for _ = 1, #M.VALVES do
    local P, open = M.pressure(order, start, spill)
    local best, hi = nil, -1
    for _, w in ipairs(M.VALVES) do if not open[w] and P[w] > hi then best, hi = w, P[w] end end
    order = order .. best
  end
  return order
end

-- ---- conditions (PlusCond-like, over a store: flags / vars) -------------------------------------------------------
function M.test(c, store)
  if c == nil then return true end
  if c == true or c == false then return c end
  if type(c) ~= "table" then return false end
  if c.all then for _, x in ipairs(c.all) do if not M.test(x, store) then return false end end; return true end
  if c.any then for _, x in ipairs(c.any) do if M.test(x, store) then return true end end; return false end
  if c["not"] ~= nil then return not M.test(c["not"], store) end
  if c.flag then
    local ok, v = pcall(store.flag, store, c.flag)
    v = ok and v and true or false
    if c.is == false then return not v end
    return v
  end
  if c.var then
    local ok, v = pcall(store.var, store, c.var)
    v = ok and v or nil
    if v == nil then v = c.default end
    if c.eq ~= nil then return v == c.eq end
    if c.ge ~= nil then return (tonumber(v) or 0) >= c.ge end
    return v ~= nil and v ~= 0 and v ~= false
  end
  return false
end

return M
