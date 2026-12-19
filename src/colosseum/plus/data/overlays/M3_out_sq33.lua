-- COLOSSEUM+ LEGENDS round 9: Agate Village (disc room M3_out, by reference) - SQ33 "Valley Mail" (chapter I5): MARGIT, an
-- old trail friend of OLD TOBIN's, by the village's west houses (a disc character row by reference). She is there from
-- the chapter on; the letter only once TOBIN gives it.
return {
  kind = "overlay",
  room = "M3_out",
  npcs = {
    { id = "sq33_margit", char = 14, x = -122, y = 0, z = 150, f = 0, talk = "sq33.talk_margit", name = "sq33.margit_name", when = { flag = "i5.asked" } },
  },
}
