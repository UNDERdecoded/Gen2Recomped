-- COLOSSEUM+ RANGER round 3: original lines of RANGER SPOT 4's main quest "Nets in the Oasis" (ns "ranger_rs4").
return {
  kind = "text", lang = "en", ns = "ranger_rs4",
  lines = {
    where = "WASH-BEND OASIS (the ranger post on the pool's east shore, off R2)",
    offer_hint = "Opens with the CURRENT BADGE. A ranger keeps a dock post at the Wash-Bend Oasis off R2.",
    cormac_name = "RANGER CORMAC",
    step_ask = "Talk to RANGER CORMAC at the oasis dock post",
    step_nets = "Find and cut the three NETS strung round the pool",
    step_netter = "Deal with the netter",
    step_back = "Go back to RANGER CORMAC",
    cormac_ask = {
      "Ahoy - mind the bank, it's soft. CORMAC, ORRE FIELD RANGERS. LAPRAS and I keep the oasis waters safe.",
      "Some poacher's strung NETS round the pool to snatch the water POKeMON when they come up to feed.",
      "There are three. Cut them loose for me, would you? LAPRAS can't reach them from the water.",
    },
    cormac_waiting = "That's {n} of the three nets cut. Check the reeds all the way round the pool.",
    cormac_netter = "All three cut! The netter will come to empty them, sure as the tide. Keep your eyes open.",
    cormac_thanks = "A RUSTFANG netter, and beaten! LAPRAS hasn't sung like that in weeks.",
    call_unlocked = "Wes can now call on the rangers: the RANGER CALLS FERRY and FREEZE! (When no POKeMON with Wes knows SURF, A at the water offers FERRY; a burst pipe offers FREEZE.)",
    cormac_explain = {
      "Stand at the water's edge and fire a signal - LAPRAS will carry you across, wherever the water goes.",
      "And a burst pipe spraying across your way? Its ICE BEAM will plug it solid. That irrigation pipe by the south rocks has been gushing for days.",
    },
    cormac_after_pipe = "That pipe by the south rocks is still gushing. A signal beside it, and LAPRAS will freeze it shut.",
    cormac_after = "The pool's calm and the pipe's plugged. LAPRAS is ready whenever you need a lift.",
    net_found = "A poacher's net is strung between the reeds... Wes cut it loose!",
    nets_all = "That's all three NETS cut. Time to tell RANGER CORMAC.",
    netter_name = "RUSTFANG NETTER MARLOW",
    netter_intro = "Oi! Those nets cost me a fortune! You're paying for them!",
    netter_beaten = "Glub... Alright, alright, I'm reeling in!",
    netter_after = "Plenty of other ponds in Orre, kid.",
  },
}
