-- COLOSSEUM+ RAYQUAZA round 5 room "plus:e13_vault": THE SAND-CRAWLER - THE COLLECTOR's VAULT (chapter E13 "The Collector" /
-- LQ17 "The Collector's Prize", COLOSSEUM_PLUS.md 3.5 E13, 8 LQ17, 31.14). Behind the vault door in the crawler's bow: the
-- Collector's private hall - glass cases, the Cipher lab's machines, the Under's plates by reference; ORIGINAL (plus/umbral
-- UmbralLook + plus/spire/CrawlerLook): MEW in a glass pod (the disc's battle model by reference), and in the middle the
-- Umbral Works' prototype master tank, EMPTY AND SHATTERED from the inside - what was in it broke out (E14's lead).
--   * THE COLLECTOR (the remnant's leader): Shadow MEW Lv 74 + GENGAR / METAGROSS / SALAMENCE / TYRANITAR / KANGASKHAN; he
--     escapes after the battle out of the bow hatch; DIRECTOR THANE beside him (no battle - E17 beat him).
--   * the tank's label: SUBJECT 150 (the E14 lead); the Collector's left-behind COAT (the outfit) and the MASTER BALL.
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local CARPET = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local HERE = { flag = "lq17.collector_gone", is = false }
local MEW_GONE = { any = { { flag = "shadow.snag_sh45" }, { flag = "lq17.beat_collector" } } } -- (snagged, or the Collector beaten: a loss leaves MEW in its case)
local MEW_CASED = { all = { { flag = "shadow.snag_sh45", is = false }, { flag = "lq17.beat_collector", is = false } } }
return {
  kind = "room",
  id = "plus:e13_vault",
  base = "M1_houseA_1F",
  title = "THE SAND-CRAWLER - THE VAULT",
  -- 1 = through the vault door (south)
  entries = { { 0, 0, 176, 180 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround)
    kind = "hall", x0 = -170, z0 = -280, x1 = 170, z1 = 200,
    wallH = 110,
    south = { h = 9, gaps = { { -20, 20 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = CARPET },
    walls = {
      -- the bow hatch's casing (north) and the display cases' plinths along both walls
      { -170, -280, -40, -262, 90 }, { 40, -280, 170, -262, 90 },
      { -170, -120, -140, 40, 24 }, { 140, -120, 170, 40, 24 },
      -- rayquaza6 (density 22): the runner's STANCHION ROPES (gaps at the islands' crossings)
      { -30, 70, -26, 160, 6 }, { 26, 70, 30, 160, 6 }, { -30, -110, -26, 30, 6 }, { 26, -110, 30, 30, 6 },
    },
    levels = { { -90, -250, 90, -150, 8 } ,           -- the dais (the Collector, the tank)
      { -112, 64, -62, 136, 6 }, { 62, 64, 112, 136, 6 }, { -112, -66, -62, 10, 6 }, { 62, -66, 112, 10, 6 } },   -- rayquaza6 (density 22): display islands
    ramps = { { -40, -150, 40, -124, 8, 0, axis = "z" } },
    plates = { { -40, -124, 40, 170, 0.6 }, { -90, -250, 90, -150, 0.6 } },
    clear = { 0.02, 0.015, 0.025 },
    light = { amb = { 0.42, 0.4, 0.48 }, inf = { { 0.3, 0.85, 0.4, 0.54, 0.52, 0.62 } },
      pts = { { 0, 80, -200, 0.6, 0.8, 1.1 }, { -120, 50, 0, 1.0, 0.75, 0.5 }, { 120, 50, 0, 1.0, 0.75, 0.5 }, { 0, 60, 120, 1.0, 0.8, 0.55 },
        { 70, 50, -120, 1.0, 0.7, 1.0 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 44, w = 12, d = 7, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        ledges = { { y = 70, h = 4, d = 6, s = "band" } },
        cornice = { h = 12, d = 6, s = "band" },
        skirting = { h = 7, d = 1.5, s = "plate" },
        floor = { ao = { w = 18, a = 0.6 } },
        rim = { w = 110, s = "band", face = "wall", tint = { 112, 100, 120 } },
        apron = { depth = 140, s = "floor", tint = { 112, 104, 120 } },
      },
    },
  },
  look = {
    cam = { dist = 300, pitch = 0.88 },
    pools = { { 0, -200, 70, c = { 0.6, 0.8, 1.0 }, a = 0.2 }, { 80, -120, 30, c = { 1.0, 0.6, 1.0 }, a = 0.24, when = MEW_CASED } },
    glows = { { 80, 30, -120, 20, c = { 1.0, 0.6, 1.0 }, a = 0.4, pulse = 1.6, when = MEW_CASED } },
    grade = { 0.94, 0.92, 1.0, 0.05, vignette = 0.6 },
  },
  umbral = {
    -- the prototype master tank: empty (level 0) - CrawlerLook draws its broken glass
    tanks = { { id = "e13_proto", x = 0, z = -210, r = 26, h = 30, level = 0 } },
    -- MEW in the Collector's display pod on the dais (released into the battle)
    pods = { { id = "e13_mew_pod", x = 80, z = -120, f = 270, species = 151, h = 34, free = MEW_GONE } },
    tubes = { { id = "e13_tank_feed", pts = { { -26, 90, -210 }, { -60, 90, -250 }, { -160, 90, -250 } }, r = 3 } },
  },
  spire = { deck = {
      shards = { { x = 0, z = -210, r = 26, h = 80, dir = 270 } },
      wear = {
        { 0, 60, 8, 100, kind = "worn" },
        { -60, -232, 16, 10, kind = "oil" },
        { 120, 150, 18, 12, kind = "rust" },
        { 0, 176, 30, 14, kind = "sand" },
      },
  } },   -- rayquaza6: wear on the floor (plus/spire/CrawlerLook.wear)
  npcs = {
    { id = "e13_collector", char = 144, x = 0, y = 8, z = -170, f = 180, talk = "lq17.talk_collector", name = "e13.collector_name", when = HERE },
    { id = "e13_thane", char = 57, x = -60, y = 8, z = -190, f = 150, talk = "e13.talk_thane", name = "e13.thane_name", when = HERE },
  },
  triggers = {
    { id = "e13_vault_in", x = 0, y = 0, z = 150, w = 70, d = 12, script = "e13.vault_in", when = { flag = "e13.vault_scene", is = false } },
    { id = "e13_tank_at", x = 0, y = 8, z = -178, w = 40, d = 10, script = "e13.tank", uxHint = "clue", when = { flag = "lq17.collector_gone" } },
  },
  props = {
    { id = "e13_v_isle1", piece = "crawler.case", x = -87, y = 6, z = 100, f = 0, noSeat = true },
    { id = "e13_v_isle2", piece = "crawler.case", x = 87, y = 6, z = 100, f = 0, noSeat = true },
    { id = "e13_v_isle3", piece = "crawler.case", x = -87, y = 6, z = -28, f = 0, noSeat = true },
    { id = "e13_v_isle4", piece = "crawler.case", x = 87, y = 6, z = -28, f = 0, noSeat = true },
    -- rayquaza6: the vault's own look - display cases on the plinths, the bow hatch's vault ring, pipe runs, the tank's gauge panel (crawler kit)
    { id = "e13_v_case1", piece = "crawler.case", x = -155, y = 24, z = -100, f = 90, scale = 1.0, noSeat = true },
    { id = "e13_v_case2", piece = "crawler.case", x = -155, y = 24, z = -40, f = 90, scale = 1.0, noSeat = true },
    { id = "e13_v_case3", piece = "crawler.case", x = -155, y = 24, z = 20, f = 90, scale = 1.0, noSeat = true },
    { id = "e13_v_case4", piece = "crawler.case", x = 155, y = 24, z = -100, f = 270, scale = 1.0, noSeat = true },
    { id = "e13_v_case5", piece = "crawler.case", x = 155, y = 24, z = -40, f = 270, scale = 1.0, noSeat = true },
    { id = "e13_v_case6", piece = "crawler.case", x = 155, y = 24, z = 20, f = 270, scale = 1.0, noSeat = true },
    { id = "e13_v_ring", piece = "crawler.vault_ring", x = 0, y = 0, z = -268, f = 0, scale = 1.5, solid = false, noSeat = true },
    { id = "e13_v_pipes_w", piece = "crawler.pipe_run", x = -166, y = 0, z = 110, f = 90 },
    { id = "e13_v_pipes_e", piece = "crawler.pipe_run", x = 166, y = 0, z = 110, f = 270 },
    { id = "e13_v_gauges", piece = "crawler.gauge_panel", x = 50, y = 8, z = -238, f = 0, scale = 1.0, noSeat = true },
    { id = "e13_v_cable", piece = "crawler.cable", x = -120, y = 0, z = 150, f = 0 },
    { id = "e13_case_w1", piece = "cipher_lab.steel_cylinder", x = -155, y = 24, z = -90, f = 0, scale = 0.7, noSeat = true },
    { id = "e13_case_w2", piece = "cipher_lab.steel_cylinder", x = -155, y = 24, z = 10, f = 0, scale = 0.7, noSeat = true },
    { id = "e13_case_e1", piece = "cipher_lab.steel_cylinder", x = 155, y = 24, z = -90, f = 0, scale = 0.7, noSeat = true },
    { id = "e13_case_e2", piece = "cipher_lab.steel_cylinder", x = 155, y = 24, z = 10, f = 0, scale = 0.7, noSeat = true },
    { id = "e13_vault_gen", piece = "cipher_lab.generator", x = -130, y = 0, z = -230, f = 90, scale = 0.6 },
    { id = "e13_vault_pipes", piece = "cipher_lab.machine_pipes", x = 130, y = 0, z = -230, f = 270, scale = 0.6 },
    { id = "e13_vault_lamp1", piece = "lights.barrel_lantern", x = -60, y = 0, z = 140, f = 0, solid = false },
    { id = "e13_vault_lamp2", piece = "lights.barrel_lantern", x = 60, y = 0, z = 140, f = 0, solid = false },
    { id = "e13_coat_rack", piece = "interiors.crate_stack_small", x = -70, y = 8, z = -232, f = 0, scale = 0.5, solid = false },
  },
  doors = {
    { id = "to_keepers", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e13_keepers", entry = 2 } },
  },
}
