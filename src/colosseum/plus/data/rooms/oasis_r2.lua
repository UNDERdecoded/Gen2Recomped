-- COLOSSEUM+ round 8 room "plus:oasis_r2": the WASH-BEND OASIS off road R2 (COLOSSEUM_PLUS.md 15.13, the
-- first oasis). A NEW layout (original floor plan, hm/HmGround "canyon": the open sky and the real-clock
-- light) ASSEMBLED in the ORRE LOOK from the game's assets BY REFERENCE: the floor is Pyrite's own packed
-- dirt and the basin walls Pyrite's canyon rock (sub-textures of M2_out's atlas, hm/HmDress), the pool wears
-- Phenac's water surface (M1_out's ripple material, hm/HmModels.WATER_SKIN), the camper is a disc character.
-- A calm pool (SURF, its own water table), a darker-blue deep patch (DIVE -> plus:oasis_r2_deep), a shore
-- zone (grass / water species by day, owls and spiders at night), a rest spot (heal + save, like a camp).
-- Reached on foot from R2's road (the `wash_oasis` stop, about 720 u off the road) - never by bike.
return {
  kind = "room",
  outdoors = true, -- round 8: FLY works here (open sky)
  id = "plus:oasis_r2",
  base = "M1_houseA_1F",
  title = "WASH-BEND OASIS",
  entries = { { 0, 0, 250, 180 }, { -30, 0, 0, 180 }, { 50, 0, 60, 180 } }, -- 2 / 3: on the deep patches (back up from below, riding)
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "canyon", x0 = -220, z0 = -220, x1 = 220, z1 = 340, -- polish1: z1 280 -> 340 (the camera stood inside the south wall at the way in)
    wallH = 60,
    dress = {
      floor = { room = "M2_out", mat = 7, px = { 532, 498, 244, 96 }, tile = 64 }, -- polish1: without the rect's stripe band
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      plate = { room = "M1_out", mat = 1, px = { 196, 132, 250, 120 }, tile = 30 }, -- polish1: Phenac's cobbles (the camp's paved ledge)
    },
    walls = {
      -- the basin's broken rim: rock outcrops (the wash bend's banks)
      { -220, -40, -170, 30, 40 }, { 170, -120, 220, -20, 46 }, { -60, -220, 40, -190, 52 },
      { -220, 286, -18, 294, 3 }, { 18, 286, 220, 294, 3 }, -- polish1: a low rock curb on the camera side (the path's gap open)
    },
    -- the rest spot (a flat stone ledge by the shore) and a sandy beach
    plates = {}, -- polish1: the sandy beach is a ground patch now (terrain); polish2: the camp ledge is a raised plaza (polish.relief)
    -- polish1: the basin's flat walls -> Pyrite-rock skins with a broken top line; a trail from the road; a green
    -- ring round the pool, sand and gravel patches, rim stones, curb rocks (polish/PolishTerrain + town/TownTerrain)
    polish = {
      edge = { h = 3, s = "wall", cap = false, face = "wall", drop = 12, apron = { s = "floor", tint = { 226, 202, 162 }, hold = 0.6 } }, -- polish8 (sweep: the 58 u south wall filled the frame): the dunes run on past a low rock lip (polish/PolishEdge)
      patches = {
        { x = -20, z = 132, r = 34, s = "sand" }, { x = -120, z = 196, r = 40, s = "sand" }, { x = 76, z = 118, r = 26, s = "sand" },
        { x = -132, z = 70, r = 30, s = "grass", tint = { 196, 208, 176 } }, { x = -138, z = -6, r = 28, s = "dark", tint = { 196, 208, 176 } }, { x = -116, z = -82, r = 30, s = "grass", tint = { 196, 208, 176 } },
        { x = -40, z = -114, r = 30, s = "dark", tint = { 196, 208, 176 } }, { x = 40, z = -102, r = 28, s = "grass", tint = { 196, 208, 176 } }, { x = 96, z = -40, r = 30, s = "dark", tint = { 196, 208, 176 } },
        { x = 100, z = 40, r = 26, s = "grass", tint = { 196, 208, 176 } }, { x = 70, z = 108, r = 20, s = "dark", tint = { 196, 208, 176 } }, { x = -92, z = 118, r = 26, s = "grass", tint = { 196, 208, 176 } },
        { x = 150, z = -150, r = 34, s = "gravel", tint = { 200, 184, 166 } }, { x = -170, z = -150, r = 30, s = "gravel", tint = { 200, 184, 166 } }, { x = 180, z = 90, r = 28, s = "gravel", tint = { 200, 184, 166 } },
        { x = -180, z = 110, r = 22, s = "gravel", tint = { 200, 184, 166 } }, { x = 150, z = 250, r = 30, s = "gravel", tint = { 200, 184, 166 } }, { x = -60, z = 250, r = 26, s = "gravel", tint = { 200, 184, 166 } },
      }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
      faces = { inset = 4, peaks = 34, tint = { 220, 206, 194 } },
      scree = { n = 2.6, r = 8, h = 6 },
      -- polish2: RELIEF (polish/PolishRelief) - DUNES round the basin, the pool's banks sloping into a dark bed along a
      -- wandering waterline with foam, the camp's cobbled ledge raised on a stepped curb; baked shade
      relief = {
        seed = 71,
        noise = { amp = 1.2, scale = 60 },
        trails = 1.2,
        shore = { { water = "oasis_pool", band = 40, rise = 2.5, depth = 12, wav = 10, slope = 0.42, foamW = 4 } },
        mounds = {
          { -170, 220, 40, 30, 12, 20 }, { 160, 250, 46, 30, 10, -25 }, { -60, 250, 30, 18, 5 }, { -180, 150, 26, 40, 8 },
          { 180, 20, 26, 40, 9 }, { -160, -150, 40, 40, 11 }, { 130, -160, 40, 34, 10 }, { 60, 200, 24, 16, 4 },
          { -120, 260, 26, 16, 6 },
        },
        plazas = { { 122, 142, 178, 198, 3, steps = 1, sw = 5, s = "cobble", curb = "curb", tint = { 232, 226, 216 } } },
        flat = { { 150, -150, 16 } },
        shade = { k = 0.36 },
        surfaces = {
          foam = { room = "M1_out", mat = 1, px = { 6, 6, 116, 116 }, tile = 24 },
          cobble = { room = "M1_out", mat = 1, px = { 196, 132, 250, 120 }, tile = 30 },
          curb = { room = "M1_out", mat = 1, px = { 196, 432, 250, 124 }, tile = 26 },
        },
      },
      surfaces = { trail = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 20 } }, -- a pale sandy track (Agate's grassy path read wrong in the desert)
      trails = { { pts = { { 0, 300 }, { 4, 250 }, { 30, 205 }, { 90, 184 }, { 118, 172 } }, w = 15 }, { pts = { { 30, 205 }, { 0, 150 }, { -30, 128 } }, w = 12 } },
    },
    terrain = {
      surfaces = {
        grass = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 40 },
        dark = { room = "M3_out", mat = 1, px = { 0, 64, 256, 64 }, tile = 36 },
        sand = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 36 },
        gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 },
        rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 30 },
      },
      lumps = {
        { x = -118, z = 40, r = 6, h = 3, s = "rock" }, { x = -96, z = -48, r = 7, h = 4, s = "rock" }, { x = 70, z = -50, r = 6, h = 3, s = "rock" },
        { x = 82, z = 70, r = 5, h = 3, s = "rock" }, { x = -66, z = 102, r = 5, h = 2.5, s = "rock" }, { x = 10, z = -84, r = 6, h = 3, s = "rock" },
        { x = -200, z = 290, r = 14, h = 7, s = "rock" }, { x = -130, z = 292, r = 12, h = 6, s = "rock" }, { x = -60, z = 290, r = 13, h = 6, s = "rock" },
        { x = 60, z = 290, r = 13, h = 6, s = "rock" }, { x = 130, z = 292, r = 12, h = 7, s = "rock" }, { x = 200, z = 290, r = 14, h = 6, s = "rock" },
      },
    },
  },
  obstacles = {
    -- the pool: SURF crosses it (its own table), the dark-blue middle is deep (DIVE)
    { id = "oasis_pool", kind = "water", x = -20, y = 0, z = 20, r = 96, wild = "oasis_r2.water", rate = 0.08 },
    { id = "oasis_deep", kind = "deep", x = -30, y = 0, z = 0, r = 26, to = { room = "plus:oasis_r2_deep", entry = 1 } },
    { id = "oasis_deep2", kind = "deep", x = 50, y = 0, z = 60, r = 18, to = { room = "plus:oasis_r2_deep", entry = 2 } },
    { id = "oasis_rock", kind = "crack", x = 150, y = 0, z = -150, f = 40, item = 13, n = 1 },
    { id = "oasis_sign", kind = "sign", x = 30, y = 0, z = 230, f = 0, look = "oasis_r2.sign", piece = "original3.village_sign" }, -- polish1: faces the camera (was 180), the disc's signpost -- polish2: the board-on-posts village sign (lib_village_sign)
  },
  npcs = {
    -- the oasis keeper (a disc character by reference, user decision D-G7): rest + save
    { id = "oasis_keeper", char = 18, x = 150, y = 1.2, z = 170, f = 270, talk = "oasis_r2.talk_keeper", name = "oasis_r2.keeper_name" },
  },
  zones = {
    -- the shore ring north of the pool (on foot)
    { id = "oasis_shore", x = -20, y = 0, z = 150, w = 150, d = 30, h = 40, table = "oasis_r2.shore", rate = 0.1 },
  },
  -- assets1: DRESSED from the asset library (assets/catalog: disc pieces cut at run time by reference -
  -- Phenac's palm, Snagem's desert rocks, Mt. Battle's greenery - and original models in the same style:
  -- reeds, shrubs, lily pads, a short palm, the keeper's camp)
  props = {
    { id = "palm_w", piece = "phenac.palm", x = -112, y = 0, z = 96, f = 20 },
    { id = "palm_ne", piece = "phenac.palm", x = 64, y = 0, z = 104, f = 140, scale = 0.85 },
    { id = "palm_sw", piece = "phenac.palm", x = -124, y = 0, z = -56, f = 250, scale = 1.15 },
    { id = "palm_se", piece = "phenac.palm", x = 76, y = 0, z = -64, f = 300, scale = 0.9 },
    { id = "palm_short_a", piece = "original2.palm_short_v2", x = -76, y = 0, z = 132, f = 60 }, -- assets2: the lighter short palm (round 1 note)
    { id = "palm_short_b", piece = "original2.palm_short_v2", x = 104, y = 0, z = 36, f = 200, scale = 1.15 }, -- assets2
    { id = "reeds_a", piece = "original.reeds", x = -116, y = 0, z = 24, f = 0 },
    { id = "reeds_b", piece = "original.reeds", x = -96, y = 0, z = 72, f = 90, scale = 1.2 },
    { id = "reeds_c", piece = "original.reeds", x = 64, y = 0, z = -16, f = 45 },
    { id = "reeds_d", piece = "original.reeds", x = 36, y = 0, z = 100, f = 160, scale = 0.9 },
    { id = "reeds_e", piece = "original.reeds", x = -60, y = 0, z = -68, f = 220 },
    { id = "lily_a", piece = "original.lily_pads", x = -64, y = 0, z = 52, f = 0 },
    { id = "lily_b", piece = "original.lily_pads", x = 20, y = 0, z = -28, f = 120, scale = 0.8 },
    { id = "bush_a", piece = "mt_battle.bush_b", x = -144, y = 0, z = 80, f = 0 },
    { id = "bush_b", piece = "mt_battle.bush_d", x = 120, y = 0, z = -8, f = 70 },
    { id = "fern_a", piece = "mt_battle.fern_cluster_a", x = 96, y = 0, z = 128, f = 30 },
    { id = "fern_b", piece = "mt_battle.fern_a", x = -128, y = 0, z = 36, f = 0, scale = 1.4 },
    { id = "shrub_a", piece = "original.desert_shrub", x = -160, y = 0, z = 204, f = 0 },
    { id = "shrub_b", piece = "original.desert_shrub", x = 92, y = 0, z = 236, f = 120, scale = 0.8 },
    { id = "shrub_c", piece = "original.desert_shrub", x = -68, y = 0, z = 244, f = 240, scale = 1.1 },
    { id = "rock_boulder", piece = "desert.boulder_a", x = -184, y = 0, z = 124, f = 30 },
    { id = "rock_trio", piece = "desert.rock_trio", x = 168, y = 0, z = 60, f = 200 },
    { id = "rock_flat", piece = "desert.rock_flat_a", x = -168, y = 0, z = -124, f = 0 },
    { id = "rock_hoodoo", piece = "desert.hoodoo_a", x = 188, y = 0, z = -176, f = 90 },
    { id = "rock_cluster", piece = "desert.rock_cluster", x = -100, y = 0, z = -176, f = 0 },
    { id = "stone_a", piece = "desert.stone_a", x = 24, y = 0, z = 164, f = 0 },
    { id = "stone_b", piece = "desert.stone_peak_a", x = -36, y = 0, z = 196, f = 40 },
    { id = "campfire", piece = "original.campfire", x = 108, y = 0, z = 176, f = 0 },
    { id = "p1_pl0", piece = "mt_battle.fern_cluster_a", x = -132, y = 0, z = 70, f = 0, coll = "none" }, -- polish1: shore plants on the green ring
    { id = "p1_pl1", piece = "mt_battle.leaf_plant", x = -138, y = 0, z = -10, f = 0, coll = "none" }, -- polish1: shore plants on the green ring
    { id = "p1_pl2", piece = "mt_battle.fern_cluster_b", x = -116, y = 0, z = -82, f = 0, coll = "none" }, -- polish1: shore plants on the green ring
    { id = "p1_pl3", piece = "mt_battle.sprout", x = -40, y = 0, z = -114, f = 0, coll = "none" }, -- polish1: shore plants on the green ring
    { id = "p1_pl4", piece = "mt_battle.fern_cluster_a", x = 40, y = 0, z = -102, f = 0, coll = "none" }, -- polish1: shore plants on the green ring
    { id = "p1_pl5", piece = "mt_battle.leaf_plant", x = 96, y = 0, z = -40, f = 0, coll = "none" }, -- polish1: shore plants on the green ring
    { id = "p1_pl6", piece = "mt_battle.fern_cluster_b", x = 100, y = 0, z = 40, f = 0, coll = "none" }, -- polish1: shore plants on the green ring
    { id = "p1_pl7", piece = "mt_battle.flower_pink", x = -92, y = 0, z = 118, f = 0, coll = "none" }, -- polish1: shore plants on the green ring
    { id = "p1_pl8", piece = "mt_battle.flower_orange", x = 70, y = 0, z = 108, f = 0, coll = "none" }, -- polish1: shore plants on the green ring
    { id = "camp_tent", piece = "original.camp_tent", x = 168, y = 0, z = 244, f = 0 }, -- polish1: square to the camera (was 200)
  },
  doors = {
    -- back up the path to the road (R2, the wash-bend stop)
    { id = "to_road", x = 0, y = 0, z = 274, r = 10, to = { room = "plus:road_r2", entry = 3 } },
  },
}
