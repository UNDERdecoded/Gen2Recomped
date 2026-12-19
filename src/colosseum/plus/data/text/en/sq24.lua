-- COLOSSEUM+ LIGHT round 2: SQ24 "Elder's Tea" (ns "sq24"). Original lines.
return {
  kind = "text", lang = "en", ns = "sq24",
  lines = {
    title = "Elder's Tea",
    where = "AGATE VILLAGE - the RELIC STONE's sanctuary",
    offer_hint = "An elder at the RELIC STONE misses her tea.",
    done_hint = "ELDER MAUDE has her spring water again.",
    maude_name = "ELDER MAUDE",
    step_ask = "Hear ELDER MAUDE out at the RELIC STONE",
    step_water = "Fill a flask at the clear spring in the RELIC HOLLOW's ROOT GALLERY",
    step_back = "Bring the spring water to ELDER MAUDE",
    maude_idle = "ELDER MAUDE: Tea? Not today, dear. The proper water is locked up under the stone, and has been for fifty years.",
    maude_ask = {
      "ELDER MAUDE: So SEFA has had the Hollow opened! Then you can do an old woman a kindness.",
      "ELDER MAUDE: The elders' tea was always made with water from the spring down there, among the roots. Nothing else tastes right.",
      "ELDER MAUDE: Fill this flask at the clear pool, would you? Mind the roots.",
    },
    maude_wait = "ELDER MAUDE: The clear spring is in the ROOT GALLERY, under the old roots. Don't take it from a muddy pool, now.",
    maude_thanks = {
      "ELDER MAUDE: Oh... that smell. Fifty years. Thank you, dear.",
      "ELDER MAUDE: Take this little bell. It rang on my first POKeMON's collar. A heart that hears it opens a little easier.",
    },
    maude_after = "ELDER MAUDE: The tea's never been better. Come and have a cup when your POKeMON shine.",
    spring_look = "A clear spring wells up between the roots. The water is very cold.",
    got_water = "Wes filled ELDER MAUDE's flask with the clear spring water.",
  },
}
