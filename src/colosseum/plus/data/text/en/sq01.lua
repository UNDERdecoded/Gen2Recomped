-- COLOSSEUM+ round 17: original lines of SQ01 "Bunk Inspection" (ns "sq01"; chapter P1).
return {
  kind = "text", lang = "en", ns = "sq01",
  lines = {
    title = "Bunk Inspection",
    where = "THE SNAGEM HIDEOUT - JORY's locker in the bunk room",
    offer_hint = "JORY's locker stands open in the bunk room. He looks worried about something.",
    done_hint = "JORY passed the inspection. He won't forget who helped.",
    jory_name = "JORY",
    step_ask = "See what JORY wants at his locker in the bunk room",
    step_cap = "Find JORY's CAP (the ground floor)",
    step_tag = "Find JORY's ID TAG (the yard)",
    step_deck = "Find JORY's DECK of cards (the lounge)",
    step_locker = "Put JORY's things back in his locker",
    jory_ask = {
      "Wes, wait - you've got a minute, right? There's an inspection tonight. The boss walks the bunks himself.",
      "My locker's supposed to have my CAP, my ID TAG and my DECK in it. I lent the cap out somewhere on this floor, dropped the tag somewhere in the yard, and the deck... somebody's playing with it in the lounge.",
      "If he finds my locker empty I'm on latrine duty for a month. Could you grab them if you see them? Just drop them in here.",
    },
    locker_wait = "JORY's locker. His CAP, his ID TAG and his DECK of cards belong in here.",
    locker_put = "Wes put JORY's CAP, ID TAG and DECK back in his locker and shut the door.",
    jory_thanks = {
      "You found all of it? Wes, you're the best. I mean it.",
      "When I'm grown I'm going to be just like you. ...Well. Maybe not just like you. You never sleep.",
    },
    locker_done = "JORY's locker, neatly packed for the inspection.",
    found_cap = "On a crate in the main hall: a cap with JORY's name stitched inside. Wes took it.",
    found_tag = "In the dust by the yard's fence: a dented ID TAG - JORY. Wes took it.",
    found_deck = "Under the lounge's long table, a deck of cards held together with a rubber band. It says JORY on the box.",
  },
}
