-- COLOSSEUM+ RAYQUAZA round 5 room "plus:e13_engine": THE SAND-CRAWLER, middle deck - THE ENGINE DECK (chapter E13 "The
-- Collector", COLOSSEUM_PLUS.md 3.5 E13, 31.14). Up the stair from the hold: the crawler's engine room - the Snagem hideout's
-- engine block and the Cipher lab's generators by reference, the Under's plates and girders; ORIGINAL (plus/spire/CrawlerLook
-- + CrawlerField): THE STEAM JETS, two banks of floor vents across the deck that puff on a beat.
--   * P3 THE STEAM BANKS: each bank spans the deck between bulkheads, a jet in each gap; a puff scalds the party and throws
--     Wes back (waiting for the gap costs nothing). A VALVE WHEEL before each bank shuts it for good: WHEEL 1 (west, south of
--     bank A) shuts bank A; WHEEL 2 stands between the banks (east) and shuts bank B. Never a soft-lock: the jets only push
--     back toward where Wes came from, and every gap can be crossed on the beat.
--   * BRASK - E2's leader, the remnant's muscle - one last time at the stair up to the TOP DECK (a double, as E2).
local FLOOR = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local WALL = { room = "M4_subway_B1", mat = 14, px = { 130, 130, 124, 124 }, tile = 34 }
local BAND = { room = "M4_subway_B1", mat = 14, px = { 257, 258, 255, 40 }, tile = 60, h = 7 }
local PLATE = { room = "M4_subway_B1", mat = 10, px = { 386, 386, 126, 126 }, tile = 48 }
local VA, VB = { flag = "e13.valve_a" }, { flag = "e13.valve_b" }
local BEAT = { flag = "e13.beat_brask" }
local function bank(row, z, off, phase0)
  local out = {}
  for i, x in ipairs({ -90, 0, 90 }) do
    out[#out + 1] = { id = row .. i, x = x, z = z, r = 20, period = 3.2, dur = 1.4, phase = phase0 + i * 0.9, hurt = 0.06, off = off }
  end
  return out
end
local VENTS = {}
for _, v in ipairs(bank("a", -40, VA, 0)) do VENTS[#VENTS + 1] = v end
for _, v in ipairs(bank("b", -130, VB, 1.1)) do VENTS[#VENTS + 1] = v end
return {
  kind = "room",
  id = "plus:e13_engine",
  base = "M1_houseA_1F",
  title = "THE SAND-CRAWLER - THE ENGINE DECK",
  -- 1 = up the stair from the CARGO HOLD (south); 2 = back down from the TOP DECK (north)
  entries = { { 0, 0, 170, 180 }, { 0, 0, -226, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround)
    kind = "hall", x0 = -180, z0 = -260, x1 = 180, z1 = 200,
    wallH = 96,
    south = { h = 9, gaps = { { -20, 20 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = BAND, trim = BAND, plate = PLATE },
    walls = {
      -- the two banks' bulkheads (a gap at each jet: x -90, 0, 90) - waist-high, so they never hide Wes from the camera (polish audit)
      { -180, -46, -114, -34, 18 }, { -66, -46, -24, -34, 18 }, { 24, -46, 66, -34, 18 }, { 114, -46, 180, -34, 18 },
      { -180, -136, -114, -124, 18 }, { -66, -136, -24, -124, 18 }, { 24, -136, 66, -124, 18 }, { 114, -136, 180, -124, 18 },
      -- rayquaza6 (density 22): the drive-shaft housings flanking the south lane (the way to WHEEL 1 opens below them)
      { -44, 34, -36, 150, 12 }, { 36, 34, 44, 150, 12 },
    },
    plates = { { -110, -24, -60, 30, 0.6 }, { 80, -118, 130, -56, 0.6 } },  -- the wheels' platforms
    -- rayquaza6 (density standard 22): the engines stand on raised plinths (south), the fan / duct machinery on plinths in the
    -- north corners - no ramp up: structures the walk keeps close to
    levels = { { -170, 62, -54, 154, 10 }, { 54, 62, 170, 140, 10 }, { -180, -260, -120, -156, 10 }, { 120, -260, 180, -156, 10 } },
    clear = { 0.03, 0.025, 0.02 },
    light = { amb = { 0.6, 0.55, 0.48 }, inf = { { 0.3, 0.85, 0.4, 0.7, 0.62, 0.52 } },
      pts = { { -140, 50, 100, 1.0, 0.55, 0.3 }, { 150, 50, 100, 1.0, 0.6, 0.35 }, { 0, 60, -86, 0.8, 0.8, 0.9 }, { 0, 60, -200, 1.0, 0.7, 0.45 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 44, w = 10, d = 7, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 6, d = 3, s = "band" } },
        ledges = { { y = 56, h = 4, d = 6, s = "band" } },
        cornice = { h = 10, d = 6, s = "band" },
        skirting = { h = 7, d = 1.5, s = "plate" },
        floor = {
          grates = { { -110, -48, 110, -32, s = "band", tint = { 90, 84, 78 } }, { -110, -138, 110, -122, s = "band", tint = { 90, 84, 78 } } },
          ao = { w = 18, a = 0.55 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 116, 100, 88 } },
        apron = { depth = 140, s = "floor", tint = { 116, 106, 96 } },
      },
    },
  },
  look = {
    -- rayquaza6: oil pooled under the engines and the jets' grates, soot by the stacks' feed, scuffs down the lane
    decals = { { -90, 110, 30, 34, 0, kind = "oil", a = 0.55 }, { 90, 110, 30, 34, 0, kind = "oil", a = 0.55 }, { 0, -40, 90, 10, 0, kind = "blot", c = { 50, 46, 44 }, a = 0.4 },
      { 0, -130, 90, 10, 0, kind = "blot", c = { 50, 46, 44 }, a = 0.4 }, { 0, 60, 14, 90, 0, kind = "ruts", c = { 40, 34, 30 }, a = 0.3 }, { -150, -200, 20, 16, 0, kind = "oil", a = 0.4 } },
    cam = { dist = 300, pitch = 0.9 },
    dust = { rate = 6, x0 = -170, z0 = -250, x1 = 170, z1 = 190, h = 60, c = { 0.9, 0.85, 0.8 }, a = 0.24, wind = 1 },
    pools = { { -140, 100, 50, c = { 1.0, 0.55, 0.25 }, a = 0.24 }, { 0, -200, 50, c = { 1.0, 0.8, 0.5 }, a = 0.18 } },
    glows = { { -140, 40, 100, 20, c = { 1.0, 0.5, 0.2 }, a = 0.4, pulse = 3.5 } },
    grade = { 1.0, 0.88, 0.76, 0.06, vignette = 0.6 },
  },
  spire = { deck = { vents = VENTS,
      wear = {
        { -90, 110, 28, 36, kind = "oil" },
        { 90, 110, 28, 36, kind = "oil" },
        { 0, 60, 10, 90, kind = "worn" },
        { -150, -200, 18, 14, kind = "oil" },
        { 150, 30, 14, 10, kind = "rust" },
        { 0, -200, 30, 12, kind = "worn" },
        { -40, 170, 20, 12, kind = "sand" },
      },
  } },
  -- the two VALVE WHEELS (drawn: UmbralLook's wheels; a quarter turn shows the bank shut)
  umbral = {
    wheels = {
      { id = "e13_w1", x = -86, y = 26, z = 4, var = "e13.wa", default = 0 },
      { id = "e13_w2", x = 106, y = 26, z = -86, var = "e13.wb", default = 0 },
    },
  },
  npcs = {
    { id = "e13_brask", char = 113, x = 0, y = 0, z = -196, f = 0, talk = "e13.talk_brask", name = "e13.brask_name", when = { flag = "e13.brask_gone", is = false } },
  },
  triggers = {
    { id = "e13_engine_in", x = 0, y = 0, z = 150, w = 70, d = 12, script = "e13.engine_in", when = { flag = "e13.engine_scene", is = false } },
    { id = "e13_wheel1_at", x = -86, y = 0, z = 14, w = 16, d = 10, script = "e13.wheel1", uxHint = "hand" },
    { id = "e13_wheel2_at", x = 106, y = 0, z = -76, w = 16, d = 10, script = "e13.wheel2", uxHint = "hand" },
    { id = "e13_engine_aid", x = 150, y = 0, z = 160, w = 12, d = 12, script = "e13.first_aid", uxHint = "heal" },
  },
  props = {
    -- polishC: THE STAIR UP to the top deck (the warp stood on a bare north wall)
    { id = "pc_deck_stair", piece = "bk_snagem.stairs", x = 0, y = 0, z = -246, f = 0, scale = 1.0, solid = false },
    { id = "pc_deck_lamp", piece = "lights.barrel_lantern", x = 22, y = 0, z = -244, f = 0, solid = false },
    -- rayquaza6: the engine deck's machinery - two V engines, pipe runs, gauge panels, a cable reel, vents (crawler kit)
    { id = "e13_v_engine_w", piece = "crawler.piston", x = -90, y = 10, z = 110, f = 0, scale = 1.35, noSeat = true },
    { id = "e13_v_engine_e", piece = "crawler.piston", x = 90, y = 10, z = 110, f = 0, scale = 1.35, noSeat = true },
    { id = "e13_e_pipes_w", piece = "crawler.pipe_run", x = -176, y = 0, z = -80, f = 90 },
    { id = "e13_e_pipes_e", piece = "crawler.pipe_run", x = 176, y = 0, z = 60, f = 270 },
    { id = "e13_e_pipes_n", piece = "crawler.pipe_run", x = -100, y = 0, z = -256, f = 0 },
    { id = "e13_e_pipes_n2", piece = "crawler.pipe_run", x = 100, y = 0, z = -256, f = 0 },
    { id = "e13_e_gauges1", piece = "crawler.gauge_panel", x = -120, y = 0, z = 14, f = 0 },
    { id = "e13_e_gauges2", piece = "crawler.gauge_panel", x = 140, y = 0, z = -80, f = 270 },
    { id = "e13_e_gauges3", piece = "crawler.gauge_panel", x = -60, y = 0, z = -230, f = 0 },
    { id = "e13_e_cable", piece = "crawler.cable", x = 60, y = 0, z = 170, f = 0 },
    { id = "e13_e_vent", piece = "crawler.vent", x = -60, y = 0, z = 180, f = 0 },
    { id = "e13_engine_block", piece = "snagem.hideout_engine", x = -150, y = 10, z = 104, f = 90, scale = 0.32, noSeat = true },
    { id = "e13_gen1", piece = "cipher_lab.generator", x = 150, y = 10, z = 104, f = 270, scale = 0.7, noSeat = true },
    { id = "e13_gen_pipes", piece = "cipher_lab.machine_pipes", x = 150, y = 0, z = 30, f = 270, scale = 0.55 },
    { id = "e13_fan", piece = "cipher_lab.fan_frame", x = -150, y = 10, z = -200, f = 90, scale = 0.6, noSeat = true },
    { id = "e13_duct", piece = "cipher_lab.duct_block", x = 150, y = 10, z = -200, f = 270, scale = 0.6, noSeat = true },
    { id = "e13_vent_a1", piece = "cipher_lab.floor_vent", x = -90, y = 0, z = -40, f = 0, scale = 0.6, solid = false },
    { id = "e13_vent_a2", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = -40, f = 0, scale = 0.6, solid = false },
    { id = "e13_vent_a3", piece = "cipher_lab.floor_vent", x = 90, y = 0, z = -40, f = 0, scale = 0.6, solid = false },
    { id = "e13_vent_b1", piece = "cipher_lab.floor_vent", x = -90, y = 0, z = -130, f = 0, scale = 0.6, solid = false },
    { id = "e13_vent_b2", piece = "cipher_lab.floor_vent", x = 0, y = 0, z = -130, f = 0, scale = 0.6, solid = false },
    { id = "e13_vent_b3", piece = "cipher_lab.floor_vent", x = 90, y = 0, z = -130, f = 0, scale = 0.6, solid = false },
    { id = "e13_wheel1_post", piece = "cipher_lab.pipe_post_a", x = -100, y = 0, z = 4, f = 0, scale = 0.6, solid = false },
    { id = "e13_wheel2_post", piece = "cipher_lab.pipe_post_a", x = 120, y = 0, z = -86, f = 0, scale = 0.6, solid = false },
    { id = "e13_engine_aidbox", piece = "interiors.crate_stack_small", x = 160, y = 0, z = 170, f = 0, scale = 0.6, solid = false },
    { id = "e13_engine_lamp1", piece = "lights.barrel_lantern", x = -40, y = 0, z = 170, f = 0, solid = false },
    { id = "e13_engine_lamp2", piece = "lights.barrel_lantern", x = 40, y = 0, z = -220, f = 0, solid = false },
    { id = "e13_engine_drums", piece = "under.barrels_pair", x = -150, y = 0, z = -90, f = 0, scale = 0.6, solid = false },
  },
  doors = {
    { id = "to_hold", x = 0, y = 0, z = 222, r = 10, to = { room = "plus:e13_hold", entry = 2 } },
    { id = "to_deck", x = 0, y = 0, z = -250, r = 12, to = { room = "plus:e13_deck", entry = 1 }, when = BEAT },
  },
}
