-- ROADS-KIT (roadkit1): lines of the side quest "The Light Friend" (quests/rk1.lua).
return {
  kind = "text", lang = "en", ns = "rk1",
  lines = {
    where = "THE GREEN BOWL, a ring of rock west of R1",
    step_find = "JORUN's HOPPIP was blown over the wall. Look for it behind falling water, not far from the Stand.",
    step_back = "HOPPIP has floated home. Go and see JORUN in THE GREEN BOWL.",
    jorun_name = "JORUN",
    jorun_ask = { "Well! A visitor. I've lived in this bowl for nine years. You're the third.", "I'm not alone, mind. My HOPPIP keeps me company. Kept me. The last storm lifted it right over the wall.",
      "It hates sand. It'll have looked for water. Falling water, with a dry spot behind it...", "If you find it, tell it the wind has dropped." },
    jorun_wait = "Falling water, and a dry spot behind it. That's where it hides when it's scared.",
    jorun_thanks = { "It came down on my tent this morning! Light as ever.", "Here. I dug this up with the pond. No use to me, I don't battle." },
    jorun_done = "Stay as long as you like. There's room in here for a house or two.",
    bag_full = "Your bag is full. Come back when there's room.",
    friend_see = "A HOPPIP sits on a wet stone with its leaves folded. It looks up at you.",
    friend_ask = "Tell it the wind has dropped?",
    friend_go = { "HOPPIP spreads its leaves. The draught from the falls lifts it...", "It drifts out through the water and away to the west." },
  },
}
