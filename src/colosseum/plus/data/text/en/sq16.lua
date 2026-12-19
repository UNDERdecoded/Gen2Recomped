-- COLOSSEUM+ LEGENDS round 6: original lines of side quest SQ16 "Pipe Dreams" (ns "sq16", chapter I2). Our own writing.
return {
  kind = "text", lang = "en", ns = "sq16",
  lines = {
    title = "Pipe Dreams",
    where = "the PHENAC WATERWORKS - the service tunnels' west bore",
    offer_hint = "Something is crying in the Waterworks' service tunnels.",
    done_hint = "The LOTAD from the drain travels with Wes now.",
    step_found = "Find what is crying in the tunnels' west bore",
    step_crate = "Shift the crate off the drain (a FIGHTING-type POKeMON can move it)",
    step_freed = "Help the LOTAD out of the drain",
    found = { "A small cry from the drain at the foot of the wall... a LOTAD is wedged in the drain mouth.", "A fallen crate pins the drain's cover down. The LOTAD can't get out." },
    crate_look = "A heavy crate has fallen across the drain's cover.",
    crate_hint = "A FIGHTING-type POKeMON could shift it.",
    crate_done = "The crate lies in pieces beside the drain.",
    free = "Wes lifts the drain's cover. The LOTAD wriggles free and shakes the water off its leaf.",
    joined = "The LOTAD hops after Wes. It wants to come along!",
    full = "The LOTAD settles by the drain to wait.",
    joined_pc = "Wes's party is full - the LOTAD was sent to the PC.",
  },
}
