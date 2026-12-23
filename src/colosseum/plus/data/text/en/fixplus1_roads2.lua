-- COLOSSEUM+ FIX-PLUS round 1 (user 2026-12-20): the R8 outpost's and trainers' lines for the time BEFORE Realgam Tower
-- opens (disc flag 1117, READ ONLY): the road leads to a CONSTRUCTION SITE then. The ordinary lines (roads2.lua) are
-- used from 1117 on. Keys "<key>@pre1117": see plus/PlusStoryText.
return {
  kind = "text", lang = "en", ns = "roads2",
  lines = {
    ["bus_beth_intro@pre1117"] = "I brought my best POKeMON to see the construction site!",
    ["bus_beth_beaten@pre1117"] = "The cranes look so big from here!",
    ["busstop_clerk_hello@pre1117"] = "Snacks, POTIONS, hard hats for the site tour. Take your pick.",
    ["busstop_folk1_line@pre1117"] = "I came all the way from the coast to see what they're building out there!",
    ["busstop_folk2_line@pre1117"] = "The buses stopped when the site closed to visitors. Funny timing.",
    ["busstop_folk3_line@pre1117"] = "They say there'll be a Colosseum out at the site. Best in Orre, once it's built.",
    ["busstop_q_ask@pre1117"] = { "A tourist dropped a site-tour ticket out by the highway. Gold class, too!", "Could you find it? It's somewhere near the culvert." },
    ["busstop_q_done@pre1117"] = "Buses leave for the site every hour. Well - they used to.",
    ["busstop_rest_hello@pre1117"] = "Folks heading out to the construction site stay with us. A bed for you and your POKeMON?",
    ["r8_ev_intro@pre1117"] = "This convoy is for the construction site! Nobody passes!",
    ["r8_rt1_beaten@pre1117"] = "The construction site is lovely at sunset. Strangely.",
    ["r8_rt2_intro@pre1117"] = "Only the best get past the construction site. Are you the best?",
    ["r8_rt2_beaten@pre1117"] = "Go on, the site's waiting.",
  },
}
