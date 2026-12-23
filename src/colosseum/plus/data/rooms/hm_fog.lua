-- COLOSSEUM+ round 9 room "plus:hm_fog": the FOG FLATS, the DEFOG test room (COLOSSEUM_PLUS.md 16.3 / 16.4).
-- A NEW layout (hm/HmGround "canyon": open sky, real-clock light) dressed with Pyrite's dirt and canyon rock BY
-- REFERENCE (hm/HmDress), reached over the field-move canyon's ledge (ROCK CLIMB). A fog room: near-zero
-- visibility around Wes until DEFOG rolls it away (until he leaves). Rock spurs make a little maze; a sign
-- and a cracked rock with an item wait at the far end. Developer content (the real fog places are Highmesa
-- Spire, Starfall Basin and gym 6).
return {
  kind = "room",
  outdoors = true,
  id = "plus:hm_fog",
  base = "M1_houseA_1F",
  title = "FOG FLATS", -- polish1 (was "TEST: Fog flats")
  entries = { { 0, 0, 240, 180 } },
  fog = { radius = 30, density = 0.97 },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "canyon", x0 = -200, z0 = -260, x1 = 200, z1 = 320, -- polish1: z1 260 -> 320 (the camera stood inside the south wall)
    wallH = 50,
    dress = {
      floor = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 48 },
    },
    polish = { -- polish1
      edge = { h = 4, s = "wall", cap = false, face = "wall", drop = 18, apron = { s = "floor", tint = { 184, 178, 170 }, hold = 0.5 } }, -- polish8 (sweep: the 50 u south wall filled the frame): a rock lip, the flats beyond in the fog (polish/PolishEdge)
      faces = { inset = 4, peaks = 26, tint = { 220, 206, 194 } }, scree = { n = 2.4, r = 7, h = 5 },
      patches = { { x = -120, z = 200, r = 34, s = "gravel", tint = { 200, 184, 166 } }, { x = 120, z = 90, r = 30, s = "gray" }, { x = -80, z = -30, r = 34, s = "gravel", tint = { 200, 184, 166 } },
        { x = 140, z = -160, r = 30, s = "gravel", tint = { 200, 184, 166 } }, { x = -140, z = -200, r = 30, s = "gray" } }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
    },
    terrain = { -- polish1
      surfaces = { gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 }, gray = { room = "M2_out", mat = 7, px = { 4, 424, 118, 118 }, tile = 40 } },
    },
    walls = {
      { -200, 140, 60, 160, 40 }, { -60, 20, 200, 40, 40 }, { -200, -100, 80, -80, 40 },
      { -200, 262, -14, 270, 3 }, { 14, 262, 200, 270, 3 }, -- polish1: a low rock curb on the camera side
    },
  },
  obstacles = {
    { id = "fog_rock", kind = "crack", x = 150, y = 0, z = -200, f = 20, item = 13, n = 1 },
    { id = "fog_sign", kind = "sign", x = -150, y = 0, z = -220, f = 0, look = "hm.fog_sign", piece = "original3.signpost_old" }, -- polish1: the disc's signpost
  },
  props = { -- polishB: the way back to the ledge marked where the trail leaves the flats (lantern posts at the curb's gap)
    { id = "fog_exit_w", piece = "original3.lantern_post", x = -22, y = 0, z = 252, f = 0 },
    { id = "fog_exit_e", piece = "original3.lantern_post", x = 22, y = 0, z = 252, f = 0 },
  },
  doors = {
    { id = "back_to_ledge", x = 0, y = 0, z = 254, r = 10, to = { room = "plus:hm_lab", entry = 4 } },
  },
}
