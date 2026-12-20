-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 1 (the LIGHT agent line): LQ09 "Tethered Sky" - HIGHMESA SPIRE (COLOSSEUM_PLUS.md 8 LQ09,
-- 9 #16, 31). The PURE rules of the spire's wind puzzles (no love, no field: the tests run them):
--
--   THE UPDRAFT WELL (floor 2): a shaft with galleries at four heights (0 = the floor, 1 / 2 = ledges, 3 = the crown
--     landing). VENTS in the galleries' floors blow up through the old ducts when their DAMPER is open and lift Wes to a
--     higher gallery - but two vents on ONE DUCT split the draught: when both their dampers are open neither lifts.
--     Each gallery has a WHEEL that turns two dampers at once (open <-> shut). Any gallery's CHUTE drops Wes back to the
--     floor, and the floor's PURGE wheel shuts every damper (the crew's safety purge) - so no state is ever a dead end.
--     M.wellSolve finds the shortest plan (actions: wheel / ride / drop), M.wellCheck proves every state reaches the top.
--   THE GALE BRIDGES (floor 3): each SPAN has a wind (a direction across it) on a cycle: CALM, a WARNING (the pennants
--     snap), the GUST. A gust pushes Wes across the span at `push` u/s unless he stands in a BAFFLE's lee; off the span's
--     edge = the fall (the crew's catch net: back on the last pier, a scrape - never a soft-lock). The lead's Light lets
--     Wes BRACE: plain x1, LIGHT (tier >= 1) x0.35, RADIANT or better (tier >= 2) x0.15 (LightRules' tiers, read only).
--   THE VEILED STAIR (floor 4): a broken floor under a cloud bank - stone SLABS over the drop, hidden in the cloud. A slab
--     shows only within the lead's GLOW (plain none, LIGHT 40 u, RADIANT 70 u, IRIDESCENT 96 u) or near a lit crew LAMP
--     (lit on its slab, 80 u for 15 s; it can be lit again any time). A step into the cloud = the fall (back to the last
--     lamp / the landing, a scrape).
--   THE SEALED HEART (the crown): RAYQUAZA is one of R6's multi-RADIANT hearts: LightRules.radiantsNeeded(m) RADIANT
--     POKeMON standing (3); the ritual's own 1 RADIANT / 3 LIGHT otherwise.
-- Original code, no disc data.

local M = {}

-- ---- conditions (the same small evaluator as LavaRules / DeepRules: flags / vars over a store) ---------------------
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

-- ---- the updraft well ----------------------------------------------------------------------------------------------------
-- The well as built (the room's data names the same ids): dampers A B C D (bits 1 2 4 8), two ducts.
M.DAMPERS = { "A", "B", "C", "D" }
M.BIT = { A = 1, B = 2, C = 4, D = 8 }
M.WELL = {
  top = 3,
  vents = {
    { id = "vA", from = 0, to = 1, damper = "A", duct = 1 },   -- the floor -> the west ledge
    { id = "vB", from = 1, to = 2, damper = "B", duct = 2 },   -- the west ledge -> the east ledge
    { id = "vC", from = 2, to = 3, damper = "C", duct = 1 },   -- the east ledge -> the crown landing
    { id = "vD", from = 0, to = 2, damper = "D", duct = 2 },   -- the floor -> the east ledge (the long shaft)
  },
  wheels = {
    { id = "w0", at = 0, turns = { "A", "D" } },               -- the floor's wheel
    { id = "w1", at = 1, turns = { "A", "B" } },               -- the west ledge's wheel
    { id = "w2", at = 2, turns = { "B", "C" } },               -- the east ledge's wheel
  },
  purge = 0,                                                   -- the PURGE wheel stands on the floor: every damper shut
}
function M.isOpen(state, d) return math.floor((tonumber(state) or 0) / M.BIT[d]) % 2 == 1 end
function M.toggle(state, d)
  state = tonumber(state) or 0
  if M.isOpen(state, d) then return state - M.BIT[d] end
  return state + M.BIT[d]
end
function M.turn(state, wheel)
  for _, d in ipairs(wheel.turns) do state = M.toggle(state, d) end
  return state
end
-- does a vent lift in this state? -> lifts, why ("shut" | "split" | "lifts")
function M.ventLifts(well, v, state)
  if not M.isOpen(state, v.damper) then return false, "shut" end
  for _, w in ipairs(well.vents) do
    if w ~= v and w.duct == v.duct and M.isOpen(state, w.damper) then return false, "split", w end
  end
  return true, "lifts"
end
function M.ventById(well, id) for _, v in ipairs(well.vents) do if v.id == id then return v end end end
function M.wheelById(well, id) for _, w in ipairs(well.wheels) do if w.id == id then return w end end end
-- every move from (gallery, state): { { kind, id, g, s } }
function M.wellMoves(well, g, state)
  local out = {}
  for _, w in ipairs(well.wheels) do if w.at == g then out[#out + 1] = { kind = "wheel", id = w.id, g = g, s = M.turn(state, w) } end end
  for _, v in ipairs(well.vents) do if v.from == g and M.ventLifts(well, v, state) then out[#out + 1] = { kind = "ride", id = v.id, g = v.to, s = state } end end
  if g > 0 then out[#out + 1] = { kind = "drop", id = "chute" .. g, g = 0, s = state } end
  if g == (well.purge or 0) and state ~= 0 then out[#out + 1] = { kind = "purge", id = "purge", g = g, s = 0 } end
  return out
end
-- breadth-first: the shortest plan from (g0, s0) to the top -> { moves } | nil, states seen
function M.wellSolve(well, g0, s0)
  well = well or M.WELL
  local key = function(g, s) return g * 16 + s end
  local q, head = { { g0 or 0, s0 or 0, {} } }, 1
  local seen = { [key(g0 or 0, s0 or 0)] = true }
  while head <= #q do
    local g, s, plan = q[head][1], q[head][2], q[head][3]
    head = head + 1
    if g == well.top then return plan, head - 1 end
    for _, mv in ipairs(M.wellMoves(well, g, s)) do
      local k = key(mv.g, mv.s)
      if not seen[k] then
        seen[k] = true
        local p2 = {}
        for i, a in ipairs(plan) do p2[i] = a end
        p2[#p2 + 1] = mv
        q[#q + 1] = { mv.g, mv.s, p2 }
      end
    end
  end
  return nil, head - 1
end
-- every gallery x every damper state reaches the top (no dead end anywhere) -> ok, the worst plan's length
function M.wellCheck(well)
  well = well or M.WELL
  local worst = 0
  for g = 0, well.top do
    for s = 0, 15 do
      local plan = M.wellSolve(well, g, s)
      if not plan then return false, g, s end
      if #plan > worst then worst = #plan end
    end
  end
  return true, worst
end

-- ---- the gale bridges ---------------------------------------------------------------------------------------------------
M.BRACE = { plain = 1.0, light = 0.35, radiant = 0.15 }
function M.braceMult(tier)
  tier = tonumber(tier) or 0
  if tier >= 2 then return M.BRACE.radiant end
  if tier >= 1 then return M.BRACE.light end
  return M.BRACE.plain
end
-- a span's wind cycle: { period, calm, warn, offset } -> "calm" | "warn" | "gust", seconds left in that state
function M.gustState(w, t)
  local period = w.period or 5.0
  local calm, warn = w.calm or 2.8, w.warn or 0.6
  local k = ((t or 0) - (w.offset or 0)) % period
  if k < calm then return "calm", calm - k end
  if k < calm + warn then return "warn", calm + warn - k end
  return "gust", period - k
end
-- how far a full gust carries Wes (u) for a lead's tier
function M.gustReach(w, tier)
  local period = w.period or 5.0
  local gust = period - (w.calm or 2.8) - (w.warn or 0.6)
  return (w.push or 55) * gust * M.braceMult(tier)
end
local function inRect(x, z, r, pad)
  pad = pad or 0
  return x >= math.min(r[1], r[3]) - pad and x <= math.max(r[1], r[3]) + pad and z >= math.min(r[2], r[4]) - pad and z <= math.max(r[2], r[4]) + pad
end
M.inRect = inRect
function M.rectOf(c) return { c.x0 or c[1], c.z0 or c[2], c.x1 or c[3], c.z1 or c[4] } end
-- is (x, z) on any of these rects (spans / piers)?
function M.onAny(list, x, z, pad)
  for _, c in ipairs(list or {}) do if inRect(x, z, M.rectOf(c), pad) then return c end end
  return nil
end
-- the wind's unit vector from a compass word (where it blows TO)
M.WIND = { east = { 1, 0 }, west = { -1, 0 }, south = { 0, 1 }, north = { 0, -1 } }

-- ---- the veiled stair (cloud slabs) ------------------------------------------------------------------------------------
M.GLOW = { [0] = 0, [1] = 40, [2] = 70, [3] = 96 }
M.LAMP_R, M.LAMP_SECS = 80, 15
function M.glowRadius(tier)
  tier = math.max(0, math.min(3, math.floor(tonumber(tier) or 0)))
  return M.GLOW[tier] or 0
end
-- rows = { ".. __ LL SS GG ##" } (north first; 2-char tokens): slab / cloud / lamp / start / goal / rock
function M.parseVeil(rows)
  local g = { h = #rows, w = 0, cells = {}, lamps = {} }
  for r, line in ipairs(rows) do
    g.cells[r] = {}
    local c = 0
    for tok in line:gmatch("%S+") do
      c = c + 1
      local kind
      if tok == ".." then kind = "slab"
      elseif tok == "__" then kind = "cloud"
      elseif tok == "##" then kind = "rock"
      elseif tok == "LL" then kind = "lamp"; g.lamps[#g.lamps + 1] = { r, c }
      elseif tok == "SS" then kind = "start"; g.start = { r, c }
      elseif tok == "GG" then kind = "goal"; g.goal = { r, c }
      else error("veil grid: bad cell '" .. tok .. "' at row " .. r) end
      g.cells[r][c] = { kind = kind }
    end
    if c > g.w then g.w = c end
  end
  return g
end
function M.vcell(g, r, c) local row = g.cells[r]; return row and row[c] or nil end
function M.solid(kind) return kind == "slab" or kind == "lamp" or kind == "start" or kind == "goal" end
-- the walk from the start to the goal over solid cells (4-way) -> cells on the shortest path | nil
function M.veilPath(g)
  local s, e = g.start, g.goal
  if not (s and e) then return nil end
  local key = function(r, c) return r * 1000 + c end
  local prev, q, head = { [key(s[1], s[2])] = false }, { s }, 1
  while head <= #q do
    local r, c = q[head][1], q[head][2]
    head = head + 1
    if r == e[1] and c == e[2] then
      local path, k = {}, { r, c }
      while k do table.insert(path, 1, k); k = prev[key(k[1], k[2])] or nil end
      return path
    end
    for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
      local nr, nc = r + d[1], c + d[2]
      local n = M.vcell(g, nr, nc)
      if n and M.solid(n.kind) and prev[key(nr, nc)] == nil then prev[key(nr, nc)] = { r, c }; q[#q + 1] = { nr, nc } end
    end
  end
  return nil
end
-- the solid cells that are not on the way (dead ends) - the puzzle's false trails
function M.veilDeadEnds(g)
  local path = M.veilPath(g) or {}
  local on = {}
  for _, p in ipairs(path) do on[p[1] * 1000 + p[2]] = true end
  local n = 0
  for r = 1, g.h do for c = 1, g.w do local x = M.vcell(g, r, c); if x and M.solid(x.kind) and not on[r * 1000 + c] then n = n + 1 end end end
  return n
end
function M.veilCellAt(gm, x, z)
  return math.floor((z - gm.z0) / gm.cell) + 1, math.floor((x - gm.x0) / gm.cell) + 1
end
function M.veilCenter(gm, r, c) return gm.x0 + (c - 0.5) * gm.cell, gm.z0 + (r - 0.5) * gm.cell end
-- is the cell (r, c) shown to Wes at (px, pz) with radius R and these lit lamps ({ { x, z, left } })?
function M.shown(gm, r, c, px, pz, R, lit)
  local x, z = M.veilCenter(gm, r, c)
  if R and R > 0 and (x - px) ^ 2 + (z - pz) ^ 2 <= R * R then return true end
  for _, l in ipairs(lit or {}) do
    if (l.left or 0) > 0 and (x - l.x) ^ 2 + (z - l.z) ^ 2 <= (l.r or M.LAMP_R) ^ 2 then return true end
  end
  return false
end
-- does every stretch of the way have a lamp (or the landing / the goal) within reach? (the plain lead's way: lamps only)
function M.veilLampCover(g, gm, R)
  R = R or M.LAMP_R
  local path = M.veilPath(g)
  if not path then return false end
  local src = {}
  for _, l in ipairs(g.lamps) do src[#src + 1] = { M.veilCenter(gm, l[1], l[2]) } end
  for _, p in ipairs(path) do
    local x, z = M.veilCenter(gm, p[1], p[2])
    local ok = false
    for _, s in ipairs(src) do if (x - s[1]) ^ 2 + (z - s[2]) ^ 2 <= R * R then ok = true; break end end
    local k = M.vcell(g, p[1], p[2]).kind
    if not ok and k ~= "start" and k ~= "goal" then return false, p end
  end
  return true
end

-- ---- the sealed heart --------------------------------------------------------------------------------------------------
-- party = members; m = the sealed RAYQUAZA; LR = LightRules; roster = the + roster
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
