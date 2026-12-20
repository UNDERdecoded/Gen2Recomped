-- COLOSSEUM+ POSTGAME round 3: PHENAC (M1_out, disc room by reference) - E4 THE DRY SEASON's dry well (COLOSSEUM_PLUS.md 3.5 E4): the town's
-- well with KESSIT DRILLING's new line sunk beside it, and its keeper (an original person on the disc's own floor; the
-- clue is in the talk: quests/e4.lua well_phenac). Shown once E2 is done (SABLE's last lead).
local OPEN = { flag = "e2.done" }
return {
  kind = "overlay",
  room = "M1_out",
  npcs = {
    { id = "e4_ossa", char = 43, x = -120, y = 33, z = -40, f = 0, talk = "e4.well_phenac", name = "e4.ossa_name", when = OPEN },
  },
  props = {
    -- the old well: a ring of flat stones, a dry bucket; KESSIT DRILLING's line: its collar post and the pipe running east
    { id = "e4_well_ring_phenac", piece = "desert.rock_flat_a", x = -142, y = 33, z = -56, f = 0, scale = 0.55, solid = false, when = OPEN },
    { id = "e4_well_bucket_phenac", piece = "pyrite.barrel", x = -154, y = 33, z = -46, f = 0, scale = 0.55, solid = false, when = OPEN },
    { id = "e4_well_collar_phenac", piece = "cipher_lab.pipe_post_a", x = -128, y = 33, z = -62, f = 0, scale = 0.9, when = OPEN },
    { id = "e4_well_line_phenac", piece = "pyrite.pipe_l", x = -106, y = 33, z = -64, f = 90, scale = 0.85, solid = false, when = OPEN },
  },
}