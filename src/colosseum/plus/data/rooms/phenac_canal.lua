-- COLOSSEUM+ assets round 2 (asset library) room "plus:phenac_canal": the CANAL TERRACE, a NEW district of Phenac City
-- beyond a new gate at the foot of the east terrace (overlays/M1_out_assets2.lua). A NEW layout (hm/HmGround "canyon": open
-- sky, the real clock's light) ASSEMBLED in the ORRE LOOK: the floor is Phenac's own sandstone paving and the district
-- wall its glyph-band plaster (sub-textures of M1_out's atlas, by reference), the buildings come from the Phenac
-- BUILDING KIT (assets/catalog/bk_phenac.lua: original shapes in the city's own textures) through the building
-- assembler (assets/Buildings: `buildings` -> props, doors and their south-open interiors), the planters, palms and
-- fountain are the city's own pieces (asset library), the people disc characters (D-G7). Two enterable interiors:
-- the canal-side house (a family) and the CANAL GOODS shop (a mart).
return {
  kind = "room",
  outdoors = true,
  id = "plus:phenac_canal",
  exitMarks = true, -- polish4: every building's interior gets its way out framed and lit (assets/Buildings -> polish/PolishExit)
  base = "M1_houseA_1F",
  title = "CANAL TERRACE",
  entries = { { 0, 0, 168, 180 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -170, z0 = -185, x1 = 170, z1 = 262, wallH = 56, -- polish1: z1 200 -> 262 (the camera stood inside the south wall at the way in)
    southH = 1, -- polish7 (user 2026-12-18: a giant flat wall filled the lower third zoomed out): the camera-side wall is a low parapet
    dress = {
      floor = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 48 },
      wall = { room = "M1_out", mat = 1, px = { 0, 384, 192, 200 }, tile = 48 },
      band = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 48, h = 8 },
      trim = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 40 },
      plate = { room = "M1_out", mat = 1, px = { 193, 128, 253, 128 }, tile = 40 },
    },
    -- the cobbled plaza round the basins, a raised walk along the north
    plates = { { -72, -84, 72, 66, 0.5 } }, -- polish2: the north walk is a raised terrace with stepped curbs now (polish.relief)
    walls = { { -170, 204, -16, 212, 4 }, { 16, 204, 170, 212, 4 } }, -- polish1: a low sandstone parapet on the camera side (the way out open)
    -- polish1: cobbled walks to the doors, sand drifts by the walls (town/TownTerrain, Phenac's own atlas by reference)
    polish = { -- polish1: soft ground patches only (the walls here are lips / built walls)
      faces = false,
      -- polish2: RELIEF (polish/PolishRelief) - the houses stand on a RAISED TERRACE along the north (Phenac's stepped
      -- sandstone curbs, two risers), sand drifting up against the parapets, a gentle roll; baked shade
      relief = {
        seed = 51,
        noise = { amp = 0.7, scale = 60 },
        plazas = { { -166, -183, 166, -90, 5, steps = 2, sw = 5, s = "paving", curb = "curb", tint = { 236, 230, 220 } } },
        mounds = { { -142, 168, 32, 26, 4 }, { 142, 176, 32, 24, 4.5 }, { -154, 96, 18, 34, 3 }, { 154, 92, 18, 30, 3 }, { -60, 196, 26, 12, 2.4 }, { 70, 198, 24, 12, 2.6 } },
        shade = { k = 0.34 },
        surfaces = {
          paving = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 48 },
          curb = { room = "M1_out", mat = 1, px = { 196, 432, 250, 124 }, tile = 26 },
        },
      },
      patches = {
        { x = -150, z = 150, r = 30, s = "sand" }, { x = 150, z = 170, r = 32, s = "sand" }, { x = -150, z = -60, r = 24, s = "sand" },
        { x = 155, z = -70, r = 22, s = "sand" }, { x = -60, z = 180, r = 22, s = "sand" }, { x = 70, z = 190, r = 20, s = "sand" },
      }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
      -- polish3: THE CANAL - a raised water channel at the terrace's foot (Phenac's stone troughs): sandstone curbs on both
      -- banks, fed from the north basin, two stone bridges where the walks cross to the doors (low parapets), bollard posts
      -- at the bridge ends; the water is the canal obstacle below (the disc's pool water, by reference; it blocks Wes)
      hall = {
        surfaces = { stone = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 24 }, cap = { room = "M1_out", mat = 1, px = { 193, 0, 333, 33 }, tile = 40 },
          rim = { room = "M1_out", mat = 1, px = { 196, 432, 250, 124 }, tile = 26 }, bed = { room = "M1_out", mat = 1, px = { 193, 256, 253, 160 }, tile = 40 } }, -- polish7
        -- polish7 (user 2026-12-18: "the POOL of water to the NORTH is GLITCHY" - its flat water disc lay at the paving's height,
        -- half hidden by the canal curbs and flickering against the cobbles): THE NORTH BASIN is a real basin now, centred on
        -- the canal (it feeds both arms): a sandstone curb ring with the glyph-band coping, a pale stone bed, and the disc's
        -- own animated pool water (basin_n, y 1.2: the water at 2.0) sunk 2.6 u below the coping; the canal curbs run into it
        floor = {
          medallions = {
            { x = 0, z = -58, r = 22, s = "bed", y = 1.64, tint = { 128, 178, 204 } },
            { x = 0, z = -58, r = 22, disc = false, y = 0, ring = { w = 4, h = 4.0, s = "rim", inner = true, y0 = -0.3, tint = { 232, 222, 204 } } },
            { x = 0, z = -58, r = 21.6, disc = false, y = 4.0, ring = { w = 4.9, h = 0.6, s = "cap", inner = true, y0 = 3.84 } },
            -- polish7: the FOUNTAIN's raised surround - the piece's pool water runs on under the disc plaza's cobbles (sunk
            -- there); here it lay over the low paving as a glittering ring past the pool: a cobbled surround at the disc's
            -- plaza height with a sandstone kerb covers it, the pool sunk inside as in Phenac's own plaza
            { x = 0, z = 30, r = 22.5, disc = false, y = 0.16, ring = { w = 9, h = 1.9, s = "cobble", inner = true, y0 = 0.3, tint = { 236, 228, 216 } } },
            { x = 0, z = 30, r = 31.3, disc = false, y = 0.16, ring = { w = 1.8, h = 2.3, s = "rim", y0 = 0.2, tint = { 236, 226, 208 } } },
          },
        },
        -- polish7: the desert sand below the south parapet (no void past the low wall), fading into the haze
        apron = { depth = 420, s = "sand", y = -16, tint = { 222, 198, 158 }, hold = 0.55 },
        boxes = {
          -- the banks' curbs (west and east of the basin), broken at the bridges
          { -170, 0, -71, -115, 3.2, -66, "stone" }, { -95, 0, -71, -22.5, 3.2, -66, "stone" }, { 22.5, 0, -71, 95, 3.2, -66, "stone" }, { 115, 0, -71, 170, 3.2, -66, "stone" },
          { -170, 0, -54, -115, 3.2, -49, "stone" }, { -95, 0, -54, -22.5, 3.2, -49, "stone" }, { 22.5, 0, -54, 95, 3.2, -49, "stone" }, { 115, 0, -54, 170, 3.2, -49, "stone" },
          -- coping strips on the curbs (the blue glyph band)
          { -170, 3.2, -70.4, -115, 3.8, -66.6, "cap" }, { -95, 3.2, -70.4, -22.5, 3.8, -66.6, "cap" }, { 22.5, 3.2, -70.4, 95, 3.8, -66.6, "cap" }, { 115, 3.2, -70.4, 170, 3.8, -66.6, "cap" },
          { -170, 3.2, -53.4, -115, 3.8, -49.6, "cap" }, { -95, 3.2, -53.4, -22.5, 3.8, -49.6, "cap" }, { 22.5, 3.2, -53.4, 95, 3.8, -49.6, "cap" }, { 115, 3.2, -53.4, 170, 3.8, -49.6, "cap" },
          -- the bridges: a stone deck over the water, low parapets along both sides
          { -115, 0.9, -72, -95, 1.4, -48, "stone" }, { 95, 0.9, -72, 115, 1.4, -48, "stone" },
          { -116.5, 0.9, -72, -114, 4.6, -48, "stone" }, { -96, 0.9, -72, -93.5, 4.6, -48, "stone" },
          { 93.5, 0.9, -72, 96, 4.6, -48, "stone" }, { 114, 0.9, -72, 116.5, 4.6, -48, "stone" },
          -- the canal's bed seen through the water (darker stone)
          { -170, -0.2, -66, -22.5, 0.1, -54, "bed", tint = { 112, 160, 186 } }, { 22.5, -0.2, -66, 170, 0.1, -54, "bed", tint = { 112, 160, 186 } }, -- polish7: to the basin's curb; the basin's pale tiled bed (one water look: was dark stone)
          -- polish7: THE SOUTH PARAPET (the user's zoomed-out view: a 56 u slab of wall filled the lower third) - the wall is the
          -- terrace's edge now (ground.southH 1) with a low sandstone parapet along its outer side, a coping, posts in the city's rhythm, and below it the terrace's
          -- retaining face dropping to the desert sand (the apron below)
          { -194, 0, 279, 194, 7, 286, "stone" },
          { -194, 7, 278.4, 194, 8.2, 286.8, "rim", tint = { 236, 226, 208 } },
          { -194, -16, 285.6, 194, 0.2, 287.2, "wall", tint = { 214, 204, 188 } },
          { -194, -16, 287.2, 194, -13.6, 290, "stone", tint = { 200, 186, 160 } },
        },
        posts = {
          -- polish7: the south parapet's posts (stone piers with the glyph-band cap), clear of the way in at x 0
          { x = -168, z = 282.5, w = 6, h = 13, s = "stone", cap = "cap" }, { x = -120, z = 282.5, w = 6, h = 13, s = "stone", cap = "cap" },
          { x = -72, z = 282.5, w = 6, h = 13, s = "stone", cap = "cap" }, { x = -24, z = 282.5, w = 6, h = 13, s = "stone", cap = "cap" },
          { x = 24, z = 282.5, w = 6, h = 13, s = "stone", cap = "cap" }, { x = 72, z = 282.5, w = 6, h = 13, s = "stone", cap = "cap" },
          { x = 120, z = 282.5, w = 6, h = 13, s = "stone", cap = "cap" }, { x = 168, z = 282.5, w = 6, h = 13, s = "stone", cap = "cap" },
          { x = -117, z = -74, w = 3, h = 7, s = "stone", cap = "cap" }, { x = -93, z = -74, w = 3, h = 7, s = "stone", cap = "cap" },
          { x = -117, z = -46, w = 3, h = 7, s = "stone", cap = "cap" }, { x = -93, z = -46, w = 3, h = 7, s = "stone", cap = "cap" },
          { x = 93, z = -74, w = 3, h = 7, s = "stone", cap = "cap" }, { x = 117, z = -74, w = 3, h = 7, s = "stone", cap = "cap" },
          { x = 93, z = -46, w = 3, h = 7, s = "stone", cap = "cap" }, { x = 117, z = -46, w = 3, h = 7, s = "stone", cap = "cap" },
        },
      },
    },
    terrain = {
      surfaces = {
        cobble = { room = "M1_out", mat = 1, px = { 196, 132, 250, 120 }, tile = 30 },
        sand = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 34 },
      },
      paths = {
        { pts = { { 0, 214 }, { 0, 70 } }, w = 22, s = "cobble" },
        { pts = { { -72, -40 }, { -105, -60 }, { -105, -92 } }, w = 16, s = "cobble" },
        { pts = { { 72, -40 }, { 100, -60 }, { 100, -92 } }, w = 16, s = "cobble" },
      },
    },
  },
  obstacles = {
    -- the two canal basins (water blocks Wes unless he SURFS)
    { id = "basin_n", kind = "water", x = 0, y = 1.2, z = -58, r = 22 }, -- polish7: was z -45 r 28 at y 0 (a flat disc half under the canal curbs); the basin's water now (ground.polish.hall.floor)
    { id = "basin_s", kind = "water", x = 0, y = 0, z = 30, r = 24, model = false }, -- polish7: the fountain piece draws its own pool (the flat disc flickered over it)
    -- polish3: THE CANAL's water (the disc's pool water, by reference): blocks Wes everywhere but the two bridges
    { id = "canal_w", kind = "tide", x = -96.25, y = 0, z = -60, x0 = -170, z0 = -66, x1 = -22.5, z1 = -54, levels = { 1.0 }, level = 1, -- polish7: inner ends 27 -> 22.5 (into the basin's curb)
      wade = { { -170, -71, -117, -49, above = 0 }, { -93, -71, -22.5, -49, above = 0 } } },
    { id = "canal_e", kind = "tide", x = 96.25, y = 0, z = -60, x0 = 22.5, z0 = -66, x1 = 170, z1 = -54, levels = { 1.0 }, level = 1,
      wade = { { 22.5, -71, 93, -49, above = 0 }, { 117, -71, 170, -49, above = 0 } } },
    { id = "terrace_sign", kind = "sign", x = 30, y = 0, z = 165, f = 0, look = "towns2.canal_sign", piece = "original3.village_sign" }, -- polish1: the disc's signpost -- polish2: the board-on-posts village sign (lib_village_sign)
  },
  buildings = {
    { id = "canal_house", style = "phenac", kit = "shell_house2", x = -105, z = -118, f = 0, windows = 2,
      door = { stepIn = true, at = 0, to = { room = "plus:phenac_canal_house", entry = 1 }, back = 2 },
      parts = { { piece = "phenac.planter_round", x = 24, z = 32, scale = 0.6 }, { piece = "bk_phenac.balcony", x = 0, z = 24, kit = { w = 26, d = 8, y = 28 } } },
      interior = { room = "plus:phenac_canal_house", title = "CANAL HOUSE", w = 140, d = 100, dress = "home_phenac",
        props = {
          { id = "bed", piece = "interiors.bed_teal", x = -48, y = 0, z = -30, f = 0 },
          { id = "table", piece = "interiors.low_table_rug", x = 10, y = 0, z = 0, f = 0 },
          { id = "shelf", piece = "interiors.tv_bookcase", x = 40, y = 0, z = -44, f = 0 },
          { id = "vase", piece = "interiors.vase_green", x = 60, y = 0, z = -40, f = 0 },
          { id = "dresser", piece = "interiors.dresser", x = -10, y = 0, z = -44, f = 0 },
        },
        npcs = { { id = "canal_mother", char = 13, x = 20, y = 0, z = -10, f = 180, talk = "towns2.talk_canal_mother", name = "towns2.canal_mother_name" } } } },
    { id = "canal_shop", style = "phenac", kit = "shell_shop", x = 100, z = -118, f = 0,
      door = { stepIn = true, at = 0, to = { room = "plus:phenac_canal_shop", entry = 1 }, back = 3 },
      parts = { { piece = "phenac.palm_planter", x = -44, z = 30, scale = 0.8 } },
      interior = { room = "plus:phenac_canal_shop", title = "CANAL GOODS", w = 140, d = 100, dress = "mart",
        props = {
          { id = "counter", piece = "interiors.reception_desk", x = 0, y = 0, z = -20, f = 0 },
          { id = "shelf_a", piece = "interiors.bottle_shelf", x = -50, y = 0, z = -44, f = 0 },
          { id = "shelf_b", piece = "interiors.bottle_shelf", x = 50, y = 0, z = -44, f = 0 },
          { id = "crates", piece = "interiors.crate_stack_small", x = -56, y = 0, z = 20, f = 0 },
        },
        npcs = { { id = "canal_clerk", char = 55, x = 0, y = 0, z = -34, f = 0, talk = "towns2.talk_canal_clerk", name = "towns2.clerk_name" } } } },
    { id = "canal_tower", style = "phenac", kit = "shell_tower", x = -140, z = 40, f = 15, door = false }, -- interiors1: square to the camera (was f 90) -- polish4: turned +15 deg
    { id = "canal_villa", style = "phenac", kit = "shell_lhouse", x = 128, z = 20, f = 340, door = false, -- interiors1: was x 140 f 270 (side to the camera) -- polish4: turned -20 deg
      chimney = { 12, -10 } },
    { id = "water_house", style = "phenac", kit = "shell_hut", x = 0, z = -150, f = 0, door = false, w = 56, d = 30 },
  },
  props = {
    { id = "fountain", piece = "phenac.fountain", x = 0, y = 0, z = 30, f = 0, scale = 0.7, coll = "none" },
    { id = "palm_a", piece = "phenac.palm", x = -64, y = 0, z = 104, f = 0 },
    { id = "palm_b", piece = "phenac.palm", x = 66, y = 0, z = 108, f = 0, scale = 0.9 },
    { id = "planter_a", piece = "phenac.palm_planter", x = -58, y = 0, z = -34, f = 0, scale = 0.8 }, -- polish6: palms in the basin planters (user: the canal terrace was missing its palms) -- polish7: z -40 -> -34 (a walk between it and the canal curb)
    { id = "planter_b", piece = "phenac.palm_planter", x = 58, y = 0, z = -34, f = 0, scale = 0.8 }, -- polish6: palms in the basin planters (user: the canal terrace was missing its palms) -- polish7: z -40 -> -34 (a walk between it and the canal curb)
    { id = "wall_a", piece = "phenac.wall_block", x = -110, y = 0, z = 140, f = 0 },
    { id = "wall_b", piece = "phenac.wall_block", x = 110, y = 0, z = 140, f = 0 },
    { id = "lamp_a", piece = "lights.glass_lamp", x = -34, y = 0, z = 86, f = 0 },
    { id = "lamp_b", piece = "lights.glass_lamp", x = 34, y = 0, z = 86, f = 0 },
    { id = "stairs", piece = "phenac.stairs", x = 150, y = 0, z = -150, f = 0, scale = 0.6 },
    { id = "bench_a", piece = "original2.stone_bench", x = -40, y = 0, z = 50, f = 0 },
    { id = "bench_b", piece = "original2.stone_bench", x = 40, y = 0, z = 50, f = 0 },
    -- polish7: the terrace's south walk dressed (the user's zoomed-out view: a bare strip before the parapet) - palms in
    -- the city's planters, the glass lamps at the parapet, benches looking north over the plaza
    { id = "p7_palm_w", piece = "phenac.palm_planter", x = -76, y = 0, z = 236, f = 0, scale = 0.8 },
    { id = "p7_palm_e", piece = "phenac.palm_planter", x = 76, y = 0, z = 236, f = 0, scale = 0.8 },
    { id = "p7_lamp_w", piece = "lights.glass_lamp", x = -52, y = 0, z = 268, f = 0 },
    { id = "p7_lamp_e", piece = "lights.glass_lamp", x = 52, y = 0, z = 268, f = 0 },
    { id = "p7_bench_w", piece = "original2.stone_bench", x = -38, y = 0, z = 252, f = 0 },
    { id = "p7_palm_w2", piece = "phenac.palm_planter", x = -136, y = 0, z = 240, f = 0, scale = 0.8 },
    { id = "p7_palm_e2", piece = "phenac.palm_planter", x = 136, y = 0, z = 240, f = 0, scale = 0.8 },
    { id = "p7_bench_e", piece = "original2.stone_bench", x = 38, y = 0, z = 252, f = 0 },
  },
  npcs = {
    { id = "canal_keeper", char = 11, x = 40, y = 0, z = -46, f = 0, talk = "towns2.talk_canal_keeper", name = "towns2.canal_keeper_name" },
    { id = "canal_girl", char = 49, x = -54, y = 0, z = 64, f = 30, talk = "towns2.talk_canal_girl", name = "towns2.girl_name" },
    { id = "canal_scholar", char = 27, x = -100, y = 0, z = -30, f = 0, talk = "towns2.talk_canal_scholar", name = "towns2.scholar_name" },
  },
  doors = {
    -- back through the gate into Phenac's west terrace
    { id = "to_phenac", x = 0, y = 0, z = 194, r = 10, to = { room = "M1_out", entry = 1, building = "canal_gate", at = { 80, 87, 0 } } }, -- townfit3: follows the gate (was 90,94)
  },
}
