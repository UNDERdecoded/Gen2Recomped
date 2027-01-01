-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ONFOOT1 (user 2026-12-30: "on my bike it counts toward the shadow meter depleting", "only walking or running counts
-- toward eggs hatching"). The steps were counted from any movement of the field's player, and Heart of Orre moves him in
-- other ways too: the bike on the roads (the player follows it), the rail car (he is hidden in it), a POKeMON's back
-- (SURF, ROCK CLIMB). A step for the heart gauge or an egg is one taken on foot.
-- No game data here.

local M = {}

function M.is(f)
  if not f then return false end
  if f.playerHidden then return false end -- the bike (RoadPatch.setMode), the rail car, a shot without him
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and st.mode == "ride" then return false end
  local Surf = package.loaded["src.colosseum.plus.hm.HmSurf"]
  if Surf and Surf.surfing and Surf.surfing(f) then return false end
  local Ob = package.loaded["src.colosseum.plus.hm.HmObstacles"]
  local os = Ob and Ob.state
  if os and os.climb and (os.f == nil or os.f == f) then return false end
  return true
end

return M
