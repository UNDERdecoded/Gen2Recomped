-- COLOSSEUM+ round 17: original lines of SQ04 "Relay Hut Fuel" (ns "sq04"; chapter P2).
return {
  kind = "text", lang = "en", ns = "sq04",
  lines = {
    title = "Relay Hut Fuel",
    where = "R1 THE LONG ROAD - the relay hut's generator",
    offer_hint = "The SABLE FLATS RELAY HUT's radio has gone quiet.",
    done_hint = "The relay hut's radio is back on the air.",
    step_ask = "Look at the relay hut's generator",
    step_can = "Get a fuel can from the convoy at the SABLE DRIFT",
    step_fill = "Fill the relay hut's generator",
    gen_dry = {
      "The relay hut's generator: bone dry. Without it, the radio mast is just a pole.",
      "The keeper's note on it says: CONVOYS CARRY SPARE FUEL - ASK.",
    },
    gen_wait = "The generator's tank is empty. The convoy at the drift carries spare fuel.",
    gen_fill = {
      "Wes poured the fuel in. The generator coughed, coughed again - and ran.",
      "Inside the hut the radio crackled: \"...Stand to relay, Stand to relay, do you read...\"",
      "The keeper left a NUGGET on the generator, wrapped in a note: FOR THE FUEL.",
    },
    gen_running = "The generator hums. The radio mast's lamp blinks red.",
    can_buried = "HALE's truck carries fuel cans - but they're under the sand with the rest of it.",
    can_take = "HALE waved Wes over: \"Take a can - the relay keeps us all alive out here.\" Wes took a FUEL CAN.",
  },
}
