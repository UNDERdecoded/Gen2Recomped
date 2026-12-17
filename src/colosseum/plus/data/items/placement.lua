-- COLOSSEUM+ ITEMS round 1 (COLOSSEUM_PLUS.md 18.3): WHERE THE ITEMS ARE. Plain data, original; item numbers are
-- references to the player's own item table (the GBA games' numbering), + rows by key (plus/items/PlusItems).
-- Balanced by chapter: I1 (R1 / R2 / Phenac) basics + the OLD ROD, I3 (R4 Rustgate, Pyrite) the stones and the
-- first growth items, I5 (R5 Riverbend) the GOOD ROD and Feebas' berries, I6 (R6 Research Outpost) the LINK
-- CORD, I8 (R8 / R9 / the sea) the SUPER ROD, the sea items and the rest of the TMs; gym leaders 1-4 a TM each.
return {
  -- extra stock appended to the disc mart a + clerk opens (p.mart(n)): ["<quest ns>:<n>"] = { item, ... }
  marts = {
    ["roads2:2"] = { 86, 85, 21 + 288, 27 + 288, 43 + 288, 44 + 288, 46 + 288 }, -- Sable Ranch (R1, I1): REPEL, ESCAPE ROPE, TM21 TM27 TM43 TM44 TM46
    ["towns2:1"] = { 86, 85, 34, 39 },                         -- Phenac Canal Terrace (I1): REPEL, ESCAPE ROPE, ETHER, BLUE FLUTE
    ["roads2:4"] = { 80, 81, 42, 43 },                          -- Cipher Wash Depot (R2, cleared): POKe DOLL, FLUFFY TAIL, BLACK / WHITE FLUTE
    ["roads2:5"] = { 95, 96, 97, 98, 83, 85, 1 + 288, 8 + 288, 28 + 288, 31 + 288 }, -- Rustgate (R4, I3): FIRE / THUNDER / WATER / LEAF STONE, SUPER REPEL, ESCAPE ROPE, TM01 TM08 TM28 TM31
    ["towns2:5"] = { 199, 218, 187, 195 },                      -- Pyrite Scrap Market (I3): METAL COAT, UP-GRADE, KING'S ROCK, EVERSTONE
    ["roads2:6"] = { 83, 35, 144, 159, 164, 3 + 288, 7 + 288, 9 + 288, 18 + 288, 19 + 288 }, -- Riverbend (R5, I5): SUPER REPEL, MAX ETHER, WIKI / CORNN / PAMTRE BERRY, TM03 TM07 TM09 TM18 TM19
    ["roads2:7"] = { 84, 36, 69, 4 + 288, 12 + 288, 40 + 288, 41 + 288, 42 + 288, 45 + 288, 48 + 288, 49 + 288 }, -- Research Outpost (R6, I6): MAX REPEL, ELIXIR, PP UP, TM04 TM12 TM40 TM41 TM42 TM45 TM48 TM49
    ["roads2:8"] = { 84, 85, 35, 2 + 288, 5 + 288, 6 + 288, 11 + 288, 26 + 288, 36 + 288, 37 + 288, 47 + 288 }, -- Tower Road Stop (R8, I8): MAX REPEL, ESCAPE ROPE, MAX ETHER, TM02 TM05 TM06 TM11 TM26 TM36 TM37 TM47
    ["roads2:9"] = { 223, 224, 84 },                            -- Snagem Scrapyard (R9, cleared): METAL POWDER, THICK CLUB, MAX REPEL
    ["roads2:10"] = { 192, 193, 201, 220, 221, 22 + 288, 50 + 288 }, -- Driftwood Isle (sea, I8): DEEPSEATOOTH, DEEPSEASCALE, DRAGON SCALE, SEA / LAX INCENSE, TM22 TM50
    ["towns2:3"] = { 84, 83, 85, 86 },                          -- Saltwind Cove (I8): MAX / SUPER REPEL, ESCAPE ROPE, REPEL
  },
  -- hidden finds in the + caves (road/RoadFinds' A press; spots on the caves' open floor, checked by the test)
  finds = {
    ["plus:r1_hollow"] = { { id = "it1_hollow_moon", x = 130, z = 40, item = 94, hidden = true },
      { id = "it1_hollow_ever", x = -140, z = -60, item = 195, hidden = true } },
    ["plus:r2_grotto"] = { { id = "it1_grotto_sun", x = 100, z = 60, item = 93, hidden = true } },
    ["plus:r4_wellcave"] = { { id = "it1_well_candy", x = 120, z = 0, item = 68, hidden = true },
      { id = "it1_well_rope", x = -120, z = 0, item = 85, n = 2, hidden = true } },
    ["plus:r5_bankcave"] = { { id = "it1_bank_elixir", x = -120, z = 40, item = 37, hidden = true } },
    ["plus:r6_shaft"] = { { id = "it1_shaft_ppmax", x = 100, z = 60, item = 71, hidden = true },
      { id = "it1_shaft_upgrade", x = -100, z = 60, item = 218, hidden = true } },
    ["plus:r8_culvert"] = { { id = "it1_culvert_rock", x = 120, z = 0, item = 187, hidden = true },
      { id = "it1_culvert_candy", x = -120, z = 0, item = 68, hidden = true } },
    ["plus:r9_slot"] = { { id = "it1_slot_moon", x = 120, z = 0, item = 94, hidden = true },
      { id = "it1_slot_ash", x = -120, z = 0, item = 45, hidden = true } },
    ["plus:sea_cave"] = { { id = "it1_seacave_scale", x = 100, z = 60, item = 201, hidden = true },
      { id = "it1_seacave_star", x = -100, z = 60, item = 109, hidden = true } },
  },
  -- people who give an item once (after their own lines): ["<script ref>"] = { id, item / row, n, say, needFlag }
  gifts = {
    ["roads2.line_sable_ranch_folk3"] = { id = "repels", item = 86, n = 3, say = "gift_repel" },
    ["towns2.talk_canal_keeper"] = { id = "old_rod", row = "old_rod", say = "gift_old_rod" },
    ["roads2.line_riverbend_folk1"] = { id = "soothe_bell", item = 184, say = "gift_soothe_bell" },
    ["roads2.line_riverbend_folk2"] = { id = "good_rod", row = "good_rod", say = "gift_good_rod" },
    ["daycare.talk_breeder"] = { id = "everstone", item = 195, say = "gift_everstone" },
    ["roads2.line_research_folk1"] = { id = "exp_share", item = 182, say = "gift_exp_share" },
    ["roads2.line_research_folk3"] = { id = "link_cord", row = "link_cord", say = "gift_link_cord", after = "link_cord_how" },
    ["roads2.line_scrapyard_folk2"] = { id = "amulet_coin", item = 189, say = "gift_amulet_coin", needFlag = "roads2.scrapyard_cleared" },
    ["towns2.talk_old_fisher"] = { id = "super_rod", row = "super_rod", say = "gift_super_rod" },
    ["roads2.line_isle_folk3"] = { id = "lucky_egg", item = 197, say = "gift_lucky_egg" },
  },
  -- the gym leaders' TMs (given right after the badge): [badge] = TM item
  gymTms = { [1] = 39 + 288, [2] = 23 + 288, [3] = 30 + 288, [4] = 34 + 288 },
}
