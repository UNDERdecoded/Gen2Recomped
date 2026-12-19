-- COLOSSEUM+ UMBRAL round 3: side quest SQ63 "After the Gold" (ns "sq63"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq63",
  lines = {
    title = "After the Gold",
    where = "AGATE VILLAGE - THE RELIC STONE",
    offer_hint = "TAMSIN wants to see the stone the Works' light came from.",
    done_hint = "TAMSIN gave thanks at the RELIC STONE, and the POKeMON that glowed glowed a little brighter.",
    tamsin_name = "TAMSIN",
    step_ask = "Talk to TAMSIN at the pump house",
    step_stone = "Meet TAMSIN at AGATE's RELIC STONE",
    tamsin_ask = {
      "I keep thinking about the light that came down the lines. Your POKeMON made it. Where does a thing like that come from?",
      "They say there's a stone in AGATE - the RELIC STONE - where POKeMON first learned to shine. I want to go and say thank you. Properly.",
    },
    tamsin_go = "Meet me at AGATE's RELIC STONE. Bring the ones that glow.",
    stone_hello = {
      "You came. ...It's so quiet here. You'd never know there was a place like the Works under the same sky.",
      "I made darkness for a living. I want to give something back to the ones who undid it.",
    },
    gift = "TAMSIN lays her hand on the RELIC STONE, then on each POKeMON that glows. {n} of them glow brighter - 500 GLOW each!",
    gift_none = "TAMSIN lays her hand on the RELIC STONE. None of the POKeMON with Wes glows right now... but the stone hums all the same.",
    stone_thanks = "I'm going to stay in AGATE for a while. Learn how to make things that shine. Thank you, Wes - and RUI.",
    stone_after = "It's peaceful here. I think I'll be all right.",
  },
}
