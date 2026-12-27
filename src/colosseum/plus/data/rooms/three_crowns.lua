-- COLOSSEUM+ CPLUS-PLACES-1 room "plus:three_crowns": THE THREE CROWNS (-- cpplaces1; USER 2026-12-26: "make sure the places in the
-- cutscenes we made are accessible"). The post-credits montage's birds sequence (intro/CpcShots places rime / thunder / emberrim,
-- one camera sweep west to east, each bird on its own peak) as a REAL WALKABLE PLACE: three summits round one saddle -
--   WEST  THE RIMEFROST CROWN  (y 40): the snow-capped perch, ice crystal clusters, drifts, a frozen tarn, falling snow;
--   MID   THE THUNDERHEAD CROWN (y 64): the bird's crag, the lattice lightning mast, storm-rock spikes, rain + lightning;
--   EAST  THE EMBER CROWN      (y 40): the crag, obsidian blades, a smoking vent, embers rising;
-- each with the hunters' CAPTURE SITE (what they left: sled / generator / tent, floodlights, crates) and its RECORD (A: the
-- capture log + what the bird left behind). Same landmarks and set pieces as the montage (assets/catalog/crowns.lua wraps the
-- montage's own library_cpworld3/4 models). WAY IN: post-credits, the AERIE II's drop skiff (quest "crowns": NAVIGATOR KIT on
-- the research deck flies Wes out; the pilot here flies him back). Lore: where the AERIE's hunters took ARTICUNO, ZAPDOS and
-- MOLTRES before the carrier sold them to HALVARD, LIESEL and KILNER (quests/cpaerie2.lua's manifest).
-- 1 = off the skiff (south, facing north)
local ROCK = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 56 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local SITE = function(id, x, y, z) return { id = "cr_site_" .. id, x = x, y = y, z = z, w = 34, d = 14, h = 40, walkIn = false,
  script = "crowns.site_" .. id, uxHint = { icon = "look", spent = { flag = "crowns." .. id } } } end
-- run b: an original model piece draws at its OWN size (assets/Pieces.fieldModel ignores scale), so the crowns pieces point at
-- room-sized registrations of the montage's models (data/models/library_cpplaces1.lua); a prop's `scale` here sizes only its collision
local ROOM = {
  kind = "room",
  outdoors = true,
  id = "plus:three_crowns",
  base = "M1_houseA_1F",
  title = "THE THREE CROWNS",
  entries = { { 0, 0, 220, 180 } },
  townMap = { near = "plus:ice_road", at = { 96, 8 }, entry = 1, fly = true, blurb = "mapmarks.three_crowns", visitedIf = { flag = "crowns.arrived" } }, -- cpplaces2: the travel map's FLY marker (far north over the sea; the skiff's pilot is the other way out)
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -330, z0 = -330, x1 = 330, z1 = 300, wallH = 0.6,
    dress = { floor = DUST, wall = ROCK, trim = ROCK, plate = DUST },
    levels = { { -330, -330, -140, -70, 40 }, { -100, -330, 100, -130, 64 }, { 140, -330, 330, -70, 40 } },
    ramps = { { -262, -70, -222, 14, 40, 0 }, { -22, -130, 22, -10, 64, 0 }, { 222, -70, 262, 14, 40, 0 } },
    blocks = { { -330, 262, 330, 300 } },   -- (behind the camera, not walked)
    -- cpplaces2: the montage's crowns are a NIGHT storm (dark violet-blue sky, the floodlights the brightest thing): was a daylight grey
    clear = { 0.12, 0.13, 0.21 },
    light = { amb = { 0.36, 0.37, 0.48 }, inf = { { 0.3, 0.85, 0.4, 0.58, 0.58, 0.72 } }, fog = { 600, 2200, 0.15, 0.16, 0.25 } },
    terrain = {
      surfaces = { rock = ROCK, dust = DUST },
      cliffs = { surface = "rock" },
      lumps = { { x = -150, z = 190, r = 18, h = 10 }, { x = 160, z = 120, r = 16, h = 9 }, { x = -300, z = 60, r = 20, h = 12 }, { x = 300, z = 40, r = 18, h = 11 } },
    },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 180, 176, 182 }, hold = 0.5 } },
      faces = { inset = 5, peaks = 24, tint = { 170, 170, 182 } }, scree = { n = 6, r = 8, h = 7 },
      patches = {
        { x = -235, y = 40, z = -200, r = 120, s = "dust", tint = { 236, 240, 250 } },   -- the RIMEFROST crown under snow
        { x = 0, y = 64, z = -230, r = 110, s = "dust", tint = { 120, 122, 136 } },      -- the THUNDERHEAD's scorched storm rock
        { x = 235, y = 40, z = -200, r = 120, s = "dust", tint = { 96, 62, 54 } },       -- the EMBER crown's ash and cinder
        { x = -200, z = 40, r = 90, s = "dust", tint = { 214, 218, 228 } },              -- snow blown down the west of the saddle
        { x = 200, z = 40, r = 90, s = "dust", tint = { 140, 112, 100 } },               -- ash drifted down the east
      } },
  },
  -- run a (sheets/crowns_vs_cutscene_a): the close field camera showed only floor - a wider, lower eye so the perches, spires,
  -- mast and the range read as in the montage; the summit backdrop (umbral/E12Summit) drops the land away round the crowns
  backdrop = { kind = "summit", x0 = -330, z0 = -330, x1 = 330, z1 = 300, drop = -300, krumm = 0.12,
    levels = { { -330, -330, -140, -70, 40 }, { -100, -330, 100, -130, 64 }, { 140, -330, 330, -70, 40 } },
    cairns = { { -60, 120, 0, 1.0 }, { 300, 120, 0, 0.9 } } },
  look = {
    cam = { dist = 330, pitch = 0.62 },
    -- the RIMEFROST: falling snow over the west, frost on the crown, the frozen tarn
    snow = { rate = 50, x0 = -330, z0 = -330, x1 = -110, z1 = 60, top = 150, wind = 6 },
    frost = { { -235, -200, 60, 0.85 }, { -290, -140, 40, 0.8 }, { -180, -280, 40, 0.8 }, { -200, -110, 34, 0.75 }, { -280, 0, 40, 0.6 }, { -190, 60, 34, 0.5 },
              { -300, -300, 40, 0.85 }, { -240, -300, 40, 0.85 }, { -170, -230, 40, 0.8 }, { -300, -250, 40, 0.85 }, { -290, -190, 40, 0.85 },
              { -170, -170, 40, 0.8 }, { -250, -150, 44, 0.8 }, { -160, -100, 34, 0.7 }, { -300, -90, 36, 0.75 }, { -240, -100, 30, 0.7 },
              { -300, 40, 40, 0.55 }, { -230, 20, 30, 0.45 }, { -160, 0, 30, 0.4 } },
    drifts = { { -312, -130, 22, 14, 6 }, { -160, -312, 26, 12, 7 }, { -318, -310, 18, 18, 8 }, { -150, -200, 14, 30, 5 }, { -316, 20, 18, 24, 6 } },
    ice = { { -205, -312, -150, -262, y = 40.2, r = 16 } },
    sparkle = 4,
    -- the THUNDERHEAD: rain over the middle crown, lightning at the mast's rod
    rain = { rate = 180, x0 = -110, z0 = -330, x1 = 110, z1 = -40, top = 180, slant = 20 },
    storm = { every = 7, at = { -60, 140, -280 }, r = 60 },
    -- the EMBER: sparks rising from the rim, the vent's smoke
    embers = { rate = 36, x0 = 140, z0 = -330, x1 = 330, z1 = -70, y = 40, top = 150 },
    mist = { { 300, -252, 14, y = 48, c = { 0.32, 0.27, 0.26 }, a = 0.5, rise = 8, top = 130 },
             { -240, -120, 50, y = 40 }, { 0, 120, 80, y = 0 } },
    glows = {
      { -235, 78, -232, 26, c = { 0.6, 0.9, 1.0 }, a = 0.24, pulse = 3 },          -- the rime perch's frost light
      { 0, 100, -252, 26, c = { 1.0, 0.92, 0.35 }, a = 0.24, pulse = 4 },          -- the storm perch
      { -60, 138, -280, 14, c = { 1.0, 0.95, 0.55 }, a = 0.5, pulse = 7 },         -- the lightning rod
      { 235, 70, -232, 26, c = { 1.0, 0.5, 0.15 }, a = 0.28, pulse = 2.5 },        -- the ember perch
      { 300, 50, -252, 14, c = { 1.0, 0.45, 0.1 }, a = 0.55, pulse = 2 },          -- the vent's throat
      { 180, 42, -120, 10, c = { 1.0, 0.4, 0.08 }, a = 0.4, pulse = 1.6 }, { 300, 42, -100, 9, c = { 1.0, 0.4, 0.08 }, a = 0.35, pulse = 1.9 },  -- lava seams
      { -290, 70, -200, 18, c = { 1.0, 0.95, 0.8 }, a = 0.3 }, { 300, 70, -200, 18, c = { 1.0, 0.9, 0.7 }, a = 0.3 },                         -- floodlights
    },
    grade = { 0.32, 0.34, 0.56, 0.14, vignette = 0.5 }, -- cpplaces2: night storm (was 0.95, 0.96, 1.04, 0.05)
    -- cpplaces2: the THUNDERHEAD's standing storm darker still while Wes is on the middle crown / its ramp (LegendLook look.zones)
    zones = { { -110, -330, 110, -10, grade = { 0.08, 0.1, 0.22, 0.26, vignette = 0.55 } } },
  },
  obstacles = {
    { id = "cr_sign", kind = "sign", x = -44, y = 0, z = 170, f = 160, look = "crowns.sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "cr_pilot", char = 19, x = 64, y = 0, z = 196, f = 270, talk = "crowns.talk_pilot", name = "crowns.pilot_name" },
  },
  triggers = {
    { id = "cr_arrive", x = 0, y = 0, z = 196, w = 90, d = 30, h = 40, walkIn = true, script = "crowns.arrive", uxHint = false,
      when = { flag = "crowns.arrive_scene", is = false } },
    SITE("rime", -235, 40, -192), SITE("thunder", 0, 64, -214), SITE("ember", 235, 40, -192),
  },
  props = {
    -- the drop skiff on its pad (east of the landing)
    { id = "cr_skiff", piece = "crowns.skiff", x = 120, y = 8, z = 168, f = 300 },
    { id = "cr_skiff_b", piece = "crowns.skiff_b", x = 120, y = 8, z = 168, f = 300 },
    { id = "cr_skiff_c", piece = "crowns.skiff_c", x = 120, y = 8, z = 168, f = 300 },
    { id = "cr_skiff_d", piece = "crowns.skiff_d", x = 120, y = 8, z = 168, f = 300 },
    { id = "cr_skiff_e", piece = "crowns.skiff_e", x = 120, y = 8, z = 168, f = 300 },
    { id = "cr_skiff_f", piece = "crowns.skiff_f", x = 120, y = 8, z = 168, f = 300 },
    { id = "cr_pad_crate", piece = "crowns.crate", x = 70, y = 0, z = 230, f = 20 },
    -- WEST: THE RIMEFROST CROWN
    { id = "cr_r_perch", piece = "crowns.perch_snow", x = -235, y = 40, z = -232, f = 0 },
    { id = "cr_r_ice1", piece = "crowns.icespire_a", x = -305, y = 40, z = -150, f = 30 },
    { id = "cr_r_ice2", piece = "crowns.icespire_b", x = -175, y = 40, z = -292, f = 200 },
    { id = "cr_r_ice3", piece = "crowns.icespire_a", x = -312, y = 40, z = -288, f = 120, scale = 0.8 },
    { id = "cr_r_ice4", piece = "crowns.icespire_b", x = -160, y = 40, z = -150, f = 300, scale = 0.7 },
    { id = "cr_r_drift1", piece = "crowns.drift_a", x = -300, y = 40, z = -100, f = 20 },
    { id = "cr_r_drift2", piece = "crowns.drift_b", x = -300, y = 40, z = -230, f = 90 },
    { id = "cr_r_drift3", piece = "crowns.drift_a", x = -300, y = 0, z = 30, f = 140, scale = 0.8 },
    { id = "cr_r_sled", piece = "crowns.sled", x = -180, y = 40, z = -210, f = 70 },
    { id = "cr_r_crate", piece = "crowns.crate", x = -170, y = 40, z = -245, f = 10 },
    { id = "cr_r_flood", piece = "crowns.floodrig", x = -290, y = 40, z = -198, f = 60 },
    -- MID: THE THUNDERHEAD CROWN
    { id = "cr_t_perch", piece = "crowns.perch_storm", x = 0, y = 64, z = -252, f = 0 }, -- cpplaces2: storm slate (the plain perch read white)
    { id = "cr_t_mast", piece = "crowns.mast", x = -60, y = 64, z = -282, f = 20 },
    { id = "cr_t_mast_b", piece = "crowns.mast_b", x = -60, y = 64, z = -282, f = 20 },
    { id = "cr_t_mast_c", piece = "crowns.mast_c", x = -60, y = 64, z = -282, f = 20 },
    { id = "cr_t_stub", piece = "crowns.maststub", x = 62, y = 64, z = -200, f = 40 },
    { id = "cr_t_spike1", piece = "crowns.thunderspike_a", x = -82, y = 64, z = -168, f = 10 },
    { id = "cr_t_spike2", piece = "crowns.thunderspike_b", x = 82, y = 64, z = -306, f = 160 },
    { id = "cr_t_spike3", piece = "crowns.thunderspike_b", x = -84, y = 64, z = -306, f = 250, scale = 0.8 },
    { id = "cr_t_spike4", piece = "crowns.thunderspike_a", x = 84, y = 64, z = -160, f = 80, scale = 0.7 },
    { id = "cr_t_gen", piece = "crowns.generator", x = 58, y = 64, z = -282, f = 300 },
    { id = "cr_t_crate", piece = "crowns.crate", x = 36, y = 64, z = -306, f = 40 },
    -- EAST: THE EMBER CROWN
    { id = "cr_e_perch", piece = "crowns.perch_ember", x = 235, y = 40, z = -232, f = 180 }, -- cpplaces2: scorched basalt
    { id = "cr_e_obs1", piece = "crowns.obsidian_a", x = 305, y = 40, z = -150, f = 40 },
    { id = "cr_e_obs2", piece = "crowns.obsidian_b", x = 172, y = 40, z = -292, f = 220 },
    { id = "cr_e_obs3", piece = "crowns.obsidian_a", x = 312, y = 40, z = -300, f = 130, scale = 0.8 },
    { id = "cr_e_obs4", piece = "crowns.obsidian_b", x = 165, y = 40, z = -150, f = 300, scale = 0.8 },
    { id = "cr_e_smoke", piece = "crowns.smoke", x = 300, y = 40, z = -252, f = 0 }, -- cpplaces1 run c: on the vent (sweep: floated)
    { id = "cr_e_tent", piece = "crowns.dometent", x = 172, y = 40, z = -210, f = 90 },
    { id = "cr_e_flood", piece = "crowns.floodrig", x = 300, y = 40, z = -198, f = 300 },
    { id = "cr_e_crate", piece = "crowns.crate", x = 200, y = 40, z = -262, f = 60 },
    -- THE SADDLE between them: blown snow on the west, cinders on the east, the storm rock between
    { id = "cr_s_ice", piece = "crowns.icespire_b", x = -150, y = 0, z = 120, f = 60, scale = 0.6 },
    { id = "cr_s_spike", piece = "crowns.thunderspike_b", x = 150, y = 0, z = -40, f = 200, scale = 0.6 },
    { id = "cr_s_obs", piece = "crowns.obsidian_b", x = 170, y = 0, z = 110, f = 100, scale = 0.7 },
    { id = "cr_s_drift", piece = "crowns.drift_b", x = -120, y = 0, z = -30, f = 30, scale = 0.7 },
  },
  finds = {
    { id = "cr_f_rime", x = -300, z = -262, item = 68, n = 1, hidden = true },     -- RARE CANDY in the drift by the tarn
    { id = "cr_f_thunder", x = 70, z = -246, item = 71, n = 1, hidden = true },     -- PP MAX by the generator
    { id = "cr_f_ember", x = 260, z = -300, item = 45, n = 1, hidden = true },      -- SACRED ASH in the cinders
  },
  doors = {},
}
return ROOM
