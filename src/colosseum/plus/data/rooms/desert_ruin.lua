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
    camCut = { h = 11, south = "split" }, -- kyogre15 (build-right sweep c SOUTH MED x8: the 18 u shelves filled 29-51 % of the frame, 18 u over Wes): 11 u, under the audit's 12 u line; the entrance level's 16 u edge shows a low step over them -- polish8 (sweep: inner wall blocks hid Wes from the camera; 18 = a parapet over the entrance level 16): their north side drawn as a low shelf (polish/PolishEdge.cutWalls; collision unchanged)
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
      noise = { amp = 0.08, scale = 44 }, -- polish8 (sweep: the noise poked through the processional way's flagstones): 1.6 -> 0.08, the paved temple floor flat; the drifts are the mounds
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

-- polish5 (COLOSSEUM_PLUS.md 17.22; coordinator: "the Sunken Shrine = one plain hall (needs glyph walls, a stair down)"):
-- the buried temple in PHENAC's carved sandstone BY REFERENCE (M1_out: the plaster walls, the carved glyph panels, the meander
-- band, the dressed blocks and flagstones): carved panels set into every wall between banded piers, a meander frieze, square
-- block columns with capitals along the colonnade (on the old columns' spots: their collision stays), the vault's seal framed
-- as a carved gateway, a flagstone processional way, a glyph medallion in the court, sconces with TORCHLIGHT, sand spilled in
-- from the dunes - and THE STAIR DOWN: the entrance now lies at the dunes' level (16 u up) and a flight of steps descends into
-- the colonnade. Collision: the entrance level + its stair (HmGround levels / ramps; walked in and out after), else unchanged.
do
  local M1 = function(px, tile, extra) local r = { room = "M1_out", mat = 1, px = px, tile = tile }; for k, v in pairs(extra or {}) do r[k] = v end; return r end
  local g = room.ground
  g.dress = { floor = M1({ 746, 42, 84, 84 }, 40), wall = M1({ 0, 596, 176, 220 }, 52), trim = M1({ 192, 404, 256, 150 }, 44),
    band = M1({ 0, 448, 192, 52 }, 40), plate = M1({ 192, 128, 256, 128 }, 44) }
  -- the entrance at the dunes' level and the stair down into the colonnade
  g.levels = { { -60, 176, 60, 312, 16 } }
  g.ramps = { { -60, 136, 60, 176, 0, 16, axis = "z" } }
  g.south = { h = 26, gaps = { { -20, 20 } }, porch = 30 }
  room.entries[1] = { 0, 16, 250, 180 }
  room.doors[1].y = 16
  for _, pr in ipairs(room.props) do if pr.z >= 176 and math.abs(pr.x) < 60 then pr.y = 16 end end
  g.polish.faces = nil                           -- (carved walls now, not rock skins)
  g.polish.patches = {
    { x = -150, z = 120, r = 40, s = "dirt", tint = { 226, 200, 160 } }, { x = 150, z = 60, r = 44, s = "dirt", tint = { 220, 194, 154 } },
    { x = -176, z = -150, r = 46, s = "dirt", tint = { 226, 200, 160 } }, { x = 170, z = -230, r = 50, s = "dirt", tint = { 220, 194, 154 } },
    { x = 90, z = -60, r = 30, s = "dirt", tint = { 214, 188, 150 } }, { x = -40, z = 40, r = 26, s = "dirt", tint = { 214, 188, 150 } },
  }
  local piers = {}
  local panels = {}
  local function panel(x0, z0, x1, z1, y0) panels[#panels + 1] = { x0, y0 or 14, z0, x1, (y0 or 14) + 50, z1, "glyph", tint = { 236, 224, 206 } } end
  -- carved panels: the court's walls, the colonnade's side walls, the entrance's shoulders (above the stair)
  for _, z in ipairs({ -250, -170, -90 }) do panel(-200, z - 20, -198.6, z + 20); panel(198.6, z - 20, 200, z + 20) end
  for _, z in ipairs({ 20, 100 }) do panel(-150, z - 20, -148.6, z + 20); panel(148.6, z - 20, 150, z + 20) end
  panel(-180, -300, -132, -298.6); panel(132, -300, 180, -298.6)
  for _, z in ipairs({ 210, 260 }) do panel(-60, z - 18, -58.6, z + 18, 30); panel(58.6, z - 18, 60, z + 18, 30) end
  -- the faces the default camera sees: the shoulders' fronts over the doorway, the colonnade walls' south ends
  local function front(x0, x1, z, y0) panels[#panels + 1] = { x0, y0, z, x1, y0 + 50, z + 1.4, "glyph", tint = { 236, 224, 206 } } end
  front(-180, -136, 280, 26); front(-124, -80, 280, 26); front(80, 124, 280, 26); front(136, 180, 280, 26)
  front(-196, -154, 150, 14); front(154, 196, 150, 14)
  -- the sconces (torch brackets) between the panels
  local sconces = { { -199, -210 }, { -199, -130 }, { 199, -210 }, { 199, -130 }, { -149, 60 }, { 149, 60 }, { -59, 236 }, { 59, 236 } }
  for _, q in ipairs(sconces) do
    local sx = q[1] < 0 and 1 or -1
    local y = q[2] > 200 and 58 or 44
    piers[#piers + 1] = { q[1] - (sx < 0 and 4 or 0), y - 8, q[2] - 2.5, q[1] + (sx > 0 and 4 or 0), y, q[2] + 2.5, "block" }
  end
  for _, b in ipairs(panels) do piers[#piers + 1] = b end
  -- the processional way's flagstones and the court's step before the seal
  g.polish.hall = {
    surfaces = { glyph = M1({ 176, 592, 192, 232 }, 40), block = M1({ 368, 596, 80, 220 }, 18), meander = M1({ 0, 448, 192, 52 }, 36),
      flag = M1({ 192, 128, 256, 128 }, 36), circuit = M1({ 0, 880, 320, 140 }, 60) },
    pilasters = { every = 80, w = 12, d = 5, s = "block", base = { h = 10, d = 2, s = "trim" }, cap = { h = 8, d = 3, s = "meander" } },
    skirting = { h = 8, d = 2, s = "trim" },
    ledges = { { y = 66, h = 6, d = 3, s = "meander" } },
    cornice = { h = 8, d = 6, s = "trim" },
    backdrop = { x = 0, z = -300, y = 0, w = 120, h = 74, s = "glyph", frame = "block", tint = { 226, 212, 190 } },
    posts = {
      { x = -120, z = 120, w = 13, h = 76, s = "block", base = "trim", cap = "meander" }, { x = 120, z = 120, w = 13, h = 76, s = "block", base = "trim", cap = "meander" },
      { x = -120, z = 40, w = 13, h = 76, s = "block", base = "trim", cap = "meander" }, { x = 120, z = 40, w = 13, h = 60, s = "block", base = "trim", cap = "meander" },
      { x = -140, z = -60, w = 14, h = 84, s = "block", base = "trim", cap = "meander" }, { x = 140, z = -60, w = 14, h = 84, s = "block", base = "trim", cap = "meander" },
      { x = -140, z = -170, w = 14, h = 84, s = "block", base = "trim", cap = "meander" }, { x = 140, z = -170, w = 14, h = 84, s = "block", base = "trim", cap = "meander" },
    },
    beams = { { -140, -60, 140, -60, 90, 8, 8, s = "meander" }, { -140, -170, 140, -170, 90, 8, 8, s = "meander" } },
    boxes = piers,
    floor = {
      inlays = { { -30, -236, 30, 134, s = "flag", tile = 40, tint = { 226, 212, 190 }, frame = { w = 3, h = 1.0, s = "trim" } },
        { -60, -296, 60, -250, s = "flag", y = 0.4, tile = 40, tint = { 214, 200, 178 }, frame = { w = 3, h = 2.2, s = "trim" } } },
      medallions = { { 0, -110, 24, y = 0.5, s = "glyph", tint = { 190, 168, 136 }, ring = { w = 3, h = 1.2, s = "trim" } } },
      nosing = { s = "trim", h = 2, d = 2.5 },
      ao = { w = 20, a = 0.55 },
    },
    rim = { w = 120, s = "trim", tint = { 150, 120, 90 } },
    apron = { depth = 140, s = "floor", tint = { 150, 126, 96 } },
  }
  -- TORCHLIGHT: the sconces burn (warm points + flickering glows), the court a little brighter
  g.light = { amb = { 0.46, 0.4, 0.33 }, inf = { { 0.1, 0.95, 0.3, 0.36, 0.3, 0.22 } }, pts = {} }
  local glows = {}
  for _, q in ipairs(sconces) do
    local y = q[2] > 200 and 62 or 48
    local sx = q[1] < 0 and 8 or -8
    g.light.pts[#g.light.pts + 1] = { q[1] + sx, y, q[2], 1.0, 0.62, 0.28, k = { 1, 0.006, 0.00022 } }
    glows[#glows + 1] = { q[1] + sx * 0.6, y, q[2], 7, c = { 1.0, 0.62, 0.22 }, a = 0.65, pulse = 9 + #glows }
    glows[#glows + 1] = { q[1] + sx * 0.6, y + 2, q[2], 18, c = { 1.0, 0.5, 0.15 }, a = 0.22, pulse = 6 + #glows }
  end
  g.light.pts[#g.light.pts + 1] = { 0, 20, -236, 1.0, 0.6, 0.3, k = { 1, 0.006, 0.0002 } }
  room.look = { glows = glows }
  -- (lanterns the diggers left stand at the dunes' level now: see the entrance props' y above)
end
-- polish10 (audit: 8 HIGH - the 90 u entrance shoulders / colonnade walls hid Wes, and the low 0.62 framing camera, 130 u
-- back, sat INSIDE their tall parts: a whole frame of wall face): the shrine is framed from the field's own pitch (0.85,
-- the disc's interiors), the camera 110 u over Wes clears every 90 u block and the polish8 camera cut's shelves already
-- leave his line of sight free. The carved shoulders, their glyph panels and sconces stay as they were.
room.roadCam = { pitch = 0.85, dist = 130, yaw = 0 }
-- (and the court's carved tablet: the rock ledge stood 94 u, a monolith hiding the court north of it - 0.55, its face still
-- on the tablet trigger)
for _, pr in ipairs(room.props) do if pr.id == "sh_tablet" then pr.scale = 0.55 end end
-- (and the dark-earth patches: from every camera they read as black mud blots on the drifted sand - gone; the floor's
-- wear is LegendLife decals in the sand's own colour now, polish/PolishPatch)
room.ground.polish.patches = {}
return room
