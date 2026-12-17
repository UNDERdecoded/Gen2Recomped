-- COLOSSEUM+ LEGENDS room "plus:lq03_depot": IRONHOLLOW RAIL DEPOT (COLOSSEUM_PLUS.md 9 #10, LQ03 "The Kiln Car",
-- chapter I7). Round 1 built a walkable foundation (a flat plate with a few pieces); ROUND 4 makes it the quest's place,
-- AT NIGHT (the kiln car rolls out before dawn):
--   * a rail yard sunk in a hollow of Pyrite's red rock (polish/PolishTerrain cliff faces with height): three tracks
--     across the yard (the Under subway's SLEEPERS by reference, `legends.track_ties`, under LegendLook's steel RAILS, on a
--     ballast bed - polish trails in Mt. Battle's grey dust), the Stand's container cars and its old steam LOCOMOTIVE,
--     the Under's blue SUBWAY TRAIN laid up on the middle road, crates, drums, oil stains, street lamps as point lights;
--   * OLD HENNICK by the yard gate (south); the SWITCH TOWER (the Under's girder tower) at the east end, held by a
--     Snagem SMUGGLER (Shadow ABSOL) - beyond him the SERVICE STAIR down to B4 (plus:lq03_b4);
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
    kind = "canyon", x0 = -240, z0 = -300, x1 = 240, z1 = 330,
    blocks = { { -240, 252, 240, 330 } },                 -- (behind the camera, not walked)
    dress = { floor = CONCRETE, wall = REDROCK, trim = REDROCK, plate = DECK },
    walls = {
      { -240, -92, 240, -84, 6 },                         -- the kiln yard's concrete curb (its slatted fence is props)
      { 120, -70, 240, -60, 5 },                          -- (the tower's footing, east)
    },
    polish = {
      faces = { inset = 5, peaks = 24, tint = { 150, 120, 112 }, minH = 10 }, scree = { n = 4, r = 8, h = 6 },
      surfaces = { ballast = DUST, stain = CONCRETE },
      trails = {
        { pts = { { -240, 120 }, { 240, 120 } }, w = 30, s = "ballast", tint = { 120, 108, 100 } },
        { pts = { { -240, 40 }, { 240, 40 } }, w = 30, s = "ballast", tint = { 120, 108, 100 } },
        { pts = { { -240, -36 }, { 240, -36 } }, w = 30, s = "ballast", tint = { 120, 108, 100 } },
        { pts = { { -240, -214 }, { 240, -214 } }, w = 30, s = "ballast", tint = { 110, 92, 84 } },
      },
      patches = {
        { x = -40, z = 170, r = 26, s = "stain", tint = { 96, 90, 86 } }, { x = 90, z = 80, r = 20, s = "stain", tint = { 92, 86, 82 } },
        { x = -150, z = 0, r = 24, s = "stain", tint = { 96, 90, 86 } }, { x = 170, z = -10, r = 22, s = "stain", tint = { 92, 86, 82 } },
        { x = 40, z = -180, r = 40, s = "stain", tint = { 70, 54, 48 } }, { x = -120, z = -150, r = 26, s = "stain", tint = { 90, 80, 76 } },
      },
    },
    clear = { 0.03, 0.035, 0.07 },
    -- NIGHT: a low blue moon, the yard lamps as warm point lights, the kiln car's red heat
    light = { amb = { 0.34, 0.35, 0.46 }, inf = { { 0.3, 0.85, 0.4, 0.36, 0.4, 0.56 } },
      pts = { { -110, 44, 176, 1.0, 0.82, 0.52 }, { 110, 44, 176, 1.0, 0.82, 0.52 }, { -40, 44, 0, 0.95, 0.8, 0.55 },
              { 150, 60, -20, 0.95, 0.85, 0.6 }, { 40, 20, -190, 1.0, 0.42, 0.18, k = { 1, 0.006, 0.0002 } }, { -150, 40, -150, 0.9, 0.7, 0.45 } } },
  },
  look = {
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
  doors = {
    { id = "depot_out", x = 0, y = 0, z = 240, r = 12, to = { room = "plus:road_r4", entry = 10 } }, -- ROAD r5's R4 door to_lq03_depot leads in
    { id = "to_b4", x = 206, y = 0, z = -2, r = 10, to = { room = "plus:lq03_b4", entry = 1 }, when = { flag = "lq03.beat_smuggler" } },
    { id = "kiln_down", x = -214, y = 0, z = -150, r = 10, to = { room = "plus:lq03_b4", entry = 2 } },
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
  props = {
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
    { id = "stair_box", piece = "under.metal_box", x = 206, y = 0, z = -10, f = 0, solid = false, scale = 2.2 },
    { id = "stair_light", piece = "lights.red_light_bar", x = 222, y = 14, z = -2, f = 270, solid = false },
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
    { id = "crates_3", piece = "under.crates_barrels", x = 100, y = 0, z = 0, f = 0 },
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
    { id = "kiln_crates", piece = "under.crate_stack", x = 196, y = 0, z = -170, f = 0 },
    { id = "kiln_drums", piece = "outskirt.drums_green_pair", x = -60, y = 0, z = -150, f = 0 },
    { id = "kiln_lamp", piece = "lights.street_lamp", x = -150, y = 0, z = -150, f = 0, solid = false },
    { id = "kiln_hut", piece = "bk_under.wall_door", x = -232, y = 0, z = -150, f = 90 },
  },
}
