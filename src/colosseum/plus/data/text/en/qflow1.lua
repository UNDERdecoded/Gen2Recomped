-- COLOSSEUM+ CPLUS-QUESTFLOW-1 (-- cpqflow1): the ANNOUNCE MAILS (plus/ux/QuestGivers) - the P*DA mail that gives each quest
-- whose start is not a person's talk, at its story moment. Keys <quest>_from / _subj / _body. Original text.
return {
  kind = "text", lang = "en", ns = "qflow1",
  lines = {
    camp1_from = "ORRE RANGER POST", camp1_subj = "Poacher camps",
    camp1_body = { "Trainers on the open roads: the RUSTFANG RING has set up poacher camps along the routes.",
      "Every camp keeps a POKeMON caged. If you pass one, break it up and free what they took." },

    cpaerie2l_from = "DIRECTOR KAEL", cpaerie2l_subj = "Rimewatch Station",
    cpaerie2l_body = { "{player}, my station stands beside the AERIE II's tether on the ice road.",
      "Our trackers found the sixteen. Bring back what you recover and we will log it. The door is open." },

    cpwreck_from = "SABLE FLATS RADIO", cpwreck_subj = "Road closed",
    cpwreck_body = { "Bulletin: a salvage company has closed a road into the deep desert past the Sable Flats.",
      "Old riders say something fell from the sky out there. Travelers are asked to keep clear." },

    dnraid_from = "PHENAC TOWN WATCH", dnraid_subj = "Cipher raids",
    dnraid_body = { "Cipher's leftover cells have started raiding town shops.",
      "When a raid is on, the shop's people will tell you where they went. Any help is welcome." },

    e13_from = "SCOUT NIX", e13_subj = "The crawler's loop",
    e13_body = { "THANE's shipping ledger names a sand-crawler's loop: the SCOURED FLATS, off R1's long road.",
      "Meet me out on the flats. Whatever THANE shipped, it rides on that crawler." },

    e14_from = "SCOUT NIX", e14_subj = "Subject 150",
    e14_body = { "SUBJECT 150 broke out of the Collector's tank and fled west, into the glass storms off R1.",
      "Hunters are already moving. The GLASS FLATS on R14 is where its trail starts." },

    i9_from = "ASSAYER DELL", i9_subj = "My son Tomas",
    i9_body = { "Somebody is buying up every glowstone in Orre.",
      "My boy TOMAS went up the old BRIGHTVEIN claim off the Mine Road and never came back. Please, {player} - find him." },

    lq04_from = "GEOLOGIST HALE", lq04_subj = "The shaft below",
    lq04_body = { "The FURNACE KEY opens the hatch under CINDERSTEP's volcano.",
      "Whatever is pulling the wells dry is down that shaft. Go carefully - the heat climbs fast." },

    lq05_from = "CAPTAIN ONDRA", lq05_subj = "Divers in black",
    lq05_body = { "Divers in black suits keep going down past the end of the Gull Trench, where the seabed drops into the deep.",
      "My boats can't follow. If you can dive, the shelf at the trench's end is where they vanish." },

    lq07_from = "SALTWIND HARBOR", lq07_subj = "The outer reef",
    lq07_body = { "LATIAS has been restless since the netting yard. It keeps looking out past the Isles, toward the outer reef.",
      "The Wreck Reef is out there. Take a boat from the Isles." },

    lq08_from = "SALTWIND HARBOR", lq08_subj = "Black sky",
    lq08_body = { "Past GANNET ISLE the sky has been black for days.",
      "RELL says CAPTAIN MORROW's ship sits out there in the Whirl Shoals. Nobody who sailed in has come back." },

    lq09_from = "ELDER ORWIN", lq09_subj = "The roost",
    lq09_body = { "The founders' SKY CHART names a ROOST on a spire above HIGHMESA.",
      "An airship is tied to its crown and something up there is screaming. Climb the spire, {player}." },

    lq10_from = "ELDER ORWIN", lq10_subj = "The Rock Vault",
    lq10_body = { "The seal in the Sunken Shrine will answer you now.",
      "Behind it lies the ROCK VAULT. What sleeps there was sealed away for a reason - be ready." },

    lq11_from = "ELDER ORWIN", lq11_subj = "The Ice Vault",
    lq11_body = { "My ice vault, or the seal in the DEEP RIME that the RIME KEY answers - the same vault, two doors.",
      "Dress warm. The caves below are colder than anything above." },

    lq12_from = "INSPECTOR ODELL", lq12_subj = "The old shaft",
    lq12_body = { "The OLD SHAFT goes down to a level that isn't on any mine plan.",
      "BRASK's last men are down there - and whatever VOSSLER is keeping. I'll be at the shaft head." },

    lq14_from = "ODA (RADIO)", lq14_subj = "The fallen star",
    lq14_body = { "The star that fell in Starfall Basin did not stay there. MARRICK's crew took it up - to the MOON.",
      "There's a launch site on R3 that can follow. Come to the yard if you want a seat." },

    raid_from = "CINDERSTEP WATCH", raid_subj = "The violet beacon",
    raid_body = { "A violet beacon hums on Cinderstep's middle terrace.",
      "Something dark answers when it is lit. Strong trainers only." },

    sq04_from = "SABLE FLATS RELAY", sq04_subj = "Relay hut silent",
    sq04_body = { "Automatic notice: the SABLE FLATS RELAY HUT's radio has gone quiet.",
      "Its generator may be out of fuel. Travelers on the Long Road are asked to check." },

    sq06_from = "CORRA VELL", sq06_subj = "Trail marks",
    sq06_body = { "The old drivers marked the Long Road with stacked-stone cairns.",
      "Three still stand, if you look. Find them - each one points the old way." },

    sq11_from = "CORRA VELL", sq11_subj = "One more egg",
    sq11_body = { "One of my eggs rolled out of the crate out on the trail.",
      "I think it went into an antlion pit near DACE's camp. Dig it out if you can?" },

    sq16_from = "ILKA", sq16_subj = "In the tunnels",
    sq16_body = { "Something is crying in the Waterworks' service tunnels.",
      "It sounds small and scared. Could you look while you're down there?" },

    sq21_from = "WHIT", sq21_subj = "Duking's ledger",
    sq21_body = { "DUKING wants Cipher's books out of the Rustgate Mine.",
      "Their lab desk is deep inside. Bring the books back and Duking will owe you." },

    sq46_from = "ESKER", sq46_subj = "Rematch",
    sq46_body = { "The squad's cell bosses want a straight rematch. No tricks this time.",
      "The board at the Stand lists who is waiting." },

    sq50_from = "GEOLOGIST HALE", sq50_subj = "Dry wells",
    sq50_body = { "The containment hall's drain is ours now.",
      "Reopen the valves for the town wells and the water will come back." },

    sq51_from = "GEOLOGIST HALE", sq51_subj = "Heat shimmer",
    sq51_body = { "Down the shaft under the INNER VOLCANO the air shimmers in odd places.",
      "Mark each hot spot you find for my survey." },

    sq52_from = "GEOLOGIST HALE", sq52_subj = "Kessit's notes",
    sq52_body = { "KESSIT left notes all over that magma lab.",
      "Gather them. I want to know what he was doing to the volcano." },

    sq57_from = "SEFA", sq57_subj = "First light",
    sq57_body = { "Come to the RELIC CIRCLE when you can.",
      "The first lesson of the light begins there. I will be waiting." },
  },
}
