-- COLOSSEUM+ CPLUS-LEAGUE-3 (tag "-- league3") room "plus:vr_lake": VICTORY ROAD 4 - THE UNDERLAKE (COLOSSEUM_PLUS.md 50.3).
-- A black lake under the mesa, past the rangers' shoring in the BLIND DEEP. In on the SOUTH STRAND (the crew's beached
-- rowboat, lanterns); SURF across (hm/HmSurf outline pool; two swimmers keep the ISLETS) to the FAR LANDING; there a
-- burst spring blasts a jet across the only passage north (a ranger `jet`: FREEZE, or a party POKeMON with an ice move,
-- plugs it) to the ROCK WELL - black water over the way down: DIVE (to VR 5 THE DROWNED GALLERY, whose light shaft
-- surfaces in VR 6 THE WELLSPRING - the only way on). The well is also where Wes comes up from the gallery (entry 2).
-- A NEW layout (plus/ocean/OceanShape: the strand / landing / islets at 4, the lake bed at 0 - whirl_cave's tiers)
-- ASSEMBLED BY REFERENCE (the Kyogre caves' rock, Phenac's sand, the library's rowboat, reeds, columns, lanterns).
-- Original data only.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local Y = 4 -- the walk tier (strand, landing, islets); the lake bed is 0
-- THE LAKE's outline (the water: SURF); the strand / landing polys overlap its edge by 6 u (painted after = land)
local LAKE = { { -222, 198 }, { -170, 172 }, { -70, 152 }, { 20, 162 }, { 110, 152 }, { 196, 176 }, { 230, 110 }, { 248, 10 },
  { 232, -100 }, { 200, -186 }, { 150, -144 }, { 40, -129 }, { -60, -144 }, { -205, -134 }, { -245, -60 }, { -255, 60 } }
local STRAND = { { -215, 200 }, { -170, 166 }, { -70, 146 }, { 20, 156 }, { 110, 146 }, { 190, 170 }, { 205, 240 }, { 130, 290 },
  { 30, 300 }, { -30, 300 }, { -140, 290 }, { -210, 250 } }
local LANDING = { { -200, -140 }, { -60, -150 }, { 40, -135 }, { 150, -150 }, { 195, -190 }, { 140, -250 }, { 30, -246 },
  { -30, -246 }, { -100, -258 }, { -205, -222 } }
local ISLET_W = { { -150, 0 }, { -110, -10 }, { -84, 20 }, { -98, 56 }, { -140, 52 }, { -162, 26 } }
local ISLET_E = { { 84, -60 }, { 126, -72 }, { 148, -40 }, { 132, -8 }, { 94, -14 } }
-- THE ROCK WELL (0) behind the jet, and its black DEEP patch
local function ring(cx, cz, r, n, wob)
  local t = {}
  for i = 0, n - 1 do
    local a = i / n * math.pi * 2
    local k = r * (1 + (wob or 0) * math.sin(a * 3 + 0.7))
    t[#t + 1] = { math.floor(cx + math.cos(a) * k + 0.5), math.floor(cz + math.sin(a) * k + 0.5) }
  end
  return t
end
local WELL = ring(0, -322, 40, 12, 0.08)
local DEEP = ring(0, -326, 20, 8, 0.1)
local JET = { flag = "league.vl_jet" }
return {
  kind = "room",
  id = "plus:vr_lake",
  base = "M1_houseA_1F",
  title = "VICTORY ROAD - UNDERLAKE",
  densityClass = "cave",
  -- 1 = in from the BLIND DEEP (the south strand); 2 = surfaced from the DROWNED GALLERY (the well, riding)
  entries = { { 0, Y, 262, 180 }, { 0, 0, -326, 0 } },
  ground = {
    kind = "cave", seatProps = true, x0 = -270, z0 = -380, x1 = 270, z1 = 330,
    wallH = -2,
    blocks = { { -63, -281, -17, -243 }, { 17, -281, 63, -243 } }, -- league4: the throat's rock spurs (props vl_spur_*), the jet's 12 + 5 u between
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
    clear = { 0.01, 0.02, 0.035 },
    light = { amb = { 0.3, 0.34, 0.42 }, inf = { { 0.15, 0.9, 0.3, 0.38, 0.44, 0.52 } },
      pts = { { 0, 40, 270, 1.0, 0.74, 0.44, k = { 1, 0.004, 0.0001 } }, { -120, 30, -200, 1.0, 0.74, 0.44, k = { 1, 0.004, 0.0001 } },
        { 0, 30, -322, 0.35, 0.65, 1.0, k = { 1, 0.004, 0.0001 } }, { 0, 60, 0, 0.3, 0.5, 0.8, k = { 1, 0.002, 0.00004 } } } },
  },
  ocean = {
    shape = {
      cell = 8, simplify = 5, smoothTops = true, -- br3b: no `fill` (it closed the strand's 9-12 u standing rocks; the tiers overlap, no slivers)
      areas = {
        { "poly", h = 0, pts = LAKE },                                      -- THE UNDERLAKE (the bed)
        { "poly", h = Y, pts = STRAND },                                    -- the south strand
        { "path", h = Y, w = 40, pts = { { 0, 290 }, { 0, 326 } } },        -- the way in from the shoring
        { "poly", h = Y, pts = LANDING },                                   -- the far landing
        { "poly", h = Y, pts = ISLET_W }, { "poly", h = Y, pts = ISLET_E }, -- the islets
        -- league4: the jet's way north is a short open THROAT onto the well (its old 34 u passage drew its 110 u side faces and a
        -- thin crowned band as dark wedges across the camera); two solid rock spurs (props vl_spur_w / vl_spur_e) narrow it to the jet
        { "poly", h = Y, pts = { { -62, -236 }, { 62, -236 }, { 62, -280 }, { 34, -290 }, { -34, -290 }, { -62, -280 } } }, -- league4
        { "poly", h = 0, pts = WELL },                                      -- THE ROCK WELL
        -- the strand's and the landing's nooks (p3a: free-standing `cut` pillars drew as tall overhanging towers across the
        -- camera - the strand's standing rocks are solid rock PIECES now, see props vl_rk*)
        { "disc", -196, 222, 16, h = Y }, { "disc", 186, 214, 14, h = Y },
        { "disc", -100, 296, 16, h = Y }, { "disc", 90, 294, 14, h = Y }, { "disc", 214, 160, 12, h = Y },
        { "disc", 150, 288, 12, h = Y }, { "disc", -160, 284, 12, h = Y }, { "disc", 204, 244, 10, h = Y },
      },
      -- league4: crown 22 (the default 70 u dark crown caps of the tall faces reached across the thin rock between the
      -- landing and the well and hung over the walk as the black wedges at the jet - p4a throat_jet_bubble)
      lowIn = { { -72, -296, 72, -228 } }, -- league4 p4b: the throat's flanks drawn low (OceanShape lowIn)
      face = { crown = 22, h = 110, over = 20, amp = 14, scale = 26, low = 14, lowCrown = 40, tile = 56, tex = ROCK, crownTex = ROCK, tint = { 140, 152, 168 }, drips = 30, topDark = 0.75, seed = 504,
        strata = { period = 24, amp = 0.8, seam = 0.4, wave = 5 } },
      ledge = { amp = 5, tex = ROCK, tint = { 150, 162, 178 } },
    },
    lake = { water = { "vl_lake", "vl_well" }, y = 3, minY = 0.4 },
    boulders = {
      { 40, 30, 14, 10 }, -- (the stack in the lake: a drawn rock, was a `cut` tower)
      { -230, 120, 12, 8 }, { 230, -40, 14, 9 }, { -60, 90, 10, 7 }, { 170, 60, 10, 7 }, { -200, -90, 12, 8 },
      { -60, 280, 10, 7, y = Y }, { 90, 270, 9, 6, y = Y }, { 160, -180, 10, 7, y = Y }, { -150, -244, 9, 6, y = Y },
    },
    glows = {
      { 0, 6, 270, 10, c = { 1.0, 0.78, 0.45 } }, { -120, 6, -200, 9, c = { 1.0, 0.78, 0.45 } },
      { 0, 4, -322, 18, c = { 0.25, 0.55, 0.95 }, pulse = 0.7 }, { -120, 6, 25, 8, c = { 0.35, 0.7, 1.0 }, pulse = 0.9 },
      { 115, 6, -40, 8, c = { 0.35, 0.7, 1.0 }, pulse = 0.9 },
    },
  },
  look = { cam = { dist = 240, pitch = 0.8 }, mist = { { x = 0, z = 0, r = 220, y = 4, c = { 0.5, 0.6, 0.75 }, a = 0.16 }, { x = 0, z = -322, r = 50, y = 4, c = { 0.5, 0.7, 0.9 }, a = 0.2 } },
    dust = { rate = 6, x0 = -260, z0 = -360, x1 = 260, z1 = 320, h = 110, c = { 0.85, 0.9, 1.0 }, a = 0.25, wind = 0.15 } },
  obstacles = {
    { id = "vl_lake", kind = "water", x = 0, y = 0, z = 10, r = 250, poly = LAKE, holes = { ISLET_W, ISLET_E }, wild = "league.vr4", rate = 0.05 },
    { id = "vl_well", kind = "water", x = 0, y = 0, z = -322, r = 40, poly = WELL },
    { id = "vl_deep", kind = "deep", x = 0, y = 0, z = -326, r = 20, poly = DEEP, to = { room = "plus:vr_sunken", entry = 1 } },
    -- the burst spring across the passage: FREEZE plugs it (for good)
    { id = "vl_jet", kind = "jet", x = 0, y = Y, z = -262, f = 90, r = 12, piece = "under.pipe_elbow", scale = 0.6, flag = "league.vl_jet", look = "league.vl_jet_look" },
    { id = "vl_sign", kind = "sign", x = 46, y = Y, z = 250, f = 180, look = "league.vl_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "vl_swim_w", char = 27, x = -124, y = Y, z = 24, f = 90, trainer = "league.vr_swim_cora", sight = 60, name = "league.vr_swim_cora_name" },
    { id = "vl_swim_e", char = 49, x = 116, y = Y, z = -38, f = 270, trainer = "league.vr_swim_maddox", sight = 60, name = "league.vr_swim_maddox_name" },
    { id = "vl_ace", char = 7, x = -110, y = Y, z = -206, f = 90, trainer = "league.vr_ace_sabine", sight = 60, name = "league.vr_ace_sabine_name" },
  },
  props = {
    -- the south strand: the crew's rowboat beached, lanterns at the way in, ropes and crates
    { id = "vl_boat", seat = false, piece = "original2.rowboat", x = -90, y = Y, z = 196, f = 70, solid = false },
    { id = "vl_lan1", piece = "original3.lantern_post", x = -26, y = Y, z = 296, f = 0, solid = false },
    { id = "vl_lan2", piece = "original3.lantern_post", x = 26, y = Y, z = 296, f = 0, solid = false },
    { id = "vl_rope", piece = "original2.rope_coil", x = -50, y = Y, z = 220, f = 30, solid = false },
    { id = "vl_crates", piece = "pyrite.crate_pair", x = 120, y = Y, z = 240, f = 200, scale = 0.7 },
    { id = "vl_net", piece = "original2.net_rack", x = 150, y = Y, z = 196, f = 250, solid = false },
    { id = "vl_reeds1", piece = "original.reeds", x = 60, y = Y, z = 170, f = 0, solid = false },
    { id = "vl_reeds2", piece = "original.reeds", x = -160, y = Y, z = 190, f = 0, solid = false },
    { id = "vl_col1", piece = "original3.ruin_column", x = -186, y = Y, z = 236, f = 10, scale = 1.1 },
    { id = "vl_moss1", piece = "relic_forest.rock_moss_a", x = 176, y = Y, z = 220, f = 90, scale = 0.8 },
    -- the strand's standing rocks (solid: the shape / density standard; low, so the camera sees over them)
    { id = "vl_rk1", piece = "desert.rock_cluster", x = -40, y = Y, z = 215, f = 30, scale = 0.7 },
    { id = "vl_rk2", piece = "desert.boulder_d", x = 80, y = Y, z = 214, f = 120, scale = 0.9 },
    { id = "vl_rk3", piece = "relic_forest.rock_moss_a", x = -112, y = Y, z = 246, f = 200, scale = 0.8 },
    { id = "vl_rk4", piece = "desert.boulder_g", x = 132, y = Y, z = 270, f = 60, scale = 0.9 },
    { id = "vl_rk5", piece = "desert.rock_pair_low", x = -70, y = Y, z = 264, f = 10, scale = 0.7 },
    { id = "vl_rk6", piece = "desert.rock_cluster", x = -150, y = Y, z = 262, f = 250, scale = 0.9 },
    { id = "vl_rk7", piece = "desert.boulder_d", x = -170, y = Y, z = -204, f = 300, scale = 0.8 },
    { id = "vl_rk8", piece = "desert.boulder_g", x = -205, y = Y, z = 192, f = 140, scale = 0.7 },  -- br3e: compactness 9.7
    { id = "vl_rk9", piece = "desert.rock_pair_low", x = 64, y = Y, z = 272, f = 80, scale = 0.7 },
    { id = "vl_hang1", piece = "agate.root_hanging", x = -150, y = 62, z = 226, f = 0, scale = 1.4, solid = false }, -- br3a: over the strand (was over the water)
    { id = "vl_hang2", piece = "agate.root_hanging", x = 110, y = 62, z = -210, f = 90, scale = 1.3, solid = false }, -- br3a: over the landing
    -- the islets: barnacled rock, reeds
    { id = "vl_barn1", piece = "original3.barnacle_rock", x = -146, y = Y, z = 36, f = 0, scale = 0.6 },
    { id = "vl_barn2", piece = "original3.barnacle_rock", x = 132, y = Y, z = -24, f = 120, scale = 0.55 },
    { id = "vl_reeds3", piece = "original.reeds", x = -100, y = Y, z = 44, f = 0, solid = false },
    -- the far landing: the rangers' survey post, a lantern, the burst spring's rubble
    { id = "vl_lan3", piece = "lights.barrel_lantern", x = -140, y = Y, z = -180, f = 0, solid = false },
    { id = "vl_lan4", piece = "lights.barrel_lantern", x = 40, y = Y, z = -236, f = 0, solid = false },
    { id = "vl_col2", piece = "original3.ruin_column", x = 160, y = Y, z = -170, f = 30, scale = 1.0 },
    { id = "vl_shard1", piece = "desert.rock_shards", x = -30, y = Y, z = -238, f = 60, scale = 0.6, solid = false },
    { id = "vl_rock1", piece = "desert.rock_cluster", x = 100, y = Y, z = -226, f = 200, scale = 0.7 },
    { id = "vl_fern1", piece = "mt_battle.fern_cluster_a", x = -60, y = Y, z = -170, f = 0, solid = false },
    { id = "vl_moss2", piece = "relic_forest.rock_moss_b", x = -186, y = Y, z = -190, f = 0, scale = 0.7 },
    -- league4: the throat's ROCK SPURS (solid box rock, 27 u x 0.75 = low: the camera sees over them), the jet between them
    { id = "vl_spur_w", piece = "desert.rock_blocks", x = -40, y = Y, z = -262, f = 0, scale = 0.75, solid = false },  -- league4 (its collision = ground.blocks: the reach audit sees it)
    { id = "vl_spur_e", piece = "desert.rock_blocks", x = 40, y = Y, z = -262, f = 180, scale = 0.75, solid = false }, -- league4
    { id = "vl_spur_rub", piece = "desert.rock_shards", x = 30, y = Y, z = -244, f = 140, scale = 0.5, solid = false }, -- league4
  },
  finds = {
    { id = "vl_f1", x = -136, z = 10, item = 7, n = 3 },                      -- DIVE BALL x3 (the west islet)
    { id = "vl_f2", x = 120, z = -56, item = 37, n = 1 },                     -- MAX ELIXIR (the east islet)
    { id = "vl_f3", x = 170, z = -196, item = 107, n = 1, hidden = true },    -- BIG PEARL (the landing's east alcove, hidden)
  },
  doors = {
    { id = "vl_out", x = 0, y = Y, z = 318, r = 12, to = { room = "plus:vr_deep", entry = 2 } },
  },
}
