-- COLOSSEUM+ LIGHT round 2: the RELIC STONE's sanctuary (disc room M3_shrine_1F, by reference) - chapter I4 "The First
-- Glow" (COLOSSEUM_PLUS.md 3.4 I4 / 9 #7 "Relic Hollow: behind the shrine"). Opens after the first purification at the
-- stone (+ flag light.first_purify, plus/light/LightField).
--   * SEFA, Agate's elder-archivist, on the dais east of the stone (the giver; she goes down to the Circle once the NATU
--     has chosen Wes, and comes back up when the chapter is done);
--   * THE WAY DOWN at the dais's north rim, behind the stone: a dark doorway (the building kit's open frame, Orre's
--     weathered timber) between two standing stones of the old shrine (the Hollow's own columns), lanterns at their feet,
--     a carved SLAB standing in it until Sefa has spoken (a gate that sinks: hm/HmObstacles), forest roots and moss.
--     (First try: Agate's ROOT ARCH piece over it - at the field camera it read as a huge brown rock over the dais; replaced.) The walk from the
--     stone to the doorway is clear (the dais itself).
local OFFER = { flag = "light.first_purify" }
local ASKED = { flag = "i4.asked" }
return {
  kind = "overlay",
  room = "M3_shrine_1F",
  npcs = {
    { id = "i4_sefa", char = 17, x = 26, y = 0, z = -6, f = 270, talk = "i4.talk_sefa", name = "i4.sefa_name",
      when = { all = { OFFER, { any = { { flag = "i4.natu", is = false }, { flag = "i4.done" } } } } } },
    -- LIO, SEFA's apprentice (SQ26 "Healing Herbs"), and ODA, the archive's other keeper (SQ28 "Archive Gaps"), on the
    -- dais's west side, off the walk to the stone
    { id = "sq26_lio", char = 48, x = -36, y = 0, z = 14, f = 90, talk = "sq26.talk_lio", name = "sq26.lio_name", when = OFFER },
    -- ELDER MAUDE (SQ24 "Elder's Tea") by the path's foot, looking up at the stone
    { id = "sq24_maude", char = 13, x = 16, y = 0, z = 30, f = 270, talk = "sq24.talk_maude", name = "sq24.maude_name", when = OFFER },
    { id = "sq28_oda", char = 15, x = -34, y = 0, z = -22, f = 90, talk = "sq28.talk_oda", name = "sq28.oda_name", when = OFFER },
  },
  doors = {
    { id = "i4_hollow_door", x = 0, y = 0, z = -47, r = 7, to = { room = "plus:i4_stair", entry = 1 }, when = ASKED },
  },
  triggers = {
    { id = "i4_gate_closed", x = 0, y = 0, z = -44, w = 9, d = 5, script = "i4.gate_closed", when = { all = { OFFER, { flag = "i4.asked", is = false } } } },
  },
  obstacles = {
    -- the carved slab in the doorway (sinks once SEFA has spoken)
    { id = "i4_slab", kind = "gate", piece = "desert.rock_ledge", scale = 0.9, x = 0, y = 0, z = -56, f = 0, w = 22, d = 6, look = "i4.gate_seen", when = ASKED },
  },
  props = {
    -- the dark doorway under the root arch, facing the stone (the field's camera)
    { id = "i4_door_frame", piece = "bk_north.door_frame", x = 0, y = 0, z = -60, f = 0, kit = { dw = 20, dh = 26, open = true } },
    -- two standing stones of the old shrine flank it (the Hollow's columns), a lantern at each foot
    { id = "i4_col_w", piece = "original3.ruin_column", x = -16, y = 0, z = -60, f = 0, scale = 1.5 },
    { id = "i4_col_e", piece = "original3.ruin_column", x = 16, y = 0, z = -60, f = 0, scale = 1.5 },
    { id = "i4_lamp_w", piece = "lights.barrel_lantern", x = -24, y = 0, z = -52, f = 0, solid = false },
    { id = "i4_lamp_e", piece = "lights.barrel_lantern", x = 24, y = 0, z = -52, f = 0, solid = false },
    { id = "i4_roots_w", piece = "relic_forest.root_curl", x = -18, y = 0, z = -58, f = 0, scale = 0.6 },
    { id = "i4_roots_e", piece = "relic_forest.root_snake", x = 20, y = 0, z = -60, f = 0, scale = 0.5 },
    { id = "i4_moss", piece = "relic_forest.rock_moss_b", x = -22, y = 0, z = -52, f = 0, scale = 0.6 },
  },
}
