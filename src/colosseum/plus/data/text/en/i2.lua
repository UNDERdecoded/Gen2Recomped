-- COLOSSEUM+ LEGENDS round 6: original lines of chapter I2 "The Old Waterworks" (ns "i2"; COLOSSEUM_PLUS.md 3.4 I2).
-- All writing is ours; no line comes from the disc.
return {
  kind = "text", lang = "en", ns = "i2",
  lines = {
    title = "The Old Waterworks",
    where = "PHENAC CITY - the WATERWORKS under the south plaza",
    offer_hint = "Opens once PHENAC's stadium is won and the mayor has spoken to Wes. ILKA, the Waterworks engineer, waits by the south fountain.",
    done_hint = "The three pumps run again and Phenac's fountains are full.",
    ilka_name = "ILKA",
    sluice_name = "PEON SLUICE",
    peon_name = "CIPHER PEON",
    step_ask = "Ask ILKA why Phenac's fountains are running low",
    step_pump1 = "Restart PUMP ONE in the intake hall (an ELECTRIC-type POKeMON can jolt its motor)",
    step_sluice1 = "Find who is in the service tunnels",
    step_pump2 = "Prime PUMP TWO on the cistern's island (set the water HIGH to cross; a WATER-type POKeMON primes it)",
    step_psyduck = "Find what is crying in the cistern's drain (drain the basin LOW)",
    step_pump3 = "Light the old steam pump's firebox (a FIRE-type POKeMON)",
    step_sluice = "Stop PEON SLUICE at the machine draining the pumps",
    step_back = "Meet ILKA at the south fountain",
    -- ILKA
    ilka_ask = {
      "You're the one who won the stadium, right? Sorry - I'm ILKA. I keep the WATERWORKS under this city running.",
      "Look at the fountains. Lower every hour. The pumps down below are still turning, but something is pulling the power out of them.",
      "Pump one has stalled already. If two and three go, Phenac drinks from its reserve tanks for a week, and then it doesn't drink at all.",
      "My crew walked off the job after they saw lights in the tunnels that weren't ours. I could use someone who isn't scared of a fight.",
    },
    ilka_drain_a = "...There. Hear that? That's the last of the pressure going.", -- sewer1
    ilka_drain_b = { "That's every fountain in the city, dry. Phenac is living off its reserve tanks now.", "We have to get those pumps running." }, -- sewer1
    ilka_back = "Wes! You're back - and listen. The mains are humming. Here it comes...", -- sewer1
    ilka_refilled = "There it is. Every basin and canal in Phenac, full again.", -- sewer1
    dry_a_name = "WATER CARRIER", -- sewer1
    dry_b_name = "KID", -- sewer1
    dry_a_1 = { "Not a drop left in the south fountain. Not one.", "My grandmother said it ran right through the hardest summers. Now look at it - you can see the tiles." }, -- sewer1
    dry_a_2 = "The mains are groaning down there - I can hear it through the grates. Is the engineer getting somewhere?", -- sewer1
    dry_b_1 = { "The fountain's empty! You can walk right up to the bottom of the bowl and see all the old coins.", "Mom says the canals smell like a cellar now." }, -- sewer1
    dry_b_2 = "I heard a pump start up under the plaza! Is the water coming back?", -- sewer1
    ilka_gatehouse = "I've unlocked the GATEHOUSE on the east side of the plaza. The stair goes straight down to the intake. I'll meet you there.",
    ilka_town_wait = "The GATEHOUSE on the east side of the plaza - the stair takes you to the intake. I'll be at my desk.",
    ilka_pump1 = {
      "That's PUMP ONE's motor by the east wall. The windings are fine - it just needs a hard jolt to catch again.",
      "An ELECTRIC-type POKeMON would do it. Once it runs, the gallery's sluice gate lifts and the tunnels open.",
    },
    ilka_tunnels = "Pump one's running! The stair behind the gallery's gate goes down to the service tunnels. The old overflow floods a stretch - there's a valve at each end.",
    ilka_cistern = "Past the tunnels is the GREAT CISTERN. Pump two sits on the island in the middle. The skids only reach it when the water's high.",
    ilka_mark = {
      "Wes, come look at this. This is the city's first pump. Steam! Nobody's lit it in my lifetime.",
      "And here, on the plinth - a maker's mark. An hourglass inside a ring of leaves. I've checked every register in the archive.",
      "No foundry in Orre ever used it. Whoever built this engine didn't leave their name anywhere else. Strange, isn't it?",
    },
    ilka_firebox = "The engine needs its firebox lit. Something that breathes fire would wake the old thing faster than any coal.",
    ilka_transfer = "Listen to that engine! But the power's still draining - through that door, the old switch room. That's where it's going.",
    ilka_end = {
      "So that's where our power went. A machine bolted straight onto the city's mains, soaking up every pump at once.",
      "I'll pull its cables and shut it down properly. Go on up - I want you to see the fountains when the pressure comes back.",
    },
    ilka_thanks = {
      "That's every fountain in Phenac at full pressure. Three pumps running, and half the city never even knew how close it came.", -- sewer1 (after the refill scene)
      "That foreman got away, but whatever Cipher wanted with all that power, they won't get it from our pumps again.",
      "Here - an old engineer's keepsake. It's done me no good in a pump room, but you'll find a use for it.",
    },
    ilka_mark_after = "And Wes... if you ever find out who left that hourglass on the old pump, tell me. It's going to bother me for years.",
    ilka_after = "The pressure's holding. When you hear the fountains, think of three old pumps under your feet.",
    -- rooms
    gate_locked = { "PHENAC WATERWORKS - GATEHOUSE. STAFF ONLY.", "The door is locked. The engineer must be about somewhere - the fountains look low today." },
    gate_sign = { "PHENAC WATERWORKS - GATEHOUSE", "STAFF ONLY. The pumps below keep Phenac's water running." },
    intake_sign = { "WATERWORKS INTAKE", "PUMP ONE - east. SERVICE STAIR - north gallery, behind the sluice gate." },
    tunnels_sign = { "SERVICE TUNNELS", "Overflow valves at both ends of the north bore. CISTERN stair - south-east." },
    cistern_sign = { "THE GREAT CISTERN", "PUMP TWO on the island. Basin valves: west gantry, island, north gantry. Skids float at high water." },
    oldpump_sign = { "PUMP THREE - THE OLD ENGINE", "The city's first pump. Coal-fired. Do not light without the keeper." },
    gate_look = "The gallery's sluice gate. It lifts when pump one is running.",
    grille_look = "A grille over the island's maintenance stair. It lifts when pump two is running.",
    north_gate_look = "A gate over the cistern's north door. It is wired to pump two.",
    transfer_gate_look = "A heavy gate on the old switch room's door. It is wired to the steam engine.",
    valve_look = { "An overflow valve, piped to the TRENCH cut through the north walkway.", "LOW drains the trench and shuts the culvert pouring into it; MIDDLE and HIGH let it flood again." }, -- sewer1
    basin_valve_look = { "A basin valve. It sets the water in the whole GREAT CISTERN - LOW, MIDDLE or HIGH.", "The gauge on the north wall shows where it stands. The skids float level with the gantry only at HIGH." }, -- sewer1
    pump1_look = "PUMP ONE's motor. A red lamp blinks on its housing: STALLED.",
    pump1_hint = "A hard jolt from an ELECTRIC-type POKeMON could catch the windings again.",
    pump1_solved = "The motor coughs, catches and roars! PUMP ONE is running - somewhere above, the sluice gate grinds open.",
    pump1_done = "PUMP ONE hums steadily. Its lamp is green.",
    pump2_look = "PUMP TWO. Its casing is bone dry - it has lost its prime and only spins on air.",
    pump2_hint = "A WATER-type POKeMON could fill the casing and prime it.",
    pump2_solved = "Water floods the casing; the pump shudders and draws! PUMP TWO is running. The island's grille and the north gate lift.",
    pump2_done = "PUMP TWO draws steadily from the basin.",
    pump3_look = "The old engine's firebox. Cold ash, years old.",
    pump3_hint = "A FIRE-type POKeMON could light it.",
    pump3_solved = "The firebox roars! Steam hisses through the old engine and its great beam starts to rock. PUMP THREE is running.",
    pump3_done = "The firebox glows. The old engine rocks on and on.",
    mark_look = { "A cast plate on the plinth: an HOURGLASS inside a RING OF LEAVES.", "No name, no date. Just the mark." },
    machine_look = "A Cipher machine bolted onto the city's power mains. Thick cables run into it from every pump.",
    tunnels_first = "The service tunnels. Somewhere ahead, water is running where it shouldn't.",
    cistern_first = "The GREAT CISTERN. Phenac's water, stored in the dark under the plazas.",
    oldpump_first = "The air is warmer here. An old engine stands on a stone plinth, cold and silent.",
    psyduck_found = { "A PSYDUCK is huddled in the drain sump, holding its head.", "It must have been washed down from the city's channels. It looks up at Wes hopefully..." },
    psyduck_joined = "The PSYDUCK climbs out of the sump and joins Wes!",
    psyduck_full = "The PSYDUCK won't budge. It will wait here.",
    psyduck_pc = "Wes's party is full - the PSYDUCK was sent to the PC.",
    -- PEON SLUICE and the peons
    sluice_sees = "Who let a kid down here? The pumps are ours tonight. Turn around.",
    sluice1_intro = "You turned the overflow valves? You're making a mess of my tunnels. Let's see you swim!",
    sluice1_after = "Fine! Keep your pumps for an hour. The machine's already full!",
    sluice1_beaten = "Tch. That GRIMER was meant for the boss...",
    sluice_intro = {
      "You lit the old engine? That thing should've been scrap fifty years ago!",
      "Do you know how much power three pumps make in a night? Enough to run a transfer machine all the way to the boss. And you're in the way.",
    },
    sluice2_after = "The machine... it's overloading! Forget it, I'm out of here!",
    sluice_escape = "You think you've stopped anything? There are a hundred pump rooms in Orre. Enjoy your fountains, kid!",
    sluice_gone = "PEON SLUICE dives through a drain hatch and is gone. The machine's hum dies away.",
    peon1_intro = "Hey! This hall's off limits tonight. Orders from the foreman!",
    peon1_after = "The foreman's down in the tunnels. He won't be as easy.",
    peon1_beaten = "I only came down here for the overtime...",
    peon2_intro = "The old engine? Nobody's lighting that. Get lost!",
    peon2_after = "Go on, then. Sluice is at the machine.",
    peon2_beaten = "Aw, it's too hot in here anyway.",
  },
}
