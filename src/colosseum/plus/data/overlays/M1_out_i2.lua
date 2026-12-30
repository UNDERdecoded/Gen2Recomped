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
local DRY = { all = { ASKED, { flag = "i2.restored", is = false }, { flag = "i2.done", is = false } } } -- sewer1: the dry spell
return {
  kind = "overlay",
  room = "M1_out",
  buildings = {
    -- legends r8 (coordinator / POLISH r7: the door front was in a walled-off pocket of the canal ring): mirrored on gym 4's
    -- polish7 fix across the plaza - narrowed 34 -> 26 and set toward the inner canal, so a walk runs past its outer side
    -- townfit3: off the ring road (it left 10-15 u of a 49-55 u way): the upper terrace's east side, the pump hall's
    -- opposite number, facing the camera (156,209 was tried: the canal wall hid it)
    { id = "i2_gate", style = "phenac", kit = "shell_hut", x = 104.8, y = 33, z = -165.4, f = 323, w = 24, d = 14, windows = 1, -- townfit3 -- cpcoll1: 6 u farther back / 10 deep was tried (15 u are left past its front): the canal wall then shows in the open doorway
      -- townfit4 (user: "the door is kind of cut off should be rotated a bit"; was 117,-164 facing 0, 18 deep): the terrace's canal
      -- wall runs slantwise and swallowed the front's right side. Now the back lies ALONG that wall (143 / 323 deg) and the whole
      -- front - door, frame, canopy, both lamps - looks out over the open paving
      sign = { w = 22, h = 6, y = 24 },
      door = { stepIn = true, at = 0, to = { room = "plus:i2_intake", entry = 1 }, when = ASKED, hole = 8 }, -- townfit4: hole (the wall behind must not cross the doorway)
      parts = {
        { piece = "lights.glass_lamp", x = -10, z = 9, f = 0 }, -- legends r8: inside the narrowed front -- townfit3: 24 x 18 now -- townfit4: 14 deep
        { piece = "lights.glass_lamp", x = 10, z = 9, f = 0, solid = false }, -- townfit4: not solid (the way in past the town house's corner) -- townfit3 (the pipe is gone: it stood in the way) -- townfit4
      } },
  },
  npcs = {
    { id = "i2_ilka_town", char = 118, x = -28, y = 0, z = 290, f = 0, talk = "i2.talk_ilka_town", name = "i2.ilka_name",
      when = { all = { OFFER, { any = { { flag = "i2.asked", is = false }, { flag = "i2.beat_sluice" } } } } } },
    -- sewer1 (user 2026-12-22): while the Waterworks are broken the city's water is gone (plus/sewer/PhenacDry) - two locals
    -- at the dry south fountain say so (gone once ILKA's refill scene has played)
    { id = "i2_dry_carrier", char = 16, x = -74, y = 0, z = 206, f = 90, talk = "i2.talk_dry_a", name = "i2.dry_a_name", when = DRY },
    { id = "i2_dry_kid", char = 48, x = 40, y = 0, z = 234, f = 200, talk = "i2.talk_dry_b", name = "i2.dry_b_name", when = DRY },
    { id = "sq14_pippa", char = 49, x = -46, y = 0, z = 320, f = 0, talk = "sq14.talk_pippa", name = "sq14.pippa_name",
      when = { all = { OFFER, ASKED } } },
  },
  -- (round 6 play: a village sign board in front of the door stood in Wes's way - the gatehouse carries its board on the
  -- facade instead, as the gym-4 hall does; the gate's line is said by the door's closed trigger below)
  obstacles = {},
  triggers = {
    -- the gatehouse door before ILKA asks: the closed line (on the door's own spot)
    { id = "i2_gate_closed", x = 97, y = 33, z = -155, w = 8, d = 8, -- townfit4: before the turned door (was 117,-149) -- townfit3: follows the gate's door (was 68,293)
 script = "i2.gate_closed", when = { all = { OFFER, { flag = "i2.asked", is = false } } } },
    -- SQ14: four coins where the plaza's water ran low
    { id = "sq14_coin1", x = -44, y = 0, z = 270, w = 14, d = 14, script = "sq14.coin1", when = { flag = "sq14.asked" } },
    { id = "sq14_coin2", x = 130, y = 0, z = 252, w = 14, d = 14, script = "sq14.coin2", when = { flag = "sq14.asked" } },
    { id = "sq14_coin3", x = 14, y = 0, z = 300, w = 14, d = 14, script = "sq14.coin3", when = { flag = "sq14.asked" } }, -- sewer2: was 8 u from I1's trail sign - A (touchtext1: coins are A-only) read the sign instead
    { id = "sq14_coin4", x = 56, y = 0, z = 318, w = 14, d = 14, script = "sq14.coin4", when = { flag = "sq14.asked" } },
  },
}
