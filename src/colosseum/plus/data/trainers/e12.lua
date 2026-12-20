-- COLOSSEUM+ POSTGAME round 4: the NINE TOURNAMENT MASTERS of chapter E12 "Summit and Cups" (COLOSSEUM_PLUS.md 3.5 E12)
-- - the REALGAM CUPS (BRONZE: BRINE / CASS / TOLLY, SILVER: VANE / MARROW / ELSIN, GOLD: KESTREL / AMBROSE; Lv 68-69) and ORLA on
-- MT. BATTLE's crown (the SUMMIT MATCH). Post-game levels (10.4: E12 66-72; the crown 74). No Shadows (tournaments).
-- Species by the disc's index (Gen 1-2 = their dex numbers; Hoenn: SALAMENCE 397, METAGROSS 400, MILOTIC 329,
-- AGGRON 384, FLYGON 334, CRADILY 389, ARMALDO 391, ABSOL 376, GARDEVOIR 394 (the disc's indices as roster rows use)).
-- Items: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS.
local AI = 8
local function T(id, model, prize, mons, stage) return { id = id, name = id .. "_name", model = model, stage = stage or "D4_out_bf", prize = prize, lose = "whiteout", ai = AI, after = id .. "_after", mons = mons } end
return {
  kind = "trainers",
  ns = "e12",
  list = {
    -- BRONZE
    T("brine", "pkx_traner_m_a1", 6200, {
      { species = 130, level = 64, moves = { 57, 242, 349, 89 }, item = 200 },     -- Gyarados (Surf, Crunch, Dragon Dance, Earthquake)
      { species = 59, level = 63, moves = { 53, 242, 97, 46 }, item = 142 },       -- Arcanine
      { species = 103, level = 63, moves = { 94, 202, 73, 79 }, item = 141 } }),   -- Exeggutor (Psychic, Giga Drain, Leech Seed, Sleep Powder)
    T("cass", "pkx_traner_f_a1", 6200, {
      { species = 36, level = 63, moves = { 94, 85, 47, 118 }, item = 200 },       -- Clefable (Psychic, Thunderbolt, Sing, Metronome)
      { species = 121, level = 64, moves = { 57, 94, 85, 105 }, item = 142 },      -- Starmie (Surf, Psychic, Thunderbolt, Recover)
      { species = 125, level = 63, moves = { 9, 7, 8, 129 }, item = 198 } }),      -- Electabuzz (punches, Swift)
    T("tolly", "pkx_sport_m_a1", 6400, {
      { species = 68, level = 64, moves = { 238, 89, 157, 7 }, item = 141 },       -- Machamp
      { species = 123, level = 63, moves = { 163, 14, 98, 17 }, item = 198 },     -- Scyther (Slash, Swords Dance, Quick Attack, Wing Attack)
      { species = 31, level = 64, moves = { 89, 188, 58, 34 }, item = 200 } }),    -- Nidoqueen (Earthquake, Sludge Bomb, Ice Beam, Body Slam)
    -- SILVER
    T("vane", "pkx_traner_f_a1", 7400, {
      { species = 394, level = 67, moves = { 94, 85, 247, 104 }, item = 142 },     -- Gardevoir (Psychic, Thunderbolt, Shadow Ball, Double Team)
      { species = 329, level = 67, moves = { 57, 58, 105, 156 }, item = 200 },     -- Milotic (Surf, Ice Beam, Recover, Rest)
      { species = 227, level = 66, moves = { 65, 191, 211, 97 }, item = 141 } }),  -- Skarmory (Drill Peck, Spikes, Steel Wing, Agility)
    T("marrow", "pkx_traner_m_a1", 7400, {
      { species = 384, level = 67, moves = { 89, 157, 231, 242 }, item = 200 },    -- Aggron
      { species = 334, level = 67, moves = { 89, 225, 157, 53 }, item = 142 },     -- Flygon (Earthquake, Dragonbreath, Rock Slide, Flamethrower)
      { species = 76, level = 66, moves = { 157, 89, 153, 111 }, item = 141 } }),  -- Golem
    T("elsin", "pkx_sport_m_a1", 7600, {
      { species = 376, level = 67, moves = { 163, 185, 14, 94 }, item = 198 },     -- Absol (Slash, Faint Attack, Swords Dance, Psychic)
      { species = 389, level = 66, moves = { 202, 157, 133, 275 }, item = 200 },   -- Cradily (Giga Drain, Rock Slide, Amnesia, Ingrain)
      { species = 391, level = 67, moves = { 232, 157, 163, 14 }, item = 141 } }), -- Armaldo (Metal Claw, Rock Slide, Slash, Swords Dance)
    -- GOLD
    T("kestrel", "pkx_agent_m_a2", 9000, {
      { species = 397, level = 68, moves = { 337, 53, 89, 349 }, item = 141 },     -- Salamence (Dragon Claw, Flamethrower, Earthquake, Dragon Dance)
      { species = 6, level = 68, moves = { 53, 89, 17, 14 }, item = 142 },         -- Charizard
      { species = 230, level = 69, moves = { 57, 225, 58, 97 }, item = 200 } }),   -- Kingdra (Surf, Dragonbreath, Ice Beam, Agility; a permanent SAND STREAM was a wall, not a test)
    T("ambrose", "pkx_hunter_f_a2", 9000, {
      { species = 135, level = 68, moves = { 85, 42, 24, 97 }, item = 141 },       -- Jolteon (Thunderbolt, Pin Missile, Double Kick, Agility)
      { species = 94, level = 68, moves = { 247, 85, 94, 153 }, item = 142 },      -- Gengar (Shadow Ball, Thunderbolt, Psychic, Explosion)
      { species = 59, level = 69, moves = { 53, 242, 97, 46 }, item = 200 } }),    -- Arcanine
    -- THE SUMMIT MATCH (MT. BATTLE's crown)
    T("orla", "pkx_hunter_f_a2", 14000, {
      { species = 149, level = 73, moves = { 89, 126, 63, 349 }, item = 141 },     -- Dragonite
      { species = 143, level = 72, moves = { 34, 89, 156, 173 }, item = 200 },     -- Snorlax (Body Slam, Earthquake, Rest, Snore)
      { species = 65, level = 72, moves = { 94, 247, 105, 86 }, item = 142 },      -- Alakazam (Psychic, Shadow Ball, Recover, Thunder Wave)
      { species = 212, level = 73, moves = { 232, 14, 98, 17 }, item = 198 } }, "D2_valley_1_bf"), -- Scizor
  },
}
