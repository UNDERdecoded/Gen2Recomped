-- COLOSSEUM+ LEGENDS round 11: side quest SQ40 "Last Locomotive" (ns "sq40"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq40",
  lines = {
    title = "Last Locomotive",
    where = "THE IRONHOLLOW ENGINE SHED",
    offer_hint = "Hennick's old SHUNTER has stood in the shed since the line closed. Three of its parts are missing along the line.",
    done_hint = "The SHUNTER runs again: from the freight platform it takes Wes along the freight line.",
    hennick_name = "OLD HENNICK",
    step_part1 = "Find the SHUNTER's COUPLING PIN (on the freight platform, by the edge)",
    step_part2 = "Find the SHUNTER's STEAM VALVE (the engine shed's workbench)",
    step_part3 = "Find the SHUNTER's HEADLAMP (down in the B4 siding)",
    step_back = "Take the three parts to OLD HENNICK once the line is clear",
    got_part1 = { "By the platform edge, half buried in grit: a heavy COUPLING PIN stamped IRONHOLLOW No. 2.", "That's the old SHUNTER's number - the one in the engine shed." },
    got_part2 = "On the workbench, wrapped in an oily rag: the SHUNTER's STEAM VALVE.",
    got_part3 = "In a toolbox by the siding wall: a brass HEADLAMP with IRONHOLLOW No. 2 on the rim.",
    part_gone = "Nothing else here.",
    hennick_parts = { "My old No. 2's pin, her valve, her lamp! Where did you - never mind. Give me an evening with her.", "...There. Hear that? She's breathing. She'll run you anywhere the line still goes - Pyrite, the Under, out to the Stand." },
    line_open = "The SHUNTER now waits on the platform road: the FREIGHT LINE runs Wes to PYRITE TOWN, THE UNDER or the OUTSKIRT STAND.",
    ride_look = "Hennick's SHUNTER, No. 2, steam up on the platform road.",
    ride_where = "Where should the shunter run?",
  },
}
