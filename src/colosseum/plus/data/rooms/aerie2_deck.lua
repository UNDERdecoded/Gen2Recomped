-- COLOSSEUM+ CPLUS-AERIE2-1 (cpaerie2, user 2026-12-26: "a town or laboratory that is highly polished detailed etc, where they
-- get items and tips on where each legendary is"): THE AERIE II - THE RESEARCH DECK, the hub (a LABORATORY: the hunters'
-- research deck, now held by RANGER HILDE's Rangers and the ship's own scientists). North of THE CARGO HOLD (its hatch).
-- THE MANIFEST's holo table in the middle; SIXTEEN RECORD TERMINALS round it in a horseshoe (eight along the north gallery,
-- four down each side) - one per legendary the ship carried, each reading its manifest entry: where it was delivered (the +
-- place and its holder), the key quest, and its live STATUS from the legendary quest's own flags (quests/cpaerie2.lua
-- term_1..16; order = the montage's). DR. ISCA (the MANIFEST key item + the deck stores, quests/cpaerie2k.lua), OREN (the
-- backers' field kit), QUARTERMASTER SORA (the mart), MEDIC ANSEL (rest + the POKeMON storage link), TAMSIN (sealed hearts),
-- RANGER PELL, NAVIGATOR KIT. Original layout; disc textures and library pieces BY REFERENCE; aerie2.* = this round's models.
-- 1 = in from the cargo hold (south).
-- cpaerie2c (USER 2026-12-26: "it should look like the inside of our cutscenes ship the rooms should be round"): the deck is
-- now the intro's ROUND hall as a COMMAND RING (plus/aerie/AerieRound + intro/CpiSet*): the holo table on the stepped dais in
-- the middle, the sixteen record terminals in one arc round the ring (facing the table), the neon panel ring and the light
-- rings overhead. The furniture / crate fill the density passes added is gone; the crew stand at their stations.
local P, T = {}, {}
local RR, RH = 175, 104   -- (rd1: at 210 the crew read tiny in the ring)
local WALK = RR - 12
local TR = 140            -- the terminals' ring
local BLOCKS = {}
for z = -184, 176, 8 do   -- the ring (the south doorway's strip stays open)
  local zc = z + 4
  local w = (math.abs(zc) < WALK) and math.sqrt(WALK * WALK - zc * zc) or 0
  if zc > WALK - 16 then w = math.max(w, 24) end
  BLOCKS[#BLOCKS + 1] = { -200, z, -w, z + 8 }
  BLOCKS[#BLOCKS + 1] = { w, z, 200, z + 8 }
end
BLOCKS[#BLOCKS + 1] = { -24, -40, 24, 8 }   -- the holo table
-- the sixteen record terminals: one arc round the ring (r TR) from the south-west round the north to the south-east,
-- each facing the holo table (order = the montage's, west to east over the north)
local TERM = {}
for k = 1, 16 do
  local deg = 129.375 + (k - 1) * 18.75
  local a = math.rad(deg)
  local x, z = math.cos(a) * TR, math.sin(a) * TR
  local f = math.deg(math.atan2(-math.cos(a), -math.sin(a))) % 360
  TERM[#TERM + 1] = { math.floor(x + 0.5), math.floor(z + 0.5), math.floor(f + 0.5), a }
end
for i, t in ipairs(TERM) do
  P[#P + 1] = { id = "a2_term" .. i, piece = "aerie2.terminal", x = t[1], y = 0, z = t[2], f = t[3], scale = 1.15 }
  -- the A-press box in front of each screen (TouchText: A only), 16 u toward the table
  local fx, fz = -math.cos(t[4]) * 16, -math.sin(t[4]) * 16
  T[#T + 1] = { id = "a2_term_at" .. i, x = math.floor(t[1] + fx + 0.5), y = 0, z = math.floor(t[2] + fz + 0.5), w = 14, d = 14, h = 200,
    script = "cpaerie2.term_" .. i, uxHint = { icon = "look", spent = { flag = "cpaerie2.read_" .. i } } }
end
local more = {
  -- (the holo table is the round set's own - plus/aerie/AerieRound `holo`; the MANIFEST's globe turns over it)
  -- MEDIC ANSEL's station (east): the heal node; QUARTERMASTER SORA's (west) keeps the deck stores
  { id = "a2_node", piece = "glasslab.node_lit", x = 104, y = 0, z = 46, f = 300, scale = 0.8 },
}
for _, p in ipairs(more) do P[#P + 1] = p end
T[#T + 1] = { id = "a2_deck_in", x = 0, y = 0, z = 122, w = 60, d = 24, h = 200, script = "cpaerie2.deck_in", when = { flag = "cpaerie2.deck_scene", is = false } }
T[#T + 1] = { id = "a2_holo_at", x = 0, y = 0, z = 18, w = 30, d = 10, h = 200, script = "cpaerie2.holo", uxHint = { icon = "look" } }
T[#T + 1] = { id = "a2_deck_done", x = 42, y = 0, z = 30, w = 80, d = 50, h = 200, script = "cpaerie2.deck_done",
  when = { all = { { flag = "cpaerie2k.key" }, { flag = "cpaerie2.done", is = false } } } }
return {
  kind = "room",
  id = "plus:aerie2_deck",
  base = "M3_out",
  title = "THE AERIE II - RESEARCH DECK",
  entries = { { 0, 0, 140, 180 } },
  -- cpaerie2c: the intro's round hall as the command ring (plus/aerie/AerieRound): the holo table on the dais, no capsules
  round = { kind = "deck", cx = 0, cz = 0, R = RR, H = RH, low = 14, gaps = { { 90, 8 } }, dais = { 0, -16, 50 }, holo = { 0, -16, 28 },
    pts = { { 0, 56, -16, 0.8, 1.3, 1.6 }, { -124, 54, -34, 1.0, 0.45, 1.7 }, { 124, 54, -34, 1.0, 0.45, 1.7 }, { 0, 46, 124, 0.6, 1.0, 1.3 } } },
  densityClass = "scifi",   -- cpaerie2c: the user's clean sci-fi direction beats the interior density line (buildright/rules.lua)
  ground = {
    seatProps = true,
    kind = "hall", x0 = -180, z0 = -180, x1 = 180, z1 = 180,
    wallH = 14,   -- cpaerie2c: the ground mesh is not drawn (HmGround roundHide); only its floor / bounds count
    blocks = BLOCKS,
    clear = { 0.02, 0.02, 0.04 },
    light = { amb = { 0.42, 0.42, 0.56 }, inf = { { 0.3, 0.9, 0.3, 0.5, 0.52, 0.66 } },
      pts = { { 0, 56, -16, 0.5, 0.9, 1.1 }, { -124, 46, -34, 0.75, 0.4, 1.0 }, { 124, 46, -34, 0.75, 0.4, 1.0 }, { 0, 46, 124, 0.5, 0.85, 1.0 } } },
  },
  look = {
    cam = { dist = 280, pitch = 0.86 },
    glows = { { 104, 22, 46, 12, c = { 0.5, 1.0, 0.7 }, a = 0.3, pulse = 1.8 } },
    grade = { 0.95, 0.96, 1.05, 0.05, vignette = 0.5 },
  },
  props = P,
  npcs = {
    -- cpaerie2c: the crew at their stations round the ring (ISCA by the holo table, the stores west, the medic east)
    { id = "a2_isca", char = 23, x = 42, y = 0, z = 12, f = 200, talk = "cpaerie2k.talk_isca", name = "cpaerie2.isca_name" },
    { id = "a2_oren", char = 29, x = -80, y = 0, z = 34, f = 120, talk = "cpaerie2.talk_oren", name = "cpaerie2.oren_name" },
    { id = "a2_sora", char = 55, x = -96, y = 0, z = 62, f = 60, talk = "cpaerie2.talk_sora", name = "cpaerie2.sora_name" },
    { id = "a2_ansel", char = 39, x = 80, y = 0, z = 70, f = 300, talk = "cpaerie2.talk_ansel", name = "cpaerie2.medic_name" },
    { id = "a2_tamsin", char = 23, x = -60, y = -0, z = -80, f = 0, talk = "cpaerie2.talk_tamsin", name = "cpaerie2.tamsin_name",
      routine = { kind = "look", faces = { 0, 300, 60 }, every = 5 } },
    { id = "a2_pell", char = 19, x = 44, y = 0, z = 100, f = 0, talk = "cpaerie2.talk_pell", name = "cpaerie2.pell_name" },
    -- cpplaces1: KIT gives "The Three Crowns" and flies the drop skiff (quests/crowns.lua talk_kit; her old line before the deck is safe)
    { id = "a2_kit", char = 52, x = 84, y = 0, z = -60, f = 0, talk = "crowns.talk_kit", name = "cpaerie2.kit_name",
      routine = { kind = "walk", pts = { { 84, -60 }, { 100, -60 }, { 100, -26 }, { 84, -26 } }, pause = { 2, 4 } } },
    -- cpaerie2b: two stowaway hunters guarding the north arc of terminals (sight trainers, trainers/cpaerie2.lua); cpaerie2c:
    -- inside the ring, each line crossing the north aisle Wes walks to the terminals
    { id = "a2_juno", char = 19, x = -56, y = 0, z = -100, f = 90, trainer = "cpaerie2.juno", sight = 80, name = "cpaerie2.juno_name" },
    { id = "a2_pike", char = 29, x = 56, y = 0, z = -100, f = 270, trainer = "cpaerie2.pike", sight = 80, name = "cpaerie2.pike_name" },
  },
  triggers = T,
  finds = {
    { id = "a2_deck_hid1", x = -50, z = 140, item = 68, n = 1, hidden = true },   -- by the south parapet: a RARE CANDY
  },
  doors = {
    { id = "to_aerie2_hold", x = 0, y = 0, z = 166, r = 10, to = { room = "plus:aerie2_hold", entry = 2 } },   -- back through the hold hatch (the ring's south gap)
  },
}
