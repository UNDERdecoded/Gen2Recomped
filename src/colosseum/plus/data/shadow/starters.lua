-- COLOSSEUM+ DEX round 2 (user decision D-DEX4, 2026-12-16): the HOENN STARTERS' main quest. Treecko, Torchic and
-- Mudkip are Shadow POKeMON held by Cipher's BROOD UNIT in a special new area, THE BROOD WORKS (COLOSSEUM_PLUS.md
-- 9 #28, 8 / 10.6): a remnant hatchery that turns stolen EGGS into Shadow POKeMON from the shell. Design data
-- (the plan's own record; read by tests/colosseum_dex2_test.lua); the rooms come with a later build round.
-- Species by the disc's species index (Hoenn = GBA internal order) + `dex`; the Shadow rows are roster.lua sh42-44.
return {
  kind = "mainquest",
  version = 1,
  quests = {
    { id = "MQH", title = "Shadow from the Shell", area = "broodworks", chapter = "I5", credits = "before",
      gate = "Dakim beaten (flag 2678) + the Agate Day-Care open (I4) + badge 2 (STRENGTH)",
      opener = "Della's crate: the Day-Care's shipment of three Hoenn EGGS (a gift from a Hoenn professor to Orre's "
        .. "trainers) is hijacked on R5; the courier's tracks lead into a dry gully east of the Tobin River",
      villains = {
        { id = "thessaly", name = "Admin Thessaly", role = "head of Cipher's Brood Unit (new): hatches stolen EGGS under a Shadow lamp so the POKeMON are born closed" },
        { id = "iska", name = "Brood keeper Iska", role = "the nursery's keeper (new)" },
        { id = "dorne", name = "Brood keeper Dorne", role = "the incubator's keeper (new)" },
        { id = "peons", name = "Brood Unit peons", role = "intake yard and records (Shadow Poochyena, Shadow Spinarak - wild elsewhere)" },
      },
      rooms = {
        { id = "broodworks_yard", title = "Intake Yard", kit = "Cipher lab garage kit + Mt. Battle rock walls", note = "the hijacked courier truck; two peons; a STRENGTH crate opens the side door" },
        { id = "broodworks_hall", title = "Incubator Hall", kit = "lab kit, original incubator racks", note = "HEAT-VENT puzzle: three valves keep the racks warm; turning them in the right order opens the walkway (wrong order: a peon battle)" },
        { id = "broodworks_records", title = "Records Office", kit = "lab office props", note = "the unit's ledger: \"born closed - no purification needed\" (they are wrong); a PC log names the boss" },
        { id = "broodworks_nursery", title = "Nursery", kit = "lab kit + Agate wood fittings", note = "Iska (Shadow Treecko) and Dorne (Shadow Torchic) - one snag each" },
        { id = "broodworks_lamp", title = "The Shadow Lamp", kit = "original lamp machine, Under lights", note = "boss room: Thessaly (Shadow Mudkip ace); the lamp's beam is switched off after the battle" },
      },
      steps = {
        "Della asks Wes to find her stolen shipment (talk at the Day-Care after Dakim)",
        "follow the courier's tracks off R5 to the gully; STRENGTH moves the rockfall",
        "Intake Yard: two peon battles, the courier freed (he gives a SUPER POTION x3)",
        "Incubator Hall: the heat-vent valve puzzle (order from the records' wall chart)",
        "Records Office: the ledger and the PC log",
        "Nursery: Brood keeper Iska (snag Shadow Treecko), Brood keeper Dorne (snag Shadow Torchic)",
        "The Shadow Lamp: Admin Thessaly (snag Shadow Mudkip); the lamp off, the empty shells returned to Della",
      },
      boss = { trainer = "Admin Thessaly", ai = "a disc AI profile (balancing P11)", team = {
        { name = "Mudkip", species = 283, dex = 258, level = 38, shadow = true },
        { name = "Golbat", species = 42, dex = 42, level = 37 },
        { name = "Mightyena", species = 287, dex = 262, level = 37 },
        { name = "Ariados", species = 168, dex = 168, level = 38 },
      }, phase = "at half HP the lamp flares: her POKeMON's Shadow moves gain power for 2 turns (a ColoScript battle hook)" },
      snags = {
        { name = "Treecko", species = 277, dex = 252, level = 36, holder = "Brood keeper Iska", roster = "sh42" },
        { name = "Torchic", species = 280, dex = 255, level = 36, holder = "Brood keeper Dorne", roster = "sh43" },
        { name = "Mudkip", species = 283, dex = 258, level = 38, holder = "Admin Thessaly", roster = "sh44" },
      },
      purification = "normal hearts (Relic Stone); lore: hatched under the lamp, their gauges are SMALL (born closed, never "
        .. "hurt) - each opens after about one road journey with the party; they then evolve as usual (Grovyle / Combusken / "
        .. "Marshtomp and on stay evolution-only)",
      reward = "Della: a LUCKY EGG-style item is NOT given (no new items); she waives the Day-Care fee for the first stay",
      coop = "one Shadow copy per player (2026-12-15)", nuzlocke = "the Brood Works is one area: one of the three (player's choice)",
      randomizer = "the starters are kept; the peons' and Thessaly's other POKeMON go through the trainer pass",
    },
  },
}
