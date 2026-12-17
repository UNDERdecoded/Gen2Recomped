-- COLOSSEUM+ NORTHERN ICE REGION, round 1: original lines of the KEY QUEST "The Rime Seal" (ns "ice_key"; LQ11's area key, the
-- RIME KEY). All writing is ours.
return {
  kind = "text", lang = "en", ns = "ice_key",
  lines = {
    title = "The Rime Seal",
    where = "RIMEHOLD (the warden's lodge)",
    offer_hint = "After the credits, with STRENGTH's badge and RIMEHOLD's heat spring running: old VIDAR in the warden's lodge knows the glacier's secret.",
    done_hint = "The RIME KEY fits the ICE VAULT's seal in THE DEEP RIME.",
    vidar_name = "OLD VIDAR",
    orrin_name = "VAULT DIGGER ORRIN",
    step_ask = "Hear what old VIDAR knows about THE DEEP RIME under the glacier.",
    step_orrin = "Stop the vault diggers camped in THE DEEP RIME (down through the RIMEGLASS CAVERN).",
    step_cache = "Melt the snow over the diggers' cache in THE DEEP RIME (a FIRE-type POKeMON can).",
    step_key = "Bring what the diggers hid back to old VIDAR.",
    vidar_idle = "Ice-cutting is slow work, young one. The glacier gives a little every year, and keeps the rest.",
    vidar_not_yet = "The deep ice needs strong arms and stronger POKeMON. Come back when you've a few more badges' worth of muscle.",
    vidar_ask = {
      "Sit, sit. ESKA says you went down into the glacier and came out again. Most don't go past the spring.",
      "Below the cavern lies THE DEEP RIME. My grandfather cut ice there and found a wall of blue ice set in carved stone. A seal.",
      "He said something sleeps behind it, older than the glacier. We left it be.",
      "Now strangers come and go by night with picks and lamps - SNAGEM men, by their jackets. Vault diggers.",
      "Find out what they're after. And stop them, if you can.",
    },
    vidar_wait = "The diggers' camp is down past the meltwater channel in the RIMEGLASS CAVERN. Watch the ice floor.",
    vidar_cache = "They buried something under the snow by their camp? Then that's what they cut for the seal. Melt it out and bring it here.",
    vidar_key = {
      "Let me see that... Rime-iron. Cut and filed to match the carvings. Clever, and wicked.",
      "This is a key to that seal, sure as winter. Keep it. Better in your hands than theirs.",
    },
    got_key = "{player} received the RIME KEY! It went into the KEY ITEMS pocket.",
    vidar_go = "The seal is at the north wall of THE DEEP RIME. Whatever's behind it... be ready.",
    vidar_after = "My grandfather would've liked you. He always said the glacier picks who it lets in.",
    orrin_intro = {
      "Another one? This vault's a SNAGEM claim, kid. RIME's crew dug it out first.",
      "You want to see what's behind that seal? So do we. Get in line - behind my POKeMON.",
    },
    orrin_beaten = {
      "Rrgh... the cold's in my bones and you're in my way.",
      "The key? Ha! We cut one, sure. Then the snow came down and buried our whole camp. Dig it out yourself, if you've got the fire for it.",
    },
    orrin_cache = "Our cache is under that snow pile. Go on, melt it. I'm too frozen to care.",
    orrin_after = "RIME's not going to like this. Not one bit.",
    tp_cache = "A drift of hard snow has buried the diggers' cache. A FIRE-type POKeMON could melt it.",
  },
}
