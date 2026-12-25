-- COLOSSEUM+ RANGER round 4: original lines of RANGER SPOT 5's main quest "Ash on the Rim" (ns "ranger_rs5").
return {
  kind = "text", lang = "en", ns = "ranger_rs5",
  lines = {
    where = "R10 THE CALDERA ROAD (the ranger post by the geologists' camp)",
    offer_hint = "Opens with the CINDER BADGE. A ranger watches the Caldera Road from a post by the geologists' camp.",
    solene_name = "RANGER SOLENE",
    step_ask = "Talk to RANGER SOLENE at the Caldera Rim post",
    step_cairns = "Restack the three SURVEY CAIRNS the brush fire toppled",
    step_firebug = "Find whoever started the fire",
    step_back = "Go back to RANGER SOLENE",
    solene_ask = {
      "Careful where you step - the ash is still warm. I'm SOLENE, ORRE FIELD RANGERS, Caldera Road.",
      "Someone lit the scrub along the rim last night. The fire line ran right over our survey cairns and knocked them flat.",
      "Without them the geologists can't track how the ground is rising. Could you find the three cairns and stack them again?",
    },
    solene_waiting = "That's {n} of the three cairns standing. They mark the slope - look around the ash flats.",
    solene_firebug = "All three standing! But a fire doesn't start itself. If you see someone with a torch, watch yourself.",
    solene_thanks = "A RUSTFANG firebug, of all things... Thank you, Wes. RHYDON, MAGCARGO - say thank you!",
    call_unlocked = "Wes can now call on the rangers: the RANGER CALLS CLIMB and BURN! (When no POKeMON with Wes can ROCK CLIMB, a rock face offers CLIMB; a thorn thicket offers BURN.)",
    solene_explain = {
      "Send up a signal at a rough rock face and RHYDON will come and haul you up it - or down again.",
      "And if dry thorns have grown over a path, MAGCARGO can burn them away. That thicket over our supply cache is a good place to start.",
    },
    solene_after_cache = "Our supply cache is still under that thicket. A RANGER SIGNAL by it, and MAGCARGO will clear it.",
    solene_after = "The cache is open and the cairns are standing. The rim is in good hands - thanks to you.",
    cairn_found = "A survey cairn lies scattered in the ash... Wes stacked the stones back up!",
    cairns_all = "That's all three CAIRNS standing. Time to tell RANGER SOLENE.",
    firebug_name = "RUSTFANG FIREBUG CINDRA",
    firebug_intro = "You're the one tidying up my lovely fire line? Let's see how you like the heat!",
    firebug_beaten = "Pfft. Fizzled out...",
    firebug_after = "Fine, fine. The rim's too windy for good fires anyway.",
  },
}
