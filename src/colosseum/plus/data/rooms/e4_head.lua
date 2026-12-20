-- COLOSSEUM+ POSTGAME round 3 room "plus:e4_head": E4 THE DRY SEASON - KESSIT DRILLING's DRAIN HEAD (COLOSSEUM_PLUS.md
-- 3.5 E4, 9 #13). The north end of the SUNSCAR CALDERA: the crater's THROAT - a magma pit under the inner walls - and,
-- bolted over its south lip, the drill crew's DERRICK and PUMP. Three LINES come over the caldera's walls into its
-- manifold (A from the west: PHENAC; B from the south-west: PYRITE; C from the east: AGATE), and one fat line goes on DOWN
-- the throat (to LQ04's shaft under CINDERSTEP's volcano).
--   * the approach from the flats (south), the crew's sheds; DRILL BOSS CARRAN at the gangway's foot (talk; + Shadow
--     RAPIDASH; the chapter's 3.7 re-issue holder);
--   * P4 THE FLARE: the derrick's flare-off burns across the gangway up to the deck (TypePuzzle fire_wall: a WATER-type
--     POKeMON douses it; the RANGERS' loan - never a soft-lock);
--   * the DECK (steel plate on the throat's lip): P5 THE LINES - the line board (the rule + the DRAW readings), the three
--     line valves A / B / C and the manifold's bleed wheel (opens every line again). Deepest draw first: A (3), C (2), B (1);
--     a wrong valve HAMMERS the line and the board opens them all (never a lock). The third valve stops the pump: the
--     scene follows the lines down the throat; EMBER STATION's radio names HALE (E4's last step).
-- The ORRE LOOK: D2_magma_1 rock / banks / steel by reference, the Under's girder towers, the Cipher Lab's pipes and
-- machines, Pyrite's pipes / tanks by reference; lava / glow / embers TownFx's + plus/lava's (LavaShape / LavaRock / LavaGlow).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
local ASH = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 30 }
local STEEL = { room = "D2_magma_1", mat = 1, px = { 556, 770, 96, 190 }, tile = 14 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 180, 884, 236, 76 }, tile = 30 }
local LIVE = { flag = "e4.drained", is = false }
return {
  kind = "room",
  outdoors = true,
  id = "plus:e4_head",
  base = "M1_houseA_1F",
  title = "SUNSCAR CALDERA - DRAIN HEAD",
  -- 1 = in from the ash flats (south, facing north)
  entries = { { 0, 0, 200, 180 } },
  ground = {
    kind = "canyon", x0 = -220, z0 = -280, x1 = 220, z1 = 400, wallH = 0.6,
    dress = { floor = ASH, wall = WALL, trim = WALL, plate = PLATE },
    levels = { { -110, -112, 110, -30, 8 } ,                       -- the DECK over the throat's lip (steel)
      -- postgame4 (density): structures on the deck and the apron - the DERRICK's base plinth (a machine block), the
      -- line-A pipe gallery (a raised walkway west), the crew's terrace (east, up a step-ramp), rock benches
      { -26, -112, 26, -96, 16 },                                   -- the derrick's base plinth (no stair: a machine)
      { -110, -30, -64, 30, 5 },                                    -- the west pipe bench (a step up)
      { 64, 70, 140, 130, 12 },                                     -- the crew's terrace
      { -160, 120, -96, 170, 10 } },                                -- the west rock bench
    ramps = { { -18, -30, 18, 6, 8, 0 },                           -- the gangway up to it (through the flare)
      { 90, 130, 120, 160, 12, 0 } },                               -- the terrace's ramp (from the south)
    plates = { { -110, -112, 110, -30, 0.6 } },
    blocks = { { -110, -200, 110, -112 } },                         -- THE THROAT (lava; its rock rim is LavaShape's)
    clear = { 0.36, 0.16, 0.1 },
    light = { amb = { 0.46, 0.36, 0.32 }, inf = { { 0.2, 0.85, 0.45, 0.9, 0.58, 0.4 } },
      pts = { { 0, 20, -160, 1.0, 0.42, 0.14, k = { 1, 0.003, 0.00006 } }, { -70, 30, -70, 0.9, 0.5, 0.3, k = { 1, 0.004, 0.0001 } },
        { 70, 30, -70, 0.9, 0.5, 0.3, k = { 1, 0.004, 0.0001 } }, { 0, 30, 80, 0.8, 0.5, 0.3, k = { 1, 0.004, 0.0001 } } },
      fog = { 800, 2200, 0.36, 0.17, 0.11 } },
    terrain = {
      surfaces = { rock = ROCK, bank = BANK, ash = ASH, steel = STEEL, rail = STEEL },
      sink = 9,
      cliffs = { surface = "rock" },
      lumps = {
        { x = -80, y = -9, z = -170, r = 12, h = 22 }, { x = 70, y = -9, z = -180, r = 13, h = 26 },
        { x = -200, z = 210, r = 16, h = 12 }, { x = 200, z = 200, r = 16, h = 12 },
        -- postgame4: ROCK BREAKS through the apron (low outcrops; the walk goes round them)
        { x = -70, z = 150, r = 14, h = 9 }, { x = 80, z = 30, r = 10, h = 6 }, { x = -100, z = 70, r = 9, h = 5 }, { x = 40, z = 180, r = 8, h = 4 },
        { x = 150, z = 170, r = 12, h = 8 }, { x = -150, z = -10, r = 11, h = 7 },
      },
    },
    polish = {
      faces = false,
      patches = { { x = 0, z = 160, r = 60, s = "ash", tint = { 136, 120, 112 } }, { x = 0, z = 40, r = 50, s = "bank", tint = { 120, 104, 96 } },
        -- postgame4: SCORCH round the flare, the pump's spill, the drums; oil and drag marks across the apron
        { x = 0, z = 6, r = 30, s = "ash", tint = { 46, 38, 34 } }, { x = 40, z = -60, y = 8, r = 26, s = "ash", tint = { 58, 46, 40 } },
        { x = -60, z = -70, y = 8, r = 20, s = "ash", tint = { 60, 50, 44 } }, { x = 120, z = 90, r = 22, s = "ash", tint = { 54, 44, 40 } },
        { x = -40, z = 100, r = 24, s = "bank", tint = { 92, 78, 70 } }, { x = 60, z = 150, r = 18, s = "ash", tint = { 70, 58, 52 } },
        { x = -110, z = 40, r = 16, s = "ash", tint = { 52, 44, 40 } } },
    },
  },
  backdrop = { kind = "ash", x0 = -220, z0 = -280, x1 = 220, z1 = 400 }, -- (prologue/P1Backdrop "ash", umbral/E4Link: no void past the caldera)
  shape = {
    cell = 6, fill = "rock", builder = "lava", every = 3, tall = 80, low = 10, crags = 0.015,
    fillRects = { { -110, -260, 110, -112, fill = "lava" } },      -- the throat's magma
    open = { { -110, -112, 110, -30 }, { -18, -30, 18, 6 }, { -110, -200, 110, -112 } },   -- the deck, the gangway, the throat
    paths = {
      -- the approach from the flats: a broad ash apron before the derrick (CARRAN at the gangway's foot)
      { pts = { { 0, 244 }, { 0, 170 }, { -10, 110 }, { 0, 50 }, { 0, 10 } }, w = { 60, 120, 150, 150, 110 } },
      -- the line-A trench west, the crew's sheds east (along the deck's flanks)
      { pts = { { -60, 60 }, { -150, 40 }, { -170, -20 } }, w = { 80, 70, 56 } },
      { pts = { { 60, 60 }, { 150, 40 }, { 170, -10 } }, w = { 80, 70, 56 } },
    },
    discs = { { 0, 40, 56 }, { -160, 50, 34 }, { 160, 40, 34 } },  },
  lava = {
    ns = "e4",
    cracks = {
      { pts = { { -40, 150 }, { -10, 130 }, { 30, 140 } }, w = 2.0, ph = 0.6 },
      { pts = { { 60, 80 }, { 100, 90 } }, w = 1.6, ph = 1.9 },
      { pts = { { -120, 80 }, { -150, 100 } }, w = 1.6, ph = 2.6 },
    },
    glows = { { 0, 6, -160, 50, c = { 1, 0.4, 0.12 }, a = 0.4, pulse = 2.5 },
      { 0, 46, -86, 16, c = { 1, 0.25, 0.15 }, a = 0.5, pulse = 1.4, when = LIVE },     -- the derrick's red lamp while it pumps
      { 0, 46, -86, 16, c = { 0.4, 1, 0.5 }, a = 0.35, when = { flag = "e4.drained" } } },
  },
  fx = {
    lava = { { -110, -200, 110, -112, 0, flow = { 0, 0, -0.2 } } },
    vents = { { -60, 0, -200, dark = true }, { 60, 0, -210 }, { -170, 0, 140 }, { 170, 0, 160, dark = true } },
    embers = 40,
    haze = { 1, 0.38, 0.14, 0.09 },
  },
  obstacles = {
    { id = "e4_head_sign", kind = "sign", x = 50, y = 0, z = 150, f = 0, look = "e4.head_sign", piece = "original3.signpost_old" },
    -- P4 THE FLARE across the gangway (WATER; the RANGERS' loan)
    { id = "e4_flare", kind = "type", thing = "fire_wall", x = 0, y = 0, z = 0, f = 0, w = 40, d = 10, h = 24, flag = "e4.flare",
      look = "e4.flare_look", hint = "e4.flare_hint", solvedLine = "e4.flare_solved", doneLook = "e4.flare_done" },
  },
  npcs = {
    { id = "e4_carran", char = 29, x = 30, y = 0, z = 40, f = 270, talk = "e4.talk_carran", name = "e4.carran_name" },
  },
  triggers = {
    -- the drill crew's water barrels by the east shed: the zone's one rest (as E2 / E3's first-aid crates)
    { id = "e4_head_aid", x = 150, y = 0, z = 46, w = 16, d = 12, script = "e4.first_aid", uxHint = "heal" },
    { id = "e4_head_in", x = 0, y = 0, z = 180, w = 50, d = 14, script = "e4.head_in", when = { flag = "e4.seen_head", is = false }, uxHint = false },
    -- P5 THE LINES: the board, three valves, the bleed wheel (on the deck)
    { id = "e4_board", x = 0, y = 8, z = -40, w = 14, d = 8, script = "e4.board", uxHint = "clue" },
    { id = "e4_valve_a", x = -80, y = 8, z = -60, w = 12, d = 8, script = "e4.valve_a", uxHint = { icon = "hand", spent = { flag = "e4.drained" } } },
    { id = "e4_valve_b", x = -36, y = 8, z = -90, w = 12, d = 8, script = "e4.valve_b", uxHint = { icon = "hand", spent = { flag = "e4.drained" } } },
    { id = "e4_valve_c", x = 80, y = 8, z = -60, w = 12, d = 8, script = "e4.valve_c", uxHint = { icon = "hand", spent = { flag = "e4.drained" } } },
    { id = "e4_bleed", x = 50, y = 8, z = -96, w = 12, d = 8, script = "e4.reset", uxHint = { icon = "hand", spent = { flag = "e4.drained" } } },
  },
  props = {
    -- postgame4 (density): the derrick's BASE (machines on the plinth), the pipe RACKS, the crew's gear and the terrace
    { id = "base_machine", piece = "cipher_lab.machine_pipes", x = -14, y = 16, z = -104, f = 0, scale = 0.6 },
    { id = "base_cyl", piece = "cipher_lab.steel_cylinders", x = 16, y = 16, z = -104, f = 0, scale = 0.5 },
    { id = "base_gen", piece = "cipher_lab.generator", x = 0, y = 8, z = -86, f = 0, scale = 0.5 },
    { id = "rack_w1", piece = "pyrite.pipe_u", x = -88, y = 5, z = -8, f = 90, scale = 0.7, solid = false },
    { id = "rack_w2", piece = "pyrite.pipe_bend", x = -88, y = 5, z = 20, f = 0, scale = 0.7, solid = false },
    { id = "bench_pipes", piece = "pyrite.pipe_l", x = -76, y = 5, z = 4, f = 0, scale = 0.6, solid = false },
    { id = "deck_drums_w", piece = "pyrite.barrel_group", x = -100, y = 8, z = -44, f = 0, scale = 0.55 },
    { id = "deck_drums_e", piece = "under.barrels_pair", x = 100, y = 8, z = -44, f = 0, scale = 0.8 },
    { id = "deck_crates", piece = "cipher_lab.metal_crates", x = 64, y = 8, z = -104, f = 0, scale = 0.5 },
    { id = "deck_lamp_w", piece = "lights.red_light_bar", x = -70, y = 22, z = -112, f = 0, solid = false },
    { id = "deck_lamp_e", piece = "lights.red_light_bar", x = 70, y = 22, z = -112, f = 0, solid = false },
    { id = "apron_crates_a", piece = "pyrite.crate_stack_a", x = -60, y = 0, z = 30, f = 15, scale = 0.6 },
    { id = "apron_crates_b", piece = "outskirt.crate_weathered_a", x = 56, y = 0, z = 74, f = 340, scale = 0.6 },
    { id = "apron_drums", piece = "pyrite.crates_red_teal", x = -120, y = 0, z = 20, f = 0, scale = 0.6 },
    { id = "apron_scrap", piece = "original2.scrap_pile", x = -120, y = 10, z = 150, f = 30, scale = 0.6 },
    { id = "apron_bench", piece = "original3.workbench", x = 20, y = 0, z = 120, f = 0, scale = 0.7 },
    { id = "apron_rope", piece = "original2.rope_coil", x = 40, y = 0, z = 128, f = 0, scale = 0.7, solid = false },
    { id = "apron_cart", piece = "outskirt.crate_wheel", x = -30, y = 0, z = 170, f = 60, scale = 0.6 },
    { id = "terrace_tent", piece = "original.camp_tent", x = 104, y = 12, z = 96, f = 0, scale = 0.8 },
    { id = "terrace_fire", piece = "original.campfire", x = 80, y = 12, z = 116, f = 0, solid = false },
    { id = "terrace_crates", piece = "cipher_lab.metal_crate", x = 132, y = 12, z = 120, f = 10, scale = 0.55 },
    { id = "terrace_lantern", piece = "lights.barrel_lantern", x = 70, y = 12, z = 80, f = 0, solid = false },
    { id = "apron_rocks_w", piece = "desert.rock_cluster", x = -160, y = 0, z = 100, f = 0, scale = 0.5 },
    { id = "apron_rocks_e", piece = "desert.rock_pair_low", x = 170, y = 0, z = 180, f = 80, scale = 0.5 },
    { id = "apron_spire", piece = "mt_battle.magma_rock", x = -40, y = 0, z = 220, f = 150, scale = 0.35, solid = false },
    -- the DERRICK over the throat: two girder towers, the pump, the manifold, the red lamp
    { id = "derrick_w", piece = "under.girder_tower", x = -40, y = 8, z = -110, f = 0, solid = false, scale = 0.5 },
    { id = "derrick_e", piece = "under.girder_tower", x = 40, y = 8, z = -110, f = 0, solid = false, scale = 0.5 },
    { id = "pump", piece = "cipher_lab.machine_pipes", x = 0, y = 8, z = -104, f = 0, scale = 0.7 },
    { id = "derrick_lamp", piece = "lights.red_light_bar", x = 0, y = 46, z = -110, f = 0, solid = false },
    { id = "sep_tank", piece = "pyrite.water_tank", x = -90, y = 8, z = -100, f = 0, scale = 0.45 },
    { id = "sep_tank2", piece = "pyrite.water_tank", x = 90, y = 8, z = -100, f = 0, scale = 0.45 },
    -- the valves (one post each) and the board
    { id = "valve_a_p", piece = "cipher_lab.pipe_post_a", x = -80, y = 8, z = -70, f = 0, scale = 0.8 },
    { id = "valve_b_p", piece = "cipher_lab.pipe_post_b", x = -36, y = 8, z = -100, f = 0, scale = 0.8 },
    { id = "valve_c_p", piece = "cipher_lab.pipe_post_a", x = 80, y = 8, z = -70, f = 0, scale = 0.8 },
    { id = "bleed_wheel", piece = "outskirt.wagon_wheel", x = 50, y = 8, z = -106, f = 0, scale = 0.5, solid = false },
    { id = "board", piece = "signage.wall_terminal", x = 0, y = 8, z = -50, f = 0, scale = 0.9 },
    -- THE LINES: A from the west (PHENAC), B from the south-west (PYRITE), C from the east (AGATE)
    { id = "line_a1", piece = "pyrite.pipe_l", x = -150, y = 0, z = -60, f = 90, scale = 0.9, solid = false },
    { id = "line_a2", piece = "pyrite.pipe_l", x = -196, y = 0, z = -60, f = 90, scale = 0.9, solid = false },
    { id = "line_b1", piece = "pyrite.pipe_bend", x = -130, y = 0, z = 20, f = 45, scale = 0.8, solid = false },
    { id = "line_b2", piece = "pyrite.pipe_l", x = -186, y = 0, z = 0, f = 60, scale = 0.8, solid = false },
    { id = "line_c1", piece = "pyrite.pipe_l", x = 150, y = 0, z = -60, f = 90, scale = 0.9, solid = false },
    { id = "line_c2", piece = "pyrite.pipe_l", x = 196, y = 0, z = -60, f = 90, scale = 0.9, solid = false },
    { id = "line_down", piece = "under.pipe_bent", x = 0, y = 0, z = -140, f = 180, scale = 1.1, solid = false },
    -- the crew's sheds, drums, lamps
    { id = "shed_w", piece = "pyrite.crates_barrel", x = -170, y = 0, z = 80, f = 0, scale = 0.6 },
    { id = "shed_e", piece = "cipher_lab.metal_crates", x = 170, y = 0, z = 60, f = 0, scale = 0.6 },
    { id = "drums", piece = "under.barrels_shadow", x = 166, y = 0, z = 30, f = 0, solid = false },
    { id = "lamp_w", piece = "lights.barrel_lantern", x = -50, y = 0, z = 20, f = 0, solid = false },
    { id = "lamp_e", piece = "lights.barrel_lantern", x = 50, y = 0, z = 20, f = 0, solid = false },
    { id = "spire_w", piece = "mt_battle.magma_spire", x = -190, y = 0, z = -40, f = 30, scale = 0.55, solid = false },
    { id = "spire_e", piece = "mt_battle.magma_spire", x = 190, y = 0, z = -30, f = 220, scale = 0.55, solid = false },
    { id = "s_rock", piece = "original3.basalt_rock", x = -80, y = 0, z = 200, f = 0 },
  },
  finds = {
    { id = "head_f1", x = -160, z = 60, item = 25, n = 1, hidden = true },    -- MAX REVIVE (the line-A trench)
    { id = "head_f2", x = 170, z = 30, item = 20, n = 2 },                    -- MAX POTION x2 (the crew's shed)
  },
  doors = {
    { id = "to_flats", x = 0, y = 0, z = 232, r = 10, to = { room = "plus:e4_flats", entry = 2 } },
  },
}
