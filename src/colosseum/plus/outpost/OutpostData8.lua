-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 8 (COLOSSEUM_PLUS.md 43.42; tag "-- build8"): the WORLD side of base building (user
-- 2026-12-23: "allow the creation of bases anywhere as long as they're a short distance away from the road, the other
-- hideouts, settlements, structures"; "a bigger claim area, maybe an upgrade that costs more to build"; "more resources
-- spread throughout the vastness of the routes"). Pure (no love.*), applied onto OutpostData by its "-- build8" line:
--   * CLAIM ANYWHERE: every land road takes a base (no more lot-only / gather-only roads); the clearances a claim keeps
--     from the road, the town gates, stops (settlements, hideouts, outposts, caves), enemy camps, jump sites and other
--     bases (outpost/ClaimRule8 applies them and says why when it refuses).
--   * the BIG CLAIM: a paid upgrade of a planted claim from 192 x 192 u to 320 x 320 u (base.plot = its half size;
--     D.plotOf(base) reads it everywhere a plot is measured).
--   * ROUTE RESOURCES: small gathering spots scattered along every land road, off the ribbon, fitted to the road's land
--     (the road's own biome), on top of each road's two gathering grounds; they regrow like every node (OutpostState).

local M = {}

-- every land road (sea legs have no land to build on); road_test is a dev room
M.ROADS = {
  -- room = { style (its decor biome), length (u, the chunks' z extent) }
  ["plus:road_r1"] = { "desert", 20480 }, ["plus:road_r2"] = { "desert", 26624 }, ["plus:road_r3"] = { "canyon", 18432 },
  ["plus:road_r4"] = { "desert", 22528 }, ["plus:road_r5"] = { "green", 26624 }, ["plus:road_r6"] = { "salt", 14336 },
  ["plus:road_r7"] = { "canyon", 12288 }, ["plus:road_r8"] = { "desert", 12288 }, ["plus:road_r9"] = { "canyon", 14336 },
  ["plus:road_r10"] = { "canyon", 10240 }, ["plus:road_r11"] = { "desert", 12288 }, ["plus:road_r12"] = { "canyon", 12288 },
  ["plus:road_r13"] = { "desert", 10240 }, ["plus:road_r14"] = { "salt", 10240 },
}

-- the claim's clearances (u; road-local). A claim's plot (half size P) must keep:
M.CLAIM = {
  slope = 26,        -- u of height change across a 192 u plot (round 1: 14, which refused most of the narrow canyon roads;
                     -- the editor's foundations / levels / datum take up the rest), scaled with a BIG CLAIM's size
  maxOff = false,    -- farclaim1 (user 2026-12-30: "we should be able to build it far from the road"): was 2200; the slope test and the
                     -- land's edge are the only limits now (a number here = a limit from the road centre again)
  edge = 260,        -- farclaim1: plot edge from the end of the terrain (was 500)
  gate = 1400,       -- centre from either end of the road (the gates / town vistas; a plot by the gate put Wes in its trigger)
  stop = 260,        -- plot edge beyond a stop's own circle (settlements, hideouts, outposts, caves, camps, oases)
  camp = 700,        -- centre from an enemy camp
  jump = 360,        -- centre from a jump site
  ghost = 160,       -- plot edge from another player's base shown on this road
  edgeX = 4096 - 260, -- |x| of the plot's far edge (the terrain's chunks end at +-4096)
}

-- the BIG CLAIM upgrade: half size 96 -> 160 (a multiple of the editor's 32 u cell: its dug cells stay put)
M.BIG = { plot = 160, need = { stone = 40, plank = 30, brick = 20, metal = 8, rope = 6 }, name = "BIG CLAIM" }

-- ---- ROUTE RESOURCES -------------------------------------------------------------------------------------------------------
-- what a scattered spot grows, by the road's land (weighted lists; one or two nodes a spot)
M.SCATTER_KINDS = {
  desert = { "scrub", "scrub", "boulders", "sand", "sand", "ore", "tree", "clay" },
  canyon = { "boulders", "boulders", "ore", "ore", "scrub", "tree", "sand" },
  green  = { "tree", "tree", "tree", "scrub", "scrub", "clay", "boulders", "ore" },
  salt   = { "sand", "sand", "boulders", "scrub", "ore", "clay" },
}
M.SCATTER = { every = 1100, ends = 1300, offMin = 420, offMax = 900, ring = 70 } -- (spots on steep ground are dropped at run time: M.flatAt)

local function hash(i, seed)
  local h = (i * 73856093 + seed * 19349663) % 2147483647
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
M.hash = hash

-- pure: the scattered spots of a road -> list of ground rows { id, z, side, off, kinds, ring }
function M.scatter(room, style, length)
  local S = M.SCATTER
  local kinds = M.SCATTER_KINDS[style] or M.SCATTER_KINDS.desert
  local seed = 0
  for c in tostring(room):gmatch(".") do seed = (seed * 31 + c:byte()) % 100003 end
  local out = {}
  local i = 0
  local z = S.ends
  while z <= length - S.ends do
    i = i + 1
    local side = hash(i, seed) < 0.5 and -1 or 1
    local off = S.offMin + hash(i * 7, seed + 3) * (S.offMax - S.offMin)
    local n = hash(i * 13, seed + 5) < 0.35 and 2 or 1
    local ks = {}
    for k = 1, n do ks[k] = kinds[1 + math.floor(hash(i * 17 + k, seed + 9) * #kinds) % #kinds] end
    local zz = math.floor(z + (hash(i * 5, seed + 1) - 0.5) * S.every * 0.5)
    out[#out + 1] = { id = "s8_" .. i, z = zz, side = side, off = math.floor(off), kinds = ks, ring = S.ring, scatter = true }
    z = z + S.every
  end
  return out
end

-- is the land round a node spot gentle enough? (the live road: Outpost.st's frame + collision; true with no road loaded)
M.STEEP = { r = 22, rise = 9, clear = 30 } -- u of height change allowed across the node's 44 u ring
function M.flatAt(lx, lz)
  local OPm = package.loaded["src.colosseum.plus.outpost.Outpost"]
  local st = OPm and OPm.st
  if not (st and st.frame and st.coll and st.coll.sample) then return true end
  local r, lo, hi = M.STEEP.r, math.huge, -math.huge
  for _, c in ipairs({ { 0, 0 }, { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r } }) do
    local wx, wz = st.frame:toWorld(lx + c[1], lz + c[2])
    local y = st.coll:sample(wx, wz)
    if y then lo, hi = math.min(lo, y), math.max(hi, y) end
  end
  if hi - lo > M.STEEP.rise then return false end
  -- nor under / inside a rock or prop that has collision (a tree grown into a rock pillar read wrong): its circles
  local cx, cz = st.frame:toWorld(lx, lz)
  for _, c in ipairs(st.coll.circles or {}) do
    if c.r and c.r > 0 and (c.x - cx) ^ 2 + (c.z - cz) ^ 2 < (c.r + M.STEEP.clear) ^ 2 then return false end
  end
  return true
end

-- the plot half size of a base (a BIG CLAIM's own, else the rule's)
function M.plotOf(D, base) return (type(base) == "table" and tonumber(base.plot)) or D.RULES.plot end

function M.extend(D)
  D.CLAIM8 = M.CLAIM
  D.BIG_CLAIM = M.BIG
  D.plotOf = function(base) return M.plotOf(D, base) end
  for room, r in pairs(M.ROADS) do
    D.RULES.rooms[room] = true -- claim anywhere: every land road takes a base
    D.GROUNDS[room] = D.GROUNDS[room] or {}
    local have = {}
    for _, g in ipairs(D.GROUNDS[room]) do have[g.id] = true end
    for _, g in ipairs(M.scatter(room, r[1], r[2])) do
      if not have[g.id] then D.GROUNDS[room][#D.GROUNDS[room] + 1] = g end
    end
  end
  if D.NODE_ROOMS then D.NODE_ROOMS["plus:road_r13"] = nil end -- R13 takes a base now (not gather-only)
  do local nR = 0; for _ in pairs(D.RULES.rooms) do nR = nR + 1 end; D.RULES.maxBases = math.max(D.RULES.maxBases or 3, nR) end -- build11: one base per road (every road that takes a base), not 3 a save
  -- a node keeps off STEEP ground too (the walls climb close to the road on some roads: a tree on a cliff face read wrong).
  -- Outpost.nodeClearAt calls D.nodeClear while its road state (Outpost.st) is current; the pure tests have no road state.
  local nodeClear0 = D.nodeClear
  if nodeClear0 and not D.nodeClear8 then
    D.nodeClear8 = true
    D.nodeClear = function(def, lx, lz, ...)
      local ok, why = nodeClear0(def, lx, lz, ...)
      if not ok then return ok, why end
      if M.STEEP and not M.flatAt(lx, lz) then return false, "steep" end
      return true
    end
  end
  return D
end

return M
