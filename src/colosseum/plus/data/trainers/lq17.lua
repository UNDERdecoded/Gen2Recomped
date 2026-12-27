-- COLOSSEUM+ RAYQUAZA round 5: the trainer of LQ17 "The Collector's Prize" (COLOSSEUM_PLUS.md 8 LQ17, 3.5 E13, 31.14) - THE
-- COLLECTOR (the Cipher remnant's leader, original) in his crawler's vault. A quest fights only its own trainers: his rows
-- live here (ns lq17). Post-game E13 levels (10.4), the disc's trainer AI by reference (ai = 8), the lab's battle floor.
-- Species by the disc's index (SALAMENCE 397, METAGROSS 400). Item rows: 141 LUM, 142 SITRUS, 186 CHOICE BAND, 200 LEFTOVERS.
-- (rayquaza5 play: the support Lv 70-71 under MEW's 74 - a double against six; MEW is the row's Lv 74)
-- cpcred1 (user 2026-12-26: Mew rescued BEFORE the credits): Mt. Battle's window - 70->39, 71->40, 74->41 (MEW Lv 41).
local AI = 8
local LAB = "D1_labo_B1_bf"
return {
  kind = "trainers",
  ns = "lq17",
  list = {
    -- THE COLLECTOR (section 8 LQ17): Shadow MEW Lv 74 + GENGAR / METAGROSS / SALAMENCE / TYRANITAR / KANGASKHAN; the phase:
    -- at half HP MEW's case vents its last concentrate (attack + speed up), as the Works' bosses
    { id = "collector", name = "collector_name", model = "pkx_sensei_a1", stage = LAB, prize = 20000, lose = "whiteout", ai = AI, boss = true,
      after = "collector_after",
      umbralPhase = {
        { at = "hp", species = 151, below = 0.5, line = "collector_phase", boost = { spa = 1, spe = 1 } },
      },
      mons = {
        { species = 151, level = 41 --[[cpcred1]], shadow = "sh45" },
        { species = 94, level = 40 --[[cpcred1]], moves = { 247, 85, 94, 95 }, item = 200 },    -- Gengar (Shadow Ball, Thunderbolt, Psychic, Hypnosis; Leftovers)
        { species = 400, level = 40 --[[cpcred1]], moves = { 309, 89, 94, 334 }, item = 142 },  -- Metagross (Meteor Mash, Earthquake, Psychic, Iron Defense; Sitrus)
        { species = 397, level = 40 --[[cpcred1]], moves = { 337, 53, 89, 349 }, item = 141 },  -- Salamence (Dragon Claw, Flamethrower, Earthquake, Dragon Dance; Lum)
        { species = 248, level = 40 --[[cpcred1]], moves = { 242, 157, 89, 349 }, item = 200 },  -- Tyranitar (Crunch, Rock Slide, Earthquake, Dragon Dance; Leftovers)
        { species = 115, level = 39 --[[cpcred1]], moves = { 34, 89, 242, 146 }, item = 186 },   -- Kangaskhan (Body Slam, Earthquake, Crunch, Dizzy Punch; Choice Band)
      } },
    { id = "collector2", name = "collector_name", model = "pkx_sensei_a1", stage = LAB, prize = 20000, lose = "whiteout", ai = AI, boss = true,
      after = "collector_after",
      mons = {
        { species = 94, level = 40 --[[cpcred1]], moves = { 247, 85, 94, 95 }, item = 200 },
        { species = 400, level = 40 --[[cpcred1]], moves = { 309, 89, 94, 334 }, item = 142 },
        { species = 397, level = 40 --[[cpcred1]], moves = { 337, 53, 89, 349 }, item = 141 },
        { species = 248, level = 40 --[[cpcred1]], moves = { 242, 157, 89, 349 }, item = 200 },
        { species = 115, level = 39 --[[cpcred1]], moves = { 34, 89, 242, 146 }, item = 186 },
      } },
  },
}
