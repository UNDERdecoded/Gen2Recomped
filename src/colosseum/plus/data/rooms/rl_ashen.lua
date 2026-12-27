-- COLOSSEUM+ CPLUS-PLACES-2 room "plus:rl_ashen": THE ASHEN STEPPE (-- cpplaces2; USER 2026-12-26: "make sure the places in the
-- cutscenes we made are accessible"). The opening cinematic's ENTEI land (intro/CpiShots4 LAND.caldera + CpiBeastLand: a burnt
-- plain under a caldera ridge, obsidian shards, lava seams, smoking vents) and the montage card THE ASHEN STEPPE (CpcShots /
-- CpcWorld D.ashen: charred trunks, a ruined wall line, glowing cracks) as a REAL WALKABLE PLACE:
--   SOUTH  the drop skiff's landing and its pilot (the way back to the AERIE II - always here);
--   MID    the ash flats: charred trees, obsidian blades, two smoking vents, lava cracks; THE OLD WALL LINE across the steppe
--          with its broken middle (the way north);
--   NORTH  ENTEI'S SHELF (y 20, a ramp up): the hunters' CAPTURE SITE - the scorched dome tent where it fought the pod,
--          floodlight, generator, crates; the RECORD (A: the log + what ENTEI left behind).
-- Embers on the wind and vent smoke (LegendLook embers / mist), a dark ember grade. WAY IN: post-credits, the AERIE II's drop
-- skiff (quest "roamlands", NAVIGATOR KIT); once visited, FLY lands here too (townMap, FLY only).
-- 1 = off the skiff (south, facing north)
local ROCK = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 56 }
local ASH = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 30 }
local DUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
local Y = 20 -- ENTEI'S SHELF
local props = {
  -- the drop skiff on the landing
  { id = "ra_skiff", piece = "crowns.skiff", x = 120, y = 8, z = 168, f = 300 },
  { id = "ra_skiff_b", piece = "crowns.skiff_b", x = 120, y = 8, z = 168, f = 300 },
  { id = "ra_skiff_c", piece = "crowns.skiff_c", x = 120, y = 8, z = 168, f = 300 },
  { id = "ra_skiff_d", piece = "crowns.skiff_d", x = 120, y = 8, z = 168, f = 300 },
  { id = "ra_skiff_e", piece = "crowns.skiff_e", x = 120, y = 8, z = 168, f = 300 },
  { id = "ra_skiff_f", piece = "crowns.skiff_f", x = 120, y = 8, z = 168, f = 300 },
  { id = "ra_pad_crate", piece = "crowns.crate", x = 70, y = 0, z = 232, f = 20 },
  -- THE OLD WALL LINE (the montage's ruined masonry), broken in the middle
  { id = "ra_w1", piece = "beastlands.ruinwall_a", x = -150, y = 0, z = -96, f = 0 },
  { id = "ra_w2", piece = "beastlands.ruinwall_b", x = -128, y = 0, z = -96, f = 0 },
  { id = "ra_w3", piece = "beastlands.ruinwall_a", x = -106, y = 0, z = -96, f = 0 },
  { id = "ra_w4", piece = "beastlands.ruinwall_a", x = 84, y = 0, z = -96, f = 0 },
  { id = "ra_w5", piece = "beastlands.ruinwall_b", x = 106, y = 0, z = -96, f = 0 },
  { id = "ra_w6", piece = "beastlands.ruinwall_a", x = 128, y = 0, z = -96, f = 0 },
  -- charred trees (the intro's burnt trunks / the montage's ring)
  { id = "ra_d1", piece = "beastlands.dead_a", x = -240, y = 0, z = -150, f = 30 },
  { id = "ra_d2", piece = "beastlands.dead_b", x = 252, y = 0, z = -130, f = 200 },
  { id = "ra_d3", piece = "beastlands.dead_b", x = -204, y = 0, z = 62, f = 110 },
  { id = "ra_d4", piece = "beastlands.dead_a", x = 222, y = 0, z = 74, f = 300 },
  { id = "ra_d5", piece = "beastlands.dead_a", x = -282, y = 0, z = 206, f = 250 },
  { id = "ra_d6", piece = "beastlands.dead_b", x = 276, y = 0, z = 214, f = 60 },
  { id = "ra_d7", piece = "beastlands.dead_a", x = -96, y = Y, z = -262, f = 160 },
  { id = "ra_d8", piece = "beastlands.dead_b", x = 112, y = Y, z = -266, f = 340 },
  -- obsidian blades and boulders
  { id = "ra_ob1", piece = "crowns.obsidian_a", x = -262, y = 0, z = -280, f = 40 },
  { id = "ra_ob2", piece = "crowns.obsidian_b", x = 282, y = 0, z = -282, f = 220 },
  { id = "ra_ob3", piece = "crowns.obsidian_b", x = 150, y = 0, z = 28, f = 100, scale = 0.8 },
  { id = "ra_ob4", piece = "crowns.obsidian_a", x = -152, y = 0, z = 8, f = 300, scale = 0.8 },
  { id = "ra_ob5", piece = "crowns.obsidian_b", x = 60, y = Y, z = -302, f = 160, scale = 0.8 },
  { id = "ra_rk1", piece = "beastlands.rock_hero", x = -62, y = 0, z = 140, f = 60 },
  { id = "ra_rk2", piece = "beastlands.rock_a", x = 162, y = 0, z = 160, f = 210 },
  { id = "ra_rk3", piece = "beastlands.rock_a", x = -84, y = Y, z = -180, f = 30 },
  -- the two vents (smoke columns; the throats glow)
  { id = "ra_sm1", piece = "crowns.smoke", x = -250, y = 0, z = -36, f = 0 },
  { id = "ra_sm2", piece = "crowns.smoke", x = 252, y = 0, z = -22, f = 0 },
  -- THE CAPTURE SITE on the shelf: the scorched dome tent, a floodlight, the generator, crates
  { id = "ra_tent", piece = "crowns.dometent", x = -66, y = Y, z = -222, f = 90 },
  { id = "ra_flood", piece = "crowns.floodrig", x = 64, y = Y, z = -200, f = 300 },
  { id = "ra_gen", piece = "crowns.generator", x = 40, y = Y, z = -294, f = 300 },
  { id = "ra_crate1", piece = "crowns.crate", x = 90, y = Y, z = -288, f = 40 },
  { id = "ra_crate2", piece = "crowns.crate", x = -104, y = Y, z = -296, f = 70 },
}
return {
  kind = "room",
  outdoors = true,
  id = "plus:rl_ashen",
  base = "M1_houseA_1F",
  title = "THE ASHEN STEPPE",
  entries = { { 0, 0, 220, 180 } },
  townMap = { near = "plus:cinderstep", at = { 396, 118 }, entry = 1, fly = true, blurb = "mapmarks.rl_ashen", visitedIf = { flag = "roamlands.ashen_arrived" } }, -- cpplaces2: FLY only (across the sea)
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -320, z0 = -320, x1 = 320, z1 = 300, wallH = 0.6,
    dress = { floor = ASH, wall = ROCK, trim = ROCK, plate = DUST },
    levels = { { -140, -320, 140, -170, Y } },
    ramps = { { -24, -170, 24, -100, Y, 0 } },
    blocks = { { -320, 262, 320, 300 } },   -- (behind the camera, not walked)
    clear = { 0.2, 0.12, 0.09 },
    light = { amb = { 0.42, 0.33, 0.3 }, inf = { { 0.25, 0.85, 0.4, 0.86, 0.6, 0.44 } }, fog = { 480, 1900, 0.24, 0.15, 0.11 } },
    terrain = {
      surfaces = { rock = ROCK, ash = ASH, dust = DUST },
      cliffs = { surface = "rock" },
      lumps = { { x = -150, z = 200, r = 20, h = 8 }, { x = 170, z = 110, r = 18, h = 7 }, { x = -290, z = 90, r = 22, h = 10 }, { x = 290, z = 60, r = 20, h = 9 } },
    },
    polish = { edge = { h = 5, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 120, 100, 92 }, hold = 0.5 } },
      faces = { inset = 5, peaks = 22, tint = { 120, 100, 96 } }, scree = { n = 6, r = 8, h = 7 },
      patches = {
        { x = 0, y = Y, z = -236, r = 80, s = "dust", tint = { 60, 40, 36 } },     -- ENTEI's scorch on the shelf
        { x = -250, z = -36, r = 60, s = "dust", tint = { 70, 50, 44 } },          -- the vents' cinder aprons
        { x = 252, z = -22, r = 60, s = "dust", tint = { 70, 50, 44 } },
        { x = 0, z = 60, r = 140, s = "ash", tint = { 150, 140, 136 } },           -- pale ash drifted over the flats
      } },
  },
  backdrop = { kind = "mesas", x0 = -320, z0 = -320, x1 = 320, z1 = 300, rim = 70, southTop = -2, levels = { { -140, -320, 140, -170, Y } } },
  look = {
    cam = { dist = 330, pitch = 0.62 },
    embers = { rate = 30, x0 = -320, z0 = -320, x1 = 320, z1 = 220, y = 0, top = 140 },
    mist = { { -250, -36, 14, y = 8, c = { 0.3, 0.26, 0.25 }, a = 0.5, rise = 8, top = 120 }, { 252, -22, 14, y = 8, c = { 0.3, 0.26, 0.25 }, a = 0.5, rise = 8, top = 120 },
             { 0, 40, 90, y = 2, c = { 0.4, 0.34, 0.32 }, a = 0.12 } },
    glows = {
      { -250, 6, -36, 14, c = { 1.0, 0.45, 0.1 }, a = 0.55, pulse = 2 },          -- the vents' throats
      { 252, 6, -22, 14, c = { 1.0, 0.45, 0.1 }, a = 0.55, pulse = 2.3 },
      { -120, 2, 40, 10, c = { 1.0, 0.4, 0.08 }, a = 0.4, pulse = 1.6 }, { 130, 2, -40, 9, c = { 1.0, 0.4, 0.08 }, a = 0.35, pulse = 1.9 },  -- lava cracks
      { 60, 2, 110, 9, c = { 1.0, 0.4, 0.08 }, a = 0.35, pulse = 1.4 }, { -200, 2, -220, 9, c = { 1.0, 0.4, 0.08 }, a = 0.35, pulse = 2.1 },
      { 0, Y + 4, -236, 34, c = { 1.0, 0.5, 0.18 }, a = 0.16, pulse = 1.8 },      -- ENTEI's scorch, still warm
      { 64, Y + 30, -200, 16, c = { 1.0, 0.9, 0.7 }, a = 0.3 },                   -- the floodlight
    },
    grade = { 1.04, 0.9, 0.84, 0.1, vignette = 0.45 },
  },
  obstacles = {
    { id = "ra_sign", kind = "sign", x = -44, y = 0, z = 170, f = 160, look = "roamlands.ashen_sign", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "ra_pilot", char = 19, x = 64, y = 0, z = 196, f = 270, talk = "roamlands.talk_pilot", name = "roamlands.pilot_name" },
  },
  triggers = {
    { id = "ra_arrive", x = 0, y = 0, z = 196, w = 90, d = 30, h = 40, walkIn = true, script = "roamlands.arrive_ashen", uxHint = false,
      when = { flag = "roamlands.ashen_scene", is = false } },
    { id = "ra_site", x = 0, y = Y, z = -214, w = 34, d = 14, h = 40, walkIn = false, script = "roamlands.site_ashen",
      uxHint = { icon = "look", spent = { flag = "roamlands.ashen" } } },
  },
  props = props,
  finds = {
    { id = "ra_f1", x = -128, z = -110, item = 25, n = 1, hidden = true },   -- MAX REVIVE in the ash behind the arched wall
    { id = "ra_f2", x = 222, z = 96, item = 45, n = 1, hidden = true },      -- SACRED ASH by a charred tree
  },
  doors = {},
}
