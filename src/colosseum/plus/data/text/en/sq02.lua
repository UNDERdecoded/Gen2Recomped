-- COLOSSEUM+ round 17: original lines of SQ02 "The Quiet Cage" (ns "sq02"; chapter P1).
return {
  kind = "text", lang = "en", ns = "sq02",
  lines = {
    title = "The Quiet Cage",
    where = "THE SNAGEM HIDEOUT - the cage in the store corner off the main hall",
    offer_hint = "Something sits very still in a cage of scrap bars in the store corner off the main hall.",
    done_hint = "MARILL ran off into the canyon. Nobody in the hideout ever asked where it went.",
    cask_name = "SNAGEM GRUNT CASK",
    marill_name = "MARILL",
    step_seen = "Look at the cage in the store corner off the main hall",
    step_berry = "Find something MARILL will eat (the cook's crate in the lounge)",
    step_fed = "Feed MARILL",
    step_out = "Let MARILL out at the south end of the yard",
    cask_hello = {
      "That thing? Collected last week. Buyer comes tomorrow.",
      "Won't eat. Won't make a sound. Fine by me - the quiet ones are less work.",
    },
    cask_dozing = "Mmh... ZZZ... buyer... tomorrow... ZZZ...",
    cask_asleep = "CASK is fast asleep against the wall, snoring.",
    cage_first = {
      "A MARILL in a cage of scrap bars. Its food bowl is full and untouched.",
      "It looks at Wes, then at the wall, and makes no sound at all.",
    },
    cage_hungry = "MARILL won't touch the pellets. Maybe something fresh - the cook keeps a crate of berries in the lounge upstairs.",
    cage_feed = {
      "Wes held out the ORAN BERRY through the bars.",
      "MARILL sniffed it... and ate it in three bites. Its tail gave one small bounce.",
      "Behind them, CASK's chin sank onto his chest.",
    },
    cage_ask = "CASK is dozing. Lift the cage's latch?",
    cage_open = {
      "The latch lifted with a click. MARILL looked at the open door, then at Wes.",
      "Then it padded off down the hall toward the yard, very quietly.",
    },
    cage_wait = "Wes left the latch alone. For now.",
    crate_look = "The cook's crate: ORAN BERRIES, mostly bruised. Nobody in the gang eats them.",
    crate_berry = "Wes took an ORAN BERRY from the cook's crate.",
    crate_empty = "The cook's crate of bruised ORAN BERRIES.",
    release = {
      "MARILL was waiting at the yard's south end, where the canyon road begins.",
      "It looked back once - and bounced off down the canyon, toward the sound of water.",
    },
  },
}
