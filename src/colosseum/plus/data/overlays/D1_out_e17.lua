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
    -- townfit5: 150,194 -> 131,130 (54 x 32 -> 30 x 26): the whole group stood on and past the ways out (planes at x 150 / z 210: walking
    -- there opened the world map). Now along the fence's east side, still outside it and east of the gate, nothing of the disc's behind it
    { id = "e17_headhouse", style = "under", kit = "shell_warehouse", x = 131, y = 0, z = 130, f = 0, w = 30, d = 26, windows = 1,
      sign = { w = 22, h = 6, y = 30 },
      door = { stepIn = true, at = 0, to = { room = "plus:e17_intake", entry = 1 }, when = ASKED },
      parts = {
        { piece = "lights.red_light_bar", x = 0, y = 34, z = 12.6, f = 0 },
        -- townfit6: the two wall sconces are gone (5 draws each in the gate's view, 6 u from the red light bar that lights the same door)
      } },
  },
  npcs = {
    { id = "e17_tamsin", char = 31, x = 102, y = 0, z = 180, f = 30, talk = "e17.talk_tamsin", name = "e17.tamsin_name", when = { all = { OFFER, { flag = "e17.done", is = false } } } },
    -- umbral3: TAMSIN after the Works (SQ61's pages, then SQ63's ask) and SQ62's three owners
    { id = "sq61_tamsin", char = 31, x = 102, y = 0, z = 180, f = 30, talk = "sq61.talk_tamsin", name = "e17.tamsin_name",
      when = { all = { DONE, PAGES, { flag = "sq61.done", is = false } } } },
    { id = "sq63_tamsin", char = 31, x = 102, y = 0, z = 180, f = 30, talk = "sq63.talk_tamsin", name = "e17.tamsin_name",
      when = { all = { DONE, { any = { { flag = "sq61.done" }, { all = { { flag = "sq61.page1", is = false }, { flag = "sq61.page2", is = false }, { flag = "sq61.page3", is = false } } } } },
        { flag = "sq63.asked", is = false } } } },
    { id = "sq62_florist", char = 25, x = -8, y = 0, z = 174, f = 20, talk = "sq62.talk_florist", name = "sq62.florist_name", when = { all = { DONE, { flag = "sq62.florist", is = false } } } },
    { id = "sq62_miner", char = 43, x = 12, y = 0, z = 174, f = 340, talk = "sq62.talk_miner", name = "sq62.miner_name", when = { all = { DONE, { flag = "sq62.miner", is = false } } } },
    -- townfit5: (was 200,245, past the way out) west of the gate, by the fence
    { id = "sq62_weaver", char = 13, x = -104, y = 0, z = 174, f = 40, talk = "sq62.talk_weaver", name = "sq62.weaver_name", when = { all = { DONE, { flag = "sq62.weaver", is = false } } } },
  },
  obstacles = {
    { id = "e17_board_sign", kind = "sign", x = 118, y = 0, z = 178, f = 340, look = "e17.where", piece = "original3.signpost_old" },
  },
  triggers = {
    -- the pump-house door before TAMSIN asks: the closed line (on the door's own spot)
    { id = "e17_gate_closed", x = 131, y = 0, z = 147, w = 8, d = 8, script = "e17.gate_closed", when = { all = { OFFER, { flag = "e17.asked", is = false } } } },
  },
  props = {
    -- the remnant's disguise: the WATER BOARD's intake pipes into the sand, vent stacks, the pump skid, crates
    { id = "e17_pipe_w", piece = "under.pipe_bent", x = 113, y = 0, z = 122, f = 90, solid = false }, -- townfit5: all with the pump house; skid, drums and crates line the desert side
    { id = "e17_pipe_e", piece = "under.pipe_bent", x = 149, y = 0, z = 122, f = 270, solid = false },
    { id = "e17_vent_a", piece = "under.vent_pipe", x = 123, y = 30, z = 122, f = 0, solid = false },
    { id = "e17_vent_b", piece = "under.vent_pipe", x = 139, y = 30, z = 122, f = 0, solid = false },
    { id = "e17_skid", piece = "cipher_lab.generator", x = 150, y = 0, z = 178, f = 270, scale = 0.4 },
    { id = "e17_drums", piece = "under.barrels_pair", x = 149, y = 0, z = 194, f = 90 },
    { id = "e17_crates", piece = "cipher_lab.metal_crates", x = 151, y = 0, z = 160, f = 90, scale = 0.45 },
    { id = "e17_post_w", piece = "cipher_lab.pipe_post_a", x = 117, y = 0, z = 146, f = 0 },
    { id = "e17_post_e", piece = "cipher_lab.pipe_post_a", x = 145, y = 0, z = 146, f = 0 },
    -- umbral3: once the whole Works are taken over, the pump house burns warm gold: lamps by the door and on the vent stacks
    { id = "e17_gold_w", piece = "lights.glass_lamp", x = 119, y = 0, z = 150, f = 0, solid = false, when = LIT },
    { id = "e17_gold_e", piece = "lights.glass_lamp", x = 143, y = 0, z = 150, f = 0, solid = false, when = LIT },
    { id = "e17_gold_va", piece = "lights.barrel_lantern", x = 123, y = 30, z = 130, f = 0, solid = false, when = LIT },
    { id = "e17_gold_vb", piece = "lights.barrel_lantern", x = 139, y = 30, z = 130, f = 0, solid = false, when = LIT },
  },
}
