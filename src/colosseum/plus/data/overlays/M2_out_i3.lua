-- COLOSSEUM+ LEGENDS round 7: Pyrite Town (disc room M2_out, by reference) - chapter I3 "Rustgate" (COLOSSEUM_PLUS.md
-- 3.4 I3 / 4 / 9 #5). Opens once Pyrite's Colosseum is won (disc flag 1033, READ ONLY, as a gate).
--   * THE RUSTGATE MINE HEAD cut into the south canyon's west wall (the first thing in the fixed camera's view as Wes walks
--     in from the world map).
--     LEGENDS round 8 (coordinator's critique of round 7: "the mine head reads mostly as a building from the default
--     camera and the way in isn't obvious"): the way in is now THE ADIT MOUTH itself - a dark tunnel mouth in the canyon
--     wall framed by a TIMBER SET (the building kit's timber arch and an open, dark door frame: style "north" = Orre's own
--     weathered timber by reference), buried in the disc's desert rock (ledges and boulders either side, spoil at its
--     foot); the ORE-CART LINE runs out of the dark across the canyon floor (a GymMech14 cart on its own rails, braked:
--     a look, never a ride), the mine's name lit on the timber band, a neon arrow (the Under's, by reference) and two
--     lanterns on the rock, a signpost beside it. The round-7 LAMP HOUSE stands back south of the mouth as the miners'
--     shed (no door now) under the old shaft's HEADFRAME. The walk from the canyon to the mouth is clear.
--   * WHIT (DUKING's runner; the main quest), MARA QUILL (SQ23), ASSAYER DELL (SQ19) by the mine head.
local OFFER = { discFlag = 1033 }
local ASKED = { flag = "i3.asked" }
return {
  kind = "overlay",
  room = "M2_out",
  buildings = {
    -- the LAMP HOUSE (the Pyrite building kit, bk_pyrite, by reference): the miners' shed south of the mouth, no door
    { id = "i3_minehead", style = "pyrite", kit = "shell_hut", x = -14, y = 0, z = 292, f = 80, w = 24, d = 18, windows = 1,
      sign = { w = 18, h = 5, y = 20 },
      parts = {
        { piece = "lights.barrel_lantern", x = -9, z = 10, f = 0 },
        { piece = "bk_pyrite.pipe", x = 11, z = -2, f = 0 },
      } },
  },
  npcs = {
    { id = "i3_whit", char = 41, x = 18, y = 0, z = 224, f = 250, talk = "i3.talk_whit", name = "i3.whit_name", when = OFFER },
    { id = "sq23_mara", char = 16, x = 22, y = 0, z = 206, f = 200, talk = "sq23.talk_mara", name = "sq23.mara_name", when = { all = { OFFER, ASKED } } },
    { id = "sq17_jeb", char = 12, x = 40, y = 0, z = 200, f = 220, talk = "sq17.talk_jeb", name = "sq17.jeb_name", when = { flag = "i3.done" } }, -- legends22: SQ17 "Miner's Lament"; legends29: (-10, 204) -> east of MARA, clear of the mouth's rocks (the tall rock pair filled the camera at his old spot)
    { id = "sq19_dell", char = 29, x = 84, y = 0, z = 192, f = 200, talk = "sq19.talk_dell", name = "sq19.dell_name", when = { all = { OFFER, ASKED } } },
  },
  doors = {
    -- legends r8: THE ADIT MOUTH - walking into the dark mouth leads down into plus:i3_adit once WHIT has asked
    { id = "i3_adit_mouth", x = 2, y = 0, z = 238, r = 8, to = { room = "plus:i3_adit", entry = 1 }, when = { any = { ASKED, { flag = "i8.asked" } } } }, -- legends13: I8 goes down the mine too (its bulkhead in the adit)
  },
  obstacles = {
    { id = "i3_minehead_sign", kind = "sign", x = 12, y = 0, z = 212, f = 60, look = "i3.minehead_sign", piece = "original3.signpost_old" },
    -- legends r8: the ORE-CART LINE out of the mouth - a GymMech14 cart on its own rails, braked (its `power` never holds:
    -- A only reads the look / dead line); the rails show the way in
    { id = "i3_head_cart", kind = "rider", ride = "cart", x = 44, y = 0, z = 238,
      path = { { 44, 0, 238 }, { 20, 0, 238 }, { -8, 0, 238 } }, power = { flag = "i3.head_cart_free" },
      look = "i3.headcart_look", dead = "i3.headcart_dead" },
  },
  triggers = {
    -- the adit mouth before WHIT asks: the closed line (on the mouth's own spot)
    { id = "i3_gate_closed", x = 6, y = 0, z = 238, w = 6, d = 10, script = "i3.gate_closed", when = { all = { OFFER, { flag = "i3.asked", is = false }, { flag = "i8.asked", is = false } } } },
    -- SQ21: back at WHIT with BRASK's ledger
    { id = "sq21_hand_in", x = 18, y = 0, z = 224, w = 16, d = 16, script = "sq21.hand_in", when = { all = { { flag = "sq21.ledger" }, { flag = "sq21.done", is = false } } } },
  },
  props = {
    -- legends r8: THE ADIT MOUTH: a dark open door frame against the canyon wall inside a timber set (arch: two posts, a
    -- cap beam, the mine's name on its band) - Orre's weathered timber by reference (building kit style "north")
    { id = "i3_mouth", piece = "bk_north.door_frame", x = -11, y = 0, z = 238, f = 90, kit = { dw = 26, dh = 30, open = true } },
    { id = "i3_timber", piece = "bk_north.arch", x = -8, y = 0, z = 238, f = 90, kit = { w = 30, h = 32, s = 7 } },
    -- the rock it is cut into: tall rocks and boulders either side, a slab over the cap, spoil at its foot (look run 2: the
    -- desert ledges arched over the mouth and hid it - replaced)
    { id = "i3_rock_n", piece = "desert.rock_pair_tall", x = -16, y = 0, z = 210, f = 90, scale = 0.42 },
    { id = "i3_rock_s", piece = "desert.rock_cluster", x = -16, y = 0, z = 268, f = 270, scale = 0.7 },
    { id = "i3_boulder_n", piece = "desert.boulder_b", x = -6, y = 0, z = 218, f = 30, scale = 0.6 },
    { id = "i3_boulder_s", piece = "desert.boulder_j", x = -6, y = 0, z = 258, f = 200, scale = 0.7 },
    { id = "i3_cap_rock", piece = "desert.rock_flat_b", x = -16, y = 40, z = 238, f = 0, scale = 1.2, solid = false },
    { id = "i3_spoil", piece = "desert.rock_shards", x = 14, y = 0, z = 262, f = 0, scale = 0.6, solid = false },
    -- the lit sign: the Under's neon arrow on the rock beside the mouth, lanterns either side
    { id = "i3_neon", piece = "signage.neon_arrow", x = -8, y = 22, z = 214, f = 90, scale = 0.4, solid = false },
    { id = "i3_lamp_n", piece = "lights.barrel_lantern", x = 4, y = 0, z = 222, f = 90, solid = false },
    { id = "i3_lamp_s", piece = "lights.barrel_lantern", x = 4, y = 0, z = 254, f = 90, solid = false },
    -- the old shaft's HEADFRAME over the lamp house (the Under's girder tower by reference) with a wagon wheel for its sheave
    { id = "i3_headframe", piece = "under.girder_tower", x = -28, y = 0, z = 300, f = 80, scale = 0.45, solid = false },
    { id = "i3_sheave", piece = "outskirt.wagon_wheel", x = -28, y = 45, z = 300, f = 80, scale = 0.9, solid = false },
    -- the tipple's crates and barrels by the shed (clear of the walk to the mouth)
    { id = "i3_crates", piece = "pyrite.crate_stack_barrel", x = 2, y = 0, z = 312, f = 80, scale = 0.6 },
    { id = "i3_wheel", piece = "outskirt.crate_wheel", x = 30, y = 0, z = 300, f = 80, scale = 0.4 },
  },
}
