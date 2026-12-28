-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- CPLUS-RES-1 (-- cpres1; user 2026-12-28: "some rock on the road I can just phase right through and there's areas with floating
-- objects in the roads"). RoadDecor.place's "-- cpres1" line, for every road piece it places:
--   * SEAT: the piece stands on the DRAWN ground - the terrain grid's bilinear height (TerrainCollision.fastSample: the same
--     corners the chunk mesh and the collision grid use), not the pure height function between grid points (a piece on a
--     cliff / mesa edge stood on the function's top while the 32 u grid drew the slope lower: it hung in the air);
--   * SOLID: a big rock / boulder / tree trunk / column cactus / scrap pile whose catalog entry has no collider gets one, sized
--     from the piece kind (outpost/DecorNodes1's table: one table for "mineable" and "solid"); small stones, grass, scrub and
--     flat slabs stay walk-through. RoadBiomeDecor's "-- cpres1" line then scales the collider with the piece (a biome piece is
--     placed at scale 1 and scaled after - its collider stayed scale-1 size: Wes walked into a 2x rock).
-- Records a.decBoxR (model box half-width, unscaled) for DecorNodes1. Pure but for the live road (st.coll); no love.* calls.
local M = {}
M.ON = true
M.SEAT = true
M.SEAT_MIN = 0.75 -- u: a smaller difference is left alone
M.stats = { seated = 0, maxLift = 0, solid = 0 }
-- kind -> how its collider is sized: { "box", k } = k x the model's box half-width, { "trunk", r } = a fixed trunk radius;
-- min = the smallest box half-width (unscaled) that gets one
M.SOLID = {
  dec_tree = { "trunk", 5, min = 0 }, dec_trunk = { "trunk", 4, min = 0 }, dec_cactus = { "trunk", 4, min = 6 },
  dec_rock = { "box", 0.6, min = 5 }, dec_rock_big = { "box", 0.6, min = 5 }, dec_basalt = { "box", 0.6, min = 5 },
  dec_snowrock = { "box", 0.6, min = 5 }, dec_scrap = { "box", 0.5, min = 6 }, dec_log = { "box", 0.35, min = 8 },
}

-- the model's box half-width (x / z) and height -> r, h | nil
function M.boxOf(m)
  local info = m and m.piece and m.piece.info
  local b0, b1 = info and info.bmin, info and info.bmax
  if not (type(b0) == "table" and type(b1) == "table") then local mi = m and m.mesh and m.mesh.info; b0, b1 = mi and mi.bmin, mi and mi.bmax end
  if type(b0) == "table" and type(b1) == "table" and b0[1] and b1[1] and b0[3] and b1[3] then
    return math.max(b1[1] - b0[1], b1[3] - b0[3]) * 0.5, (b1[2] or 0) - (b0[2] or 0)
  end
  return nil
end

-- pure: the collider radius for a piece of `kind` with box half-width br (nil = none)
function M.radiusFor(kind, br)
  local s = kind and M.SOLID[kind]
  if not s then return nil end
  if (br or 0) < (s.min or 0) then return nil end
  local r = s[1] == "trunk" and s[2] or (br or 0) * s[2]
  return math.max(2, math.min(60, r))
end

function M.after(st, a, m, ref, wx, wz, collide)
  if not (st and a) then return end
  local br = M.boxOf(m)
  a.decBoxR = br
  -- seat on the drawn ground
  if M.SEAT and st.coll and st.coll.stream and st.coll.fastSample then
    local okG, gy = pcall(st.coll.fastSample, st.coll, wx, wz)
    if okG and gy then
      local want = gy - 0.5
      local d = (a.y or want) - want
      if math.abs(d) > M.SEAT_MIN then
        a.y = want
        M.stats.seated = M.stats.seated + 1
        if d > M.stats.maxLift then M.stats.maxLift = d end
      end
    end
  end
  -- a collider for a big natural piece that has none
  if a.collCircle or collide == false and (br or 0) < 14 then return end
  local okD, DN = pcall(require, "src.colosseum.plus.outpost.DecorNodes1")
  local kind = okD and DN.kindOf(ref)
  local r = M.radiusFor(kind, br)
  if r and st.coll and st.coll.addCircle then
    st.coll:addCircle(wx, wz, r)
    a.collCircle = st.coll.circles[#st.coll.circles]
    M.stats.solid = M.stats.solid + 1
  end
end

return M
