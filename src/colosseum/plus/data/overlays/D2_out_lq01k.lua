-- COLOSSEUM+ LEGENDS round 5: the KEY QUEST "A Pass in the Ice" on Mt. Battle's west lawn (disc room D2_out, by reference):
-- RANGER CALLA beside the old trail's chained gate (the gate itself is LQ01's: overlays/D2_out_lq01.lua), the WEATHER UNIT
-- COURIER on the lawn (a sight battle) guarding his frozen COLD CASE (a TYPE PUZZLE `ice_wall`,
-- FIRE; the ORRE RANGERS lend a FIRE type when nobody can).
local GATE = { all = { { discFlag = 2678 }, { badges = 2 } } }
return {
  kind = "overlay",
  room = "D2_out",
  npcs = {
    { id = "lq01k_calla", char = 12, x = -58, y = 0, z = 12, f = 60, -- townfit5: with the gate
 talk = "lq01k.talk_calla", name = "lq01k.calla_name",
      when = GATE },
    { id = "lq01k_courier", char = 30, x = -20, y = 0, z = 26, f = 0, trainer = "lq01k.courier", sight = 50, name = "lq01k.courier_name",
      when = { all = { GATE, { flag = "lq01k.asked" }, { flag = "lq01k.case", is = false } } } }, -- (once CALLA has asked: he does not jump Wes on the way to her)
  },
  -- the case itself once thawed: the disc's weathered crate (by reference) left open in the puddle
  props = {
    { id = "lq01k_case_open", piece = "outskirt.crate_weathered_a", x = -48, y = 0, z = 24, f = 20, scale = 0.2, when = { flag = "lq01k.case" } },
  },
  obstacles = {
    -- (present from the start, beside the courier who guards it: obstacles are built on entering the room)
    { id = "lq01k_case", kind = "type", thing = "ice_wall", x = -48, y = 0, z = 24, f = 0, w = 12, d = 10, h = 11, flag = "lq01k.case",
      look = "lq01k.case_look", hint = "lq01k.case_hint", doneLook = "lq01k.case_done", when = GATE,
      hideSolved = true }, -- (thawed: the open crate prop below, not the kit's puddle slab; legends/LegendField.hides)
  },
}
