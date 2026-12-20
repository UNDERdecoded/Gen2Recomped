-- COLOSSEUM+ RAYQUAZA round 2: the Cipher Lab's mesa (disc room D1_out, by reference) - chapter E6 HIGHMESA "The Elders'
-- Trials" (COLOSSEUM_PLUS.md 3.5 E6, 31.6). Opens with E6's gate (read only): the credits, KYOGRE snagged, the SKY CHART's lead.
--   * ELDER ORWIN by the HIGHMESA TRAIL's mouth (the spot LQ09's key quest uses once E6 is done - overlays/D1_out_lq09 shows
--     its own ORWIN from then on: the two never stand together);
--   * THE NOMADS' WAY: a second gap in the lab fence's west run, SOUTH of the HIGHMESA TRAIL's arch (the probe's fence line
--     x ~ -190, z 60 .. 154; the probe (kit rayquaza2 out/run_probe_way) found a solid box x -168..-144, z 42..90 east of it:
--     the way is the corridor between them, entered from the north at z ~ 100); a cairn, wind-pennant poles and the nomads' sign mark it; the way climbs west out of the room
--     (door e6_way -> plus:e6_camp). It opens once ORWIN has asked.
local OFFER = { all = { { credits = true }, { flag = "lq05.snagged" }, { flag = "choir.lead_lq09" } } }
local SHOWN = { any = { OFFER, { flag = "e6.asked" } } }
return {
  kind = "overlay",
  room = "D1_out",
  npcs = {
    { id = "e6_orwin", char = 14, x = -138, y = 0, z = 148, f = 270, talk = "e6.talk_orwin", name = "e6.orwin_name",
      when = { all = { SHOWN, { flag = "e6.done", is = false } } } },
  },
  doors = {
    { id = "e6_way", x = -182, y = 0, z = 66, r = 8, to = { room = "plus:e6_camp", entry = 1 }, when = { flag = "e6.asked" } },
  },
  obstacles = {
    { id = "e6_way_sign", kind = "sign", x = -166, y = 0, z = 102, f = 270, look = "e6.way_sign", piece = "original3.signpost_old", when = SHOWN },
  },
  props = {
    { id = "e6_way_cairn", piece = "desert.rock_stack", x = -178, y = 0, z = 46, f = 40, scale = 0.5, solid = false, when = SHOWN },
    { id = "e6_way_pole_n", piece = "cipher_lab.pipe_post_b", x = -182, y = 0, z = 86, f = 0, scale = 1.2, solid = false, when = SHOWN },
    { id = "e6_way_pole_s", piece = "cipher_lab.pipe_post_b", x = -182, y = 0, z = 62, f = 0, scale = 1.2, solid = false, when = SHOWN },
    { id = "e6_way_rock", piece = "desert.rock_pair_low", x = -198, y = 0, z = 44, f = 90, scale = 0.8, when = SHOWN },
    { id = "e6_way_lamp", piece = "lights.barrel_lantern", x = -192, y = 0, z = 54, f = 0, solid = false, when = SHOWN },
  },
}
