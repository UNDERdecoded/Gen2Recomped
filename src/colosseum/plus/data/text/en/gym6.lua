-- COLOSSEUM+ round 11: original lines of GYM 6, the Windward Gym (ns "gym6").
return {
  kind = "text", lang = "en", ns = "gym6",
  lines = {
    -- cpsavemail1: the journal / tracker line of the offered gym, and WREN's own mail (was the generic circuit notice)
    offer_hint = "WREN ADAIR is back at the WINDWARD GYM on MT. BATTLE's plaza. FLYING types: get a rope over the chasm, then ride the updrafts to the summit.",
    mail_open = "Back from gliding! The WINDWARD GYM on MT. BATTLE's plaza is open. Bring a flyer, trust the wind tunnels, and don't look down. - WREN",
    -- plus14 (16.19): the wind canyon - the rope chasm (a FLYING-type puzzle), updrafts, wind tunnels
    updraft_look = "A rising column of wind. Step into it and it lifts you.",
    tunnel_look = "Wind roars through a gap in the rock - it would carry anyone across the gorge.",
    chute_look = "A downdraft spills over the edge here - the quick way down.",
    step_rope = "Get a rope across the first chasm (a FLYING-type POKeMON can fly it over)",
    step_winds = "Ride the updrafts and the wind tunnel up to the summit",
    where = "WINDWARD GYM",
    badge_name = "GALE BADGE",
    closed_badge = { "The WINDWARD GYM is shuttered.", "A note pinned to the door: \"Challengers with the CINDER BADGE only. - WREN\"" },
    closed = { "The WINDWARD GYM is shuttered.", "A note pinned to the door: \"Gone gliding until ORRE settles down. - WREN\"" },
    step_hand1 = "Beat the first sky trainer",
    step_hand2 = "Beat the second sky trainer",
    step_hand3 = "Beat the third sky trainer",
    step_wren = "Beat WREN ADAIR",
    hall_sign = { "WINDWARD GYM - ORRE GYM CIRCUIT, GYM 6", "LEADER: WREN ADAIR. Ride the updrafts, trust the wind tunnels, and don't look down." }, -- plus14
    fan_look = "A big wind fan. While it runs, nobody walks against it.",
    lever_look = "A fan switch. It is wired to more than one fan.",
    lever_ask = "Throw the fan switch?",
    leader_gate = "A wind screen. It folds away when the gym's three sky trainers are beaten.",
    hand1_name = "SKY TRAINER JUNE",
    hand1_intro = "You got over the first chasm? Let's see you fly!", -- plus14
    hand1_beaten = "Blown away...",
    hand1_after = "Step into the updraft and let it carry you. Fighting the wind gets you nowhere.", -- plus14
    hand2_name = "SKY TRAINER ROLF",
    hand2_intro = "Up on the pillars the wind blows harder. So do I!", -- plus14
    hand2_beaten = "Grounded...",
    hand2_after = "The wind tunnel runs east across the gorge. The summit updraft is past the last pillar.", -- plus14
    hand3_name = "SKY TRAINER ASTA",
    hand3_intro = "Top of the gym! Only the best fliers get this high.",
    hand3_beaten = "Lost my lift...",
    hand3_after = "The screen is down. WREN is waiting where the wind is strongest.",
    wren_name = "WREN",
    wren_intro = {
      "Hi! I'm WREN ADAIR. My great-uncle TOBIN watched the skies over Agate for fifty years.",
      "I fly them instead. Let's see if you can keep your feet when two of my birds take off!",
    },
    wren_again = "Back for another gust?",
    wren_ready = "Ready for take-off?",
    wren_later = "The wind will wait. Probably.",
    wren_go = "Spread your wings!",
    wren_beaten = "Whoa... you flew right through my storm!",
    wren_badge = "The GALE BADGE! With it, a POKeMON can use DEFOG to clear the thickest fog.",
    wren_hm = "Uncle TOBIN has the old fog machine. He's up here on the plaza, worrying about something - go and see him.",
    wren_after = "The winds are with you now.",
    wren_rematch_ask = "Eight badges! Want to ride a real storm?",
    wren_rematch = "Full gale!",
    wren_rematch_after = "You're a natural flier.",
  },
}
