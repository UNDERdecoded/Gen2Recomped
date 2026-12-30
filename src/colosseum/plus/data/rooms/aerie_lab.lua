-- COLOSSEUM+ CPLUS-WRECK-2 (cpwreck2, user 2026-12-26: "polish the crash site ... make it more detailed"): THE AERIE WRECK - THE
-- LAB WING, west of THE TORN HALL (its west hatch). The procedure's own wing: two rows of CONTAINMENT TUBE DAISES, every tube
-- burst (the specimens before MEW and MEWTWO - nothing alive is left), toppled consoles, glass on the tilted floor.
-- THE POWER PUZZLE (puzzle/GymMech14's beam / mirror / receiver rules): the hall's records terminal is dead - its feed runs
-- from this wing's BACKUP CELL. Wake the cell at its panel (cpwreck.cell), then turn the three RELAY MIRRORS so the cell's
-- light reaches the RECORDS RELAY in the north-west corner; the relay latches (cpwreck.power) and the terminal wakes.
-- Beam geometry (f = 180 runs north; mirror state 0 turns north->east / east->north, state 1 north->west / west->north /
-- east->south): CELL (-150, 150) north -> M1 (-150, 10): 0 = east -> M2 (40, 10): 0 = north -> M3 (40, -170): 1 = west ->
-- RELAY (-110, -170). Each mirror starts wrong (M1 1, M2 1, M3 0); a mirror turns back and forth - never a soft-lock.
-- Two of the salvage crew strip the wing (trainers/cpwreck.lua: VOSS, PIRA). Original layout; disc textures and library
-- pieces BY REFERENCE (aerie.* = CPLUS-INTRO-4/5's original models). 1 = in from the hall (east hatch).
-- cpwround1 (USER 2026-12-26: "Yes for the wreck rooms"): the wing is the cinematic's ROUND hall, wrecked (plus/aerie/AerieRound
-- + AerieWreck): a torn BREACH in the north-west to the dusk desert, buckled panels, dead neon, red beacons, sparking cables, a
-- tilted floor plate, two burst round capsules on the ring. The puzzle keeps its exact cell / mirror / relay spots (the beam
-- geometry above): the ring (centre CX, CZ) is laid round them, and its `blocks` never cross the beam's path.
local POWER = { flag = "cpwreck.power" }
local CELL = { flag = "cpwreck.cell" }
local CX, CZ, RR, RH = -55, -10, 210, 104
local WALK = RR - 12
local CAPS = { { -202, 75 }, { 65, -130 } }         -- two burst capsules on the ring (clear of the beam: x -150 / x 40 / z 10 / z -170)
local BLOCKS = {}
for z = CZ - RR - 16, CZ + RR + 8, 8 do
  local zc = z + 4 - CZ
  local w = (math.abs(zc) < WALK) and math.sqrt(WALK * WALK - zc * zc) or 0
  BLOCKS[#BLOCKS + 1] = { CX - RR - 30, z, CX - w, z + 8 }
  BLOCKS[#BLOCKS + 1] = { CX + w, z, CX + RR + 30, z + 8 }
end
for _, c in ipairs(CAPS) do BLOCKS[#BLOCKS + 1] = { c[1] - 16, c[2] - 16, c[1] + 16, c[2] + 16 } end
BLOCKS[#BLOCKS + 1] = { -208, 22, -192, 58 }        -- the fallen panel by the west wall
-- cpwround2: a dais's footprint = its visible disc (the piece's base ring, 38 u x scale) as 4 u strips (aerie_hall's)
local function disc(x, z, r)
  for dz = -r, r - 0.01, 4 do
    local zn = (dz < 0 and dz + 4 > 0) and 0 or math.min(math.abs(dz), math.abs(dz + 4))
    local hw = math.sqrt(math.max(0, r * r - zn * zn))
    BLOCKS[#BLOCKS + 1] = { x - hw, z + dz, x + hw, z + math.min(dz + 4, r) }
  end
end
local P = {}
-- the tube rows (dais + its detail companion at the same spot) -- cpwround1: inside the ring, clear of the beam
for k, t in ipairs({ { -10, -110, 0 }, { 100, -50, 0 }, { 20, 120, 180 }, { -80, 120, 180 } }) do
  P[#P + 1] = { id = "cpw_lab_dais" .. k, piece = "aerie.dais", x = t[1], y = 0, z = t[2], f = t[3], scale = 0.62, solid = false } -- cpwround1: the piece's own box swallowed the walkway (pr1 probe); a tight block instead
  P[#P + 1] = { id = "cpw_lab_daisd" .. k, piece = "aerie.dais_det", x = t[1], y = 0, z = t[2], f = t[3], scale = 0.62, solid = false, noSeat = true }
  disc(t[1], t[2], 38 * 0.62) -- cpwround2: the visible disc (was a 44 x 32 box: Wes walked into its curve north / south)
end
local more = {
  -- cpwround1: one toppled console (the cinematic's) + glass; crates / scatter / lamps / the second console gone (the round set)
  { id = "cpw_lab_cons2", piece = "aerie.console", x = -100, y = 0, z = -70, f = 120, scale = 1.0 },
  { id = "cpw_lab_cons2d", piece = "aerie.console_det", x = -100, y = 0, z = -70, f = 120, scale = 1.0, solid = false, noSeat = true },
  { id = "cpw_lab_shards1", piece = "aerie.shards", x = -20, y = 0, z = 70, f = 30, scale = 0.9, solid = false },
  { id = "cpw_lab_shards3", piece = "aerie.shards", x = -170, y = 0, z = -100, f = 300, scale = 0.7, solid = false },
}
for _, p in ipairs(more) do P[#P + 1] = p end
return {
  kind = "room",
  id = "plus:aerie_lab",
  base = "S1_out",
  title = "THE AERIE WRECK - THE LAB WING",
  entries = { { 122, 0, -10, 270 } },   -- cpwround1: inside the ring's east hatch
  -- cpwround1: the intro's round hall, wrecked (plus/aerie/AerieRound + AerieWreck)
  round = { kind = "wreck", cx = CX, cz = CZ, R = RR, H = RH, low = 14, gaps = { { 0, 8 } },
    caps = CAPS, capR = 12, capY0 = 8, capY1 = 48,
    ambTop = { 0.26, 0.22, 0.3 }, fog = 0.0009,
    pts = { { CX, 64, CZ, 0.6, 0.8, 1.1, "flick" }, { -237, 40, -115, 1.5, 0.85, 0.45 }, { -110, 40, -170, 0.7, 0.35, 1.1 }, { 70, 50, -150, 1.3, 0.15, 0.1, "emer" } },
    damage = {
      breaches = { { -150, 13 } },
      panels = { 25, 31 },
      dead = { 23, 28, 33 }, flick = { 26, 34 },
      emer = { -50, 200 },
      cables = { { -125, 46 }, { -40, 38 } },
      tilt = { { 20, 48, 140, 206, 6 } },
      cracks = { { -60, -60, 80, 30 }, { 0, 80, 60, 160 }, { -120, 40, 50, 250 } },
      scorch = { { -30, 60, 20 }, { -150, -90, 16 } },
      debris = { { "slab", -200, 40, 80, 0.8 } },
      sand = { { -180, -85, 24, 4 }, { -140, -125, 16, 3 } },   -- cpwround2: were (-150, 176) / (80, 162): across / past the camera-side parapet (tan discs floating outside the ring); now inside, under the north-west breach
    } },
  densityClass = "scifi",   -- cpwround1: the clean sci-fi direction (buildright/rules.lua)
  ground = {
    seatProps = true,
    kind = "hall", x0 = CX - RR - 10, z0 = CZ - RR - 10, x1 = CX + RR + 10, z1 = CZ + RR + 10,
    wallH = 14,   -- cpwround1: the ground mesh is not drawn (HmGround roundHide); only its floor / bounds count
    blocks = BLOCKS,
    clear = { 0.02, 0.02, 0.03 },
    light = { amb = { 0.42, 0.4, 0.5 }, inf = { { 0.3, 0.85, 0.4, 0.58, 0.56, 0.66 } },
      pts = { { 100, 60, -10, 0.8, 0.8, 1.0 }, { -150, 40, 150, 0.5, 0.8, 1.0 }, { -110, 40, -170, 0.6, 0.3, 1.0 }, { -200, 50, -100, 1.0, 0.6, 0.35 } } },
  },
  look = {
    cam = { dist = 300, pitch = 0.88 },
    dust = { rate = 5, x0 = -250, z0 = -200, x1 = 140, z1 = 180, h = 60, c = { 0.9, 0.8, 0.66 }, a = 0.25, wind = 0.4 },
    pools = { { 110, -10, 34, c = { 1.0, 0.85, 0.6 }, a = 0.18 }, { -150, 150, 30, c = { 0.5, 0.85, 1.0 }, a = 0.3, when = CELL },
      { -110, -170, 34, c = { 0.6, 0.4, 1.0 }, a = 0.3, when = POWER } },
    glows = { { -150, 20, 150, 14, c = { 0.5, 0.85, 1.0 }, a = 0.4, pulse = 2.2, when = CELL }, { -110, 26, -170, 16, c = { 0.7, 0.4, 1.0 }, a = 0.45, pulse = 1.2, when = POWER },
      { -10, 30, -110, 10, c = { 0.6, 0.3, 1.0 }, a = 0.25, pulse = 0.9 } },
    decals = { { -150, 168, 40, 20, 0, kind = "blot", c = { 196, 170, 130 }, a = 0.4 } },
    grade = { 0.95, 0.92, 1.04, 0.06, vignette = 0.55 },
  },
  props = P,
  obstacles = {
    { id = "cpw_cell", kind = "beam", x = -150, y = 0, z = 150, f = 180, power = CELL, look = "cpwreck.cell_look", piece = "glasslab.lens", scale = 0.8 },
    { id = "cpw_m1", kind = "mirror", x = -150, y = 0, z = 10, state = 1, look = "cpwreck.mirror_look", piece = "glasslab.mirror", scale = 0.45 },
    { id = "cpw_m2", kind = "mirror", x = 40, y = 0, z = 10, state = 1, look = "cpwreck.mirror_look", piece = "glasslab.mirror", scale = 0.45 },
    { id = "cpw_m3", kind = "mirror", x = 40, y = 0, z = -170, state = 0, look = "cpwreck.mirror_look", piece = "glasslab.mirror", scale = 0.45 },
    { id = "cpw_relay", kind = "receiver", x = -110, y = 0, z = -170, flag = "cpwreck.power", look = "cpwreck.relay_look", litLook = "cpwreck.relay_lit",
      piece = { "glasslab.node", "glasslab.node_lit" }, toast = "The RECORDS RELAY hums - power runs back to the hall!" },
    { id = "cpw_lab_note", kind = "sign", x = -100, y = 0, z = -70, f = 120, look = "cpwreck.lab_note", model = false },   -- cpwround1: inside the ring -- cpwround2: the work order is "pinned to a console": read at the toppled console (cpw_lab_cons2), no wooden signpost in the ship
  },
  npcs = {
    -- cpwround1 (fx1: in the ring neither line crossed a real path): VOSS looks south across the lane in from the east hatch
    -- (z -10), PIRA looks south across the way north to the relay / the third mirror
    { id = "cpw_voss", char = 20, x = 0, y = 0, z = -40, f = 0, trainer = "cpwreck.voss", sight = 64, name = "cpwreck.voss_name" },
    { id = "cpw_pira", char = 23, x = -40, y = 0, z = -130, f = 0, trainer = "cpwreck.pira", sight = 64, name = "cpwreck.pira_name" },
  },
  triggers = {
    { id = "cpw_lab_in", x = 108, y = 0, z = -10, w = 20, d = 60, h = 200, script = "cpwreck.lab_in", when = { flag = "cpwreck.lab_scene", is = false } },   -- cpwround1: by the east hatch
    { id = "cpw_cell_at", x = -128, y = 0, z = 150, w = 12, d = 24, h = 200, script = "cpwreck.cell", uxHint = { icon = "light", spent = CELL } },
  },
  finds = {
    { id = "cpw_lab_box1", x = -180, z = -40, item = 2, n = 2, f = 90 },              -- ULTRA BALL x2 (a crew kit)
    { id = "cpw_lab_hid1", x = -20, z = -150, item = 109, n = 1, hidden = true },     -- by a burst tube: a STAR PIECE (cpwround1: inside the ring)
  },
  doors = {
    { id = "to_aerie_hall", x = 144, y = 0, z = -10, r = 10, to = { room = "plus:aerie_hall", entry = 3 },   -- cpwround1: the ring's east gap
      look = { room = "M4_out", set = 2, x = 150.8, y = 0, z = -10, f = 270 }, stepIn = true },
  },
}
