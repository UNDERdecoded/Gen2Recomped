-- COLOSSEUM+ LEGENDS round 6: Phenac City (disc room M1_out, by reference) - chapter I2 "The Old Waterworks"
-- (COLOSSEUM_PLUS.md 3 / 4 / 9 #4). Opens once Phenac's stadium is won (disc flag 1015) and the mayor's scene has played
-- (2468) - both READ ONLY, as gates; the chapter never touches the mayor's story.
--   * THE WATERWORKS GATEHOUSE on the south plaza's east pocket (the Phenac building kit, bk_phenac, by reference): the
--     mirror of the gym-4 pump hall on the west pocket, turned to the camera; its door (the city's own door panel) leads
--     down to plus:i2_intake once ILKA has asked Wes to help;
--   * ILKA, the Waterworks engineer (gym 4's leader later in the story; the same disc character row as there) at the
--     south plaza (west of the walk, clear of the palms - round 6 play: under the east palm the camera lost her) while the pressure drops, and again when the work is done;
--   * PIPPA (side quest SQ14 "Fountain Coins") and her four coins in the plaza's dry spots.
local OFFER = { all = { { discFlag = 1015 }, { discFlag = 2468 } } }
local ASKED = { flag = "i2.asked" }
return {
  kind = "overlay",
  room = "M1_out",
  buildings = {
    -- legends r8 (coordinator / POLISH r7: the door front was in a walled-off pocket of the canal ring): mirrored on gym 4's
    -- polish7 fix across the plaza - narrowed 34 -> 26 and set toward the inner canal, so a walk runs past its outer side
    { id = "i2_gate", style = "phenac", kit = "shell_hut", x = 76.8, y = 0, z = 277, f = 330, w = 26, d = 24, windows = 1,
      sign = { w = 22, h = 6, y = 24 },
      door = { at = 0, to = { room = "plus:i2_intake", entry = 1 }, when = ASKED },
      parts = {
        { piece = "lights.glass_lamp", x = -11, z = 13, f = 0 }, -- legends r8: inside the narrowed front
        { piece = "lights.glass_lamp", x = 11, z = 13, f = 0 },
        { piece = "bk_phenac.pipe", x = 11, z = 0, f = 0 },
      } },
  },
  npcs = {
    { id = "i2_ilka_town", char = 118, x = -28, y = 0, z = 290, f = 0, talk = "i2.talk_ilka_town", name = "i2.ilka_name",
      when = { all = { OFFER, { any = { { flag = "i2.asked", is = false }, { flag = "i2.beat_sluice" } } } } } },
    { id = "sq14_pippa", char = 49, x = -46, y = 0, z = 320, f = 0, talk = "sq14.talk_pippa", name = "sq14.pippa_name",
      when = { all = { OFFER, ASKED } } },
  },
  -- (round 6 play: a village sign board in front of the door stood in Wes's way - the gatehouse carries its board on the
  -- facade instead, as the gym-4 hall does; the gate's line is said by the door's closed trigger below)
  obstacles = {},
  triggers = {
    -- the gatehouse door before ILKA asks: the closed line (on the door's own spot)
    { id = "i2_gate_closed", x = 68, y = 0, z = 293, w = 8, d = 8, script = "i2.gate_closed", when = { all = { OFFER, { flag = "i2.asked", is = false } } } },
    -- SQ14: four coins where the plaza's water ran low
    { id = "sq14_coin1", x = -44, y = 0, z = 270, w = 14, d = 14, script = "sq14.coin1", when = { flag = "sq14.asked" } },
    { id = "sq14_coin2", x = 130, y = 0, z = 252, w = 14, d = 14, script = "sq14.coin2", when = { flag = "sq14.asked" } },
    { id = "sq14_coin3", x = -6, y = 0, z = 312, w = 14, d = 14, script = "sq14.coin3", when = { flag = "sq14.asked" } },
    { id = "sq14_coin4", x = 56, y = 0, z = 318, w = 14, d = 14, script = "sq14.coin4", when = { flag = "sq14.asked" } },
  },
}
