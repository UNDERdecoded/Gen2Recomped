-- COLOSSEUM+ POSTGAME round 1: original lines of chapter E1 "After the Tower" (ns "e1"; COLOSSEUM_PLUS.md 3.5).
-- All writing is ours; no line comes from the disc.
return {
  kind = "text", lang = "en", ns = "e1",
  lines = {
    title = "After the Tower",
    where = "THE OUTSKIRT STAND - by the old fuel tanks",
    offer_hint = "After the credits. A mail from someone who used to work Cipher's radios.",
    done_hint = "Cipher is gone. What it left behind is not. SABLE is waiting to talk RECOVERY.",
    sable_name = "SABLE",
    rui_name = "RUI",
    della_name = "DELLA, AGATE DAY-CARE", -- postgame8
    mail_pen_subject = "The second pen", -- postgame8
    mail_pen_body = "Wes, dear - Della at the AGATE DAY-CARE. With the tower gone the roads are safe enough that folk are bringing their POKeMON back to us, so the SECOND PEN is fenced and open for good: leave two POKeMON with us any time. If BRAM's planks already put it up for you, then this is only a thank-you. Come and see the yard.", -- postgame8
    mail_tower_subject = "Not all of it fell",
    mail_tower_body = "Wes - this is SABLE. I worked Cipher's radios once; now I listen to them for nobody. The tower fell, but some of them walked away from it, and they are not hiding. They are collecting. Every Shadow POKeMON you could not save, they mean to find first. Meet me at the OUTSKIRT STAND, by the old fuel tanks. Come soon.",
    step_radio = "Go back to the OUTSKIRT STAND, where it started",
    step_meet = "Meet SABLE by the Stand's old fuel tanks",
    radio_news = {
      "The diner's radio crackles over the wind: \"...REALGAM TOWER... the man the whole region trusted... CIPHER's leader, under arrest...\"",
      "\"...Orre's police say the danger is over. The PHENAC STADIUM reopens this weekend...\"",
    },
    rui_radio = {
      "\"The danger is over.\" They keep saying that.",
      "Wes... the POKeMON we couldn't snag in time. The ones that got knocked out and carried off. Where do you think they are now?",
    },
    sable_intro = {
      "You came. Good. Keep your voice down - the trucks out here have ears.",
      "The tower took the heads off Cipher. Not the hands. A few dozen of the people who ran its cells walked out of Realgam the night it fell, with keys, and lists, and cages.",
      "They call themselves the RECOVERY SQUAD. They're recovering Cipher's property. Their word.",
    },
    sable_count = {
      "I've read their manifests. They have a list of every Shadow POKeMON that left a battle without a SNAG BALL around it. {n} of them are yours - {names}...",
      "Knocked out, never snagged. Their hearts are still shut. The squad means to sell them on before anyone opens them.",
    },
    sable_count_none = {
      "I've read their manifests. They keep a list of every Shadow POKeMON that left a battle without a SNAG BALL around it - and the ones they've made since.",
      "Your name isn't on many of those lines. That makes you the only trainer in Orre they're afraid of.",
    },
    sable_brask = {
      "The one giving the orders is BRASK. If you were ever in the RUSTGATE MINE, you've met him - he always finds the back door.",
      "He runs eight CELLS across Orre, hidden in plain sight. I know where the first one is. Every cell you crack will have its own ledger, and the ledgers will point to the next.",
    },
    rui_sable = "Then we open them one by one. Every cage. All the way to BRASK.",
    sable_gift = "Take these. You'll be snagging some of them twice.",
    sable_next = "When you're ready, talk to me again. I'll show you the first door.",
    sable_after = "The squad's moving. So should we.",
  },
}
