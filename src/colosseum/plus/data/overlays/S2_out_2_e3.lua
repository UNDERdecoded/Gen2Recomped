-- COLOSSEUM+ POSTGAME round 2: chapter E3 SNAGEM REGROUPS in the hideout's yard (S2_out_2: the disc's wrecked yard, R9 THE
-- CANYON ROAD's end; COLOSSEUM_PLUS.md 3.5 E3 / 9 #12), by reference. Once E2's cell 4 has named the hideout (`e2.part1`):
-- the gang's REBUILD - scaffold towers up the blown fronts, work lamps, new plate in crates - and a NEW STEEL GATE across the
-- old doors (solid; its wicket = the + door into the rebuilt halls, plus:e3_hall). Before e2.part1 nothing here shows (the
-- disc yard as it is). The first arrival scene (the quest starts), LOOKOUT CRAG (sight), and at the end GONZAP's truck
-- home in the yard, JORY with Wes on the west ledge path (the hoist's top).
local PART1 = { flag = "e2.part1" }
local REBUILD = { all = { PART1, { flag = "e3.done", is = false } } }
local HOME = { all = { { flag = "e3.hoist" }, { flag = "e3.done", is = false } } }
return {
  kind = "overlay",
  room = "S2_out_2",
  props = {
    -- the new gate across the blown doors (solid) and the gang's rebuild
    { id = "e3_gate", piece = "bk_snagem.fence", x = 0, y = 0, z = 60, f = 0, scale = 0.9, when = PART1 },
    { id = "e3_gate_post_w", piece = "original.road_gate_post", x = -16, y = 0, z = 62, f = 0, scale = 0.9, when = PART1 },
    { id = "e3_gate_post_e", piece = "original.road_gate_post", x = 16, y = 0, z = 62, f = 0, scale = 0.9, when = PART1 },
    { id = "e3_frame", piece = "bk_snagem.door_frame", x = 0, y = 0, z = 62, f = 0, scale = 1.0, solid = false, when = PART1, kit = { open = true } }, -- polishC: an open doorway (the wicket's animated leaf stands in it)
    { id = "e3_scaf_w", piece = "bk_snagem.stairs", x = -60, y = 0, z = 84, f = 90, scale = 0.6, solid = false, when = PART1 },
    { id = "e3_scaf_e", piece = "bk_snagem.balcony", x = 56, y = 0, z = 86, f = 0, scale = 0.6, solid = false, when = PART1 },
    { id = "e3_lamp_w", piece = "lights.street_lamp", x = -30, y = 0, z = 92, f = 0, scale = 0.9, when = PART1 },
    { id = "e3_lamp_e", piece = "lights.street_lamp", x = 30, y = 0, z = 92, f = 0, scale = 0.9, when = PART1 },
    { id = "e3_plate_1", piece = "pyrite.crate_stack_a", x = -96, y = 0, z = 150, f = 90, scale = 0.7, when = PART1 },
    { id = "e3_plate_2", piece = "under.crate_pair", x = -84, y = 0, z = 176, f = 0, scale = 0.8, when = PART1 },
    { id = "e3_plate_3", piece = "outskirt.drums_green_trio", x = 96, y = 0, z = 160, f = 270, scale = 0.9, when = PART1 },
    { id = "e3_gen", piece = "outskirt.generator_slab", x = 110, y = 0, z = 200, f = 270, scale = 0.7, when = PART1 },
    { id = "e3_lantern_1", piece = "lights.barrel_lantern", x = -76, y = 0, z = 192, f = 0, solid = false, when = PART1 },
    { id = "e3_lantern_2", piece = "lights.barrel_lantern", x = 84, y = 0, z = 140, f = 0, solid = false, when = PART1 },
    -- the ledge path's foot (the hoist's top end) on the west side
    { id = "e3_ledge_lamp", piece = "lights.lamp_stand", x = -128, y = 0, z = 226, f = 0, scale = 0.9, solid = false, when = PART1 },
    -- GONZAP's truck, home at the end
    { id = "e3_truck", piece = "cipher_lab.cipher_truck", x = 70, y = 0, z = 250, f = 200, scale = 1.0, when = HOME },
  },
  doors = {
    { id = "e3_wicket", x = 0, y = 0, z = 70, r = 9, to = { room = "plus:e3_hall", entry = 1 }, when = PART1,
      look = { room = "M1_out", set = 1, x = 0, y = 0, z = 63, f = 0 } }, -- polishC: the wicket's own door leaf in the frame (hm/HmDoor: opens as Wes comes); frame + leaf on the gate's face (z 62 / 63: at 56 / 57 the solid gate hid them) -- (open after E3 too: SQ48 / SQ49 / the pen never lock out)
  },
  npcs = {
    { id = "e3_crag", char = 108, x = -44, y = 0, z = 120, f = 90, trainer = "e3.crag", sight = 50, name = "e3.crag_name", when = REBUILD },
    { id = "e3_gonzap", char = 79, x = 40, y = 0, z = 210, f = 270, name = "e3.gonzap_name", talk = "e3.after", when = HOME },
    { id = "e3_grunt_a", char = 108, x = 60, y = 0, z = 222, f = 270, name = "e3.grunt_name", talk = "e3.after", when = HOME },
    { id = "e3_jory_end", char = 90, x = -106, y = 0, z = 204, f = 90, name = "e3.jory_name", talk = "e3.talk_jory_chute", when = HOME },
  },
  triggers = {
    { id = "e3_arrive", x = 2, y = 0, z = 206, w = 90, d = 36, script = "e3.arrive", when = { all = { PART1, { flag = "e3.asked", is = false } } } },
    { id = "e3_end", x = -90, y = 0, z = 218, w = 30, d = 30, script = "e3.ending", when = HOME },
  },
}
