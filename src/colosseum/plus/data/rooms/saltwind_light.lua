-- COLOSSEUM+ KYOGRE round 6 room "plus:saltwind_light": THE ISLES LIGHTHOUSE, inside (E5 SALTWIND; SQ53 "Lighthouse
-- Keeper"). A round keeper's room (0) and, up the north stair, THE LAMP ROOM (40): the old lamp in the middle and three
-- brass MIRRORS round it - PUZZLE 1 (THE MIRRORS): each mirror turns a quarter at a time; the beam runs lamp -> mirror 1 ->
-- mirror 2 -> mirror 3 -> the seaward window, and where it stops says which mirror is wrong (never a lock). Lit, the beam
-- falls on the reef and shows the raiders' path across it (saltwind_isles' lock `reef_dark`). KEEPER BRAM (SQ53).
-- Pieces by reference (the walls the Isles' rock and Phenac's paving).
local STONE = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 24 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
return {
  kind = "room",
  id = "plus:saltwind_light",
  base = "M1_houseA_1F",
  title = "ISLES LIGHTHOUSE",
  entries = { { 0, 0, 80, 180 }, { 0, 40, -80, 0 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -140, z0 = -200, x1 = 140, z1 = 260,
    wallH = -2,
    dress = { floor = PAVE, wall = STONE, trim = STONE, plate = PAVE },
    clear = { 0.05, 0.06, 0.08 },
    light = { amb = { 0.5, 0.5, 0.54 }, inf = { { 0.2, 0.9, 0.3, 0.6, 0.58, 0.52 } },
      pts = { { 0, 40, 40, 1.0, 0.8, 0.5, k = { 1, 0.004, 0.0001 } }, { 0, 90, -110, 1.0, 0.9, 0.6, k = { 1, 0.003, 0.00008 } } } },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2,
      areas = {
        { "disc", 0, 40, 66, h = 0 },                                            -- the keeper's room
        { "poly", h = 0, pts = { { -40, 96 }, { 40, 96 }, { 22, 122 }, { -22, 122 } } }, -- the porch
        { "disc", 0, -116, 62, h = 40 },                                         -- THE LAMP ROOM
      },
      ramps = { { -18, -60, 18, -20, 40, 0, axis = "z" } },                     -- the north stair
      face = { h = 120, over = 0, open = false, noLip = true, back = 20, amp = 4, scale = 30, low = 16, lowCrown = 30, tile = 24, tex = STONE, crownTex = STONE,
        tint = { 226, 222, 212 }, topDark = 0.3, seed = 83, strata = { period = 20, amp = 0.5, seam = 0.25, wave = 1 } },
      ledge = { amp = 1, tex = STONE, tint = { 230, 226, 214 } },
    },
    glows = {
      { 0, 70, -116, 16, c = { 1.0, 0.92, 0.6 }, pulse = 0.5, when = { flag = "e5.lit" } },
      { 0, 54, -116, 6, c = { 1.0, 0.8, 0.5 } },
      { 56, 60, -116, 10, c = { 1.0, 0.92, 0.6 }, when = { flag = "e5.lit" } },
    },
  },
  look = { cam = { dist = 230, pitch = 0.86 } },
  obstacles = {
    { id = "light_window", kind = "sign", x = 56, y = 40, z = -116, f = 270, look = "e5.window", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "sq53_bram", char = 14, x = -36, y = 0, z = 30, f = 60, talk = "sq53.talk_bram", name = "sq53.bram_name", when = { flag = "sq53.done", is = false } },
    { id = "lq06_bram", char = 14, x = -36, y = 0, z = 30, f = 60, talk = "lq06.talk_bram", name = "sq53.bram_name", when = { flag = "sq53.done" } }, -- kyogre7: LQ06's giver once SQ53 is done
  },
  triggers = {
    { id = "e5_mirror1", x = -34, y = 40, z = -96, w = 16, d = 14, h = 30, script = "e5.mirror1" },
    { id = "e5_mirror2", x = 0, y = 40, z = -156, w = 16, d = 14, h = 30, script = "e5.mirror2" },
    { id = "e5_mirror3", x = 34, y = 40, z = -96, w = 16, d = 14, h = 30, script = "e5.mirror3" },
  },
  props = {
    { id = "l_lamp", piece = "lights.glass_lamp", x = 0, y = 40, z = -118, f = 0, scale = 2.2 },
    -- cpmap1: the lamp's three MIRRORS on their mounts (were small marble pillars standing on their dark baked reflection)
    { id = "l_m1", piece = "brightvein.prism", x = -44, y = 40, z = -104, f = 60, coll = { "cyl", r = 3 } },
    { id = "l_m2", piece = "brightvein.prism", x = 0, y = 40, z = -168, f = 0, coll = { "cyl", r = 3 } },
    { id = "l_m3", piece = "brightvein.prism", x = 44, y = 40, z = -104, f = 300, coll = { "cyl", r = 3 } },
    { id = "k_desk", piece = "interiors.desk", x = 30, y = 0, z = 20, f = 0 },
    { id = "k_bed", piece = "interiors.bed_teal", x = -50, y = 0, z = 70, f = 90 },
    { id = "k_shelf", piece = "interiors.tv_bookcase", x = 44, y = 0, z = 70, f = 270 },
    { id = "k_rope", piece = "original2.rope_coil", x = -40, y = 0, z = -6, f = 0, solid = false },
    { id = "k_lamp", piece = "lights.glass_lamp", x = 50, y = 0, z = 40, f = 0, solid = false },
  },
  doors = {
    { id = "to_isles", x = 0, y = 0, z = 118, r = 12, to = { room = "plus:saltwind_isles", entry = 2 } },
  },
}
