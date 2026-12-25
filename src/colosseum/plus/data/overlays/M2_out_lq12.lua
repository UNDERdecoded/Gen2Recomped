-- COLOSSEUM+ REGISTEEL round 1: Pyrite Town (disc room M2_out, by reference) - LQ12 "The Deep Lab"'s way down (COLOSSEUM_PLUS.md
-- 8 keys, 28). Opens after the credits + E2 done + 3 badges (lq12k's gate; read only).
--   * THE OLD SHAFT on the south canyon's EAST wall, across from RUSTGATE's mine head (north of the canyon's town line): the shaft BRASK rode up out of the mine
--     (I3). A tall HEADFRAME (the Under's girder tower, by reference) over a CAGE LIFT in a riveted collar, its winding bell,
--     the cable running up over a sheave (a wagon wheel) and across to the WINDING HOUSE (the Pyrite building kit's shed,
--     by reference) against the wall north of it; a work lamp, crates, a signpost.
--   * INSPECTOR ODELL (the key quest's giver); the WINDING HOUSE's dead winch (TYPE PUZZLE `generator`: ELECTRIC); WINCHMAN
--     DRAY (sight, once the winch turns); the cage's gate (padlocked until the WINDING KEY; LegendKeys ANDs its HAVE in).
local OFFER = { all = { { credits = true }, { flag = "e2.done" }, { badges = 3 } } }
local NOT_DONE = { flag = "lq12.done", is = false }
return {
  kind = "overlay",
  room = "M2_out",
  buildings = {
    -- the WINDING HOUSE: a small Pyrite shed against the east wall north of the headframe (no way in: the winch motor stands
    -- in front of it)
    { id = "lq12_winding", style = "pyrite", kit = "shell_hut", x = 86, y = 0, z = 222, f = 270, w = 22, d = 16, windows = 1,
      sign = { w = 16, h = 5, y = 18 },
      parts = {
        { piece = "lights.barrel_lantern", x = -9, z = 9, f = 0 },
        { piece = "bk_pyrite.pipe", x = 9, z = -2, f = 0 },
      } },
  },
  npcs = {
    -- townfit1: ODELL 40,276 -> 54,250 (he stood on the world-map arrival's camera line, beside Wes's arrival spot)
    { id = "lq12_odell", char = 16, x = 54, y = 0, z = 250, f = 90, talk = "lq12k.talk_odell", name = "lq12k.odell_name", when = { all = { OFFER, NOT_DONE } } },
    { id = "lq12_dray", char = 41, x = 68, y = 0, z = 246, f = 270, trainer = "lq12k.dray", sight = 56, name = "lq12k.dray_name",
      when = { all = { { flag = "lq12k.powered" }, { flag = "lq12k.key", is = false } } } },
  },
  doors = {
    -- THE CAGE LIFT down to the DEEP LAB's upper floor (shut until the WINDING KEY; LegendKeys ANDs the HAVE in)
    { id = "lq12_cage", x = 72, y = 0, z = 264, r = 8, to = { room = "plus:lq12_upper", entry = 1 }, when = { flag = "lq12k.key" } },
  },
  obstacles = {
    -- the WINDING HOUSE's dead winch: ELECTRIC starts it (the ORRE RANGERS' loan otherwise - no soft-lock)
    { id = "lq12_winch", kind = "type", thing = "generator", x = 68, y = 0, z = 222, f = 270,
      flag = "lq12k.powered", look = "lq12k.winch_look", hint = "lq12k.winch_hint", solvedLine = "lq12k.winch_done", doneLook = "lq12k.winch_after",
      when = OFFER },
    { id = "lq12_shaft_sign", kind = "sign", x = 58, y = 0, z = 284, f = 270, look = "lq12k.cage_shut", piece = "original3.signpost_old", when = OFFER },
  },
  triggers = {
    -- the cage's gate before the key: shut / locked / the key handed over
    { id = "lq12_cage_at", x = 62, y = 0, z = 264, w = 8, d = 18, script = "lq12k.cage", when = { flag = "lq12k.key", is = false } },
  },
  props = {
    -- THE HEADFRAME over the cage: the Under's girder tower, the sheave on top, the cage in a riveted collar
    { id = "lq12_headframe", piece = "under.girder_tower", x = 90, y = 0, z = 264, f = 270, scale = 0.62, solid = false },
    { id = "lq12_sheave", piece = "outskirt.wagon_wheel", x = 90, y = 60, z = 264, f = 0, scale = 1.1, solid = false },
    { id = "lq12_collar", piece = "cipher_lab.floor_clamp", x = 76, y = 0, z = 264, f = 0, solid = false, scale = 1.4 },
    { id = "lq12_cage_frame", piece = "under.lamp_platform_small", x = 90, y = 0, z = 264, f = 270, solid = false, scale = 0.7 },
    { id = "lq12_bell", piece = "lights.red_light_bar", x = 80, y = 30, z = 252, f = 270, solid = false },
    { id = "lq12_post", piece = "cipher_lab.pipe_post_b", x = 74, y = 0, z = 278, f = 270 },
    -- townfit1: the lamp, crates and drums back against the east wall (72,288 / 72,300 / 56,300 filled the arrival camera's foreground)
    { id = "lq12_lamp", piece = "lights.barrel_lantern", x = 84, y = 0, z = 286, f = 0, solid = false },
    { id = "lq12_crates", piece = "pyrite.crate_stack_barrel", x = 88, y = 0, z = 304, f = 270, scale = 0.55 },
    { id = "lq12_drum", piece = "under.barrels_pair", x = 76, y = 0, z = 300, f = 0, scale = 0.7, solid = false },
  },
}
