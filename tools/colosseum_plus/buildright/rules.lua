-- polishwrap1: the build-right audit's pure rules (no LOVE): which dynamic colliders PLAY opens, a room's density class,
-- the density standard's pass lines (doc 22; tools/colosseum_plus/buildright_audit.py grades with the same numbers) and
-- the landmark rule for small frames. tests/colosseum_polishwrap1_test.lua checks them.
local M = {}

-- a dynamic collider PLAY opens or moves: HM obstacles (rocks, boulders, gates, mounds: hm_), type puzzles (tp14_),
-- STRENGTH pits / find boxes (s34_ / s34f_), gym mechanisms (g11_ / g14_, a span's _gap<n> / a tide's _wade<n>), the
-- quest puzzles' shutters and curtains (deep_ / lava_ / ocean_ / umb_)
local GATES = { "^hm_", "^tp14_", "^s34_", "^s34f_", "^g11_", "^g14_", "^deep_", "^lava_", "^ocean_", "^umb_", "_gap%d+$", "_wade%d+$" }
function M.playGate(id)
  id = tostring(id)
  for _, p in ipairs(GATES) do if id:match(p) then return true end end
  return false
end

-- the room's class for the density standard: `densityClass` wins; caves / underwater = cave, halls = interior, canyons
-- and road segments = outdoor wild, towns = outdoor town, any other built ground = interior
function M.classOf(def)
  def = def or {}
  local gk = def.ground and def.ground.kind
  return def.densityClass or ((gk == "cave" or def.underwater) and "cave") or (gk == "hall" and "interior")
    or (gk == "canyon" and "outdoor wild") or (def.segment and "outdoor wild") or (def.town and "outdoor town")
    or (def.ground and "interior") or "outdoor town"
end

-- pass lines per class and camera: { walk max, near max, landmarks min }
M.STANDARD = {
  ["outdoor town"] = { def = { 0.91, 18, 0 }, zoom = { 0.83, 18, 1 } },
  ["outdoor wild"] = { def = { 0.54, 36, 1 }, zoom = { 0.29, 36, 2 } },
  cave = { def = { 0.95, 33, 0 }, zoom = { 0.84, 33, 1 } },
  -- cpaerie2c (USER 2026-12-26: the Aerie II "looks too cluttered ... should look like the inside of our cutscenes ship"): clean,
  -- open sci-fi halls (the intro's round rooms, `densityClass = "scifi"`) - the open floor IS the look; only the landmark and
  -- the near-spacing rules hold (walk share is not graded down to fill)
  scifi = { def = { 0.95, 10, 1 }, zoom = { 0.95, 10, 1 } },
  interior = { def = { 0.62, 10, 1 }, zoom = { 0.51, 10, 2 } }, -- legends22: def walk 0.75 -> 0.62 (coordinator 2026-12-22: the q3 line passed empty Brood Works halls at 0.63-0.68; between the disc's median 0.54 and q3)
}
M.CAVE_COMPACT_MIN = 10

-- the landmark size (cells) a blob must reach: 25 cells (900 u2 at 6 u) in a normal frame; a frame that shows few ground
-- cells (a close camera under a roof / a hull: whirl_grotto's frame holds 23-71 cells) cannot hold a 25-cell blob, so the
-- blob's size is counted over the whole grid around the frame (its part outside the frame included), with the same 25
-- (the blob must still touch the frame). Returns the rule name for the table.
function M.landmarkRule(visCells)
  if (visCells or 0) < 200 then return "blob" end
  return "frame"
end

-- the room's OWN framing camera, if it has one: a road cave's `roadCam`, or a legends-style `look.cam` (LegendLook eases the
-- field camera to it every frame - the player cannot zoom out there, so BOTH audit cameras are that framing). A look.cam
-- with a `zone` holds only inside it (x, z = where Wes stands). Returns pitch, dist, forced (true = the zoom camera too).
function M.roomCam(def, x, z)
  if type(def) ~= "table" then return nil end
  if type(def.roadCam) == "table" then return def.roadCam.pitch or 0.85, def.roadCam.dist or 80, false end
  local c = type(def.look) == "table" and def.look.cam
  if type(c) == "table" and (c.dist or c.pitch) then
    local zn = c.zone
    if not zn or (x and z and x >= zn[1] and x <= zn[3] and z >= zn[2] and z <= zn[4]) then return c.pitch or 0.85, c.dist or 80, true end
  end
  return nil
end

-- an obstacle that stands IN rock or water by design: a ROCK SMASH crack / crevice / gate set in a wall opening, a water
-- or deep surface (its own collider), a shaft; a door into water (a SURF / DIVE way out). WALL / WATER rows are INFO.
local IN_ROCK = { ["obst:crack"] = true, ["obst:crevice"] = true, ["obst:gate"] = true, ["obst:water"] = true, ["obst:deep"] = true, ["obst:shaft"] = true, ["obst:rock"] = true }
function M.inRockByDesign(kind) return IN_ROCK[kind] == true end
function M.inWaterByDesign(kind, id) return kind == "obst:water" or kind == "obst:deep" or kind == "obst:shaft" or (kind == "door" and tostring(id):match("sea") ~= nil) end

-- roadhm2: the SURF-REACH rule (KYOGRE r11: plus:whirl_shoals - Wes arrives SURFING, its skiff trainer and wreck buoy stand on
-- the open sea and failed REACH / WATER). A room whose entry lies ON a water collider (surf_<id>: a SURF arrival - a
-- `surface = true` door from the sea) reaches every place the water joined to that arrival reaches: the wet cells flooded
-- from the arrival, and the land touching them (an island, a reef). A target there is "reached by SURF" (GATED, by design),
-- a person / sign on that water is WATER INFO. Pure: grid = { nx, nz }, wet(k) -> bool, seeds = { k... } (cell keys
-- j * nx + i) -> the set { [k] = true } of the wet cells joined to a seed (4-neighbour flood).
function M.surfReach(nx, nz, wet, seeds)
  local R, q, h = {}, {}, 1
  for _, k in ipairs(seeds or {}) do if wet(k) and not R[k] then R[k] = true; q[#q + 1] = k end end
  while h <= #q do
    local k = q[h]; h = h + 1
    local i, j = k % nx, math.floor(k / nx)
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
      local ii, jj = i + d[1], j + d[2]
      local kk = jj * nx + ii
      if ii >= 0 and jj >= 0 and ii < nx and jj < nz and not R[kk] and wet(kk) then R[kk] = true; q[#q + 1] = kk end
    end
  end
  return R
end
-- roadhm2: the targets met from the water (a SURFer pulls up beside them): people, signs, finds, doors
function M.surfMeets(kind) return kind == "npc" or kind == "trainer" or kind == "find" or kind == "hidden" or kind == "door" or tostring(kind):match("^obst:") ~= nil end

return M
