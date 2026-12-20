-- COLOSSEUM+ POSTGAME round 2: original lines of SQ44 "Rebuilding Phenac" (ns "sq44"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq44",
  lines = {
    title = "Rebuilding Phenac",
    where = "PYRITE's north yard - FOREMAN BEMAN",
    offer_hint = "After E1: Orre is rebuilding.",
    done_hint = "The span bolts reached Phenac's canal bridge.",
    beman_name = "FOREMAN BEMAN", oda_name = "MASON ODA",
    step_ask = "Ask FOREMAN BEMAN in Pyrite's north yard what he needs",
    step_deliver = "Carry the crate of SPAN BOLTS to MASON ODA by Phenac's canal",
    step_back = "Bring ODA's receipt back to BEMAN in Pyrite",
    beman_ask = { "Phenac's canal bridge came down when Cipher's trucks went over it. I've got the SPAN BOLTS to fix it.", "Nobody'll drive them past the squad's patrols. You've got a bike and a nerve. MASON ODA by Phenac's canal is waiting." },
    beman_yesno = "Take the crate to Phenac?",
    beman_no = "Can't blame you. The offer stands.",
    got_crate = "Wes strapped the crate of SPAN BOLTS to his bike.",
    beman_wait = "ODA's by Phenac's canal. Tall, hard hat, louder than me.",
    beman_paid = "ODA's receipt! The bridge goes back up this week. Here - the bridge fund pays its couriers.",
    beman_after = "Next it's the Pyrite water tower. Then everything else.",
    oda_idle = "One bridge at a time. I'm waiting on bolts from Pyrite.",
    oda_got = { "The SPAN BOLTS! BEMAN's, all of them.", "Here's my receipt. Tell him the bridge stands by Sunday." },
    oda_after = "You hear that hammering? That's Phenac putting itself back.",
  },
}
