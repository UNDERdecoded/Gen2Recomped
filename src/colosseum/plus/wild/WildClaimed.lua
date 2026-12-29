-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ WILDMON round 1: CLAIMED POKeMON in the towns and camps (COLOSSEUM_PLUS.md 33.3) - original data.
--
-- People's POKeMON: pets, work partners, a WINGULL over the quay. They walk near their owner, can be talked to (their
-- cry + a short line naming the owner) and are NEVER battled. Each row:
--   { id, room, sp = <disc species number, by reference>, owner = "<name>", near = "<+ NPC id>" | at = { x, z },
--     off = { dx, dz } (from the owner), wander = <u>, line = "<what Wes sees>", when = <PlusCond>? }
-- A row with `near` stands by that + NPC's actor (in a road room its world copy), and is absent while the owner is;
-- `at` is a fixed room point (the disc towns, beside their + people's spots). Never more than WildRules.CLAIMED_CAP a room.

local WILDCLAIMED_POOCH_H2 = true -- pt_h2: WHIT's POOCHYENA off the adit mouth / out of WHIT's talk reach (false = old spot)

return {
  -- HOLLOWMERE (the crater town on the mere)
  { id = "hm_wingull", room = "plus:hollowmere", sp = 309, owner = "the OLD DIVER", near = "mere_folk2", off = { -10, 30 }, wander = 40,
    line = "It circles over the OLD DIVER's head, calling for fish scraps." },
  { id = "hm_marill", room = "plus:hollowmere", sp = 183, owner = "the NET WEAVER", near = "mere_folk1", off = { 18, 14 }, wander = 30,
    line = "It tugs at a loose net cord. The NET WEAVER calls it her best helper." },
  { id = "hm_slowpoke", room = "plus:hollowmere", sp = 79, owner = "FERRYMAN TOLL", near = "sq65_toll", off = { -22, 16 }, wander = 12,
    line = "It waits by the ferry, in no hurry at all. FERRYMAN TOLL says it never misses a crossing." },
  { id = "hm_psyduck", room = "plus:hollowmere", sp = 54, owner = "the TERRACE GARDENER", near = "mere_folk4", off = { 20, 12 }, wander = 36,
    line = "It holds its head and stares at the flower beds. The TERRACE GARDENER waters them for it." },
  -- CINDERSTEP (the kiln town)
  { id = "cs_numel", room = "plus:cinderstep", sp = 339, owner = "the SMITH", near = "smith", off = { 20, 14 }, wander = 24,
    line = "Its hump is warm. The SMITH lights the forge with it every morning." },
  { id = "cs_slugma", room = "plus:cinderstep", sp = 218, owner = "the POTTER'S SON", near = "potter_son", off = { -18, 12 }, wander = 20,
    line = "It oozes slowly after the POTTER'S SON. The clay dries wherever it passes." },
  { id = "cs_growlithe", room = "plus:cinderstep", sp = 58, owner = "the RIDGE WARDEN", near = "warden", off = { 18, -10 }, wander = 34,
    line = "It stands guard beside the RIDGE WARDEN and wags its tail at you." },
  { id = "cs_torkoal", room = "plus:cinderstep", sp = 321, owner = "the SHRINE KEEPER", near = "keeper", off = { 22, 10 }, wander = 10,
    line = "It puffs a smoke ring. The SHRINE KEEPER says it keeps the shrine lamps lit." },
  -- DRIFTWOOD ISLE
  { id = "dw_wingull", room = "plus:driftwood_town", sp = 309, owner = "SAILOR BRENN", near = "isle_sailor", off = { 0, 26 }, wander = 44,
    line = "It glides above SAILOR BRENN. He says it finds the fish before the nets do." },
  { id = "dw_krabby", room = "plus:driftwood_town", sp = 98, owner = "the ISLAND KID", near = "isle_folk2", off = { 16, 10 }, wander = 26,
    line = "It snaps its pincers at your shoes. The ISLAND KID found it under the dock." },
  { id = "dw_slowpoke", room = "plus:driftwood_town", sp = 79, owner = "the PALM FARMER", near = "isle_folk3", off = { 20, -8 }, wander = 10,
    line = "It dozes under the palms. The PALM FARMER lets it watch the coconuts." },
  -- RIMEHOLD (the outpost on the ice road; its people are road-unit NPCs, placed by their world copies)
  { id = "rh_swinub", room = "plus:ice_road", sp = 220, owner = "the OLD TRAPPER", near = "ice_folk1", off = { 16, 12 }, wander = 26,
    line = "It snuffles in the snow. The OLD TRAPPER says it finds the hot springs." },
  { id = "rh_delibird", room = "plus:ice_road", sp = 225, owner = "the BAKER", near = "ice_folk4", off = { -16, 10 }, wander = 22,
    line = "It carries a sack of bread rolls. The BAKER sends it round the outpost." },
  { id = "rh_spheal", room = "plus:ice_road", sp = 341, owner = "the ICE FISHER", near = "ice_fisher", off = { 18, 8 }, wander = 16,
    line = "It rolls beside the fishing hole. The ICE FISHER shares the catch with it." },
  -- CAMPS
  { id = "e6_skarmory", room = "plus:e6_camp", sp = 227, owner = "WINDRIDER SOLA", near = "e6_sola", off = { 0, 30 }, wander = 50,
    line = "Its steel wings ring in the wind. WINDRIDER SOLA rides it to the mesa top." },
  { id = "e6_tauros", room = "plus:e6_camp", sp = 128, owner = "HERDER CORRA", near = "e6_corra", off = { -22, 10 }, wander = 30,
    line = "It snorts, then lets you pat its flank. HERDER CORRA raised it from a calf." },
  { id = "e6_ponyta", room = "plus:e6_camp", sp = 77, owner = "CREW SPOTTER PIP", near = "e6_pip", off = { 20, 12 }, wander = 30,
    line = "Its mane flickers. CREW SPOTTER PIP races it along the camp's edge." },
  -- THE DISC TOWNS (overlays: fixed points in the open - round 2 moved three off a deck / out of a gate frame, checked
  -- against the walkable map W2MAP)
  { id = "ph_skitty", room = "M1_out", sp = 315, owner = "TAMSIN", at = { -50, 106 }, wander = 26,
    line = "It chases its own tail. TAMSIN brought it to Phenac from the coast." },
  { id = "ph_azumarill", room = "M1_out", sp = 184, owner = "CORWIN", at = { -24, 136 }, wander = 18,
    line = "It splashes in the fountain's runoff. CORWIN says it keeps the basin clean." },
  { id = "ph_zigzagoon", room = "M1_out", sp = 288, owner = "BRASK", at = { -104, 116 }, wander = 30,
    line = "It zigzags round your feet looking for dropped coins. It's BRASK's." },
  { id = "py_meowth", room = "M2_out", sp = 52, owner = "MARA QUILL", at = { 34, 214 }, wander = 24,
    line = "It eyes the coins in your pocket. MARA QUILL says it's honest... mostly." },
  { id = "py_murkrow", room = "M2_out", sp = 198, owner = "ASSAYER DELL", at = { 20, 140 }, wander = 30,
    line = "It caws from above. ASSAYER DELL trained it to spot shiny ore." },
  -- pt_h2 (PLAYTEST-H2F, switch WILDCLAIMED_POOCH_H2 below): its old spot (4,236) is the RUSTGATE adit mouth itself (door
  -- i3_adit_mouth 2,238 r 8 + the ore-cart rails, moved there by townfit1) and its 22 u wander reached WHIT (18,224): A at
  -- WHIT talked to the dog and I3 never started (h2j8). Now south-east of WHIT, clear of the mouth, rails and LQ12's ODELL.
  { id = "py_poochyena", room = "M2_out", sp = 286, owner = "WHIT", at = WILDCLAIMED_POOCH_H2 and { 30, 248 } or { 4, 236 },
    wander = WILDCLAIMED_POOCH_H2 and 10 or 22,
    line = "It growls, then sits when WHIT whistles. It follows him everywhere." },
  { id = "ag_bellossom", room = "M3_out", sp = 182, owner = "CARPENTER BRAM", at = { -38, 36 }, wander = 18,
    line = "It dances on the lawn. CARPENTER BRAM's grandchildren taught it." },
  { id = "ag_sunkern", room = "M3_out", sp = 191, owner = "GRANDMOTHER WYNNE", at = { -30, 16 }, wander = 10,
    line = "It turns its face to the sun. GRANDMOTHER WYNNE waters it every morning." },
  { id = "ag_hoppip", room = "M3_out", sp = 187, owner = "LAMPLIGHTER NOOR", at = { -134, 96 }, wander = 30,
    line = "It drifts on the breeze. LAMPLIGHTER NOOR ties a ribbon to it on windy days." },
}
