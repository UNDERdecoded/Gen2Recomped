-- COLOSSEUM+ round 7 room "plus:hm_cave": a PITCH-BLACK test cave (FLASH, COLOSSEUM_PLUS.md 16.3). A NEW layout
-- (hm/HmGround) assembled in the ORRE LOOK: floor and walls textured with the Pyrite cave kit's own textures
-- (M2_cave_3F_1, by reference, hm/HmKit). Dark: only a small circle around Wes until FLASH lights it (until he
-- leaves). A winding passage, a cracked rock with an item at the far end. Developer content.
return {
  kind = "room",
  id = "plus:hm_cave",
  base = "M1_houseA_1F",
  title = "QUARRY DRIFT", -- polish1: off the QUARRY TRAIL (was "TEST: Dark cave")
  entries = { { 0, 0, 205, 180 } },
  dark = { radius = 22, flash = 320 },
  ground = {
    camCut = { h = 12 }, -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave", x0 = -160, z0 = -220, x1 = 160, z1 = 220,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 }, -- round 9: the game's interiors (16.4a)
    exitMark = true, -- polish4: the way out framed and lit from outside (polish/PolishExit; user 2026-12-17)
    -- polish1: dressed (it drew untextured original strata): Pyrite's canyon rock and dirt by reference, rock skins on
    -- the walls, gravel, scree
    dress = {
      floor = { room = "M2_out", mat = 7, px = { 532, 498, 244, 96 }, tile = 56 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 44 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 44 },
    },
    polish = {
      faces = { inset = 4, peaks = 8, tint = { 200, 186, 176 } }, scree = { n = 3, r = 6, h = 5 },
      patches = { { x = -100, z = 160, r = 30, s = "gravel", tint = { 200, 184, 166 } }, { x = 80, z = 40, r = 34, s = "gravel", tint = { 200, 184, 166 } }, { x = -90, z = -60, r = 30, s = "gravel", tint = { 200, 184, 166 } },
        { x = 60, z = -170, r = 30, s = "gravel", tint = { 200, 184, 166 } } }, -- polish1: SOFT patches (polish/PolishTerrain: smooth outlines, not 6 u steps)
    },
    terrain = {
      surfaces = { gravel = { room = "M1_out", mat = 1, px = { 900, 204, 120, 120 }, tile = 20 } },
    },
    -- kit = { room = "M2_cave_3F_1" }: OFF (see gym1_hall.lua)
    -- polishB: round 7's three straight rock bars across a rectangle (a box cave) -> a winding drift from polish/StructB
    -- (polish/PolishShape.cave through polish/PolishStruct: the walls, the camera cut and the rock skins come from it)
    walls = {},
  },
  obstacles = {
    { id = "cave_rock", kind = "crack", x = -120, y = 0, z = -180, f = 0, item = 13, n = 2 },
    { id = "cave_boulder", kind = "boulder", x = 120, y = 0, z = 48 },
  },
  doors = {
    { id = "cave_out", x = 0, y = 0, z = 242, r = 10, to = { room = "plus:hm_lab", entry = 3 } },
  },
}
