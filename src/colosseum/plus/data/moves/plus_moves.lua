-- COLOSSEUM+ round 9: the COLOSSEUM+ MOVES (COLOSSEUM_PLUS.md 16.6, G5) - original data entries for the two field
-- moves the disc's Gen 3 move table lacks. Numbers follow the later games' published values (power / accuracy /
-- PP / effect); `anim` names the DISC move whose battle row and sequence each borrows BY REFERENCE (its
-- animation, sound and battle motion: the player's own disc data). Types: the battle's type ids (0 NORMAL,
-- 2 FLYING). Effects: the battle rules' effect numbers (76 = a hit that may confuse, 24 = evasion -1).
return {
  kind = "moves",
  list = {
    { id = "rock_climb", num = 0x200, name = "ROCK CLIMB", type = 0, power = 90, acc = 85, pp = 20,
      effect = 76, chance = 20, contact = true, anim = 36 },                      -- borrows TAKE DOWN's row / sequence
    { id = "defog", num = 0x201, name = "DEFOG", type = 2, power = 0, acc = 0, pp = 15,
      effect = 24, chance = 0, clears = true, anim = 18 },                       -- borrows WHIRLWIND's row / sequence
  },
}
