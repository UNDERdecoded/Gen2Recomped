-- COLOSSEUM+ JUMP round 1 (COLOSSEUM_PLUS.md 46): original lines of WES's JUMP - RIDGE RUNNER KESTA and the TRAIL BOOTS
-- (quest jump1), the road jump sites' signs, the two jump rooms, their hidden trainers (ns "jump1"; plus/jump). Item and
-- POKeMON names come from the player's own disc at run time.
return {
  kind = "text", lang = "en", ns = "jump1",
  lines = {
    -- the quest
    title = "Pillar Running",
    offer_hint = "A runner on R1 THE LONG ROAD trains on a row of stone pillars.",
    done_hint = "KESTA's pennant came down from the lookout.",
    step_boots = "Meet the runner at the stone pillars on R1 THE LONG ROAD.",
    step_lookout = "Jump up the RUNNER'S PILLARS to the lookout and open the cache by the pennant.",
    step_back = "Tell KESTA you reached the lookout.",
    where_pillars = "R1: the RUNNER'S PILLARS",
    kesta_name = "RIDGE RUNNER KESTA",
    kesta_1 = { "Whoa, careful! Don't walk into my pillars.", "I'm KESTA. I run the old ridge trails - the ones nobody built stairs for." },
    kesta_2 = { "You've got the legs for it, I can tell. You just need the soles.", "Here. My spare pair. They grip like a SANDILE's jaw." },
    kesta_got = "{player} got the TRAIL BOOTS!",
    kesta_3 = { "Press A where there's nobody to talk to and nothing to pick up, and you JUMP. J works too, and on a touch screen there's a JUMP button.",
      "Push the way you want to go, then jump. A jump always goes the same distance - so pick your take-off spot!",
      "Look for the ochre paint on a ledge's rim. That's the runners' mark: it means a jumper can land there." },
    kesta_4 = { "My stash is up on the lookout - the tall one with the pennant.", "Climb the pillars, top to top, and help yourself. Then come tell me!" },
    kesta_wait = "The lookout's the tall one with the red pennant. Pillar to pillar - and land on the rim's paint!",
    kesta_done = { "You made the lookout?! First try?", "Then you've earned this. It's what we teach every runner: strike from the air." },
    kesta_after = { "There are old ledges like mine all over ORRE. A broken footbridge in the DUST ROAD's canyon, an old aqueduct by the VALLEY ROAD...",
      "And the quarry men on the MINE ROAD cut their terraces so steep you'd need to jump them. Go and find them!" },
    kesta_idle = "Keep your knees soft when you land. The ground always wins otherwise.",
    -- the road signs
    pillars_sign = { "RUNNER'S PILLARS.", "Painted rims mark a jumper's landing. Climb at your own risk - KESTA" },
    trestle_sign = { "OLD WASH FOOTBRIDGE - CLOSED.", "The span fell in the flood year. The far tower still holds the toll keeper's strongbox." },
    aqueduct_sign = { "A worn stone: \"VALLEY AQUEDUCT, PIER No. 6.\"", "Someone has chalked an ochre arrow up the side of the plinth." },
    -- the hidden trainer on R5's aqueduct
    r5_dasha_name = "ACROBAT DASHA",
    r5_dasha_intro = "You jumped the aqueduct? Nobody comes up here! Let's see if your POKeMON are as nimble as you!",
    r5_dasha_after = "The view's the prize up here. The battle's just a bonus.",
    r5_dasha_beaten = "I train on these piers every morning. Up, across, and never look down!",
    -- the STEPPED QUARRY (off R4)
    quarry_title = "SPRINGSTONE QUARRY",
    quarry_board = { "A quarry board, the paint flaking: \"TERRACES 1 - 3. NO LADDERS PAST THE FIRST CUT.\"", "Underneath, scratched in: \"Jump it or don't come up.\"" },
    quarry_gantry_look = "The loading gantry snapped in two long ago. Its far half still stands on the high terrace.",
    quarry_cole_name = "QUARRY HAND COLE",
    quarry_cole_intro = "Over the broken gantry?! Ha! You're the first since the foreman. Show me what you've got!",
    quarry_cole_after = "That's a jumper's battle if I ever saw one.",
    quarry_cole_beaten = "The springstone up here is the best in ORRE. Bounces right back when you cut it - that's the joke, anyway.",
    -- jump2: the new places
    mesa_sign = { "A survey stone, salt-crusted: \"TRIG POINT 9 - ON THE MESA TOP.\"", "Ochre arrows climb from block to block toward it." },
    hamlet_sign = { "OLD TOLL HAMLET.", "Abandoned when the road went free. Keep off the roofs. (Someone has painted ochre marks on the roofs anyway.)" },
    stacks_sign = { "A fisherman's board: \"THE LAGOON STACKS. Gulls nest on the far one.\"", "\"Don't try it in the dark. Or at all, really.\"" },
    crumble_sign = { "A warning, scratched on a slab: \"THE OLD WIND STAIR. IT WON'T HOLD YOU LONG.\"", "Below it, in ochre: \"Don't stand still.\"" },
    spires_sign = { "A standing stone among shards of glassy rock: \"WHERE THE STAR FELL APART.\"", "The tallest spire glints at its very top." },
    ledges_lore = { "Climbers' marks are cut into a boulder: ochre ticks, one for each ledge.", "\"Shout from the top and the canyon shouts back. That's how you know you made it.\"" },
    r8_pia_name = "ROOFRUNNER PIA",
    r8_pia_intro = "Up here's my patch! You hopped every roof to get here? Then let's see your POKeMON hop too!",
    r8_pia_after = "The hamlet's empty, but the roofs still hold. Mostly.",
    r8_pia_beaten = "I run these roofs every evening. Best view of the tower road there is.",
    e_rhea_name = "CLIFF CLIMBER RHEA",
    e_rhea_intro = "You came up the ledges? Shout! ...Hear that? Now, a battle - the canyon wants to hear that too!",
    e_rhea_after = "Echo Ledges, they call it. Every climber leaves a tick on the stone below.",
    e_rhea_beaten = "My grandfather cut the first marks. I keep them painted.",
    -- the WINDCUT COLONNADE (off R2)
    colonnade_title = "WINDCUT COLONNADE",
    colonnade_lore = { "Weathered letters on the dais: \"WHO WOULD STAND HIGH MUST STEP LIGHT.\"", "The columns around it have fallen to different heights, like steps." },
  },
}
