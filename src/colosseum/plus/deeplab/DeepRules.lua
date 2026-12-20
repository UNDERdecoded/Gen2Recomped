-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ REGISTEEL round 1 (the LIGHT agent line): LQ12 "The Deep Lab" - RUSTGATE's DEEP LAB under the mine
-- (COLOSSEUM_PLUS.md 8 LQ12, 9 #5, 28). The PURE rules of its security puzzles (no love, no field: the tests run them):
--
--   THE STEEL SHUTTERS (the upper floor): each shutter's reader scans the party's STANDING POKeMON for the STEEL type.
--     rule "any"  = one STEEL type standing; "lead" = the party's first standing POKeMON is a STEEL type; "lead_hub" = a
--     STEEL lead AND the security hub re-keyed (the takeover's first step). A party with NO STEEL type at all gets the
--     lab's TEST UNIT (a loan STEEL POKeMON at the reader - never a soft-lock); a party with a STEEL type that is not at
--     the head must put it there (the party menu's SWITCH).
--   THE MAGNET PLATES (the magnet gallery): a grid of cells - floor, rock, GAP (the old stope's drop), CHARGE POSTS and
--     MAGNET PLATES (a polarity n / s and an arrow). Wes carries a charge (n / s, swapped at a post - the start cell is one
--     too, so a charge brought in from an earlier visit never strands him). Stepping onto a
--     plate of the OPPOSITE polarity: it holds him like floor (attraction). Onto a plate of the SAME polarity: it REPELS
--     him along its arrow - he flies on over gap cells, a same-polarity plate he meets turns him along its own arrow, he
--     lands on the first floor / post / goal cell or opposite plate; flying into rock or off the grid over a gap = the
--     FALL (back to the last post, a scrape - never a soft-lock). A wall right after a plate just stops him on it.
--   THE LASER CURTAINS (the laser hall): the lab's PULSE EMITTER fires every `period` s; each curtain goes dark for a
--     WINDOW after its own offset from the pulse. The window grows with the lead's Light: plain x1, LIGHT (tier >= 1)
--     x1.6, RADIANT or better (tier >= 2) x2.2 (LightRules' tiers, read only). A curtain lighting up round Wes = the alarm
--     (back to the last bay, a jolt). The RADIANT overdrive of the emitter (the takeover's second step) drops them all.
--   THE BALANCE VAULT (the weight vault): a beam on a pivot with four pans at -2, -1, +1, +2 and a rack of steel ingots
--     marked 1..6. The vault's lock opens when the beam is LEVEL (the turning moments cancel: sum(mass x arm) = 0) AND the
--     load on the pans equals the dial's reading. One ingot is carried at a time.
--   THE SEALED HEART (the test chamber): REGISTEEL's heart (7.7: sealed) opens for the plan's ritual power -
--     LightRules.radiantsNeeded(m) RADIANT POKeMON when the roster row names it (R6), otherwise the ritual's own rule:
--     1 RADIANT or 3 LIGHT (LightData ritual).
-- Original code, no disc data.

local M = {}

-- ---- conditions (the same small evaluator as LavaRules: flags / vars over a store) ------------------------------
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

-- ---- the steel shutters ---------------------------------------------------------------------------------------------
M.STEEL = 8
-- members = { { types = { t1, t2 }, hp, egg, level, name } } in party order; hub = the security hub re-keyed
-- -> ok, why ("open" | "no_steel" | "not_lead" | "hub" ), loan (true when the lab's test unit stood in)
function M.shutter(rule, members, hub)
  local standing, steelAt = {}, nil
  for _, m in ipairs(members or {}) do
    if not m.egg and (m.hp or 1) > 0 then
      standing[#standing + 1] = m
      local t = m.types or {}
      if (t[1] == M.STEEL or t[2] == M.STEEL) and not steelAt then steelAt = #standing end
    end
  end
  local loan = steelAt == nil
  if rule == "any" then return true, "open", loan end
  if rule == "lead" or rule == "lead_hub" then
    if not loan and steelAt ~= 1 then return false, "not_lead", false end
    if rule == "lead_hub" and not hub then return false, "hub", loan end
    return true, "open", loan
  end
  return false, "rule", loan
end

-- ---- the magnet plates ----------------------------------------------------------------------------------------------
M.DIRS = { ["^"] = { -1, 0 }, ["v"] = { 1, 0 }, ["<"] = { 0, -1 }, [">"] = { 0, 1 } } -- { dRow, dCol }; row 1 = north
-- rows = { "## .. n> __ ...", ... } (north first; 2-char tokens split by spaces)
function M.parseGrid(rows)
  local g = { h = #rows, w = 0, cells = {}, posts = {} }
  for r, line in ipairs(rows) do
    g.cells[r] = {}
    local c = 0
    for tok in line:gmatch("%S+") do
      c = c + 1
      local a, b = tok:sub(1, 1), tok:sub(2, 2)
      local cell
      if tok == "##" then cell = { kind = "rock" }
      elseif tok == "__" then cell = { kind = "gap" }
      elseif tok == ".." then cell = { kind = "floor" }
      elseif tok == "CC" then cell = { kind = "post" }; g.posts[#g.posts + 1] = { r, c }
      elseif tok == "GG" then cell = { kind = "goal" }; g.goal = { r, c }
      elseif tok == "SS" then cell = { kind = "start" }; g.start = { r, c }
      elseif (a == "n" or a == "s") and M.DIRS[b] then cell = { kind = "plate", pol = a, dir = b }
      else error("deep grid: bad cell '" .. tok .. "' at row " .. r) end
      g.cells[r][c] = cell
    end
    if c > g.w then g.w = c end
  end
  return g
end
function M.cell(g, r, c) local row = g.cells[r]; return row and row[c] or nil end
local function landing(k) return k == "floor" or k == "post" or k == "goal" or k == "start" end
-- the repel ride from a same-polarity plate at (r, c): -> { path = { {r, c}, ... }, r, c, fall = bool }
function M.slide(g, r, c, charge)
  local path = { { r, c } }
  local cur = M.cell(g, r, c)
  local d = M.DIRS[cur.dir]
  local cr, cc = r, c
  local overGap = false
  local seen = {}
  for _ = 1, 400 do
    local key = cr * 1000 + cc * 4 + (d[1] + 1) * 2 + (d[2] + 1)
    if seen[key] then return { path = path, r = cr, c = cc, fall = true, loop = true } end
    seen[key] = true
    local nr, nc = cr + d[1], cc + d[2]
    local n = M.cell(g, nr, nc)
    if not n or n.kind == "rock" then
      if overGap then return { path = path, r = cr, c = cc, fall = true } end
      return { path = path, r = cr, c = cc, fall = false }
    end
    path[#path + 1] = { nr, nc }
    cr, cc = nr, nc
    if n.kind == "gap" then overGap = true
    elseif n.kind == "plate" then
      overGap = false
      if n.pol ~= charge then return { path = path, r = nr, c = nc, fall = false } end
      d = M.DIRS[n.dir]
    elseif landing(n.kind) then return { path = path, r = nr, c = nc, fall = false } end
  end
  return { path = path, r = cr, c = cc, fall = true, loop = true }
end
-- one walking step from (r, c) by (dr, dc) with a charge: -> nil (blocked) | { r, c, path, fall, slid }
function M.step(g, r, c, charge, dr, dc)
  local nr, nc = r + dr, c + dc
  local n = M.cell(g, nr, nc)
  if not n or n.kind == "rock" or n.kind == "gap" then return nil end
  if n.kind == "plate" and n.pol == charge then
    local s = M.slide(g, nr, nc, charge)
    s.slid = true
    return s
  end
  return { r = nr, c = nc, path = { { nr, nc } }, fall = false }
end
function M.flip(ch) return ch == "n" and "s" or "n" end
-- breadth-first over (cell, charge): the shortest plan from the start (charge `ch0`) to the goal, in actions
-- ("N" / "S" / "E" / "W" walk, "F" = flip at a post); falls are dead ends. -> actions | nil, states visited
function M.solve(g, ch0)
  local s = g.start
  if not (s and g.goal) then return nil, 0 end
  local function key(r, c, ch) return r * 1000 + c * 2 + (ch == "n" and 0 or 1) end
  local q, head = { { s[1], s[2], ch0 or "n", {} } }, 1
  local seen = { [key(s[1], s[2], ch0 or "n")] = true }
  local MV = { { "N", -1, 0 }, { "S", 1, 0 }, { "W", 0, -1 }, { "E", 0, 1 } }
  while head <= #q do
    local r, c, ch, acts = q[head][1], q[head][2], q[head][3], q[head][4]
    head = head + 1
    if r == g.goal[1] and c == g.goal[2] then return acts, head - 1 end
    local here = M.cell(g, r, c)
    local nexts = {}
    if here and (here.kind == "post" or here.kind == "start") then nexts[#nexts + 1] = { r, c, M.flip(ch), "F" } end -- (the start cell is a post too)
    for _, mv in ipairs(MV) do
      local o = M.step(g, r, c, ch, mv[2], mv[3])
      if o and not o.fall then nexts[#nexts + 1] = { o.r, o.c, ch, mv[1] } end
    end
    for _, n in ipairs(nexts) do
      local k = key(n[1], n[2], n[3])
      if not seen[k] then
        seen[k] = true
        local a2 = {}
        for i, a in ipairs(acts) do a2[i] = a end
        a2[#a2 + 1] = n[4]
        q[#q + 1] = { n[1], n[2], n[3], a2 }
      end
    end
  end
  return nil, head - 1
end
-- the world <-> grid mapping: grid = { x0, z0 (the north-west corner), cell }
function M.cellAt(gm, x, z)
  local c = math.floor((x - gm.x0) / gm.cell) + 1
  local r = math.floor((z - gm.z0) / gm.cell) + 1
  return r, c
end
function M.cellCenter(gm, r, c) return gm.x0 + (c - 0.5) * gm.cell, gm.z0 + (r - 0.5) * gm.cell end

-- ---- the laser curtains -----------------------------------------------------------------------------------------------
M.WINDOW = { plain = 1.0, light = 1.6, radiant = 2.2 }
function M.windowMult(tier)
  tier = tonumber(tier) or 0
  if tier >= 2 then return M.WINDOW.radiant end
  if tier >= 1 then return M.WINDOW.light end
  return M.WINDOW.plain
end
-- curtain = { offset, window (s, plain) }, pulse = { period }: -> "dark" | "warn" | "lit", seconds left in that state
function M.curtainState(cu, t, period, mult)
  period = period or 3.2
  local win = math.min(period - 0.3, (cu.window or 0.9) * (mult or 1))
  local k = ((t or 0) - (cu.offset or 0)) % period
  if k < win then
    if win - k < 0.25 then return "warn", win - k end
    return "dark", win - k
  end
  return "lit", period - k
end
-- the first time >= t0 at which the curtain stays dark for at least `need` seconds (tests: a crossing exists)
function M.nextDark(cu, t0, period, mult, need)
  for i = 0, 4000 do
    local t = t0 + i * 0.02
    local s, left = M.curtainState(cu, t, period, mult)
    if s == "dark" and left >= (need or 0) then return t end
  end
  return nil
end

-- ---- the balance vault ------------------------------------------------------------------------------------------------
M.ARMS = { -2, -1, 1, 2 }
M.INGOTS = { 1, 2, 3, 4, 5, 6 }
-- pans = { [1..4] = mass or 0 } -> torque, load
function M.beam(pans)
  local tq, load = 0, 0
  for i, arm in ipairs(M.ARMS) do local m = tonumber(pans and pans[i]) or 0; tq = tq + m * arm; load = load + m end
  return tq, load
end
function M.balanced(pans, dial)
  local tq, load = M.beam(pans)
  return tq == 0 and load == dial, tq, load
end
-- every arrangement of distinct ingots (or empty pans) that opens the lock -> list of { pans }
function M.solutions(dial, ingots)
  ingots = ingots or M.INGOTS
  local out = {}
  local opts = { 0 }
  for _, m in ipairs(ingots) do opts[#opts + 1] = m end
  local function rec(i, pans, used)
    if i > #M.ARMS then
      if M.balanced(pans, dial) then local c = {}; for k = 1, #M.ARMS do c[k] = pans[k] end; out[#out + 1] = c end
      return
    end
    for _, m in ipairs(opts) do
      if m == 0 or not used[m] then
        pans[i] = m
        if m ~= 0 then used[m] = true end
        rec(i + 1, pans, used)
        if m ~= 0 then used[m] = nil end
      end
    end
    pans[i] = nil
  end
  rec(1, {}, {})
  return out
end
-- the beam's tilt (radians, for the look): eased by the torque, clamped
function M.tilt(pans)
  local tq = M.beam(pans)
  return math.max(-0.22, math.min(0.22, tq * 0.03))
end

-- ---- the sealed heart --------------------------------------------------------------------------------------------------
-- party = members; m = the sealed REGISTEEL; LR = LightRules; roster = the + roster
-- -> { need = { radiant = n } | { radiant = 1, light = 3 }, have = { radiant, light }, ok }
function M.heartPower(party, m, LR, roster)
  local have = { radiant = 0, light = 0 }
  for _, x in ipairs(party or {}) do
    if type(x) == "table" and not x.egg and (x.hp or 0) > 0 and x ~= m then
      local t = LR.tier(x)
      if t >= 2 then have.radiant = have.radiant + 1 end
      if t >= 1 then have.light = have.light + 1 end
    end
  end
  local nR = m and LR.radiantsNeeded(m, roster) or nil
  if nR then return { need = { radiant = nR }, have = have, ok = have.radiant >= nR, multi = true } end
  local D = LR.data()
  local needR, needL = D.ritual.radiant or 1, D.ritual.light or 3
  return { need = { radiant = needR, light = needL }, have = have, ok = have.radiant >= needR or have.light >= needL, multi = false }
end

return M
