-- COLOSSEUM+ KYOGRE round 15: side quest "Charted Waters" (ns "sea15") - THE SEA EXPANSION round the Saltwind Isles
-- (rooms/saltwind_isles.lua `kyogre15`: three new waters, each with a purpose). CHARTMAKER WREN on the isles' beach is
-- drawing the first true chart of the Saltwind Sea and wants three marks checked:
--   * SMUGGLER'S COVE (south-west): a hidden lagoon in a horseshoe of cliff, behind two sea stacks - a smuggler's sea
--     chest on its beach (the room's finds: PP MAX x2, a hidden RARE CANDY);
--   * BARNACLE BAR (south-east): a skiff half sunk off a low reef, its hold packed with silt - TYPE PUZZLE WATER (`basin`:
--     a WATER type's jet flushes it; the RANGERS' loan when nobody can) -> the hold: WATER STONE + STAR PIECE;
--   * GULL STACK (north): OLD SALT MARLOW keeps the stack's landing (a sight trainer, no Shadow).
-- Every mark works without the quest (open water); WREN's reward when all three are checked: LEFTOVERS.
-- Wild: each water its own table (encounters/isles15.lua, HmSurf.wildAt).
local OPEN = { flag = "e5.isles" }
local function marks(p) return (p.flag("cove") and 1 or 0) + (p.flag("skiff") and 1 or 0) + (p.flag("beat_marlow") and 1 or 0) end
return {
  kind = "quest",
  id = "sea15",
  title = "Charted Waters",
  type = "side",
  chapter = "E5",
  offer = OPEN,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:saltwind_isles", x = 96, z = 220, label = "sea15.where" },
  giver = "wren",
  flags = { "asked", "cove", "skiff", "beat_marlow", "done" },
  speakers = { wren = { name = "wren_name", npc = "sea15_wren" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:saltwind_isles", x = 96, z = 220 } },
    { id = "cove", text = "step_cove", flag = "cove", where = { room = "plus:saltwind_isles", x = -484, z = 366 } },
    { id = "skiff", text = "step_skiff", flag = "skiff", where = { room = "plus:saltwind_isles", x = 652, z = 336 } },
    { id = "stack", text = "step_stack", flag = "beat_marlow", where = { room = "plus:saltwind_isles", x = 126, z = -836 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:saltwind_isles", x = 96, z = 220 } },
  },
  roomAdds = {
    { room = "plus:saltwind_isles",
      npcs = {
        { id = "sea15_wren", char = 43, x = 96, y = 3, z = 220, f = 0, talk = "sea15.talk_wren", name = "sea15.wren_name", when = OPEN },
        { id = "sea15_marlow", char = 27, x = 126, y = 24, z = -836, f = 0, trainer = "sea15.marlow", sight = 70, name = "sea15.marlow_name" }, -- kyogre16: on his ledge, up the rock steps
      },
      obstacles = {
        -- TYPE PUZZLE WATER: the skiff's silted hold (a power puzzle: solved = the hold flushed)
        { id = "sea15_hold", kind = "type", thing = "basin", x = 652, y = 3, z = 336, f = 0, flag = "sea15.flushed", look = "sea15.hold_look", uxHint = { icon = "hand" } },
      },
      triggers = {
        { id = "sea15_cove_in", x = -484, y = 3, z = 372, w = 80, d = 24, h = 30, script = "sea15.cove_in", walkIn = true, when = { flag = "sea15.cove", is = false } },
        { id = "sea15_skiff", x = 678, y = 3, z = 338, w = 20, d = 22, h = 30, script = "sea15.skiff", when = { flag = "sea15.skiff", is = false } },
        { id = "sea15_cairn", x = 100, y = 24, z = -856, w = 16, d = 12, h = 30, script = "sea15.cairn" },
      },
      -- kyogre16: the islets rebuilt to the build-right bar (models/library_k16, catalog sea_k16: original Blender pieces)
      props = {
        -- SMUGGLER'S COVE: the smugglers' den on the beach - the timber shack, the hidden cave mouth in the north cliff,
        -- the sea chest, crates, nets, lanterns; driftwood and shells; turf tufts, a palm and scrub on the arms; two
        -- weathered sea stacks and an arch screening the lagoon's mouth
        { id = "k16_c_shack", piece = "sea_k16.smuggler_shack", x = -484, y = 3, z = 350, f = 0, scale = 0.85 } --[[ (scan: its collider took the hidden find at -526, 360) ]],
        { id = "k16_c_cave", piece = "sea_k16.cave_mouth_rock", x = -444, y = 3, z = 348, f = 0, scale = 0.7 },
        { id = "k16_c_chest", piece = "sea_k16.sea_chest", x = -448, y = 3, z = 372, f = 10 },
        { id = "k16_c_crates", piece = "pyrite.crate_pair", x = -512, y = 3, z = 400, f = 20, scale = 0.6 },
        { id = "k16_c_nets", piece = "original2.net_rack", x = -536, y = 3, z = 374, f = 90 },
        { id = "k16_c_lamp1", piece = "lights.barrel_lantern", x = -462, y = 3, z = 378, f = 0, solid = false },
        { id = "k16_c_lamp2", piece = "lights.barrel_lantern", x = -530, y = 3, z = 396, f = 0, solid = false },
        { id = "k16_c_shells1", piece = "sea_k16.shells", x = -502, y = 3, z = 400, f = 0 },
        { id = "k16_c_shells2", piece = "sea_k16.shells", x = -448, y = 3, z = 398, f = 120 },
        { id = "k16_c_drift", piece = "sea_k16.driftwood", x = -486, y = 3, z = 404, f = 8, scale = 0.8 },
        { id = "k16_c_grass1", piece = "original3.dry_grass", x = -580, y = 24, z = 350, f = 0, solid = false },
        { id = "k16_c_grass2", piece = "original3.dry_grass", x = -574, y = 24, z = 450, f = 60, solid = false },
        { id = "k16_c_grass3", piece = "original3.dry_grass", x = -500, y = 24, z = 306, f = 120, solid = false },
        { id = "k16_c_grass4", piece = "original3.dry_grass", x = -440, y = 24, z = 306, f = 200, solid = false },
        { id = "k16_c_grass5", piece = "original3.dry_grass", x = -390, y = 24, z = 360, f = 30, solid = false },
        { id = "k16_c_grass6", piece = "original3.dry_grass", x = -384, y = 24, z = 420, f = 90, solid = false },
        { id = "k15_c_top1", piece = "mt_battle.bush_b", x = -576, y = 24, z = 396, f = 0, scale = 1.1, coll = "none" },
        { id = "k15_c_top2", piece = "phenac.palm", x = -520, y = 24, z = 312, f = 30 },
        { id = "k15_c_top3", piece = "mt_battle.bush_a", x = -396, y = 24, z = 392, f = 0, coll = "none" },
        { id = "k16_c_stack1", seat = false, piece = "sea_k16.rock_stack", x = -534, y = 0, z = 574, f = 20, scale = 0.75 },
        { id = "k16_c_stack2", seat = false, piece = "sea_k16.rock_stack", x = -420, y = 0, z = 566, f = 200, scale = 0.6 },
        { id = "k16_c_arch", seat = false, solid = false, piece = "sea_k16.rock_arch", x = -604, y = 0, z = 566, f = 90, scale = 0.8 },
        { id = "k15_c_rock", seat = false, solid = false, piece = "original3.barnacle_rock", x = -476, y = 0, z = 520, f = 40, scale = 1.1 },
        -- BARNACLE BAR: the reef - barnacled rocks and coral round the bar under clear shallow water (the room's shoal), a
        -- tide pool on the bar, the half-sunk skiff, the dive buoy, driftwood and shells
        { id = "k15_b_skiff", seat = false, solid = false, piece = "cpol2.sunk_skiff", x = 650, y = 0, z = 384, f = 170, scale = 1.0 }, -- (the build-right scan: a sea piece by name - the wreck hull read as a prop in the water) -- cpol2: a real half-sunk hull, bow up toward the bar (the rowboat's thwarts read as a ladder)
        -- cpol2 (coordinator: "Barnacle Bar is still a flat sand pancake"): the bar's REEF SPINE - low layered sea-worn ledges
        -- along its north side and a short run at its south-east, wet and barnacled at the foot (the dune on its west: the
        -- room's ocean shape)
        { id = "cp2_b_spine1", piece = "cpol2.bar_spine", x = 652, y = 3, z = 300, f = 4, scale = 1.0 },
        { id = "cp2_b_rock3", piece = "sea_k16.reef_rock", x = 712, y = 3, z = 354, f = 140, scale = 0.45 },
        { id = "cp2_b_weed1", seat = false, solid = false, piece = "original.seaweed", x = 600, y = 0, z = 352, f = 40, scale = 0.9 },
        { id = "cp2_b_weed2", seat = false, solid = false, piece = "original.seaweed", x = 716, y = 0, z = 300, f = 200, scale = 0.8 },
        { id = "k15_b_buoy", seat = false, solid = false, piece = "original2.buoy", x = 708, y = 0, z = 400, f = 0 },
        { id = "k15_b_rock1", piece = "original3.barnacle_rock", x = 612, y = 3, z = 320, f = 10 },
        { id = "k15_b_rock2", piece = "original.coral_rock", x = 690, y = 3, z = 312, f = 120 },
        { id = "k15_b_rope", piece = "original2.rope_coil", x = 622, y = 3, z = 330, f = 0, solid = false },
        { id = "k16_b_reef1", seat = false, piece = "sea_k16.reef_rock", x = 588, y = 0, z = 372, f = 0, scale = 0.9 },
        { id = "k16_b_reef2", seat = false, piece = "sea_k16.reef_rock", x = 736, y = 0, z = 346, f = 60, scale = 0.9 },
        { id = "k16_b_reef3", seat = false, piece = "sea_k16.reef_rock", x = 700, y = 0, z = 274, f = 120, scale = 0.9 },
        { id = "k16_b_reef4", seat = false, piece = "sea_k16.reef_rock", x = 604, y = 0, z = 280, f = 200, scale = 0.8 },
        { id = "k16_b_coral", seat = false, solid = false, piece = "original.coral_rock", x = 560, y = 0, z = 330, f = 30, scale = 0.9 },
        { id = "k16_b_pool", piece = "sea_k16.tide_pool_rock", x = 702, y = 3, z = 334, f = 0 },
        { id = "k16_b_shells", piece = "sea_k16.shells", x = 628, y = 3, z = 352, f = 40 },
        { id = "k16_b_drift", piece = "sea_k16.driftwood", x = 614, y = 3, z = 350, f = 15, scale = 0.7 }, -- cpol2: off the reef spine (was 640, 300)
        { id = "k16_b_grass", piece = "original3.dry_grass", x = 656, y = 3, z = 318, f = 0, solid = false }, -- cpol2: in the spine's lee (was 666, 302)
        -- GULL STACK: the landing shelf, the rock steps up to MARLOW's ledge with rope railings, the stack behind him (nests,
        -- gulls, guano), an arch off its east side, his cairn, his skiff, a tide pool, driftwood, shells
        { id = "k16_s_steps", piece = "sea_k16.rock_steps", x = 176, y = 3.5, z = -796, f = 0, scale = 1.1 },
        { id = "k16_s_rail1", piece = "sea_k16.rope_rail", x = 104, y = 24, z = -821, f = 0 },
        { id = "k16_s_rail2", piece = "sea_k16.rope_rail", x = 144, y = 24, z = -820, f = 0 },
        { id = "k16_s_stack", piece = "sea_k16.rock_stack", x = 138, y = 24, z = -874, f = 30, scale = 0.9 },
        { id = "k16_s_arch", seat = false, solid = false, piece = "sea_k16.rock_arch", x = 232, y = 0, z = -862, f = 70, scale = 0.8 },
        { id = "k15_s_cairn", piece = "desert.rock_stack", x = 100, y = 24, z = -866, f = 0, scale = 0.5 },
        { id = "k15_s_boat", seat = false, solid = false, piece = "original2.rowboat", x = 64, y = 1, z = -748, f = 30 },
        { id = "k16_s_pool", piece = "sea_k16.tide_pool_rock", x = 110, y = 3.5, z = -786, f = 0 },
        { id = "k16_s_drift", piece = "sea_k16.driftwood", x = 168, y = 3.5, z = -746, f = 60, scale = 0.8 },
        { id = "k16_s_shells", piece = "sea_k16.shells", x = 146, y = 3.5, z = -758, f = 0 },
        { id = "k15_s_grass", piece = "original3.dry_grass", x = 112, y = 3.5, z = -760, f = 0, solid = false },
        { id = "k16_s_grass2", piece = "original3.dry_grass", x = 112, y = 24, z = -872, f = 0, solid = false },
        { id = "k16_s_grass3", piece = "original3.dry_grass", x = 180, y = 24, z = -872, f = 70, solid = false },
        { id = "k15_s_reef1", seat = false, solid = false, piece = "original3.barnacle_rock", x = 222, y = 0, z = -756, f = 0, scale = 1.1 },
        { id = "k15_s_reef2", seat = false, solid = false, piece = "original3.barnacle_rock", x = 62, y = 0, z = -830, f = 90 },
      },
    },
  },
  scripts = {
    talk_wren = function(p)
      p.speaker("wren")
      if p.flag("done") then p.say("wren_after"); return end
      if not p.flag("asked") then
        p.say("wren_ask")
        p.setFlag("asked")
        if p.quest() ~= "active" then p.setQuest("active") end
        return
      end
      local n = marks(p)
      if n < 3 then p.say(n == 0 and "wren_wait" or "wren_some"); return end
      p.say("wren_done")
      p.setFlag("done")
      p.giveItem(200, 1) -- LEFTOVERS
      if p.quest() ~= "done" then p.setQuest("done") end
      p.speaker(nil); p.say("got_leftovers")
    end,
    cove_in = function(p)
      if p.flag("cove") then return end
      p.setFlag("cove")
      p.speaker(nil); p.say("cove_in")
    end,
    skiff = function(p)
      p.speaker(nil)
      if p.flag("skiff") then return end
      if not p.flag("flushed") then p.say("skiff_silted"); return end
      p.setFlag("skiff")
      p.giveItem(97, 1)  -- WATER STONE
      p.giveItem(109, 1) -- STAR PIECE
      p.say("skiff_loot")
    end,
    cairn = function(p) p.speaker(nil); p.say(p.flag("beat_marlow") and "cairn_after" or "cairn") end,
  },
}
