-- TEST QUEST (placeholder for foundation round 1): original lines, not story content.
return {
  kind = "text", lang = "en", ns = "test_ledger",
  lines = {
    hello = {
      "Oh! A new face. I'm Tamsin. I keep the water ledgers for the fountains here.",
      "Every drop that runs through this plaza goes into my book. Someone has to count it.",
    },
    ask = "Would you check the east fountain for me and tell me if it's still running?",
    yes = "You will? Thank you! Here, take this for the walk.",
    no = "That's fine. The fountain isn't going anywhere, and neither am I.",
    later = "Back again? The ledger balances today. Thanks for your help, {player}.",
    again = "Changed your mind about the east fountain?",
    sign_annex = "A small storeroom. Crates of old ledgers are stacked to the ceiling.",
    door_hint = "TEST: this storeroom is a HEART OF ORRE room built on a house from the disc.", -- cprename1
    tamsin_name = "TAMSIN",
    step_meet = "Meet Tamsin by the plaza",
    step_help = "Check the east fountain",
    corwin_name = "CORWIN",
    corwin_intro = "Hold it! I've been timing my POKeMON around this plaza all morning. You look like a fair test.",
    corwin_after = "Hah! Out-paced. I'll be back on the plaza tomorrow, same time.",
    corwin_beaten = "My stopwatch says you win, {player}. Wins so far: {wins}. Come back tomorrow.",
    -- round 3: rematch lines with variables
    corwin_rematch = "{player}! Day {rematches} of training since you beat me. My team is up to level {level}. Again!",
    corwin_rematch_after = "That makes {wins} wins for you. Fine. Tomorrow, same plaza.",
    step_corwin = "Beat Corwin on the plaza (by the waterfall stairs)",
    -- round 3: a + trainer whose loss is a real whiteout (TEST)
    brask_name = "BRASK",
    brask_intro = "TEST: I don't hold back, {player}. Lose to me and you'll wake up somewhere else.",
    brask_after = "TEST: ...you actually beat level {level}?",
    brask_beaten = "TEST: Leave me be. I'm still counting the bruises.",
    -- round 3: journal / mail / map
    offer_hint = "Someone on the Phenac plaza is looking for help. (HEART OF ORRE opens in Phenac City.)", -- cprename1
    where_plaza = "Phenac City plaza, by the waterfall stairs",
    mail_invite_subject = "The fountains",
    mail_invite_body = {
      "Hello! This is Tamsin, from the Phenac plaza.",
      "I count the water for the city. If you pass the waterfall stairs, come and say hello.",
    },
    mail_thanks_subject = "Thank you!",
    mail_thanks_body = {
      "The east fountain is running and my ledger balances.",
      "Corwin is still timing his POKeMON by the stairs, if you want a challenge.",
    },
    quest_hint = "Tamsin by the plaza keeps the water ledgers. She might want a hand.",
    quest_done = "The east fountain is running. Tamsin's ledger balances.",
  },
}
