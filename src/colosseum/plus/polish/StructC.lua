-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH C round 2 (coordinator 2026-12-22: "BOX ROOMS you left: reshape the cinder caves and the e13 / e17 halls to the shape
-- standard (COLOSSEUM_PLUS.md 23) without breaking their puzzles"). Polish C's room-shape entries for polish/PolishStruct,
-- lent to its apply call the way polish/StructB does (one registration line at PolishStruct's end).
--
-- Every room keeps its own walls, levels, ramps, lava, puzzles and people; this only ADDS mass at the rectangle's edges:
--   * CAVES (EMBER CAVE's four rooms): the floor becomes an organic outline - the rectangle's edge pulled in by a smooth noise
--     (bays, headlands, a narrower waist), always open round every puzzle piece, person, door, entry, find, trigger, prop,
--     lava pool, fall, ledge and ramp (`keep`, measured from the room's own records at load) - and polish/PolishShape.cave
--     turns the rest into stepped rock (ledge / shoulder / full: drawn sculpted by polish/PolishSculpt);
--   * HALLS (the crawler's four decks, the Umbral Works' eight rooms): BAYS - wall masses of the room's own wall dress
--     standing out of the west / east / north walls at uneven depths and lengths (pilasters, machine bays, alcoves), never
--     on a kept spot, so the plan reads as a built interior with wings and recesses instead of one rectangle.
-- The camera's (south) side keeps its doorway, porch and a clear band (no tall mass between the camera and Wes).
-- Pure Lua (no love.*).

local M = {}
M.ROOMS = {}
M.stats = { rooms = 0, masses = 0, keeps = 0 }

-- ---- the kept spots (everything a room holds) --------------------------------------------------------------------
local function box(list, x0, z0, x1, z1) list[#list + 1] = { math.min(x0, x1), math.min(z0, z1), math.max(x0, x1), math.max(z0, z1) } end
function M.keeps(rec, extra)
  local K = {}
  local m = extra or 0
  local function pt(x, z, r) if x and z then box(K, x - r - m, z - r - m, x + r + m, z + r + m) end end
  for _, e in ipairs(rec.entries or {}) do pt(e[1], e[3], 26) end
  for _, d in ipairs(rec.doors or {}) do pt(d.x, d.z, (d.r or 10) + 22) end
  for _, n in ipairs(rec.npcs or {}) do pt(n.x, n.z, 30) end
  for _, t in ipairs(rec.triggers or {}) do if t.x then box(K, t.x - (t.w or 8) / 2 - 16 - m, t.z - (t.d or 8) / 2 - 16 - m, t.x + (t.w or 8) / 2 + 16 + m, t.z + (t.d or 8) / 2 + 16 + m) end end
  for _, o in ipairs(rec.obstacles or {}) do
    if o.x then
      local hw = math.max((o.w or 0) / 2, o.r or 0, 10) + 22
      local hd = math.max((o.d or 0) / 2, o.r or 0, 10) + 22
      box(K, o.x - hw - m, o.z - hd - m, o.x + hw + m, o.z + hd + m)
    end
  end
  -- a STRENGTH boulder's push lane to every switch of the room (the boulder, the switch and the floor between them)
  for _, b in ipairs(rec.obstacles or {}) do
    if b.kind == "boulder" and b.x then
      for _, sw in ipairs(rec.obstacles or {}) do
        if sw.kind == "switch" and sw.x then box(K, math.min(b.x, sw.x) - 34, math.min(b.z, sw.z) - 34, math.max(b.x, sw.x) + 34, math.max(b.z, sw.z) + 34) end
      end
    end
  end
  for _, e in ipairs(rec.finds or {}) do pt(e.x, e.z, 22) end
  for _, p in ipairs(rec.props or {}) do if p.x then pt(p.x, p.z, (p.solid == false) and 10 or 18) end end
  for _, z in ipairs(rec.zones or {}) do end -- (wild zones are areas, not spots)
  local g = rec.ground or {}
  for _, l in ipairs(g.levels or {}) do box(K, l[1] - 14, l[2] - 14, l[3] + 14, l[4] + 14) end
  for _, r in ipairs(g.ramps or {}) do box(K, r[1] - 16, r[2] - 16, r[3] + 16, r[4] + 16) end
  for _, b in ipairs(g.blocks or {}) do box(K, b[1] - 10, b[2] - 10, b[3] + 10, b[4] + 10) end
  local fx = rec.fx or {}
  for _, l in ipairs(fx.lava or {}) do box(K, l[1] - 14, l[2] - 14, l[3] + 14, l[4] + 14) end
  for _, fl in ipairs(fx.falls or {}) do pt(fl[1], fl[2], 40) end
  if rec.legendShow and rec.legendShow.x then pt(rec.legendShow.x, rec.legendShow.z, 24) end
  M.stats.keeps = M.stats.keeps + #K
  return K
end
local function hitsKeep(K, x0, z0, x1, z1)
  for _, k in ipairs(K) do if x0 < k[3] and x1 > k[1] and z0 < k[4] and z1 > k[2] then return true end end
  return false
end

-- ---- a deterministic smooth noise ----------------------------------------------------------------------------------
local function hash(i, seed) local s = math.sin(i * 127.1 + seed * 311.7) * 43758.5453; return s - math.floor(s) end
local function noise1(t, seed) local i = math.floor(t); local f = t - i; local a, b = hash(i, seed), hash(i + 1, seed); local u = f * f * (3 - 2 * f); return a + (b - a) * u end

-- ---- CAVES: an organic outline pulled in from the rectangle, open round every kept spot ----------------------------
-- spec: { seed, inset = { min, max } (u), step (u along the edge), southClear (u of the south band left alone) }
function M.caveOutline(g, spec)
  local x0, z0, x1, z1 = g.x0, g.z0, g.x1, g.z1
  local mn, mx = spec.inset and spec.inset[1] or 10, spec.inset and spec.inset[2] or 64
  local step = spec.step or 30
  local sc = spec.southClear or 60
  local seed = spec.seed or 7
  local pts = {}
  local function inset(t) return mn + (mx - mn) * noise1(t / 2.6, seed) end
  -- north edge west -> east, east edge north -> south, (south edge left as the rectangle), west edge south -> north
  local k = 0
  for x = x0, x1, step do k = k + 1; pts[#pts + 1] = { x, z0 + inset(k) } end
  for z = z0 + step, z1 - sc, step do k = k + 1; pts[#pts + 1] = { x1 - inset(k), z } end
  pts[#pts + 1] = { x1, z1 - sc + step * 0.5 }; pts[#pts + 1] = { x1, z1 + 40 }; pts[#pts + 1] = { x0, z1 + 40 }; pts[#pts + 1] = { x0, z1 - sc + step * 0.5 }
  for z = z1 - sc, z0 + step, -step do k = k + 1; pts[#pts + 1] = { x0 + inset(k), z } end
  return pts
end

-- ---- HALLS: wall bays along the west / east / north walls --------------------------------------------------------------
-- spec: { seed, depth = { min, max }, len = { min, max }, gap = { min, max }, h (wall height), southClear, sides = "wen" }
function M.hallBays(g, K, spec)
  local x0, z0, x1, z1 = g.x0, g.z0, g.x1, g.z1
  local seed = spec.seed or 5
  local dmin, dmax = spec.depth and spec.depth[1] or 16, spec.depth and spec.depth[2] or 46
  local lmin, lmax = spec.len and spec.len[1] or 34, spec.len and spec.len[2] or 90
  local gmin, gmax = spec.gap and spec.gap[1] or 20, spec.gap and spec.gap[2] or 70
  local sc = spec.southClear or 70
  local H = spec.h or g.wallH or 34
  local sides = spec.sides or "wen"
  local out = {}
  local n = 0
  local function R() n = n + 1; return hash(n, seed) end
  local low = spec.lowSides or ""
  local function try(bx0, bz0, bx1, bz1, along)
    -- shrink the depth until clear of the kept spots (a mass thinner than 10 u is dropped)
    for shrink = 0, 6 do
      local f = 1 - shrink * 0.14
      local a, b, c, d = bx0, bz0, bx1, bz1
      if along == "w" then c = a + (c - a) * f elseif along == "e" then a = c - (c - a) * f elseif along == "n" then d = b + (d - b) * f end
      local hh = low:find(along, 1, true) and math.min(14, H) or math.floor(H * (0.75 + 0.25 * R()) + 0.5) -- (a low side: plinths / benches, the south-open rule's "low")
      if (c - a) >= 10 and (d - b) >= 10 and not hitsKeep(K, a, b, c, d) then out[#out + 1] = { a, b, c, d, hh, bayC = true }; return true end
    end
    return false
  end
  if sides:find("w") then
    local z = z0 + gmin
    while z < z1 - sc do local L = lmin + (lmax - lmin) * R(); local D = dmin + (dmax - dmin) * R(); local zb = math.min(z + L, z1 - sc); try(x0, z, x0 + D, zb, "w"); z = zb + gmin + (gmax - gmin) * R() end
  end
  if sides:find("e") then
    local z = z0 + gmin + 12
    while z < z1 - sc do local L = lmin + (lmax - lmin) * R(); local D = dmin + (dmax - dmin) * R(); local zb = math.min(z + L, z1 - sc); try(x1 - D, z, x1, zb, "e"); z = zb + gmin + (gmax - gmin) * R() end
  end
  if sides:find("n") then
    local x = x0 + gmin
    while x < x1 - gmin do local L = lmin + (lmax - lmin) * R(); local D = dmin + (dmax - dmin) * R(); local xb = math.min(x + L, x1); try(x, z0, xb, z0 + D, "n"); x = xb + gmin + (gmax - gmin) * R() end
  end
  return out
end

-- the PolishStruct record of a room (built once, at its apply call, from the room's own records)
local function build(rec, spec)
  local g = rec.ground
  if type(g) ~= "table" or not g.x0 then return nil end
  local K = M.keeps(rec, spec.margin)
  if spec.kind == "cave" then
    local outline = M.caveOutline(g, spec)
    -- rock PILLARS left standing in the wide floor (the shape standard), where nothing is kept within 12 u of them
    local pillars = {}
    local W, D = g.x1 - g.x0, g.z1 - g.z0
    local cxm, czm = (g.x0 + g.x1) / 2, (g.z0 + g.z1) / 2
    for _, o in ipairs(spec.pillarAt or { { -0.22, -0.18 }, { 0.24, 0.12 }, { -0.2, 0.22 }, { 0.2, -0.26 } }) do
      local px, pz, pr = cxm + o[1] * W, czm + o[2] * D, spec.pillarR or 15
      if not hitsKeep(K, px - pr - 12, pz - pr - 12, px + pr + 12, pz + pr + 12) and #pillars < (spec.pillars or 2) then pillars[#pillars + 1] = { px, pz, pr } end
    end
    return { own = true, cave = { seed = spec.seed or 7, cell = 8, rough = 0.3, lip = spec.lip or { 0.3, 0.62 }, outline = outline, keep = K, pillars = pillars, wallH = spec.wallH or g.wallH } }
  end
  local walls = M.hallBays(g, K, spec)
  M.stats.masses = M.stats.masses + #walls
  return { own = true, walls = walls }
end

-- the rooms (EMBER CAVE's three caves - the INNER VOLCANO is already an irregular chamber walled by its lava lakes, its
-- layout pinned by polish4's signature test; the SAND-CRAWLER's decks; the UMBRAL WORKS - their west bays LOW, the
-- Works' south-open rule (umbral3): only the north / east walls carry tall mass)
M.SPECS = {
  ["plus:cinder_cave1"] = { kind = "cave", seed = 13, inset = { 26, 104 }, step = 36, wallH = 80 },
  ["plus:cinder_cave2"] = { kind = "cave", seed = 23, inset = { 26, 104 }, step = 36, wallH = 80 },
  ["plus:cinder_cave3"] = { kind = "cave", seed = 31, inset = { 26, 104 }, step = 36, wallH = 80 },
  ["plus:e13_hold"] = { kind = "hall", seed = 3, depth = { 14, 36 } },
  ["plus:e13_engine"] = { kind = "hall", seed = 5, depth = { 14, 36 } },
  ["plus:e13_keepers"] = { kind = "hall", seed = 7, depth = { 14, 40 } },
  ["plus:e13_vault"] = { kind = "hall", seed = 9, depth = { 14, 40 } },
  ["plus:e17_intake"] = { kind = "hall", seed = 11, lowSides = "w", depth = { 12, 20 } },
  ["plus:e17_tanks"] = { kind = "hall", seed = 13, lowSides = "w", depth = { 12, 20 } },
  ["plus:e17_pumps"] = { kind = "hall", seed = 17, lowSides = "w", depth = { 12, 20 } },
  ["plus:e17_ward"] = { kind = "hall", seed = 19, lowSides = "w", depth = { 12, 20 } },
  ["plus:e17_control"] = { kind = "hall", seed = 29, lowSides = "w", depth = { 12, 20 } },
  ["plus:e17_core"] = { kind = "hall", seed = 31, lowSides = "w", depth = { 12, 20 } },
  ["plus:e17_chamber"] = { kind = "hall", seed = 37, lowSides = "w", depth = { 12, 20 } },
}
M.OFF = false

function M.register(PS)
  if type(PS) ~= "table" or type(PS.apply) ~= "function" or PS._structC then return false end
  PS._structC = true
  local orig = PS.apply
  PS.apply = function(rec)
    local spec = not M.OFF and rec and rec.id and M.SPECS[rec.id]
    if spec and PS.ROOMS[rec.id] == nil then
      local okB, mine = pcall(build, rec, spec)
      if not (okB and mine) then return orig(rec) end
      M.ROOMS[rec.id] = mine
      M.stats.rooms = M.stats.rooms + 1
      PS.ROOMS[rec.id] = mine
      local ok, r = pcall(orig, rec)
      PS.ROOMS[rec.id] = nil
      return ok and r or false
    end
    return orig(rec)
  end
  return true
end

return M
