-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 17 (COLOSSEUM_PLUS.md 43.54; tag "-- build17"): THE RESOURCE FIELD placed on the live road.
-- Outpost.nodeSpots' "-- build17" line hands its spot list here; this adds the field's nodes (OutpostData17: candidates in three
-- bands each side, kinds by the land / band / water / wrecks / road). A spot is kept only when, on the live road:
--   * Outpost.landFree (road band, water, lava, flats, plazas, stops, finds, doors, people, props, entries, rail track, keep
--     circles) and Outpost.nodeClearAt (buildable lots, jump sites, enemy camps, steep ground and rock / prop colliders:
--     OutpostData3 / OutpostData8) pass;
--   * it is off every tunnel / cave / hidden hollow and every OUTCROP BUTTE (road/RoadBore11.blocks with nodeOk off, and
--     road/RoadBoreHill16.radius >= 1.1 - CPLUS-ROADS-16's rule);
--   * the land is reachable on foot: within FIELD.rise of the road's height beside it, and no stretch of the walk in from the
--     road's shoulder steeper than FIELD.climb (no nodes up on mesas / plateaus or down in pits);
--   * the node's own ground is level (FIELD.slopeR / slopeRise, read from the road's height function: the far bands lie
--     outside the collision chunks built at the time);
--   * it keeps FIELD.spacing from every other node and is outside the player's claim plot on this road.
-- Pure but for the live road it reads (st.seg / st.segDef / st.decor / st.decorHeight); no love.*.

local M = {}
M.ON = true
M.stats = { tried = 0, placed = 0, drop = {} }

local D17 = require("src.colosseum.plus.outpost.OutpostData17")
local floor, abs, sqrt, cos, sin = math.floor, math.abs, math.sqrt, math.cos, math.sin
local hash = D17.hash

-- the draw reach of a gathering node (Outpost.tick's "-- build17" cull line): 2,600 u (placeActor's drawFar), LOW x 0.6 as
-- RoadDecor.update (st.lowDecor)
M.CULL = true
M.REACH, M.REACH_LOW = 2600, 1560
function M.reach(st) return (st and st.lowDecor) and M.REACH_LOW or M.REACH end

local function drop(why) M.stats.drop[why] = (M.stats.drop[why] or 0) + 1; return false end

-- the height of a road point (road units)
local function heightFn(st)
  local fr = st.seg and st.seg.frame or st.frame
  local H = st.decorHeight or (st.seg and st.seg.height)
  if not (fr and H) then
    if st.coll and st.coll.sample and st.frame then
      return function(x, z) local wx, wz = st.frame:toWorld(x, z); return st.coll:sample(wx, wz) end
    end
    return nil
  end
  return function(x, z) local wx, wz = fr:toWorld(x, z); return H(wx, wz) end
end
M.heightFn = heightFn

-- pure: is the walk in from the road to (x, z) on gentle land? h = fn(x, z), roadX = fn(z). -> ok, why
function M.reachable(h, roadX, x, z, F)
  F = F or D17.FIELD
  local rx = roadX(z)
  local side = x > rx and 1 or -1
  local x0 = rx + side * 260
  local h0 = h(x0, z)
  local hx = h(x, z)
  if not (h0 and hx) then return true end
  if abs(hx - h0) > F.rise then return false, "rise" end
  local dist = abs(x - x0)
  local n = math.max(1, floor(dist / F.walkStep))
  local prev = h0
  for k = 1, n do
    local t = k / n
    local yk = h(x0 + (x - x0) * t, z)
    if yk then
      if abs(yk - prev) > F.climb * dist / n then return false, "climb" end
      prev = yk
    end
  end
  return true
end

-- pure: is the node's own ground level? -> bool
function M.level(h, x, z, F)
  F = F or D17.FIELD
  local lo, hi = math.huge, -math.huge
  for _, c in ipairs({ { 0, 0 }, { F.slopeR, 0 }, { -F.slopeR, 0 }, { 0, F.slopeR }, { 0, -F.slopeR } }) do
    local y = h(x + c[1], z + c[2])
    if y then lo, hi = math.min(lo, y), math.max(hi, y) end
  end
  return hi - lo <= F.slopeRise
end

-- off the tunnels / caves / hollows and the outcrop buttes (CPLUS-ROADS-16)
local function boreFree(seg, x, z)
  local list = seg and seg.bores11
  if not list then return true end
  local B11 = package.loaded["src.colosseum.plus.road.RoadBore11"]
  if not B11 then return true end
  local saved = B11.nodeOk
  B11.nodeOk = false
  local okB, blocked = pcall(B11.blocks, seg, x, z, 30)
  B11.nodeOk = saved
  if okB and blocked then return false end
  local okH, H16 = pcall(require, "src.colosseum.plus.road.RoadBoreHill16")
  if okH and H16 and H16.radius and B11.su then
    for _, b in ipairs(list) do
      if b.k16 then
        local s, u = B11.su(b, b.rx0 or seg.roadX(b.z), x, z)
        local okR, r = pcall(H16.radius, b, s, u)
        if okR and r and r < 1.1 then return false end
      end
    end
  end
  return true
end
M.boreFree = boreFree

-- near water? (rivers / pools / the sea class) within r
local function nearWater(seg, x, z, r)
  local W = seg and seg.water
  if not W then return false end
  local okR, RR = pcall(require, "src.colosseum.plus.road.RoadRiver")
  if not okR then return false end
  for _, d in ipairs({ { 0, 0 }, { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r } }) do
    local okW, cls, _, rv = pcall(RR.waterAt, W, x + d[1], z + d[2])
    if okW and (cls == "deep" or cls == "shallow") and not (type(rv) == "table" and rv.dry) then return true end -- (real water: not a bank, not a dry wash)
  end
  for _, pl in ipairs(W.pools or {}) do if (x - pl.x) ^ 2 + (z - pl.z) ^ 2 < (pl.r + (pl.flat or 0) + r) ^ 2 then return true end end
  return false
end

-- the road's wrecks / scrap landmarks (the offroad dressing's actors) -> { { x, z } } road units
local function wrecks(st)
  local out = {}
  for _, a in ipairs(st.decor or {}) do
    if a.pieceRef and D17.WRECK_PIECES[a.pieceRef] and st.frame and st.frame.toLocal then
      local ok, lx, lz = pcall(st.frame.toLocal, st.frame, a.x, a.z)
      if ok and lx then out[#out + 1] = { lx, lz } end
    end
  end
  return out
end

-- out = Outpost.nodeSpots' list so far (kept as is); OP = the Outpost module -> out with the field's spots appended
function M.more(OP, st, room, out)
  if not (M.ON and st and st.seg and room) then return out end
  local isRoom = false
  for _, r in ipairs(D17.ROOMS) do if r == room then isRoom = true break end end
  if not isRoom then return out end
  local seg, def = st.seg, st.segDef or {}
  local F = D17.FIELD
  local h = heightFn(st)
  M.stats = { tried = 0, placed = 0, drop = {}, room = room, kinds = {} }
  local taken = {}
  for _, sp in ipairs(out) do taken[#taken + 1] = { sp.lx, sp.lz } end
  local function spaced(x, z)
    for _, t in ipairs(taken) do if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < F.spacing * F.spacing then return false end end
    return true
  end
  -- the player's claim plot here
  local plot
  pcall(function()
    local S = require("src.colosseum.plus.outpost.OutpostState")
    local D = require("src.colosseum.plus.outpost.OutpostData")
    local base = S.base(OP.state(), room)
    if base and base.x then plot = { base.x, base.z, (D.plotOf and D.plotOf(base) or 96) + 50 } end
  end)
  local flavour = def.decor and def.decor.flavour
  local BD = package.loaded["src.colosseum.plus.road.RoadBiomeDecor"] or select(2, pcall(require, "src.colosseum.plus.road.RoadBiomeDecor"))
  local function ok(x, z)
    M.stats.tried = M.stats.tried + 1
    if seg.lx0 and (x < seg.lx0 + 260 or x > seg.lx1 - 260) then return drop("edge") end
    if plot and abs(x - plot[1]) < plot[3] and abs(z - plot[2]) < plot[3] then return drop("claim") end
    if not spaced(x, z) then return drop("spacing") end
    if not boreFree(seg, x, z) then return drop("bore") end
    local okL = OP.landFree(st, x, z, 30)
    if not okL then return drop("land") end
    if h then
      if not M.level(h, x, z, F) then return drop("level") end
      local okR, why = M.reachable(h, seg.roadX, x, z, F)
      if not okR then return drop(why or "reach") end
    end
    if not OP.nodeClearAt(st, room, x, z) then return drop("clear") end
    return true
  end
  local function add(id, kind, x, z, f)
    if not (require("src.colosseum.plus.outpost.OutpostData").NODES[kind]) then return drop("kind") end
    out[#out + 1] = { id = room .. ":f17_" .. id, kind = kind, lx = x, lz = z, f = f, field17 = true }
    taken[#taken + 1] = { x, z }
    M.stats.placed = M.stats.placed + 1
    M.stats.kinds[kind] = (M.stats.kinds[kind] or 0) + 1
    return true
  end
  local cands, seed = D17.candidates(room, seg.length or 0)
  for _, c in ipairs(cands) do
    local placed = false
    for try = 0, 3 do
      if placed then break end
      local off = c.off - try * 70                                  -- a retry steps in toward the road and along it
      local z = c.z + (try == 0 and 0 or (hash(c.i * 11 + try, seed + 29) - 0.5) * 260)
      local x = seg.roadX(z) + c.side * off
      if off >= F.bands[1][1] and ok(x, z) then
        local kit = "desert"
        if BD and BD.kitAt then
          local wx, wz = seg.frame:toWorld(x, z)
          local okK, k = pcall(BD.kitAt, seg, def, x, z, wx, wz)
          if okK and k then kit = k end
        end
        local list = D17.listFor(kit, flavour)
        local shore = nearWater(seg, x, z, F.shoreR)
        local f0 = floor(hash(c.i * 13, seed + 31) * 360)
        if add(c.i, D17.pick(list, c.band, 1, room, c.i, seed, shore), x, z, f0) then
          placed = true
          local hg = hash(c.i * 17, seed + 37)
          local n = hg < F.group[1] and 1 or (hg < F.group[2] and 2 or 3)
          for k = 2, n do
            local a = hash(c.i * 19 + k, seed + 41) * math.pi * 2
            local r = F.groupR[1] + hash(c.i * 23 + k, seed + 43) * (F.groupR[2] - F.groupR[1])
            local x2, z2 = x + cos(a) * r, z + sin(a) * r
            if ok(x2, z2) then add(c.i .. "_" .. k, D17.pick(list, c.band, k, room, c.i, seed, shore), x2, z2, floor(hash(c.i * 29 + k, seed + 47) * 360)) end
          end
        end
      end
    end
  end
  -- widefield1: the rest of the land (OutpostData17.WIDE). Ids are the cell's own ("w18_<column>_<row>"): the spots above keep theirs
  local W = D17.WIDE
  M.stats.wide, M.stats.high = 0, 0
  if W and M.WIDE ~= false and seg.lx0 then
    local function near(x, z) for _, t in ipairs(taken) do if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < W.gap * W.gap then return true end end return false end
    local function okW(x, z)
      if x < seg.lx0 + 260 or x > seg.lx1 - 260 then return false end
      if abs(x - seg.roadX(z)) < F.bands[1][1] or near(x, z) then return false end
      if plot and abs(x - plot[1]) < plot[3] and abs(z - plot[2]) < plot[3] then return false end
      if not boreFree(seg, x, z) or not OP.landFree(st, x, z, 30) then return false end
      if h and not M.level(h, x, z, F) then return false end
      return OP.nodeClearAt(st, room, x, z) and true or false
    end
    local cols, rows = floor((seg.lx1 - seg.lx0) / W.cell), floor(((seg.length or 0) - 2 * W.ends) / W.cell)
    for r = 0, rows do for c = 0, cols do
      local i = r * 64 + c + 1
      for try = 1, W.tries do
        local x = seg.lx0 + (c + hash(i * 7 + try * 3, seed + 101)) * W.cell
        local z = W.ends + (r + hash(i * 11 + try * 5, seed + 103)) * W.cell
        if okW(x, z) then
          x, z = floor(x), floor(z)
          local kit = "desert"
          if BD and BD.kitAt then
            local wx, wz = seg.frame:toWorld(x, z)
            local okK, k = pcall(BD.kitAt, seg, def, x, z, wx, wz)
            if okK and k then kit = k end
          end
          local rise = h and abs((h(x, z) or 0) - (h(seg.roadX(z), z) or 0)) or 0
          local band = (rise > W.high or abs(x - seg.roadX(z)) > W.far) and 3 or 2
          if add("w18_" .. c .. "_" .. r, D17.pick(D17.listFor(kit, flavour), band, 1, room, i, seed + 7, nearWater(seg, x, z, F.shoreR)), x, z, floor(hash(i * 13, seed + 107) * 360)) then
            M.stats.wide = M.stats.wide + 1
            if rise > W.high then M.stats.high = M.stats.high + 1 end
            break
          end
        end
      end
    end end
  end
  -- scrap round the road's wrecks / scrap landmarks
  for j, w in ipairs(wrecks(st)) do
    for try = 0, 5 do
      local a = hash(j * 7 + try, seed + 53) * math.pi * 2
      local r = F.wreckR[1] + hash(j * 9 + try, seed + 59) * (F.wreckR[2] - F.wreckR[1])
      local x, z = w[1] + cos(a) * r, w[2] + sin(a) * r
      if ok(x, z) then add("w" .. j, "scrap", x, z, floor(a * 57.3)); break end
    end
  end
  return out
end

return M
