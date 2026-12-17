-- COLOSSEUM+ asset library (DISC HUNT round 1, 2026-12-17): more of REALGAM TOWER and the CIPHER LAB - CUT DEFINITIONS
-- only (COLOSSEUM_PLUS.md 17, 17.21). Every piece is cut AT RUN TIME from the player's own imported cache
-- (assets/Pieces.lua): a disc room NAME and a box in that room's units; no disc data here.
--   * D4_out_2 (Realgam's front, the "ride room"): the dome ENTRANCE PLAZA with its two statue fountains, urn lamps and
--     posts; the GLASS TUBE corridors (one bay = two ribs and the glass between, 70 u) and the TUBE HUB (the white dome
--     where four tubes meet) - the tubes the ride capsule runs through;
--   * D4_tower_2F (the tower's capsule hall): the stepped capsule PEDESTAL, the CAPSULE on it, the glass PILLARS;
--   * D1_labo_B1 (the Cipher lab's warp floor): the round lab POD over its floor well.
-- The ANIMATED sets of these rooms (the UFO platform, the tube capsule lift, the dome doors and shutters, the lab's
-- glass doors and terminals) are placed BY REFERENCE through plus/dischunt/DiscSets (their own clips), not cut here.
return {
  kind = "pieces", theme = "realgam2", title = "Realgam: tubes, plaza, tower hall", room = "D4_out_2",
  list = {
    { id = "tube_run", title = "Glass tube (hub to hub, 690 u)", tags = { "tube", "tunnel", "glass", "realgam" }, pick = "tris", coll = "none",
      box = { 55, -16.5, -20.5, 745, 18.5, 20.5 } },
    { id = "tube_hub", title = "Tube hub dome", tags = { "tube", "dome", "hub", "realgam" }, coll = { "cyl", r = 40 },
      box = { -62, -16.5, -62, 62, 43, 62 } },
    { id = "dome_plaza", title = "Dome entrance plaza", tags = { "plaza", "entrance", "floor", "realgam" }, coll = "none",
      box = { -111, -21, 15, 111, 21, 216 } },
    { id = "statue_fountain", title = "Statue fountain", tags = { "statue", "fountain", "planter", "realgam" }, coll = { "cyl", r = 13 },
      box = { -64, -21, 107, -26, 21, 145 } },
    { id = "urn_lamp", title = "Urn lamp", tags = { "lamp", "urn", "realgam", "light" }, coll = { "cyl", r = 6 },
      box = { -97, -3, 73, -83, 10, 87 } },
    { id = "plaza_post", title = "Plaza post", tags = { "post", "bollard", "realgam" }, coll = { "cyl", r = 3 },
      box = { -37, -1, 53, -31, 13, 59 } },
    { id = "capsule_pedestal", title = "Capsule pedestal (stepped)", tags = { "pedestal", "stairs", "tower", "realgam" }, room = "D4_tower_2F",
      coll = { "cyl", r = 28 }, box = { -31, -1, 9, 31, 18, 67 } },
    { id = "tower_capsule", title = "Tower capsule", tags = { "capsule", "tower", "realgam" }, room = "D4_tower_2F", coll = { "cyl", r = 10 },
      box = { -10.5, 28.5, 29.5, 10.5, 44.5, 50.5 } },
    { id = "glass_pillar", title = "Glass pillar", tags = { "pillar", "glass", "column", "realgam" }, room = "D4_tower_2F", coll = { "cyl", r = 6 },
      box = { -41.5, 14, -81.5, -28.5, 69, -68 } },
    { id = "lab_pod", title = "Lab pod", tags = { "pod", "lab", "machine", "cipher" }, room = "D1_labo_B1", coll = { "cyl", r = 11 },
      box = { 72, -19, 34, 97, 46, 59 } },
  },
}
