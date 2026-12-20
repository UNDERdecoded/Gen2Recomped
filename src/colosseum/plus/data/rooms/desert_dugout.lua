-- COLOSSEUM+ DEEP DESERT, round 1: ROSKA'S DUGOUT, a surveyor's home cut into the dune bank off R1 by the Sable Flats
-- relay hut (the giver of "Eyes for the Deep"). A NEW small layout assembled from disc textures / library pieces BY
-- REFERENCE (the R1 caves' sandstone dressing); the south (camera) side open with the way out there (16.4a).
-- Her glass kiln is a TYPE PUZZLE (puzzle/TypePuzzle `brazier`, FIRE: flag desert.kiln_lit; the ORRE RANGERS lend a
-- FIRE-type POKeMON when the party has none). The way out's entry on R1 is set at content load (plus/desert/DesertLink).
local room = {
  kind = "room",
  id = "plus:desert_dugout",
  base = "M1_houseA_1F",
  title = "ROSKA'S DUGOUT",
  entries = { { 0, 0, 92, 180 } },
  ground = {
    seatProps = true, -- legends17 (coordinator): wide pieces seated on the terrain under their whole footprint (legends/LegendGround)
    camCut = { h = 8 }, -- polish11: 8 (was 12): the shape builder's rock rings on the camera side read as low ledges, under the audit's 12 u line; -- polish8 (sweep: inner wall blocks hid Wes from the camera): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
    kind = "cave",
    x0 = -130,
    z0 = -110,
    x1 = 130,
    z1 = 120,
    wallH = 64,
    south = { h = 9, gaps = { { -18, 18 } }, porch = 24 },
    dress = {
      floor = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
    },
    walls = { { -130, 40, -78, 120 }, { 82, 50, 130, 120 } },
  },
  doors = { { id = "dugout_out", x = 0, y = 0, z = 140, r = 12, to = { room = "plus:road_r1", entry = 1 } } },
  npcs = {
    { id = "desert_roska", char = 16, x = -46, y = 0, z = -40, f = 0, talk = "desert.talk_roska", name = "desert.roska_name" },
  },
  obstacles = {
    { id = "roska_kiln", kind = "type", thing = "brazier", x = 70, y = 0, z = -70, f = 0, flag = "desert.kiln_lit", look = "desert.kiln_cold", doneLook = "desert.kiln_hot" },
  },
  props = {
    { id = "dg_bench", piece = "original3.workbench", x = -86, y = 0, z = -78, f = 0 },
    { id = "dg_crates", piece = "outskirt.crate_weathered_a", x = -104, y = 0, z = 8, f = 0 },
    { id = "dg_crates_b", piece = "outskirt.crate_weathered_b", x = -98, y = 0, z = -22, f = 0 },
    { id = "dg_drum", piece = "outskirt.drum_green", x = 108, y = 0, z = 20, f = 0 },
    { id = "dg_rocks", piece = "desert.rock_pair_low", x = 104, y = 0, z = -92, f = 0 },
    { id = "dg_lamp_a", piece = "lights.barrel_lantern", x = -20, y = 0, z = -94, f = 0 },
    { id = "dg_lamp_b", piece = "lights.barrel_lantern", x = 30, y = 0, z = 70, f = 0 },
    { id = "dg_sign", piece = "original3.signpost_old", x = 40, y = 0, z = 100, f = 0 },
    { id = "dg_bones", piece = "original3.bones", x = 10, y = 0, z = -96, f = 0, scale = 0.6 },
    { id = "dg_grass", piece = "original3.dry_grass", x = -60, y = 0, z = 84, f = 0, coll = "none" },
  },
}
do
  local g = room.ground
  g.clear = { 0.07, 0.05, 0.035 }
  g.light = { amb = { 0.5, 0.44, 0.37 }, inf = { { 0.2, 0.9, 0.3, 0.38, 0.33, 0.27 } },
    pts = { { -20, 16, -94, 1, 0.66, 0.32, k = { 1, 0.008, 0.0003 } }, { 70, 14, -70, 1, 0.5, 0.2, k = { 1, 0.01, 0.0005 } } } }
  g.terrain = {
    surfaces = { dirt = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 56 }, rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 28 } },
    lumps = { { x = 110, z = 90, r = 8, h = 4, s = "rock" }, { x = -110, z = -100, r = 8, h = 5, s = "rock" } },
  }
  g.polish = {
    faces = { inset = 5, peaks = 18, tint = { 222, 192, 156 } }, scree = { n = 2, r = 6, h = 5 },
    relief = { seed = 71, noise = { amp = 2.0, scale = 30 }, -- (polish11: amp 1.0 -> 2.0, scale 40 -> 30: the sand floor read as one flat sheet)
      mounds = { { -110, 70, 22, 18, 5 }, { 110, 80, 22, 20, 5 } }, flat = { { 70, -70, 30 }, { -46, -40, 24 } } },
    -- polish10: the two dark-earth patches read as black mud blots on the sand from every camera: gone (the floor's wear
    -- is LegendLife decals now, polish/PolishPatch)
    patches = {},
  }
  room.roadCam = { pitch = 0.62, dist = 110, yaw = 0 }
end
return room
