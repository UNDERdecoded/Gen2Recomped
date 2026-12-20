-- COLOSSEUM+ round 17: original lines of SQ05 "Brigg's Fence" (ns "sq05"; chapter P2).
return {
  kind = "text", lang = "en", ns = "sq05",
  lines = {
    title = "Brigg's Fence",
    where = "R1 THE LONG ROAD - BRIGG at SABLE RANCH",
    offer_hint = "SABLE RANCH's rancher is counting fence posts and coming up short.",
    done_hint = "SABLE RANCH's fence is whole again.",
    brigg_name = "RANCHER BRIGG",
    step_ask = "Talk to BRIGG at SABLE RANCH",
    step_post1 = "Find the fence post blown south of the ranch",
    step_post2 = "Find the fence post blown north-west of the ranch",
    step_post3 = "Find the fence post blown west of the ranch",
    step_back = "Bring the posts back to BRIGG",
    brigg_ask = {
      "Storm took three of my fence posts clean out of the ground. Three! They're out on the flats somewhere.",
      "Without them the Ponyta'll be in Phenac by morning. Find them for me? South and west - that's how the wind blew.",
    },
    brigg_wait = "Three posts, out on the flats south and west. I'll be here, holding the fence up with my bare hands.",
    found_post = "A fence post, half buried in the sand. Wes pulled it out and carried it back to the fence line.",
    brigg_thanks = {
      "All three! The fence stands. You know, a ranch owes a debt like that.",
      "We raise more than Ponyta here. I've a ZIGZAGOON that finds everything we drop and a SANDSHREW that digs the fence holes. Take one - they want to travel.",
    },
    brigg_pick = "Which one?",
    pick_zig = "ZIGZAGOON",
    pick_shrew = "SANDSHREW",
    brigg_full = "You've a full team and nowhere to keep another. Come back when there's room.",
    got_zig = "Wes received a ZIGZAGOON from BRIGG!",
    got_shrew = "Wes received a SANDSHREW from BRIGG!",
    brigg_after = "Fence is holding. Ponyta are home. Good day, all told.",
  },
}
