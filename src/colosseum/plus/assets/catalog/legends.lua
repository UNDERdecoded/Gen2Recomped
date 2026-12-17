-- COLOSSEUM+ asset library (LEGENDS round 4): rail pieces for the legendary quests' freight line (LQ03 IRONHOLLOW
-- RAIL DEPOT, THE UNDER B4) - CUT DEFINITIONS only (COLOSSEUM_PLUS.md 17). Every piece is cut AT RUN TIME from the
-- player's own imported cache (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
--   * the Outskirt Stand's corrugated FREIGHT CARS (S1_out, the two coupled boxcars west of the locomotive);
--   * the Under subway's TRAIN (M4_subway_B3: the three-car blue train on the lower track) and one car of it;
--   * the subway track's SLEEPERS (M4_subway_B3: eight tie pairs, 20 u apart - laid end to end every 160 u they make a
--     continuous track bed; the steel rails over them are legends/LegendLook `rails`).
return {
  kind = "pieces", theme = "legends", title = "Legendary quests: rail", room = "S1_out",
  list = {
    { id = "boxcar_a", title = "Freight car (corrugated)", tags = { "train", "car", "freight", "boxcar", "rail" }, coll = { "box", w = 34, d = 34 },
      box = { -181, -1, -67, -146, 34, -32 } },
    { id = "boxcar_b", title = "Freight car (corrugated, b)", tags = { "train", "car", "freight", "boxcar", "rail" }, coll = { "box", w = 40, d = 40 },
      box = { -223, -1, -74, -181, 34, -32 } },
    { id = "subway_train", title = "Subway train (three cars)", tags = { "train", "subway", "car", "rail", "under" }, room = "M4_subway_B3",
      coll = { "box", w = 158, d = 28 }, box = { -110, -14, -26, 50, 26, 6 } },
    { id = "subway_car", title = "Subway car", tags = { "train", "subway", "car", "rail", "under" }, room = "M4_subway_B3",
      coll = { "box", w = 60, d = 28 }, box = { -111, -14, -26, -50, 26, 6 } }, -- (the lead car: body, bogies, the front coupler)
    { id = "track_ties", title = "Track sleepers (8 ties, 160 u)", tags = { "rail", "track", "sleeper", "tie", "under" }, room = "M4_subway_B3",
      coll = "none", mats = { 28 }, box = { -105, -17.5, -21, 49, -15.5, 1 } },
  },
}
