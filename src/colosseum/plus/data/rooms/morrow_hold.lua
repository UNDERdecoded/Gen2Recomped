-- COLOSSEUM+ KYOGRE round 9 room "plus:morrow_hold": THE STORM-SHIP'S HOLD (LQ08 "Silver in the Storm"). Up the ladder from
-- the air cave through the breach in the keel: CAPTAIN MORROW's dry hold, drawn as the inside of a ship (ocean/OceanHull
-- `inner`: planked sides rising from a planked floor, frames and knees, beams across overhead) - the walk is the hull's own
-- outline. Cages of caught POKeMON forward, BOSUN GAFF by the stores, and aft under the open hatch LUGIA chained at the
-- mast's foot (an OceanField captive; chains - legends/LegendLook). MORROW stands before it.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local LUGIA_IN = { flag = "lq08.done", is = false }
local WOOD_PE = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 12 } -- polishE2: the Under's dock planks (one board per tile; the PLANK rect is the subway's grey steel grid)
return {
  kind = "room",
  id = "plus:morrow_hold",
  base = "M1_houseA_1F",
  title = "THE STORM-SHIP'S HOLD",
  densityClass = "interior", -- kyogre11: a ship's inside (built as a hull, doc 22 interior), not a winding cave
  -- 1 = up the ladder from the air cave (the breach in the keel, aft-starboard... the stern end)
  entries = { { 0, 0, 178, 180 } }, -- kyogre11: in from the breach (moved north out from under the stern bulkhead, which hid it from the camera)
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -130, z0 = -300, x1 = 130, z1 = 300,
    wallH = -2,
    dress = { floor = WOOD_PE, wall = ROCK, trim = ROCK, plate = WOOD_PE }, -- polishE2: planked (was sand / Phenac paving under the hold)
    clear = { 0.02, 0.02, 0.03 },
    light = { amb = { 0.4, 0.38, 0.36 }, inf = { { 0.2, 0.9, 0.3, 0.46, 0.42, 0.38 } },
      pts = { { 0, 50, 120, 1.0, 0.72, 0.42, k = { 1, 0.004, 0.0001 } }, { 0, 60, -60, 1.0, 0.75, 0.45, k = { 1, 0.004, 0.0001 } }, { 0, 90, -210, 0.7, 0.8, 1.0, k = { 1, 0.003, 0.0001 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2, simplify = 5, smoothTops = true,
      areas = {}, -- (the walk: the hull's outline, added by OceanShape from ocean.hull.walk)
      face = { h = 1, over = 0, open = true, noLip = true, back = 4, amp = 0, scale = 30, low = 1, lowCrown = 1, tile = 40, tex = ROCK, crownTex = ROCK, tint = { 90, 70, 50 }, topDark = 0.6, seed = 103 },
      ledge = { amp = 0, tex = ROCK, tint = { 120, 90, 60 } },
    },
    hull = {
      ship = { 0, -270, 250, 96, { n = 22, bow = 0.36, teeth = 1, bite = 0 } },
      list = { -96, 0, 96, 0 }, off = 0.3, plank = 9, seam = 60,
      walk = { inset = 5, rise = 99 },
      inner = { h = 70, rib = 32 },
      crates = { { -60, 60, 16, 16, 14, 10, stack = true }, { -66, 100, 14, 14, 12, -12 }, { 62, 80, 16, 14, 12, 20, stack = true },
        { 58, -20, 14, 14, 12, 5 }, { -58, -60, 14, 14, 12, -20 } },
      hatches = {}, -- kyogre11: the breach in the keel is an original model now (ship_k11.keel_breach), not a deck hatch's dark quad
    },
    captives = { { id = "lugia", species = 249, x = 0, y = 0, z = -160, f = 0, mh = 46, --[[ kyogre10: clear of the mast column, the lamps and the walls ]] when = LUGIA_IN } },
    glows = { { 0, 70, -160, 26, c = { 0.75, 0.85, 1.0 }, pulse = 0.5, when = LUGIA_IN }, { 0, 6, 212, 10, c = { 0.3, 0.55, 0.8 } } },
    shafts = { { 0, -160, 40, y0 = 0, y1 = 200 } },
  },
  look = {
    cam = { dist = 250, pitch = 0.86 },
    chains = { { a = { -36, 2, -196 }, b = { -8, 30, -162 }, sag = 4 }, { a = { 36, 2, -196 }, b = { 8, 30, -162 }, sag = 4 }, { a = { 0, 2, -234 }, b = { 0, 40, -170 }, sag = 3 } },
  },
  npcs = {
    { id = "lq08_gaff", char = 27, x = -30, y = 0, z = 20, f = 0, trainer = "lq08.gaff", sight = 90, name = "lq08.gaff_name", when = { flag = "lq08.asked" } },
    { id = "lq08_morrow", char = 92, x = 36, y = 0, z = -96, f = 0, talk = "lq08.talk_morrow", name = "lq08.morrow_name", when = { all = { { flag = "lq08.asked" }, { flag = "lq08.done", is = false } } } },
  },
  triggers = {
    { id = "lq08_hold_in", x = 0, y = 0, z = 150, w = 90, d = 20, h = 30, script = "lq08.hold", walkIn = true, --[[ kyogre11: a contact event (arrival / scene; touchtext1) ]] when = { flag = "lq08.seen_hold", is = false } },
    -- kyogre11: LUGIA's SEALED HEART (7.7): by the broken chains at the mast's foot, once LUGIA is snagged - the Light ritual (one
    -- RADIANT or three LIGHT POKeMON standing) opens it here (A only; the Relic Stone's ritual works too)
    { id = "lq08_heart", x = 0, y = 0, z = -196, w = 40, d = 14, h = 30, script = "lq08.heart", walkIn = false, --[[ kyogre11: A only (touchtext1) ]] uxHint = { icon = "light", spent = { flag = "lq08.unsealed" } },
      when = { all = { { flag = "lq08.done" }, { flag = "lq08.unsealed", is = false } } } },
  },
  props = {
    { id = "pe2_d1_1", piece = "pyrite.crate_stack_a", x = 12, y = 0, z = 16, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "under.barrels_pair", x = 28, y = 0, z = 22, f = 30, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "original2.rope_coil", x = -2, y = 0, z = 24, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "pyrite.crate_stack_a", x = -17, y = 0, z = 67, f = 10, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "under.barrels_pair", x = -1, y = 0, z = 73, f = 30, scale = 0.8 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "original2.rope_coil", x = -31, y = 0, z = 75, f = 0, solid = false }, -- polishE2: density (REF11 near / walk)
    { id = "h_mast", piece = "ship_k11.mast_foot", x = 0, y = 0, z = -258, f = 0, scale = 0.8 }, -- kyogre11: the mast's foot, fife rail and pins (an original model; was a stone ruin column)
    { id = "k11_breach", piece = "ship_k11.keel_breach", x = 0, y = 0, z = 212, f = 0, solid = false }, -- kyogre11: the breach in the keel, the rope ladder going down to the air cave
    { id = "h_cage1", piece = "snagem.scrap_bars", x = -60, y = 0, z = -100, f = 90 },
    { id = "h_cage2", piece = "snagem.scrap_bars", x = 62, y = 0, z = -100, f = 270 },
    { id = "h_cage3", piece = "snagem.scrap_bars", x = -62, y = 0, z = -40, f = 90 },
    { id = "h_barrels", piece = "pyrite.barrel_group", x = 60, y = 0, z = 140, f = 0 },
    { id = "h_barrel2", piece = "pyrite.barrel_lying", x = -56, y = 0, z = 150, f = 30, solid = false },
    { id = "h_lamp1", piece = "lights.barrel_lantern", x = -40, y = 0, z = 180, f = 0, solid = false },
    { id = "h_lamp2", piece = "lights.barrel_lantern", x = 40, y = 0, z = -40, f = 0, solid = false },
    { id = "h_lamp3", piece = "lights.barrel_lantern", x = -60, y = 0, z = -232, f = 0, solid = false },
    { id = "h_nets", piece = "original2.net_rack", x = 64, y = 0, z = 30, f = 270, solid = false },
    { id = "h_clamp", piece = "cipher_lab.floor_clamp", x = 0, y = 0, z = -236, f = 0, scale = 1.2, solid = false },
  },
  finds = {
    { id = "hold_f1", x = 62, z = 80, item = 19, n = 1, hidden = true },   -- FULL RESTORE (behind the stores)
  },
  doors = {
    { id = "to_cave", x = 0, y = 0, z = 212, r = 12, --[[ kyogre11: at the breach ]] to = { room = "plus:whirl_cave", entry = 2 } },
  },
}
