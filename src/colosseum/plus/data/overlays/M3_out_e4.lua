-- COLOSSEUM+ POSTGAME round 3: AGATE (M3_out, disc room by reference) - E4 THE DRY SEASON's dry well (COLOSSEUM_PLUS.md 3.5 E4): the town's
-- well with KESSIT DRILLING's new line sunk beside it, and its keeper (an original person on the disc's own floor; the
-- clue is in the talk: quests/e4.lua well_agate). Shown once E2 is done (SABLE's last lead).
local OPEN = { flag = "e2.done" }
return {
  kind = "overlay",
  room = "M3_out",
  npcs = {
    { id = "e4_eldra", char = 14, x = -10, y = 40, z = 140, f = 0, talk = "e4.well_agate", name = "e4.eldra_name", when = OPEN },
  },
  props = {
    -- the old well: a ring of flat stones, a dry bucket; KESSIT DRILLING's line: its collar post and the pipe running east
    { id = "e4_well_ring_agate", piece = "desert.rock_flat_a", x = -32, y = 40, z = 124, f = 0, scale = 0.55, solid = false, when = OPEN },
    { id = "e4_well_bucket_agate", piece = "pyrite.barrel", x = -44, y = 40, z = 134, f = 0, scale = 0.55, solid = false, when = OPEN },
    { id = "e4_well_collar_agate", piece = "cipher_lab.pipe_post_a", x = -18, y = 40, z = 118, f = 0, scale = 0.9, when = OPEN },
    { id = "e4_well_line_agate", piece = "pyrite.pipe_l", x = 4, y = 40, z = 116, f = 90, scale = 0.85, solid = false, when = OPEN },
  },
}