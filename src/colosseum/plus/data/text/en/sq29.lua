-- COLOSSEUM+ LIGHT round 3: original lines of side quest SQ29 "Night Glow" (ns "sq29"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq29",
  lines = {
    title = "Night Glow",
    where = "AGATE VILLAGE - the village road",
    offer_hint = "NOOR the old lamplighter waits on the village road once the Light has been found.",
    done_hint = "NOOR drew the LIGHT TRAIL MAP: the places where wild Light POKeMON live.",
    noor_name = "LAMPLIGHTER NOOR",
    step_ask = "Hear LAMPLIGHTER NOOR out on the village road",
    step_b1 = "AT NIGHT: a NIGHTBLOOM by the village road's north end",
    step_b2 = "AT NIGHT: a NIGHTBLOOM by the village road's south bend",
    step_b3 = "AT NIGHT: a NIGHTBLOOM by the ROOT GALLERY's east wall",
    step_b4 = "AT NIGHT: a NIGHTBLOOM at the RELIC CIRCLE's west rim",
    step_back = "Tell NOOR about the four NIGHTBLOOMS",
    noor_ask = {
      "I've lit Agate's lamps for fifty years, young man. You learn what glows by itself out there.",
      "When I was small there were NIGHTBLOOMS all along this road - little gold flowers that only open after dark.",
      "My grandmother said they grow where the old Light walked. If the Light's back, they might be too.",
      "Find me four of them, and I'll draw you where that Light still runs.",
    },
    noor_day = "They're shy in daylight. Come back once the sun's down - the clock on your P*DA will tell you.",
    noor_wait_night = "There, can you see them? {n} more to find. Two along this road, one in the roots below, one at the old circle.",
    noor_wait_day = "{n} more to find. Wait for nightfall - they won't open for anyone in the day.",
    noor_map = {
      "Four! Then it's true... the Light's walking again.",
      "Here. I've drawn it the way my grandmother told it: where the bright birds perch, the valley where the round ones roll, and the deep lights under the city.",
    },
    got_map = "{player} received the LIGHT TRAIL MAP!",
    noor_after = "Keep that map safe. And come back some night - the road's prettier than it's been in years.",
    bloom_got = "A NIGHTBLOOM, open and glowing soft gold... {player} noted where it grows.",
  },
}
