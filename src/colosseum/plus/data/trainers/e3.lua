-- COLOSSEUM+ POSTGAME round 2: the trainers of chapter E3 "Snagem Regroups" (COLOSSEUM_PLUS.md 3.5 E3, 10.6) - SNAGEM's
-- rebuild crew at the old hideout while GONZAP is away buying (new characters). Post-game levels (10.4: E3 after E2 part 1:
-- 54-60). The disc's trainer AI by reference (`ai`, as E2 / E17).
-- Shadows (the roster; one Shadow per species): POSTGAME r2's sh101 MACHOKE (BURL, the halls), sh102 DONPHAN (PIKE, the dig),
-- sh103 WEEZING (SLATE, the vault pens), sh104 HITMONCHAN + sh105 KANGASKHAN (FOREMAN DRAYCE); the plan's sh24 LARVITAR is
-- SQ49's (RIGGER MOSS, trainers/sq49.lua). FOREMAN DRAYCE is the chapter's 3.7 RE-ISSUE holder: an E3 Shadow knocked out
-- earlier in the hideout comes back in front of his own team (`reissue`, PlusShadow).
-- Species by the disc's index (Gen 1-2 = their dex numbers). Items: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS,
-- 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "e3",
  list = {
    -- the yard: the lookout at the new gate
    { id = "crag", name = "crag_name", model = "pkx_thief_m_a1", stage = "S2_out_bf", prize = 3000, lose = "whiteout", ai = AI,
      intro = "crag_intro", after = "crag_after", beaten = "crag_beaten",
      mons = {
        { species = 198, level = 54, moves = { 185, 65, 228, 95 }, item = 198 },     -- Murkrow (Faint Attack, Drill Peck, Pursuit, Hypnosis; Scope Lens)
        { species = 229, level = 55, moves = { 53, 242, 46, 188 }, item = 142 },     -- Houndoom (Flamethrower, Crunch, Roar, Sludge Bomb; Sitrus)
      } },
    -- the halls
    { id = "nock", name = "nock_name", model = "pkx_snach_zako_a2", stage = "S2_building_1F_2_bf", prize = 3100, lose = "whiteout", ai = AI,
      intro = "nock_intro", after = "nock_after", beaten = "nock_beaten",
      mons = {
        { species = 215, level = 55, moves = { 8, 185, 98, 154 }, item = 183 },     -- Sneasel (Ice Punch, Faint Attack, Quick Attack, Fury Swipes; Quick Claw)
        { species = 24, level = 55, moves = { 188, 242, 137, 103 }, item = 141 },    -- Arbok (Sludge Bomb, Crunch, Glare, Screech; Lum)
        { species = 210, level = 55, moves = { 242, 9, 7, 204 } },                   -- Granbull (Crunch, ThunderPunch, Fire Punch, Charm)
      } },
    { id = "burl", name = "burl_name", model = "pkx_snach_zako_a1", stage = "S2_building_1F_2_bf", prize = 3400, lose = "whiteout", ai = AI,
      intro = "burl_intro", after = "burl_after", beaten = "burl_beaten",
      mons = {
        { species = 67, level = 56, shadow = "sh101" },
        { species = 57, level = 55, moves = { 238, 157, 7, 2 }, item = 198 },        -- Primeape (Cross Chop, Rock Slide, Fire Punch, Karate Chop; Scope Lens)
        { species = 82, level = 55, moves = { 85, 86, 103, 129 }, item = 142 },      -- Magneton (Thunderbolt, Thunder Wave, Screech, Swift; Sitrus)
      } },
    -- the lounge: the foreman (talk; the 3.7 re-issue holder)
    { id = "drayce", name = "drayce_name", model = "pkx_battleyama_a1", stage = "S2_building_1F_2_bf", prize = 6400, lose = "whiteout", ai = AI,
      after = "drayce_after_line", reissue = { slots = 1, chapter = "E3", levels = 4 },
      mons = {
        { species = 107, level = 59, shadow = "sh104" },
        { species = 68, level = 58, moves = { 238, 89, 157, 7 }, item = 141 },       -- Machamp (Cross Chop, Earthquake, Rock Slide, Fire Punch; Lum)
        { species = 217, level = 58, moves = { 163, 89, 156, 214 }, item = 200 },    -- Ursaring (Slash, Earthquake, Rest, Sleep Talk; Leftovers)
        { species = 115, level = 60, shadow = "sh105" },
      } },
    -- the vault pens
    { id = "slate", name = "slate_name", model = "pkx_snach_zako_a3", stage = "S2_building_1F_2_bf", prize = 3600, lose = "whiteout", ai = AI,
      intro = "slate_intro", after = "slate_after", beaten = "slate_beaten",
      mons = {
        { species = 110, level = 57, shadow = "sh103" },
        { species = 89, level = 56, moves = { 188, 9, 7, 151 }, item = 200 },        -- Muk (Sludge Bomb, ThunderPunch, Fire Punch, Acid Armor; Leftovers)
        { species = 208, level = 56, moves = { 89, 157, 231, 99 }, item = 142 },     -- Steelix (Earthquake, Rock Slide, Iron Tail, Rage; Sitrus)
      } },
    -- the dig
    { id = "pike", name = "pike_name", model = "pkx_worker_m_a1", stage = "S2_building_1F_2_bf", prize = 3600, lose = "whiteout", ai = AI,
      intro = "pike_intro", after = "pike_after", beaten = "pike_beaten",
      mons = {
        { species = 232, level = 57, shadow = "sh102" },
        { species = 28, level = 56, moves = { 89, 157, 163, 28 }, item = 198 },      -- Sandslash (Earthquake, Rock Slide, Slash, Sand-Attack; Scope Lens)
        { species = 76, level = 56, moves = { 89, 157, 153, 46 }, item = 142 },      -- Golem (Earthquake, Rock Slide, Explosion, Roar; Sitrus)
      } },
  },
}
