-- COLOSSEUM+ POSTGAME round 2: original lines of SQ46 "Master Rematches" (ns "sq46"). All writing is ours.
return {
  kind = "text", lang = "en", ns = "sq46",
  lines = {
    title = "Master Rematches",
    where = "THE OUTSKIRT STAND - SABLE's board",
    offer_hint = "After E2: the squad's cell bosses want a straight rematch.",
    done_hint = "RUSK, VOSS and ESKER: beaten fair.",
    rusk_name = "RUSK", voss_name = "VOSS", esker_name = "ESKER",
    step_board = "Read the rematch board at the Outskirt Stand",
    step_rusk = "Rematch RUSK at the Outskirt Stand",
    step_voss = "Rematch VOSS in Pyrite's north yard",
    step_esker = "Rematch ESKER in Phenac",
    board = { "A board by the diner, in SABLE's hand: REMATCHES - NO SHADOWS, NO CAGES.", "RUSK (here). VOSS (Pyrite). ESKER (Phenac). They want to know if they can win it straight." },
    rusk_intro = "No cell, no Shadow. Just me and mine. Let's see it.", rusk_beaten = "...Still you. Fair's fair.", rusk_after = "I'm driving trucks for the Stand now. Honest ones.",
    voss_intro = "The cold store's an ice house again. I sell ice. And I battle. Ready?", voss_beaten = "Melted. Again.", voss_after = "Come back when it's hot. Ice is half price.",
    esker_intro = "The depot's a depot again. I want my rematch.", esker_beaten = "Okay. Okay. You're just better.", esker_after = "I'm teaching the Phenac kids. Don't tell anyone where I learned.",
    all_three = "All three rematches won. A note on the board: 'Good. - SABLE'. Something is tucked behind it.",
    rusk_after_line = "Good battle.", voss_after_line = "Good battle.", esker_after_line = "Good battle.",
  },
}
