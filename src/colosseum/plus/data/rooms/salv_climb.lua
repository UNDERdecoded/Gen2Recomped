-- COLOSSEUM+ CPLUS-SALVAGE-3C (cpsalv3c) room "plus:salv_climb": THE SKYFALL CLIMB (chapter SV "SKYFALL", quests/salv.lua).
-- USER 2026-12-27 (verbatim): "Keep skyfall camp make it more like a mountain your climbing I guess" + "Skyfall needs a lot more
-- polish as well no low poly models". SKYFALL CAMP sits on a shelf high on the mountain over the wreck; this is the way up from
-- R15's mouth: the crew's TRAILHEAD at the foot (south), a switchback ledge west -> east, a second ledge back west to a GORGE
-- crossed by the crew's ROPE BRIDGE, the WEST LANDING under a sheer face where the crew's ROPE HOIST rides up to the third
-- ledge, a timber cliff stair to the SUMMIT COL and the cleft over to the camp (north). The tiers are real heights (plus/ocean/
-- OceanShape: 0 / 24 / 48 / 80 / 104, ramps between them, the gorge floor at 10), the field camera looks up the climb.
--   THE HOIST (no HM: the chapter opens with only cpwreck's Strength-quest + two badges guaranteed, so nothing here asks for a
--   field move): its counterweight cage is empty - roll the LOOSE BOULDER on the landing (by hand, `free`) two cells north onto
--   the cage's loading plate (salv.hoist_cw) and the hoist runs; a call lever stands at the top and the foot. Never a soft-lock:
--   the boulder is back on every room load, and once Wes has reached the camp (salv.camp_in) the hoist runs anyway (old saves
--   that came in by the old direct door can always walk down).
-- 1 = up from R15 (the trailhead; quests/salv.lua roadMark -> this room), 2 = down from SKYFALL CAMP (the summit col).
-- Original layout data; pictures are disc atlas rectangles by reference, models from the C+ libraries. -- cpsalv3c
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local POWER = { any = { { flag = "salv.hoist_cw" }, { flag = "salv.camp_in" } } }
-- THE HOIST's well (on the landing, cut into the third ledge's face) and the lift in it
local HX, HZ = -200, -12
local props = {}
local function add(id, piece, x, y, z, f, s, solid, when)
  props[#props + 1] = { id = id, piece = piece, x = x, y = y, z = z, f = f or 0, scale = s or 1.0, solid = solid == true, when = when, noSeat = true }
end
-- the trailhead (0): the crew's foot camp - a tent, crates, a lantern post, the sign; wreck litter blown up from the bowl
add("cl_tent", "salvage.tent", -120, 0, 352, 30, 0.9, true)
add("cl_crates", "salvage.crates", 130, 0, 330, 300, 0.9, true)
add("cl_barrels", "salvage.barrels", 150, 0, 372, 20, 0.8, true)
add("cl_lamp0", "original3.lantern_post", 20, 0, 344, 90, 1.0, false)
add("cl_scatter0", "aerie.scatter", -70, 0, 390, 40, 0.7, false)
add("cl_rock0a", "desert.boulder_g", -190, 0, 330, 20, 1.0, true)
add("cl_rock0b", "desert.rock_pair_low", 112, 0, 298, 70, 0.9, true)
-- the first stair (0 -> 24) and its anchor
add("cl_stair1", "cpol4.cliff_stair", -218, 0, 254, 0, 1.0, false)
add("cl_anchor1", "salvage.anchor", -252, 24, 212, 30, 1.0, false)
-- ledge one (24): a lookout nook west, a lantern, strata over the path
add("cl_lamp1", "original3.lantern_post", 60, 24, 178, 90, 1.0, false)
add("cl_strata1", "salvage.strata", -40, 24, 166, 0, 0.7, false)
add("cl_rock1a", "desert.boulder_e", 120, 24, 186, 200, 0.8, true)
add("cl_rock1b", "desert.rock_flat_b", -150, 24, 204, 60, 0.9, false)
-- the second stair (24 -> 48)
add("cl_stair2", "cpol4.cliff_stair", 170, 24, 126, 0, 1.0, false)
add("cl_anchor2", "salvage.anchor", 196, 48, 94, 300, 1.0, false)
-- ledge two (48) and THE ROPE BRIDGE over the gorge (deck 48, span x 0 .. -150)
add("cl_lamp2", "original3.lantern_post", 110, 48, 60, 90, 1.0, false)
add("cl_bridge", "salvage.ropebridge", -75, 48, 80, 0, 1.0, false)
add("cl_bridge_b", "salvage.ropebridge_b", -75, 48, 80, 0, 1.0, false)
add("cl_rock2a", "desert.rock_cluster", 60, 48, 98, 30, 0.8, true)
add("cl_gorge1", "desert.boulder_g", -60, 10, 120, 0, 1.2, false)   -- (on the gorge floor, far below the deck)
add("cl_gorge2", "desert.rock_pair_low", -110, 10, 40, 80, 1.1, false)
-- the west landing (48): THE HOIST over its well, the cage plate, a crew tarp, the rigger
add("cl_hoist", "salvage.hoist", HX, 48, HZ, 0, 1.0, false)
add("cl_tarp", "salvage.tarp", -268, 48, 84, 70, 0.7, false)   -- cpsalv3c c2: its collider blocked the boulder's lane (-230, 52)
add("cl_wl", "salvage.worklight", -160, 48, 112, 200, 0.9, true)
-- ledge three (80): anchors, a lantern, the cliff stair up to the col
add("cl_anchor3", "salvage.anchor", -150, 80, -96, 120, 1.0, false)
add("cl_lamp3", "original3.lantern_post", 20, 80, -136, 90, 1.0, false)
add("cl_rock3a", "desert.boulder_e", 96, 80, -128, 40, 0.8, true)
add("cl_stair3", "cpol4.cliff_stair", 170, 80, -222, 0, 1.0, false)
-- the summit col (104): the cleft's gate posts to the camp, a lookout west, the crew's pennant anchor
add("cl_gate1", "original.road_gate_post", 126, 104, -426, 0, 1.0, false)
add("cl_gate2", "original.road_gate_post", 174, 104, -426, 0, 1.0, false)
add("cl_lamp4", "original3.lantern_post", 210, 104, -300, 270, 1.0, false)
add("cl_anchor4", "salvage.anchor", 200, 104, -262, 200, 1.0, false)
add("cl_rock4a", "desert.boulder_g", 70, 104, -390, 10, 0.9, true)
add("cl_scrap4", "salvage.scrap", 230, 104, -360, 140, 0.7, false)
-- cpsalv7: the RECLAMATION UNIT's survey cache on the summit lookout - the crew's crated NAV ARRAY (stolen off the camp's sled
-- line) and a survey tripod light; SURVEY CHIEF MARLO guards it (quests/salv.lua nav_crate). The crate goes once Wes
-- has hooked it to ANSO's line.
local NAVHERE = { all = { { flag = "salv.p_nav", is = false }, { flag = "salv.fit_nav", is = false } } }
add("cl_navcrate", "salvage.crates", -38, 104, -352, 20, 0.7, true, NAVHERE)
add("cl_navlight", "salvage.worklight", -52, 104, -318, 120, 0.7, false)
return {
  kind = "room",
  outdoors = true,
  id = "plus:salv_climb",
  base = "S1_out",
  title = "THE SKYFALL CLIMB",
  densityClass = "cave",
  entries = { { 60, 0, 372, 180 }, { 150, 104, -428, 0 } },
  -- the mountain's flank falling away past both sides, Orre's desert far below and its mesas on the horizon (plus/salv/SalvVista)
  salvVista = { x0 = -330, x1 = 330, z0 = -470, z1 = 410, rim = -6, drop = -520, sides = { "w", "e", "s" }, seed = 2731, wreck = { x = -1300, z = 1500, r = 320 } },
  ground = {
    kind = "canyon", seatProps = true, x0 = -330, z0 = -470, x1 = 330, z1 = 410,
    wallH = -2,
    portalsE = { { x = 150, z = -466, y = 104, w = 34, h = 40, face = 0, kind = "rock", depth = 12 } },
    dress = { floor = DIRT, wall = ROCK, trim = ROCK, plate = SAND },
    polish = {
      faces = false, fit = true,
      surfaces = { sand = SAND, dirt = DIRT },
      patches = {
        { x = 0, z = 340, r = 90, s = "sand", y = 0 }, { x = -170, z = 296, r = 40, s = "sand", y = 0 },
        { x = 40, z = 190, r = 40, s = "sand", y = 24 }, { x = 100, z = 80, r = 34, s = "sand", y = 48 },
        { x = -220, z = 70, r = 40, s = "sand", y = 48 }, { x = -60, z = -110, r = 40, s = "sand", y = 80 },
        { x = 150, z = -330, r = 60, s = "sand", y = 104 },
      },
    },
    clear = { 0.66, 0.72, 0.86 },                                   -- a high, clear sky over the climb
    light = { amb = { 0.72, 0.64, 0.58 }, inf = { { 0.5, 0.82, 0.32, 1.0, 0.88, 0.72 } },
      pts = { { -200, 80, 40, 1.0, 0.8, 0.55, k = { 1, 0.004, 0.0001 } }, { 150, 130, -330, 1.0, 0.86, 0.62, k = { 1, 0.003, 0.00008 } } } },
  },
  ocean = {
    shape = {
      cell = 8,
      fill = 2,
      areas = {
        -- THE TRAILHEAD (0) and the walk west along the foot of the face
        { "poly", h = 0, pts = { { -150, 410 }, { 170, 410 }, { 190, 340 }, { 130, 286 }, { -40, 268 }, { -150, 280 }, { -214, 318 } } },
        { "path", h = 0, w = 46, pts = { { -120, 300 }, { -218, 292 } } },
        -- LEDGE ONE (24): west -> east, the lookout nook at its west end
        { "path", h = 24, w = 42, pts = { { -218, 214 }, { -110, 186 }, { 30, 192 }, { 168, 166 } } },
        { "disc", -268, 196, 30, h = 24 },
        -- THE GORGE (10): its floor far under the bridge
        { "poly", h = 10, pts = { { -152, 30 }, { 10, 26 }, { 26, 128 }, { -40, 146 }, { -152, 140 } } },
        -- LEDGE TWO (48): east -> west to the gorge's east lip
        { "path", h = 48, w = 42, pts = { { 170, 92 }, { 90, 74 }, { 12, 80 } } },
        -- THE ROPE BRIDGE's deck (48) over the gorge
        { "path", h = 48, w = 24, pts = { { 12, 80 }, { -162, 80 } } },
        -- THE WEST LANDING (48) under the hoist's face
        { "poly", h = 48, pts = { { -150, 22 }, { -150, 118 }, { -200, 128 }, { -262, 102 }, { -278, 40 }, { -252, 6 }, { -160, 6 } } },
        -- LEDGE THREE (80): round the hoist's head, then west -> east
        { "disc", HX, -48, 34, h = 80 },
        { "path", h = 80, w = 42, pts = { { -200, -60 }, { -90, -104 }, { 40, -130 }, { 168, -176 } } },
        -- THE HOIST's well (48): the platform's footprint cut into the third ledge's face
        { "poly", h = 48, pts = { { HX - 18, HZ - 18 }, { HX + 18, HZ - 18 }, { HX + 18, HZ + 18 }, { HX - 18, HZ + 18 } } },
        -- THE SUMMIT COL (104), its lookout west and the cleft over to the camp
        { "poly", h = 104, pts = { { 60, -250 }, { 230, -250 }, { 262, -320 }, { 212, -400 }, { 120, -420 }, { 50, -362 }, { 30, -300 } } },
        { "path", h = 104, w = 34, pts = { { 40, -320 }, { -24, -334 } } },
        { "disc", -30, -334, 30, h = 104 },
        { "path", h = 104, w = 30, pts = { { 150, -400 }, { 150, -470 } } },
      },
      ramps = {
        { -242, 230, -194, 278, 24, 0, axis = "z" },     -- the first stair: the foot -> ledge one
        { 146, 102, 194, 150, 48, 24, axis = "z" },      -- the second stair: ledge one -> ledge two
        { 146, -250, 194, -194, 104, 80, axis = "z" },   -- the cliff stair: ledge three -> the summit col
      },
      face = { h = 72, over = 4, open = true, back = 34, amp = 12, scale = 44, low = 22, lowCrown = 30, tile = 110, tex = ROCK, crownTex = DIRT,   -- c1: h 150 walled the ledges in (no view), tile 56 read as a kaleidoscope
        tint = { 196, 166, 140 }, topDark = 0.25, seed = 2731,
        strata = { period = 24, amp = 0.85, seam = 0.35, wave = 6, warm = { 1.08, 1.0, 0.92 }, cool = { 0.9, 0.9, 0.96 } } },
      ledge = { amp = 4, tex = ROCK, tint = { 198, 162, 128 }, strata = { period = 14, amp = 0.5, seam = 0.25, wave = 3 } },
    },
    boulders = {
      { -230, 380, 14, 10 }, { 180, 300, 12, 9 }, { -270, 236, 10, 7, y = 24 }, { 150, 206, 10, 8, y = 24 },
      { 150, 60, 10, 7, y = 48 }, { -268, 20, 12, 9, y = 48 }, { -30, -86, 10, 7, y = 80 }, { 230, -280, 12, 9, y = 104 },
    },
    glows = {
      { HX + 23, 102, HZ - 2, 6, c = { 1.0, 0.82, 0.45 }, a = 0.5 },                                     -- the hoist's lantern
      { HX, 50, HZ, 14, c = { 0.4, 1.0, 0.55 }, a = 0.35, pulse = 2, when = POWER },                      -- the hoist's lamp: running
      { -160, 70, 112, 16, c = { 1.0, 0.95, 0.8 }, a = 0.22 },                                            -- the work light
    },
  },
  fx = { haze = { 0.82, 0.8, 0.84, 0.05 } },
  look = {
    cam = { dist = 330, pitch = 0.8 },
    dust = { rate = 6, x0 = -330, z0 = -470, x1 = 330, z1 = 410, h = 120, c = { 0.95, 0.88, 0.78 }, a = 0.2, wind = 7 },
    grade = { 1.02, 0.98, 0.94, 0.04, vignette = 0.38 },
  },
  obstacles = {
    { id = "cl_sign", kind = "sign", x = 100, y = 0, z = 360, f = 0, look = "salv.sign_climb", piece = "original3.signpost_old" },
    -- THE HOIST: the loose boulder, the cage's loading plate, the lift and its two call levers
    { id = "cl_rock", kind = "boulder", x = -230, y = 48, z = 76, piece = "desert.boulder_b", scale = 0.5, look = "salv.hoist_rock", free = true, uxHint = "hand" },
    { id = "cl_plate", kind = "switch", x = -230, y = 48, z = 28, flag = "salv.hoist_cw", toast = "The plate drops under the boulder - the HOIST's counterweight cage swings full." },
    { id = "cl_lift", kind = "lift", x = HX, y = 48, z = HZ, w = 30, d = 30, y0 = 48, y1 = 80, look = "salv.hoist_look", power = POWER, dead = "salv.hoist_dead" },
    { id = "cl_call_top", kind = "lever", x = HX + 22, y = 80, z = -52, f = 0, look = "salv.hoist_call", ask = "salv.hoist_call_ask", lifts = { "cl_lift" }, when = POWER },
    { id = "cl_call_foot", kind = "lever", x = HX + 34, y = 48, z = HZ + 26, f = 0, look = "salv.hoist_call", ask = "salv.hoist_call_ask", lifts = { "cl_lift" }, when = POWER },
  },
  npcs = {
    { id = "cl_desh", char = 43, x = -170, y = 48, z = 60, f = 270, talk = "salv.talk_desh", name = "salv.desh_name" },
    { id = "cl_marlo", char = 108, x = 14, y = 104, z = -330, f = 90, trainer = "salv.marlo", sight = 56, name = "salv.marlo_name" },   -- cpsalv7: the survey cache's guard
  },
  triggers = {
    { id = "salv_climb_in", x = 60, y = 0, z = 380, w = 60, d = 16, h = 30, script = "salv.climb_in", walkIn = true },
    { id = "salv_nav_crate", x = -22, y = 104, z = -340, w = 16, d = 14, h = 30, script = "salv.nav_crate", walkIn = false },   -- cpsalv7: the NAV ARRAY's crate
  },
  zones = { { id = "salv_cl_wild", x = 0, y = 80, z = -118, w = 90, d = 34, h = 40, table = "dex_salv.trench_sand", rate = 0.05 } },
  props = props,
  finds = {
    { id = "cl_f1", x = -270, z = 196, item = 3, n = 2 },                         -- GREAT BALL x2 (ledge one's lookout nook)
    { id = "cl_f2", x = -34, z = -334, item = 24, n = 1, hidden = true },         -- REVIVE (the summit lookout)
  },
  doors = {
    { id = "to_road_r15", x = 60, y = 0, z = 404, r = 14, to = { room = "plus:road_r15", entry = 1 } },   -- (LegendRoad newEntry.backDoor sets the entry)
    { id = "to_salv_camp", x = 150, y = 104, z = -460, r = 14, to = { room = "plus:salv_camp", entry = 1 } },
  },
}
