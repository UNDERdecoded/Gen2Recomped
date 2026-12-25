-- COLOSSEUM+ RANGER round 4: original lines of RANGER SPOT 6's main quest "Lost in the Haze" (ns "ranger_rs6").
return {
  kind = "text", lang = "en", ns = "ranger_rs6",
  lines = {
    where = "R12 THE HIGHMESA CLIMB (the ranger post by the nomads' waystation)",
    offer_hint = "Opens with the GALE BADGE. A ranger keeps the Windward post by the nomads' waystation on the Highmesa Climb.",
    pip_name = "RANGER PIP",
    step_ask = "Talk to RANGER PIP at the Windward post",
    step_flocks = "Find the three lost PIDGEY flocks and guide them home",
    step_smoker = "Stop whoever is filling the climb with smoke",
    step_back = "Go back to RANGER PIP",
    pip_ask = {
      "Hey! Over here! I'm PIP - ORRE FIELD RANGERS, Windward post. Sorry, I'm a bit frantic.",
      "Somebody's been setting off smoke along the switchbacks. The PIDGEY flocks that roost up here got lost in it and scattered.",
      "They huddle in the old nests when they're scared. Could you find all three flocks and send them home? Just ring this hand bell by each nest.",
    },
    pip_waiting = "{n} of the three flocks are back! The rest must still be huddled somewhere along the climb.",
    pip_smoker = "Every flock's home! But that smoke had to come from somewhere. Keep your eyes open.",
    pip_thanks = "A RUSTFANG smoke-bomber! And you sent them packing. PIDGEOT, give Wes a salute!",
    call_unlocked = "Wes can now call on the rangers: the RANGER CALL GUST! (When no POKeMON with Wes knows DEFOG, a fog-bound place offers GUST.)",
    pip_explain = {
      "Send up a signal anywhere the fog's too thick to see, and PIDGEOT will come and blow it clean away.",
      "It's the fastest wing on the mesa. Fog doesn't stand a chance.",
    },
    pip_after = "The sky's clear and the flocks are home. Come back and visit, Wes!",
    flock_found = "A PIDGEY flock huddles in the old nest... Wes rang the bell, and they took off for home!",
    flocks_all = "That's all three FLOCKS home. Time to tell RANGER PIP.",
    smoker_name = "RUSTFANG SMOKER HAZE",
    smoker_intro = "Hey, those birds were going to fetch a good price! Who asked you to ring bells?",
    smoker_beaten = "Cough! Cough! My own smoke...",
    smoker_after = "Ugh, I can't see a thing. I'm going home.",
  },
}
