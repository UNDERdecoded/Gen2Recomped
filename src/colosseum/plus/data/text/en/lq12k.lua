-- COLOSSEUM+ REGISTEEL round 1: original lines of the KEY QUEST "The Winding Key" (ns "lq12k"; LQ12's area key, the WINDING
-- KEY - COLOSSEUM_PLUS.md 8 keys, 28). All writing is ours; no line comes from the disc.
return {
  kind = "text", lang = "en", ns = "lq12k",
  lines = {
    title = "The Winding Key",
    where = "PYRITE - the old shaft's headframe by the RUSTGATE mine head",
    offer_hint = "Opens after the credits once the RECOVERY SQUAD is broken up (E2) and three badges are won: BRASK ran for a back door again, and Pyrite's mine inspector has noticed a winch turning at night.",
    done_hint = "The WINDING KEY works the old shaft's cage lift down to RUSTGATE's DEEP LAB.",
    odell_name = "INSPECTOR ODELL",
    dray_name = "WINCHMAN DRAY",
    step_ask = "Ask INSPECTOR ODELL about the old shaft's headframe by the RUSTGATE mine head",
    step_power = "Get the WINDING HOUSE's dead winch motor turning (an ELECTRIC-type POKeMON can start it)",
    step_dray = "Deal with whoever comes up out of the winding house",
    step_key = "Take the cage lift's WINDING KEY",
    odell_intro = {
      "Careful there - that headframe hasn't been safe since before the Cipher years. ODELL. I inspect what's left of Pyrite's mines.",
      "This is the OLD SHAFT. Rustgate's air shaft, from when the mine went three levels deeper than anyone works now. Sealed, on paper.",
      "Except the winch turns at night. I've seen the cable move. And the RECOVERY SQUAD's man BRASK came UP this shaft once - the police report says so.",
      "Whoever goes down cuts the power to the winding house behind them, so nobody can follow. The motor's dead cold now.",
      "Get that winch turning and whoever's minding it will have to come out. I'd do it myself, but my knees and I agreed to stop arguing with ladders.",
    },
    odell_power = "The motor in the winding house needs a jolt. Something that throws lightning would do it - I've a spare lamp battery, but it won't turn a drum that size.",
    odell_dray = "Someone's in there. Hear the cable? They're bringing the cage up to see who woke the motor.",
    odell_key = {
      "The WINDING KEY. Stamped RUSTGATE DEEP WORKINGS - LEVEL FOUR. There IS no level four on the mine plans.",
      "Somebody dug one. Quietly, and a long time ago. And somebody's using it now.",
    },
    odell_down = "The cage is yours. Ring twice at the bottom if you want it back up - and if the shaft starts humming, hold on to something steel.",
    odell_wait = "I'll stay up top with the logbook. If you're not back by dark, I'm calling the whole Pyrite force down that shaft.",
    -- the winding house, the cage
    winch_look = "The WINDING HOUSE's motor: a drum of steel cable the height of a man, its feed cable cut and taped back. Dead cold.",
    winch_hint = "An ELECTRIC-type POKeMON could start the motor.",
    winch_done = "Sparks crackled across the windings; the motor coughed and caught, and the great drum began to turn. Deep in the shaft, a cage started to climb.",
    winch_after = "The winch hums. The cable runs down into the dark.",
    cage_shut = { "The OLD SHAFT's cage lift: a steel cage in the headframe's legs, a winding bell, a chain across the gate.", "The gate is padlocked. A warm draught breathes up through the grating." },
    cage_locked = "The cage's gate is padlocked. The winchman must carry the key.",
    dray_key = {
      "...Here. The WINDING KEY. I'm done minding a hole for a man who never pays on time.",
      "VOSSLER's down there. LEVEL FOUR. The squad's what's left of it - BRASK's guarding his doors now. Don't say I didn't tell you.",
    },
    got_key = "{player} received the WINDING KEY! It went into the KEY ITEMS pocket.",
    key_turns = "The WINDING KEY turns in the padlock; the chain drops. The bell rings twice, far below, and the cage settles against the gate.",
    -- the mine's freight stair (plus:i3_lab, the way for a player who walked the mine)
    stair_shut = { "An old FREIGHT STAIR behind the desk, going down. A chained grate across it, with the same padlock as the OLD SHAFT's cage.", "Warm air rises through the bars. Somewhere below, machines are running." },
    -- the trainer
    dray_intro = "Who started my winch?! Nobody goes down LEVEL FOUR without VOSSLER's say-so!",
    dray_after = "Shouldn't have taken the night shift.",
    dray_beaten = "Alright, alright! You win. The key's yours.",
  },
}
