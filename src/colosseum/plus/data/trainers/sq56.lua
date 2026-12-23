-- COLOSSEUM+ POSTGAME round 7: SQ56 HUNTER'S BOUNTY's trainers in THE SCORCH WASH (E14's side quest, after E14; Lv 70-74 -
-- E14's band, 10.4). The last of the Collector's RETRIEVAL TEAM (new characters): HUNTER LORNE, HUNTER KAYA and their chief,
-- TRAPPER CHIEF ODRIC. + Shadows (10.6, appended after the last row): sh154 TAUROS (KAYA), sh155 SNORLAX (ODRIC).
-- The disc's trainer AI by reference (ai = 8); battle floor = the desert valley (D2_valley_1_bf, as on the Glass Flats).
-- Species by the disc's index (Gen 1-2 = their dex numbers; FLYGON 334, CACTURNE 345 - E14 / SQ70's rows). Item rows:
-- 141 LUM, 142 SITRUS, 183 QUICK CLAW, 200 LEFTOVERS, 216 BLACKGLASSES.
local AI = 8
local DESERT = "D2_valley_1_bf"
return {
  kind = "trainers",
  ns = "sq56",
  list = {
    -- HUNTER LORNE (the wash floor, sight): the team's tracker hounds' handler (no Shadow)
    { id = "lorne", name = "lorne_name", model = "pkx_hunter_m_a1", stage = DESERT, prize = 7600, lose = "whiteout", ai = AI,
      intro = "lorne_intro", after = "lorne_after", beaten = "lorne_beaten",
      mons = {
        { species = 59, level = 70, moves = { 53, 242, 36, 46 }, item = 142 },     -- Arcanine (Flamethrower, Crunch, Take Down, Roar; Sitrus)
        { species = 334, level = 71, moves = { 89, 225, 157, 103 }, item = 141 },  -- Flygon (Earthquake, Dragonbreath, Rock Slide, Screech; Lum)
        { species = 28, level = 70, moves = { 89, 163, 157, 201 }, item = 183 },   -- Sandslash (Earthquake, Slash, Rock Slide, Sandstorm; Quick Claw)
      } },
    -- HUNTER KAYA (the snare terrace, sight): the team's trapper - Shadow TAUROS + her catchers
    { id = "kaya", name = "kaya_name", model = "pkx_hunter_f_a2", stage = DESERT, prize = 8200, lose = "whiteout", ai = AI,
      intro = "kaya_intro", after = "kaya_after", beaten = "kaya_beaten",
      mons = {
        { species = 128, level = 72, shadow = "sh154" },
        { species = 345, level = 71, moves = { 202, 185, 178, 74 }, item = 200 },  -- Cacturne (Giga Drain, Faint Attack, Cotton Spore, Growth; Leftovers)
        { species = 168, level = 70, moves = { 188, 169, 101, 97 }, item = 141 },  -- Ariados (Sludge Bomb, Spider Web, Night Shade, Agility; Lum)
      } },
    -- TRAPPER CHIEF ODRIC (the chief's camp, talk): the retrieval team's last officer - Shadow SNORLAX + his haulers
    { id = "odric", name = "odric_name", model = "pkx_hunter_m_a1", stage = DESERT, prize = 10800, lose = "whiteout", ai = AI,
      intro = "odric_intro", after = "odric_after", beaten = "odric_beaten",
      mons = {
        { species = 143, level = 74, shadow = "sh155" },
        { species = 112, level = 72, moves = { 89, 157, 31, 30 }, item = 141 },    -- Rhydon (Earthquake, Rock Slide, Fury Attack, Horn Attack; Lum)
        { species = 232, level = 72, moves = { 89, 157, 229, 205 }, item = 142 },  -- Donphan (Earthquake, Rock Slide, Rapid Spin, Rollout; Sitrus)
        { species = 214, level = 72, moves = { 224, 157, 89, 203 }, item = 200 },  -- Heracross (Megahorn, Rock Slide, Earthquake, Endure; Leftovers)
      } },
  },
}
