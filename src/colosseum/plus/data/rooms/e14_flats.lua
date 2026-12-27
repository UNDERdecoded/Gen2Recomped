-- COLOSSEUM+ RAYQUAZA round 7 room "plus:e14_flats": R14 THE GLASS FLATS (chapter E14 "The Glass Labyrinth", COLOSSEUM_PLUS.md
-- 3.5 E14, 9 #24, 10.5 `r14`, 31.18). Deep desert west off R1's long road (legends/LegendKeys roomAdds on plus:road_r1): sand
-- that lightning has struck so often it has fused into GLASS - sheets of it underfoot, shard fields, lightning-glass tubes
-- (fulgurites) standing out of the crust - and still the storm strikes (plus/spire/GlassLook: bolts, flash pools, glints).
-- North, MEWTWO's power has raised the GLASS LABYRINTH: a ring of glass spires and walls round the gate.
-- A NEW outdoor layout (hm/HmGround `canyon`, relief mounds; no box): the road's track in from the south, the shard field
-- north-west under the storm, the RETRIEVAL TEAM's camp east (tents, the tracker's console, supply crates - a rest), dune
-- ridges, the labyrinth's face across the north. Assembled BY REFERENCE (Phenac's sand, Pyrite's red rock and dirt,
-- Realgam's marble tinted to glass, the desert kit's rocks / hoodoos) + the glass kit (library_r7, Blender originals).
-- Wild: `dex_roads.r14_sand` (day) / `r14_night` on the flats (10.5). Hands DOREN and IVO (sight).
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local GLASS = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }
local function glassPatch(x, z, r, t) return { x = x, z = z, r = r, s = "glass", tint = t or { 214, 232, 236 } } end
-- the glass field's scatter (seeded: the same every load): shard clusters and lightning glass over the struck ground, small
-- spires further north - denser toward the storm and the labyrinth
local SCATTER = {}
do
  local function h(i, k) local n = math.sin(i * 127.1 + k * 311.7) * 43758.5453; return n - math.floor(n) end
  local n = 0
  for i = 1, 46 do
    local x = -400 + 800 * h(i, 1)
    local z = -380 + 640 * h(i, 2) ^ 1.4
    local onTrack = math.abs(x - (z > 20 and 10 or -10)) < 40
    local camp = x > 170 and z > -40 and z < 230
    if not onTrack and not camp then
      n = n + 1
      local r = h(i, 3)
      local piece = r < 0.5 and "glasslab.shards" or (r < 0.78 and "glasslab.fulgurite" or "glasslab.spire")
      local sc = piece == "glasslab.spire" and (0.45 + 0.5 * h(i, 4)) or (0.8 + 0.6 * h(i, 4))
      SCATTER[#SCATTER + 1] = { id = "e14_sc" .. n, piece = piece, x = math.floor(x), y = 0, z = math.floor(z), f = math.floor(360 * h(i, 5)), scale = sc,
        solid = piece ~= "glasslab.shards" }
    end
  end
end
return {
  kind = "room",
  outdoors = true,
  id = "plus:e14_flats",
  base = "M1_houseA_1F",
  title = "THE GLASS FLATS",
  -- 1 = in from R1's long road (south); 2 = back out of the labyrinth's gate (north)
  entries = { { 0, 0, 400, 180 }, { 0, 0, -350, 0 } },
  ground = {
    seatProps = true, -- props seated on the terrain (legends/LegendGround)
    kind = "canyon", x0 = -440, z0 = -460, x1 = 440, z1 = 460,
    camCut = { h = 12 },
    blocks = {
      -- the labyrinth's face (its glass walls stand along it; the gate is the one way in)
      { -440, -460, -34, -400 }, { 34, -460, 440, -400 },
    },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 6, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 200, 176, 140 }, hold = 0.5 } },
      faces = { inset = 2, peaks = 5, tint = { 196, 150, 118 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { glass = GLASS, dirt = DIRT },
      patches = {
        -- fused-glass sheets: the storm's strike field (north-west) and the scars it left elsewhere
        glassPatch(-240, -230, 120), glassPatch(-110, -300, 80), glassPatch(-300, -60, 70), glassPatch(140, -260, 70, { 200, 224, 232 }),
        glassPatch(60, 60, 50, { 222, 236, 236 }), glassPatch(-160, 170, 46), glassPatch(260, -120, 40),
        glassPatch(-60, -200, 90), glassPatch(80, -330, 90), glassPatch(-380, -330, 60), glassPatch(330, -300, 70), glassPatch(-250, 260, 50),
        glassPatch(160, -60, 60), glassPatch(-60, 40, 40), glassPatch(-330, 200, 40),
        { x = 250, z = 110, r = 90, s = "dirt", tint = { 170, 140, 110 } },   -- the camp's trodden yard
      },
      trails = {
        { pts = { { 0, 450 }, { 20, 320 }, { -10, 180 }, { 10, 20 }, { -20, -160 }, { 0, -300 }, { 0, -380 } }, w = 22, lift = 1.0, tint = { 168, 140, 110 } },
        { pts = { { 10, 20 }, { 140, 70 }, { 230, 100 } }, w = 16, lift = 1.0, tint = { 168, 140, 110 } },
      },
      relief = { seed = 1401, noise = { amp = 2.6, scale = 56 }, trails = 1.0,
        mounds = { { -330, 330, 70, 50, 12, 20 }, { 330, 330, 60, 44, 10, -10 }, { -360, 80, 50, 70, 10, 0 }, { 360, -60, 50, 60, 10, 0 },
          { 120, 230, 60, 40, 8, 30 }, { -150, 60, 50, 36, 7, -20 }, { 220, -300, 60, 40, 9, 0 } },
        flat = { { 0, 400, 34 }, { 250, 100, 90 }, { 0, -350, 40 }, { -240, -230, 80 } },
        shade = { k = 0.35 } } },
    clear = { 0.62, 0.6, 0.7 },
    light = { amb = { 0.62, 0.6, 0.68 }, inf = { { 0.35, 0.82, 0.45, 0.95, 0.9, 0.95 } },
      pts = { { 250, 30, 110, 1.0, 0.72, 0.42, k = { 1, 0.006, 0.0002 } } } },
    terrain = { surfaces = { rock = ROCK, dust = SAND, glass = GLASS }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.72, 0.7, 0.82, 0.07 } },
  look = {
    cam = { dist = 330, pitch = 0.8 },
    decals = {
      -- scorch marks where the lightning struck, cracks in the glass crust
      { -230, -240, 60, 50, 20, kind = "blot", c = { 40, 36, 44 }, a = 0.4 }, { -120, -310, 40, 30, 60, kind = "blot", c = { 40, 36, 44 }, a = 0.35 },
      { -300, -60, 50, 40, 0, kind = "cracks", c = { 90, 110, 120 }, a = 0.4 }, { 140, -260, 50, 40, 0, kind = "cracks", c = { 90, 110, 120 }, a = 0.4 },
      { 60, 60, 40, 30, 10, kind = "cracks", c = { 100, 120, 130 }, a = 0.35 },
    },
    pools = {
      { 250, 110, 40, c = { 1.0, 0.7, 0.4 }, a = 0.2 },                    -- the camp lamp
      { 0, -380, 90, c = { 0.75, 0.6, 1.0 }, a = 0.18 },                   -- the labyrinth's gate glows
    },
    glows = { { 0, 40, -420, 70, c = { 0.75, 0.55, 1.0 }, a = 0.3, pulse = 1.2 } },
    dust = { rate = 16, x0 = -420, z0 = -440, x1 = 420, z1 = 440, h = 40, c = { 0.85, 0.82, 0.9 }, a = 0.3, wind = 6 },
    flags = { { 286, 150, 40, w = 12, h = 6, f = 0, c = { 90, 52, 130 }, c2 = { 216, 168, 64 }, wind = 2.0 } },
    grade = { 0.94, 0.94, 1.04, 0.06, vignette = 0.45 },
  },
  -- the glass storm (strikes over the shard field), glints on the fused sand (plus/spire/GlassLook)
  spire = { glass = {
    storm = { x0 = -380, z0 = -380, x1 = -100, z1 = -120, every = 4.5, top = 560 },
    glints = { { -360, -360, -120, -100, n = 70 }, { -340, -120, -260, 0, n = 20 }, { 100, -320, 180, -200, n = 24 }, { 20, 20, 100, 100, n = 14 } },
  } },
  obstacles = {
    { id = "e14_flats_sign", kind = "sign", x = 40, y = 0, z = 380, f = 0, look = "e14.flats_sign", piece = "original3.signpost_old" },
    { id = "e14_camp_log", kind = "sign", x = 186, y = 0, z = 40, f = 300, -- postgame8: was (216, -10), inside the console's collider (build-right scan); by the camp lane
      look = "e14.camp_log", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "e14_doren", char = 29, x = 120, y = 0, z = 150, f = 270, trainer = "e14.doren", sight = 60, name = "e14.doren_name" },
    { id = "e14_ivo", char = 42, x = -120, y = 0, z = -120, f = 90, trainer = "e14.ivo", sight = 60, name = "e14.ivo_name" },
  },
  triggers = {
    { id = "e14_flats_in", x = 0, y = 0, z = 370, w = 60, d = 12, script = "e14.flats_in", when = { flag = "e14.flats_scene", is = false } },
    { id = "e14_camp_aid", x = 296, y = 0, z = 176, w = 14, d = 12, script = "e14.first_aid", uxHint = "heal" },
  },
  -- cpcred1 (E14 now comes BEFORE the credits, Mt. Battle's window): the flats roll R6's storm-country tables (ELECTRIKE /
  -- MAGNEMITE / VOLTORB / GLIGAR ..., the main story's band) instead of R14's post-game ones; R14 itself still rolls those
  zones = {
    { id = "e14_sand_w", x = -150, y = 0, z = 120, w = 120, d = 120, h = 30, table = "dex_roads.r6_sand", night = "dex_roads.r6_night", rate = 0.035 }, -- cpcred1
    { id = "e14_sand_e", x = 140, y = 0, z = -150, w = 100, d = 90, h = 30, table = "dex_roads.r6_sand", night = "dex_roads.r6_night", rate = 0.035 }, -- cpcred1
    { id = "e14_shards", x = -240, y = 0, z = -230, w = 110, d = 100, h = 30, table = "dex_roads.r6_rock", night = "dex_roads.r6_night", rate = 0.03 }, -- cpcred1
  },
  props = (function(list) for _, p in ipairs(SCATTER) do list[#list + 1] = p end; return list end)({
    -- THE LABYRINTH's FACE: glass spires in a ring, fused walls between them, the gate's arch
    { id = "e14_gate_arch", piece = "glasslab.arch", x = 0, y = 0, z = -404, f = 0, scale = 1.25, solid = false },
    { id = "e14_spire_w", piece = "glasslab.spire", x = -70, y = 0, z = -420, f = 20, scale = 1.5 },
    { id = "e14_spire_e", piece = "glasslab.spire", x = 72, y = 0, z = -416, f = 200, scale = 1.4 },
    { id = "e14_spire_w2", piece = "glasslab.spire", x = -250, y = 0, z = -430, f = 90, scale = 1.8 },
    { id = "e14_spire_e2", piece = "glasslab.spire", x = 260, y = 0, z = -426, f = 300, scale = 1.7 },
    { id = "e14_spire_far", piece = "glasslab.spire", x = 10, y = 0, z = -456, f = 140, scale = 2.4, solid = false },
    { id = "e14_face_w1", piece = "glasslab.wall", x = -130, y = 0, z = -410, f = 0, scale = 1.3 },
    { id = "e14_face_w2", piece = "glasslab.wall", x = -190, y = 0, z = -414, f = 8, scale = 1.3 },
    { id = "e14_face_w3", piece = "glasslab.wall", x = -330, y = 0, z = -420, f = 352, scale = 1.4 },
    { id = "e14_face_w4", piece = "glasslab.wall", x = -400, y = 0, z = -424, f = 10, scale = 1.4 },
    { id = "e14_face_e1", piece = "glasslab.wall", x = 132, y = 0, z = -410, f = 0, scale = 1.3 },
    { id = "e14_face_e2", piece = "glasslab.wall", x = 192, y = 0, z = -414, f = 352, scale = 1.3 },
    { id = "e14_face_e3", piece = "glasslab.wall", x = 330, y = 0, z = -420, f = 8, scale = 1.4 },
    { id = "e14_face_e4", piece = "glasslab.wall", x = 400, y = 0, z = -424, f = 350, scale = 1.4 },
    -- THE SHARD FIELD under the storm (north-west): sheets, splinters, lightning glass
    { id = "e14_sh1", piece = "glasslab.shards", x = -260, y = 0, z = -250, f = 0, scale = 1.4, solid = false },
    { id = "e14_sh2", piece = "glasslab.shards", x = -190, y = 0, z = -190, f = 70, scale = 1.2, solid = false },
    { id = "e14_sh3", piece = "glasslab.shards", x = -320, y = 0, z = -170, f = 140, scale = 1.3, solid = false },
    { id = "e14_sh4", piece = "glasslab.shards", x = -140, y = 0, z = -300, f = 210, scale = 1.1, solid = false },
    { id = "e14_sh5", piece = "glasslab.shards", x = -280, y = 0, z = -330, f = 300, scale = 1.2, solid = false },
    { id = "e14_sh6", piece = "glasslab.shards", x = 150, y = 0, z = -270, f = 30, scale = 1.1, solid = false },
    { id = "e14_sh7", piece = "glasslab.shards", x = 70, y = 0, z = 70, f = 110, scale = 0.9, solid = false },
    { id = "e14_sh8", piece = "glasslab.shards", x = -170, y = 0, z = 180, f = 250, scale = 1.0, solid = false },
    { id = "e14_fu1", piece = "glasslab.fulgurite", x = -220, y = 0, z = -270, f = 0, scale = 1.4 },
    { id = "e14_fu2", piece = "glasslab.fulgurite", x = -330, y = 0, z = -250, f = 120, scale = 1.2 },
    { id = "e14_fu3", piece = "glasslab.fulgurite", x = -170, y = 0, z = -240, f = 240, scale = 1.0 },
    { id = "e14_fu4", piece = "glasslab.fulgurite", x = -300, y = 0, z = -60, f = 60, scale = 1.3 },
    { id = "e14_fu5", piece = "glasslab.fulgurite", x = 140, y = 0, z = -240, f = 200, scale = 1.1 },
    { id = "e14_fu6", piece = "glasslab.fulgurite", x = 260, y = 0, z = -120, f = 300, scale = 1.0 },
    { id = "e14_fu7", piece = "glasslab.fulgurite", x = -110, y = 0, z = -330, f = 30, scale = 1.2 },
    { id = "e14_sp_s1", piece = "glasslab.spire", x = -320, y = 0, z = -300, f = 60, scale = 0.9 },
    { id = "e14_sp_s2", piece = "glasslab.spire", x = -140, y = 0, z = -150, f = 200, scale = 0.7 },
    { id = "e14_sp_s3", piece = "glasslab.spire", x = 200, y = 0, z = -330, f = 110, scale = 0.8 },
    -- the desert round it (by reference): ridges, rocks, hoodoos, a lone dead tree
    { id = "e14_rk1", piece = "desert.boulder_c", x = -340, y = 0, z = 300, f = 0, scale = 1.1 },
    { id = "e14_rk2", piece = "desert.hoodoo_a", x = -380, y = 0, z = 160, f = 40, scale = 1.0 },
    { id = "e14_rk3", piece = "desert.hoodoo_b", x = 380, y = 0, z = 280, f = 200, scale = 1.0 },
    { id = "e14_rk4", piece = "desert.rock_cluster", x = 340, y = 0, z = -40, f = 90, scale = 0.9 },
    { id = "e14_rk5", piece = "desert.boulder_c", x = -60, y = 0, z = 260, f = 70, scale = 0.7 },
    { id = "e14_rk6", piece = "desert.rock_flat_a", x = 90, y = 0, z = 300, f = 20, scale = 1.2, solid = false },
    { id = "e14_rk7", piece = "desert.rock_cluster", x = -240, y = 0, z = 40, f = 300, scale = 0.8 },
    { id = "e14_rk8", piece = "desert.hoodoo_a", x = 160, y = 0, z = 330, f = 120, scale = 0.8 },
    { id = "e14_dead", piece = "relic_forest.trunk_tall", x = -60, y = 0, z = 120, f = 0, scale = 0.45 },
    -- THE RETRIEVAL TEAM's CAMP (east): tents, the tracker's console, supply crates (a rest), a lamp, the team's pennant
    { id = "e14_tent1", piece = "glasslab.tent", x = 250, y = 0, z = 60, f = 270, scale = 1.0 },
    { id = "e14_tent2", piece = "glasslab.tent", x = 320, y = 0, z = 120, f = 250, scale = 0.9 },
    { id = "e14_console", piece = "glasslab.console", x = 220, y = 0, z = 0, f = 300, scale = 1.0 },
    { id = "e14_crates", piece = "glasslab.crates", x = 296, y = 0, z = 196, f = 0, scale = 1.0 },
    { id = "e14_crates2", piece = "glasslab.crates", x = 200, y = 0, z = 150, f = 90, scale = 0.8 },
    { id = "e14_camp_lamp", piece = "lights.barrel_lantern", x = 250, y = 0, z = 110, f = 0, solid = false },
  }),
  doors = {
    { id = "to_road", x = 0, y = 0, z = 448, r = 14, to = { room = "plus:road_r1", entry = 99 } },
    { id = "to_gate", x = 0, y = 0, z = -392, r = 10, to = { room = "plus:e14_gate", entry = 1 },
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -400, f = 0 } }, -- the labyrinth's way in: the disc's glass sliding door (hm/HmDoor) under the glass arch
  },
  finds = {
    { id = "e14_find_shard", x = -330, y = 0, z = -210, item = 2, n = 2, hidden = true },   -- ULTRA BALL x2 in the shard field (hidden)
  },
}
