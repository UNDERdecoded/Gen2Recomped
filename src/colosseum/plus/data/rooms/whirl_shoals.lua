-- COLOSSEUM+ KYOGRE round 9 room "plus:whirl_shoals": THE WHIRL SHOALS (LQ08 "Silver in the Storm"; COLOSSEUM_PLUS.md 9 #27).
-- Open sea north-west of the Saltwind Isles under a standing STORM: rain in sheets, wind drift on the water, whitecaps,
-- lightning (legends/LegendLook rain / storm / grade; ocean/OceanWhirl wind / swell). CAPTAIN MORROW's ship rides at anchor in
-- the north (drawn - ocean/OceanHull; its footprint a raised tier nobody climbs), ringed by WHIRLPOOLS that draw a SURFer in,
-- spin him and throw him back out. The way: in from the south, past SAILOR SKIFF's skerry, between the whirlpools east, to the
-- dark water off the ship's stern - DIVE (plus:whirl_grotto). Reef stacks and a wreck buoy; the sea out to the horizon.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local SEA = { { -560, -720 }, { 560, -720 }, { 560, 720 }, { -560, 720 } }
local SKERRY = { { -196, 400 }, { -150, 384 }, { -92, 392 }, { -56, 418 }, { -70, 452 }, { -128, 468 }, { -186, 452 }, { -210, 426 } }
local STACK1 = { { -388, 120 }, { -350, 96 }, { -316, 114 }, { -322, 160 }, { -362, 176 }, { -394, 154 } }
local STACK2 = { { 330, 330 }, { 372, 318 }, { 396, 352 }, { 378, 392 }, { 338, 388 }, { 318, 360 } }
local STACK3 = { { 286, -360 }, { 330, -380 }, { 360, -344 }, { 340, -300 }, { 296, -306 } }
local STACK4 = { { -360, -470 }, { -316, -494 }, { -282, -460 }, { -300, -416 }, { -346, -420 } }
local DEEP = { { 82, -214 }, { 110, -226 }, { 138, -214 }, { 146, -188 }, { 132, -164 }, { 104, -158 }, { 80, -172 }, { 74, -194 } }
local function out(x, z, r) return { x, z + r + 46, 180 } end -- thrown back out on the south side (the way he came)
local W = {
  { id = "w1", x = -150, z = 250, r = 110 }, { id = "w2", x = 230, z = 230, r = 95 }, { id = "w3", x = -20, z = 20, r = 110 },
  { id = "w4", x = -260, z = -100, r = 105 }, { id = "w5", x = 250, z = -90, r = 100 }, { id = "w6", x = -170, z = -300, r = 90 },
}
for _, w in ipairs(W) do w.out = out(w.x, w.z, w.r); w.core = 24; w.pull = 56; w.spin = 1.7; w.line = "lq08.whirl_thrown" end
return {
  kind = "room",
  id = "plus:whirl_shoals",
  base = "M1_houseA_1F",
  title = "THE WHIRL SHOALS",
  outdoors = true,
  -- 1 = SURFed in from the Isles (south); 2 = up from the grotto (the dark water by the stern)
  entries = { { 0, 0, 640, 180 }, { 110, 0, -192, 180 }, { -470, 0, -640, 0 } }, -- kyogre10: 3 = back from TIDEWRACK ATOLL (surfing)
  ground = {
    kind = "canyon", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -560, z0 = -720, x1 = 560, z1 = 720,
    wallH = -2,
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = PAVE },
  },
  ocean = {
    shape = {
      cell = 8, fill = 2, openEdge = true, simplify = 6, smoothTops = true,
      areas = {
        { "poly", h = 0, pts = SEA },
        { "poly", h = 4, pts = SKERRY },
        { "poly", h = 14, pts = STACK1 }, { "poly", h = 16, pts = STACK2 }, { "poly", h = 12, pts = STACK3 }, { "poly", h = 14, pts = STACK4 },
        -- (MORROW's ship: its footprint added by OceanShape from ocean.hull.walk - one tier at the deck, out of reach)
      },
      face = { h = 6, over = 0, open = true, back = 20, amp = 6, scale = 30, low = 4, lowCrown = 6, tile = 50, tex = ROCK, crownTex = ROCK,
        tint = { 150, 150, 156 }, topDark = 0.2, seed = 77 },
      ledge = { amp = 5, tex = ROCK, tint = { 140, 140, 150 } },
    },
    lake = { water = { "shoals_sea" }, y = 0.8, minY = 0.4 },
    rimCap = { h = 0.6, rise = 0, crest = 10, top = 0.6, hold = 0, out = 10, foot = 0.6, ellipse = 1.0, step = 32, smooth = 0, sea = { y = 0.2, r = 7000, c = { 0.08, 0.16, 0.24 } }, tint = { 0.1, 0.2, 0.28 } },
    hull = {
      at = { 0, -420 },
      ship = { 0, -200, 200, 70, { n = 20, bow = 0.4, teeth = 1, bite = 0 } },
      list = { -70, 14, 70, 12 }, off = 1.6, keel = -12, plank = 8, seam = 48,
      walk = { inset = 6, rise = 99, hole = "shoals_sea" },
      mast = { 0, -20, 110, whole = true, stays = { { -64, -90 }, { 64, -90 }, { -60, 60 }, { 60, 60 } } },
      crates = { { -40, 60, 14, 14, 12, 10, stack = true }, { 40, 90, 14, 14, 12, -20 }, { -30, 170, 12, 12, 10, 15 } }, -- kyogre10: the foredeck crate moved aft (LUGIA stands there)
      hatches = { { 0, 30, 26, 22, lid = true }, { 0, 140, 20, 16 } },
    },
    whirls = W,
    -- kyogre11: THE STORM BREAKS once LUGIA is won back (lq08.done): no rain, no lightning, a clear grade (ocean/OceanField swaps
    -- the room's look on entry; the whirlpools stay - they are the shoals' own)
    calm = { when = { flag = "lq08.done" }, grade = { 0.5, 0.62, 0.72, 0.06, vignette = 0.18 } },
    wind = { -0.5, 0.8, speed = 9 },
    swell = { dir = { -0.5, 0.8 }, n = 260, speed = 46 },
    captives = { { id = "lugia_deck", species = 249, x = 0, y = 15, z = -540, f = 180, mh = 26, --[[ kyogre10 (USER: LUGIA drawn inside the mast): on the open foredeck, wings clear of the yard and rails ]] when = { flag = "lq08.done", is = false } } },
    glows = { { 0, 128, -440, 10, c = { 1.0, 0.85, 0.4 }, pulse = 0.4 }, { 0, 20, -230, 8, c = { 1.0, 0.8, 0.45 } }, { 110, 2, -192, 12, c = { 0.2, 0.5, 0.8 }, pulse = 0.8 } },
  },
  look = {
    cam = { dist = 300, pitch = 0.62 },
    rain = { rate = 320, x0 = -560, z0 = -720, x1 = 560, z1 = 720, top = 220, slant = -60 },
    storm = { every = 6, at = { 0, 130, -440 } },
    grade = { 0.22, 0.28, 0.36, 0.34, vignette = 0.45 },
    mist = { { x = 0, z = -420, r = 260, y = 6, c = { 0.5, 0.55, 0.62 }, a = 0.25 } },
    -- kyogre10: LUGIA chained to deck rings on the foredeck
    chains = { { a = { -26, 15, -566 }, b = { -8, 34, -544 }, sag = 3 }, { a = { 26, 15, -566 }, b = { 8, 34, -544 }, sag = 3 }, { a = { 0, 15, -590 }, b = { 0, 30, -556 }, sag = 2 } },
  },
  obstacles = {
    { id = "shoals_sea", kind = "water", x = 0, y = 0, z = 0, r = 720, poly = SEA, holes = { SKERRY, STACK1, STACK2, STACK3, STACK4 }, wild = "whirl.whirl_surf", rate = 0.02 },
    { id = "shoals_deep", kind = "deep", x = 110, y = 0, z = -192, r = 36, poly = DEEP, to = { room = "plus:whirl_grotto", entry = 1 } },
    { id = "lq08_buoy", kind = "sign", x = -40, y = 4, z = 410, f = 90, look = "lq08.sign_buoy", piece = "original2.buoy" },
  },
  npcs = {
    { id = "lq08_skiff", char = 43, x = -70, y = 4, z = 422, f = 90, trainer = "lq08.skiff", sight = 80, name = "lq08.skiff_name", when = { flag = "lq08.asked" } },
  },
  triggers = {
    { id = "lq08_shoals_in", x = 0, y = 0, z = 600, w = 160, d = 40, h = 30, script = "lq08.shoals", walkIn = true, --[[ kyogre11: a contact event (arrival / scene; touchtext1) ]] when = { flag = "lq08.seen_shoals", is = false } },
    -- kyogre11: back up from the grotto with LUGIA won: the storm breaks (a scene; by the stern or anywhere on the way home)
    { id = "lq08_calm1", x = 110, y = 0, z = -150, w = 120, d = 40, h = 30, script = "lq08.calm", walkIn = true, --[[ kyogre11: a contact event (arrival / scene; touchtext1) ]] when = { all = { { flag = "lq08.done" }, { flag = "lq08.calm_scene", is = false } } } },
    { id = "lq08_calm2", x = 0, y = 0, z = -40, w = 1100, d = 40, h = 30, script = "lq08.calm", walkIn = true, --[[ kyogre11: a contact event (arrival / scene; touchtext1) ]] when = { all = { { flag = "lq08.done" }, { flag = "lq08.calm_scene", is = false } } } },
  },
  props = {
    { id = "s_rock1", piece = "desert.rock_trio", x = -170, y = 4, z = 440, f = 30 },
    { id = "s_nets", piece = "original2.net_rack", x = -130, y = 4, z = 410, f = 0 },
    { id = "s_lamp", piece = "lights.barrel_lantern", x = -100, y = 4, z = 440, f = 0, solid = false },
    { id = "b_buoy1", seat = false, piece = "original2.buoy", x = 80, y = 0, z = 330, f = 0, solid = false },
    { id = "b_buoy2", seat = false, piece = "original2.buoy", x = 60, y = 0, z = -120, f = 0, solid = false },
    { id = "b_boat", seat = false, piece = "original2.rowboat", x = 120, y = 1, z = -250, f = 70, solid = false },
    { id = "r_rock1", piece = "desert.rock_pair_tall", x = -350, y = 14, z = 136, f = 0 },
    { id = "r_rock2", piece = "desert.rock_pair_tall", x = 356, y = 16, z = 354, f = 90 },
    { id = "r_rock3", piece = "desert.rock_trio", x = 322, y = 12, z = -340, f = 40 },
    { id = "r_rock4", piece = "desert.rock_pair_tall", x = -320, y = 14, z = -456, f = 200 },
  },
  doors = {
    { id = "to_atoll_sea", --[[ kyogre11: a sea exit (SURF; the audit's "sea" door rule) ]] x = -500, y = 0, z = -692, r = 30, to = { room = "plus:tidewrack_atoll", entry = 1 }, surface = true, when = { flag = "e5.done" } }, -- kyogre10: on past the shoals to TIDEWRACK ATOLL
    { id = "to_isles_sea", --[[ kyogre11: a sea exit (SURF) ]] x = 0, y = 0, z = 706, r = 30, to = { room = "plus:saltwind_isles", entry = 8 }, surface = true },
  },
}
