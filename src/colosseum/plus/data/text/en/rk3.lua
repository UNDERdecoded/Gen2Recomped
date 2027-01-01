-- ROADS-KIT (roadkit1): lines of the side quest "The Guest in the Shrine" (rk3).
return {
  kind = "text", lang = "en", ns = "rk3",
  lines = {
    where = "THE OLD ORCHARD, a ring of rock east of R5",
    step_see = "ODELL's grandmother told of a shrine behind the falls on the ridge, with a guest that comes and goes. See if it's true.",
    step_back = "The guest is real. Tell ODELL in THE OLD ORCHARD.",
    odell_name = "ODELL",
    odell_ask = { "You cut the old gap open! I thought nobody would, not in my time. I come and go by the wall, like a WINGULL. Slowly.", "These trees were my grandmother's. She used to tell me about a shrine on the ridge, behind the water.",
      "\"There's a guest in it,\" she said, \"long and blue, and it brings the rain.\" I never had the legs to go and look." },
    odell_wait = "The ridge falls, up the valley toward the mountain. Behind the water, she said. Behind it.",
    odell_thanks = { "Long and blue... So she never made it up. All those years I smiled at her.", "Here. It's for my trees really, but you should have it. A bit of sun to go with the rain." },
    odell_done = "Take a fruit if one's ripe. They're all yours up to the second branch.",
    bag_full = "Your bag is full. I'll be here.",
    guest_see = { "Something long and blue is wound around the old stone. It lifts its head without a sound.", "The air smells of rain." },
    guest_ask = "Step closer?",
    guest_joined = "The shrine is quiet. A little water runs down the stone, clear as glass.",
    guest_left = "It slips past you and out through the falls. It may come back.",
    guest_gone = "The stone is wet. Something was here not long ago.",
  },
}
