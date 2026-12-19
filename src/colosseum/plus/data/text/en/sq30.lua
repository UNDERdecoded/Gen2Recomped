-- COLOSSEUM+ LEGENDS round 9: side quest SQ30 "Tobin's Trails" (ns "sq30"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq30",
  lines = {
    title = "Tobin's Trails",
    where = "ECHO RIDGE",
    offer_hint = "OLD TOBIN's old trail logbook came apart years ago. Its pages may still be up there.",
    done_hint = "TOBIN has his logbook pages back.",
    tobin_name = "OLD TOBIN",
    step_p1 = "Find a logbook page on Echo Ridge's west knoll",
    step_p2 = "Find a logbook page on the climber's shelf behind the gully",
    step_p3 = "Find a logbook page by the overlook's west pines",
    step_back = "Bring the three pages to OLD TOBIN",
    got_p1 = { "A weathered page, pinned under a stone: \"Day 12. Set the second cairn. The valley answered twice. Phanpy tracks at the spring again.\"", "It's in OLD TOBIN's hand." },
    got_p2 = "Another page, wedged in a crack on the shelf: \"Rope post here. Gully floods in the rains - never cross it wet.\"",
    got_p3 = "A last page, caught in the pine roots: \"The little shining one drinks at dawn and at dusk. It does not like to be chased. It likes to be talked to.\"",
    got_all = "That's three pages of TOBIN's logbook.",
    tobin_pages = {
      "My logbook! The gale took it the winter I hurt my knee. I'd given these up.",
      "\"It likes to be talked to\"... I'd forgotten I wrote that. Forty years, and it still holds.",
      "Here. A RARE CANDY - I kept it for a trail that deserved it.",
    },
    tobin_pages2 = "I'll copy these into the new map. Folk should know where the mountain's POKeMON eat and drink, so they can leave them be.",
  },
}
