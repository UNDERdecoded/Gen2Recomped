-- COLOSSEUM+ CPLUS-CREDITS-1 (cpcred1, user 2026-12-26): THE AERIE WRECK - THE TORN HALL, the first room inside the crashed lab
-- (in through the hull's TORN HATCH from plus:aerie_ruins). The lab's main hall lies tilted and half full of sand: the tube
-- row down the west wall (burst, empty - MEW and MEWTWO broke out before the fall), the crew's work lights, the RECORDS BAY
-- on the east side (its terminal: the AERIE TRACKING LOG - where the Collector's crawler took the signal of the one it tagged,
-- MEW), and at the north end the CORE BULKHEAD, jammed (the PSI TRACE behind it - MEWTWO's trail, for after the Collector).
-- The backers' SALVAGE CREW works the hall: three trainers and FOREMAN ODELL at the records bay (quests/cpwreck.lua).
-- Original layout; disc textures by reference (the hold's look). 1 = in from the hatch (south), 2 = back from the core (north).
-- cpwround1 (USER 2026-12-26: "Yes for the wreck rooms" - the AERIE II's round cutscene look, but damaged): the hall is now
-- the opening cinematic's ROUND hall (plus/aerie/AerieRound) WRECKED (plus/aerie/AerieWreck): the ring of panels with a torn
-- BREACH in the north-west open to the dusk desert (sand pouring in, the light shaft), buckled panels, dead / flickering neon,
-- red emergency beacons by the core bulkhead, torn cables sparking, a tilted floor plate, cracks, scorch, a fallen panel and
-- a fallen arc of the light ring. The burst tube daises, the records console and the debris stay the cinematic's own wreck
-- pieces (aerie.*). Crates / pallets / lamps gone (the clean sci-fi direction, densityClass scifi). Everything moved inside
-- the ring: the ring's centre is (0, RC); `blocks` (built here) keep Wes inside it and off the pieces.
local RC, RR, RH = -40, 200, 104            -- the ring's centre z / radius / wall height
local WALK = RR - 12                        -- the walkable radius
local BLOCKS = {}
for z = RC - RR - 16, RC + RR + 8, 8 do
  local zc = z + 4 - RC
  local w = (math.abs(zc) < WALK) and math.sqrt(WALK * WALK - zc * zc) or 0
  if zc < -WALK + 16 then w = math.max(w, 24) end   -- the core bulkhead's way (the north gap)
  BLOCKS[#BLOCKS + 1] = { -RR - 30, z, -w, z + 8 }
  BLOCKS[#BLOCKS + 1] = { w, z, RR + 30, z + 8 }
end
-- cpwround2: a dais's footprint = its visible disc (the piece's base ring, 38 u x scale), as 4 u strips (each as wide as the
-- disc gets inside it), so Wes stops at the disc's rim all round instead of a box that let him into its curve
local function disc(x, z, r)
  for dz = -r, r - 0.01, 4 do
    local zn = (dz < 0 and dz + 4 > 0) and 0 or math.min(math.abs(dz), math.abs(dz + 4))
    local hw = math.sqrt(math.max(0, r * r - zn * zn))
    BLOCKS[#BLOCKS + 1] = { x - hw, z + dz, x + hw, z + math.min(dz + 4, r) }
  end
end
disc(-130, -110, 38 * 0.6); disc(-130, 40, 38 * 0.6)   -- the burst tube daises (west) -- cpwround2 (were 32 x 44 boxes)
for _, s in ipairs({ -1, 1 }) do BLOCKS[#BLOCKS + 1] = { s > 0 and 30 or -37, -223, s > 0 and 37 or -30, -205 } end -- cpwround2: the bulkhead gate's posts
for _, b in ipairs({
  { 122, -122, 138, -98 },                             -- the records console
  { -88, -180, -52, -150 },                            -- the fallen panel
  { 26, -158, 52, -145 }, { 50, -170, 78, -157 },      -- cpwround2: the fallen girder (round.damage.debris)
  { -96, 84, -74, 130 },                               -- the fallen arc of the light ring
}) do BLOCKS[#BLOCKS + 1] = b end
return {
  kind = "room",
  id = "plus:aerie_hall",
  base = "S1_out",
  title = "THE AERIE WRECK - THE TORN HALL",
  entries = { { 0, 0, 120, 180 }, { 0, 0, -200, 0 }, { -160, 0, -40, 90 }, { 160, 0, -40, 270 } }, -- cpwreck2: 3 = back from the lab wing (west hatch), 4 = back from the crew quarters (east hatch) -- cpwround1: inside the ring
  -- cpwround1: the intro's round hall, wrecked (plus/aerie/AerieRound + AerieWreck)
  round = { kind = "wreck", cx = 0, cz = RC, R = RR, H = RH, low = 14,
    gaps = { { 90, 9 }, { 180, 8 }, { 0, 8 }, { -90, 9 } },   -- the torn hatch (to the ruins), the lab wing, the crew quarters, the core
    dais = { 0, RC, 46 },
    gates = { { id = "cpw_bulkhead", x = 0, z = -214, w = 60, h = 48, d = 12, post = 56, header = true } },   -- cpwround2: the core bulkhead as a wrecked blast gate (AerieWreck)
    ambTop = { 0.26, 0.22, 0.3 }, fog = 0.0009,
    pts = { { 0, 64, RC, 0.7, 0.9, 1.2, "flick" }, { -141, 40, -165, 1.5, 0.85, 0.45 }, { 0, 50, -205, 1.4, 0.16, 0.1, "emer" }, { 130, 50, -110, 0.4, 0.9, 1.2, "flick" } },
    damage = {
      breaches = { { -135, 14 } },
      panels = { 19, 28, 33 },
      dead = { 20, 26, 31 }, flick = { 24, 29 },
      emer = { -104, -76 },
      cables = { { -114, 44 }, { -58, 36 }, { 200, 50 } },
      tilt = { { 40, 70, 130, 196, 6 }, { -40, -12, 150, 196, 5 } },
      cracks = { { -20, -60, 70, 200 }, { 30, 20, 60, 40 }, { -90, -150, 50, 300 } },
      scorch = { { -120, -170, 22 }, { 40, -100, 16 } },
      debris = { { "slab", -70, -165, 30, 0.9 }, { "arc", -85, 107, 200, 1 }, { "girder", 50, -160, -25, 0.9 } },   -- cpwround2: + the girder (for the desert debris field)
      sand = { { 0, 146, 30, 4 }, { -34, 132, 16, 3 }, { 30, 138, 14, 2.5 } },
    } },
  densityClass = "scifi",   -- cpwround1: the clean sci-fi direction (buildright/rules.lua)
  ground = {
    seatProps = true,
    kind = "hall", x0 = -RR - 10, z0 = RC - RR - 10, x1 = RR + 10, z1 = RC + RR + 10,
    wallH = 14,   -- cpwround1: the ground mesh is not drawn (HmGround roundHide); only its floor / bounds count
    blocks = BLOCKS,
    clear = { 0.025, 0.02, 0.03 },
    light = { amb = { 0.44, 0.42, 0.5 }, inf = { { 0.3, 0.85, 0.4, 0.62, 0.58, 0.66 } },
      pts = { { 0, 60, 100, 1.0, 0.72, 0.45 }, { -130, 40, -150, 1.0, 0.6, 0.35 }, { 130, 50, -110, 0.4, 0.8, 1.0 }, { 0, 60, -200, 1.0, 0.3, 0.2 } } },
  },
  look = {
    cam = { dist = 300, pitch = 0.88 },
    dust = { rate = 6, x0 = -170, z0 = -220, x1 = 170, z1 = 140, h = 60, c = { 0.9, 0.8, 0.66 }, a = 0.28, wind = 0.5 },
    pools = { { 0, 112, 40, c = { 1.0, 0.85, 0.6 }, a = 0.22 }, { 130, -110, 26, c = { 0.4, 0.85, 1.0 }, a = 0.3, when = { flag = "cpwreck.power" } }, -- cpwreck2: the records bay lights once the lab wing's relay feeds it
      { 0, -216, 34, c = { 0.75, 0.35, 1.0 }, a = 0.3, when = { flag = "cpwreck.bulk_open" } } },
    glows = { { -130, 30, -110, 12, c = { 0.6, 0.3, 1.0 }, a = 0.4, pulse = 1.6 }, { 0, 50, -214, 16, c = { 1.0, 0.3, 0.2 }, a = 0.35, pulse = 0.8 } },
    decals = { { 0, 126, 50, 30, 0, kind = "blot", c = { 196, 170, 130 }, a = 0.5 } },
    grade = { 0.96, 0.92, 1.02, 0.06, vignette = 0.55 },
  },
  props = {
    -- cpwreck2: each with CPLUS-INTRO-5's non-solid detail companion at the same x/z/f/scale; the console and the tube daises
    -- stay non-solid (the room's `blocks` are their collision), the debris is solid now (Wes walked through it)
    -- cpwround1: moved inside the ring; the crates / pallets / scatter / lamps are gone (the round wreck set is the room now)
    { id = "cpw_hall_console", piece = "aerie.console", x = 130, y = 0, z = -110, f = 270, scale = 1.0, solid = false },   -- the records terminal (the cinematic's console)
    { id = "cpw_hall_consoled", piece = "aerie.console_det", x = 130, y = 0, z = -110, f = 270, scale = 1.0, solid = false, noSeat = true },
    { id = "cpw_hall_dais1", piece = "aerie.dais", x = -130, y = 0, z = -110, f = 90, scale = 0.6, solid = false },        -- the burst tube row (CPLUS-INTRO-4's dais)
    { id = "cpw_hall_dais1d", piece = "aerie.dais_det", x = -130, y = 0, z = -110, f = 90, scale = 0.6, solid = false, noSeat = true },
    { id = "cpw_hall_dais2", piece = "aerie.dais", x = -130, y = 0, z = 40, f = 90, scale = 0.6, solid = false },
    { id = "cpw_hall_dais2d", piece = "aerie.dais_det", x = -130, y = 0, z = 40, f = 90, scale = 0.6, solid = false, noSeat = true },
    -- cpwround2: the desert debris field (aerie.debris + _det at 60, -165; sand mounds = pale blobs indoors) is out: a fallen
    -- girder from the wreck set lies there instead (round.damage.debris + its block)
    { id = "cpw_hall_shards", piece = "aerie.shards", x = -95, y = 0, z = -60, f = 140, scale = 0.8, solid = false },
  },
  npcs = {
    { id = "cpw_imra", char = 23, x = -60, y = 0, z = 50, f = 90, trainer = "cpwreck.imra", sight = 60, name = "cpwreck.imra_name" },   -- cpwround1: z 60 -> 50
    { id = "cpw_bask", char = 43, x = 60, y = 0, z = 10, f = 270, trainer = "cpwreck.bask", sight = 76, name = "cpwreck.bask_name" },   -- cpwround1: sight 76 (the line crosses the ring's middle lane; fx1: 60 missed Wes at x -4)
    { id = "cpw_lenn", char = 20, x = -40, y = 0, z = -120, f = 90, trainer = "cpwreck.lenn", sight = 60, name = "cpwreck.lenn_name" },
    { id = "cpw_odell", char = 52, x = 100, y = 0, z = -70, f = 270, talk = "cpwreck.talk_odell", name = "cpwreck.odell_name" },   -- cpwround1: by the records console
  },
  obstacles = {
    -- cpwreck2 (harness r2: the bulkhead scene framed a bare wall): THE CORE BULKHEAD itself - a slab across the north opening
    -- that sinks into the floor once the Collector's pass-chip opens it (HmObstacles gate; the hatch panel stands behind it)
    -- cpwround1: across the ring's north gap
    { id = "cpw_bulkhead", kind = "gate", x = 0, y = 0, z = -214, w = 60, d = 12, when = { any = { { flag = "cpwreck.bulk_open" }, { flag = "cpwreck2.key" } } }, look = "cpwreck.bulkhead_look", model = false }, -- cpwround2: drawn by the round set (round.gates), collision / flags unchanged
    { id = "cpw_tubes", kind = "sign", x = -112, y = 0, z = -110, f = 90, look = "cpwreck.tubes", model = false },   -- cpwround2: read at the dais rim (no box board in the ship; x -108 -> -112, inside the disc)
  },
  doors = {
    -- cpwround1: in the ring's gaps (90 = the torn hatch, 180 = the lab wing, 0 = the crew quarters, -90 = the core)
    { id = "to_aerie_ruins", x = 0, y = 0, z = 149, r = 10, to = { room = "plus:aerie_ruins", entry = 2 } },   -- out through the breach
    -- cpwreck2: the wings and the core (hatch panels that open: HmDoor + the walk-in sequence)
    { id = "to_aerie_lab", x = -189, y = 0, z = -40, r = 10, to = { room = "plus:aerie_lab", entry = 1 },
      look = { room = "M4_out", set = 2, x = -195.8, y = 0, z = -40, f = 90 }, stepIn = true },
    { id = "to_aerie_quarters", x = 189, y = 0, z = -40, r = 10, to = { room = "plus:aerie_quarters", entry = 1 },
      look = { room = "M4_out", set = 2, x = 195.8, y = 0, z = -40, f = 270 }, stepIn = true },
    { id = "to_aerie_core", x = 0, y = 0, z = -229, r = 10, to = { room = "plus:aerie_core", entry = 1 }, when = { any = { { flag = "cpwreck.bulk_open" }, { flag = "cpwreck2.key" } } },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -235.8, f = 0 }, stepIn = true },
  },
  -- (signs only read their line: the terminal and the bulkhead answer by stepping up to them - trigger boxes)
  triggers = {
    { id = "cpw_hall_scene", x = 0, y = 0, z = 100, w = 280, d = 30, h = 200, script = "cpwreck.hall_scene", when = { flag = "cpwreck.hall_scene", is = false } }, -- cpcred1: full width (the walk in from entry 1 always crosses it) -- cpwround1: z 100 (entry 1 at z 120)
    { id = "cpw_terminal_at", x = 113, y = 0, z = -110, w = 14, d = 30, h = 200, script = "cpwreck.terminal", when = { flag = "cpwreck.key", is = false } },
    { id = "cpw_bulkhead_at", x = 0, y = 0, z = -196, w = 40, d = 14, h = 200, script = "cpwreck.bulkhead", when = { all = { { flag = "cpwreck.bulk_open", is = false }, { flag = "cpwreck2.key", is = false } } } }, -- cpwreck2: the bulkhead opens now; the trace is in the core
  },
  finds = {
    -- cpwround1: inside the ring
    { id = "cpw_hall_box1", x = -60, z = 100, item = 19, n = 1, f = 90 },              -- a FULL RESTORE by the torn hatch's drift
    { id = "cpw_hall_box2", x = 140, z = 40, item = 3, n = 3, f = 270 },               -- GREAT BALL x3 (crew stores)
    { id = "cpw_hall_hid1", x = -100, z = -150, item = 109, n = 1, hidden = true },   -- by a burst tube: a STAR PIECE
  },
}
