-- COLOSSEUM+ LEGENDS round 6: original lines of side quest SQ14 "Fountain Coins" (ns "sq14", chapter I2). Our own writing.
return {
  kind = "text", lang = "en", ns = "sq14",
  lines = {
    title = "Fountain Coins",
    where = "PHENAC CITY - the south plaza",
    offer_hint = "Opens with THE OLD WATERWORKS: a girl by the south fountain lost something when the water went down.",
    done_hint = "PIPPA has her four wishing coins back.",
    pippa_name = "PIPPA",
    step_ask = "Ask PIPPA why she is staring at the channels",
    step_coins = "Find PIPPA's four coins where the plaza's water ran low",
    step_back = "Bring the coins back to PIPPA",
    pippa_ask = {
      "I threw four coins in the channels, one for every wish. Now the water's gone down and they're just lying there in the dry bits!",
      "If somebody steps on them the wishes won't work. Could you pick them up for me? They're all round the plaza.",
    },
    pippa_wait = "You've found {have} of my four coins. The others are still out there!",
    pippa_thanks = {
      "All four! Now I can throw them again when the fountains come back. Twice the wishes!",
      "Here - Grandpa says this egg makes POKeMON learn faster. It never hatched, so I think it's lucky instead.",
    },
    pippa_after = "Listen! You can hear the fountains again. My wishes are working already.",
    coin_found = "Wes finds a small coin in the dry stone. (Coin {n} of PIPPA's four.)",
  },
}
