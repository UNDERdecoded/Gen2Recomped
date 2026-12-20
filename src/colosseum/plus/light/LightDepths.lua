-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 4: chapter E9 RELIC DEPTHS (COLOSSEUM_PLUS.md 3.5 E9, 7.7, 7.12) - the rules behind its rooms.
--
--   THE GATE: the three SEALED HEARTS (7.7: Shadow GROUDON, REGISTEEL, DEOXYS - the + roster's `purify = "sealed"` rows
--     sh_groudon / Registeel / Deoxys) opened by a Light ritual and purified. Each one seen in the party, purified (no
--     Shadow id) and unsealed, sets the + flag light.sealed_<key> (kept: a POKeMON later traded away still counts);
--     all three set e9.gate (the chapter's offer). READ ONLY of the POKeMON.
--   THE BEAM HALL (plus:e9_beams): a sun-shaft falls on the SUN STONE and throws a beam north; MIRROR STONES on a grid
--     send it on in the direction each one faces (N/E/S/W, + vars e9.m_<id> 0..3). A mirror turns only for a party
--     whose LEAD is LIGHT or better (tier >= 1: LightRules.tier, the read API); a DARK STONE drinks the beam; the
--     CRYSTAL takes it only from its cut sides (east / west). The crystal lit -> e9.beam (the north slab sinks).
--     The PRISM ALCOVE answers only an IRIDESCENT lead (tier >= 3): the beam split into colours, a gift.
--   THE SHIFTING HALL (plus:e9_shift): three arches; one is the way on, the other two turn the hall back to its start.
--     Three right choices in a row open the inner gate (e9.shifted). Which arch is right is rolled per stage from the
--     + var e9.shift_seed (re-rolled on a wrong turn). A RADIANT lead (tier >= 2) SEES the right arch (its carving
--     lights: + flag e9.see_<w|c|e>); a LIGHT lead only FEELS it (e9.feel_<..>: a faint warmth); without Light the hall
--     is walked by guess (never a soft-lock: a wrong arch only turns it back).
--   THE TIME GROVE's door at the hall's far end is E10's way in (left closed: the end hook of this round).

local Rules = require("src.colosseum.plus.light.LightRules")

local M = {}
M.stats = { gateChecks = 0, sealedSeen = 0, traces = 0, turns = 0, refused = 0 }

M.SEALED = {
  { key = "groudon", species = 405, name = "GROUDON" },
  { key = "registeel", species = 403, name = "REGISTEEL" },
  { key = "deoxys", species = 410, name = "DEOXYS" },
}
M.GATE_FLAG = "e9.gate"

local function log(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or fmt
  pcall(function() require("src.core.Logger").info("colosseum+ light depths: " .. msg) end)
end

-- ---- the gate (pure over a store + a party) -------------------------------------------------------------------
function M.isOpened(m, sp)
  -- registeel1: a SEALED heart counts once it is OPENED (the Light ritual's unseal: plusUnsealed), Shadow or not - as LQ04 /
  -- LQ12 set their flags at the unseal; a purified one (no Shadow id) still counts
  return type(m) == "table" and m.species == sp and not m.egg and (m.plusUnsealed or (not Rules.isShadow(m) and m.purified)) and true or false
end
function M.sealedCount(store)
  local n = 0
  for _, s in ipairs(M.SEALED) do if store and store:flag("light.sealed_" .. s.key) then n = n + 1 end end
  return n
end
function M.watch(store, party)
  if not (store and store.flag) then return 0 end
  M.stats.gateChecks = M.stats.gateChecks + 1
  local changed = 0
  for _, s in ipairs(M.SEALED) do
    local fl = "light.sealed_" .. s.key
    if not store:flag(fl) then
      for _, m in ipairs(party or {}) do
        if M.isOpened(m, s.species) then store:setFlag(fl, true); changed = changed + 1; M.stats.sealedSeen = M.stats.sealedSeen + 1; log("%s's sealed heart seen opened", s.name) break end
      end
    end
  end
  if M.sealedCount(store) >= #M.SEALED and not store:flag(M.GATE_FLAG) then
    store:setFlag(M.GATE_FLAG, true); changed = changed + 1; log("all three sealed hearts opened: E9 can start")
  end
  if changed > 0 then store.dirty = true end
  return changed
end

-- ---- the beam hall (pure) -------------------------------------------------------------------------------------------
M.DIRS = { [0] = { 0, -1, "N" }, [1] = { 1, 0, "E" }, [2] = { 0, 1, "S" }, [3] = { -1, 0, "W" } } -- (-z = north, toward the back)
-- the hall's grid (rooms/e9_beams.lua reads the same table for its stones / triggers)
M.BEAM = {
  source = { x = 0, z = 140, dir = 0 },
  nodes = {
    { id = "a", kind = "mirror", x = 0, z = 40, start = 0 },
    { id = "b", kind = "mirror", x = -100, z = 40, start = 2 },
    { id = "c", kind = "mirror", x = 100, z = 40, start = 1 },
    { id = "d", kind = "mirror", x = -100, z = -110, start = 0 },
    { id = "e", kind = "mirror", x = 100, z = -110, start = 0 },
    { id = "k", kind = "dark", x = 0, z = -40 },
    { id = "x", kind = "crystal", x = 0, z = -110, from = { [1] = true, [3] = true } }, -- takes a beam travelling E or W
  },
  bounds = { x0 = -140, z0 = -230, x1 = 140, z1 = 190 },
}
function M.mirrorState(st, node)
  local v = st and st[node.id]
  if v == nil then v = node.start or 0 end
  return math.floor(tonumber(v) or 0) % 4
end
-- trace: st = { [mirror id] = 0..3 }; returns { pts = { { x, z } }, hit = node id | nil, lit = bool, why }
function M.trace(st, B)
  B = B or M.BEAM
  M.stats.traces = M.stats.traces + 1
  local x, z, dir = B.source.x, B.source.z, B.source.dir
  local pts = { { x, z } }
  local seen = {}
  for _ = 1, 16 do
    local d = M.DIRS[dir]
    -- the nearest node straight ahead
    local best, bd = nil, math.huge
    for _, n in ipairs(B.nodes) do
      local dx, dz = n.x - x, n.z - z
      local along = dx * d[1] + dz * d[2]
      local side = math.abs(dx * d[2] - dz * d[1])
      if along > 1 and side < 1 and along < bd then best, bd = n, along end
    end
    if not best then
      -- out to the wall
      local b = B.bounds
      local ex = d[1] > 0 and b.x1 or (d[1] < 0 and b.x0 or x)
      local ez = d[2] > 0 and b.z1 or (d[2] < 0 and b.z0 or z)
      pts[#pts + 1] = { ex, ez }
      return { pts = pts, hit = nil, lit = false, why = "wall" }
    end
    pts[#pts + 1] = { best.x, best.z }
    if best.kind == "dark" then return { pts = pts, hit = best.id, lit = false, why = "dark" } end
    if best.kind == "crystal" then
      local ok = best.from and best.from[dir]
      return { pts = pts, hit = best.id, lit = ok and true or false, why = ok and "lit" or "face" }
    end
    -- a mirror: on in its own direction (never straight back the way the beam came)
    local nd = M.mirrorState(st, best)
    if nd == (dir + 2) % 4 then return { pts = pts, hit = best.id, lit = false, why = "back" } end
    local key = best.id .. nd
    if seen[key] then return { pts = pts, hit = best.id, lit = false, why = "loop" } end
    seen[key] = true
    x, z, dir = best.x, best.z, nd
  end
  return { pts = pts, lit = false, why = "cap" }
end
-- the store's mirror states
function M.states(store)
  local st = {}
  for _, n in ipairs(M.BEAM.nodes) do if n.kind == "mirror" then st[n.id] = store and store:var("e9.m_" .. n.id) end end
  return st
end
-- a turn (the script): needs a LIGHT lead (tier >= 1); returns ok, newState
M.TURN_TIER = 1
function M.turn(store, id, leadTier)
  local node
  for _, n in ipairs(M.BEAM.nodes) do if n.id == id and n.kind == "mirror" then node = n end end
  if not node then return false end
  if (leadTier or 0) < M.TURN_TIER then M.stats.refused = M.stats.refused + 1; return false end
  local s = (M.mirrorState(M.states(store), node) + 1) % 4
  store:setVar("e9.m_" .. id, s)
  M.stats.turns = M.stats.turns + 1
  return true, s
end

-- ---- the shifting hall (pure) ----------------------------------------------------------------------------------------
M.ARCHES = { "w", "c", "e" }
M.SHIFT_STAGES = 3
M.SEE_TIER, M.FEEL_TIER = 2, 1
function M.rightArch(seed, stage)
  local h = math.sin((tonumber(seed) or 1) * 12.9898 + (tonumber(stage) or 0) * 78.233) * 43758.5453
  h = h - math.floor(h)
  return M.ARCHES[1 + math.floor(h * 3) % 3]
end
-- the hall's flags for the current stage and the lead's tier (LightDepths.tick keeps them)
function M.shiftFlags(store, leadTier)
  local stage = store:var("e9.stage") or 0
  local right = stage < M.SHIFT_STAGES and M.rightArch(store:var("e9.shift_seed") or 1, stage) or nil
  local changed = false
  for _, a in ipairs(M.ARCHES) do
    local see = right == a and (leadTier or 0) >= M.SEE_TIER
    local feel = right == a and (leadTier or 0) >= M.FEEL_TIER and not see
    if (store:flag("e9.see_" .. a) and true or false) ~= see then store:setFlag("e9.see_" .. a, see); changed = true end
    if (store:flag("e9.feel_" .. a) and true or false) ~= feel then store:setFlag("e9.feel_" .. a, feel); changed = true end
  end
  return right, changed
end

-- ---- the seam (LightField.tick) -------------------------------------------------------------------------------------
function M.tick(session, f)
  local store = session and session.store
  if not store then return end
  M.t = (M.t or 0) + 1
  local LF = require("src.colosseum.plus.light.LightField")
  local party = LF.partyOf(f)
  if M.t % 90 == 1 and not store:flag(M.GATE_FLAG) then M.watch(store, party) end
  -- in the Depths only: the lead's sight in the shifting hall
  local room = f and f.rec and f.rec.plusRoom and f.rec.plusRoom.id
  if room == "plus:e9_shift" and M.t % 15 == 1 then
    local lead = party[1]
    M.shiftFlags(store, lead and Rules.tier(lead) or 0)
  end
end

-- ---- the beam's look (LightHollow.draw3d calls this for a room with look.beam) ----------------------------------------
-- returns the segments to draw: { { x0, z0, x1, z1, lit } } and the mirrors' facing stubs
function M.drawList(store)
  local tr = M.trace(M.states(store))
  local segs = {}
  for i = 1, #tr.pts - 1 do segs[#segs + 1] = { tr.pts[i][1], tr.pts[i][2], tr.pts[i + 1][1], tr.pts[i + 1][2] } end
  local stubs = {}
  local st = M.states(store)
  for _, n in ipairs(M.BEAM.nodes) do
    if n.kind == "mirror" then local d = M.DIRS[M.mirrorState(st, n)]; stubs[#stubs + 1] = { n.x, n.z, n.x + d[1] * 12, n.z + d[2] * 12 } end
  end
  return segs, stubs, tr
end

return M
