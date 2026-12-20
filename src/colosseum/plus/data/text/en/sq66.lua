-- COLOSSEUM+ LEGENDS round 14: original lines of side quest SQ66 "The Lost Lenses" (ns "sq66"; chapter E8). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq66",
  lines = {
    title = "The Lost Lenses",
    where = "THE MESA OBSERVATORY - OREN at IDA's camp",
    offer_hint = "IDA's assistant OREN is at the observatory camp, looking miserable.",
    done_hint = "The great telescope's spare lenses are back in their case.",
    oren_name = "OREN",
    step_ask = "Talk to OREN at the observatory's camp",
    step_l1 = "Find the first LENS ELEMENT in the grounds' east scrub",
    step_l2 = "Find the second LENS ELEMENT on the STAR TRAIL's scree shelf",
    step_l3 = "Find the third LENS ELEMENT by STARFALL BASIN's west rim",
    step_back = "Bring the three LENS ELEMENTS back to OREN",
    oren_ask = {
      "I'm OREN - IDA's assistant. Or I was, until I ran.",
      "When those signals people came I grabbed the telescope's spare LENS ELEMENTS and bolted - and dropped all three on the way. One in the scrub east of here, one on the trail's scree shelf, one down by the basin's west rim.",
      "If you see them... please?",
    },
    oren_wait = "Three LENS ELEMENTS - the east scrub, the trail's scree shelf, the basin's west rim. I'd go myself, but those coats...",
    oren_thanks = "All three! Not a scratch on them. IDA will never know I dropped them. Here - a SCOPE LENS. It sharpens a POKeMON's aim the way these sharpen the sky.",
    oren_look = "When the shower comes, look up. Just once. You'll see why we do this.",
    oren_after = "The lenses are in the case where they belong. Thanks again!",
    got_l1 = "Half-buried in the scrub: a heavy glass LENS ELEMENT in a padded ring. (1 of 3)",
    got_l2 = "Wedged among the scree: a LENS ELEMENT, still in its padded ring. (2 of 3)",
    got_l3 = "In the shadow of the rim: the last LENS ELEMENT. (3 of 3)",
    lens_gone = "Nothing else here.",
  },
}
