-- COLOSSEUM+ CPLUS-SALVAGE-2 (cpsalv2, user 2026-12-26): the trainers of chapter SV "SKYFALL" (quests/salv.lua) - this round
-- THE LONG FURROW: the DUNE RATS (desert scrappers who strip the crash zone; their boss SCRAPKING JUDD joins the camp after he
-- loses) and the board's RECLAMATION UNIT surveyors (the AERIE's backers, who want their ship back). SALVAGE-3 / -4 append the
-- Hollow, the night raid, the depot, the Underhull and the finale (COMMANDER STRAKE + AGENT SORREL) to this file.
-- USER (the mine's bar, kept here): "many npcs with battles and shadow pokemon there that don't repeat any others in the game
-- already with tough teams" -> full teams of 4-6, Lv 45-48 (the chapter opens after the wreck and the Under: Sorrel 44-45,
-- VANE's MEWTWO 46), competitive Gen 3 sets (level-up / TM / tutor moves, held items, natures; the double with Fake Out and a
-- Levitate partner for EARTHQUAKE). Every Shadow (`shadow = "sh2xx"`) is a species that is a Shadow nowhere else (data/shadow/
-- roster.lua rows from sh179 (cpsalv2: ids are positions - the next free row); tests/colosseum_cpsalv2_test.lua checks the + data, plus/dex/ShadowUnique the disc's rows at run
-- time). Shadow POKeMON carry no hand set (roster policy "levelup+shadow"). Species by the disc's index (Gen 1-2 = national
-- number, Hoenn = the GBA internal order); moves / items by the disc's rows; nature = the Gen 3 nature number (2 BRAVE,
-- 3 ADAMANT, 7 RELAXED, 8 IMPISH, 10 TIMID, 13 JOLLY, 14 NAIVE, 15 MODEST, 17 QUIET, 20 CALM, 23 CAREFUL). Original design data.
local SAND = "S1_out_bf"
return {
  kind = "trainers",
  ns = "salv",
  list = {
    -- THE TRENCH: the DUNE RATS at the fork (a double), a looter in the west cut, a board surveyor at the winch, the board's
    -- hired cutter at the clinker squeeze
    { id = "nib_moss", name = "salv.nib_moss_name", model = "pkx_worker_m_a1", stage = SAND, prize = 5000, lose = "whiteout", ai = 8, double = true, intro = "nib_moss_intro", beaten = "nib_moss_after", after = "nib_moss_beaten",
      mons = { { species = 336, level = 45, moves = { 252, 238, 282, 89 }, item = 142, nature = 3 },                    -- Hariyama (Fake Out, Cross Chop, Knock Off, Earthquake; Sitrus)
        { species = 319, level = 46, moves = { 94, 89, 115, 182 }, item = 200, nature = 20 },                          -- Claydol (Psychic, Earthquake, Reflect, Protect; Leftovers) - Levitate beside the quake
        { species = 355, level = 45, moves = { 242, 231, 14, 185 }, item = 199, nature = 3 },                          -- Mawile (Crunch, Iron Tail, Swords Dance, Faint Attack; Metal Coat)
        { species = 321, level = 46, moves = { 53, 34, 182, 133 }, item = 215, nature = 15 } } },                      -- Torkoal (Flamethrower, Body Slam, Protect, Amnesia; Charcoal)
    { id = "skiv", name = "salv.skiv_name", model = "pkx_traner_f_a1", stage = SAND, prize = 4800, lose = "whiteout", ai = 8, intro = "skiv_intro", beaten = "skiv_after", after = "skiv_beaten",
      mons = { { species = 322, level = 45, moves = { 185, 247, 109, 105 }, item = 200, nature = 23 },                  -- Sableye (Faint Attack, Shadow Ball, Confuse Ray, Recover; Leftovers)
        { species = 327, level = 46, moves = { 152, 242, 14, 98 }, item = 209, nature = 3 },                           -- Crawdaunt (Crabhammer, Crunch, Swords Dance, Quick Attack; Mystic Water)
        { species = 317, level = 45, moves = { 216, 247, 280, 269 }, item = 217, nature = 3 },                         -- Kecleon (Return, Shadow Ball, Brick Break, Taunt; Silk Scarf)
        { species = 376, level = 46, moves = { 14, 163, 247, 332 }, item = 198, nature = 3 },                          -- Absol (Swords Dance, Slash, Shadow Ball, Aerial Ace; Scope Lens)
        { species = 379, level = 46, moves = { 188, 242, 89, 342 }, item = 211, nature = 14 } } },                     -- Seviper (Sludge Bomb, Crunch, Earthquake, Poison Tail; Poison Barb)
    { id = "tempe", name = "salv.tempe_name", model = "pkx_kenkyuin_a1", stage = SAND, prize = 5400, lose = "whiteout", ai = 8, intro = "tempe_intro", beaten = "tempe_after", after = "tempe_beaten",
      mons = { { species = 178, level = 46, moves = { 94, 248, 109, 113 }, item = 200, nature = 10 },                   -- Xatu (Psychic, Future Sight, Confuse Ray, Light Screen; Leftovers)
        { species = 338, level = 46, moves = { 85, 98, 46, 86 }, item = 208, nature = 10 },                            -- Manectric (Thunderbolt, Quick Attack, Roar, Thunder Wave; Magnet)
        { species = 121, level = 46, moves = { 57, 85, 58, 105 }, item = 209, nature = 10 },                           -- Starmie (Surf, Thunderbolt, Ice Beam, Recover; Mystic Water)
        { species = 227, level = 46, moves = { 211, 65, 191, 92 }, item = 142, nature = 8 },                           -- Skarmory (Steel Wing, Drill Peck, Spikes, Toxic; Sitrus)
        { species = 65, level = 47, moves = { 94, 247, 347, 105 }, item = 214, nature = 10 } } },                      -- Alakazam (Psychic, Shadow Ball, Calm Mind, Recover; TwistedSpoon)
    { id = "rane", name = "salv.rane_name", model = "pkx_worker_m_a1", stage = SAND, prize = 5400, lose = "whiteout", ai = 8, intro = "rane_intro", beaten = "rane_after", after = "rane_beaten",
      mons = { { species = 57, level = 45, shadow = "sh180" },                                                           -- Shadow PRIMEAPE (cpsalv2: sh180, ids are positions)
        { species = 212, level = 46, moves = { 232, 14, 98, 332 }, item = 199, nature = 3 },                           -- Scizor (Metal Claw, Swords Dance, Quick Attack, Aerial Ace; Metal Coat)
        { species = 205, level = 46, moves = { 153, 191, 229, 89 }, item = 200, nature = 7 },                          -- Forretress (Explosion, Spikes, Rapid Spin, Earthquake; Leftovers)
        { species = 357, level = 46, moves = { 136, 157, 9, 8 }, item = 207, nature = 3 },                             -- Medicham (Hi Jump Kick, Rock Slide, ThunderPunch, Ice Punch; Black Belt)
        { species = 217, level = 47, moves = { 263, 89, 185, 14 }, item = 183, nature = 3 } } },                       -- Ursaring (Facade, Earthquake, Faint Attack, Swords Dance; Quick Claw)
    -- THE GLASS NARROWS: a board surveyor on the switchbacks; the DUNE RATS' boss at the Roost's foot
    { id = "doyle", name = "salv.doyle_name", model = "pkx_kenkyuin_a1", stage = SAND, prize = 5400, lose = "whiteout", ai = 8, intro = "doyle_intro", beaten = "doyle_after", after = "doyle_beaten",
      mons = { { species = 207, level = 46, moves = { 89, 157, 332, 92 }, item = 203, nature = 13 },                    -- Gligar (Earthquake, Rock Slide, Aerial Ace, Toxic; Soft Sand)
        { species = 359, level = 47, moves = { 337, 349, 89, 156 }, item = 141, nature = 3 },                          -- Altaria (Dragon Claw, Dragon Dance, Earthquake, Rest; Lum)
        { species = 232, level = 47, moves = { 89, 157, 229, 205 }, item = 200, nature = 3 },                          -- Donphan (Earthquake, Rock Slide, Rapid Spin, Rollout; Leftovers)
        { species = 349, level = 46, moves = { 157, 89, 94, 115 }, item = 142, nature = 2 },                           -- Solrock (Rock Slide, Earthquake, Psychic, Reflect; Sitrus)
        { species = 305, level = 47, moves = { 332, 263, 98, 283 }, item = 210, nature = 13 } } },                     -- Swellow (Aerial Ace, Facade, Quick Attack, Endeavor; Sharp Beak)
    { id = "judd", name = "salv.judd_name", model = "pkx_worker_m_a1", stage = SAND, prize = 7200, lose = "whiteout", ai = 8, intro = "judd_intro", beaten = "judd_after", after = "judd_beaten",
      mons = { { species = 365, level = 46, shadow = "sh179" },                                                          -- Shadow VIGOROTH (cpsalv2: sh179, ids are positions)
        { species = 366, level = 48, moves = { 216, 89, 247, 264 }, item = 186, nature = 3 },                      -- Slaking (Return, Earthquake, Shadow Ball, Focus Punch; Choice Band)
        { species = 107, level = 47, moves = { 7, 8, 9, 183 }, item = 207, nature = 3 },                               -- Hitmonchan (Fire Punch, Ice Punch, ThunderPunch, Mach Punch; Black Belt)
        { species = 334, level = 47, moves = { 89, 337, 157, 126 }, item = 216, nature = 14 },                         -- Flygon (Earthquake, Dragon Claw, Rock Slide, Fire Blast; Dragon Fang)
        { species = 340, level = 47, moves = { 89, 53, 157, 182 }, item = 215, nature = 17 },                          -- Camerupt (Earthquake, Flamethrower, Rock Slide, Protect; Charcoal)
        { species = 248, level = 48, moves = { 157, 89, 242, 349 }, item = 141, nature = 3 } } },                      -- Tyranitar (Rock Slide, Earthquake, Crunch, Dragon Dance; Lum) - the ace
    -- cpsalv7: THE SKYFALL CLIMB's summit lookout: the board's survey chief over the crated NAV ARRAY
    { id = "marlo", name = "salv.marlo_name", model = "pkx_kenkyuin_a1", stage = SAND, prize = 6000, lose = "whiteout", ai = 8, intro = "marlo_intro", beaten = "marlo_after", after = "marlo_beaten",
      mons = { { species = 208, level = 48, moves = { 89, 231, 157, 201 }, item = 200, nature = 3 },                    -- Steelix (Earthquake, Iron Tail, Rock Slide, Sandstorm; Leftovers)
        { species = 171, level = 47, moves = { 57, 85, 58, 86 }, item = 142, nature = 15 },                            -- Lanturn (Surf, Thunderbolt, Ice Beam, Thunder Wave; Sitrus)
        { species = 169, level = 48, moves = { 332, 188, 109, 98 }, item = 210, nature = 13 },                         -- Crobat (Aerial Ace, Sludge Bomb, Confuse Ray, Quick Attack; Sharp Beak)
        { species = 82, level = 47, moves = { 85, 86, 199, 192 }, item = 208, nature = 15 },                           -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Zap Cannon; Magnet)
        { species = 230, level = 48, moves = { 57, 58, 239, 349 }, item = 200, nature = 3 } } },                       -- Kingdra (Surf, Ice Beam, Twister, Dragon Dance; Leftovers)
    -- cpsalv7: JUDD's stall - the CAPSULE UNIT's rematch (his best, no Shadow now)
    { id = "judd2", name = "salv.judd_name", model = "pkx_worker_m_a1", stage = SAND, prize = 4000, lose = "whiteout", ai = 8, intro = "judd2_intro", beaten = "judd2_after", after = "judd2_beaten",
      mons = { { species = 366, level = 50, moves = { 216, 89, 247, 264 }, item = 186, nature = 3 },                    -- Slaking (Return, Earthquake, Shadow Ball, Focus Punch; Choice Band)
        { species = 237, level = 49, moves = { 167, 229, 91, 98 }, item = 207, nature = 3 },                           -- Hitmontop (Triple Kick, Rapid Spin, Dig, Quick Attack; Black Belt)
        { species = 334, level = 49, moves = { 89, 337, 157, 126 }, item = 216, nature = 14 },                         -- Flygon (Earthquake, Dragon Claw, Rock Slide, Fire Blast; Dragon Fang)
        { species = 340, level = 49, moves = { 89, 53, 157, 182 }, item = 215, nature = 17 },                          -- Camerupt (Earthquake, Flamethrower, Rock Slide, Protect; Charcoal)
        { species = 248, level = 50, moves = { 157, 89, 242, 349 }, item = 141, nature = 3 } } },                      -- Tyranitar (Rock Slide, Earthquake, Crunch, Dragon Dance; Lum)
    -- cpsalv7: K4 THE ATTACK - the RECLAMATION UNIT's COMMANDER STRAKE + AGENT SORREL (a double: Levitate GENGAR beside RHYDON's quake)
    { id = "strake", name = "salv.strake_sorrel_name", model = "pkx_kenkyuin_a1", stage = SAND, prize = 9600, boss = true, lose = "whiteout", ai = 8, double = true, intro = "strake_intro", beaten = "strake_after", after = "strake_beaten",
      mons = { { species = 112, level = 50, moves = { 89, 157, 224, 231 }, item = 199, nature = 3 },                    -- Rhydon (Earthquake, Rock Slide, Megahorn, Iron Tail; Metal Coat)
        { species = 94, level = 50, moves = { 247, 85, 95, 194 }, item = 200, nature = 10 },                           -- Gengar (Shadow Ball, Thunderbolt, Hypnosis, Destiny Bond; Leftovers) - Levitate
        { species = 229, level = 50, moves = { 53, 242, 185, 269 }, item = 215, nature = 10 },                         -- Houndoom (Flamethrower, Crunch, Faint Attack, Taunt; Charcoal)
        { species = 196, level = 50, moves = { 94, 247, 98, 234 }, item = 214, nature = 10 },                          -- Espeon (Psychic, Shadow Ball, Quick Attack, Morning Sun; TwistedSpoon)
        { species = 230, level = 50, moves = { 57, 58, 239, 349 }, item = 141, nature = 3 },                           -- Kingdra (Surf, Ice Beam, Twister, Dragon Dance; Lum)
        { species = 212, level = 50, moves = { 232, 14, 98, 332 }, item = 199, nature = 3 } } },                       -- Scizor (Metal Claw, Swords Dance, Quick Attack, Aerial Ace; Metal Coat) (cpsalv7: the chapter's band tops out at 50)
  },
}
