-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 17 (user bug 2026-12-19: "HOUSES ARE FLOATING" in the GREEN AGE valley; "the VENUSAUR's feet
-- sink through the floor"): PROPS AND MODELS SEATED ON THE TERRAIN.
--   * PROPS: PlusField snaps a prop to the floor under its CENTRE (within a step x 2). On relief (polish/PolishRelief:
--     noise, trails' grooves, mounds, shores) a wide piece - a root house 100 u across - then hangs over the ground
--     where it falls away. M.seatY samples the floor over the whole FOOTPRINT (a grid over the piece's collision
--     box / circle, else its cut's bounds) and sets the piece at the LOWEST point (7 x 7 samples): the high side sinks into the slope
--     like a foundation, nothing hangs in the air. A piece on a raised level / ramp (its centre's floor above the
--     ground's) is left alone (a level's edge is not a slope). Opt-in per room: ground.seatProps = true (the LEGENDS
--     rooms; tests/colosseum_ground17_test.lua checks every + room and lists the others). Never seated (M.seatable): a
--     record with an explicit y (stacked / on a platform / hung - the height is meant), `seat = false`, wall / hanging
--     pieces (lamps, sconces, awnings, banners).
--   * MODELS: a captive (plus/lava LavaField) or a legendShow (legends/LegendField) was placed by its model ORIGIN at
--     the given y: a model whose idle reaches below its origin (the VENUSAUR's feet) sank, one whose origin is high
--     floated. Seated like FOLLOW seats its walkers: the idle's lowest point (follow/Follow.rigOf - its `ground`) on
--     the floor under it, plus the record's own y (a hover: CELEBI's). A captive's magma breath (LavaField bobs its y
--     2.2 u) is dropped in a seated room (no magma there: a lying VENUSAUR does not bob through the floor).
--   * A DISC CUT carries its disc placement: the cut's pivot is its LOWEST vertex, so a rock that lay tilted on a slope,
--     or a root house whose one root tip reached down a bank, stood on that one point and the rest hung in the air (the
--     user's "floating houses": l17_before_village_hut1_low). M.baseSink reads the cut's own vertices once per model (a
--     6 x 6 grid over its footprint, the lowest vertex per cell): the MEDIAN of those cell bottoms is the piece's real
--     base and the piece sinks by that much (the tip / the low corner goes into the ground) - ONLY for the cuts known to
--     sit that way (M.SINKS: root houses, mossy / desert rocks, the snake root; capped 25-45 % of the height): a median
--     is not the base of a house with eaves, a wall on posts or a tower on legs.
-- LegendField.tick calls M.tick (props once each, captives) and M.showY (its legendShow). No shared-file edits.

local M = {}
M.stats = { seated = 0, sunk = 0, skipped = 0, models = 0 }
M.whys = {}   -- why -> count (the harness logs it)
M.OFF = os and os.getenv and os.getenv("LEGENDGROUND_OFF") == "1" or false   -- (the harness's before-frames only)
M.MAX_SINK = 14   -- never sink a piece more than this (a cliff edge under one corner is the room's problem, not a slope)
M.N = 7           -- footprint samples per side

local max, min, abs, cos, sin, rad = math.max, math.min, math.abs, math.cos, math.sin, math.rad

local function PR() return require("src.colosseum.plus.polish.PolishRelief") end

-- pure: the footprint half extents of a prop from its catalog def (tests) -> hx, hz | nil
function M.footprintOf(def, scale)
  if type(def) ~= "table" then return nil end
  local sc = (tonumber(scale) or 1) * (def.scale or 1)
  local cl = def.coll
  if type(cl) == "table" then
    local kind = cl[1] or cl.kind
    if kind == "cyl" then local r = (cl.r or 4) * (tonumber(scale) or 1); return r, r end
    if kind == "box" then
      if cl.w then return cl.w * (tonumber(scale) or 1), (cl.d or cl.w) * (tonumber(scale) or 1) end
      if def.box then return (def.box[4] - def.box[1]) / 2 * 0.92 * sc, (def.box[6] - def.box[3]) / 2 * 0.92 * sc end
    end
  end
  return nil
end

-- the ground's own height at (x, z) (relief, no levels)
local function groundH(coll, x, z)
  if coll and coll.relief then return PR().floorH(coll.relief, x, z) end
  return 0
end
M.groundH = groundH

-- pure (given a collision with floorAt): the seated y of a piece standing at (x, y, z), facing f, half extents hx / hz.
-- -> y' (== y when it stays), why
function M.seatY(coll, x, y, z, f, hx, hz)
  if not (coll and coll.floorAt and hx and hz) then return y, "no footprint" end
  local cy = coll:floorAt(x, z, y + 5, 10)
  if type(cy) ~= "number" then return y, "no floor" end
  if abs(cy - y) > 0.25 then return y, "not on the floor" end        -- placed above / below it on purpose
  if abs(cy - groundH(coll, x, z)) > 0.5 then return y, "on a level" end
  local rr = rad(f or 0)
  local c, s = cos(rr), sin(rr)
  local lo = cy
  local n = M.N
  for i = 0, n - 1 do for j = 0, n - 1 do
    local lx, lz = (-1 + 2 * i / (n - 1)) * hx, (-1 + 2 * j / (n - 1)) * hz
    local px, pz = x + c * lx + s * lz, z - s * lx + c * lz
    local h = groundH(coll, px, pz)
    if h < lo then lo = h end
  end end
  if cy - lo <= 0.3 then return y, "level" end
  return max(lo, cy - M.MAX_SINK), "seated"
end

-- the real base of a cut model above its pivot (model units, scaled): see the header. Cached per model.
M.NOSINK = { "tree", "trunk", "spire", "palm", "pine", "column", "post", "lamp", "sign", "mast", "pole", "bush", "fern", "flower",
  "plant", "grass", "reed", "sprout", "leaf", "canopy", "bough", "hedge", "cactus", "shrub" }
-- ONLY the disc cuts known to carry a slope / a hanging tip sink by their base (a median over a building with eaves, a wall
-- on posts or a water tower on legs is NOT its base: lq14_yard's walls / pyrite_market's tower / the daycare's house went
-- 18-40 u under in a first wide pass). { pattern, cap as a share of the height }
M.SINKS = { { "root_house", 0.45 }, { "rock_moss", 0.3 }, { "root_snake", 0.45 }, { "rock_", 0.25 }, { "boulder", 0.25 }, { "stone_", 0.25 } }
function M.baseSink(m, ref)
  if not m then return 0 end
  if m._g17sink ~= nil then return m._g17sink end
  local sink = 0
  ref = tostring(ref or "")
  local skip, cap = false, nil
  for _, w in ipairs(M.NOSINK) do if ref:find(w, 1, true) then skip = true end end
  for _, w in ipairs(M.SINKS) do if not cap and ref:find(w[1], 1, true) then cap = w[2] end end
  if not cap then skip = true end
  local mesh = m.mesh and m.mesh.mesh
  local rec = m.rec
  if not skip and mesh and rec and rec.bmin and rec.bmax and mesh.getVertexCount then
    local n = mesh:getVertexCount()
    local bn, bx = rec.bmin, rec.bmax
    local H = bx[2] - bn[2]
    local G = 6
    local cell = {}
    local sx, sz = math.max(1e-3, bx[1] - bn[1]), math.max(1e-3, bx[3] - bn[3])
    local step = math.max(1, math.floor(n / 6000))
    for i = 1, n, step do
      local x, y, z = mesh:getVertex(i)
      local ci = math.min(G - 1, math.max(0, math.floor((x - bn[1]) / sx * G)))
      local cj = math.min(G - 1, math.max(0, math.floor((z - bn[3]) / sz * G)))
      local k = cj * G + ci
      if not cell[k] or y < cell[k] then cell[k] = y end
    end
    local low = {}
    for _, y in pairs(cell) do low[#low + 1] = y - bn[2] end
    if #low >= 4 then
      table.sort(low)
      sink = math.min(low[math.floor((#low + 1) / 2)], (cap or 0.25) * H, 40)
    end
  end
  m._g17sink = sink
  return sink
end

-- runtime (PlusField.inject's hook, after the piece's collision is placed): seat a prop actor in an opted-in room
function M.seat(f, e, a)
  local ok, err = pcall(M.seat0, f, e, a)
  if not ok then M.whys["error"] = (M.whys["error"] or 0) + 1; M.lastError = tostring(err) end
end
-- never seated: an explicit y (stacked on a prop, on a platform / level top, hung on a wall: its height is meant), `seat =
-- false` on the record, and wall / hanging pieces
M.NOSEAT = { "wall_lamp", "sconce", "hanging", "awning", "neon", "banner", "lamp_cone", "tube_light", "wall_",
  "lily_pads" } -- lily1: they swim; seated on the relief they sank to the pond's bed
function M.seatable(e)
  if type(e) ~= "table" or not e.piece or e.seat == false or e.noSeat then return false end
  if math.abs(tonumber(e.y) or 0) > 0.5 then return false end
  local ref = tostring(e.piece)
  for _, w in ipairs(M.NOSEAT) do if ref:find(w, 1, true) then return false end end
  return true
end
function M.seat0(f, e, a)
  local room = f and f.rec and f.rec.plusRoom
  if M.OFF or not (room and room.ground and room.ground.seatProps and a) or not M.seatable(e) then return end
  local hx, hz
  local sh = a.plusShape
  if sh and sh.kind == "cyl" and sh.r then hx, hz = sh.r, sh.r
  elseif sh and sh.kind == "box" and sh.w then hx, hz = sh.w, sh.d or sh.w end
  if not hx then
    local rec = a.m and a.m.rec
    if rec and rec.bmin and rec.bmax then
      hx, hz = (rec.bmax[1] - rec.bmin[1]) / 2 * 0.85, (rec.bmax[3] - rec.bmin[3]) / 2 * 0.85
    end
  end
  if not hx or hx < 2 then M.stats.skipped = M.stats.skipped + 1; return end
  local co = f.coll
  local base = co and (co.hmBase or co) -- (a room with obstacles wraps its collision: hm/HmGround.proxy - the relief is on the base)
  if not (base and base.relief) then return end
  -- a ground prop (its record's y within PlusField's snap of the floor) starts ON the floor under its centre
  local ey = tonumber(e.y) or 0
  local cy0 = base:floorAt(a.x, a.z, ey + 5, 10)
  if type(cy0) == "number" and math.abs(cy0 - ey) < 10 then a.y = cy0 end
  local y, why = M.seatY(base, a.x, a.y, a.z, a.facing, hx, hz)
  M.whys[why] = (M.whys[why] or 0) + 1
  if why == "seated" or why == "level" then
    local okS, sink = pcall(M.baseSink, a.m, e.piece)
    sink = okS and tonumber(sink) or 0
    if why == "seated" or sink > 0.3 then
      M.stats.seated = M.stats.seated + 1
      if a.y - (y - sink) > M.stats.sunk then M.stats.sunk = a.y - (y - sink); M.stats.sunkId = tostring(e.id) .. " " .. tostring(e.piece) .. " in " .. tostring(room.id) end
      if a.y - (y - sink) > 12 then M.deep = M.deep or {}; M.deep[#M.deep + 1] = ("%s %s %.1f (base %.1f)"):format(tostring(room.id), tostring(e.id), a.y - (y - sink), sink) end
      a.y = y - sink
      a._g17sink = sink
      a._settled8 = true -- (polish/PolishEdge.settle lifts a prop whose centre is under the relief back onto it: this one is seated on purpose)
    end
  end
end

-- ---- models ---------------------------------------------------------------------------------------------------------
-- the idle's lowest point of a model (model units; FOLLOW's rig analysis), cached on the model
local function groundOf(a)
  local m = a and a.m
  if not m then return 0 end
  if m._g17 ~= nil then return m._g17 end
  local g = 0
  local ok, F = pcall(require, "src.colosseum.follow.Follow")
  if ok and F.rigOf then
    local okR, rig = pcall(F.rigOf, m, a.clip or nil, nil)
    if okR and rig and rig.ground then g = rig.ground end
  end
  if g == 0 and m.rec and m.rec.bmin then g = m.rec.bmin[2] or 0 end
  m._g17 = g
  M.stats.models = M.stats.models + 1
  return g
end
M.groundOf = groundOf

-- the floor under a model's spot (the highest surface: a dais, a level)
local function floorUnder(f, x, z)
  local c = f and f.coll
  c = c and (c.hmBase or c)
  if c and c.floorAt then local ok, h = pcall(c.floorAt, c, x, z, 400, 0); if ok and h then return h end end
  return 0
end

-- LegendField's legendShow: the y that puts the idle's lowest point at the floor + def.y (+ bob)
function M.showY(f, a, def, bob)
  if M.OFF then return (def.y or 0) + (bob or 0) end
  if a._g17floor == nil then a._g17floor = floorUnder(f, def.x, def.z) end
  local g = groundOf(a)
  return a._g17floor + (def.y or 0) - g * (a.lgScale or 1) + (bob or 0)
end

-- every field update in an opted-in room: each prop actor seated ONCE (after the room's ground is built - PlusField
-- injects before hm/HmGround.enter has the relief; polish/PolishEdge.settle is told the seat is deliberate)
function M.props(f)
  local room = f and f.rec and f.rec.plusRoom
  if M.OFF or not (room and room.ground and room.ground.seatProps and f.npcs) then return end
  local co = f.coll
  local base = co and (co.hmBase or co)
  if not (base and base.relief) then return end
  for _, a in ipairs(f.npcs) do
    if a.plusKind == "props" and a.plus and a.plus.piece and not rawget(a, "_g17seat") then
      a._g17seat = true
      M.seat(f, a.plus, a)
    end
  end
end

-- captives in an opted-in room: the world matrix's height = the floor + the record's y - the idle's lowest point
function M.tick(session, f)
  M.props(f)
  local room = f and f.rec and f.rec.plusRoom
  if M.OFF or not (room and room.ground and room.ground.seatProps and room.lava and room.lava.captives and f.npcs) then return end
  for _, a in ipairs(f.npcs) do
    if a.lavaCaptive and not rawget(a, "_g17w") then
      local c
      for _, x in ipairs(room.lava.captives) do if x.id == a.lavaCaptive then c = x end end
      if c then
        local orig = a.world
        local base = floorUnder(f, c.x, c.z) + (c.y or 0)
        local g = groundOf(a)
        a._g17w = true
        a.world = function(self)
          local w = orig(self)
          w[8] = base - g * (w[6] or 1)
          return w
        end
      end
    end
  end
end

return M
