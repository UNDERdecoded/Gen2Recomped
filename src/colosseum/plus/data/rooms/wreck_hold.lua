-- COLOSSEUM+ KYOGRE round 8 room "plus:wreck_hold": THE FLOODED HOLD of the poachers' wreck (LQ07). The hull lies tilted, so
-- the hold's floor steps down to starboard into black seawater (the lake over the low side; nothing to SURF - a draw-only
-- sheet); a catwalk of lashed crates and fallen beams runs aft along the high (port) side to RELL's CABIN door. DECKHAND
-- BRINE guards the catwalk. Pieces by reference.
local PLANK = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 } -- kyogre8 played: M3_out's strip drew as green turf; the dock planks (lq09_dock)
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local POOL = { { 30, -160 }, { 110, -150 }, { 120, -20 }, { 104, 110 }, { 40, 130 }, { 20, 0 } }
return {
  kind = "room",
  id = "plus:wreck_hold",
  base = "M1_houseA_1F",
  title = "THE FLOODED HOLD",
  entries = { { -30, 12, 120, 180 }, { -40, 12, -150, 0 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -160, z0 = -220, x1 = 160, z1 = 360,
    wallH = -2,
    dress = { floor = PLANK, wall = PLANK, trim = PLANK, plate = PLANK },
    clear = { 0.02, 0.03, 0.04 },
    light = { amb = { 0.36, 0.38, 0.42 }, inf = { { 0.2, 0.9, 0.3, 0.4, 0.42, 0.46 } },
      pts = { { -40, 40, 100, 1.0, 0.7, 0.4, k = { 1, 0.004, 0.0001 } }, { -40, 40, -120, 1.0, 0.7, 0.4, k = { 1, 0.004, 0.0001 } }, { 70, 30, 0, 0.4, 0.6, 0.9, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {
        { "poly", h = 12, pts = { { -100, 150 }, { 20, 150 }, { 20, 40 }, { 0, -60 }, { 10, -180 }, { -100, -180 }, { -110, -40 } } }, -- the port catwalk
        { "poly", h = 0, pts = POOL },                                                                                                    -- the flooded starboard side
        { "disc", 70, -60, 18, h = 12 }, { "disc", 80, 60, 16, h = 12 },                                                                  -- crate islands
      },
      ramps = {},
      face = { h = 90, over = 0, open = false, noLip = true, back = 20, amp = 4, scale = 30, low = 12, lowCrown = 20, tile = 36, tex = PLANK, crownTex = PLANK,
        tint = { 150, 118, 88 }, topDark = 0.4, seed = 93, strata = { period = 8, amp = 0.6, seam = 0.4, wave = 1 } },
      ledge = { amp = 1, tex = PLANK, tint = { 150, 120, 90 } },
    },
    lake = { water = {}, sheets = { POOL }, y = 6, minY = 0.4 },
    glows = { { 70, 4, 0, 16, c = { 0.3, 0.6, 0.9 }, pulse = 0.6 }, { -40, 40, -190, 8, c = { 1.0, 0.7, 0.4 } } },
  },
  look = { cam = { dist = 230, pitch = 0.84 } },
  npcs = {
    { id = "lq07_brine", char = 27, x = -40, y = 12, z = -40, f = 0, trainer = "lq07.brine", sight = 70, name = "lq07.brine_name", when = { flag = "lq07.asked" } },
  },
  triggers = {
    { id = "lq07_hold_in", x = -30, y = 12, z = 100, w = 50, d = 16, h = 30, script = "lq07.hold", when = { flag = "lq07.seen_hold", is = false } },
  },
  props = {
    { id = "h_crates1", piece = "pyrite.crate_stack_a", x = -90, y = 12, z = 60, f = 10, scale = 0.8 },
    { id = "h_crates2", piece = "cipher_lab.metal_crates", x = -80, y = 12, z = -120, f = 0, scale = 0.8 },
    { id = "h_barrels", piece = "interiors.barrels_crate", x = 0, y = 12, z = 120, f = 0 },
    { id = "h_lamp1", piece = "lights.barrel_lantern", x = -60, y = 12, z = 130, f = 0, solid = false },
    { id = "h_lamp2", piece = "lights.barrel_lantern", x = -60, y = 12, z = -170, f = 0, solid = false },
    { id = "h_nets", piece = "original2.net_rack", x = 70, y = 12, z = 60, f = 90, solid = false },
    { id = "h_float", seat = false, piece = "original2.buoy", x = 90, y = 4, z = -100, f = 0, solid = false },
  },
  doors = {
    { id = "to_deck", x = -30, y = 12, z = 144, r = 10, to = { room = "plus:wreck_deck", entry = 2 } },
    { id = "to_cabin", x = -40, y = 12, z = -176, r = 10, to = { room = "plus:wreck_cabin", entry = 1 } },
  },
}
