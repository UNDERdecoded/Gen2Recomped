-- COLOSSEUM+ KYOGRE round 8 room "plus:wreck_hold": THE FLOODED HOLD of the poachers' wreck (LQ07). The hull lies tilted, so
-- the hold's floor steps down to starboard into black seawater (the lake over the low side; nothing to SURF - a draw-only
-- sheet); a catwalk of lashed crates and fallen beams runs aft along the high (port) side to RELL's CABIN door. DECKHAND
-- BRINE guards the catwalk. Pieces by reference.
local PLANK = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 } -- kyogre8 played: M3_out's strip drew as green turf; the dock planks (lq09_dock)
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local POOL = { { 10, -180 }, { 110, -150 }, { 120, -20 }, { 104, 110 }, { 40, 150 }, { 20, 150 }, { 20, 40 }, { 0, -60 } } -- kyogre11: the pool meets the catwalk's own edge (a rock sliver between them drew a 90 u face strip folded over the pool - the dark wedge)
local WOOD_PE = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 12 } -- polishE2: the Under's dock planks (one board per tile; the PLANK rect is the subway's grey steel grid)
return {
  kind = "room",
  id = "plus:wreck_hold",
  base = "M1_houseA_1F",
  title = "THE FLOODED HOLD",
  densityClass = "interior", -- kyogre11: a ship's inside (built as a hull, doc 22 interior), not a winding cave
  entries = { { -30, 12, 120, 180 }, { -40, 12, -150, 0 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -160, z0 = -220, x1 = 160, z1 = 360,
    wallH = -2,
    dress = { floor = WOOD_PE, wall = WOOD_PE, trim = WOOD_PE, plate = WOOD_PE },
    clear = { 0.02, 0.03, 0.04 },
    -- kyogre11 (build-right: no warp on a blank wall): the cabin door framed in the aft bulkhead (polish/DoorwayB) with a door
    -- panel that opens as Wes comes (hm/HmDoor) and the stop -> open -> walk-in (polish/DoorStepB)
    polish = { doorways = { { x = -40, z = -183, y = 12, f = 0, kind = "door", w = 26, h = 30, depth = 9, s = "wall", s2 = "floor" } } }, -- cpdoor1: depth 9 (was 4: the hull's curve stood in the doorway)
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
      face = { h = 90, over = 0, open = false, noLip = true, back = 20, amp = 4, scale = 30, low = 12, lowCrown = 20, tile = 36, tex = WOOD_PE, crownTex = WOOD_PE,
        tint = { 150, 118, 88 }, topDark = 0.4, seed = 93, strata = { period = 8, amp = 0.6, seam = 0.4, wave = 1 } },
      ledge = { amp = 1, tex = WOOD_PE, tint = { 150, 120, 90 } },
    },
    lake = { water = {}, sheets = { POOL }, y = 6, minY = 0.4 },
    glows = { { 70, 4, 0, 16, c = { 0.3, 0.6, 0.9 }, pulse = 0.6 }, { -40, 40, -190, 8, c = { 1.0, 0.7, 0.4 } } },

  },
  look = { cam = { dist = 230, pitch = 0.84 } },
  npcs = {
    { id = "lq07_brine", char = 27, x = -40, y = 12, z = -40, f = 0, trainer = "lq07.brine", sight = 70, name = "lq07.brine_name", when = { flag = "lq07.asked" } },
  },
  obstacles = {
    -- kyogre11: THE TOPPLED CARGO - RELL pulled the lashed crates down across the catwalk behind him (TYPE PUZZLE: FIGHTING smashes
    -- it; the ORRE RANGERS' loan POKeMON when nobody can - never a soft-lock)
    { id = "lq07_cargo", kind = "type", thing = "heavy_crate", x = -50, y = 12, z = -132, f = 0, w = 118, d = 16, h = 22, flag = "lq07.cargo", look = "lq07.tp_cargo", when = { flag = "lq07.rell_ran" } },
  },
  triggers = {
    { id = "lq07_hold_in", x = -30, y = 12, z = 100, w = 50, d = 16, h = 30, script = "lq07.hold", walkIn = true, --[[ kyogre11: a contact event (arrival / scene; touchtext1) ]] when = { flag = "lq07.seen_hold", is = false } },
  },
  props = {
    { id = "pe2_d1_1", piece = "pyrite.crate_stack_a", x = -31, y = 12, z = 0, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "under.barrels_pair", x = -15, y = 12, z = 6, f = 30, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "original2.rope_coil", x = -45, y = 12, z = 8, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "pyrite.crate_stack_a", x = -28, y = 12, z = 59, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "under.barrels_pair", x = -12, y = 12, z = 65, f = 30, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "original2.rope_coil", x = -42, y = 12, z = 67, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "h_crates1", piece = "pyrite.crate_stack_a", x = -90, y = 12, z = 60, f = 10, scale = 0.8 },
    { id = "h_crates2", piece = "pyrite.crates_barrel", x = -88, y = 12, z = -158, f = 20, scale = 0.8 }, -- kyogre11: Pyrite crates behind the toppled cargo (were the Cipher lab's metal crates, in its way)
    { id = "k11_ladder", piece = "ship_k11.companion_ladder", x = -14, y = 12, z = 154, f = 0, solid = false }, -- kyogre11: the companion ladder up to the deck's hatch (an original model)
    { id = "h_barrels", piece = "interiors.barrels_crate", x = 0, y = 12, z = 120, f = 0 },
    { id = "h_lamp1", piece = "lights.barrel_lantern", x = -60, y = 12, z = 130, f = 0, solid = false },
    { id = "h_lamp2", piece = "lights.barrel_lantern", x = -60, y = 12, z = -170, f = 0, solid = false },
    { id = "h_nets", piece = "original2.net_rack", x = 70, y = 12, z = 60, f = 90, solid = false },
    { id = "h_float", seat = false, piece = "original2.buoy", x = 90, y = 4, z = -100, f = 0, solid = false },
  },
  doors = {
    { id = "to_deck", x = -30, y = 12, z = 146, r = 10, to = { room = "plus:wreck_deck", entry = 2 } }, -- kyogre11: at the companion ladder's foot
    { id = "to_cabin", x = -40, y = 12, z = -176, r = 10, to = { room = "plus:wreck_cabin", entry = 1 },
      look = { room = "S2_building_1F_2", set = 3, x = -40, y = 12, z = -182, f = 0 }, stepIn = true }, -- kyogre11: the Snagem crew's own door in the bulkhead opens, Wes walks in (hm/HmDoor, polish/DoorStepB)
  },
}
