-- COLOSSEUM+ CPLUS-GEMS-1 room "plus:gem_altar" (-- cpgems1): THE RESONANCE ALTAR, a round carved chamber off the RELIC
-- CIRCLE's west rock (the Relic Hollow under Agate; its door opens after the credits once Wes holds a legendary GEM).
-- USER 2026-12-26 (verbatim): "Add all of this for the gem cutter explain it's only taking a small piece and you can keep the
-- stone so they're still usable" - item 1 SHRINE PEDESTALS + item 2 the signature CHARMS (plus/legends/GemCrafts).
--   * EIGHTEEN PEDESTALS in a ring round the altar, one per legendary, each in the material of its legendary (statue
--     pedestals, assets/catalog/statues.lua): offering a gem lights its socket - the altar takes a RESONANCE IMPRINT, the gem
--     stays in the bag - and a stone statue of that legendary rises on it (statue/StatueField, the player's own disc model
--     at run time), its story read from the plaque, and the light hardens into that legendary's CHARM;
--   * the SEVEN MURAL PANELS on the back wall light when a whole family is imprinted (birds, Regis, eons, the weather trio,
--     the two bells, MEW + MEWTWO, the star / time / space three);
--   * JIRACHI's and CELEBI's sockets stand at the ring's north, under the altar: their plaques tell what opens their doors
--     (the area keys + the gems - LegendGems.NEED; nothing about their keys moved).
-- The pedestals, their A-press spots and their glows are built below from ORDER (GemCrafts reads them back from the props'
-- `gemLq`). Original layout; disc textures by reference only.
local STONEWALL = { room = "M3_cave_1F_1", mat = 2, px = { 0, 384, 256, 192 }, tile = 56 }
local CARVED = { room = "M3_cave_1F_1", mat = 2, px = { 258, 258, 124, 124 }, tile = 30 }
local PALE = { room = "M3_cave_1F_1", mat = 2, px = { 258, 386, 124, 124 }, tile = 34 }
local ROCK = { room = "M3_cave_1F_1", mat = 2, px = { 0, 390, 256, 180 }, tile = 60 }
local MOSS = { room = "M3_cave_1F_1", mat = 2, px = { 4, 132, 248, 180 }, tile = 48 }
local PAVE = { room = "M3_shrine_1F", mat = 1, px = { 2, 2, 124, 124 }, tile = 30 }
local SLAB = { room = "M3_shrine_1F", mat = 1, px = { 130, 2, 124, 124 }, tile = 30 }
local CX, CZ, R = 0, -30, 112
-- the ring, west -> north -> east (index 1 at the south-west, 18 at the south-east; JIRACHI + CELEBI at the north)
-- { lq, pedestal family, shape, statue (national dex), glow colour }
local ORDER = {
  { "lq17", "crystal", "round", 151, { 1, 0.78, 0.89 } }, { "lq18", "crystal", "tiered", 150, { 0.78, 0.56, 1 } },
  { "lq01", "ice", "round", 144, { 0.74, 0.92, 1 } }, { "lq02", "steel", "round", 145, { 1, 0.95, 0.54 } },
  { "lq03", "obsidian", "round", 146, { 1, 0.6, 0.23 } }, { "lq04", "obsidian", "tiered", 383, { 1, 0.42, 0.13 } },
  { "lq05", "marble", "tiered", 382, { 0.56, 0.9, 1 } }, { "lq09", "bronze", "tiered", 384, { 0.61, 1, 0.72 } },
  { "lq13", "gold", "tiered", 385, { 1, 0.94, 0.63 } }, { "lq15", "wood", "tiered", 251, { 0.78, 1, 0.56 } },
  { "lq14", "alloy", "tiered", 386, { 0.91, 0.66, 1 } }, { "lq08", "marble", "round", 249, { 0.89, 0.93, 1 } },
  { "lq16", "gold", "round", 250, { 1, 0.82, 0.48 } }, { "lq06", "marble", "square", 380, { 1, 0.66, 0.75 } },
  { "lq07", "marble", "square", 381, { 0.66, 0.85, 1 } }, { "lq10", "stone", "ruin", 377, { 1, 0.72, 0.38 } },
  { "lq11", "ice", "tiered", 378, { 0.89, 0.97, 1 } }, { "lq12", "steel", "tiered", 379, { 1, 0.48, 0.42 } },
}
local A0, A1 = -146, 146 -- degrees from north (-z), the south gap left for the way in
local props, triggers, glows, blocks = {}, {}, {}, {}
for i, o in ipairs(ORDER) do
  local a = math.rad(A0 + (A1 - A0) * (i - 1) / (#ORDER - 1))
  local x, z = CX + math.sin(a) * R, CZ - math.cos(a) * R
  local fx, fz = CX - x, CZ - z
  local f = math.floor(math.deg(math.atan2(fx, fz)) + 0.5) -- facing the altar (f 0 = +z)
  local ln = math.sqrt(fx * fx + fz * fz)
  local ux, uz = fx / ln, fz / ln
  props[#props + 1] = { id = "gsh_ped_" .. o[1], piece = "statues." .. o[2] .. "_" .. o[3], x = math.floor(x + 0.5), y = 0, z = math.floor(z + 0.5), f = f,
    gemLq = o[1], fam = o[2], shape = o[3], dex = o[4] }
  -- the A-press spot on the altar side of the pedestal (the plaque / the socket)
  triggers[#triggers + 1] = { id = "gsh_at_" .. o[1], x = math.floor(x + ux * 17 + 0.5), y = 0, z = math.floor(z + uz * 17 + 0.5), w = 14, d = 14, h = 40,
    script = "gshrine.ped_" .. o[1] } -- (no "?" clue marker: 18 of them read as clutter in the first real-app look)
  -- the lit socket: the gem's colour pooled on the pedestal top once imprinted
  local c = o[5]
  glows[#glows + 1] = { math.floor(x + 0.5), 22, math.floor(z + 0.5), 9, c = c, a = 0.55, pulse = 1.4, when = { flag = "gshrine." .. o[1] } }
  glows[#glows + 1] = { math.floor(x + 0.5), 2, math.floor(z + 0.5), 16, c = c, a = 0.22, when = { flag = "gshrine." .. o[1] } }
end
-- the altar in the middle (a big tiered plinth; solid) and its glow, brighter with every imprint (GemCrafts' count flags)
props[#props + 1] = { id = "gsh_altar", piece = "statues.stone_tiered", x = CX, y = 0, z = CZ, f = 0, scale = 1.6 }
for k = 1, 3 do
  glows[#glows + 1] = { CX, 34, CZ, 10 + k * 6, c = { 1, 0.88, 0.6 }, a = 0.12 + 0.08 * k, pulse = 1.1, when = { flag = "gshrine.lit" .. (k * 6) } }
end
glows[#glows + 1] = { CX, 40, CZ, 34, c = { 1, 0.95, 0.8 }, a = 0.5, pulse = 0.8, when = { flag = "gshrine.crest" } }
-- braziers by the way in, lanterns between the panels
props[#props + 1] = { id = "gsh_braz_w", piece = "statues.brazier", x = -34, y = 0, z = 118, f = 0 }
props[#props + 1] = { id = "gsh_braz_e", piece = "statues.brazier", x = 34, y = 0, z = 118, f = 0 }
props[#props + 1] = { id = "gsh_lamp_w", piece = "lights.barrel_lantern", x = -150, y = 0, z = 40, f = 0, solid = false }
props[#props + 1] = { id = "gsh_lamp_e", piece = "lights.barrel_lantern", x = 150, y = 0, z = 40, f = 0, solid = false }
props[#props + 1] = { id = "gsh_moss_w", piece = "relic_forest.rock_moss_b", x = -150, y = 0, z = 100, f = 20, scale = 0.6 }
props[#props + 1] = { id = "gsh_moss_e", piece = "relic_forest.rock_moss_a", x = 150, y = 0, z = 96, f = 0, scale = 0.55 }
triggers[#triggers + 1] = { id = "gsh_in", x = 0, y = 0, z = 110, w = 40, d = 14, script = "gshrine.enter", walkIn = true, when = { flag = "gshrine.asked", is = false } }
triggers[#triggers + 1] = { id = "gsh_altar_at", x = CX, y = 0, z = CZ + 22, w = 18, d = 8, h = 40, script = "gshrine.altar", uxHint = "clue" }
-- the families' mural panels on the back wall (lit when every gem of the family is imprinted; GemCrafts sets gshrine.set_*)
local PANELS = { { -120, "bird", "birds" }, { -80, "stone", "regis" }, { -40, "pair", "eons" }, { 0, "star", "stars" }, { 40, "wave", "weather" },
  { 80, "rings", "bells" }, { 120, "spiral", "mew" } }
local carvings = {}
for _, pn in ipairs(PANELS) do
  carvings[#carvings + 1] = { x = pn[1], y = 52, z = -176.5, f = 0, s = 18, g = pn[2], frame = true, glow = 0.2, lit = { flag = "gshrine.set_" .. pn[3] } }
end
-- cpgems2: a LIT panel of a family with a gift answers when read (quest gsets, plus/legends/GemCrafts2): the A-press spot at the
-- wall's foot under it (the birds' panel stands where the cave wall bends in: its spot a little further out)
for _, pn in ipairs(PANELS) do
  local gift = pn[3] == "birds" or pn[3] == "regis" or pn[3] == "eons" or pn[3] == "weather"
  if gift then
    triggers[#triggers + 1] = { id = "gsh_panel_" .. pn[3], x = pn[1], y = 0, z = (pn[3] == "birds") and -148 or -160, w = 16, d = 12, h = 40,
      script = "gshrine.panel_" .. pn[3], when = { flag = "gshrine.set_" .. pn[3] }, uxHint = "clue" }
  end
end
return {
  kind = "room",
  id = "plus:gem_altar",
  base = "M1_houseA_1F",
  title = "RESONANCE ALTAR",
  -- 1 = in from the Relic Circle (south)
  entries = { { 0, 0, 124, 180 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -170, z0 = -180, x1 = 170, z1 = 150,
    wallH = -2,
    south = { h = -2, gaps = { { -16, 16 } }, porch = 26 },
    exitMark = true,
    dress = { floor = MOSS, wall = ROCK, trim = ROCK, plate = PAVE },
    blocks = { { -170, -180, -120, -150 }, { 120, -180, 170, -150 } },
    clear = { 0.02, 0.02, 0.03 },
    light = { amb = { 0.34, 0.35, 0.4 }, inf = { { 0.2, 0.9, 0.4, 0.55, 0.55, 0.6 } },
      pts = { { 0, 60, -30, 1.0, 0.9, 0.7 }, { -34, 24, 118, 1.0, 0.62, 0.3 }, { 34, 24, 118, 1.0, 0.62, 0.3 }, { -150, 20, 40, 0.8, 0.55, 0.3 },
        { 150, 20, 40, 0.8, 0.55, 0.3 }, { 0, 50, -160, 0.8, 0.78, 0.9 } } },
    polish = {
      faces = false,
      surfaces = { moss = MOSS },
      patches = { { x = -130, z = 120, r = 20, s = "moss", tint = { 190, 200, 170 } }, { x = 130, z = -120, r = 18, s = "moss", tint = { 190, 200, 170 } } },
      relief = { seed = 41, noise = { amp = 1.0, scale = 34 },
        mounds = { { -150, 130, 16, 14, 3 }, { 150, 126, 16, 14, 3 }, { -150, -150, 18, 16, 4 }, { 150, -150, 18, 16, 4 } },
        flat = { { CX, CZ, 140 }, { 0, 124, 26 } }, shade = { k = 0.3 } },
    },
  },
  look = {
    cam = { dist = 250, pitch = 0.62 },
    cave = {
      pts = { { -170, 172 }, { -172, 90 }, { -170, 0 }, { -160, -90 }, { -136, -150 }, { -90, -178 }, { 0, -186 }, { 90, -178 }, { 136, -150 },
        { 160, -90 }, { 170, 0 }, { 172, 90 }, { 170, 172 } },
      h = 120, over = 40, amp = 9, scale = 26, foot = 3, tile = 60, seed = 29, drips = 18,
      tex = ROCK, crownTex = ROCK, crown = 140, tint = { 222, 220, 214 }, topDark = 0.85,
      lip = { pts = { { -172, -24 }, { 24, 172 } }, z = 152, h = 2, r = 5 }, -- cpgems2: lower + finer (h 6 / r 8 read as a row of brown spikes)
      apron = { z = 150, depth = 240, drop = 0, bump = 1, under = 0.9, dark = true, tex = SLAB },
    },
    stoneTex = PALE,
    flags = { x0 = -166, z0 = -176, x1 = 166, z1 = 150, size = 19, gap = 0.9, h = 0.6, tilt = 0.03, crack = 0.2, missing = 0.04,
      tex = SLAB, cell = 0.34, tint = { 222, 222, 214 }, seed = 13, moss = 0.1, mossTint = { 170, 200, 140 }, annulus = { CX, CZ, R, 16 } },
    ring = { x = CX, z = CZ, r = R - 26, w = 10, h = 0.8, tex = CARVED, kerb = STONEWALL, gaps = { { 170, 190 } }, tint = { 250, 240, 214 } },
    carvings = carvings,
    glows = glows,
    rubbleTex = ROCK,
    rubble = { { -150, 150, 12, 8, s = 4 }, { 150, 146, 12, 8, s = 4 }, { -160, -60, 8, 5, s = 3 }, { 160, -40, 8, 5, s = 3 } },
    flies = { { -140, -160, 140, 140, 14, 6, 22, c = { 210, 230, 255 } } },
    shafts = { { CX, CZ, 14, 140, a = 0.08, c = { 255, 240, 210 } } },
    mist = { { CX, CZ, 80, y = 2, c = { 0.6, 0.62, 0.7 }, a = 0.07 } },
  },
  doors = {
    { id = "to_circle", x = 0, y = 0, z = 146, r = 10, to = { room = "plus:relic_circle", entry = 3 } },
  },
  triggers = triggers,
  props = props,
}
