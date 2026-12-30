-- COLOSSEUM+ LEGENDS room "plus:lq02_mesa": WATCHTOWER MESA (COLOSSEUM_PLUS.md 9 #9, LQ02 "The Storm Mast", chapter I6).
-- Round 1 built the walkable foundation; ROUND 2 makes it the quest's real place:
--   * the foot (T0) where LINEWORKER MARTA waits, three tiers up the mesa (T1 20 u, T2 40 u, T3 60 u) joined by ramps;
--   * THE JUNCTIONS as a POWER-ROUTING puzzle (puzzle/GymMech14 beam / mirror / receiver, by its documented kinds): on
--     each tier the mast's feed runs out of a live junction box as an arc of power; Wes turns the tier's RELAY DEFLECTORS
--     (A: a quarter turn) to route the feed into the tier's EARTH SINK - the sink latches and that junction is cut. The
--     tiers go in order: the T2 feed is live only once T1 is earthed and its box is grounded (GROUND type puzzle, below);
--     the T3 feed only once T2 is cut. Every tier's deflectors start wrong (solutions in tests/colosseum_legends2_test);
--   * TYPE PUZZLES (puzzle/TypePuzzle, kind "type"): GROUND earths the T2 junction box (its feed comes alive for routing);
--     ELECTRIC powers the maintenance LIFT from T2 to T3 (a shortcut; the ramp always leads there). No soft-lock: the
--     kit's ORRE RANGERS lend a POKeMON of the type when the party has none;
--   * the RELAY MAST (the Under's girder tower, by reference) on T3, the storm platform, ZAPDOS caged at its foot
--     (legends/LegendField) until snagged / gone; LIESEL; the storm: rain, lightning at the mast top, a dark sky
--     (legends/LegendLook); Pyrite's red rock as cliff faces with height (polish/PolishTerrain), the desert rock pieces.
-- ASSEMBLED in the ORRE LOOK BY REFERENCE: Phenac's desert sand (M1_out), Pyrite's red rock (M2_out), D2_magma_1's hex
-- plate, the desert / Cipher lab / lights pieces. Way in: ROAD r5's door on R3 (to_lq02_mesa, 380 / 11440); the exit
-- below returns to plus:road_r3 entry 5 (the round-2 TEMP door on D1_out is gone).
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local REDROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local HEX = { room = "D2_magma_1", mat = 1, px = { 705, 955, 175, 65 }, tile = 40 }
local ZAPDOS_HERE = { all = { { flag = "shadow.snag_sh15", is = false }, { flag = "lq02.gone", is = false } } }
return {
  kind = "room",
  id = "plus:lq02_mesa",
  base = "M1_houseA_1F",
  title = "WATCHTOWER MESA",
  entries = { { 0, 0, 200, 180 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -300, x1 = 200, z1 = 330,
    blocks = { { -200, 244, 200, 330 } },                 -- (behind the camera, not walked)
    dress = { floor = SAND, wall = REDROCK, trim = REDROCK, plate = HEX },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 210, 180, 150 }, hold = 0.5 } }, -- legends r10 (the 70 u south wall filled the zoomed-out frame): a low lip, the land falls away (polish/PolishEdge)
      faces = { inset = 5, peaks = 22, tint = { 196, 168, 150 } }, scree = { n = 5, r = 8, h = 7 }, -- legends r2: red cliffs with height
      -- legends r3: the foot (T0) is not a board: wind-built dunes and hollows in the sand, walked (polish/PolishRelief);
      -- the ramps' feet, the door, MARTA and the sign stand on flat pads
      relief = { seed = 23, noise = { amp = 1.4, scale = 46 },
        mounds = { { -140, 196, 44, 22, 6, 15 }, { 150, 196, 40, 20, 5, -20 }, { -90, 130, 30, 14, 3, 40 }, { 60, 150, 24, 12, 2.5, -10 },
          { -20, 120, 26, 10, -1.6, 0 }, { 170, 120, 20, 16, 4, 0 } },
        flat = { { 138, 156, 22 }, { 0, 214, 26 }, { -60, 180, 18 } } } },
    levels = { { -200, -40, 200, 100, 20 }, { -200, -160, 200, -40, 40 }, { -200, -300, 200, -160, 60 } },
    ramps = { { 120, 100, 156, 148, 20, 0 }, { -150, -40, -114, 8, 40, 20 }, { 100, -160, 136, -112, 60, 40 } },
    plates = { { -50, -290, 50, -230, 64 } },              -- the storm platform under the mast
    clear = { 0.16, 0.17, 0.22 },
    light = { amb = { 0.42, 0.43, 0.5 }, inf = { { 0.3, 0.85, 0.4, 0.52, 0.54, 0.64 } } },
    terrain = { surfaces = { rock = REDROCK }, cliffs = { surface = "rock" },
      lumps = { { x = -180, z = 200, r = 18, h = 12 }, { x = 180, z = 180, r = 16, h = 10 } } },
  },
  -- legends r2: the STORM (legends/LegendLook): rain over the mesa, lightning at the mast's top, the caged bird's crackle
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -132, -242, 13, 8, 165, kind = "blot", c = { 96, 74, 56 }, a = 0.49 },
      { 159, -212, 11, 8, 90, kind = "blot", c = { 96, 74, 56 }, a = 0.53 },
      { -61, -252, 23, 16, 114, kind = "blot", c = { 96, 74, 56 }, a = 0.67 },
      { 21, -193, 8, 7, 31, kind = "pebbles", c = { 96, 74, 56 }, a = 0.66 },
      { 179, -99, 9, 8, 311, kind = "pebbles", c = { 96, 74, 56 }, a = 0.47 },
      { 11, -230, 15, 10, 11, kind = "pebbles", c = { 96, 74, 56 }, a = 0.64 },
      { 148, 257, 13, 9, 73, kind = "blot", c = { 96, 74, 56 }, a = 0.50 },
      { -145, 186, 10, 8, 130, kind = "pebbles", c = { 96, 74, 56 }, a = 0.69 },
      { -129, 288, 28, 20, 127, kind = "blot", c = { 96, 74, 56 }, a = 0.66 },
      { -108, 227, 10, 8, 269, kind = "pebbles", c = { 96, 74, 56 }, a = 0.58 },
      { -155, 290, 8, 5, 204, kind = "pebbles", c = { 96, 74, 56 }, a = 0.46 },
      { -155, -22, 16, 13, 285, kind = "blot", c = { 96, 74, 56 }, a = 0.56 },
      { 34, -120, 16, 12, 175, kind = "blot", c = { 96, 74, 56 }, a = 0.58 },
      { -84, -148, 30, 25, 101, kind = "blot", c = { 96, 74, 56 }, a = 0.60 },
      { 33, -181, 25, 17, 104, kind = "blot", c = { 96, 74, 56 }, a = 0.59 },
      { -156, 275, 17, 15, 350, kind = "blot", c = { 96, 74, 56 }, a = 0.64 },
      { 78, 230, 13, 8, 234, kind = "blot", c = { 96, 74, 56 }, a = 0.47 },
      { -49, -200, 12, 10, 231, kind = "cracks", c = { 96, 74, 56 }, a = 0.26 },
      { 73, 142, 16, 13, 40, kind = "blot", c = { 96, 74, 56 }, a = 0.58 },
      { -162, -58, 13, 11, 43, kind = "blot", c = { 96, 74, 56 }, a = 0.66 },
      { 149, 4, 20, 15, 289, kind = "cracks", c = { 96, 74, 56 }, a = 0.30 },
      { 40, 205, 17, 13, 26, kind = "blot", c = { 96, 74, 56 }, a = 0.64 },
      { -124, 98, 21, 15, 282, kind = "blot", c = { 96, 74, 56 }, a = 0.48 },
      { 102, -9, 16, 12, 272, kind = "blot", c = { 96, 74, 56 }, a = 0.56 },
      { -29, 50, 9, 8, 213, kind = "pebbles", c = { 96, 74, 56 }, a = 0.56 },
      { -97, 247, 23, 21, 53, kind = "blot", c = { 96, 74, 56 }, a = 0.57 },
      { 45, 113, 14, 10, 259, kind = "blot", c = { 96, 74, 56 }, a = 0.48 },
      { 104, 184, 26, 20, 249, kind = "blot", c = { 96, 74, 56 }, a = 0.56 },
      { -164, -109, 17, 15, 284, kind = "cracks", c = { 96, 74, 56 }, a = 0.26 },
      { -155, -57, 13, 9, 284, kind = "blot", c = { 96, 74, 56 }, a = 0.46 },
      { -12, 82, 24, 16, 87, kind = "blot", c = { 96, 74, 56 }, a = 0.58 },
      { 17, -264, 19, 17, 100, kind = "cracks", c = { 96, 74, 56 }, a = 0.28 },
      { -81, -94, 26, 19, 338, kind = "blot", c = { 96, 74, 56 }, a = 0.51 },
      { -105, 116, 17, 12, 139, kind = "blot", c = { 96, 74, 56 }, a = 0.64 },
      { 65, -240, 15, 14, 60, kind = "pebbles", c = { 96, 74, 56 }, a = 0.55 },
      { 93, 308, 27, 23, 76, kind = "blot", c = { 96, 74, 56 }, a = 0.47 },
      { -14, -52, 13, 11, 123, kind = "blot", c = { 96, 74, 56 }, a = 0.46 },
      { 54, -99, 29, 20, 57, kind = "blot", c = { 96, 74, 56 }, a = 0.57 },
      { 71, -14, 29, 27, 344, kind = "blot", c = { 96, 74, 56 }, a = 0.67 },
      { -119, 155, 15, 14, 318, kind = "blot", c = { 96, 74, 56 }, a = 0.62 },
      { -133, -17, 22, 15, 339, kind = "blot", c = { 96, 74, 56 }, a = 0.60 },
      { 131, 300, 27, 17, 294, kind = "blot", c = { 96, 74, 56 }, a = 0.53 },
      { -112, 121, 10, 6, 148, kind = "cracks", c = { 96, 74, 56 }, a = 0.25 },
      { 12, -46, 12, 11, 59, kind = "pebbles", c = { 96, 74, 56 }, a = 0.45 },
      { 107, 170, 16, 13, 108, kind = "cracks", c = { 96, 74, 56 }, a = 0.21 },
      { -138, -114, 11, 7, 106, kind = "pebbles", c = { 96, 74, 56 }, a = 0.56 },
      { 170, 237, 14, 12, 63, kind = "pebbles", c = { 96, 74, 56 }, a = 0.59 },
      { -127, 92, 10, 9, 96, kind = "pebbles", c = { 96, 74, 56 }, a = 0.51 },
      { -167, 131, 29, 21, 90, kind = "blot", c = { 96, 74, 56 }, a = 0.48 },
      { -44, -201, 22, 19, 297, kind = "blot", c = { 96, 74, 56 }, a = 0.65 },
      { 57, -162, 12, 9, 334, kind = "blot", c = { 96, 74, 56 }, a = 0.61 },
      { -37, -89, 8, 7, 15, kind = "pebbles", c = { 96, 74, 56 }, a = 0.60 },
      { 54, -146, 30, 28, 297, kind = "cracks", c = { 96, 74, 56 }, a = 0.28 },
      { -109, -210, 15, 13, 229, kind = "blot", c = { 96, 74, 56 }, a = 0.54 },
      { 135, -7, 15, 10, 37, kind = "pebbles", c = { 96, 74, 56 }, a = 0.63 },
      { -69, -82, 11, 8, 306, kind = "blot", c = { 96, 74, 56 }, a = 0.68 },
      { -63, -137, 9, 7, 159, kind = "pebbles", c = { 96, 74, 56 }, a = 0.62 },
      { -101, -22, 24, 17, 224, kind = "blot", c = { 96, 74, 56 }, a = 0.53 },
      { 90, -181, 16, 14, 70, kind = "blot", c = { 96, 74, 56 }, a = 0.48 },
      { -118, -200, 26, 23, 170, kind = "blot", c = { 96, 74, 56 }, a = 0.65 } },
    pools = { { 30, -236, 30, c = { 0.75, 0.9, 1.0 }, a = 0.30 }, { -30, -232, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -40, 174, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 } }, -- l11gen: lamp light on the ground
    birds = { { 72, -120, 130, 110, n = 4, speed = 0.3, c = { 52, 40, 36 } }, { -91, 66, 160, 150, n = 2, speed = -0.22, c = { 52, 40, 36 } } }, -- l11gen: a flock overhead
    dust = { rate = 14, x0 = -200, z0 = -300, x1 = 200, z1 = 330, h = 34, c = { 0.9, 0.86, 0.8 }, a = 0.50, wind = 7 }, -- l11gen: motes in the air
    rain = { rate = 220, x0 = -200, z0 = -300, x1 = 200, z1 = 250, top = 170, slant = 22 },
    storm = { every = 6, at = { 0, 150, -276 }, r = 60 },
    glows = { { 0, 86, -238, 30, c = { 1.0, 0.9, 0.35 }, a = 0.4, pulse = 5 }, { 0, 86, -238, 12, c = { 1.0, 1.0, 0.8 }, a = 0.5, pulse = 9 }, -- cpcanim5: with ZAPDOS (was 82, -270)
              { 170, 58, -60, 10, c = { 1.0, 0.85, 0.4 }, a = 0.35, pulse = 7 },
              -- legends r4: the earth sinks glow once their junction is earthed (the GymMech14 crystal's lit state)
              { 150, 34, 0, 9, c = { 0.6, 0.9, 1.0 }, a = 0.5, pulse = 4, when = { flag = "lq02.j1" } },
              { -60, 54, -60, 9, c = { 0.6, 0.9, 1.0 }, a = 0.5, pulse = 4, when = { flag = "lq02.j2" } },
              { 100, 74, -200, 9, c = { 0.6, 0.9, 1.0 }, a = 0.5, pulse = 4, when = { flag = "lq02.j3" } } },
    chains = { { a = { -26, 66, -262 }, b = { -6, 82, -238 }, sag = 2 }, { a = { 26, 66, -262 }, b = { 6, 82, -238 }, sag = 2 } }, -- cpcanim5: b with ZAPDOS (was 76, -270)
    mist = { { 0, 200, 80, y = 0 }, { -120, 60, 60, y = 20 } },
    grade = { 0.32, 0.36, 0.48, 0.1, vignette = 0.45 },
  },
  legendShow = { species = 145, x = 0, y = 18, z = -238, f = 0, h = 40, bob = 1, when = ZAPDOS_HERE }, -- cpcanim5: z was -270 = inside the girder tower; y counts from the deck (60 u) since LegendGround: at 70 it hung 60 u over its chains, out of its own scene
  -- legends r4 (coordinator's r3 review): the routing pieces wear the disc's lab / plant pieces instead of GymMech14's
  -- primitive boards, cones and box (legends/LegendField skins; their rules, colliders and A presses stay): a RELAY
  -- DEFLECTOR = the Cipher garage's fan frame on its swivel (turned to show the way it routes), an EARTH SINK = a steel
  -- pipe post staked in (a glow once earthed), the LIFT = Pyrite's holed floor plate
  legendSkins = {
    { id = "d1a", piece = "cipher_lab.fan_frame", yaw = 90, turn = { [0] = 45, [1] = -45 } }, { id = "d1b", piece = "cipher_lab.fan_frame", yaw = 90, turn = { [0] = 45, [1] = -45 } },
    { id = "d2a", piece = "cipher_lab.fan_frame", yaw = 90, turn = { [0] = 45, [1] = -45 } }, { id = "d2b", piece = "cipher_lab.fan_frame", yaw = 90, turn = { [0] = 45, [1] = -45 } },
    { id = "d2c", piece = "cipher_lab.fan_frame", yaw = 90, turn = { [0] = 45, [1] = -45 } }, { id = "d3a", piece = "cipher_lab.fan_frame", yaw = 90, turn = { [0] = 45, [1] = -45 } },
    { id = "d3b", piece = "cipher_lab.fan_frame", yaw = 90, turn = { [0] = 45, [1] = -45 } }, { id = "d3c", piece = "cipher_lab.fan_frame", yaw = 90, turn = { [0] = 45, [1] = -45 } },
    { id = "sink1", piece = "cipher_lab.pipe_post_b", scale = 1.4 }, { id = "sink2", piece = "cipher_lab.pipe_post_b", scale = 1.4 },
    { id = "sink3", piece = "cipher_lab.pipe_post_b", scale = 1.4 },
    { id = "mlift", piece = "pyrite.grate_plate", scale = 1.0 },
  },
  doors = {
    -- out to the road: ROAD r5's R3 door "to_lq02_mesa" (380, 11440) leads in here; back out = plus:road_r3 entry 5
    { id = "mesa_out", x = 0, y = 0, z = 232, r = 12, to = { room = "plus:road_r3", entry = 5 } },
  },
  zones = { { id = "mesa_wild", x = -100, y = 20, z = 30, w = 120, d = 100, h = 30, table = "dex_areas.mesa_day", rate = 0.03 } },
  triggers = {
    { id = "top", x = 118, y = 60, z = -170, w = 40, d = 20, script = "lq02.top", when = { flag = "lq02.asked" } },
    { id = "liesel_stop", x = 0, y = 60, z = -210, w = 120, d = 20, script = "lq02.talk_liesel",
      when = { all = { { flag = "lq02.j3" }, { flag = "lq02.beat_liesel", is = false } } } },
    { id = "leave", x = 0, y = 0, z = 216, w = 60, d = 14, script = "lq02.leave", when = { flag = "lq02.zapdos_ko" } },
    { id = "foot", x = 0, y = 0, z = 196, w = 60, d = 14, script = "lq02.foot", when = { flag = "lq02.zapdos_ko" } },
  },
  obstacles = {
    -- T1 (y 20): the feed leaves the box going east; deflectors D1a / D1b; the sink east on the tier
    { id = "feed1", kind = "beam", x = -180, y = 20, z = 60, f = 90, look = "lq02.feed_look" },
    { id = "d1a", kind = "mirror", x = -20, y = 20, z = 60, state = 1, look = "lq02.deflector_look" },
    { id = "d1b", kind = "mirror", x = -20, y = 20, z = 0, state = 1, look = "lq02.deflector_look" },
    { id = "sink1", kind = "receiver", x = 150, y = 20, z = 0, flag = "lq02.j1", look = "lq02.sink_look", toast = "The first junction is earthed - its arc dies!" },
    -- T2 (y 40): live only once T1 is cut AND the box is grounded; three deflectors
    { id = "feed2", kind = "beam", x = 180, y = 40, z = -60, f = 270, look = "lq02.feed_look", power = { all = { { flag = "lq02.j1" }, { flag = "lq02.j2_earthed" } } }, dead = "lq02.feed_dead" },
    { id = "d2a", kind = "mirror", x = 60, y = 40, z = -60, state = 0, look = "lq02.deflector_look" },
    { id = "d2b", kind = "mirror", x = 60, y = 40, z = -140, state = 0, look = "lq02.deflector_look" },
    { id = "d2c", kind = "mirror", x = -60, y = 40, z = -140, state = 1, look = "lq02.deflector_look" },
    { id = "sink2", kind = "receiver", x = -60, y = 40, z = -60, flag = "lq02.j2", look = "lq02.sink_look", toast = "The second junction is earthed!" },
    { id = "earth2", kind = "type", thing = "generator", need = "GROUND", x = 172, y = 40, z = -96, f = 270, flag = "lq02.j2_earthed",
      look = "lq02.tp_ground" },
    -- T3 (y 60): live once T2 is cut; three deflectors; the sink by the ramp's head
    { id = "feed3", kind = "beam", x = -180, y = 60, z = -200, f = 90, look = "lq02.feed_look", power = { flag = "lq02.j2" }, dead = "lq02.feed_dead" },
    { id = "d3a", kind = "mirror", x = -100, y = 60, z = -200, state = 1, look = "lq02.deflector_look" },
    { id = "d3b", kind = "mirror", x = -100, y = 60, z = -270, state = 1, look = "lq02.deflector_look" },
    { id = "d3c", kind = "mirror", x = 100, y = 60, z = -270, state = 0, look = "lq02.deflector_look" },
    { id = "sink3", kind = "receiver", x = 100, y = 60, z = -200, flag = "lq02.j3", look = "lq02.sink_look", toast = "The last junction is earthed - the mast goes dark!" },
    -- the maintenance LIFT T2 -> T3 (ELECTRIC powers it; the ramp at x 100..136 always works); legends r3: its north edge
    -- flush with T3's face (z -160: round 2's lift stopped 3 u short and Wes could not step off onto T3)
    { id = "mlift", kind = "lift", x = -172, y = 40, z = -146, w = 28, d = 28, y0 = 40, y1 = 60, look = "lq02.lift_look", power = { flag = "lq02.lift_power" }, dead = "lq02.lift_dead" },
    { id = "liftgen", kind = "type", thing = "generator", x = -140, y = 40, z = -124, f = 0, flag = "lq02.lift_power", look = "lq02.tp_electric" },
    { id = "mesa_sign", kind = "sign", x = 30, y = 0, z = 196, f = 0, look = "lq02.mesa_title", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq02_marta", char = 21, x = -60, y = 0, z = 180, f = 0, talk = "lq02.talk_marta", name = "lq02.marta_name" },
    { id = "lq02_tech1", char = 30, x = 70, y = 20, z = 36, f = 270, trainer = "lq02.tech1", sight = 50, name = "lq02.tech_name" },
    { id = "lq02_tech2", char = 30, x = -120, y = 40, z = -96, f = 90, trainer = "lq02.tech2", sight = 50, name = "lq02.tech_name" },
    { id = "lq02_liesel", char = 30, x = 0, y = 60, z = -246, f = 0, talk = "lq02.talk_liesel", name = "lq02.liesel_name", when = { flag = "lq02.beat_liesel", is = false } }, -- polishD
    -- 3.7: the knocked-out ZAPDOS returns once, held by a WEATHER UNIT engineer at the mast
    { id = "lq02_eng", char = 25, x = 30, y = 60, z = -246, f = 0, talk = "lq02.talk_eng", name = "lq02.eng_name", -- polishD
      when = { all = { { flag = "lq02.zapdos_ko" }, { flag = "lq02.revisit" }, { flag = "lq02.resnag_done", is = false } } } },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_pair_low", x = 49, y = -1.4, z = 177, f = 195, scale = 1.10, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -2, y = 0.7, z = 132, f = 270, scale = 0.80, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_f", x = 79, y = 0, z = 177, f = 315, scale = 0.86, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "original.desert_shrub", x = 96, y = 1.3, z = 192, f = 270, scale = 0.85, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "original3.dry_grass", x = 33, y = 0, z = 110, f = 0, scale = 0.89, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_shards", x = 117, y = 0.6, z = 160, f = 300, scale = 0.78, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 226, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 226, f = 0, solid = false }, -- polishD way-out marker
    { id = "l11_1", piece = "desert.boulder_j", x = -36, y = 40, z = -94, f = 162, scale = 0.65 }, -- l11gen
    { id = "l11_2", piece = "original3.prickly_pear", x = -147, y = 20, z = 31, f = 266, scale = 0.70, solid = false }, -- l11gen
    { id = "l11_3", piece = "original.desert_shrub", x = 42, y = 0, z = 146, f = 188, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_4", piece = "original.desert_shrub", x = 48, y = 0, z = 149, f = 174, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_5", piece = "desert.boulder_b", x = -164, y = 0, z = 225, f = 143, scale = 0.91 }, -- l11gen
    { id = "l11_6", piece = "original3.dry_grass", x = -146, y = 0, z = 229, f = 292, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_7", piece = "desert.boulder_j", x = 167, y = 60, z = -269, f = 79, scale = 0.98 }, -- l11gen
    { id = "l11_8", piece = "original3.dry_grass", x = 160, y = 60, z = -289, f = 155, scale = 1.07, solid = false }, -- l11gen
    { id = "l11_9", piece = "original.desert_shrub", x = 164, y = 60, z = -255, f = 157, scale = 0.81, solid = false }, -- l11gen
    { id = "l11_10", piece = "desert.rock_stack", x = 175, y = 60, z = -228, f = 163, scale = 0.60 }, -- l11gen
    { id = "l11_11", piece = "desert.stone_c", x = 155, y = 60, z = -220, f = 131, scale = 0.96, solid = false }, -- l11gen
    { id = "l11_12", piece = "desert.boulder_b", x = 145, y = 60, z = -263, f = 85, scale = 0.90 }, -- l11gen
    { id = "m_mast", piece = "under.girder_tower", x = 0, y = 64, z = -276, f = 0 },
    { id = "m_box1", piece = "cipher_lab.generator", x = -188, y = 20, z = 76, f = 90 },
    { id = "m_box2", piece = "cipher_lab.generator", x = 188, y = 40, z = -76, f = 270 },
    { id = "m_box3", piece = "cipher_lab.generator", x = -188, y = 60, z = -216, f = 90 },
    { id = "m_sink1", piece = "cipher_lab.pipe_post_a", x = 166, y = 20, z = 0, f = 0, solid = false },
    { id = "m_sink2", piece = "cipher_lab.pipe_post_a", x = -60, y = 40, z = -46, f = 0, solid = false },
    { id = "m_sink3", piece = "cipher_lab.pipe_post_a", x = 116, y = 60, z = -200, f = 0, solid = false },
    { id = "m_cyl1", piece = "cipher_lab.steel_cylinders", x = -40, y = 64, z = -286, f = 0 },
    { id = "m_cyl2", piece = "cipher_lab.steel_cylinders", x = 40, y = 64, z = -286, f = 180 },
    { id = "m_rock1", piece = "desert.hoodoo_pair", x = -170, y = 0, z = 140, f = 0 },
    { id = "m_rock2", piece = "desert.rock_trio", x = 178, y = 20, z = 70, f = 40 },
    { id = "m_rock3", piece = "desert.rock_stack", x = -176, y = 40, z = -60, f = 0 },
    { id = "m_rock4", piece = "desert.hoodoo_a", x = 180, y = 0, z = 200, f = 120, solid = false },
    { id = "m_rock5", piece = "desert.rock_ledge", x = -170, y = 60, z = -280, f = 30, solid = false },
    { id = "m_rock6", piece = "desert.stone_peak_a", x = 176, y = 60, z = -284, f = 200, solid = false },
    { id = "m_rock7", piece = "desert.boulder_b", x = 90, y = 0, z = 150, f = 70, solid = false },
    { id = "m_rock8", piece = "desert.rock_pair_low", x = -110, y = 0, z = 120, f = 10, solid = false },
    { id = "m_lamp1", piece = "lights.tube_light", x = 30, y = 64, z = -240, f = 0 },
    { id = "m_lamp2", piece = "lights.lamp_stand", x = -30, y = 64, z = -236, f = 0 },
    { id = "m_lamp3", piece = "lights.barrel_lantern", x = -40, y = 0, z = 170, f = 0 },
    { id = "m_truck", piece = "cipher_lab.metal_crates", x = -120, y = 0, z = 190, f = 30 },
    -- legends r3: the tier faces dressed with the disc's desert rock (ledges / clusters / shards at their feet, a hoodoo
    -- on each tier's far end) - the faces read as one cliff, not a wall skin
    { id = "m_face1", piece = "desert.rock_ledge", x = -150, y = 0, z = 92, f = 0, scale = 0.55, solid = false },
    { id = "m_face2", piece = "desert.rock_cluster", x = -40, y = 0, z = 106, f = 30 },
    { id = "m_face3", piece = "desert.rock_ledge", x = 60, y = 0, z = 94, f = 180, scale = 0.5, solid = false },
    { id = "m_face4", piece = "desert.rock_shards", x = 186, y = 0, z = 108, f = 0, scale = 1.4 },
    { id = "m_face5", piece = "desert.rock_cluster", x = 110, y = 20, z = -32, f = 200 },
    { id = "m_face6", piece = "desert.rock_ledge", x = -60, y = 20, z = -46, f = 0, scale = 0.5, solid = false },
    { id = "m_face7", piece = "desert.boulder_j", x = 30, y = 20, z = -30, f = 60, scale = 1.3 },
    { id = "m_face8", piece = "desert.rock_cluster", x = -100, y = 40, z = -152, f = 90 },
    { id = "m_face9", piece = "desert.rock_ledge", x = 160, y = 40, z = -166, f = 180, scale = 0.5, solid = false },
    { id = "m_hood1", piece = "desert.hoodoo_b", x = 186, y = 20, z = 20, f = 30, scale = 0.8 },
    { id = "m_hood2", piece = "desert.mushroom_rock", x = -186, y = 40, z = -100, f = 140, scale = 0.7, solid = false },
    { id = "m_sc1", piece = "desert.stone_peak_a", x = -30, y = 0, z = 160, f = 0, scale = 2.2, solid = false },
    { id = "m_sc2", piece = "desert.boulder_e", x = 120, y = 0, z = 186, f = 20, scale = 1.4, solid = false },
    { id = "m_sc3", piece = "desert.rock_flat_b", x = -150, y = 0, z = 150, f = 0, scale = 1.0, solid = false },
  },
}
