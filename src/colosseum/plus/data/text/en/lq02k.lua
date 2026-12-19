-- COLOSSEUM+ LEGENDS round 5: original lines of the KEY QUEST "The Lineworkers' Key" (ns "lq02k"; LQ02's area key, the
-- MAST KEY). All writing is ours; no line comes from the disc.
return {
  kind = "text", lang = "en", ns = "lq02k",
  lines = {
    -- legends r10: before chapter I6 is done (the relay station first)
    teo_i6 = { "Hey - the mesa trail's locked, and I'm not handing out keys to the first face up the road.", "There's a relay station back down the road that's been pumping Cipher's static over the whole desert. Shut that up first and we'll talk." },
    title = "The Lineworkers' Key",
    where = "R3 THE DUST ROAD (the WATCHTOWER MESA trail mouth)",
    offer_hint = "Opens with THE STORM MAST: once the trouble in the Under is settled and Wes holds three circuit badges. A young lineworker waits at the mesa trail's fence.",
    done_hint = "The MAST KEY opens the WATCHTOWER MESA trail gate.",
    teo_name = "LINEWORKER TEO",
    runner_name = "WEATHER UNIT SIGNAL RUNNER",
    step_ask = "Ask LINEWORKER TEO about the locked fence at the WATCHTOWER MESA trail",
    step_relay = "Wake the dead relay box by the road (an ELECTRIC-type POKeMON can power it)",
    step_runner = "Get the key ring back from the WEATHER UNIT SIGNAL RUNNER up the road",
    step_key = "Bring the key ring to LINEWORKER TEO",
    teo_ask = {
      "Hey! You're not with the white coats, are you? Good. I'm TEO - I keep the lines on this stretch with MARTA's crew.",
      "Somebody swapped the padlock on our mesa gate for one of theirs. And our spare key ring walked off from the relay box.",
      "The box logs every key it hands out, but the storm killed its power. If you can get a charge into it, we'll know who took it.",
    },
    teo_wait = "The relay box is just down the road from the gate - the grey cabinet with the dead lamp.",
    teo_runner = "A signal runner! They've been camped up the road for days, pinging something on the mesa. That's our thief.",
    teo_key = {
      "That's our ring! And look - the MAST KEY's still on it. That opens the gate and the hatch at the top.",
      "MARTA's somewhere up on the tiers. She went the old way before they locked it. Take this and find her.",
    },
    got_key = "{player} received the MAST KEY! It went into the KEY ITEMS pocket.",
    teo_go = "I'll keep the gate. If the mast starts howling again, you'll know you're close.",
    teo_after = "The gate knows your key now. Good luck up on the mesa.",
    runner_intro = "You've been poking at the relay box? Then you know what I've got. You're not getting it back!",
    runner_after = "Static and sand... Take the stupid ring. The mast doesn't need keys anyway.",
    runner_beaten = "The ring's yours. The Unit will just change the locks again.",
    relay_look = "A lineworkers' relay box, its lamp dead. The log panel inside is dark.",
    relay_hint = "An ELECTRIC-type POKeMON could power it.",
    relay_done = "The relay box hums. Its log reads: KEY RING 2 - SIGNED OUT - W.U. RUNNER, CAMP 3 (UP THE ROAD).",
  },
}
