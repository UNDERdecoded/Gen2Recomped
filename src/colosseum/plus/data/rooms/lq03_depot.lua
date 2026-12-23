-- COLOSSEUM+ LEGENDS room "plus:lq03_depot": IRONHOLLOW RAIL DEPOT (COLOSSEUM_PLUS.md 9 #10, LQ03 "The Kiln Car",
-- chapter I7). Round 1 built a walkable foundation (a flat plate with a few pieces); ROUND 4 makes it the quest's place,
-- AT NIGHT (the kiln car rolls out before dawn):
--   * a rail yard sunk in a hollow of Pyrite's red rock (polish/PolishTerrain cliff faces with height): three tracks
--     across the yard (the Under subway's SLEEPERS by reference, `legends.track_ties`, under LegendLook's steel RAILS, on a
--     ballast bed - polish trails in Mt. Battle's grey dust), the Stand's container cars and its old steam LOCOMOTIVE,
--     the Under's blue SUBWAY TRAIN laid up on the middle road, crates, drums, oil stains, street lamps as point lights;
--   * OLD HENNICK by the yard gate (south); the SWITCH TOWER (the Under's girder tower) at the east end, held by a
--     Snagem SMUGGLER (Shadow ARBOK) - beyond him the SERVICE STAIR down to B4 (plus:lq03_b4);
--   * the KILN YARD (north) behind a slatted fence on a concrete curb - seen through, never walked through - with the
--     KILN CAR (one of the Under's subway cars, sealed): red-hot doors (the WATER type puzzle `fire_wall`), heat glow,
--     embers and smoke from its roof, the WATER TOWER beside it with the valve lever (the second way: legendDouse),
--     KILNER, and MOLTRES in the doorway once the doors are open (legends/LegendField); Pyrite's furnace sheds behind.
-- ASSEMBLED in the ORRE LOOK BY REFERENCE: Pyrite's worn concrete / red rock / riveted iron (M2_out), Mt. Battle's dust
-- (D2_out), the Stand's pieces, the Under's pieces, the catalog `legends` theme; original: the layout, rails, glows.
-- Way in: ROAD r5's R4 door `to_lq03_depot` (the depot spur's gate, legends/LegendRoad) -> entry 1; out = R4 entry 10.
local CONCRETE = { room = "M2_out", mat = 7, px = { 2, 436, 124, 124 }, tile = 40 }      -- Pyrite's worn concrete (the yard)
local REDROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }      -- the hollow's red rock
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }         -- riveted iron (rails, curbs)
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 40 }         -- grey dust (the ballast)
local DECK = { room = "S1_shop_1F", mat = 1, px = { 2, 210, 188, 126 }, tile = 46 }
local KILN_HOT = { all = { { flag = "lq03.doors_open", is = false }, { flag = "shadow.snag_sh17", is = false }, { flag = "lq03.gone", is = false } } }
local MOLTRES_HERE = { all = { { flag = "lq03.doors_open" }, { flag = "shadow.snag_sh17", is = false }, { flag = "lq03.gone", is = false },
  { any = { { flag = "lq03.moltres_ko", is = false }, { all = { { flag = "lq03.revisit" }, { flag = "lq03.resnag_done", is = false } } } } } } }
local BURNING = { all = { { flag = "shadow.snag_sh17", is = false }, { flag = "lq03.gone", is = false } } }
local TRACKS = { 120, 40, -36 }   -- the yard's three roads (z); the kiln spur at -214
return {
  kind = "room",
  id = "plus:lq03_depot",
  base = "M1_houseA_1F",
  title = "IRONHOLLOW RAIL DEPOT",
  -- 1 = the yard's gate (south, from the R4 spur); 2 = up from B4 into the kiln yard (west); 3 = up from B4 at the tower
  entries = { { 0, 0, 214, 180 }, { -196, 0, -150, 90 }, { 206, 0, 14, 0 } },
  ground = {
    seatProps = true, -- legends17: wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -240, z0 = -300, x1 = 240, z1 = 330,
    blocks = { { -240, 252, 240, 330 } },                 -- (behind the camera, not walked)
    dress = { floor = CONCRETE, wall = REDROCK, trim = REDROCK, plate = DECK },
    walls = {
      { -240, -92, 240, -84, 6 },                         -- the kiln yard's concrete curb (its slatted fence is props)
      { 120, -70, 240, -60, 5 },                          -- (the tower's footing, east)
    },
    polish = {
      edge = { h = 5, s = "floor", cap = "plate", face = "wall", drop = 14, clear = { 0 }, posts = { every = 48, w = 3, h = 16, s = "plate", cap = false }, apron = { s = "ballast", tint = { 150, 140, 132 }, hold = 0.5 } }, -- polish8 (sweep: the 70 u south wall across the lower frame zoomed out): a concrete curb with fence posts, the yard's ballast beyond (polish/PolishEdge)
      faces = { inset = 5, peaks = 24, tint = { 150, 120, 112 }, minH = 10 }, scree = { n = 4, r = 8, h = 6 },
      surfaces = { ballast = DUST, stain = CONCRETE },
      trails = {
        { pts = { { -240, 120 }, { 240, 120 } }, w = 30, s = "ballast", tint = { 120, 108, 100 } },
        { pts = { { -240, 40 }, { 240, 40 } }, w = 30, s = "ballast", tint = { 120, 108, 100 } },
        { pts = { { -240, -36 }, { 240, -36 } }, w = 30, s = "ballast", tint = { 120, 108, 100 } },
        { pts = { { -240, -214 }, { 240, -214 } }, w = 30, s = "ballast", tint = { 110, 92, 84 } },
      },
      patches = {
        -- polish5: the oil-stain patches removed
        -- (all removed: under the night light even pale stains read as black holes; the ballast trails and the rails carry the yard)
      },
    },
    clear = { 0.03, 0.035, 0.07 },
    -- NIGHT: a low blue moon, the yard lamps as warm point lights, the kiln car's red heat
    light = { amb = { 0.34, 0.35, 0.46 }, inf = { { 0.3, 0.85, 0.4, 0.36, 0.4, 0.56 } },
      pts = { { -110, 44, 176, 1.0, 0.82, 0.52 }, { 110, 44, 176, 1.0, 0.82, 0.52 }, { -40, 44, 0, 0.95, 0.8, 0.55 },
              { 150, 60, -20, 0.95, 0.85, 0.6 }, { 40, 20, -190, 1.0, 0.42, 0.18, k = { 1, 0.006, 0.0002 } }, { -150, 40, -150, 0.9, 0.7, 0.45 } } },
  },
  look = {
    decals = { -- l11gen: ground wear (legends/LegendLife)
      { -132, -189, 10, 10, 188, kind = "blot", c = { 44, 36, 30 }, a = 0.68 },
      { 201, 42, 18, 14, 346, kind = "blot", c = { 44, 36, 30 }, a = 0.51 },
      { 190, 153, 21, 14, 212, kind = "blot", c = { 44, 36, 30 }, a = 0.48 },
      { -142, 269, 24, 15, 287, kind = "blot", c = { 44, 36, 30 }, a = 0.66 },
      { -22, -66, 22, 14, 284, kind = "blot", c = { 44, 36, 30 }, a = 0.62 },
      { 18, -214, 9, 6, 33, kind = "pebbles", c = { 44, 36, 30 }, a = 0.46 },
      { 172, -228, 15, 10, 115, kind = "pebbles", c = { 44, 36, 30 }, a = 0.57 },
      { -3, -38, 11, 7, 283, kind = "pebbles", c = { 44, 36, 30 }, a = 0.69 },
      { -163, 297, 15, 9, 7, kind = "pebbles", c = { 44, 36, 30 }, a = 0.48 },
      { -2, -210, 13, 9, 125, kind = "pebbles", c = { 44, 36, 30 }, a = 0.48 },
      { 8, -98, 25, 21, 20, kind = "blot", c = { 44, 36, 30 }, a = 0.69 },
      { -21, -1, 15, 15, 4, kind = "pebbles", c = { 44, 36, 30 }, a = 0.59 },
      { -189, 33, 27, 22, 87, kind = "blot", c = { 44, 36, 30 }, a = 0.70 },
      { 67, 276, 12, 8, 142, kind = "pebbles", c = { 44, 36, 30 }, a = 0.57 },
      { -103, 12, 16, 14, 256, kind = "cracks", c = { 44, 36, 30 }, a = 0.29 },
      { 123, 22, 25, 16, 37, kind = "blot", c = { 44, 36, 30 }, a = 0.58 },
      { -53, -195, 23, 15, 225, kind = "blot", c = { 44, 36, 30 }, a = 0.67 },
      { -152, -263, 13, 10, 107, kind = "blot", c = { 44, 36, 30 }, a = 0.51 },
      { 27, -197, 12, 8, 39, kind = "pebbles", c = { 44, 36, 30 }, a = 0.45 },
      { -159, 225, 13, 8, 141, kind = "pebbles", c = { 44, 36, 30 }, a = 0.53 },
      { -56, -174, 13, 9, 106, kind = "pebbles", c = { 44, 36, 30 }, a = 0.60 },
      { -131, 198, 27, 22, 91, kind = "blot", c = { 44, 36, 30 }, a = 0.59 },
      { 18, -3, 27, 26, 53, kind = "blot", c = { 44, 36, 30 }, a = 0.49 },
      { 27, 144, 25, 19, 250, kind = "cracks", c = { 44, 36, 30 }, a = 0.23 },
      { 219, -240, 18, 15, 48, kind = "blot", c = { 44, 36, 30 }, a = 0.56 },
      { -187, 8, 14, 8, 1, kind = "pebbles", c = { 44, 36, 30 }, a = 0.50 },
      { -50, -241, 10, 6, 64, kind = "blot", c = { 44, 36, 30 }, a = 0.65 },
      { 110, 149, 11, 10, 34, kind = "pebbles", c = { 44, 36, 30 }, a = 0.54 },
      { 193, 88, 11, 8, 206, kind = "cracks", c = { 44, 36, 30 }, a = 0.21 },
      { 199, -222, 12, 7, 229, kind = "pebbles", c = { 44, 36, 30 }, a = 0.66 },
      { 22, -175, 23, 16, 203, kind = "blot", c = { 44, 36, 30 }, a = 0.57 },
      { -107, 223, 19, 17, 101, kind = "blot", c = { 44, 36, 30 }, a = 0.49 },
      { 46, -218, 11, 8, 17, kind = "blot", c = { 44, 36, 30 }, a = 0.59 },
      { -19, -130, 30, 25, 103, kind = "blot", c = { 44, 36, 30 }, a = 0.62 },
      { 71, 299, 12, 11, 47, kind = "blot", c = { 44, 36, 30 }, a = 0.47 },
      { 204, 249, 22, 20, 81, kind = "blot", c = { 44, 36, 30 }, a = 0.47 },
      { -70, -129, 14, 9, 244, kind = "pebbles", c = { 44, 36, 30 }, a = 0.54 },
      { -37, 194, 23, 17, 177, kind = "blot", c = { 44, 36, 30 }, a = 0.46 },
      { 30, -107, 11, 7, 199, kind = "blot", c = { 44, 36, 30 }, a = 0.49 },
      { -116, -198, 18, 18, 121, kind = "blot", c = { 44, 36, 30 }, a = 0.56 },
      { 210, 291, 11, 10, 314, kind = "pebbles", c = { 44, 36, 30 }, a = 0.61 },
      { 14, -90, 28, 21, 201, kind = "blot", c = { 44, 36, 30 }, a = 0.57 },
      { -175, 155, 23, 22, 184, kind = "cracks", c = { 44, 36, 30 }, a = 0.30 },
      { 41, 4, 12, 8, 255, kind = "blot", c = { 44, 36, 30 }, a = 0.60 },
      { -163, 155, 10, 9, 51, kind = "pebbles", c = { 44, 36, 30 }, a = 0.51 },
      { -51, -46, 12, 11, 304, kind = "pebbles", c = { 44, 36, 30 }, a = 0.48 },
      { 118, 8, 15, 13, 318, kind = "blot", c = { 44, 36, 30 }, a = 0.48 },
      { 3, -160, 21, 15, 148, kind = "cracks", c = { 44, 36, 30 }, a = 0.27 },
      { -76, 158, 9, 6, 107, kind = "pebbles", c = { 44, 36, 30 }, a = 0.47 },
      { -159, -270, 14, 9, 40, kind = "blot", c = { 44, 36, 30 }, a = 0.48 },
      { 135, 68, 15, 13, 98, kind = "cracks", c = { 44, 36, 30 }, a = 0.26 },
      { -78, 217, 12, 8, 318, kind = "blot", c = { 44, 36, 30 }, a = 0.55 },
      { 173, 196, 21, 17, 237, kind = "cracks", c = { 44, 36, 30 }, a = 0.22 },
      { 72, -17, 17, 13, 139, kind = "cracks", c = { 44, 36, 30 }, a = 0.21 },
      { -184, -118, 19, 18, 23, kind = "blot", c = { 44, 36, 30 }, a = 0.60 },
      { 194, -80, 13, 11, 260, kind = "pebbles", c = { 44, 36, 30 }, a = 0.46 },
      { 169, 207, 12, 9, 305, kind = "pebbles", c = { 44, 36, 30 }, a = 0.70 },
      { -210, -66, 14, 12, 58, kind = "pebbles", c = { 44, 36, 30 }, a = 0.47 },
      { -120, 163, 12, 8, 329, kind = "pebbles", c = { 44, 36, 30 }, a = 0.63 },
      { 206, 125, 10, 10, 1, kind = "cracks", c = { 44, 36, 30 }, a = 0.25 },
      { -65, 73, 13, 12, 306, kind = "blot", c = { 44, 36, 30 }, a = 0.47 },
      { 196, -241, 11, 8, 120, kind = "pebbles", c = { 44, 36, 30 }, a = 0.49 },
      { -203, 93, 16, 11, 51, kind = "pebbles", c = { 44, 36, 30 }, a = 0.55 },
      { 58, -230, 13, 12, 16, kind = "pebbles", c = { 44, 36, 30 }, a = 0.69 },
      { -21, -253, 13, 9, 252, kind = "pebbles", c = { 44, 36, 30 }, a = 0.54 },
      { 42, -131, 10, 8, 35, kind = "pebbles", c = { 44, 36, 30 }, a = 0.66 },
      { -116, 278, 12, 11, 356, kind = "pebbles", c = { 44, 36, 30 }, a = 0.61 },
      { -15, 258, 18, 12, 343, kind = "cracks", c = { 44, 36, 30 }, a = 0.26 },
      { -218, 270, 16, 16, 40, kind = "pebbles", c = { 44, 36, 30 }, a = 0.63 },
      { 139, -58, 29, 22, 337, kind = "blot", c = { 44, 36, 30 }, a = 0.48 },
      { -0, 205, 15, 11, 286, kind = "blot", c = { 44, 36, 30 }, a = 0.64 },
      { -39, -89, 22, 15, 157, kind = "blot", c = { 44, 36, 30 }, a = 0.57 },
      { 0, 120, 14, 240, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, 40, 14, 240, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, -36, 14, 240, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 },
      { 0, -214, 14, 240, -90, kind = "ruts", c = { 70, 50, 34 }, a = 0.5 } },
    pools = { { 222, 2, 26, c = { 1.0, 0.3, 0.25 }, a = 0.30 }, { -110, 180, 40, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { 110, 180, 40, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -40, 4, 40, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -92, 204, 26, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -150, -146, 40, c = { 1.0, 0.8, 0.5 }, a = 0.30 }, { -110, 176, 34, c = { 1.00, 0.82, 0.52 }, a = 0.22 }, { 110, 176, 34, c = { 1.00, 0.82, 0.52 }, a = 0.22 }, { -40, 0, 34, c = { 0.95, 0.80, 0.55 }, a = 0.22 }, { 150, -20, 34, c = { 0.95, 0.85, 0.60 }, a = 0.22 }, { 40, -190, 34, c = { 1.00, 0.42, 0.18 }, a = 0.22 }, { -150, -150, 34, c = { 0.90, 0.70, 0.45 }, a = 0.22 } }, -- l11gen: lamp light on the ground
    dust = { rate = 14, x0 = -240, z0 = -300, x1 = 240, z1 = 330, h = 34, c = { 0.9, 0.85, 0.7 }, a = 0.50, wind = 7 }, -- l11gen: motes in the air
    rails = {
      { -240, 120, 240, 120 }, { -240, 40, 240, 40 }, { -240, -36, 240, -36 }, { -240, -214, 240, -214 },
    },
    railTex = IRON,
    -- the kiln car: heat glowing through its doors, embers and smoke from the roof vents while MOLTRES burns inside
    glows = {
      { 40, 12, -196, 26, c = { 1.0, 0.36, 0.1 }, a = 0.55, pulse = 3, when = BURNING },
      { 40, 10, -194, 12, c = { 1.0, 0.75, 0.3 }, a = 0.5, pulse = 7, when = BURNING },
      -- the red-hot doors (until doused): a shimmer of heat along the door sill
      { 26, 6, -192, 9, c = { 1.0, 0.5, 0.15 }, a = 0.6, pulse = 11, when = KILN_HOT }, { 40, 8, -192, 11, c = { 1.0, 0.55, 0.2 }, a = 0.6, pulse = 13, when = KILN_HOT },
      { 54, 6, -192, 9, c = { 1.0, 0.5, 0.15 }, a = 0.6, pulse = 9, when = KILN_HOT },
      { 40, 40, -214, 36, c = { 1.0, 0.4, 0.12 }, a = 0.25, pulse = 2, when = BURNING },
      -- the yard lamps' heads
      { -110, 44, 176, 9, c = { 1.0, 0.85, 0.55 }, a = 0.45 }, { 110, 44, 176, 9, c = { 1.0, 0.85, 0.55 }, a = 0.45 },
      { -40, 44, 0, 9, c = { 1.0, 0.85, 0.55 }, a = 0.4 }, { -150, 40, -150, 8, c = { 1.0, 0.85, 0.55 }, a = 0.4 },
    },
    embers = { rate = 26, x0 = 20, z0 = -222, x1 = 60, z1 = -206, y = 36, top = 120, when = BURNING },
    mist = {
      { 40, -218, 26, y = 40, c = { 0.32, 0.3, 0.3 }, a = 0.22, rise = 6, top = 50, when = BURNING },   -- smoke over the car
      { 40, -182, 30, y = 2, c = { 0.88, 0.9, 0.94 }, a = 0.34, rise = 7, top = 34, when = { any = { { flag = "lq03.doors_cooled" }, { flag = "lq03.valve" } } } }, -- steam
      { 22, -190, 22, y = 8, c = { 0.88, 0.9, 0.94 }, a = 0.3, rise = 9, top = 40, when = { any = { { flag = "lq03.doors_cooled" }, { flag = "lq03.valve" } } } },
      { 60, -190, 22, y = 8, c = { 0.88, 0.9, 0.94 }, a = 0.3, rise = 8, top = 40, when = { any = { { flag = "lq03.doors_cooled" }, { flag = "lq03.valve" } } } },
      { -100, 60, 70, y = 2, c = { 0.5, 0.55, 0.68 }, a = 0.1 },                                          -- night haze
    },
    grade = { 0.18, 0.2, 0.38, 0.12, vignette = 0.4 },
  },
  -- MOLTRES in the kiln car's open doorway (its disc battle model, legends/LegendField)
  legendShow = { species = 146, x = 40, y = 4, z = -200, f = 0, h = 36, bob = 0.6, when = MOLTRES_HERE },
  -- the water tower's valve douses the doors as a WATER-type POKeMON would (legends/LegendField.douse)
  legendDouse = { flag = "lq03.valve", obstacle = "cool_doors", hide = true }, -- (hide: the heat is LegendLook's glow, not the kit's cone flames)
  -- the valve wears the disc's pipework (legends/LegendField skins: its lever rules stay)
  legendSkins = { { id = "valve", piece = "cipher_lab.pipe_post_b", scale = 1.3 } },
  -- polishD2 shape (doc 23, no box rooms): the yard is cut into the canyon - red rock stands between the edge clusters
  -- (plus/lava/LavaShape via polish/ShapeLinkD): open = the working yard, the four roads full width, a clear disc
  -- round everything placed at the edges (huts, cars, stores, signs, doors, entries)
  shape = {
    cell = 8, fill = "rock", tall = 56, low = 12, seed = 303, run = 30, region = { -240, -300, 240, 244 },   -- (no rock in the camera band south of the yard)
    open = { { -176, -252, 176, 244 } },
    paths = { { pts = { { -240, 120 }, { 240, 120 } }, w = 40 }, { pts = { { -240, 40 }, { 240, 40 } }, w = 40 },
      { pts = { { -240, -36 }, { 240, -36 } }, w = 40 }, { pts = { { -240, -214 }, { 240, -214 } }, w = 40 } },
    discs = { { 0, 240, 26 }, { 206, -2, 26 }, { -214, -150, 26 }, { 186, 10, 26 }, { -205, 141, 26 }, { -205, 100, 26 }, { -179, 141, 26 }, { -179, 97, 26 }, { 172, 143, 26 }, { 172, 97, 26 }, { -222, -269, 26 }, { -206, 224, 26 }, { -205, 209, 26 }, { -189, 221, 26 }, { -194, 238, 26 }, { 202, 234, 26 }, { 213, 231, 26 }, { 182, 120, 36 }, { -180, 120, 36 }, { 186, -40, 26 }, { 211, -2, 26 }, { -188, 186, 26 }, { 196, 196, 26 }, { -200, 0, 26 }, { -216, -88, 26 }, { 216, -88, 26 }, { 186, -254, 36 }, { -130, -262, 36 }, { -40, -270, 26 }, { 196, -170, 26 }, { 228, -2, 36 }, { -240, -150, 36 }, { -226, -72, 26 }, { -204, -70, 26 }, { -184, -72, 26 }, { -228, 2, 26 }, { -206, 0, 26 }, { -184, 2, 26 }, { 190, -70, 26 }, { 214, -72, 26 }, { -20, -270, 26 }, { 6, -276, 26 }, { 32, -272, 26 }, { 62, -274, 26 }, { 92, -272, 26 }, { 118, -280, 26 }, { -196, -150, 28 }, { 206, 14, 28 } },
  },
  doors = {
    { id = "depot_out", x = 0, y = 0, z = 240, r = 12, to = { room = "plus:road_r4", entry = 10 } }, -- ROAD r5's R4 door to_lq03_depot leads in
    { id = "to_b4", _bld = "polishD", stepIn = true, look = { room = "M4_out", set = 2, x = 211.1, y = 0, z = -2, f = 270 }, x = 206, y = 0, z = -2, r = 10, to = { room = "plus:lq03_b4", entry = 1 }, when = { flag = "lq03.beat_smuggler" } }, -- polishD
    { id = "kiln_down", _bld = "polishD", stepIn = true, look = { room = "M4_out", set = 2, x = -223.1, y = 0, z = -150, f = 90 }, x = -214, y = 0, z = -150, r = 10, to = { room = "plus:lq03_b4", entry = 2 } }, -- polishD
  },
  zones = { { id = "depot_wild", x = -150, y = 0, z = 80, w = 70, d = 30, h = 30, table = "dex_areas.ironhollow_yard", rate = 0.03 } },
  triggers = {
    { id = "car", x = 0, y = 0, z = -74, w = 236, d = 8, script = "lq03.car", when = { flag = "lq03.asked" } },
    { id = "doors", x = 40, y = 0, z = -170, w = 34, d = 8, script = "lq03.doors" },
    { id = "kilner_stop", x = 40, y = 0, z = -160, w = 44, d = 6, script = "lq03.talk_kilner",
      when = { all = { { flag = "lq03.doors_open" }, { flag = "lq03.beat_kilner", is = false } } } },
    { id = "leave", x = 0, y = 0, z = 228, w = 40, d = 8, script = "lq03.leave", when = { flag = "lq03.moltres_ko" } },
    { id = "foot", x = 0, y = 0, z = 204, w = 40, d = 8, script = "lq03.foot", when = { flag = "lq03.moltres_ko" } },
  },
  obstacles = {
    -- the kiln car's red-hot doors: a WATER type douses them (no loan POKeMON: the valve is the second way)
    { id = "cool_doors", kind = "type", thing = "fire_wall", need = "WATER", x = 40, y = 0, z = -186, f = 0, w = 50, d = 10,
      flag = "lq03.doors_cooled", lend = false, look = "lq03.doors_look", hint = "lq03.doors_hint", doneLook = "lq03.doors_done" },
    { id = "valve", kind = "lever", x = 104, y = 0, z = -182, f = 0, flag = "lq03.valve", look = "lq03.valve_look", ask = "lq03.valve_ask" },
    { id = "depot_sign", kind = "sign", x = 44, y = 0, z = 204, f = 0, look = "lq03.depot_sign", piece = "original3.village_sign" },
    { id = "kiln_sign", kind = "sign", x = -24, y = 0, z = -78, f = 0, look = "lq03.kiln_gate", piece = "original3.village_sign" },
    { id = "b4_sign", kind = "sign", x = 186, y = 0, z = 10, f = 0, look = "lq03.b4_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq03_hennick", char = 14, x = -70, y = 0, z = 192, f = 0, talk = "lq03.talk_hennick", name = "lq03.hennick_name" },
    { id = "lq03_smuggler", char = 108, x = 160, y = 0, z = 8, f = 270, trainer = "lq03.smuggler", sight = 60, name = "lq03.smuggler_name" },
    { id = "lq03_kilner", char = 144, x = -14, y = 0, z = -176, f = 90, talk = "lq03.talk_kilner", name = "lq03.kilner_name",
      when = { flag = "lq03.beat_kilner", is = false } },
    -- 3.7: the knocked-out MOLTRES is stoked back up and held by a STOKER, once, after Wes left the depot and came back
    { id = "lq03_stoker", char = 143, x = -14, y = 0, z = -176, f = 90, talk = "lq03.talk_stoker", name = "lq03.stoker_name",
      when = { all = { { flag = "lq03.moltres_ko" }, { flag = "lq03.revisit" }, { flag = "lq03.resnag_done", is = false } } } },
  },
  -- polishD: the two ways down to B4 are real walk-in huts with the Under's own door panel (assets/Buildings shells, style
  -- "under"; the doors are the records above, their `look` = the game's door: open clip + sound, then the room change)
  buildings = { -- polishD buildings
    { id = "pD_b4_head", style = "under", kit = "shell_hut", x = 228, z = -2, f = 270, w = 40, d = 32 },
    { id = "pD_kiln_hut", style = "under", kit = "shell_hut", x = -240, z = -150, f = 90, w = 40, d = 32 },
  },
  props = {
    { id = "pD_way1a", piece = "original3.lantern_post", x = -22, y = 0, z = 234, f = 0, solid = false }, -- polishD way-out marker
    { id = "pD_way1b", piece = "original3.lantern_post", x = 22, y = 0, z = 234, f = 0, solid = false }, -- polishD way-out marker
    { id = "l11_1", piece = "desert.stone_a", x = -205, y = 0, z = 141, f = 272, scale = 0.81, solid = false }, -- l11gen
    { id = "l11_2", piece = "desert.stone_a", x = -205, y = 0, z = 100, f = 93, scale = 0.65, solid = false }, -- l11gen
    { id = "l11_3", piece = "original3.dry_grass", x = -179, y = 0, z = 141, f = 356, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_4", piece = "desert.stone_a", x = -179, y = 0, z = 97, f = 348, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_5", piece = "original3.dry_grass", x = -156, y = 0, z = 140, f = 8, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_6", piece = "under.metal_box", x = -133, y = 0, z = 97, f = 97, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_7", piece = "desert.stone_a", x = -109, y = 0, z = 145, f = 219, scale = 0.85, solid = false }, -- l11gen
    { id = "l11_8", piece = "under.metal_box", x = -109, y = 0, z = 98, f = 76, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_9", piece = "desert.stone_a", x = -90, y = 0, z = 139, f = 271, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_10", piece = "desert.stone_a", x = -71, y = 0, z = 138, f = 305, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_11", piece = "original3.dry_grass", x = -84, y = 0, z = 106, f = 174, scale = 0.60, solid = false }, -- l11gen -- legends31: (was -71, 98) clear of RAILBIKE's rail_depot_clerk (-66, 90)
    { id = "l11_12", piece = "original3.dry_grass", x = -46, y = 0, z = 94, f = 258, scale = 0.67, solid = false }, -- l11gen
    { id = "l11_13", piece = "original3.dry_grass", x = -21, y = 0, z = 145, f = 291, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_14", piece = "original3.dry_grass", x = -21, y = 0, z = 102, f = 17, scale = 0.69, solid = false }, -- l11gen
    { id = "l11_15", piece = "desert.stone_a", x = 9, y = 0, z = 138, f = 232, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_16", piece = "original3.dry_grass", x = 9, y = 0, z = 100, f = 270, scale = 0.89, solid = false }, -- l11gen
    { id = "l11_17", piece = "original3.dry_grass", x = 28, y = 0, z = 98, f = 60, scale = 0.88, solid = false }, -- l11gen
    { id = "l11_18", piece = "desert.stone_a", x = 54, y = 0, z = 138, f = 207, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_19", piece = "under.metal_box", x = 54, y = 0, z = 94, f = 134, scale = 0.62, solid = false }, -- l11gen
    { id = "l11_20", piece = "under.metal_box", x = 80, y = 0, z = 140, f = 120, scale = 0.76, solid = false }, -- l11gen
    { id = "l11_21", piece = "under.metal_box", x = 80, y = 0, z = 101, f = 78, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_22", piece = "original3.dry_grass", x = 100, y = 0, z = 142, f = 351, scale = 0.79, solid = false }, -- l11gen
    { id = "l11_23", piece = "original3.dry_grass", x = 100, y = 0, z = 95, f = 41, scale = 0.77, solid = false }, -- l11gen
    { id = "l11_24", piece = "desert.stone_a", x = 128, y = 0, z = 140, f = 324, scale = 0.61, solid = false }, -- l11gen
    { id = "l11_25", piece = "original3.dry_grass", x = 148, y = 0, z = 101, f = 160, scale = 1.00, solid = false }, -- l11gen
    { id = "l11_26", piece = "original3.dry_grass", x = 172, y = 0, z = 143, f = 175, scale = 0.98, solid = false }, -- l11gen
    { id = "l11_27", piece = "under.metal_box", x = 172, y = 0, z = 97, f = 61, scale = 0.95, solid = false }, -- l11gen
    { id = "l11_28", piece = "original3.dry_grass", x = 85, y = 0, z = 223, f = 16, scale = 0.73, solid = false }, -- l11gen
    { id = "l11_29", piece = "pyrite.barrel_lying", x = 94, y = 0, z = 219, f = 347, scale = 0.80, solid = false }, -- l11gen
    { id = "l11_30", piece = "outskirt.rust_block", x = -222, y = 0, z = -269, f = 301, scale = 0.60, solid = false }, -- l11gen
    { id = "l11_31", piece = "original2.scrap_pile", x = -206, y = 0, z = 224, f = 335, scale = 0.96 }, -- l11gen
    { id = "l11_32", piece = "pyrite.barrel_lying", x = -205, y = 0, z = 209, f = 32, scale = 1.04 }, -- l11gen
    { id = "l11_33", piece = "pyrite.barrel_lying", x = -150, y = 0, z = 196, f = 273, scale = 0.87 }, -- l11gen (postgame13: out of the west gap - R7's gate)
    { id = "l11_34", piece = "outskirt.wagon_wheel", x = -222, y = 0, z = 196, f = 105, scale = 0.77 }, -- l11gen (postgame13: out of the west gap - R7's gate)
    { id = "l11_35", piece = "pyrite.crate_stack_a", x = 202, y = 0, z = 234, f = 191, scale = 0.78 }, -- l11gen
    { id = "l11_36", piece = "outskirt.drum_green", x = 213, y = 0, z = 231, f = 350, scale = 0.96 }, -- l11gen
    -- the track beds: the Under subway's sleepers, 160 u a section, end to end (LegendLook draws the rails on them)
    { id = "ties_1a", piece = "legends.track_ties", x = -160, y = 0, z = 120, f = 0, solid = false },
    { id = "ties_1b", piece = "legends.track_ties", x = 0, y = 0, z = 120, f = 0, solid = false },
    { id = "ties_1c", piece = "legends.track_ties", x = 160, y = 0, z = 120, f = 0, solid = false },
    { id = "ties_2a", piece = "legends.track_ties", x = -160, y = 0, z = 40, f = 0, solid = false },
    { id = "ties_2b", piece = "legends.track_ties", x = 0, y = 0, z = 40, f = 0, solid = false },
    { id = "ties_2c", piece = "legends.track_ties", x = 160, y = 0, z = 40, f = 0, solid = false },
    { id = "ties_3a", piece = "legends.track_ties", x = -160, y = 0, z = -36, f = 0, solid = false },
    { id = "ties_3b", piece = "legends.track_ties", x = 0, y = 0, z = -36, f = 0, solid = false },
    { id = "ties_3c", piece = "legends.track_ties", x = 160, y = 0, z = -36, f = 0, solid = false },
    { id = "ties_ka", piece = "legends.track_ties", x = -160, y = 0, z = -214, f = 0, solid = false },
    { id = "ties_kb", piece = "legends.track_ties", x = 0, y = 0, z = -214, f = 0, solid = false },
    { id = "ties_kc", piece = "legends.track_ties", x = 160, y = 0, z = -214, f = 0, solid = false },
    -- road 1 (south): a rake of the Stand's container cars, east; one cut off at the west end
    { id = "car_1a", piece = "legends.boxcar_b", x = 110, y = 2.6, z = 120, f = 0 },
    { id = "car_1b", piece = "legends.boxcar_a", x = 152, y = 2.6, z = 120, f = 0 },
    { id = "car_1c", piece = "legends.boxcar_a", x = 190, y = 2.6, z = 120, f = 0 },
    { id = "car_1d", piece = "legends.boxcar_b", x = -180, y = 2.6, z = 120, f = 0 },
    -- road 2: the Under's subway train laid up (west) - the freight line's own old stock
    { id = "train_2", piece = "legends.subway_train", x = -120, y = 3.6, z = 40, f = 0 },
    -- road 3: the old steam locomotive (west), container cars behind the tower
    { id = "loco_3", piece = "outskirt.locomotive", x = -90, y = 0, z = -36, f = 0 },
    -- the switch tower (east) with its lamp platform; the service stair's hatch below it
    { id = "tower", piece = "under.girder_tower", x = 186, y = 0, z = -40, f = 0 },
    { id = "tower_lamp", piece = "under.lamp_platform_small", x = 140, y = 0, z = -56, f = 0, solid = false },
    -- polishD (removed) { id = "stair_box", piece = "under.metal_box", x = 206, y = 0, z = -10, f = 0, solid = false, scale = 2.2 },
    { id = "stair_light", piece = "lights.red_light_bar", x = 211, y = 26, z = -2, f = 270, solid = false }, -- polishD
    -- the yard: Hennick's corner, lamps, clutter
    { id = "lamp_w", piece = "lights.street_lamp", x = -110, y = 0, z = 176, f = 0, solid = false },
    { id = "lamp_e", piece = "lights.street_lamp", x = 110, y = 0, z = 176, f = 0, solid = false },
    { id = "lamp_m", piece = "lights.street_lamp", x = -40, y = 0, z = 0, f = 0, solid = false },
    { id = "hen_gen", piece = "outskirt.generator_slab", x = -150, y = 0, z = 206, f = 0 },
    { id = "hen_crate", piece = "outskirt.crate_weathered_a", x = -110, y = 0, z = 214, f = 20 },
    { id = "hen_lantern", piece = "lights.barrel_lantern", x = -92, y = 0, z = 200, f = 0, solid = false },
    { id = "hen_wheel", piece = "outskirt.wagon_wheel", x = -188, y = 0, z = 186, f = 0, solid = false },
    { id = "drums_1", piece = "outskirt.drums_green_trio", x = 196, y = 0, z = 196, f = 0 },
    { id = "crates_1", piece = "pyrite.crate_stack_a", x = 160, y = 0, z = 204, f = 15 },
    { id = "crates_2", piece = "pyrite.crates_red_teal", x = 40, y = 0, z = 82, f = 0 },
    { id = "barrels_2", piece = "pyrite.barrel_group", x = -10, y = 0, z = 6, f = 0 },
    { id = "crates_3", piece = "pyrite.crate_stack_a", x = 100, y = 0, z = 0, f = 20 }, -- polish5: was under.crates_barrels (the Under's light is baked dark into it: a black silhouette here)
    { id = "rust_3", piece = "outskirt.rust_block", x = -200, y = 0, z = 0, f = 0, solid = false },
    { id = "cyl_3", piece = "cipher_lab.steel_cylinders", x = 60, y = 0, z = -6, f = 0, solid = false },
    -- the kiln yard's slatted fence on its curb (seen through: the hot car behind it)
    { id = "kf_1", piece = "outskirt.fence_run_b", x = -216, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    { id = "kf_2", piece = "outskirt.fence_run_b", x = -168, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    { id = "kf_3", piece = "outskirt.fence_run_b", x = -120, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    { id = "kf_4", piece = "outskirt.fence_run_b", x = -72, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    { id = "kf_5", piece = "outskirt.fence_run_b", x = -24, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    { id = "kf_6", piece = "outskirt.fence_run_b", x = 24, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    { id = "kf_7", piece = "outskirt.fence_run_b", x = 72, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    { id = "kf_8", piece = "outskirt.fence_run_b", x = 120, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    { id = "kf_9", piece = "outskirt.fence_run_b", x = 168, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    { id = "kf_10", piece = "outskirt.fence_run_b", x = 216, y = 6, z = -88, f = 0, scale = 0.5, solid = false },
    -- the KILN YARD: the kiln car (a sealed subway car), the water tower and its spout, furnace sheds, the stair hut
    { id = "kiln_car", piece = "legends.subway_car", x = 40, y = 4.5, z = -214, f = 0, scale = 1.25 },
    { id = "water_tower", piece = "pyrite.water_tank", x = 128, y = 0, z = -232, f = 0 },
    { id = "kiln_shed_w", piece = "pyrite.furnace_shed", x = -130, y = 0, z = -262, f = 0 },
    { id = "kiln_pipes", piece = "pyrite.pipe_u", x = -40, y = 0, z = -270, f = 0, solid = false },
    { id = "kiln_crates", piece = "pyrite.crate_stack_a", x = 196, y = 0, z = -170, f = 90 }, -- polish5: was under.crate_stack ("dark": baked black; a lit stack of the same size)
    { id = "kiln_drums", piece = "outskirt.drums_green_pair", x = -60, y = 0, z = -150, f = 0 },
    { id = "kiln_lamp", piece = "lights.street_lamp", x = -150, y = 0, z = -150, f = 0, solid = false },
    -- polishD (removed) { id = "kiln_hut", piece = "bk_under.wall_door", x = -232, y = 0, z = -150, f = 90 },
  },
}
