-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 8 (COLOSSEUM_PLUS.md 43.42; tag "-- build8"): CLAIM ANYWHERE (user 2026-12-23: "allow the
-- creation of bases anywhere as long as they're a short distance away from the road, the other hideouts, settlements,
-- structures etc").
--
-- Outpost.claimOk hands the test here (its "-- build8" line). The rule, in road units (OutpostData8.CLAIM):
--   * any land road (OutpostData8.ROADS); on a road with levelled LOTS a lot still takes a claim at once (it was made for
--     one) but the open land beside the road does too;
--   * the plot's near edge keeps a short gap from the ribbon's walk band; it may stand as far out as the land goes (farclaim1) and
--     its far edge stays inside the terrain's chunks; its centre `gate` u from either end (the gates and town vistas);
--   * the plot keeps clear of every STOP (settlements, hideouts, outposts, caves, camps, oases - their own circle + a gap),
--     the ENEMY CAMPS (enemycamp/CampData), the JUMP sites (jump/JumpSites), other players' bases shown on the road
--     (OutpostVisit.ghosts), the road's keep circles (doors, people, finds, buildings, triggers: Outpost.landFree) and the
--     gathering nodes; and the land under it is near-flat (9 samples).
-- Every refusal names what is in the way: the WHY strings are full sentences (OutpostPlace shows an unknown key as-is), and a
-- stop / camp names itself ("TOO CLOSE TO SABLE RANCH").

local M = {}
M.ON = true
M.stats = { tests = 0, refused = 0, last = nil }

local abs, min, max, sqrt = math.abs, math.min, math.max, math.sqrt

M.WHY = {
  noroad = "NO LAND TO BUILD ON HERE",
  road = "TOO CLOSE TO THE ROAD - STEP FURTHER OUT",
  far = "TOO FAR OUT - THE LAND CLIMBS INTO THE WALLS",
  edge = "TOO CLOSE TO THE EDGE OF THE LAND",
  gate = "TOO CLOSE TO THE TOWN GATE",
  keep = "TOO CLOSE TO A DOOR, PERSON, HOUSE OR TRAIL",
  decor = "THE LAND WON'T TAKE IT (ROCK, WATER OR TREES)",
  steep = "THE GROUND IS TOO STEEP HERE",
  node = "TOO CLOSE TO A GATHERING SPOT",
  jump = "TOO CLOSE TO A JUMP SITE",
  ghost = "TOO CLOSE TO ANOTHER PLAYER'S OUTPOST",
}
local SMALL = { sign = true, look = true, overlook = true } -- a signpost / view stop: only its own circle
local NAME_KIND = { camp = "CAMP", outpost = "OUTPOST", town = "SETTLEMENT", cave = "CAVE", oasis = "OASIS", work = "WORKS", roadblock = "ROADBLOCK" }

local function why(key, extra)
  M.stats.refused = M.stats.refused + 1
  local s = extra or M.WHY[key] or key
  M.stats.last = s
  return false, s
end

local function title(s)
  local t = s.title
  if type(t) == "string" and t ~= "" then return t:upper() end
  return NAME_KIND[s.kind or ""] and ("THE " .. NAME_KIND[s.kind]) or "A ROADSIDE STOP"
end

-- the stops of a road (segment + room) -> { { x, z, r, kind, title } }
function M.stops(rec, def)
  local out = {}
  local function add(list)
    for _, s in ipairs(list or {}) do
      if type(s) == "table" and type(s.x) == "number" and type(s.z) == "number" then out[#out + 1] = { x = s.x, z = s.z, r = tonumber(s.r) or 200, kind = s.kind, title = title(s) } end
    end
  end
  add(def and def.stops)
  if rec and rec.stops ~= (def and def.stops) then add(rec.stops) end
  return out
end

-- pure core (tests): may a plot of half size P stand at (lx, lz)? env = { roadX = fn(z), length, stops, camps = { {x,z,title} },
-- jumps = { {x,z} }, ghosts = { {x,z,P} }, chunksX = { x0, x1 } (u), lot = bool } -> ok, why
function M.rule(env, lx, lz, P)
  local C = require("src.colosseum.plus.outpost.OutpostData8").CLAIM
  local D = require("src.colosseum.plus.outpost.OutpostData")
  local R = D.RULES
  P = P or R.plot
  local rx = env.roadX and env.roadX(lz) or 0
  local off = abs(lx - rx)
  if not env.lot then
    if off < R.minOff + P * 0.5 then return why("road") end -- (round 1's gap: the plot's centre half a plot beyond the walk band)
    if C.maxOff and off > C.maxOff then return why("far") end -- farclaim1: no limit any more
  end
  if env.chunksX and (lx - P < env.chunksX[1] + C.edge or lx + P > env.chunksX[2] - C.edge) then return why("edge") end
  if env.length and (lz < C.gate or lz > env.length - C.gate) then return why("gate") end
  local reach = P * 1.42 -- the plot's corner
  for _, s in ipairs(env.stops or {}) do
    local gap = SMALL[s.kind or ""] and 30 or C.stop
    local d = sqrt((lx - s.x) ^ 2 + (lz - s.z) ^ 2)
    if d < s.r + gap + reach then return why("stop", "TOO CLOSE TO " .. (s.title or "A ROADSIDE STOP")) end
  end
  for _, c in ipairs(env.camps or {}) do
    if (lx - c.x) ^ 2 + (lz - c.z) ^ 2 < (C.camp + reach) ^ 2 then return why("camp", "TOO CLOSE TO " .. (c.title or "AN ENEMY CAMP")) end
  end
  for _, j in ipairs(env.jumps or {}) do
    if (lx - j.x) ^ 2 + (lz - j.z) ^ 2 < (C.jump + reach) ^ 2 then return why("jump") end
  end
  for _, g in ipairs(env.ghosts or {}) do
    local gp = g.P or R.plot
    if abs(lx - g.x) < P + gp + C.ghost and abs(lz - g.z) < P + gp + C.ghost then return why("ghost") end
  end
  return true
end

-- the field's environment of a road (Outpost's state `st`) -> env
function M.env(OP, st, lx, lz)
  local seg, def, rec = st.seg, st.segDef or {}, st.rec
  local room = OP.roomName(st)
  local env = { roadX = seg and seg.roadX, length = seg and seg.length, stops = M.stops(rec, def), camps = {}, jumps = {}, ghosts = {} }
  if type(def.chunks) == "table" and def.chunks.x0 then env.chunksX = { def.chunks.x0 * 2048, (def.chunks.x1 + 1) * 2048 } end
  local lot = OP.lotAt(def, lx, lz, 0)
  if lot and (lx - lot.x) ^ 2 + (lz - lot.z) ^ 2 <= ((lot.r or 140) * 0.5) ^ 2 then env.lot = lot end
  local rX = function(z) return seg and seg.roadX and seg.roadX(z) or 0 end
  pcall(function()
    for _, c in ipairs(require("src.colosseum.plus.enemycamp.CampData").CAMPS or {}) do
      if c.road == room and c.z then env.camps[#env.camps + 1] = { x = rX(c.z) + (c.off or 0), z = c.z, title = c.title } end
    end
  end)
  pcall(function()
    local JS = require("src.colosseum.plus.jump.JumpSites")
    for _, list in ipairs({ JS.ROADS or {}, JS.ROOMS or {} }) do
      for _, j in ipairs(list) do if j.road == room and j.z then env.jumps[#env.jumps + 1] = { x = rX(j.z) + (j.off or 0), z = j.z } end end
    end
  end)
  pcall(function()
    local V = package.loaded["src.colosseum.plus.outpost.OutpostVisit"]
    for _, g in ipairs(V and V.ghosts or {}) do
      if type(g.cx) == "number" and type(g.cz) == "number" then env.ghosts[#env.ghosts + 1] = { x = g.cx, z = g.cz } end
    end
  end)
  return env
end

-- Outpost.claimOk's body: OP = the Outpost module, st its road state; P = the plot half size to test (nil: the rule's)
function M.claimOk(OP, st, lx, lz, P)
  M.stats.tests = M.stats.tests + 1
  local D = require("src.colosseum.plus.outpost.OutpostData")
  local R = D.RULES
  P = P or R.plot
  if not R.rooms[OP.roomName(st) or ""] or not st.seg or (st.segDef and (st.segDef.sea or st.segDef.seabed)) then return why("noroad") end
  local env = M.env(OP, st, lx, lz)
  if env.lot and P <= R.plot then return true end -- a levelled LOT takes a claim at once (POSTGAME made it clear of everything)
  local ok, w = M.rule(env, lx, lz, P)
  if not ok then return false, w end
  -- the road's keep circles / decor / water at the centre, the corners and the edge midpoints
  local pts = { { 0, 0 }, { -P, -P }, { P, -P }, { -P, P }, { P, P }, { 0, -P }, { 0, P }, { -P, 0 }, { P, 0 } }
  for _, c in ipairs(pts) do
    local okL, wl = OP.landFree(st, lx + c[1], lz + c[2], R.keepPad * 0.5)
    if not okL then return why(wl or "decor") end
  end
  -- near-flat (the slope allowance grows with the plot a little)
  if st.frame and st.coll then
    local lo, hi = math.huge, -math.huge
    for _, c in ipairs(pts) do
      local wx, wz = st.frame:toWorld(lx + c[1], lz + c[2])
      local y = st.coll:sample(wx, wz) or 0
      lo, hi = min(lo, y), max(hi, y)
    end
    local C8 = require("src.colosseum.plus.outpost.OutpostData8").CLAIM
    if hi - lo > (C8.slope or R.slopeMax) * max(1, P / R.plot) then return why("steep") end -- (foundations / levels take up the rest)
  end
  for _, n in ipairs(OP.nodes or {}) do
    if abs(n.lx - lx) < P + 20 and abs(n.lz - lz) < P + 20 then return why("node") end
  end
  return true
end

return M
