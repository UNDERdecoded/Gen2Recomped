-- COLOSSEUM+ DEEP DESERT, round 1: THE SUNKEN SHRINE, a buried pre-founding temple under the SABLE DEEP's dunes (east of R1,
-- inside the storm: reached only with the DUST GOGGLES). A NEW layout assembled from disc textures / library pieces BY
-- REFERENCE in the R1 caves' sandstone look: a sand-choked entrance hall (south, camera side, open), a colonnade, the
-- inner court with sand drifts and a carved tablet, and at the north wall THE ROCK VAULT'S SEAL - the entrance of LQ10
-- (Regirock, COLOSSEUM_PLUS.md 8: "Rock Vault under Sable Flats, off R1", E7, post-credits). The seal is built now; it
-- answers (desert.vault_seal) only after the credits with STRENGTH's badge, and the vault itself is LQ10's own round.
-- Wild: the shrine's own table (desert.shrine_floor). The way out's entry on R1 is set at content load (DesertLink).
local room = {
  kind = "room",
  id = "plus:desert_ruin",
  base = "M1_houseA_1F",
  title = "SUNKEN SHRINE",
  entries = { { 0, 0, 250, 180 } },
  ground = {
    kind = "cave",
    x0 = -200,
    z0 = -300,
    x1 = 200,
    z1 = 280,
    wallH = 90,
    south = { h = 10, gaps = { { -20, 20 } }, porch = 30 },
    dress = {
      floor = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 },
      wall = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
      trim = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 },
    },
    -- the entrance hall's shoulders, the colonnade's side walls, the court
    walls = { { -200, 150, -60, 280 }, { 60, 150, 200, 280 }, { -200, -10, -150, 150 }, { 150, -10, 200, 150 } },
  },
  doors = { { id = "ruin_out", x = 0, y = 0, z = 302, r = 12, to = { room = "plus:road_r1", entry = 1 } } },
  zones = { { id = "shrine_wild", x = 0, y = 0, z = -40, w = 180, d = 230, h = 60, table = "desert.shrine_floor", rate = 0.08 } },
  triggers = {
    { id = "shrine_tablet", x = -90, y = 0, z = -110, w = 22, d = 16, h = 40, script = "desert.shrine_tablet" },
    { id = "vault_seal", x = 0, y = 0, z = -236, w = 60, d = 18, h = 60, script = "desert.vault_seal" },
  },
  props = {
    -- the colonnade (columns in pairs, square to the camera)
    { id = "sh_col1", piece = "original3.ruin_column", x = -120, y = 0, z = 120, f = 0, scale = 1.6 },
    { id = "sh_col2", piece = "original3.ruin_column", x = 120, y = 0, z = 120, f = 0, scale = 1.6 },
    { id = "sh_col3", piece = "original3.ruin_column", x = -120, y = 0, z = 40, f = 0, scale = 1.5 },
    { id = "sh_col4", piece = "original3.ruin_column", x = 120, y = 0, z = 40, f = 0, scale = 1.2 },
    { id = "sh_col5", piece = "original3.ruin_column", x = -140, y = 0, z = -60, f = 0, scale = 1.7 },
    { id = "sh_col6", piece = "original3.ruin_column", x = 140, y = 0, z = -60, f = 0, scale = 1.7 },
    { id = "sh_col7", piece = "original3.ruin_column", x = -140, y = 0, z = -170, f = 0, scale = 1.8 },
    { id = "sh_col8", piece = "original3.ruin_column", x = 140, y = 0, z = -170, f = 0, scale = 1.8 },
    -- THE ROCK VAULT'S SEAL: fitted blocks, a pair of stone peaks as its jambs, broken columns before it
    { id = "sh_seal_l", piece = "desert.rock_blocks", x = -70, y = 0, z = -268, f = 0, scale = 1.5 },
    { id = "sh_seal_r", piece = "desert.rock_blocks", x = 70, y = 0, z = -268, f = 0, scale = 1.5 },
    { id = "sh_seal_c", piece = "desert.rock_split", x = 0, y = 0, z = -272, f = 0, scale = 1.9 },
    { id = "sh_jamb_l", piece = "desert.stone_peak_b", x = -118, y = 0, z = -262, f = 0, scale = 1.6 },
    { id = "sh_jamb_r", piece = "desert.stone_peak_c", x = 118, y = 0, z = -262, f = 0, scale = 1.6 },
    { id = "sh_step", piece = "desert.rock_flat_a", x = 0, y = 0, z = -246, f = 0, scale = 1.6, coll = "none" },
    -- the court: a carved tablet, sand-drifted rubble, bones of the last diggers' beasts, lanterns they left
    { id = "sh_tablet", piece = "desert.rock_ledge", x = -90, y = 0, z = -128, f = 0, scale = 1.1 },
    { id = "sh_rubble_a", piece = "desert.rock_shards", x = 80, y = 0, z = -110, f = 0, scale = 1.3 },
    { id = "sh_rubble_b", piece = "desert.boulder_d", x = 60, y = 0, z = 200, f = 0, scale = 1.0 },
    { id = "sh_bones", piece = "original3.bones", x = 70, y = 0, z = -20, f = 0, scale = 1.2 },
    { id = "sh_bones_b", piece = "original3.bones", x = -60, y = 0, z = 210, f = 0, scale = 0.8 },
    { id = "sh_lamp_a", piece = "lights.barrel_lantern", x = -40, y = 0, z = 236, f = 0 },
    { id = "sh_lamp_b", piece = "lights.barrel_lantern", x = 40, y = -0, z = -230, f = 0 },
    { id = "sh_lamp_c", piece = "lights.barrel_lantern", x = -40, y = 0, z = -230, f = 0 },
    { id = "sh_grass", piece = "original3.dry_grass", x = 20, y = 0, z = 250, f = 0, coll = "none" },
  },
  finds = {
    { id = "shrine_f1", x = 100, z = 60, item = 68, n = 1 },                 -- RARE CANDY on the colonnade's sand
    { id = "shrine_f2", x = -150, z = -220, item = 94, n = 1, hidden = true }, -- MOON STONE behind the west column
    { id = "shrine_f3", x = 150, z = -220, item = 71, n = 1, hidden = true },  -- PP MAX behind the east column
  },
}
do
  local g = room.ground
  g.clear = { 0.06, 0.045, 0.03 }
  g.light = { amb = { 0.42, 0.37, 0.31 }, inf = { { 0.1, 0.95, 0.3, 0.34, 0.29, 0.22 } },
    pts = { { -40, 16, 236, 1, 0.62, 0.3, k = { 1, 0.008, 0.0003 } }, { 0, 18, -230, 1, 0.58, 0.28, k = { 1, 0.006, 0.0002 } } } }
  g.terrain = {
    surfaces = { dirt = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 56 }, rock = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 28 } },
    lumps = { { x = 170, z = 200, r = 9, h = 5, s = "rock" }, { x = -170, z = -120, r = 9, h = 6, s = "rock" }, { x = 160, z = -280, r = 10, h = 6, s = "rock" } },
  }
  g.polish = {
    faces = { inset = 6, peaks = 26, tint = { 226, 186, 140 } }, scree = { n = 4, r = 8, h = 7 },
    relief = {
      seed = 83,
      noise = { amp = 1.6, scale = 44 },
      mounds = { { -170, 100, 30, 24, 8 }, { 170, 90, 30, 28, 8 }, { -170, -110, 26, 26, 7 }, { 170, -110, 26, 26, 7 }, { 100, 230, 26, 16, 4 }, { -110, 236, 24, 16, 4 } },
      flat = { { 0, -240, 70 }, { -90, -120, 30 }, { 0, 250, 30 } },
    },
    patches = {
      { x = 0, z = 140, r = 50, s = "dirt", tint = { 220, 196, 160 } },
      { x = 40, z = -80, r = 60, s = "dirt", tint = { 204, 172, 136 } },
      { x = -60, z = 20, r = 40, s = "dirt", tint = { 214, 190, 160 } },
    },
  }
  room.roadCam = { pitch = 0.62, dist = 130, yaw = 0 }
end
return room
