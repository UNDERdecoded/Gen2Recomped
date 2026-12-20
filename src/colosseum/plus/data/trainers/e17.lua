-- COLOSSEUM+ UMBRAL round 1: the trainers of chapter E17 "The Umbral Works" (COLOSSEUM_PLUS.md 21), floor B1 (new
-- characters of the Cipher remnant - the Collector's people). Post-game levels (10.4: E2-E9 Shadows 55-72; the Works sit
-- after E2 and before E13): FULL teams with held items and hand-picked movesets, the disc's trainer AI by reference
-- (`ai` = a disc trainer row whose AI profile switches and uses items: PlusBattle -> Battle24AI / Battle25AI).
-- Species by the disc's index (Gen 1-2 = their dex numbers). Shadows = the roster's E17 rows sh47-sh53 (roster r1: one Shadow per species - the rows that were the disc's own Shadows now PERSIAN / SWELLOW / SANDSLASH / OCTILLERY / HARIYAMA / GIRAFARIG / GOLEM, sh54 JYNX, sh58 KECLEON, sh67 ARCANINE) (moves: SHADOW RUSH
-- + the level-up moves, hidden until purified, as the disc does). Item rows: 142 SITRUS, 141 LUM, 183 QUICK CLAW,
-- 198 SCOPE LENS, 200 LEFTOVERS, 208 MAGNET, 211 POISON BARB, 213 SPELL TAG, 215 CHARCOAL.
-- UMBRAL round 2: every E17 battle is on the CIPHER LAB's own interior battle floor (D1_labo_B1_bf: the coordinator's pick
-- 2026-12-18 - a lab-interior floor by reference); floor B2's trainers (sh54-sh63): the tube ward's dosing tech, the
-- settling galleries' two distillers, the control room's WARDEN (a 3.7 RE-ISSUE holder for earlier chapters' owed Shadows)
-- and ADMIN LISETTE GRAYE (a double; a FULL Shadow team of six).
-- UMBRAL round 3: floor B3 (sh66-sh71): the containment core's two techs and DIRECTOR MORIKO THANE (a double with a phase
-- rule and a second phase - his reserve, plus/umbral/UmbralPhase); B3 levels 66-70.
local AI = 8
return {
  kind = "trainers",
  ns = "e17",
  list = {
    -- B1 INTAKE BAY: two works hands at the trucks and the shipment tanks (sight)
    { id = "ivo", name = "ivo_name", model = "pkx_agent_m_a1", stage = "D1_labo_B1_bf", prize = 4600, lose = "whiteout", ai = AI,
      intro = "ivo_intro", after = "ivo_after", beaten = "ivo_beaten",
      mons = {
        { species = 53, level = 60, shadow = "sh47" },
        { species = 229, level = 61, moves = { 53, 242, 261, 46 }, item = 215 },     -- Houndoom (Flamethrower, Crunch, Will-O-Wisp, Roar; Charcoal)
        { species = 24, level = 60, moves = { 188, 89, 137, 242 }, item = 211 },     -- Arbok (Sludge Bomb, Earthquake, Glare, Crunch; Poison Barb)
      } },
    { id = "petra", name = "petra_name", model = "pkx_agent_f_a1", stage = "D1_labo_B1_bf", prize = 4600, lose = "whiteout", ai = AI,
      intro = "petra_intro", after = "petra_after", beaten = "petra_beaten",
      mons = {
        { species = 305, level = 60, shadow = "sh48" },
        { species = 110, level = 61, moves = { 188, 261, 114, 85 }, item = 200 },    -- Weezing (Sludge Bomb, Will-O-Wisp, Haze, Thunderbolt; Leftovers)
        { species = 230, level = 61, moves = { 57, 58, 225, 97 }, item = 142 },      -- Kingdra (Surf, Ice Beam, DragonBreath, Agility; Sitrus)
      } },
    -- B1 TANK FARM: two distillers between the spill trenches (sight once the trenches are dry)
    { id = "orsk", name = "orsk_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 4900, lose = "whiteout", ai = AI,
      intro = "orsk_intro", after = "orsk_after", beaten = "orsk_beaten",
      mons = {
        { species = 28, level = 61, shadow = "sh49" },
        { species = 89, level = 62, moves = { 188, 7, 8, 153 }, item = 183 },        -- Muk (Sludge Bomb, Fire Punch, Ice Punch, Explosion; Quick Claw)
        { species = 82, level = 62, moves = { 85, 86, 103, 129 }, item = 208 },      -- Magneton (Thunderbolt, Thunder Wave, Screech, Swift; Magnet)
      } },
    { id = "wenna", name = "wenna_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 4900, lose = "whiteout", ai = AI,
      intro = "wenna_intro", after = "wenna_after", beaten = "wenna_beaten",
      mons = {
        { species = 224, level = 61, shadow = "sh50" },
        { species = 73, level = 62, moves = { 57, 188, 92, 58 }, item = 200 },       -- Tentacruel (Surf, Sludge Bomb, Toxic, Ice Beam; Leftovers)
        { species = 97, level = 62, moves = { 94, 95, 138, 9 }, item = 141 },        -- Hypno (Psychic, Hypnosis, Dream Eater, ThunderPunch; Lum)
      } },
    -- B1 PUMP HALL: a pump hand in the south bay, ADMIN HARROW at the reversal console (a double, two Shadows first)
    { id = "drey", name = "drey_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 5200, lose = "whiteout", ai = AI,
      intro = "drey_intro", after = "drey_after", beaten = "drey_beaten",
      mons = {
        { species = 336, level = 62, shadow = "sh51" },
        { species = 169, level = 63, moves = { 332, 242, 109, 92 }, item = 198 },    -- Crobat (Aerial Ace, Crunch, Confuse Ray, Toxic; Scope Lens)
        { species = 208, level = 62, moves = { 89, 231, 157, 103 }, item = 142 },    -- Steelix (Earthquake, Iron Tail, Rock Slide, Screech; Sitrus)
      } },
    { id = "harrow", name = "harrow_name", model = "pkx_agent_m_a4", stage = "D1_labo_B1_bf", prize = 9800, lose = "whiteout", ai = AI, double = true,
      after = "harrow_after",
      mons = {
        { species = 203, level = 64, shadow = "sh52" },
        { species = 76, level = 64, shadow = "sh53" },
        { species = 94, level = 65, moves = { 247, 85, 95, 261 }, item = 213 },      -- Gengar (Shadow Ball, Thunderbolt, Hypnosis, Will-O-Wisp; Spell Tag)
        { species = 217, level = 65, moves = { 216, 89, 242, 14 }, item = 183 },     -- Ursaring (Return, Earthquake, Crunch, Swords Dance; Quick Claw)
      } },
    -- ---- floor B2 (UMBRAL round 2) ----
    -- B2 TUBE WARD: the dosing tech by the lamp plinth (sight)
    { id = "merrit", name = "merrit_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 5400, lose = "whiteout", ai = AI,
      intro = "merrit_intro", after = "merrit_after", beaten = "merrit_beaten",
      mons = {
        { species = 124, level = 63, shadow = "sh54" },
        { species = 65, level = 64, moves = { 94, 247, 105, 86 }, item = 141 },       -- Alakazam (Psychic, Shadow Ball, Recover, Thunder Wave; Lum)
        { species = 101, level = 63, moves = { 85, 153, 113, 86 }, item = 208 },     -- Electrode (Thunderbolt, Explosion, Light Screen, Thunder Wave; Magnet)
        { species = 205, level = 64, moves = { 191, 229, 89, 153 }, item = 200 },    -- Forretress (Spikes, Rapid Spin, Earthquake, Explosion; Leftovers)
      } },
    -- B2 SETTLING GALLERIES: two distillers in the dark (sight)
    { id = "keste", name = "keste_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 5400, lose = "whiteout", ai = AI,
      intro = "keste_intro", after = "keste_after", beaten = "keste_beaten",
      mons = {
        { species = 42, level = 63, shadow = "sh55" },
        { species = 110, level = 64, moves = { 188, 126, 261, 220 }, item = 200 },   -- Weezing (Sludge Bomb, Fire Blast, Will-O-Wisp, Pain Split; Leftovers)
        { species = 212, level = 64, moves = { 211, 98, 14, 280 }, item = 183 },     -- Scizor (Steel Wing, Quick Attack, Swords Dance, Brick Break; Quick Claw)
      } },
    { id = "bram", name = "bram_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 5600, lose = "whiteout", ai = AI,
      intro = "bram_intro", after = "bram_after", beaten = "bram_beaten",
      mons = {
        { species = 93, level = 64, shadow = "sh56" },
        { species = 38, level = 64, moves = { 53, 261, 109, 83 }, item = 215 },      -- Ninetales (Flamethrower, Will-O-Wisp, Confuse Ray, Fire Spin; Charcoal)
        { species = 199, level = 64, moves = { 57, 94, 58, 133 }, item = 142 },      -- Slowking (Surf, Psychic, Ice Beam, Amnesia; Sitrus)
      } },
    -- B2 CONTROL ROOM: the WARDEN who keeps the staff cot (the one guarded rest point); he also fields up to two Shadows
    -- owed from EARLIER chapters (3.7: knocked out, never snagged, not re-issued yet - 5 levels up)
    { id = "ossian", name = "ossian_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 6000, lose = "whiteout", ai = AI,
      intro = "ossian_intro", after = "ossian_after", beaten = "ossian_beaten",
      reissue = { slots = 2, chapter = "E17", levels = 5 },
      mons = {
        { species = 357, level = 65, shadow = "sh57" },
        { species = 68, level = 65, moves = { 238, 157, 89, 339 }, item = 183 },     -- Machamp (Cross Chop, Rock Slide, Earthquake, Bulk Up; Quick Claw)
        { species = 208, level = 65, moves = { 89, 231, 157, 103 }, item = 200 },    -- Steelix (Earthquake, Iron Tail, Rock Slide, Screech; Leftovers)
      } },
    -- ADMIN LISETTE GRAYE at the B2 control desk: a double, six Shadows (the ward's finished stock - "my best batch")
    { id = "lisette", name = "lisette_name", model = "pkx_caster_a_a1", -- umbral3: her own battle model (the field's char 75's)
      stage = "D1_labo_B1_bf", prize = 12000, lose = "whiteout", ai = AI, double = true,
      after = "lisette_after",
      mons = {
        { species = 317, level = 65, shadow = "sh58" },
        { species = 379, level = 65, shadow = "sh59" },
        { species = 380, level = 65, shadow = "sh60" },
        { species = 378, level = 66, shadow = "sh61" },
        { species = 287, level = 66, shadow = "sh62" },
        { species = 327, level = 66, shadow = "sh63" },
      } },
    -- ---- floor B3 (UMBRAL round 3) ----
    -- B3 CONTAINMENT CORE: two core techs on the core's own stock (sight)
    { id = "vale", name = "vale_name", model = "pkx_kenkyuin_a1", stage = "D1_labo_B1_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "vale_intro", after = "vale_after", beaten = "vale_beaten",
      mons = {
        { species = 362, level = 66, shadow = "sh66" },
        { species = 121, level = 67, moves = { 57, 94, 85, 105 }, item = 141 },      -- Starmie (Surf, Psychic, Thunderbolt, Recover; Lum)
        { species = 125, level = 67, moves = { 9, 238, 7, 113 }, item = 208 },       -- Electabuzz (ThunderPunch, Cross Chop, Fire Punch, Light Screen; Magnet)
        { species = 171, level = 66, moves = { 57, 85, 109, 86 }, item = 200 },      -- Lanturn (Surf, Thunderbolt, Confuse Ray, Thunder Wave; Leftovers)
      } },
    { id = "corvin", name = "corvin_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "corvin_intro", after = "corvin_after", beaten = "corvin_beaten",
      mons = {
        { species = 59, level = 67, shadow = "sh67" },
        { species = 112, level = 67, moves = { 89, 157, 224, 14 }, item = 183 },     -- Rhydon (Earthquake, Rock Slide, Megahorn, Swords Dance; Quick Claw)
        { species = 103, level = 67, moves = { 94, 202, 79, 153 }, item = 142 },     -- Exeggutor (Psychic, Giga Drain, Sleep Powder, Explosion; Sitrus)
        { species = 71, level = 66, moves = { 75, 188, 79, 14 }, item = 211 },       -- Victreebel (Razor Leaf, Sludge Bomb, Sleep Powder, Swords Dance; Poison Barb)
      } },
    -- B3 DIRECTOR'S CHAMBER: DIRECTOR MORIKO THANE - a double with a PHASE RULE (plus/umbral/UmbralPhase: two of his down ->
    -- THE VENTS OPEN: Wes's POKeMON without light lose 10 % a turn, his own +1 ATTACK / SP. ATK) and a SECOND PHASE (the
    -- TEAM SWAP: `thane2`, his reserve, started by the quest straight after with no heal between - the vents still open,
    -- and his AERODACTYL's last stand at half HP)
    { id = "thane", name = "thane_name", model = "pkx_agent_m_a6", stage = "D1_labo_B1_bf", prize = 0, lose = "whiteout", ai = AI, double = true, boss = true,
      after = "thane_after",
      umbralPhase = {
        { at = "fainted", n = 2, line = "thane_vents", boost = { atk = 1, spa = 1 }, vents = { hurt = 0.1, line = "vents_turn", light = "vents_light" } },
      },
      mons = {
        { species = 345, level = 68, shadow = "sh68" },
        { species = 384, level = 68, shadow = "sh69" },
        { species = 230, level = 69, moves = { 56, 58, 225, 97 }, item = 142 },      -- Kingdra (Hydro Pump, Ice Beam, DragonBreath, Agility; Sitrus)
        { species = 169, level = 69, moves = { 332, 242, 109, 92 }, item = 198 },    -- Crobat (Aerial Ace, Crunch, Confuse Ray, Toxic; Scope Lens)
      } },
    { id = "thane2", name = "thane_name", model = "pkx_agent_m_a6", stage = "D1_labo_B1_bf", prize = 15000, lose = "whiteout", ai = AI, double = true, boss = true,
      after = "thane2_after",
      umbralPhase = {
        { at = "start", line = "thane2_start", vents = { hurt = 0.1, line = "vents_turn", light = "vents_light" } },
        { at = "hp", species = 142, below = 0.5, line = "thane2_last", boost = { atk = 1, spe = 1 } },
      },
      mons = {
        { species = 300, level = 69, shadow = "sh70" },
        { species = 142, level = 70, shadow = "sh71" },
        { species = 248, level = 70, moves = { 242, 157, 89, 349 }, item = 200 },    -- Tyranitar (Crunch, Rock Slide, Earthquake, Dragon Dance; Leftovers)
        { species = 94, level = 70, moves = { 247, 85, 95, 153 }, item = 213 },      -- Gengar (Shadow Ball, Thunderbolt, Hypnosis, Explosion; Spell Tag)
      } },
  },
}
