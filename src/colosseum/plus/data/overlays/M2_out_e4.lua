-- COLOSSEUM+ POSTGAME round 3: PYRITE (M2_out, disc room by reference) - E4 THE DRY SEASON's dry well (COLOSSEUM_PLUS.md 3.5 E4): the town's
-- well with KESSIT DRILLING's new line sunk beside it, and its keeper (an original person on the disc's own floor; the
-- clue is in the talk: quests/e4.lua well_pyrite). Shown once E2 is done (SABLE's last lead).
local OPEN = { flag = "e2.done" }
return {
  kind = "overlay",
  room = "M2_out",
  npcs = {
    -- townfit1: the well group moved ~24 u north-east: its ring / bucket stood on LQ12's WINDING HOUSE corner and winch (68,222)
    { id = "e4_gret", char = 53, x = 87, y = 0, z = 207, f = 0, -- phwall1: 98,204 -> 87,207 (4 u inside a wall: the wallin audit)
 talk = "e4.well_pyrite", name = "e4.gret_name", when = OPEN },
  },
  props = {
    -- the old well: a ring of flat stones, a dry bucket; KESSIT DRILLING's line: its collar post and the pipe running east
    { id = "e4_well_ring_pyrite", piece = "desert.rock_flat_a", x = 100, y = 0, z = 190, f = 0, scale = 0.55, solid = false, when = OPEN }, -- townfit1: was 78,210
    { id = "e4_well_bucket_pyrite", piece = "pyrite.barrel", x = 90, y = 0, z = 194, f = 0, scale = 0.55, solid = false, when = OPEN }, -- townfit1: was 66,220
    { id = "e4_well_collar_pyrite", piece = "cipher_lab.pipe_post_a", x = 110, y = 0, z = 184, f = 0, scale = 0.9, when = OPEN }, -- townfit1: was 92,204
    { id = "e4_well_line_pyrite", piece = "pyrite.pipe_l", x = 112, y = 0, z = 200, f = 0, scale = 0.85, solid = false, when = OPEN }, -- townfit1: was 114,202 f90
  },
}