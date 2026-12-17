-- COLOSSEUM+ round 7 (COLOSSEUM_PLUS.md 16.3): the eight FIELD MOVES of the Orre Gym Circuit, in
-- badge order. `move` is a disc move id by reference (the Gen 3 move table the disc carries) or a
-- COLOSSEUM+ move ("plus:<id>", 16.6). `obstacle` is the field obstacle kind the move works on.
-- `learn.types` is the FALLBACK learnability rule (original: Gen 3 type ids - 0 NORMAL 1 FIGHTING
-- 2 FLYING 3 POISON 4 GROUND 5 ROCK 6 BUG 7 GHOST 8 STEEL 10 FIRE 11 WATER 12 GRASS 13 ELECTRIC
-- 14 PSYCHIC 15 ICE 16 DRAGON 17 DARK), used when no other imported POKeMON game covers the species
-- (round 8, D-G2: hm/HmCompat reads the other games' TM / HM compatibility at run time).
return {
  kind = "hms",
  -- round 8 (D-G4, PlusObey): who follows the badge level caps in battle - "traded" (outsiders, as the other
  -- games) or "all" (every non-Shadow party POKeMON)
  obey = "traded",
  list = {
    { id = "rock_smash", move = 249, badge = 1, title = "rock_smash_name", obstacle = "crack",
      learn = { types = { 0, 1, 3, 4, 5, 8, 10, 11, 13, 15, 16, 17 } } },
    { id = "strength", move = 70, badge = 2, title = "strength_name", obstacle = "boulder",
      learn = { types = { 0, 1, 4, 5, 8, 10, 11, 12, 15, 16, 17 } } },
    { id = "flash", move = 148, badge = 3, title = "flash_name", obstacle = "dark",
      learn = { types = { 0, 6, 7, 10, 12, 13, 14 } } },
    { id = "surf", move = 57, badge = 4, title = "surf_name", obstacle = "water",
      learn = { types = { 0, 11, 15, 16 } } },
    { id = "rock_climb", move = "plus:rock_climb", badge = 5, title = "rock_climb_name", obstacle = "climb",
      learn = { types = { 0, 1, 4, 5, 8, 10, 16, 17 } } },
    { id = "defog", move = "plus:defog", badge = 6, title = "defog_name", obstacle = "fog",
      learn = { types = { 2, 14, 16 } } },
    { id = "dive", move = 291, badge = 7, title = "dive_name", obstacle = "deep",
      learn = { types = { 11 } } },
    { id = "fly", move = 19, badge = 8, title = "fly_name", obstacle = "fly",
      learn = { types = { 2, 16 } } },
  },
}
