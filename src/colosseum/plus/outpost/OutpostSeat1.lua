-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- CPLUS-RES-1 (-- cpres1; user 2026-12-28: "there's areas with floating objects in the roads" - road_r1, an outpost's window
-- walls / ladder / game props hanging above the desert by the red cliffs). An editor piece stands at the base's DATUM + its dy,
-- and the datum was the land's height at the claim's CENTRE only: a claim whose centre is on a rise / a cliff top / an outcrop
-- (or whose land changed under it since it was built - a later terrain round) put the whole base at that height over lower land.
-- The datum is now the height that SEATS the base's lowest storey on today's land: for each piece of the lowest storey
-- (dy within LOW of the lowest), the land under it minus its dy; the median of those. A base whose seat is within KEEP of the
-- centre height keeps the centre height exactly (no base that stood right moves). Same rule for your own base and for a
-- visited one (OutpostVisit's "-- cpres1" line passes its shifted pieces). Pure but for the height function it is given.
local M = {}
M.ON = true
M.LOW = 4     -- u: the lowest storey = pieces within this of the lowest dy
M.KEEP = 6    -- u: a seat this close to the centre height keeps the centre height
M.stats = { moved = 0, last = nil }

-- pure: base = { x, z, pieces = { { x, z, dy } } } (road units), dx / dz = a visited base's shift, h(lx, lz) -> land y,
-- centre = the land at the claim's centre -> datum
function M.seat(base, h, centre, dx, dz)
  if not (M.ON and base and type(base.pieces) == "table" and h) then return centre end
  dx, dz = dx or 0, dz or 0
  local lo = math.huge
  for _, p in ipairs(base.pieces) do if type(p.dy) == "number" and p.dy < lo then lo = p.dy end end
  if lo == math.huge then return centre end
  local est = {}
  for _, p in ipairs(base.pieces) do
    if type(p.dy) == "number" and p.dy <= lo + M.LOW and p.x and p.z then
      local y = h(p.x + dx, p.z + dz)
      if y then est[#est + 1] = y - p.dy end
    end
  end
  if #est == 0 then return centre end
  table.sort(est)
  local mid = est[math.floor((#est + 1) / 2)]
  if #est % 2 == 0 then mid = (est[#est / 2] + est[#est / 2 + 1]) / 2 end
  if math.abs(mid - centre) <= M.KEEP then return centre end
  M.stats.moved = M.stats.moved + 1
  M.stats.last = { centre = centre, seat = mid, n = #est }
  return mid
end

return M
