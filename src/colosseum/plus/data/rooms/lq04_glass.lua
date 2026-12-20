-- COLOSSEUM+ GROUDON round 1 room "plus:lq04_glass": THE DEEP LAVA CAVERN, zone 3 - THE OBSIDIAN HALL (LQ04 "The Dry
-- Season", COLOSSEUM_PLUS.md 22). A hall where the magma ran and froze to black glass: OBSIDIAN RIDGES and spires (LegendLook
-- rock in Mt. Battle's dark magma-cavern face, the disc's magma spires by reference), the floor split by GLOWING CRACKS,
-- heat shimmer and embers (TownFx), COLD SEEPS where water bleeds out of the walls (steam, a blue-grey pool of mist).
-- PUZZLE 3 - THE HEAT (plus/lava LavaField / LavaLook, the HEAT METER on screen): the meter fills on the hall's hot ground
-- and drains in a seep; at the top the heat drives Wes back to the last seep (10 % max HP from each standing POKeMON, never
-- a faint). The ridges make the way a long walk: seep 0 (the arch) -> seep 1 (west) -> past LIEUTENANT VARGA (+ Shadow
-- MAGCARGO) -> seep 2 (east) -> THE LONG STRETCH round two ridges to the exit seep, longer than a plain lead can stand. The
-- LEAD's rate: LIGHT x0.6, RADIANT x0.45, a WATER type x0.55, a LIGHT-or-better WATER type x0.4 (LavaRules.heatMult; the
-- Light read is LightRules.tier). Without one the meter always tops out on the long stretch - never a soft-lock (seep 2 is
-- always reachable, the way back is always open).
-- The progress runs TOWARD THE CAMERA (in from the sluice gallery by the north arch; out by the south porch to the lab).
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
local PLATE = { room = "D2_magma_1", mat = 1, px = { 180, 884, 236, 76 }, tile = 30 }
return {
  kind = "room",
  id = "plus:lq04_glass",
  base = "M1_houseA_1F",
  title = "OBSIDIAN HALL",
  -- 1 = in from the sluice gallery (the north arch, facing the camera); 2 = back from the lab (the exit seep)
  entries = { { 0, 0, -262, 0 }, { 0, 0, 230, 180 } },
  ground = {
    kind = "cave", x0 = -180, z0 = -300, x1 = 180, z1 = 260,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = ROCK, wall = WALL, trim = WALL, plate = PLATE },
    clear = { 0.09, 0.03, 0.02 },
    light = { amb = { 0.36, 0.26, 0.24 }, inf = { { 0.2, 0.9, 0.3, 0.46, 0.33, 0.27 } },
      pts = { { -120, 20, -140, 0.4, 0.5, 0.7, k = { 1, 0.004, 0.0001 } }, { 110, 20, -40, 0.4, 0.5, 0.7, k = { 1, 0.004, 0.0001 } },
        { 0, 20, 225, 0.4, 0.5, 0.7, k = { 1, 0.004, 0.0001 } }, { 0, 20, -250, 0.45, 0.5, 0.65, k = { 1, 0.004, 0.0001 } },
        { 60, 14, -190, 1.0, 0.42, 0.14, k = { 1, 0.004, 0.00008 } }, { -60, 14, -90, 1.0, 0.42, 0.14, k = { 1, 0.004, 0.00008 } },
        { -40, 14, 30, 1.0, 0.42, 0.14, k = { 1, 0.004, 0.00008 } }, { 40, 14, 140, 1.0, 0.42, 0.14, k = { 1, 0.004, 0.00008 } } },
      fog = { 240, 900, 0.15, 0.05, 0.03 } },
    terrain = {
      surfaces = { rock = ROCK, bank = BANK, ash = ROCK },
      sink = 6,
      lumps = {
        { x = -166, z = -260, r = 14, h = 14 }, { x = 166, z = -250, r = 14, h = 14 }, { x = -166, z = 200, r = 14, h = 12 }, { x = 166, z = 210, r = 14, h = 12 },
        { x = 166, z = -120, r = 10, h = 10 }, { x = -166, z = 100, r = 10, h = 9 },
      },
    },
    polish = {
      faces = { inset = 5, peaks = 22, tint = { 150, 120, 116 } }, scree = { n = 2, r = 6, h = 5 }, -- groudon1: the shape's rock walls skinned (polish/PolishTerrain)
      patches = { { x = 0, z = -250, r = 40, s = "bank", tint = { 120, 130, 140 } }, { x = -120, z = -140, r = 30, s = "bank", tint = { 120, 130, 140 } },
        { x = 110, z = -40, r = 30, s = "bank", tint = { 120, 130, 140 } }, { x = 0, z = 225, r = 40, s = "bank", tint = { 120, 130, 140 } } },
    },
  },
  -- the user's rule (2026-12-18, "rooms like the Pyrite caves"): ONE WINDING PASSAGE through black glass (plus/lava/
  -- LavaShape, rock fill: tall obsidian behind the path, low on the camera side), widening into the four cold-seep
  -- chambers, a side passage to a dead-end nook; the long stretch winds east, down and back west round two spurs
  shape = {
    cell = 8, fill = "rock", every = 3, tall = 48, low = 14,
    paths = {
      { pts = { { 0, -280 }, { -60, -242 }, { -120, -200 }, { -120, -140 }, { -60, -152 }, { 20, -160 }, { 80, -140 }, { 120, -92 }, { 110, -40 },
          { 130, 0 }, { 128, 90 }, { 60, 112 }, { -60, 90 }, { -140, 112 }, { -146, 176 }, { -70, 202 }, { 0, 226 }, { 0, 282 } },
        w = { 50, 46, 48, 52, 44, 50, 54, 46, 52, 44, 48, 50, 44, 50, 46, 52, 56, 50 } },
      { pts = { { -120, -140 }, { -150, -90 }, { -160, -40 } }, w = { 40, 34, 40 } },   -- the side passage to the nook
    },
    discs = { { 0, -252, 36 }, { -120, -140, 34 }, { 110, -40, 34 }, { 0, 226, 40 }, { -160, -40, 28 } },
  },
  look = {
    cam = { dist = 250, pitch = 0.8 },
    cave = {
      pts = { { -180, 270 }, { -180, 100 }, { -180, -100 }, { -176, -240 }, { -150, -298 }, { -20, -302 }, { 20, -302 }, { 150, -298 },
        { 176, -240 }, { 180, -100 }, { 180, 100 }, { 180, 270 } },
      h = 190, over = 12, amp = 18, scale = 26, foot = 4, tile = 60, seed = 47, drips = 30,
      tex = WALL, crownTex = WALL, crown = 210, tint = { 150, 120, 120 }, topDark = 0.92,
      lip = { pts = { { -190, -26 }, { 26, 190 } }, z = 264, h = 6, r = 8 },
      apron = { z = 262, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    alcoveTex = WALL,
    alcoves = { { x = 0, z = -300, f = 0, w = 22, h = 34, sill = 0, open = true } },
    rockTex = WALL,
    -- the cold seeps: blue-grey steam rising off the water bleeding out of the walls
    mist = { { 0, -250, 34, y = 2, c = { 0.55, 0.62, 0.7 }, a = 0.2, rise = 5, top = 60 }, { -120, -140, 28, y = 2, c = { 0.55, 0.62, 0.7 }, a = 0.2, rise = 5, top = 60 },
      { 110, -40, 28, y = 2, c = { 0.55, 0.62, 0.7 }, a = 0.2, rise = 5, top = 60 }, { 0, 225, 34, y = 2, c = { 0.55, 0.62, 0.7 }, a = 0.2, rise = 5, top = 60 },
      { 0, 0, 160, y = 6, c = { 0.5, 0.28, 0.18 }, a = 0.08 } },
    grade = { 0.34, 0.1, 0.03, 0.07, vignette = 0.55, vr = 0.06, vg = 0.01, vb = 0.0 },
  },
  lava = {
    heat = {
      fill = 7.4, cool = 2.2, after = 35, start = { 0, -250 },
      pockets = { { id = "k0", x = 0, z = -250, r = 30 }, { id = "k1", x = -120, z = -140, r = 24 }, { id = "k2", x = 110, z = -40, r = 24 },
        { id = "k3", x = 0, z = 226, r = 30 } },
    },
    cracks = {
      { pts = { { -170, -170 }, { -140, -160 }, { -110, -176 }, { -60, -166 }, { 0, -172 } }, w = 2.4 },
      { pts = { { -40, -60 }, { 0, -40 }, { 40, -58 }, { 90, -30 } }, w = 2.2, ph = 1.1 },
      { pts = { { 130, 60 }, { 150, 90 }, { 120, 110 } }, w = 2.0, ph = 0.7 },
      { pts = { { -170, 70 }, { -100, 96 }, { -20, 80 }, { 60, 104 }, { 120, 90 } }, w = 2.6, ph = 2.2 },
      { pts = { { -150, 170 }, { -120, 196 }, { -60, 186 } }, w = 2.0, ph = 1.6 },
      { pts = { { 60, 190 }, { 110, 176 }, { 160, 190 } }, w = 2.0, ph = 0.2 },
      { pts = { { -60, -240 }, { -100, -220 } }, w = 1.6, ph = 2.9 },
    },
    glows = {
      { 0, 4, -250, 30, c = { 0.45, 0.6, 0.85 }, a = 0.28 }, { -120, 4, -140, 24, c = { 0.45, 0.6, 0.85 }, a = 0.28 },
      { 110, 4, -40, 24, c = { 0.45, 0.6, 0.85 }, a = 0.28 }, { 0, 4, 226, 30, c = { 0.45, 0.6, 0.85 }, a = 0.28 },
    },
  },
  fx = {
    -- glowing runnels at the ridges' feet (thin lava, fenced by the ridges' own blocks)
    lava = {},
    vents = { { -150, 0, -60 }, { 150, 0, -170, dark = true }, { 60, 0, 70 }, { -130, 0, 140, dark = true }, { 150, 0, 230 } },
    embers = 40,
    haze = { 1, 0.36, 0.12, 0.1 },
  },
  obstacles = {
    { id = "lq04_seep_sign", kind = "sign", x = 24, y = 0, z = -258, f = 0, look = "lq04.seep_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "lq04_varga", char = 19, x = 70, y = 0, z = -140, f = 270, trainer = "lq04.varga", sight = 70, name = "lq04.varga_name" },
  },
  triggers = {
    { id = "sq51_spot3", x = -152, y = 0, z = -56, w = 14, d = 12, script = "sq51.spot3" }, -- groudon2: SQ51
    { id = "lq04_glass_in", x = 0, y = 0, z = -240, w = 60, d = 14, script = "lq04.glass_in", when = { flag = "lq04.seen_glass", is = false } },
    { id = "lq04_glass_out", x = 0, y = 0, z = 214, w = 80, d = 12, script = "lq04.glass_out", when = { flag = "lq04.glass", is = false } },
  },
  props = {
    { id = "g_spire_1", piece = "mt_battle.magma_spire", x = 140, y = 0, z = -190, f = 30, scale = 0.42, solid = false },
    { id = "g_spire_2", piece = "mt_battle.magma_spire", x = -150, y = 0, z = -90, f = 120, scale = 0.46, solid = false },
    { id = "g_spire_3", piece = "mt_battle.magma_spire", x = 80, y = 0, z = 30, f = 200, scale = 0.44, solid = false },
    { id = "g_spire_4", piece = "mt_battle.magma_spire", x = -60, y = 0, z = 140, f = 300, scale = 0.42, solid = false },
    { id = "g_spire_5", piece = "mt_battle.magma_spire", x = 150, y = 0, z = 140, f = 90, scale = 0.5, solid = false },
    { id = "g_rock_1", piece = "mt_battle.magma_rock", x = -160, y = 0, z = 20, f = 0, scale = 0.4, solid = false },
    { id = "g_rock_2", piece = "mt_battle.magma_rock", x = 30, y = 0, z = -190, f = 90, scale = 0.38, solid = false },
    { id = "g_basalt_1", piece = "original3.basalt_rock", x = -150, y = 0, z = 230, f = 0 },
    { id = "g_basalt_2", piece = "original3.basalt_rock", x = 150, y = 0, z = 236, f = 40 },
    { id = "g_bones", piece = "original3.bones", x = 150, y = 0, z = 100, f = 30, scale = 0.5, solid = false },
    { id = "g_box1", model = "t_box_00", x = -160, y = 0, z = -40, f = 90, solid = true },
    { id = "g_lamp_n", piece = "lights.barrel_lantern", x = -30, y = 0, z = -276, f = 0, solid = false },
    { id = "g_lamp_s", piece = "lights.barrel_lantern", x = 30, y = 0, z = 244, f = 0, solid = false },
  },
  finds = {
    { id = "g_f1", x = -160, z = -40, item = 19, n = 1 },                   -- FULL RESTORE (the dead end west of seep 2)
    { id = "g_f2", x = -100, z = 196, item = 35, n = 1, hidden = true },   -- MAX ETHER (the last bend before the exit seep)
  },
  doors = {
    { id = "to_sluices", x = 0, y = 0, z = -292, r = 10, to = { room = "plus:lq04_sluices", entry = 2 } },
    { id = "to_lab", x = 0, y = 0, z = 282, r = 10, to = { room = "plus:lq04_lab", entry = 1 } },
  },
}
