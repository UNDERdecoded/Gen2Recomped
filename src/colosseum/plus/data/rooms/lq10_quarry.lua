-- COLOSSEUM+ RAYQUAZA round 4 room "plus:lq10_quarry": THE BOULDER GALLERY (LQ10 "The Rock Vault", chapter E7; COLOSSEUM_PLUS.md
-- 9 #17 "cave kit + boulder rooms", 31.12). The vault-builders' quarry: a winding gallery of red rock (Pyrite's rock by reference,
-- sculpted - LavaShape -> PolishShape cave -> LavaRock) cut off at its north end by a STONE GATE (hm/HmObstacles `gate`) that only
-- the old counterweight opens: a pressure plate (`switch`, its flag lq10.gate_open keeps the gate down for good) in the WEST NOOK.
-- The way into the nook is choked by a CRACKED ROCK (ROCK SMASH); in the nook a BOULDER (STRENGTH) sits three cells south of the
-- plate - Wes gets behind it and pushes it north onto it. The east nook's cracked rock hides the diggers' cache (an item).
-- DIGGER SCREE (+ Shadow OMASTAR) guards the far side; the stair up to the vault goes on north.
-- Never a soft-lock: a crack and the boulder are back on the next room load; the plate's flag keeps the gate open once pressed;
-- the nook's south end is wide, so the boulder can always be walked round.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 }
local ROCKWALL = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local PLATE = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local OPEN = { flag = "lq10.gate_open" }
return {
  kind = "room",
  id = "plus:lq10_quarry",
  base = "M2_houseA_1F",
  title = "THE ROCK VAULT - THE BOULDER GALLERY",
  -- 1 = in from the STONE STAIR's seal (south); 2 = back down from the vault (north)
  entries = { { 0, 0, 236, 180 }, { 0, 0, -236, 0 } },
  ground = {
    seatProps = true, -- rayquaza5: props seated on the terrain (legends/LegendGround; doc 31.14)
    kind = "cave", x0 = -232, z0 = -280, x1 = 232, z1 = 280,
    wallH = -2,
    south = { h = -2, gaps = { { -18, 18 } }, porch = 28 },
    exitMark = true,
    dress = { floor = ROCK, wall = ROCKWALL, trim = ROCKWALL, plate = PLATE },
    plates = { { -110, -54, -82, -26, 0.4 } },                         -- the counterweight's plate (under the switch)
    levels = { { 120, 100, 196, 160, 10 } },                            -- the east nook's spoil shelf
    ramps = { { 96, 112, 120, 148, 0, 10, axis = "x" } },
    clear = { 0.05, 0.03, 0.02 },
    light = { amb = { 0.56, 0.46, 0.4 }, inf = { { 0.2, 0.9, 0.3, 0.6, 0.5, 0.42 } },
      pts = { { 0, 40, 200, 1.0, 0.8, 0.55, k = { 1, 0.004, 0.0001 } }, { -96, 30, 0, 1.0, 0.75, 0.45, k = { 1, 0.005, 0.00015 } },
        { 150, 30, 130, 1.0, 0.75, 0.45, k = { 1, 0.006, 0.0002 } }, { 0, 40, -200, 1.0, 0.8, 0.55, k = { 1, 0.004, 0.0001 } } },
      fog = { 300, 1000, 0.08, 0.06, 0.04 } },
    terrain = { surfaces = { rock = ROCK, dust = ROCK }, sink = 6,
      lumps = { { x = -190, z = 220, r = 12, h = 12 }, { x = 190, z = 220, r = 12, h = 12 } } },
    polish = { doorways = { { x = 0, z = -286, y = 0, f = 0, kind = "mine", w = 26, h = 30, depth = 18 } }, -- polishD doorways (polish/DoorwayB): the doors' framed openings
       faces = { inset = 5, peaks = 18, tint = { 206, 156, 124 } }, scree = { n = 2.4, r = 6, h = 5 } },
  },
  shape = {
    cell = 8, fill = "rock", tall = 80, low = 12, seed = 741, run = 30,
    open = { { -34, -152, 34, -128 }, { 120, 100, 196, 160 }, { 96, 112, 120, 148 } },
    paths = {
      { pts = { { 0, 280 }, { 8, 220 }, { -14, 150 }, { 10, 60 }, { -6, -40 }, { 0, -128 } }, w = { 60, 90, 100, 96, 90, 70 } },   -- the gallery
      { pts = { { 0, -152 }, { 4, -200 }, { 0, -280 } }, w = { 70, 90, 60 } },                                                       -- past the gate
      { pts = { { -10, 80 }, { -56, 76 } }, w = { 40, 26 } },                                                                         -- the west nook's neck (the crack)
      { pts = { { -60, 76 }, { -96, 72 }, { -96, 20 }, { -96, -60 } }, w = { 40, 66, 52, 46 } },                                    -- the west nook (the boulder's run)
      { pts = { { 20, 130 }, { 96, 130 } }, w = { 40, 30 } },                                                                         -- the east nook's neck
    },
    discs = { { 0, -210, 70 }, { -40, 180, 40 }, { 60, 0, 34 } },
    pillars = { { 50, 180, 11 }, { -50, -100, 10 } },
  },
  look = {
    cam = { dist = 300, pitch = 0.9 },
    cave = {
      pts = { { -232, 276 }, { -232, 60 }, { -232, -120 }, { -222, -250 }, { -160, -280 }, { -50, -280 }, { 50, -280 }, { 160, -280 },
        { 222, -250 }, { 232, -120 }, { 232, 60 }, { 232, 276 } },
      h = 200, over = 12, amp = 18, scale = 30, foot = 4, tile = 48, seed = 743, drips = 4,
      tex = ROCKWALL, crownTex = ROCKWALL, crown = 210, tint = { 206, 160, 128 }, topDark = 0.85,
      lip = { pts = { { -232, -26 }, { 26, 232 } }, z = 270, h = 6, r = 8 },
      apron = { z = 268, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    rubbleTex = ROCKWALL,
    rubble = { { -190, 230, 12, 8, s = 3.2 }, { 190, 220, 12, 8, s = 3.2 }, { -140, -220, 10, 7, s = 3 }, { 140, -230, 10, 7, s = 3 } },
    dust = { rate = 10, x0 = -200, z0 = -260, x1 = 200, z1 = 260, h = 40, c = { 0.95, 0.85, 0.7 }, a = 0.32, wind = 2 },
    pools = { { 0, 200, 50, c = { 1.0, 0.8, 0.55 }, a = 0.22 }, { -96, -40, 30, c = { 1.0, 0.75, 0.45 }, a = 0.26 }, { 150, 130, 30, c = { 1.0, 0.75, 0.45 }, a = 0.2 },
      { 0, -140, 40, c = { 1.0, 0.85, 0.55 }, a = 0.24, when = OPEN } },
    glows = { { -96, 12, -40, 12, c = { 1.0, 0.7, 0.3 }, a = 0.5, pulse = 2 }, { 0, 30, -140, 22, c = { 1.0, 0.8, 0.4 }, a = 0.4, pulse = 1.2, when = OPEN } },
    grade = { 1.0, 0.82, 0.62, 0.06, vignette = 0.6 },
  },
  spire = { vault = true },
  obstacles = {
    -- the west nook's neck: ROCK SMASH
    { id = "lq10_crack_w", kind = "crack", x = -56, y = 0, z = 76, f = 90 },
    -- the counterweight: the BOULDER three cells south of the PLATE; the plate opens the STONE GATE for good
    { id = "lq10_boulder", kind = "boulder", x = -96, y = 0, z = 32 },
    { id = "lq10_switch", kind = "switch", x = -96, y = 0, z = -40, opens = "lq10_gate", flag = "lq10.gate_open" },
    { id = "lq10_gate", kind = "gate", x = 0, y = 0, z = -140, w = 72, d = 10, look = "lq10.gate_look", when = OPEN },
    -- the east nook's cracked rock: the diggers' cache
    { id = "lq10_crack_e", kind = "crack", x = 96, y = 0, z = 130, f = 90, item = 110, n = 1 },
    { id = "lq10_quarry_sign", kind = "sign", x = 40, y = 0, z = 210, f = 0, look = "lq10.quarry_sign", piece = "original3.signpost_old", color = { 230, 200, 160 } },
  },
  npcs = {
    { id = "lq10_scree", char = 108, x = 10, y = 0, z = -196, f = 180, trainer = "lq10.scree", sight = 60, name = "lq10.scree_name" },
  },
  triggers = {
    { id = "lq10_quarry_in", x = 0, y = 0, z = 210, w = 70, d = 12, script = "lq10.quarry_in", when = { flag = "lq10.quarry_scene", is = false } },
    { id = "lq10_gate_at", x = 0, y = 0, z = -122, w = 60, d = 8, script = "lq10.gate_shut", when = { flag = "lq10.gate_open", is = false } },
  },
  props = {
    { id = "pD2_d1", piece = "desert.rock_stack", x = -51, y = 0, z = 218, f = 30, scale = 0.67, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d2", piece = "desert.boulder_c", x = -60, y = 0, z = 180, f = 15, scale = 0.99, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d3", piece = "desert.boulder_h", x = -55, y = 0, z = 157, f = 15, scale = 0.74, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d4", piece = "desert.rock_shards", x = -41, y = 0, z = 134, f = 285, scale = 0.71, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d5", piece = "desert.rock_pair_low", x = 41, y = 0, z = 134, f = 150, scale = 1.03, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "pD2_d6", piece = "desert.rock_stack", x = 117, y = 0, z = 196, f = 255, scale = 0.64, solid = false }, -- polishD2 dressing (density: by the wall, clear of the walk)
    { id = "lq10_quarry_lamp", piece = "lights.barrel_lantern", x = -30, y = 0, z = 220, f = 0, solid = false },
    { id = "lq10_quarry_lamp2", piece = "lights.barrel_lantern", x = 34, y = 0, z = 160, f = 0, solid = false },
    { id = "lq10_nook_lamp", piece = "lights.barrel_lantern", x = -120, y = 0, z = -60, f = 0, solid = false },
    { id = "lq10_gate_post_w", piece = "desert.stone_peak_b", x = -48, y = 0, z = -146, f = 0, scale = 1.0, solid = false },
    { id = "lq10_gate_post_e", piece = "desert.stone_peak_c", x = 48, y = 0, z = -146, f = 0, scale = 1.0, solid = false },
    { id = "lq10_chain", piece = "original2.rope_coil", x = -84, y = 0, z = -58, f = 0, scale = 1.2, solid = false },
    { id = "lq10_spoil", piece = "desert.rock_cluster", x = 170, y = 10, z = 140, f = 20, scale = 0.8 },
    { id = "lq10_cart", piece = "under.barrels_pair", x = 40, y = 0, z = 100, f = 30, scale = 0.6, solid = false },
    { id = "lq10_picks", piece = "cipher_lab.steel_cylinder", x = -30, y = 0, z = 40, f = 0, scale = 0.5, solid = false },
    { id = "lq10_far_lamp", piece = "lights.barrel_lantern", x = 40, y = 0, z = -240, f = 0, solid = false },
  },
  finds = {
    { id = "lq10_quarry_f1", x = 170, z = 120, item = 213, n = 1, hidden = true },   -- HARD STONE on the spoil shelf (hidden)
  },
  doors = {
    { id = "to_hall", x = 0, y = 0, z = 268, r = 10, to = { room = "plus:lq10_hall", entry = 2 } },
    { id = "to_vault", x = 0, y = 0, z = -268, r = 10, to = { room = "plus:lq10_vault", entry = 1 } },
  },
}
