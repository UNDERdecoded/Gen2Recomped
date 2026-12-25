-- COLOSSEUM+ UMBRAL round 1: the Cipher Lab's mesa (disc room D1_out, by reference) - chapter E17 "The Umbral Works"
-- (COLOSSEUM_PLUS.md 3.5 E17 / 9 #37 / 21). Opens after the credits once E2 is done (+ flag e2.done; a gate, read only).
--   * THE WATER BOARD PUMP HOUSE east of the lab's gate, outside the fence (the open desert apron the arrival camera sweeps
--     past as Wes walks in from the world map): an Under-kit warehouse shell (bk_under by reference: dark riveted panels,
--     the Under's own door panel) facing the camera, its door the FREIGHT LIFT down into plus:e17_intake once TAMSIN has
--     asked; the remnant's disguise: a WATER BOARD sign, pipes running into the sand, vent stacks, a red work light. A
--     real, visible entrance - never a lone door. (gym 8 and SABLE stand west of the gate; nothing of theirs moves.)
--   * TAMSIN ROE (new; the disc's lab-analyst character row by reference) by the door.
local OFFER = { all = { { credits = true }, { flag = "e2.done" } } }
local ASKED = { flag = "e17.asked" }
-- umbral3: after the chapter - TAMSIN's three faces (one spot, one at a time): the chapter's giver until DONE; then SQ61's
-- (while some of her torn pages have been found and not burned); then SQ63's ask (until she leaves for Agate's stone)
local DONE = { flag = "e17.done" }
local PAGES = { any = { { flag = "sq61.page1" }, { flag = "sq61.page2" }, { flag = "sq61.page3" } } }
local LIT = { flag = "e17.takeover3" }
return {
  kind = "overlay",
  room = "D1_out",
  buildings = {
    { id = "e17_headhouse", style = "under", kit = "shell_warehouse", x = 150, y = 0, z = 194, f = 0, w = 54, d = 32, windows = 1,
      sign = { w = 30, h = 7, y = 30 },
      door = { stepIn = true, at = 0, to = { room = "plus:e17_intake", entry = 1 }, when = ASKED },
      parts = {
        { piece = "lights.red_light_bar", x = 0, y = 34, z = 15.6, f = 0 },
        { piece = "lights.wall_sconce", x = -14, y = 22, z = 15.6, f = 0 },
        { piece = "lights.wall_sconce", x = 14, y = 22, z = 15.6, f = 0 },
      } },
  },
  npcs = {
    { id = "e17_tamsin", char = 31, x = 122, y = 0, z = 230, f = 20, talk = "e17.talk_tamsin", name = "e17.tamsin_name", when = { all = { OFFER, { flag = "e17.done", is = false } } } },
    -- umbral3: TAMSIN after the Works (SQ61's pages, then SQ63's ask) and SQ62's three owners
    { id = "sq61_tamsin", char = 31, x = 122, y = 0, z = 230, f = 20, talk = "sq61.talk_tamsin", name = "e17.tamsin_name",
      when = { all = { DONE, PAGES, { flag = "sq61.done", is = false } } } },
    { id = "sq63_tamsin", char = 31, x = 122, y = 0, z = 230, f = 20, talk = "sq63.talk_tamsin", name = "e17.tamsin_name",
      when = { all = { DONE, { any = { { flag = "sq61.done" }, { all = { { flag = "sq61.page1", is = false }, { flag = "sq61.page2", is = false }, { flag = "sq61.page3", is = false } } } } },
        { flag = "sq63.asked", is = false } } } },
    { id = "sq62_florist", char = 25, x = 96, y = 0, z = 250, f = 90, talk = "sq62.talk_florist", name = "sq62.florist_name", when = { all = { DONE, { flag = "sq62.florist", is = false } } } },
    { id = "sq62_miner", char = 43, x = 186, y = 0, z = 256, f = 270, talk = "sq62.talk_miner", name = "sq62.miner_name", when = { all = { DONE, { flag = "sq62.miner", is = false } } } },
    -- town1: 214,236 -> 200,245: no floor under the old spot (off the walkable map; spawn-guard scan, 2026-12-23)
    { id = "sq62_weaver", char = 13, x = 200, y = 0, z = 245, f = 270, talk = "sq62.talk_weaver", name = "sq62.weaver_name", when = { all = { DONE, { flag = "sq62.weaver", is = false } } } },
  },
  obstacles = {
    { id = "e17_board_sign", kind = "sign", x = 184, y = 0, z = 232, f = 340, look = "e17.where", piece = "original3.signpost_old" },
  },
  triggers = {
    -- the pump-house door before TAMSIN asks: the closed line (on the door's own spot)
    { id = "e17_gate_closed", x = 150, y = 0, z = 214, w = 8, d = 8, script = "e17.gate_closed", when = { all = { OFFER, { flag = "e17.asked", is = false } } } },
  },
  props = {
    -- the remnant's disguise: the WATER BOARD's intake pipes into the sand, vent stacks, the pump skid, crates
    { id = "e17_pipe_w", piece = "under.pipe_bent", x = 114, y = 0, z = 198, f = 90, solid = false },
    { id = "e17_pipe_e", piece = "under.pipe_bent", x = 186, y = 0, z = 198, f = 270, solid = false },
    { id = "e17_vent_a", piece = "under.vent_pipe", x = 134, y = 30, z = 186, f = 0, solid = false },
    { id = "e17_vent_b", piece = "under.vent_pipe", x = 166, y = 30, z = 186, f = 0, solid = false },
    { id = "e17_skid", piece = "cipher_lab.generator", x = 196, y = 0, z = 206, f = 270, scale = 0.6 },
    { id = "e17_drums", piece = "under.barrels_pair", x = 106, y = 0, z = 214, f = 0 },
    { id = "e17_crates", piece = "cipher_lab.metal_crates", x = 196, y = 0, z = 174, f = 0, scale = 0.7 },
    { id = "e17_post_w", piece = "cipher_lab.pipe_post_a", x = 130, y = 0, z = 222, f = 0 },
    { id = "e17_post_e", piece = "cipher_lab.pipe_post_a", x = 170, y = 0, z = 222, f = 0 },
    -- umbral3: once the whole Works are taken over, the pump house burns warm gold: lamps by the door and on the vent stacks
    { id = "e17_gold_w", piece = "lights.glass_lamp", x = 128, y = 0, z = 216, f = 0, solid = false, when = LIT },
    { id = "e17_gold_e", piece = "lights.glass_lamp", x = 172, y = 0, z = 216, f = 0, solid = false, when = LIT },
    { id = "e17_gold_va", piece = "lights.barrel_lantern", x = 134, y = 30, z = 192, f = 0, solid = false, when = LIT },
    { id = "e17_gold_vb", piece = "lights.barrel_lantern", x = 166, y = 30, z = 192, f = 0, solid = false, when = LIT },
  },
}
