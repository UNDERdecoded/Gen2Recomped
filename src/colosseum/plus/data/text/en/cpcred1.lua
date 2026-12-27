-- COLOSSEUM+ CREDITS round 1 (cpcred1): original lines - RUI at Realgam's plaza while MEWTWO is still out there
-- (quests/cpcred1.lua), and the post-credits montage's location cards (plus/intro/CpcShots.lua reads them by key).
return {
  kind = "text", lang = "en", ns = "cpcred1",
  lines = {
    rui_name = "RUI",
    gate_first = { "WES, wait! Can't you feel it? That cry in my head again...", "the same one I felt when the sky over the desert caught fire." },
    gate_again = "WES... It's still calling. We can't go in there yet.",
    gate_far = { "That lab that fell in the deep desert... its records say where MEW and MEWTWO went. R15, west of the relay hut.", -- cpcred1: the wreck first
      "We'll need STRENGTH and the RIVET BADGE to get through. CIPHER can wait one more day." },
    gate_mew = { "MEW is still caged on that crawler, off the first road west of PHENAC.", "If CIPHER buys it before we reach it... Please, WES. MEW first." },
    gate_mewtwo = { "MEWTWO. It's in the glass storms west of the first road, and the Collector's hunters are closing in.",
      "Whatever's waiting in that tower, it'll wait. MEWTWO won't." },
    gate_mine = { "Those shadow crystals are still coming out of the BRIGHTVEIN - Assayer Dell's mine up the canyon off Route 4.", "If we go up there while they're still feeding the tower, we'll be fighting it forever. The mine first, Wes." }, -- cpmine4
    gate_turn = "WES and RUI head back down the TOWER ROAD.",
    -- the post-credits montage (cpcred1; CpcShots) - location cards
    card_title = "MEANWHILE...",
    card_end1 = "TO BE CONTINUED",
  },
}
