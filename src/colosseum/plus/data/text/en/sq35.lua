-- COLOSSEUM+ LEGENDS round 10: side quest SQ35 "Lost Hiker" (ns "sq35"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq35",
  lines = {
    title = "Lost Hiker",
    where = "THE RELAY STATION YARD",
    offer_hint = "Someone is calling from a ledge above the relay station's yard.",
    done_hint = "DUNN is off the ledge, and his SWABLU went with Wes.",
    dunn_name = "HIKER DUNN",
    step_call = "Answer the call from the yard's east ledge",
    step_plate = "Bridge the rusted catwalk to the ledge (a STEEL-type POKeMON could brace a plate)",
    step_dunn = "Reach HIKER DUNN on the ledge",
    dunn_call = { "Hey! Down there! Up here, on the ledge!", "I came down the cliff path in the dust storm and the catwalk gave way behind me. Two days I've been up here!" },
    dunn_thanks = { "You made it across! Rangers, I could hug you. Well - I could hug your POKeMON.", "This SWABLU found me the first night and never left. Sang me to sleep, if you can believe it.", "It likes you already. Take it - it's better off with somebody who doesn't get stuck on ledges." },
    got_swablu = "SWABLU joined Wes's team!",
    got_swablu_pc = "SWABLU was sent to the PC (the team is full).",
    dunn_bye = "I'm taking the long road home. The very long, very flat road.",
    dunn_after = "Two days on a ledge. Never again.",
  },
}
