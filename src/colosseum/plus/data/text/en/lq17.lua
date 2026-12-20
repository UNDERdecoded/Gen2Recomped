-- COLOSSEUM+ RAYQUAZA round 5: original lines of LQ17 "The Collector's Prize" (ns "lq17"; MEW; COLOSSEUM_PLUS.md 8 LQ17, 31.14).
-- All writing is ours; no line comes from the disc. Box lines are kept to whole pages (no lone fragment).
return {
  kind = "text", lang = "en", ns = "lq17",
  lines = {
    title = "The Collector's Prize",
    where = "The Collector's sand-crawler - its vault",
    offer_hint = "The Collector keeps a SHADOW MEW in a glass case in his crawler's vault.",
    done_hint = "MEW is out of the Collector's hands.",
    rui_name = "RUI",
    collector_name = "THE COLLECTOR",
    thane_name = "DIRECTOR THANE",
    step_board = "Board the Collector's sand-crawler",
    step_collector = "Take MEW from THE COLLECTOR",
    collector_intro = {
      "Ah. The young man who closes my Works and stops my crawler.",
      "I collect rare things. You are becoming one.",
      "Let me show you my finest piece - bought from very far away.",
    },
    collector_release = "MEW. Wake up, little prize. We have a guest.",
    collector_phase = "The case's last concentrate floods into MEW!",
    collector_after = "Well played. A collector knows when to close a deal.",
    collector_beaten = { "...You snagged it. Clean.", "Keep it, then. I have other interests now." },
    collector_ko = { "It fell. A pity - it was the gem of the collection.", "No matter. I have other interests now." },
    collector_gone_line = "...",
    thane_go = "Sir - the skiff. Now!",
    collector_escape = { "The bow hatch bangs open on the wind -", "a skiff's engine whines away across the sand." },
    rui_escape = { "They're gone! Out the front, on a skiff...", "WES - look at that tank." },
    got_coat = { "On the dais lies the Collector's long coat, dropped in his hurry.", "WES got the COLLECTOR'S COAT!" },
    lq17_done = "LQ17 THE COLLECTOR'S PRIZE: DONE.",
  },
}
