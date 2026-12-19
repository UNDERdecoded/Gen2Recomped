-- COLOSSEUM+ LEGENDS round 7: side quest SQ21 "Duking's Ledger" (ns "sq21"). Original wording.
return {
  kind = "text", lang = "en", ns = "sq21",
  lines = {
    title = "Duking's Ledger",
    where = "RUSTGATE MINE - BRASK's desk in the DEEP LAB",
    offer_hint = "DUKING wants Cipher's books from the Rustgate Mine.",
    done_hint = "DUKING has Cipher's courier runs on a map.",
    whit_name = "WHIT",
    step_ledger = "Find BRASK's ledger in the DEEP LAB",
    step_back = "Bring the ledger to WHIT at the mine head",
    desk_locked = "BRASK's desk. Its drawers are locked - and BRASK is standing right there.",
    ledger_found = { "BRASK left his LEDGER in the open drawer!", "Pages of POKeMON, places and dates - and a list headed COURIER RUNS: Shadows that 'went down' and were carried off to be used again." },
    whit_ledger = {
      "Is that - BRASK's ledger? DUKING's going to want every page of this.",
      "Look here: COURIER RUNS. Any Shadow you knocked out instead of snagging, Cipher picks up and sends out again with somebody else.",
      "DUKING'll have it copied onto a map. Keep it - you'll know where to look.",
    },
    got_map = "Wes received the RE-SNAG MAP!",
  },
}
