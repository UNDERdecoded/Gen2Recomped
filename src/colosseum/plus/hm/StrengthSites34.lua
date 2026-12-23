-- STRENGTH r1 (COLOSSEUM_PLUS.md 34): the STRENGTH SITES - where Wes shoves boulders in the Colosseum+ story, by
-- STAGE (the HMs a player can hold by then: 0 = none ... 4 = ROCK SMASH, STRENGTH, FLASH, SURF; STRENGTH = badge 2,
-- gym 2 at Outskirt Stand + "Off the Rails", open from Mt. Battle (disc flag 1071) on). A site on a chapter's MAIN
-- PATH sits only where STRENGTH is already obtainable (stage >= 2); anything earlier is OPTIONAL (an item, a ledge).
-- Templates (hm/StrengthLink34): pocket / fissure / ledge / raw. `main = true` = the chapter's way on needs it.
-- tests/colosseum_strength1_test.lua solves every site (hm/StrengthReach34) and proves no soft-lock.
return {
  list = {
    -- 1. I7 FREIGHT LINE, UNDER B4 - THE SIDING (stage 3, optional): the MULTI-BOULDER room. The old maintenance
    --    platform in the siding's north-east corner: its stair has broken away and a split in the floor closes the bay
    --    in front of it. Boulder 1 (by the rails) fills the split; boulder 2 (inside the bay) wedges into the broken stair
    --    -> the step up to the platform, a RARE CANDY on it.
    { id = "b4", room = "plus:i7_b4", kind = "raw", stage = 3, chapter = "I7", what = "multi", item = 68,
      title = "the siding's maintenance platform (split floor + broken stair)",
      start = { 0, 34 }, window = { -40, -40, 168, 100 },
      goal = { 148, -22 },
      levels = { { 116, -38, 170, -2, 16 } },
      blocks = { { 76, -38, 92, 22 }, { 76, 46, 112, 58 } },
      obstacles = {
        { id = "b4_gap", kind = "crevice", x = 84, y = 0, z = 34, w = 24, d = 24, look = "str34.siding_crevice_look" },
        { id = "b4_b1", kind = "boulder", x = 36, y = 0, z = 34, look = "str34.boulder_look" },
        { id = "b4_b2", kind = "boulder", x = 140, y = 0, z = 34, look = "str34.boulder_look" },
        { id = "b4_slot", kind = "stepslot", x = 140, y = 0, z = 10, h = 16, f = 180, look = "str34.step_look" },
      },
      finds = { { id = "b4_find", x = 148, y = 16, z = -22, item = 68, n = 1 } }, -- RARE CANDY on the platform
    },
    -- 2. I8 EVE OF THE TOWER, THE OLD ORE LINE (stage 4, MAIN PATH): the line's floor has caved into the old sump
    --    across the whole drift; an ore boulder left by the cave-in is shoved two cells north into it -> the way on to
    --    GRUSK, the ghost path and the railhead vault.
    { id = "oreline", room = "plus:i8_oreline", kind = "raw", stage = 4, chapter = "I8", what = "crevice", main = true,
      title = "the caved-in ore line (the way on)",
      start = { 20, 176 }, window = { -60, 40, 100, 200 },
      goal = { 20, 60 },
      obstacles = {
        { id = "ol_gap", kind = "crevice", x = 20, y = 0, z = 96, w = 72, d = 24, look = "str34.ore_crevice_look" },
        { id = "ol_b1", kind = "boulder", x = 20, y = 0, z = 144, look = "str34.boulder_look" },
      },
      props = {
        { id = "ol_rock1", piece = "desert.boulder_b", x = -16, y = 0, z = 116, f = 40, scale = 0.55, solid = false },
        { id = "ol_rock2", piece = "desert.boulder_e", x = 50, y = 0, z = 118, f = 200, scale = 0.5, solid = false },
      },
    },
    -- 3. I6 SIGNAL AT THE MESA, THE RELAY STATION YARD (stage 3, optional STEP): the old cable-drum dock west of the
    --    yard; its stair has broken off. The boulder south of it wedges in -> a FULL RESTORE on the dock.
    { id = "i6dock", room = "plus:i6_yard", kind = "ledge", stage = 3, chapter = "I6", what = "step", x = -56, z = -32, f = 0, h = 16, item = 19,
      title = "the relay yard's cable dock (broken stair)" },
    -- 4. R2's GROTTO (a road side cave, optional): the old spring shelf against the back wall, its cut steps broken
    --    -> a STAR PIECE on the shelf.
    { id = "r2shelf", room = "plus:r2_grotto", kind = "ledge", stage = 4, chapter = "R2", what = "step", x = -44, z = -184, f = 0, h = 16, item = 109,
      title = "R2's grotto: the old spring shelf (broken cut steps)" },
    -- 5. THE QUARRY TRAIL: a spoil pocket walled by quarried rubble, a boulder jammed in its mouth -> a PP UP.
    { id = "qspoil", room = "plus:hm_lab", kind = "pocket", stage = 2, chapter = "quarry", what = "blocker", x = -14, z = -12, f = 0, item = 69,
      title = "the quarry's spoil pocket (a boulder in its mouth)" },
    -- 6. R5's BANK CAVE (a road side cave off the river bank, optional): the bank-diggers' tool niche, a boulder rolled
    --    into its mouth -> a MAX REVIVE.
    { id = "r5niche", room = "plus:r5_bankcave", kind = "pocket", stage = 4, chapter = "R5", what = "blocker", x = 116, z = -24, f = 0, item = 25,
      title = "R5's bank cave: the diggers' tool niche (a boulder in its mouth)" },
    -- 7.-9. THE ROADS' SIDE CAVES (open whenever Wes rides by; optional, stage 4 = before the credits with HMs 1-4):
    --    R1's hollow: a rockfall pocket at the back wall, a boulder in its mouth -> a MAX ELIXIR
    { id = "r1pocket", room = "plus:r1_hollow", kind = "pocket", stage = 4, chapter = "R1", what = "blocker", x = 116, z = -152, f = 0, item = 37,
      findAt = { 12, -30 }, -- STRENGTH r4: StructA's outline rock fills the pocket back (z < -200); the find sits on the kept floor
      title = "R1's hollow: the rockfall pocket (a boulder in its mouth)" },
    --    R3's hollow: a split in the floor in front of the back wall's pocket, a boulder on the near side -> a PP MAX
    { id = "r3split", room = "plus:r3_hollow", kind = "fissure", stage = 4, chapter = "R3", what = "crevice", x = -144, z = -162, f = 0, item = 71,
      title = "R3's hollow: the split floor before the back pocket" },
    --    R4's Old Well cave (the dark one; FLASH lights it): a sealed well-diggers' nook by the way in -> a MOON STONE
    { id = "r4nook", room = "plus:r4_wellcave", kind = "pocket", stage = 4, chapter = "R4", what = "blocker", x = 68, z = 152, f = 0, item = 94,
      title = "R4's Old Well cave: the well-diggers' nook (a boulder in its mouth)" },
    -- ==== STRENGTH r2 (34.8): sites that OPEN WAYS ====
    -- 10. I8, THE OLD ORE LINE again (stage 4, MAIN PATH, the second MULTI-BOULDER puzzle): past GRUSK the line has
    --     caved in a second time, two cells deep across the whole drift. Two ore boulders lie in the wide gallery south
    --     of it, neither in line: each is shoved across into a column, then north - the first fills the near row, the
    --     second rolls over it into the far one -> the way on to the ghost path and the railhead vault.
    { id = "oremid", room = "plus:i8_oreline", kind = "raw", stage = 4, chapter = "I8", what = "multi", main = true,
      title = "the ore line's second cave-in (two deep: two boulders)",
      start = { 0, 40 }, window = { -90, -130, 60, 75 }, goal = { -22, -96 },
      obstacles = {
        { id = "on_gap", kind = "crevice", x = -22, y = 0, z = -60, w = 72, d = 48, cross = "z", look = "str34.ore_crevice_look" },
        { id = "on_b1", kind = "boulder", x = -46, y = 0, z = 0, look = "str34.boulder_look" },
        { id = "on_b2", kind = "boulder", x = 2, y = 0, z = 24, look = "str34.boulder_look" },
      },
    },
    -- 11. R9's SLOT CAVE (a road side cave, optional): a CHASM two cells deep before a walled back gallery - bridged by
    --     two fills (one boulder shoved across into line first) -> the miners' old store, a STAR PIECE.
    { id = "r9chasm", room = "plus:r9_slot", kind = "chasm", stage = 4, chapter = "R9", what = "chasm", x = 4, z = -184, f = 90, item = 109,
      title = "R9's slot cave: the chasm before the back gallery (two fills)" },
    -- 12. R1's HOLLOW (a road side cave): a SHORTCUT - the switchback's middle wall has a break, a boulder jammed in it.
    --     Shoved through, the break joins the two lanes (the way round is ~250 u).
    { id = "r1short", room = "plus:r1_hollow", kind = "raw", stage = 4, chapter = "R1", what = "shortcut",
      title = "R1's hollow: the break in the switchback wall (a shortcut)",
      start = { 52, 30 }, window = { 0, -80, 110, 50 }, goal = { 24, -60 },
      splits = { { wall = { -70, -20, 180, -6 }, gap = { 40, 64 } } },
      obstacles = { { id = "r1s_boulder", kind = "boulder", x = 52, y = 0, z = -13, look = "str34.boulder_look" } },
    },
    -- 13. I7, UNDER B4 - THE SIDING (stage 3, optional): the handcar's old loading platform (west) has one way up (its
    --     ramp by the rails); its north stair has broken away - a boulder wedged there makes the second way up (a loop).
    { id = "b4west", room = "plus:i7_b4", kind = "raw", stage = 3, chapter = "I7", what = "step",
      title = "the siding's loading platform: the broken north stair (a loop up)",
      start = { -56, -18 }, window = { -150, -38, -36, -6 }, goal = { -160, -24 },
      obstacles = {
        { id = "bw_slot", kind = "stepslot", x = -128, y = 0, z = -18, h = 12, f = 270, w = 36, look = "str34.step_look" },
        { id = "bw_boulder", kind = "boulder", x = -80, y = 0, z = -18, look = "str34.boulder_look" },
      },
    },
  },
}
