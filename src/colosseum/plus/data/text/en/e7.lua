-- COLOSSEUM+ RAYQUAZA round 3: original lines of chapter E7 THE GOLEM VAULTS - "The Golem Vaults" (ns "e7"; COLOSSEUM_PLUS.md
-- 3.5 E7, 31.10). All writing is ours; no line comes from the disc.
return {
  kind = "text", lang = "en", ns = "e7",
  lines = {
    title = "The Golem Vaults",
    where = "HIGHMESA's WINDWARD CAMP - ELDER ORWIN by the north rise",
    offer_hint = "Opens once the THREE ELDERS OF THE WIND have passed you: ORWIN knows of a vault in the cold caves under HIGHMESA's north face - and of two more like it.",
    done_hint = "All three vaults are answered for. The golems sleep, or walk with you.",
    orwin_name = "ELDER ORWIN",
    rui_name = "RUI",
    step_ask = "Ask ELDER ORWIN at the WINDWARD CAMP about the ICE VAULT",
    step_ice = "Open the ICE VAULT in HIGHMESA's cold caves (LQ11)",
    step_rock = "Open the ROCK VAULT under the Sable Deep's Sunken Shrine (LQ10)",
    step_steel = "Free the steel golem held in Rustgate's deep lab (LQ12)",
    step_close = "Tell ELDER ORWIN the vaults are answered for",
    orwin_ask = {
      "Before you climb, one more thing the plateau owes you. The ICE VAULT I spoke of - under the north face, in the cold caves.",
      "Our grandparents sealed three vaults like it across Orre, each with a sleeper of living stone, ice or steel. The seals are written in a script no one speaks.",
      "This season a gang of diggers came through - Snagem colours, a woman called RIME leading them. They went into the cold caves and they have not come out.",
      "The way in is the cleft behind the north rise, west of the SINGING CAVE. Take this - the vault-script as the elders remember it. Little of it.",
      "And the other two? The stone one sleeps under the Sable Deep, behind a seal in a drowned shrine. The steel one... a city of rust took it years ago.",
    },
    got_notes = "WES noted the elders' words on the VAULT SCRIPT in the journal.",
    orwin_wait = "The cleft behind the north rise. Read every carving in there before you touch the seal.",
    orwin_progress = "The ice is answered? Good. The stone and the steel remain - the Sable Deep's shrine, and Rustgate's depths.",
    orwin_close = {
      "Ice, stone and steel - all three answered for. Whatever the diggers wanted with them, they will not have it now.",
      "The plateau thanks you twice over, young man. Take these, and walk lightly near sleeping things.",
    },
    reward = "ELDER ORWIN's thanks:",
    e7_done = "E7 THE GOLEM VAULTS: DONE.",
    orwin_after = "The wind is easy tonight. So am I.",
    cleft_sign = { "A cleft in the rock, rimed white.", "Cold air pours out of it like water. (The COLD CAVES)" },
    cleft_shut = { "The cleft is choked with old ice.", "ELDER ORWIN would know if there is a way through." },
  },
}
