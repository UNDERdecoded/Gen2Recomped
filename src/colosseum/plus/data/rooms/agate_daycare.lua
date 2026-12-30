-- COLOSSEUM+ DEX round 2 room "plus:agate_daycare": AGATE'S HILLSIDE - the Day-Care meadow above the village
-- (COLOSSEUM_PLUS.md 6 / 9 #6), reached by a new path from Agate (overlays/M3_out_dex2.lua: a gate arch on the
-- village's upper ledge, facing the camera). A NEW layout ASSEMBLED in Agate's look: an open meadow (hm/HmGround
-- "canyon" with the village's own grass and mossy cliff faces, M3_out's atlas by reference), the AGATE building kit
-- (bk_agate: plank walls, moss roofs) through the assembler, the village's spire trees, stumps, root arches and
-- decks (catalog "agate"), fences of the kit. Three buildings: the DAY-CARE house (Della inside: deposit /
-- withdraw) at the top of the path, the herb keeper's cottage (enterable), a feed shed. The fenced YARD east of the path: the two
-- residents walk there as their disc battle models (plus/daycare/DayCarePlus.yard); Orwin stands at its west gate
-- (the egg, the news). The village's own field POKeMON (Marill, Skitty, Zigzagoon rows of the disc's character
-- table) graze in the meadow. The south side is the way back down (the camera side); every door faces the camera.
--
-- INTERIORS round 1 (user feedback 2026-12-16: "the DAY-CARE area looks rough"): re-dressed in Agate's own way -
-- * the field's camera looks NORTH from a fixed angle (CAMERA RULE): every building, sign, bench, fence and piece faces
--   +z (f = 0) or stands square to it; trees / bushes / flowers carry no random turns;
-- * the south edge is no longer a 60 u canyon wall in front of the camera: the ground runs 64 u past the exit and a
--   low hedge line (Mt. Battle's hedge rows, turned along x) closes the meadow on the camera side, with the path's gap;
-- * Agate's edges: mossy spire trees and tall roots stand in front of the cliff faces (west / east / north), never
--   south of a building or between the camera and the people;
-- * a trodden path network (plates) from the gate to the Day-Care, the cottage, the yard gate and the shed; flower
--   beds (Mt. Battle's flowers / ferns / bushes) along the path; lamp posts at the path's turns; a pond with reeds
--   and lily pads by the cottage (water blocks unless surfing); the shed's feed crates, wagon wheel and drums;
--   the yard's trough, hay-like plank decks, a bench facing the yard; more grazing POKeMON (the disc's rows).
-- Interiors: data/dress/interiors_towns.lua (assets/Furnish styles agate_daycare / agate_herbs).
return {
  kind = "room",
  outdoors = true,
  id = "plus:agate_daycare",
  exitMarks = true, -- polish4: every building's interior gets its way out framed and lit (assets/Buildings -> polish/PolishExit)
  base = "M1_houseA_1F",
  title = "AGATE HILLSIDE",
  entries = { { 0, 0, 168, 180 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    kind = "canyon", x0 = -200, z0 = -206, x1 = 200, z1 = 260, wallH = 60,
    dress = {
      floor = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 64 },
      wall = { room = "M3_out", mat = 1, px = { 4, 388, 246, 246 }, tile = 56 },
      trim = { room = "M3_out", mat = 1, px = { 4, 644, 246, 116 }, tile = 48 },
      plate = { room = "M3_out", mat = 1, px = { 262, 262, 118, 118 }, tile = 40 },
    },
    -- polish1: the trodden paths are TRAILS now (Agate's own dirt path texture along winding lines, ragged edges -
    -- polish/PolishTerrain) instead of square plates with tile seams; the yard's floor a worn patch
    polish = {
      edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, tint = { 206, 212, 196 }, clear = { 0 }, apron = { s = "floor", tint = { 150, 172, 128 }, hold = 0.5 } }, -- polish8 (sweep: the 60 u south wall filled the frame): the meadow ends at a low dry-stone wall and falls away (polish/PolishEdge)
      patches = {
        { x = -150, z = 150, r = 40, s = "dark", tint = { 176, 196, 160 } }, { x = 140, z = 150, r = 44, s = "dark", tint = { 176, 196, 160 } }, { x = -60, z = -30, r = 34, s = "dark", tint = { 176, 196, 160 } },
        { x = 110, z = 60, r = 30, s = "dark", tint = { 176, 196, 160 } }, { x = -160, z = -150, r = 36, s = "dark", tint = { 176, 196, 160 } }, { x = 70, z = 120, r = 26, s = "dark", tint = { 176, 196, 160 } },
        { x = -40, z = 170, r = 24, s = "dark", tint = { 176, 196, 160 } }, { x = 175, z = -40, r = 26, s = "dark", tint = { 176, 196, 160 } },
        { x = 95, z = -61, r = 46, s = "worn", tint = { 230, 224, 214 } }, { x = 72, z = -40, r = 20, s = "worn" },
        { x = 128, z = -88, r = 18, s = "worn" }, { x = 150, z = -132, r = 22, s = "worn" },
        { x = -120, z = 0, r = 40, s = "worn", tint = { 200, 196, 186 } },
        { x = 0, z = -142, r = 22, s = "stone", tint = { 226, 226, 216 } }, { x = -112, z = -110, r = 16, s = "stone", tint = { 226, 226, 216 } },
      }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
      faces = { inset = 7, peaks = 26, tint = { 214, 218, 204 } }, -- the canyon's flat faces -> mossy rock skins, a broken top line
      -- polish2: RELIEF (polish/PolishRelief) - rolling grassy knolls between the walks, the walks worn into the turf,
      -- the pond's banks falling to a dark bed (wet edge), flat pads for the yard / decks / benches; baked shade
      relief = {
        seed = 43,
        noise = { amp = 1.5, scale = 55 },
        trails = 1.8,
        mounds = {
          { -82, 104, 44, 32, 9 }, { 92, 132, 42, 30, 8.5 }, { -150, 152, 38, 40, 12 }, { 152, 150, 38, 42, 13 },
          { -72, -42, 28, 22, 5 }, { -182, -112, 28, 46, 9 }, { 172, 12, 26, 50, 9 }, { 62, 40, 26, 18, 4 },
          { -44, 180, 24, 16, 4.5 }, { 72, 182, 24, 14, 4 }, { -158, 64, 24, 20, 5.5 }, { 120, -150, 22, 18, 4 },
        },
        shore = { { water = "hill_pond", band = 18, rise = 0.6, depth = 7, wav = 5, slope = 0.55, edge = 1, foam = false } },
        flat = { { 110, 60, 30 }, { 95, -61, 62 }, { -60, 110, 16 }, { 96, 4, 16 }, { 128, -88, 22 } },
        shade = { k = 0.34 },
      },
      scree = { n = 2.2, r = 7, h = 5 },
      surfaces = { trail = { room = "M3_out", mat = 1, px = { 388, 134, 70, 250 }, tile = 18 } },
      trails = {
        { pts = { { 0, 214 }, { 2, 150 }, { -4, 80 }, { 3, 10 }, { -2, -60 }, { 0, -132 } }, w = 20 },
        { pts = { { -2, -82 }, { -40, -88 }, { -84, -96 }, { -112, -106 } }, w = 15 },
        { pts = { { 3, -30 }, { 24, -46 }, { 44, -61 } }, w = 13 },
        { pts = { { 3, 10 }, { 60, 6 }, { 120, 2 }, { 160, -14 }, { 162, -70 }, { 158, -132 } }, w = 13 },
      },
    },
    -- polish1: ground variety (TownTerrain patches: darker grass, worn earth, a stone apron) and mossy rocks / grassy
    -- knolls (lumps) - the pond's rim, the cliff feet; nothing here collides (knolls stay off the walks)
    terrain = {
      surfaces = {
        dark = { room = "M3_out", mat = 1, px = { 520, 8, 236, 112 }, tile = 46 }, -- (the meadow's grass, shaded darker per patch: the darker strips banded)
        worn = { room = "M3_out", mat = 1, px = { 262, 262, 118, 118 }, tile = 34 },
        stone = { room = "M3_out", mat = 1, px = { 262, 742, 244, 116 }, tile = 30 },
        rock = { room = "M3_out", mat = 1, px = { 4, 388, 246, 246 }, tile = 30 },
      },
      lumps = {
        -- the pond's rim (r 30 water: rocks at r 31-36, the east shore left low for the reeds)
        { x = -151, z = -8, r = 6, h = 4, s = "rock" }, { x = -146, z = 18, r = 5, h = 3, s = "rock" }, { x = -128, z = 33, r = 6, h = 3.5, s = "rock" },
        { x = -103, z = 30, r = 5, h = 3, s = "rock" }, { x = -136, z = -30, r = 7, h = 4, s = "rock" }, { x = -108, z = -31, r = 5, h = 3, s = "rock" },
        -- grassy knolls along the cliff feet (off every walk)
        { x = -185, z = -40, r = 22, h = 9, s = "dark", n = 11 }, { x = -184, z = 100, r = 20, h = 8, s = "dark", n = 11 },
        { x = 186, z = 40, r = 22, h = 9, s = "dark", n = 11 }, { x = 186, z = 172, r = 18, h = 7, s = "dark", n = 11 },
        { x = -100, z = -190, r = 24, h = 10, s = "dark", n = 11 }, { x = 110, z = -192, r = 22, h = 9, s = "dark", n = 11 },
      },
    },
    -- the hedge line closing the meadow on the camera side (the path's gap left open), as collision
    walls = { { -200, 198, -22, 204, 2 }, { 22, 198, 200, 204, 2 } },
  },
  obstacles = {
    { id = "daycare_sign", kind = "sign", x = 26, y = 0, z = 150, f = 0, look = "daycare.sign", color = { 120, 170, 80 }, piece = "original3.village_sign" }, -- polish1: the disc's signpost, not a box board -- polish2: the board-on-posts village sign (lib_village_sign)
    { id = "yard_sign", kind = "sign", x = 34, y = 0, z = -6, f = 0, look = "daycare.yard_sign", color = { 120, 170, 80 }, piece = "original3.village_sign" }, -- polish1 -- polish2: the board-on-posts village sign (lib_village_sign)
    -- the pond by the cottage path (water: blocks unless surfing)
    { id = "hill_pond", kind = "water", x = -120, y = 0, z = 0, r = 30 },
  },
  buildings = {
    -- the Day-Care house: at the top of the path, its door facing the camera (Della inside)
    { id = "daycare_house", style = "agate", kit = "shell_house2", x = 0, z = -156, f = 0, w = 76, d = 44,
      door = { stepIn = true, at = 0, to = { room = "plus:agate_daycare_house", entry = 1 }, back = 2 },
      parts = {
        { piece = "mt_battle.fern_cluster_a", x = 44, z = 18 }, -- polish1 (the leaning stump)
        { piece = "original2.mailbox_post", x = -20, z = 30 },
        { piece = "mt_battle.bush_a", x = -32, z = 28 }, { piece = "mt_battle.bush_c", x = 32, z = 28 },
      }, -- (no kit sign: bk_agate's sign surface is the village's P.C. board)
      interior = { room = "plus:agate_daycare_house", title = "AGATE DAY-CARE", w = 104, d = 72, dress = "home_wood",
        npcs = {
          { id = "della", char = 16, x = 0, y = 0, z = -30, f = 0, talk = "daycare.talk_della", name = "daycare.della_name" },
          { id = "dc_visitor", char = 25, x = 46, y = 0, z = 6, f = 270, talk = "daycare.talk_visitor", name = "daycare.visitor_name" },
        } } },
    -- the herb keeper's cottage (west), enterable
    { id = "herb_cottage", style = "agate", kit = "shell_house", x = -112, z = -128, f = 14, -- polish4: turned +14 deg (door still toward the camera)
      door = { stepIn = true, at = 0, to = { room = "plus:agate_daycare_cottage", entry = 1 }, back = 3 },
      parts = { { piece = "agate.root_knot", x = -34, z = 6, f = 0, scale = 0.6 } },
      interior = { room = "plus:agate_daycare_cottage", title = "HERB KEEPER'S COTTAGE", w = 96, d = 68, dress = "home_wood",
        npcs = { { id = "herb_keeper", char = 13, x = 0, y = 0, z = -20, f = 0, talk = "daycare.talk_herb", name = "daycare.herb_name" } } } },
    -- the feed shed (north-east, behind the yard), no door; square to the camera
    { id = "feed_shed", style = "agate", kit = "shell_hut", x = 150, z = -156, f = 340, door = false, awning = { w = 26, d = 10, y = 20 }, -- polish4: turned -20 deg
      parts = {
        { piece = "original2.produce_crates", x = -22, z = 26 }, { piece = "outskirt.wagon_wheel", x = 20, z = 24 },
        { piece = "outskirt.drums_green_pair", x = 30, z = 30 },
      } },
  },
  props = {
    -- the yard's fence (east of the path; its gate gap on the west side, where Orwin stands)
    { id = "fence_n", piece = "bk_agate.fence", x = 95, y = 0, z = -104, f = 0, kit = { w = 110 } },
    { id = "fence_s", piece = "bk_agate.fence", x = 95, y = 0, z = -18, f = 0, kit = { w = 110 } },
    { id = "fence_e", piece = "bk_agate.fence", x = 150, y = 0, z = -61, f = 90, kit = { w = 86 } },
    { id = "fence_wn", piece = "bk_agate.fence", x = 40, y = 0, z = -85, f = 90, kit = { w = 38 } },
    { id = "fence_ws", piece = "bk_agate.fence", x = 40, y = 0, z = -37, f = 90, kit = { w = 38 } },
    { id = "trough", piece = "agate.plank_square", x = 100, y = 0, z = -92, f = 0, scale = 0.5 },
    { id = "yard_deck", piece = "agate.deck_c", x = 128, y = 0, z = -88, f = 0, scale = 0.5 },
    { id = "yard_bush", piece = "mt_battle.bush_b", x = 140, y = 0, z = -30, f = 0 },
    { id = "yard_stump", piece = "relic_forest.root_curl", x = 58, y = 0, z = -96, f = 0, scale = 0.8 }, -- polish1: the leaning stump cut read as a fallen plank
    -- the edges: Agate's spire trees and tall roots in front of the cliffs (north behind the houses, west, east)
    { id = "tree_n1", piece = "agate.spire_tree_d", x = -170, y = 0, z = -182, f = 0 },
    { id = "tree_n2", piece = "agate.spire_tree_c", x = -56, y = 0, z = -190, f = 0 },
    { id = "tree_n3", piece = "agate.spire_tree_c", x = 66, y = 0, z = -190, f = 0 },
    { id = "tree_n4", piece = "agate.spire_tree_d", x = 178, y = 0, z = -190, f = 0 },
    { id = "root_n1", piece = "agate.root_tall_a", x = -10, y = 0, z = -198, f = 0 },
    -- polish3: the Relic Stone sanctuary's pines behind the houses and along the fringes (relic_forest.tree_*, by reference):
    -- the meadow reads as a clearing in Agate's forest
    { id = "pine_n1", piece = "relic_forest.tree_tall_a", x = -112, y = 0, z = -198, f = 0, scale = 0.5 }, -- polish4: sized to the cottages and to Wes (was the sanctuary's full 190 u)
    { id = "pine_n2", piece = "relic_forest.tree_tall_b", x = 122, y = 0, z = -198, f = 0, scale = 0.48 }, -- polish4
    { id = "pine_n3", piece = "relic_forest.trunk_thick", x = 22, y = 0, z = -204, f = 0, scale = 0.5 }, -- polish4
    { id = "pine_w1", piece = "relic_forest.tree_tall_d", x = -184, y = 0, z = -48, f = 0, scale = 0.46 }, -- polish4
    { id = "pine_e1", piece = "relic_forest.tree_pine_c", x = 182, y = 0, z = 30, f = 0, scale = 0.55 }, -- polish4
    { id = "pine_e2", piece = "relic_forest.tree_tall_c", x = 184, y = 0, z = -110, f = 0, scale = 0.5 }, -- polish4
    { id = "rock_moss_p", piece = "relic_forest.rock_moss_a", x = -150, y = 0, z = -40, f = 0 },
    { id = "tree_w1", piece = "agate.spire_tree_b", x = -184, y = 0, z = -90, f = 0 },
    { id = "tree_w2", piece = "agate.spire_tree_c", x = -178, y = 0, z = -10, f = 0 },
    { id = "tree_w3", piece = "agate.spire_tree_b", x = -184, y = 0, z = 70, f = 0 },
    { id = "tree_w4", piece = "agate.spire_tree_a", x = -186, y = 0, z = 140, f = 0 },
    { id = "root_w1", piece = "agate.root_tall_b", x = -192, y = 0, z = 30, f = 0 },
    { id = "tree_e1", piece = "agate.spire_tree_b", x = 186, y = 0, z = -10, f = 0 },
    { id = "tree_e2", piece = "agate.spire_tree_c", x = 178, y = 0, z = 70, f = 0 },
    { id = "tree_e3", piece = "agate.spire_tree_a", x = 186, y = 0, z = 140, f = 0 },
    { id = "root_e1", piece = "agate.root_tall_a", x = 192, y = 0, z = 110, f = 0 },
    -- the camera-side hedge line (Mt. Battle's hedge rows turned along x; the path's gap stays open)
    { id = "hedge_w1", piece = "mt_battle.hedge_row_a", x = -110, y = 0, z = 201, f = 90, coll = "none" },
    { id = "hedge_w2", piece = "mt_battle.hedge_row_b", x = -186, y = 0, z = 201, f = 90, coll = "none", scale = 0.5 },
    { id = "hedge_e1", piece = "mt_battle.hedge_row_b", x = 110, y = 0, z = 201, f = 90, coll = "none" },
    { id = "hedge_e2", piece = "mt_battle.hedge_row_a", x = 186, y = 0, z = 201, f = 90, coll = "none", scale = 0.5 },
    { id = "gate_bush_w", piece = "mt_battle.bush_d", x = -30, y = 0, z = 196, f = 0 },
    { id = "gate_bush_e", piece = "mt_battle.bush_e", x = 30, y = 0, z = 196, f = 0 },
    -- the path's flower beds (both sides; clear of the path plate and the people)
    { id = "bed_w1", piece = "mt_battle.fern_cluster_a", x = -26, y = 0, z = 120, f = 0 },
    { id = "bed_w2", piece = "mt_battle.flower_orange", x = -22, y = 0, z = 110, f = 0 },
    { id = "bed_w3", piece = "mt_battle.flower_pink", x = -30, y = 0, z = 104, f = 0 },
    { id = "bed_w4", piece = "mt_battle.flower_orange", x = -24, y = 0, z = 40, f = 0 },
    { id = "bed_w5", piece = "mt_battle.fern_cluster_b", x = -30, y = 0, z = 30, f = 0 },
    { id = "bed_w6", piece = "mt_battle.flower_pink", x = -22, y = 0, z = 24, f = 0 },
    { id = "bed_e1", piece = "mt_battle.flower_pink", x = 24, y = 0, z = 116, f = 0 },
    { id = "bed_e2", piece = "mt_battle.fern_cluster_a", x = 30, y = 0, z = 106, f = 0 },
    { id = "bed_e3", piece = "mt_battle.flower_orange", x = 22, y = 0, z = 98, f = 0 },
    { id = "bed_e4", piece = "mt_battle.flower_pink", x = 24, y = 0, z = 36, f = 0 },
    { id = "bed_e5", piece = "mt_battle.flower_orange", x = 30, y = 0, z = 28, f = 0 },
    { id = "bush_m1", piece = "mt_battle.bush_a", x = -60, y = 0, z = 150, f = 0 },
    { id = "bush_m2", piece = "mt_battle.bush_c", x = 80, y = 0, z = 160, f = 0 },
    { id = "bush_m3", piece = "relic_forest.tree_pine_d", x = -158, y = 0, z = 100, f = 0, scale = 0.5 }, -- polish3: a sanctuary pine (the Relic Stone forest, by reference; was a round bush) -- polish4: scale 0.5 (beside the cottages)
    { id = "bush_m4", piece = "relic_forest.tree_pine_a", x = 160, y = 0, z = 100, f = 0, scale = 0.55 }, -- polish3: a sanctuary pine (was a round bush) -- polish4: scale 0.55
    { id = "fern_m1", piece = "mt_battle.fern_cluster_b", x = -70, y = 0, z = 40, f = 0 },
    { id = "fern_m2", piece = "mt_battle.fern_cluster_a", x = 110, y = 0, z = 30, f = 0 },
    { id = "plant_m1", piece = "relic_forest.tall_plants", x = -46, y = 0, z = -60, f = 0 },
    { id = "plant_m2", piece = "relic_forest.tall_plants", x = -40, y = 0, z = -52, f = 0 },
    -- the pond's edge (reeds, lily pads, a mossy plank jetty)
    { id = "pond_reeds_a", piece = "original.reeds", x = -146, y = 0, z = -18, f = 0 },
    { id = "pond_reeds_b", piece = "original.reeds", x = -96, y = 0, z = 22, f = 0 },
    { id = "pond_lily", piece = "original.lily_pads", x = -122, y = 0, z = 4, f = 0, coll = "none" },
    { id = "pond_log", piece = "mt_battle.fern_cluster_b", x = -168, y = 0, z = 44, f = 0 }, -- polish1: the hollow log's dark mouth filled the frame
    -- rests and stumps, square to the camera
    { id = "root_arch", piece = "relic_forest.root_arch_grass", x = -176, y = 0, z = 186, f = 0 }, -- polish1: was Agate's 100 u root arch in the foreground (it hid the meadow)
    { id = "stump_a", piece = "mt_battle.bush_c", x = -70, y = 0, z = 60, f = 0 }, -- polish1 (the leaning stump)
    { id = "stump_b", piece = "mt_battle.bush_d", x = 80, y = 0, z = 90, f = 0 }, -- polish1
    { id = "deck", piece = "agate.deck_c", x = 110, y = 0, z = 60, f = 0 },
    { id = "bench", piece = "original2.stone_bench", x = -60, y = 0, z = 110, f = 0 },
    { id = "bench_yard", piece = "original2.stone_bench", x = 96, y = 0, z = 4, f = 0 },
    -- lamp posts at the path's turns
    { id = "lamp_a", piece = "original3.lantern_post", x = -22, y = 0, z = 0, f = 0 }, -- polish2: a timber lantern post (was the Under's street lamp)
    { id = "lamp_b", piece = "original3.lantern_post", x = 22, y = 0, z = 0, f = 0 }, -- polish2: a timber lantern post (was the Under's street lamp)
    { id = "lamp_c", piece = "original3.lantern_post", x = -22, y = 0, z = 176, f = 0 }, -- polish2: a timber lantern post (was the Under's street lamp)
    { id = "lamp_d", piece = "original3.lantern_post", x = 22, y = 0, z = 176, f = 0 }, -- polish2: a timber lantern post (was the Under's street lamp)
    { id = "lamp_e", piece = "original3.lantern_post", x = -22, y = 0, z = -100, f = 0 }, -- polish2: a timber lantern post (was the Under's street lamp)
    { id = "reeds", piece = "original.reeds", x = 130, y = 0, z = 120, f = 0 },
    -- the meadow's scatter: ferns, sprouts, flowers and tall plants (Mt. Battle / Relic Forest pieces, square to the camera;
    -- a seeded scatter clear of the paths, buildings, yard, pond and people)
    { id = "grass_01", piece = "mt_battle.leaf_plant", x = -48, y = 0, z = 27, f = 0, coll = "none" },
    { id = "grass_02", piece = "mt_battle.flower_pink", x = 124, y = 0, z = 97, f = 0, coll = "none" },
    { id = "grass_03", piece = "mt_battle.sprout", x = 47, y = 0, z = -117, f = 0, coll = "none" },
    { id = "grass_04", piece = "mt_battle.sprout", x = 110, y = 0, z = 83, f = 0, coll = "none" },
    { id = "grass_05", piece = "mt_battle.sprout", x = -167, y = 0, z = -53, f = 0, coll = "none" },
    { id = "grass_06", piece = "mt_battle.fern_cluster_a", x = -168, y = 0, z = -73, f = 0, coll = "none" },
    { id = "grass_07", piece = "mt_battle.sprout", x = 71, y = 0, z = 181, f = 0, coll = "none" },
    { id = "grass_08", piece = "mt_battle.fern_cluster_b", x = -48, y = 0, z = 8, f = 0, coll = "none" },
    { id = "grass_09", piece = "mt_battle.sprout", x = 50, y = 0, z = 169, f = 0, coll = "none" },
    { id = "grass_10", piece = "mt_battle.fern_cluster_b", x = 28, y = 0, z = -34, f = 0, coll = "none" },
    { id = "grass_11", piece = "mt_battle.fern_b", x = 116, y = 0, z = 121, f = 0, coll = "none" },
    { id = "grass_12", piece = "mt_battle.fern_a", x = -67, y = 0, z = -23, f = 0, coll = "none" },
    { id = "grass_13", piece = "mt_battle.fern_cluster_a", x = -152, y = 0, z = 93, f = 0, coll = "none" },
    { id = "grass_14", piece = "mt_battle.fern_cluster_b", x = -170, y = 0, z = 136, f = 0, coll = "none" },
    { id = "grass_15", piece = "mt_battle.leaf_plant", x = -125, y = 0, z = -49, f = 0, coll = "none" },
    { id = "grass_16", piece = "mt_battle.fern_cluster_a", x = 139, y = 0, z = -110, f = 0, coll = "none" },
    { id = "grass_17", piece = "relic_forest.tall_plants", x = 56, y = 0, z = 2, f = 0, coll = "none" },
    { id = "grass_18", piece = "mt_battle.fern_b", x = -63, y = 0, z = 96, f = 0, coll = "none" },
    { id = "grass_19", piece = "mt_battle.flower_orange", x = 154, y = 0, z = 113, f = 0, coll = "none" },
    { id = "grass_20", piece = "mt_battle.fern_cluster_b", x = -91, y = 0, z = -45, f = 0, coll = "none" },
    { id = "grass_21", piece = "mt_battle.leaf_plant", x = -139, y = 0, z = -75, f = 0, coll = "none" },
    { id = "grass_22", piece = "mt_battle.sprout", x = 134, y = 0, z = 22, f = 0, coll = "none" },
    { id = "grass_23", piece = "mt_battle.flower_pink", x = -161, y = 0, z = -111, f = 0, coll = "none" },
    { id = "grass_24", piece = "mt_battle.fern_b", x = -25, y = 0, z = -42, f = 0, coll = "none" },
    { id = "grass_25", piece = "mt_battle.fern_cluster_b", x = -41, y = 0, z = 128, f = 0, coll = "none" },
    { id = "grass_26", piece = "mt_battle.leaf_plant", x = 134, y = 0, z = 147, f = 0, coll = "none" },
    { id = "grass_27", piece = "mt_battle.sprout", x = 166, y = 0, z = 138, f = 0, coll = "none" },
    { id = "grass_28", piece = "mt_battle.fern_b", x = -20, y = 0, z = -79, f = 0, coll = "none" },
    { id = "grass_29", piece = "mt_battle.fern_cluster_b", x = -147, y = 0, z = 73, f = 0, coll = "none" },
    { id = "grass_30", piece = "relic_forest.tall_plants", x = -58, y = 0, z = -68, f = 0, coll = "none" },
    { id = "grass_31", piece = "mt_battle.flower_pink", x = 76, y = 0, z = 72, f = 0, coll = "none" },
    { id = "grass_32", piece = "mt_battle.fern_b", x = -103, y = 0, z = 121, f = 0, coll = "none" },
    { id = "grass_33", piece = "mt_battle.sprout", x = 57, y = 0, z = 75, f = 0, coll = "none" },
    { id = "grass_34", piece = "mt_battle.flower_pink", x = 104, y = 0, z = 36, f = 0, coll = "none" },
    { id = "grass_35", piece = "mt_battle.fern_cluster_b", x = -44, y = 0, z = -33, f = 0, coll = "none" },
    { id = "grass_36", piece = "mt_battle.fern_cluster_b", x = 40, y = 0, z = 111, f = 0, coll = "none" },
    { id = "grass_37", piece = "relic_forest.tall_plants", x = 77, y = 0, z = 112, f = 0, coll = "none" },
    { id = "grass_38", piece = "mt_battle.flower_orange", x = -122, y = 0, z = 87, f = 0, coll = "none" },
    { id = "grass_39", piece = "relic_forest.tall_plants", x = 95, y = 0, z = 7, f = 0, coll = "none" },
    { id = "grass_40", piece = "mt_battle.leaf_plant", x = -135, y = 0, z = 144, f = 0, coll = "none" },
    { id = "grass_41", piece = "mt_battle.fern_a", x = 33, y = 0, z = -12, f = 0, coll = "none" },
    { id = "grass_42", piece = "mt_battle.flower_pink", x = -44, y = 0, z = -115, f = 0, coll = "none" },
    { id = "grass_43", piece = "mt_battle.fern_cluster_a", x = -41, y = 0, z = 150, f = 0, coll = "none" },
    { id = "grass_44", piece = "mt_battle.fern_cluster_a", x = 81, y = 0, z = 49, f = 0, coll = "none" },
    { id = "grass_45", piece = "mt_battle.leaf_plant", x = -33, y = 0, z = -5, f = 0, coll = "none" },
    { id = "grass_46", piece = "mt_battle.flower_orange", x = 111, y = 0, z = -120, f = 0, coll = "none" },
    { id = "grass_47", piece = "mt_battle.fern_a", x = -69, y = 0, z = 172, f = 0, coll = "none" },
    { id = "grass_48", piece = "mt_battle.sprout", x = 141, y = 0, z = 130, f = 0, coll = "none" },
    { id = "grass_49", piece = "mt_battle.fern_a", x = 172, y = 0, z = 52, f = 0, coll = "none" },
    { id = "grass_50", piece = "mt_battle.fern_a", x = 136, y = 0, z = 3, f = 0, coll = "none" },
    { id = "grass_51", piece = "mt_battle.sprout", x = -74, y = 0, z = 119, f = 0, coll = "none" },
    { id = "grass_52", piece = "mt_battle.fern_cluster_a", x = 163, y = 0, z = 25, f = 0, coll = "none" },
    { id = "grass_53", piece = "mt_battle.leaf_plant", x = 77, y = 0, z = 146, f = 0, coll = "none" },
    { id = "grass_54", piece = "mt_battle.flower_pink", x = -121, y = 0, z = 61, f = 0, coll = "none" },
    { id = "grass_55", piece = "mt_battle.sprout", x = 94, y = 0, z = 107, f = 0, coll = "none" },
    { id = "grass_56", piece = "mt_battle.leaf_plant", x = -152, y = 0, z = -43, f = 0, coll = "none" },
  },
  npcs = {
    { id = "orwin", char = 14, x = 30, y = 0, z = -61, f = 270, talk = "daycare.talk_orwin", name = "daycare.orwin_name" },
    { id = "breeder", char = 19, x = -90, y = 0, z = 80, f = 0, talk = "daycare.talk_breeder", name = "daycare.breeder_name" },
    { id = "hill_kid", char = 48, x = 70, y = 0, z = 60, f = 0, talk = "daycare.talk_kid", name = "daycare.kid_name" },
    -- the village's field POKeMON grazing (the disc's character rows, by reference), turned toward the camera
    { id = "meadow_marill", char = 113, x = -92, y = 0, z = 34, f = 20, talk = "daycare.talk_marill", name = "daycare.marill_name" },
    { id = "meadow_skitty", char = 114, x = 120, y = 0, z = 70, f = 330, talk = "daycare.talk_skitty", name = "daycare.skitty_name" },
    { id = "meadow_zigzagoon", char = 77, x = 60, y = 0, z = 130, f = 20, talk = "daycare.talk_zigzagoon", name = "daycare.zigzagoon_name" },
  },
  doors = {
    { id = "to_agate", x = 0, y = 0, z = 192, r = 12, to = { room = "M3_out", entry = 1, building = "dc_gate", at = { -62, 72, 0 } } }, -- townfit3: follows the gatehouse -- polish6: the gatehouse moved off the PC lane (overlays/M3_out_dex2.lua; was 48, 128)
  },
}
