-- COLOSSEUM+ assets round 2 (asset library) room "plus:saltwind_cove": SALTWIND COVE, a NEW fishing hamlet on Orre's
-- south coast (COLOSSEUM_PLUS.md section 9 #14; the cove of gym 7 / E5 later). A NEW layout (hm/HmGround "canyon":
-- open sky, the real clock's day / dusk / night light) ASSEMBLED in the ORRE LOOK: Phenac's sand and Pyrite's coastal
-- rock (M1_out / M2_out atlases, by reference), Agate's planks as the boardwalk, the SEA along the north shore (water
-- blocks Wes unless he SURFS), buildings of the PORT building kit (bk_gateon: the disc has no port town - Phenac
-- plaster, Agate planks, Pyrite steel) through the assembler, harbour props (original models: bollards, nets, boats,
-- buoys, fish crates, lamp posts) beside the disc's own crates, barrels and palms; people are disc characters.
-- Three interiors (south-open, 16.4a): the REST HOUSE (heal + save), the COVE STORE (a mart), a fisher family's house.
--
-- Round 2b (user feedback "the sea is inaccessible"): no walled box any more - the room's bounds run 1,100 u out to
-- sea (the edge lies under the horizon), the perimeter is only a sand lip, the coast is real terrain (original coastal cliffs east and west running
-- out into the bay as headlands, dune skirts rolling away to the south), and the SEA is one wide water disc that
-- runs past the bounds to the horizon. Walk to the waterline with a POKeMON that knows SURF (badge + move, hm/HmSurf):
-- the game asks SURF and Wes rides out; the pier is decor beside the moorings.
--
-- ROAD hook-ups (for the ROAD agent): entry 1 = the east road gate (arrival from the road, Wes faces west into the
-- hamlet); door `to_road` (east edge, x 224) is the way out - its `to` is a placeholder (Phenac) until the road
-- segment exists: point it at the road room's cove stop entry. SEA ROUTE: door `to_sea` at (0, 0, -540), r 18, out
-- on the open water due north of the boardwalk (reached only surfing) - point it at the sea route's first room;
-- entry 5 = (0, 0, -500) facing south, the way back in from the sea (the sea route's door here should carry
-- `surface = true` so Wes arrives riding).
return {
  kind = "room",
  outdoors = true,
  id = "plus:saltwind_cove",
  densityClass = "outdoor town", -- cpol2: SALTWIND COVE is a hamlet on the town map (rest house, store, homes, a gym) - its "canyon" ground is the coast's look, not wild country (as cinderstep / sq22_alleys / e6_camp; buildright/rules classOf)
  exitMarks = true, -- polish4: every building's interior gets its way out framed and lit (assets/Buildings -> polish/PolishExit)
  base = "M1_houseA_1F",
  title = "SALTWIND COVE",
  townMap = { near = "M2_out", at = { 200, 268 }, entry = 1, blurb = "mapmarks.saltwind_cove", visitedIf = { flag = "e5.asked" } }, -- mapmarks1: the world map's FLY / FAST TRAVEL marker (town/MapMarks: the disc's own place marker), off R2 east of Pyrite; lands at the road gate
  entries = { { 200, 0, 30, 270 }, { 200, 0, 30, 270 }, { 200, 0, 30, 270 }, { 200, 0, 30, 270 }, { 0, 0, -500, 0 } }, -- (2-4: set by the buildings' door.back; 5 = in from the sea)
  ground = {
    kind = "canyon", x0 = -620, z0 = -1300, x1 = 620, z1 = 290, wallH = 0.6, -- (round 2b: a sand lip, not a wall)
    -- the walkable hamlet is x -236..236, z up to 206: flat stops (0.6 u lips) keep Wes in while the sand runs on under the
    -- cliffs and dunes beyond them (so the coast stands on ground, not in the void)
    walls = { { -620, -150, -238, 290, 0.6 }, { 238, -150, 620, 290, 0.6 }, { -238, 208, 238, 290, 0.6 } },
    dress = {
      floor = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }, -- polish1: plain sand (was a tile-lined rect stretched x2)
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      trim = { room = "M1_out", mat = 1, px = { 770, 130, 124, 250 }, tile = 64 }, -- (round 2b: the lips' tops are sand)
      plate = { room = "M3_out", mat = 1, px = { 514, 458, 124, 308 }, tile = 24 },
    },
    -- the boardwalk along the shore, the square's planks
    plates = { { -120, -104, 80, -84, 1.2 } }, -- polish2: the boardwalk only by the jetty (was the whole shore: a ruler-straight line); the square is a raised deck (polish.relief)
    -- polish1: plain beach sand (the old floor rect carried Phenac's paving lines - a blocky grid), drifts of shingle,
    -- wet sand at the waterline, coarse grass round the houses, rocks on the shore (town/TownTerrain, by reference)
    polish = { -- polish1: soft ground patches only (the walls here are lips / built walls)
      -- polish3: the sea as ROAD's open-sea surface (polish/PolishSea: the disc's ripple, depth colour from this relief, swells,
      -- sky, shore foam) out past the room's edges - was the flat pool water ending at the room's edge
      sea = { water = { "sea" }, skirt = { { -26000, -26000, 26000, -1300 }, { -26000, -1300, -620, -100 }, { 620, -1300, 26000, -100 } }, far = true, pad = 2048, dt = 32 }, -- polish4: out to the horizon (the road's far plane and skirt reach)
      -- polish3: the PIER with depth - piles down into the water (the Under's plank timber, by reference) with a stringer under
      -- each edge and cross-braces near the waterline; the deck itself is the library pier (original2.pier)
      hall = {
        surfaces = { wood = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 3 } },
        boxes = {
          { 49.2, -12, -111.3, 51.8, 6.2, -108.7, "wood" },
          { 68.2, -12, -111.3, 70.8, 6.2, -108.7, "wood" },
          { 49.2, -12, -125.3, 51.8, 6.2, -122.7, "wood" },
          { 68.2, -12, -125.3, 70.8, 6.2, -122.7, "wood" },
          { 49.2, -12, -139.3, 51.8, 6.2, -136.7, "wood" },
          { 68.2, -12, -139.3, 70.8, 6.2, -136.7, "wood" },
          { 49.2, -12, -153.3, 51.8, 6.2, -150.7, "wood" },
          { 68.2, -12, -153.3, 70.8, 6.2, -150.7, "wood" },
          { 49.2, -12, -167.3, 51.8, 6.2, -164.7, "wood" },
          { 68.2, -12, -167.3, 70.8, 6.2, -164.7, "wood" },
          { 49.2, -12, -181.3, 51.8, 6.2, -178.7, "wood" },
          { 68.2, -12, -181.3, 70.8, 6.2, -178.7, "wood" },
          { 49.7, 1.6, -190, 51.3, 2.6, -106, "wood", tint = { 170, 150, 130 } },
          { 49.8, -1.4, -190, 51.2, -0.6, -106, "wood", tint = { 120, 108, 96 } },
          { 68.7, 1.6, -190, 70.3, 2.6, -106, "wood", tint = { 170, 150, 130 } },
          { 68.8, -1.4, -190, 70.2, -0.6, -106, "wood", tint = { 120, 108, 96 } },
          { 50.5, -1.2, -110.6, 69.5, -0.4, -109.4, "wood", tint = { 120, 108, 96 } },
          { 50.5, -1.2, -138.6, 69.5, -0.4, -137.4, "wood", tint = { 120, 108, 96 } },
          { 50.5, -1.2, -166.6, 69.5, -0.4, -165.4, "wood", tint = { 120, 108, 96 } },
        },
      },
      faces = false,
      -- polish2: RELIEF (polish/PolishRelief) - the beach falls into the bay along a wandering waterline (foam, wet sand),
      -- dunes behind the hamlet and beyond its lips, the plank square raised a step; baked shade
      relief = {
        seed = 37,
        noise = { amp = 0.8, scale = 70 },
        shore = { { water = "sea", band = 80, rise = 4.5, depth = 11, wav = 30, slope = 0.3 } },
        mounds = {
          { -210, 196, 46, 22, 7, 10 }, { 214, 200, 44, 20, 7, -10 }, { -60, 196, 30, 14, 4 }, { 62, 190, 26, 14, 3.6 },
          { -300, 60, 60, 120, 16 }, { 300, 70, 60, 120, 15 }, { 0, 262, 200, 26, 9 }, { -230, -30, 18, 40, 4 }, { 230, -40, 16, 40, 4 },
          { -90, 92, 24, 16, 4 }, { 60, 70, 22, 14, 3.5 },
        },
        plazas = { { -60, -8, 60, 60, 2.4, steps = 1, sw = 4, s = "deck", curb = "deck", tint = { 226, 220, 212 } } }, -- (polish2: from the store's front - a boardwalk against it, the door on the deck)
        shade = { k = 0.18 }, -- polish3: was 0.36 - the palms' baked shade read as brown leaf piles
        surfaces = {
          foam = { room = "M1_out", mat = 1, px = { 6, 6, 116, 116 }, tile = 24 },
          deck = { room = "M3_out", mat = 1, px = { 514, 458, 124, 308 }, tile = 24 },
        },
      },
      patches = {
        { x = -180, z = -70, r = 40, s = "sand", tint = { 176, 168, 150 } },
        { x = 150, z = -72, r = 44, s = "sand", tint = { 176, 168, 150 } },
        { x = -20, z = -66, r = 30, s = "sand", tint = { 186, 178, 160 } },
        { x = -70, z = 60, r = 30, s = "sand", tint = { 194, 182, 160 } }, -- polish2: damp sand (the gravel read as brown leaf piles)
        { x = 140, z = 90, r = 30, s = "sand", tint = { 194, 182, 160 } }, -- polish2: damp sand (the gravel read as brown leaf piles)
        { x = -210, z = 190, r = 30, s = "sand", tint = { 214, 200, 170 } },
        { x = 0, z = 170, r = 26, s = "sand", tint = { 214, 200, 170 } },
        { x = 210, z = 180, r = 30, s = "sand", tint = { 214, 200, 170 } },
        { x = -90, z = 160, r = 22, s = "sand", tint = { 214, 200, 170 } },
        { x = 70, z = 130, r = 22, s = "sand", tint = { 194, 182, 160 } }, -- polish2: damp sand (the gravel read as brown leaf piles)
        { x = 200, z = 0, r = 26, s = "sand", tint = { 194, 182, 160 } }, -- polish2: damp sand (the gravel read as brown leaf piles)
      }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
    },
    terrain = {
      surfaces = {
        gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 },
        sand = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 36 },
        grass = { room = "M3_out", mat = 1, px = { 0, 64, 256, 64 }, tile = 36 },
        rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 26 },
      },
      lumps = {
        { x = -226, z = -120, r = 10, h = 5, s = "rock" },
        { x = -200, z = -122, r = 7, h = 4, s = "rock" },
        { x = -120, z = -119, r = 6, h = 3, s = "rock" },
        { x = 130, z = -122, r = 6, h = 3, s = "rock" },
        { x = 196, z = -118, r = 8, h = 4, s = "rock" },
        { x = 226, z = -120, r = 11, h = 6, s = "rock" },
        { x = -236, z = -60, r = 9, h = 5, s = "rock" },
        { x = 236, z = -50, r = 10, h = 5, s = "rock" },
      },
    },
  },
  obstacles = {
    -- the SEA (north): one wide water arc beyond the beach (a gentle bay: the shore runs from z -100 in the middle to -145 at the sides; SURF crosses it)
    { id = "sea", kind = "water", x = 0, y = 0, z = -720, r = 620, wild = "towns2.cove_sea", rate = 0.04 },
    { id = "cove_sign", kind = "sign", x = 190, y = 0, z = 64, f = 0, look = "towns2.cove_sign", piece = "original3.village_sign" }, -- polish1: the disc's signpost -- polish2: the board-on-posts village sign (lib_village_sign)
  },
  buildings = {
    { id = "rest_house", style = "coast", kit = "shell_shop", x = -120, z = -30, f = 0, sign = { w = 30, h = 7, y = 20 }, -- polish2: the coast kit (whitewash / weathered planks), the store keeps the port kit
      door = { at = 0, to = { room = "plus:saltwind_pc", entry = 1 }, back = 2 },
      parts = { { piece = "original3.harbour_lamp", x = -30, z = 34 } }, -- (polish2: the harbour lamp)
      interior = { room = "plus:saltwind_pc", title = "REST HOUSE", w = 140, d = 100, dress = "pc",
        props = {
          { id = "desk", piece = "interiors.reception_desk", x = 0, y = 0, z = -22, f = 0 },
          { id = "screen", piece = "signage.screen_green", x = 40, y = 0, z = -46, f = 0 },
          { id = "bench", piece = "interiors.diner_booth", x = -50, y = 0, z = 10, f = 90 },
          { id = "plant", piece = "interiors.vase_green", x = 56, y = 0, z = 20, f = 0 },
        },
        npcs = { { id = "cove_nurse", char = 39, x = 0, y = 0, z = -36, f = 0, talk = "towns2.talk_cove_nurse", name = "towns2.nurse_name" } } } },
    { id = "cove_store", style = "gateon", kit = "shell_shop", x = 50, z = -30, f = 0, sign = { w = 30, h = 7, y = 20 },
      door = { at = 0, to = { room = "plus:saltwind_mart", entry = 1 }, back = 3 },
      parts = { { piece = "original2.fish_crates", x = 40, z = 30, f = 0 } },
      interior = { room = "plus:saltwind_mart", title = "COVE STORE", w = 140, d = 100, dress = "mart",
        props = {
          { id = "counter", piece = "interiors.diner_counter", x = 0, y = 0, z = -22, f = 0 },
          { id = "shelf_a", piece = "interiors.dish_shelf", x = -50, y = 0, z = -44, f = 0 },
          { id = "shelf_b", piece = "interiors.bottle_rack", x = 50, y = 0, z = -44, f = 0 },
          { id = "nets", piece = "original2.net_rack", x = -58, y = 0, z = 18, f = 90 },
        },
        npcs = { { id = "cove_clerk", char = 55, x = 0, y = 0, z = -34, f = 0, talk = "towns2.talk_cove_clerk", name = "towns2.clerk_name" } } } },
    { id = "fisher_house", style = "gateon", kit = "shell_lhouse", x = -180, z = 60, f = 15, -- interiors1: door to the camera (was x -186 z 70 f 90) -- polish4: turned +15 deg (door still toward the camera)
      door = { at = 0, to = { room = "plus:saltwind_house", entry = 1 }, back = 4 },
      parts = { { piece = "original2.rope_coil", x = 26, z = 30 } },
      interior = { room = "plus:saltwind_house", title = "FISHER'S HOUSE", w = 130, d = 96, dress = "home_wood",
        props = {
          { id = "table", piece = "interiors.table_stools", x = 0, y = 0, z = -10, f = 0 },
          { id = "bed", piece = "interiors.bed_teal", x = -46, y = 0, z = -30, f = 0 },
          { id = "stove", piece = "interiors.water_heater", x = 50, y = 0, z = -40, f = 0 },
          { id = "nets", piece = "original2.net_rack", x = 52, y = 0, z = 14, f = 270 },
        },
        npcs = { { id = "fisher_gran", char = 53, x = 14, y = 0, z = -26, f = 180, talk = "towns2.talk_fisher_gran", name = "towns2.gran_name" } } } },
    { id = "harbour_tower", style = "gateon", kit = "shell_tower", x = 165, z = -40, f = 0, door = false }, -- interiors1: square to the camera (was f 270)
    { id = "net_shed", style = "coast", kit = "shell_netloft", x = -20, z = 130, f = 340, door = false }, -- polish2: a net loft on stilts (the coast kit; was the port kit's hut) -- polish4: turned -20 deg
    { id = "cottage", style = "coast", kit = "shell_shack", x = 110, z = 120, f = 24, door = false }, -- polish2: a fisher's shack (was the port kit's two-storey house) -- polish4: turned +24 deg
    { id = "boat_shed", style = "coast", kit = "shell_boathouse", x = 180, z = 140, f = 345, door = false }, -- polish2: a boathouse on stilts (was a warehouse); interiors1: was f 270 -- polish4: turned -15 deg
    -- plus11: GYM 7's EXTERIOR, the SALTWIND ICE HOUSE (COLOSSEUM_PLUS.md 16.16): a port-kit hall on the hamlet's south-west
    -- sand, its lit entrance to the camera; opens after the credits with badge 6; the door leads to plus:gym7_ice
    { id = "gym7", style = "gateon", kit = "shell_hall", wing = false, x = -150, y = 0, z = 150, f = 0, w = 44, d = 28, floors = 2, windows = 2, -- plus11
      sign = { w = 30, h = 8, y = 34 }, -- plus11
      door = { at = 0, to = { room = "plus:gym7_ice", entry = 1 }, when = { any = { { all = { { credits = true }, { badges = 6 } } }, { flag = "hm.circuit_open" } } } }, -- plus11
      parts = { { piece = "original.gym_sign", x = -18, z = 24, f = 0 }, { piece = "original2.gym_emblem", x = 0, y = 50, z = 14.6, f = 0 }, -- plus11
        { piece = "original2.lamp_post", x = 24, z = 20 }, { piece = "original.badge_plinth", x = 14, z = 24, f = 0 } } }, -- plus11
  },
  props = {
    { id = "pe2_d1_1", piece = "original2.fish_crates", x = 20, y = 5, z = 60, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "original2.net_rack", x = 38, y = 5, z = 60, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "lights.barrel_lantern", x = 6, y = 5, z = 64, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    -- round 2b: the coast (original terrain pieces): cliffs east / west running into the bay, dune skirts to the south
    { id = "cliff_w1", piece = "original2.coast_cliff", x = -252, y = 0, z = 150, f = 90 },
    { id = "cliff_w2", piece = "original2.coast_cliff", x = -256, y = 0, z = 30, f = 90 },
    { id = "cliff_w3", piece = "original2.coast_cliff", x = -252, y = 0, z = -90, f = 90 },
    { id = "cliff_w4", piece = "original2.coast_cliff", x = -296, y = 0, z = -160, f = 80, scale = 0.9 }, -- kyogre16 (POSTGAME's build-right audit: it stood inside the bay's water disc, 0,-720 r 620): out to 633 u from its middle
    { id = "cliff_e1", piece = "original2.coast_cliff", x = 252, y = 0, z = 150, f = 270 },
    { id = "cliff_e2", piece = "original2.coast_cliff", x = 254, y = 0, z = -96, f = 270 },
    { id = "cliff_e3", piece = "original2.coast_cliff", x = 298, y = 0, z = -162, f = 280, scale = 0.9 }, -- kyogre16 (the same: 633 u out)
    { id = "dune_s1", piece = "original2.dune_skirt", x = -150, y = 0, z = 204, f = 180 },
    { id = "dune_s2", piece = "original2.dune_skirt", x = 50, y = 0, z = 204, f = 180 },
    { id = "dune_s3", piece = "original2.dune_skirt", x = 250, y = 0, z = 204, f = 180 },
    { id = "dune_road", piece = "original2.dune_skirt", x = 300, y = 0, z = 30, f = 270, scale = 0.6 },
    { id = "pier", piece = "original2.pier", x = 60, y = 0, z = -104, f = 180 },
    { id = "moored_boat", piece = "original2.rowboat", x = 84, y = 0, z = -150, f = 0, coll = "none" },
    { id = "boat_beached", piece = "original2.rowboat", x = -40, y = 0, z = -74, f = 0, scale = 0.9 },
    { id = "bollard_a", piece = "original2.bollard", x = 62, y = 1.2, z = -100, f = 0 },
    { id = "bollard_b", piece = "original2.bollard", x = 90, y = 1.2, z = -100, f = 0 },
    { id = "bollard_c", piece = "original2.bollard", x = -150, y = 1.2, z = -100, f = 0 },
    { id = "buoy_a", piece = "original2.buoy", x = 150, y = 0, z = -200, f = 0 },
    { id = "buoy_b", piece = "original2.buoy", x = -60, y = 0, z = -210, f = 0 },
    { id = "lamp_a", piece = "original3.harbour_lamp", x = -60, y = 0, z = -76, f = 0 }, -- polish2: the harbour lamp
    { id = "lamp_b", piece = "original3.harbour_lamp", x = 60, y = 0, z = 70, f = 0 }, -- polish2: the harbour lamp
    { id = "lamp_c", piece = "original3.harbour_lamp", x = 180, y = 0, z = 50, f = 0 }, -- polish2: the harbour lamp
    { id = "nets_a", piece = "original2.net_rack", x = 0, y = 0, z = -74, f = 0 },
    { id = "fish_a", piece = "original2.fish_crates", x = 30, y = 0, z = -72, f = 0 },
    { id = "rope_a", piece = "original2.rope_coil", x = 100, y = 0, z = -76, f = 0 },
    { id = "anchor", piece = "original2.anchor", x = -190, y = 0, z = -70, f = 0 },
    { id = "mailbox", piece = "original2.mailbox_post", x = 150, y = 0, z = 60, f = 0 },
    { id = "awning_store", piece = "original2.canvas_awning", x = 28, y = 0, z = -6, f = 0, scale = 0.8 }, -- cpdoor1: over the shop's window (was x 50, z 0: 12..16 u high right across the doorway)
    { id = "tank_tower", piece = "original2.roof_tank", x = 165, y = 88, z = -40, f = 0, scale = 0.8 },
    { id = "crates_a", piece = "pyrite.crate_pair", x = -100, y = 0, z = -74, f = 0 },
    { id = "barrels_a", piece = "pyrite.barrel_group", x = 140, y = 0, z = -74, f = 0 },
    { id = "palm_a", piece = "phenac.palm", x = -60, y = 0, z = 100, f = 0 },
    { id = "palm_b", piece = "original2.palm_short_v2", x = 30, y = 0, z = 120, f = 0 },
    { id = "palm_c", piece = "phenac.palm", x = 205, y = 0, z = -60, f = 0, scale = 0.85 },
    { id = "rocks_a", piece = "desert.rock_trio", x = -210, y = 0, z = -96, f = 0 },
    { id = "rocks_b", piece = "desert.boulder_a", x = 214, y = 0, z = -100, f = 0 },
    { id = "shrub_a", piece = "original.desert_shrub", x = -110, y = 0, z = 175, f = 0 },
    { id = "shrub_b", piece = "original.desert_shrub", x = 140, y = 0, z = 180, f = 0 },
    { id = "gate_l", piece = "original.road_gate_post", x = 218, y = 0, z = 10, f = 270 },
    { id = "gate_r", piece = "original.road_gate_post", x = 218, y = 0, z = 50, f = 270 },
    -- polish2: DENSITY - a bench on the deck, a barrel lantern by the boats, barnacled rocks, plants by the sheds
    { id = "p2_s1", piece = "original2.stone_bench", x = -40, y = 0, z = 56, f = 0 }, -- polish2
    { id = "p2_s2", piece = "lights.barrel_lantern", x = -84, y = 0, z = -86, f = 0 }, -- polish2
    { id = "p2_s3", piece = "original3.barnacle_rock", x = -120, y = 0, z = -116, f = 0, coll = "none" }, -- polish2
    { id = "p2_s4", piece = "original3.barnacle_rock", x = 172, y = 0, z = -112, f = 200, coll = "none" }, -- polish2
    { id = "p2_s5", piece = "mt_battle.bush_a", x = 14, y = 0, z = 142, f = 0 }, -- polish2
    { id = "p2_s6", piece = "mt_battle.fern_cluster_a", x = 142, y = 0, z = 112, f = 0, coll = "none" }, -- polish2
    { id = "p2_s7", piece = "original2.produce_crates", x = 98, y = 0, z = -14, f = 0 }, -- polish2
    { id = "p2_s8", piece = "outskirt.crate_weathered_a", x = -56, y = 0, z = -46, f = 10 }, -- polish2 -- townfit4: was -86,-16: it stood across the rest house's front; now in the gap behind
    { id = "p1_dg0", piece = "original3.dry_grass", x = -212, y = 0, z = 190, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg1", piece = "original3.dry_grass", x = -196, y = 0, z = 200, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg2", piece = "original3.dry_grass", x = 206, y = 0, z = 185, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg3", piece = "original3.dry_grass", x = 222, y = 0, z = 170, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg4", piece = "original3.dry_grass", x = 4, y = 0, z = 176, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg5", piece = "original3.dry_grass", x = -92, y = 0, z = 166, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg6", piece = "original3.dry_grass", x = -226, y = 0, z = -40, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg7", piece = "original3.dry_grass", x = 228, y = 0, z = -30, f = 0, coll = "none" }, -- polish1: dune grass
    { id = "p1_dg8", piece = "original3.dry_grass", x = 70, y = 0, z = 140, f = 0, coll = "none" }, -- polish1: dune grass
  },
  npcs = {
    { id = "old_fisher", char = 14, x = 76, y = 1.2, z = -94, f = 0, talk = "towns2.talk_old_fisher", name = "towns2.fisher_name" },
    { id = "sq47_della", char = 25, x = -40, y = 0, z = -90, f = 0, talk = "sq47.talk_della", name = "sq47.della_name", when = { flag = "e2.asked" } }, -- postgame2: SQ47 Cove Nets (quests/sq47.lua)
    { id = "dock_worker", char = 43, x = 16, y = 0, z = -90, f = 180, --[[ polishE: was in the net rack (10, -70) ]] talk = "towns2.talk_dock_worker", name = "towns2.worker_name" },
    { id = "cove_boy", char = 48, x = -20, y = 0, z = 40, f = 20, talk = "towns2.talk_cove_boy", name = "towns2.kid_name" },
    { id = "cove_lady", char = 25, x = 120, y = 0, z = 80, f = 340, talk = "towns2.talk_cove_lady", name = "towns2.lady_name" },
    -- plus11: HM07 "The Sunken Net" (16.16): CORA the diver on the boardwalk, the NET THIEF by the boats (after the credits)
    { id = "cora", char = 98, x = -12, y = 0, z = -34, f = 0, --[[ polishE: was inside the harbour lamp / fish crates (-60, -76) ]] talk = "hm_dive.talk_cora", name = "hm_dive.cora_name", when = { credits = true } }, -- plus11
    { id = "net_thief", char = 92, x = -170, y = 0, z = -70, f = 90, trainer = "hm_dive.thief", sight = 50, name = "hm_dive.thief_name", when = { flag = "hm_dive.asked" } }, -- plus11
    { id = "e5_wade", char = 43, x = 150, y = 0, z = -6, f = 200, --[[ polishE: was inside the harbour tower (150, -40); now at its door side ]] talk = "e5.talk_wade", name = "e5.wade_name", when = { all = { { credits = true }, { flag = "e4.done" } } } }, -- kyogre6: E5 SALTWIND's harbourmaster
    { id = "e5_skate", char = 27, x = 110, y = 0, z = -76, f = 0, talk = "e5.raid", name = "e5.skate_name", when = { all = { { flag = "e5.asked" }, { flag = "e5.skate_gone", is = false } } } }, -- kyogre6: E5's raider at the jetty
  },
  triggers = { -- plus11: Cora's three net pieces
    { id = "net1", x = 150, y = 0, z = -70, w = 16, d = 12, script = "hm_dive.net1", when = { flag = "hm_dive.asked" } },
    { id = "net2", x = -90, y = 0, z = 100, w = 16, d = 12, script = "hm_dive.net2", when = { flag = "hm_dive.asked" } },
    { id = "net3", x = 60, y = 0, z = 180, w = 16, d = 12, script = "hm_dive.net3", when = { flag = "hm_dive.asked" } },
    { id = "e5_raid", x = 100, y = 0, z = -58, w = 30, d = 12, script = "e5.raid", when = { all = { { flag = "e5.asked" }, { flag = "e5.raid", is = false } } } }, -- kyogre6: E5 - the raid at the jetty
  },
  doors = {
    -- the SEA ROUTE (round 2b): out on the open water, reached surfing (ROAD agent: point it at the sea route)
    { id = "to_sea", x = 0, y = 0, z = -540, r = 18, to = { room = "plus:sea_s1", entry = 3 }, surface = true }, -- road2: the SEA ROUTE (arrive surfing)
    -- the road gate (ROAD agent: point this at the road room's cove stop)
    { id = "to_road", x = 224, y = 0, z = 30, r = 10, to = { room = "plus:road_r2", entry = 5 } }, -- road1: R2's SALTWIND COVE TRACK
  },
}
