-- COLOSSEUM+ CPLUS-SALVAGE-2 (cpsalv2) room "plus:salv_camp": SKYFALL CAMP (chapter SV "SKYFALL", quests/salv.lua; docs/colosseum/
-- COLOSSEUM_PLUS.md "SV Skyfall"). DR. ISCA's salvage camp in a dune hollow off R15's far end, the AERIE's torn rotor ring on
-- the northern skyline. Its heart is THE DRY DOCK: the AERIE's forward lens-hull in a timber-and-steel cradle, dragged out of
-- the wreck bowl by the crew's tractor (its furrow still in the sand). Each part Wes brings back and ANSO fits adds its own
-- model group to the dock (catalog salvage.*, one origin; shown by the part's `fit_*` flag - any order looks right):
--   start: the scorched hull, the cradle, the bare scaffold, the tarp  ->  HULL PLATING: fresh plates + the full scaffold  ->
--   STABILIZER FINS: three fins + the walkway  ->  (SALVAGE-3 / -4: cells, nav dish, capsule ring, core + rotor segment).
-- People: DR. ISCA, CHIEF RIGGER ANSO (the crane), TECH LIRA (radio; puzzle hints), GRAN TULLY (cot: rest + save), KIT (the
-- PARTS BOARD), JUDD's stall once he is beaten. K1 SKYFALL plays on arrival. Purposeful props only (the dock is the landmark).
-- 1 = in from R15 (east: the mouth, quests/salv.lua roadMark), 2 = up from THE LONG FURROW's trench (west).
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local GLASS = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }
local DX, DZ = 0, -170   -- THE DRY DOCK's origin (every dock piece shares it)
local function fit(k, v) return { flag = "salv.fit_" .. k, is = v ~= false } end
local props = {}
local function add(id, piece, x, z, f, s, solid, when, y)
  props[#props + 1] = { id = id, piece = piece, x = x, y = y or 0, z = z, f = f or 0, scale = s or 1.0, solid = solid == true, when = when, noSeat = (y ~= nil) or nil }
end
-- the dry dock
-- cpsalv3b (USER 2026-12-27: "The ship in skyfall should use our same model it looks too different"): the dock now holds THE
-- AERIE WHOLE, drawn by the cutscenes' own builder (intro/CpiSet.aerie via plus/salv/SalvAerie - `salvAerie` below), with the
-- crash damage and the six rebuild stages as overlays on that exact mesh (each by its salv.fit_* flag). The SALVAGE-3 rim-sector
-- pieces (salvage.hull / hull_det(_b) / hull_lite(_b) / hull_ribs(_b) / hull_dmg / st_*) are no longer placed. The cradle and
-- the scaffold stay: make_library_models_salv3.py built them round this very lens (R 260 x 0.75, centre DZ - 165, rim y 74).
-- (cpsalv3: the rim sector of THE AERIE + its stage pieces were placed here)
local SHIP = { x = DX, y = 70, z = DZ - 165 }   -- cpsalv3b: the lens centre (the cradle's saddles meet the intro belly at y 70)
add("sc_cradle", "salvage.cradle", DX, DZ, 0, 1.0, false)
add("sc_cradle_b", "salvage.cradle_b", DX, DZ, 0, 1.0, false)
add("sc_scaffold", "salvage.scaffold", DX, DZ, 0, 1.0, false, fit("plating", false))
add("sc_scaffold_b", "salvage.scaffold_b", DX, DZ, 0, 1.0, false, fit("plating"))
add("sc_scaffold_bb", "salvage.scaffold_bb", DX, DZ, 0, 1.0, false, fit("plating"))
add("sc_crane", "salvage.crane", DX + 236, DZ + 20, 340, 1.0, false)   -- cpsalv3b: clear of the rotor ring's sweep (R 247 round the lens); cpsalv3 had DX + 134
add("sc_crane_b", "salvage.crane_b", DX + 236, DZ + 20, 340, 1.0, false)   -- cpsalv4: the cps4 crane's top half (same transform)
-- cpsalv3: the dock yard's working kit (work lights on the hull, the bench + welder, crates, drums, a tarp) and the camp's lanterns
add("sc_wl1", "salvage.worklight", -96, -112, 30, 1.0, true)
add("sc_wl2", "salvage.worklight", 92, -90, 330, 1.0, true)
add("sc_bench3", "salvage.bench", -150, -60, 20, 1.0, true)
add("sc_crates3", "salvage.crates", 150, -150, 300, 1.0, true)
add("sc_drums3", "salvage.barrels", -262, -300, 40, 1.0, true)   -- cpsalv3b: was -60, -272 (under the whole lens now)
add("sc_tarp3", "salvage.tarp", 200, -200, 250, 1.0, true)
add("sc_lanterns1", "salvage.lanterns", 140, 40, 80, 1.0, false)
add("sc_lanterns2", "salvage.lanterns", -230, 120, 20, 1.0, false)
add("sc_scrap1", "salvage.scrap", 250, -270, 30, 1.0, false)
add("sc_drift1", "salvage.drift", -40, 300, 0, 1.2, false)
-- THE PARTS BOARD + its green lamps (one per fitted part, over the slot's red lamp)
local BX, BZ = -40, -70
add("sc_board", "salvage.board", BX, BZ, 0, 1.0, true)
for k, part in ipairs({ "plating", "fins", "cells", "nav", "capsule", "core" }) do
  local sx, sy = -10 + ((k - 1) % 3) * 10 + 3, 26 - math.floor((k - 1) / 3) * 8
  add("sc_lamp_" .. part, "salvage.lamp", BX + sx, BZ + 1.4, 0, 1.0, false, fit(part), sy)
end
-- the camp: tents, the mess tent and cook-fire, the radio mast, the tractor, work lamps, crates; the wreck's ring on the skyline
add("sc_tent1", "salvage.tent", -210, 90, 20, 1.0, true)
add("sc_tent2", "salvage.tent", -280, 20, 80, 0.95, true)
add("sc_tent3", "salvage.tent", -120, 170, 350, 0.9, true)
add("sc_mess", "salvage.tent_b", 230, 120, 270, 1.0, true)
add("sc_fire", "original.campfire", 160, 150, 0, 1.0, false)
add("sc_cot", "glasslab.crates", 196, 70, 90, 0.7, true)
-- cpsalv8: build-right density (outdoor wild def walk 0.59 > 0.54 at the camp's spot 178, 58): more of the crew's camp east of the yard
add("sc_tent8", "salvage.tent", 100, 132, 200, 1.0, true)
add("sc_crates8", "salvage.crates", 262, 84, 100, 1.0, true)
add("sc_drums8", "salvage.barrels", 150, -24, 70, 1.0, true)
add("sc_tarp8", "salvage.tarp", 182, -66, 20, 1.0, true)
add("sc_bench8", "salvage.bench", 108, 78, 10, 1.0, true)   -- (br8b: walk 0.548 still > 0.54) a workbench under the lantern string
add("sc_light8", "salvage.worklight", 76, 92, 140, 1.0, true)
add("sc_mast", "salvage.mast", -262, -170, 30, 1.0, true)
add("sc_tractor", "salvage.tractor", -290, -205, 60, 1.0, true)   -- cpsalv3b: was -150, -250 (under the whole lens now)
add("sc_tractor_b", "salvage.tractor_b", -290, -205, 60, 1.0, false)   -- cpsalv4: the cps4 tractor's body half (same transform)
-- cpsalv3b: the wreck's torn rotor ring (aerie.ring) is gone from the skyline - the ship's own ring is back on her at the core stage
add("sc_debris1", "aerie.debris", -300, -420, 40, 0.8, true)   -- cpsalv3b: was -330, -290
add("sc_debris2", "aerie.debris_det", 340, 240, 150, 0.6, false)
add("sc_parts1", "salvage.stack", 120, -60, 20, 0.8, true)
add("sc_parts2", "glasslab.crates", 262, -112, 300, 0.9, true)   -- cpsalv3b: was 150, -230 (under the whole lens now)
add("sc_bench", "glasslab.console", -190, -110, 80, 0.9, true) -- cpsalv3: was -140 (clear of the wider dock's west scaffold)
add("sc_lamp1", "original3.lantern_post", -60, -110, 0, 1.0, false)
add("sc_lamp2", "original3.lantern_post", 70, -110, 0, 1.0, false)
add("sc_lamp3", "original3.lantern_post", 130, 100, 90, 1.0, false)
add("sc_lamp4", "original3.lantern_post", -170, 40, 90, 1.0, false)
add("sc_lamp5", "lights.street_lamp", 320, 20, 270, 1.0, false)
add("sc_gate1", "original.road_gate_post", 360, 6, 90, 1.0, false)
add("sc_gate2", "original.road_gate_post", 360, 74, 90, 1.0, false)
add("sc_stall", "aerie.crates", 250, -60, 250, 0.8, true, { flag = "salv.beat_judd" })
add("sc_stall_tarp", "salvage.tent", 286, -30, 270, 0.8, true, { flag = "salv.beat_judd" })
-- the dune hollow's rim: wind-cut rock and the crash's litter toward the edges (a fixed LCG; never on the trails, the dock yard,
-- the two ways in or the people)
do
  local seed = 260412
  local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
  local KEEP = { { DX, DZ + 30, 150 }, { BX, BZ, 60 }, { 380, 40, 90 }, { -370, 60, 90 }, { 180, 110, 90 }, { -230, 60, 110 }, { -262, -170, 60 },
    { -150, -250, 70 }, { 250, -45, 60 }, { 0, 40, 120 }, { 110, -120, 50 } }
  local function clear(x, z)
    local dS = (x - SHIP.x) ^ 2 + (z - SHIP.z) ^ 2 -- cpsalv3b: never under the lens (+ its rotor ring) nor in the crater's rock
    if dS < 260 ^ 2 or (z < -110 and dS > 340 ^ 2) or (x - -290) ^ 2 + (z - -205) ^ 2 < 70 ^ 2 then return false end
    for _, k in ipairs(KEEP) do if (x - k[1]) ^ 2 + (z - k[2]) ^ 2 < k[3] ^ 2 then return false end end
    for _, p in ipairs(props) do if p.solid and (x - p.x) ^ 2 + (z - p.z) ^ 2 < 46 * 46 then return false end end
    return true
  end
  local RK = { "desert.rock_pair_low", "desert.boulder_e", "desert.rock_cluster", "desert.boulder_g", "desert.rock_flat_b" }
  local LIT = { "aerie.scatter", "aerie.shards", "glasslab.shards", "aerie.debris_det" }
  local n = 0
  for _ = 1, 70 do
    local x, z = -400 + rnd() * 800, -340 + rnd() * 680 -- (cpsalv3b: the crater's floor north of -340 stays clear; same draws as before)
    local edge = math.max(math.abs(x) / 400, math.abs(z) / 340)
    if edge > 0.62 and clear(x, z) and n < 30 then
      n = n + 1
      local rock = rnd() < 0.65
      local list = rock and RK or LIT
      local pc = list[1 + math.floor(rnd() * #list)]
      props[#props + 1] = { id = "sc_rim" .. n, piece = pc, x = math.floor(x), y = 0, z = math.floor(z), f = math.floor(rnd() * 360), scale = (rock and 0.9 or 0.6) + rnd() * 0.5, solid = rock, noSeat = true }
    end
  end
end
-- cpsalv7: THE FLIGHT CORE's way up (placed after the rim draws so the rim stays as it was): the crew's COOLANT MANIFOLD on the
-- crater's west wall (three vent valves + the gauge board: vent the hottest line first - quests/salv.lua valve_*), and the
-- DIG SHAFT's winch on the east side, where the core comes up out of the sand once the lines are vented (core_lift)
add("cv_valve1", "legends2.vent_valve", -262, -280, 90, 1.2, true)
add("cv_valve2", "legends2.vent_valve", -284, -335, 90, 1.2, true)
add("cv_valve3", "legends2.vent_valve", -262, -390, 90, 1.2, true)
add("cv_gauges", "crawler.gauge_panel", -236, -236, 0, 1.4, true)   -- (s7b real app: at -306, -335 its A press hit valve 2's trigger - moved to the manifold's south end)
add("cv_pipes", "crawler.pipe_run", -310, -300, 90, 0.8, false)
add("cv_winch", "jump1.winch", 244, -334, 270, 0.7, true)
add("cv_shaft", "salvage.barrels", 270, -300, 0, 0.7, true)
-- cpsalv3b (USER 2026-12-27: the saucer's room "have an opening in the roof so it looks like it can get out with god rays coming
-- down" + "Keep skyfall camp make it more like a mountain your climbing"): the camp keeps its open shelf; north of it the ship
-- rests in a CRATER CHAMBER inside the mountain - layered rock walls leaning in to an overhang, a rock arch over the mouth, the
-- crash hole straight over the lens (Rh 268 > the rotor ring's 247: she can lift straight out), sky in it, god rays + motes.
local SALV_AERIE = {
  x = SHIP.x, y = SHIP.y, z = SHIP.z, k = 0.75, yaw = 0, pit = 44, foot = 178,
  crater = { R = 380, Rh = 268, H = 320, a0 = 145, a1 = 395, walk = 352, rays = 7 },   -- (the arch's underside 0.92 H = 294 > the field camera's ~258 + Wes)
  pts = { { -96, 40, -112, 0.75, 0.7, 0.55 }, { 92, 40, -90, 0.75, 0.7, 0.55 }, { SHIP.x, 20, SHIP.z + 150, 0.35, 0.3, 0.22 } },
}
-- the collision (room files load sandboxed - no require - so this is plus/salv/SalvAerie.blocks written out; the cpsalv3b test
-- checks the two agree): 8 u strips over the lens's footprint disc, and outside the crater's walkable circle north of the mouth
local CRATER_BLOCKS = {}
do
  local sa, cr = SALV_AERIE, SALV_AERIE.crater
  for z = sa.z - sa.foot, sa.z + sa.foot - 8, 8 do
    local w = math.sqrt(math.max(0, sa.foot ^ 2 - (z + 4 - sa.z) ^ 2))
    if w > 2 then CRATER_BLOCKS[#CRATER_BLOCKS + 1] = { sa.x - w, z, sa.x + w, z + 8, salvAerie = true } end
  end
  local zMouth = sa.z + math.sin(math.rad(cr.a0)) * cr.R
  for z = sa.z - cr.R - 60, zMouth - 8, 8 do
    local w = math.sqrt(math.max(0, cr.walk ^ 2 - (z + 4 - sa.z) ^ 2))
    CRATER_BLOCKS[#CRATER_BLOCKS + 1] = { sa.x - cr.R - 80, z, sa.x - w, z + 8, salvAerie = true }
    CRATER_BLOCKS[#CRATER_BLOCKS + 1] = { sa.x + w, z, sa.x + cr.R + 80, z + 8, salvAerie = true }
  end
end
return {
  kind = "room",
  outdoors = true,
  id = "plus:salv_camp",
  base = "S1_out",
  title = "SKYFALL CAMP",
  entries = { { 370, 0, 40, 270 }, { -366, 0, 60, 90 } },
  salvAerie = SALV_AERIE,   -- cpsalv3b: THE AERIE (the cutscenes' own mesh) + the crater (plus/salv/SalvAerie, drawn from hm/HmGround)
  -- cpsalv3c (USER: "make it more like a mountain your climbing"): the camp's SHELF - past its west / east / south edges the
  -- mountain falls away to Orre's desert far below, the wreck's scorched bowl out on the plain (plus/salv/SalvVista)
  salvVista = { x0 = -420, x1 = 420, z0 = -720, z1 = 360, rim = -6, drop = -560, sides = { "w", "e", "s" }, seed = 2719, wreck = { x = -1400, z = 1800, r = 320 } },
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -420, z0 = -720, x1 = 420, z1 = 360,   -- cpsalv3b: z0 -720 (was -360) - the crater chamber north of the camp
    blocks = CRATER_BLOCKS,                                       -- cpsalv3b: the lens's footprint + the crater wall (plus/salv/SalvAerie.blocks)
    camCut = { h = 12 },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 6, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 204, 180, 144 }, hold = 0.5 } },
      faces = { inset = 2, peaks = 6, tint = { 200, 160, 124 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { glass = GLASS, dirt = DIRT },
      patches = {
        { x = DX, z = DZ + 20, r = 140, s = "dirt", tint = { 164, 134, 106 } },    -- the dock yard, trodden hard
        { x = 180, z = 110, r = 80, s = "dirt", tint = { 156, 126, 100 } },        -- round the mess tent and fire
        { x = BX, z = BZ + 20, r = 50, s = "dirt", tint = { 170, 140, 110 } },
        { x = -300, z = -300, r = 60, s = "glass", tint = { 200, 214, 222 } },     -- a glass scar from the crash toward the wreck
        { x = 330, z = -260, r = 50, s = "glass", tint = { 200, 214, 222 } },
        { x = SHIP.x, z = SHIP.z - 60, r = 300, s = "dirt", tint = { 132, 108, 88 } },   -- cpsalv3b: the crater floor (shade under the rock)
        { x = SHIP.x, z = SHIP.z, r = 150, s = "dirt", tint = { 176, 146, 112 } },       -- cpsalv3b: the sunlit floor under the hole
      },
      trails = {
        { pts = { { 400, 40 }, { 280, 40 }, { 160, 0 }, { 60, -60 }, { 0, -100 } }, w = 22, lift = 1.0, tint = { 166, 138, 108 } },     -- from R15 to the dock
        { pts = { { -400, 60 }, { -300, 60 }, { -160, 20 }, { -60, -60 } }, w = 20, lift = 1.0, tint = { 166, 138, 108 } },             -- from the Trench
        { pts = { { -290, -205 }, { -230, -190 }, { -170, -175 } }, w = 26, lift = 0.6, tint = { 150, 120, 96 } },                       -- the tractor's furrow to the cradle (cpsalv3b: moved with the tractor)
      },
      relief = { seed = 2204, noise = { amp = 3.6, scale = 56 }, trails = 1.0,
        mounds = { { -360, 300, 90, 60, 18, 20 }, { 340, 300, 80, 50, 14, -10 }, { -380, -120, 60, 90, 16, 0 }, { 380, -150, 60, 80, 14, 0 },
          { -60, 320, 80, 30, 10, 0 }, { 160, 320, 70, 30, 9, 10 }, { -200, -330, 90, 30, 12, 0 }, { 120, -340, 80, 26, 10, 0 } },
        flat = { { 380, 40, 50 }, { -370, 60, 50 }, { DX, DZ, 130 }, { 180, 110, 70 }, { BX, BZ, 40 }, { SHIP.x, SHIP.z, 230 } },   -- cpsalv3b: + the lens's floor
        shade = { k = 0.35 } } },
    clear = { 0.86, 0.62, 0.46 },                                  -- late-afternoon sky over the dunes (dusk comes on in K1)
    light = { amb = { 0.7, 0.6, 0.52 }, inf = { { 0.5, 0.65, 0.55, 1.0, 0.8, 0.62 } },
      pts = { { DX, 50, DZ + 40, 1.0, 0.82, 0.55, k = { 1, 0.005, 0.0001 } }, { 170, 20, 140, 1.0, 0.6, 0.3, k = { 1, 0.01, 0.0004 } } } },
    terrain = { surfaces = { rock = ROCK, dust = SAND, glass = GLASS }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.9, 0.72, 0.58, 0.08 } },
  look = {
    cam = { dist = 360, pitch = 0.8 },
    pools = { { -60, -110, 34, c = { 1.0, 0.82, 0.5 }, a = 0.22 }, { 70, -110, 34, c = { 1.0, 0.82, 0.5 }, a = 0.22 }, { 160, 150, 46, c = { 1.0, 0.62, 0.3 }, a = 0.3 },
      { 130, 100, 26, c = { 1.0, 0.82, 0.5 }, a = 0.2 }, { -170, 40, 26, c = { 1.0, 0.82, 0.5 }, a = 0.2 },
      { -60, -140, 60, c = { 1.0, 0.95, 0.82 }, a = 0.2 }, { 60, -136, 60, c = { 1.0, 0.95, 0.82 }, a = 0.2 } },   -- cpsalv3: the work lights' pools on the dock yard
    dust = { rate = 9, x0 = -420, z0 = -360, x1 = 420, z1 = 360, h = 70, c = { 0.95, 0.8, 0.64 }, a = 0.28, wind = 2.5 },
    glows = { { -40, 62, DZ + 32, 14, c = { 0.5, 0.9, 1.0 }, a = 0.2, pulse = 1.8 }, { 50, 62, DZ + 30, 14, c = { 0.5, 0.9, 1.0 }, a = 0.2, pulse = 2.3 },   -- cpsalv3: the rim's lit window slots
      { 30, 96, DZ + 10, 6, c = { 1.0, 0.95, 0.75 }, a = 0.5, pulse = 11 }, { -64, 84, DZ + 6, 5, c = { 1.0, 0.9, 0.7 }, a = 0.45, pulse = 13 },   -- cpsalv3: welding sparks on the shell
      { -96, 34, -112, 18, c = { 1.0, 0.95, 0.8 }, a = 0.22 }, { 92, 34, -90, 18, c = { 1.0, 0.95, 0.8 }, a = 0.22 },   -- cpsalv3: the work lights' heads
      { 140, 22, 40, 22, c = { 1.0, 0.8, 0.45 }, a = 0.18 }, { -230, 22, 120, 22, c = { 1.0, 0.8, 0.45 }, a = 0.18 },   -- cpsalv3: the lantern strings
      { 160, 8, 150, 20, c = { 1.0, 0.55, 0.2 }, a = 0.4, pulse = 5 },           -- the cook-fire
      -- cpsalv7: the coolant manifold (hot orange until the lines are vented, then cold blue) and the dig shaft's glow once the core is up
      { -268, 30, -335, 34, c = { 1.0, 0.5, 0.2 }, a = 0.22, pulse = 3, when = { all = { { flag = "salv.lead_core" }, { flag = "salv.core_vented", is = false } } } },
      { -268, 30, -335, 30, c = { 0.5, 0.85, 1.0 }, a = 0.22, when = { flag = "salv.core_vented" } },
      { 244, 20, -334, 26, c = { 0.55, 0.9, 1.0 }, a = 0.3, pulse = 2, when = { all = { { flag = "salv.core_vented" }, { flag = "salv.fit_core", is = false } } } } },
    grade = { 1.05, 0.95, 0.84, 0.05, vignette = 0.45 },
  },
  props = props,
  npcs = {
    { id = "sc_isca", char = 108, x = -80, y = 0, z = -84, f = 90, talk = "salv.talk_isca", name = "salv.isca_name" },
    { id = "sc_anso", char = 43, x = 112, y = 0, z = -118, f = 270, talk = "salv.talk_anso", name = "salv.anso_name" },
    { id = "sc_lira", char = 20, x = -226, y = 0, z = -150, f = 90, talk = "salv.talk_lira", name = "salv.lira_name" },
    { id = "sc_tully", char = 23, x = 186, y = 0, z = 110, f = 270, talk = "salv.talk_tully", name = "salv.tully_name" },
    { id = "sc_kit", char = 30, x = -8, y = 0, z = -60, f = 180, talk = "salv.talk_kit", name = "salv.kit_name" },
    { id = "sc_judd", char = 43, x = 232, y = 0, z = -40, f = 270, talk = "salv.talk_judd", name = "salv.judd_stall_name", when = { flag = "salv.beat_judd" } },
    -- cpsalv7: FIRST LIGHT's attackers (the RECLAMATION UNIT) on the dock yard while the finale runs (quests/salv.lua finale)
    { id = "sc_strake", char = 108, x = 40, y = 0, z = 10, f = 180, talk = "salv.finale", name = "salv.strake_name", when = { all = { { flag = "salv.k4_scene" }, { flag = "salv.done", is = false } } } },
    { id = "sc_sorrel", char = 75, x = -20, y = 0, z = 16, f = 180, talk = "salv.finale", name = "salv.sorrel_name", when = { all = { { flag = "salv.k4_scene" }, { flag = "salv.done", is = false } } } },
  },
  obstacles = {
    { id = "sc_sign", kind = "sign", x = 340, y = 0, z = 100, f = 270, look = "salv.sign_mouth", piece = "original3.signpost_old" },
  },
  triggers = {
    -- cpsalv5 (SALVAGE-4 audit: a disc mail / news box on arrival held the field busy while Wes crossed the 80 u strip, so K1
    -- waited until he walked back over it): the strip now reaches east over entry 1 (370, 40) - K1 runs on the first idle
    -- frame after the arrival (and after any box) wherever Wes stands in the mouth (was x = 320, w = 40)
    { id = "salv_camp_in", x = 322, y = 0, z = 40, w = 72, d = 120, script = "salv.camp_in", walkIn = true, when = { flag = "salv.k1_scene", is = false } }, -- cpsalv5
    { id = "salv_board", x = BX, y = 0, z = BZ + 12, w = 22, d = 10, script = "salv.board", walkIn = false },
    { id = "salv_dock", x = DX + 30, y = 0, z = DZ + 48, w = 60, d = 10, script = "salv.dock", walkIn = false },
    { id = "salv_mast", x = -250, y = 0, z = -150, w = 16, d = 12, script = "salv.mast", walkIn = false },
    { id = "salv_tractor", x = -290, y = 0, z = -177, w = 30, d = 10, script = "salv.tractor", walkIn = false },   -- cpsalv3b: with the tractor (was -150, -222)
    -- cpsalv7: the coolant manifold's three valves, the gauge board, the dig shaft's winch (quests/salv.lua: the FLIGHT CORE)
    { id = "salv_valve1", x = -246, y = 0, z = -280, w = 22, d = 26, script = "salv.valve_1", walkIn = false },
    { id = "salv_valve2", x = -268, y = 0, z = -335, w = 22, d = 26, script = "salv.valve_2", walkIn = false },
    { id = "salv_valve3", x = -246, y = 0, z = -390, w = 22, d = 26, script = "salv.valve_3", walkIn = false },
    { id = "salv_gauges", x = -236, y = 0, z = -224, w = 18, d = 10, script = "salv.gauges", walkIn = false },   -- (s7b: was -290, -312 beside valve 2)
    { id = "salv_core_lift", x = 226, y = 0, z = -334, w = 20, d = 26, script = "salv.core_lift", walkIn = false },
  },
  finds = {
    { id = "sc_f1", x = -300, z = 150, item = 24, n = 2, f = 90 },                -- REVIVE x2 (behind the tents)
    { id = "sc_f2", x = 320, z = -200, item = 109, n = 1, hidden = true },        -- STAR PIECE (in the glass scar)
  },
  doors = {
    { id = "to_salv_climb", x = 404, y = 0, z = 40, r = 14, to = { room = "plus:salv_climb", entry = 2 } },   -- cpsalv3c: down THE SKYFALL CLIMB (was to_road_r15 straight onto R15)
    { id = "to_salv_trench", x = -402, y = 0, z = 60, r = 14, to = { room = "plus:salv_trench", entry = 1 } },
  },
}
