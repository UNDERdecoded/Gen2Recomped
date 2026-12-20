-- COLOSSEUM+ GROUDON round 1: original lines of the KEY QUEST "The Furnace Key" (ns "lq04k"; LQ04's area key, the FURNACE
-- KEY - COLOSSEUM_PLUS.md 8 keys, 22). All writing is ours; no line comes from the disc.
return {
  kind = "text", lang = "en", ns = "lq04k",
  lines = {
    title = "The Furnace Key",
    where = "CINDERSTEP - EMBER CAVE's INNER VOLCANO, the deep point",
    offer_hint = "Opens after the credits once the RECOVERY SQUAD's work is done (E2): SABLE's last lead was the failing wells. A geologist has been reading the ground under CINDERSTEP.",
    done_hint = "The FURNACE KEY turns the remnant's shaft hatch at the INNER VOLCANO's deep point.",
    hale_name = "GEOLOGIST HALE",
    cindra_name = "LOOKOUT CINDRA",
    step_ask = "Ask GEOLOGIST HALE what she found at the INNER VOLCANO's deep point",
    step_grate = "Put out the crew's FLAME GRATE on the span (a WATER-type POKeMON can douse it)",
    step_cindra = "Get past the crew's LOOKOUT at the deep point",
    step_key = "Take the hatch's FURNACE KEY from the LOOKOUT",
    hale_intro = {
      "Mind the edge, it's hotter than it looks. HALE - I survey for the EMBER STATION.",
      "Every well from Phenac to the Outskirt Stand is dropping. Not drying - DROPPING. Something under Orre is pulling the heat down and the water after it.",
      "I followed the pull here. See that steel hatch at the deep point? Somebody bolted a shaft into the volcano's throat. Recently.",
      "White coats come and go with a lookout on the hatch. She keeps the key on her belt, and they've lit a flame grate across the span so nobody follows.",
      "If you can get across, get that key. I'll keep my instruments on the ground.",
    },
    hale_grate = "That grate is fed from below - the gas won't run out. Something that throws water would choke it.",
    hale_cindra = "The lookout's at the hatch. She won't hand anything over for asking.",
    hale_key = {
      "The FURNACE KEY... stamped with the same mark as the hatch. And a name scratched on the back: KESSIT.",
      "Dr. KESSIT. He wrote half the papers on caldera heat before the Cipher years, then dropped out of sight.",
      "If he's down there, he isn't studying the volcano. He's feeding on it.",
    },
    hale_down = "The hatch is yours. Go carefully - and if the ground starts to sing, don't stand still.",
    hale_wait = "My needles haven't settled since you went down. Whatever's at the bottom is still pulling.",
    -- the grate, the hatch
    grate_look = "A FLAME GRATE welded across the span. Blue fire roars up through its bars, fed by a hose that runs down into the rock.",
    grate_hint = "A WATER-type POKeMON could douse it.",
    grate_done = "The flames hissed out in a cloud of steam. The grate's bars glow, then go dark.",
    grate_after = "The grate is cold and black. Steam still curls off the bars.",
    hatch_shut = { "A heavy steel hatch, bolted into the rock of the deep point. A red lamp burns on a post beside it.", "It's locked. Warm air leaks round its rim." },
    hatch_locked = "The hatch is locked. The lookout watching it must carry the key.",
    cindra_key = {
      "...Take it, then. The FURNACE KEY.",
      "But you won't like what's under there. Nobody comes up the shaft the way they went down. Not since the DOCTOR woke it.",
    },
    got_key = "{player} received the FURNACE KEY! It went into the KEY ITEMS pocket.",
    key_turns = "The FURNACE KEY turns in the hatch's lock. Below, a cage lift rattles in the dark.",
    hatch_open = "The hatch stands open over the shaft. Heat rolls up out of it.",
    -- the trainer
    cindra_intro = "Back off the deep point! The DOCTOR's shaft is off limits - and you just put out my grate!",
    cindra_after = "Tch. The heat in this place makes everyone slow...",
    cindra_beaten = "Fine! You want down there so badly? Then go.",
  },
}
