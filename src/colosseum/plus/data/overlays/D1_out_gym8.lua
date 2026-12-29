-- COLOSSEUM+ round 11: the Cipher Lab's mesa (disc room D1_out, by reference) - GYM 8's EXTERIOR and the HM08 quest.
--   * the HIGHMESA WIND ARENA (gym 8, DRAGON; COLOSSEUM_PLUS.md 16.2 / 16.16): the Three Elders of the Wind took the
--     open mesa below the empty lab after Cipher's fall. A kit building (the Realgam building kit by reference) on the
--     desert south-west of the lab's fence, placed by the collision-fit pass with the user's rules (kit
--     plus11/app/fit11.lua, out/fit2c_g8.png: clean floor, no NPC / door / approach hidden or blocked, nothing cut off);
--     lit entrance to the fixed camera; the door leads to plus:gym8_arena (entry 1). (16.2 placed gym 8 on a new
--     "Highmesa" plateau that does not exist yet; Realgam's own plaza has no free floor - decision for the user.)
--   * SABLE, the seer (a disc character by reference, D-G7), gives HM08 "Wings over Orre".
local GYM_OPEN = { any = { { all = { { credits = true }, { badges = 7 } } }, { flag = "hm.circuit_open" } } }
return {
  kind = "overlay",
  room = "D1_out",
  buildings = {
    { id = "gym8", style = "realgam", kit = "shell_hall", wing = false, x = -128, y = 0, z = 200, f = 0, w = 44, d = 28, floors = 2, windows = 2,
      sign = { w = 30, h = 8, y = 34 },
      door = { stepIn = true, at = 0, to = { room = "plus:gym8_arena", entry = 1 }, when = GYM_OPEN },
      parts = {
        { piece = "original.gym_sign", x = -24, z = 24, f = 0 }, -- cpdoor1: clear of the doorway (was -18; the lamps were at its jambs, -10 / 10)
        { piece = "original2.gym_emblem", x = 0, y = 50, z = 14.6, f = 0 },
        { piece = "lights.street_lamp", x = -13, z = 20, f = 0 },
        { piece = "lights.street_lamp", x = 13, z = 20, f = 0 },
        { piece = "original.badge_plinth", x = 18, z = 24, f = 0 },
      } },
  },
  npcs = {
    { id = "sable", char = 50, x = -90, y = 0, z = 236, f = 270, talk = "hm_fly.talk_sable", name = "hm_fly.sable_name", when = { credits = true } },
  },
}
