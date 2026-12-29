-- COLOSSEUM+ RAYQUAZA round 1: the Cipher Lab's mesa (disc room D1_out, by reference) - LQ09 "Tethered Sky"'s way up
-- (COLOSSEUM_PLUS.md 8 keys, 31). Opens with lq09k's gate (read only): the credits, LQ04 done with GROUDON's seal opened,
-- KYOGRE snagged, the SKY CHART's lead (choir.lead_lq09).
--   * THE HIGHMESA TRAIL's mouth on the mesa's WEST edge, west of the WIND ARENA (gym 8, whose elders keep the trail): a
--     wind-cut ROCK ARCH over the trail (the desert kit's arch, by reference) between two mesa spurs, cairns, the elders'
--     signpost, a rope rail; the trail climbs west out of the room (door lq09_trail -> plus:lq09_mesa).
--   * ELDER ORWIN (the key quest's giver) by the arch; the SAND DRIFT the sky crew dragged into the mouth (TYPE PUZZLE
--     `sand_drift`: FLYING); SKY SCOUT VEY behind it (sight, once the drift is gone).
-- Placement (probe: the floor maps, kit rayquaza1 out/run_probe1.txt / run_probe2): the lab compound's fence runs north-south
-- at x ~ -190 (z 60 .. 154) and turns east at z ~ 154; OUTSIDE it the sand is the world map's edge (walking there opens the
-- map). So the mouth is a gap cut IN the fence's west run, from the compound's side: the trail climbs away west through it
-- (the arch straddles the fence line); the gym stands just south of the corner (x -128 z 200).
-- rayquaza2: E6 HIGHMESA "The Elders' Trials" (quests/e6) now comes first and sets what this quest reads: e6.done (its own gate is the
-- credits + lq05.snagged + choir.lead_lq09). Round 1's LQ04 / GROUDON terms (fixtured on KYOGRE's line) are dropped here: the
-- elders' TRIAL OF THE LIGHT stands for "Light proven" (COLOSSEUM_PLUS.md 31.6).
local GATE = { all = { { credits = true }, { flag = "e6.done" }, { flag = "lq05.snagged" }, { flag = "choir.lead_lq09" } } }
local KEEP = { any = { GATE, { flag = "lq09k.asked" }, { flag = "lq09.asked" } } }
return {
  kind = "overlay",
  room = "D1_out",
  npcs = {
    { id = "lq09_orwin", char = 14, x = -138, y = 0, z = 148, f = 270, talk = "lq09k.talk_orwin", name = "lq09k.orwin_name", when = KEEP },
    -- town1: -172,138 -> -168,149: inside the drift's collider / the south cairn (spawn-guard scan, 2026-12-23)
    { id = "lq09_vey", char = 29, x = -168, y = 0, z = 149, f = 90, trainer = "lq09k.vey", sight = 60, name = "lq09k.vey_name",
      when = { all = { { flag = "lq09k.cleared" }, { flag = "lq09k.key", is = false } } } },
  },
  doors = {
    -- THE TRAIL up to HIGHMESA (shut until the GALE KEY; LegendKeys ANDs the HAVE in)
    { id = "lq09_trail", x = -184, y = 0, z = 118, r = 9, to = { room = "plus:lq09_mesa", entry = 1 }, when = { flag = "lq09k.key" } },
  },
  obstacles = {
    -- the SAND DRIFT the crew dragged into the trail's mouth: FLYING scours it away (the RANGERS' loan otherwise)
    { id = "lq09_drift", kind = "type", thing = "sand_drift", x = -166, y = 0, z = 118, f = 90, w = 30, -- townfit6: 38 -> 30 (it still covers the trail's mouth, z 109..127) -- townfit5: w (was the kit's 50: it closed the yard's way round it)

      flag = "lq09k.cleared", look = "lq09k.drift_look", hint = "lq09k.drift_hint", solvedLine = "lq09k.drift_done", doneLook = "lq09k.drift_after",
      when = KEEP },
    { id = "lq09_trail_sign", kind = "sign", x = -146, y = 0, z = 96, f = 270, look = "lq09k.trail_sign", piece = "original3.signpost_old", when = KEEP },
  },
  triggers = {
    { id = "lq09_trail_at", x = -178, y = 0, z = 118, w = 5, d = 14, script = "lq09k.shut", when = { all = { { flag = "lq09k.cleared" }, { flag = "lq09k.key", is = false } } } },
  },
  props = {
    -- the trail's mouth: a wind-cut arch over it, mesa spurs either side, cairns, a rope rail
    { id = "lq09_arch", piece = "desert.rock_arch", x = -196, y = 0, z = 118, f = 90, scale = 0.8, solid = false, when = KEEP }, -- townfit1: -192 / 1.25 -> -196 / 0.8 (its south leg filled the left third of the town camera on the walk to the trail and E6's way, hiding the disc's pylon)
    -- townfit1: both spurs 12 u further west and 0.9 -> 0.6: at 70 u tall they hid the trail door and E6's way (sweep d LANE
    -- HIGH) and the south one filled the left of the town camera walking up to the trail
    { id = "lq09_spur_n", piece = "legends.mesa_spur", x = -208, y = 0, z = 94, f = 90, scale = 0.6, when = KEEP },
    { id = "lq09_spur_s", piece = "legends.mesa_spur", x = -208, y = 0, z = 142, f = 270, scale = 0.6, when = KEEP },
    { id = "lq09_cairn_n", piece = "desert.rock_stack", x = -180, y = 0, z = 96, f = 20, scale = 0.6, when = KEEP },
    { id = "lq09_cairn_s", piece = "desert.rock_stack", x = -180, y = 0, z = 142, f = 200, scale = 0.55, when = KEEP },
    { id = "lq09_rope", piece = "original2.rope_coil", x = -150, y = 0, z = 150, f = 30, scale = 0.8, solid = false, when = KEEP },
    { id = "lq09_shrub", piece = "original.desert_shrub", x = -164, y = 0, z = 92, f = 0, scale = 0.9, solid = false, when = KEEP },
    { id = "lq09_lamp", piece = "lights.barrel_lantern", x = -150, y = 0, z = 140, f = 0, solid = false, when = KEEP },
  },
}
