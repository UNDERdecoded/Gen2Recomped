-- ROAD-HM round 1 (COLOSSEUM_PLUS.md 41): original lines of the roads' HM sites and hidden areas (ns "roadhm1";
-- road/RoadHm1, road/RoadHm1Sites). Item and POKeMON names come from the player's own disc at run time.
return {
  kind = "text", lang = "en", ns = "roadhm1",
  lines = {
    -- the gates on the roads
    gate_crack_look = { "A boulder jammed into a hollow in the bank. It's riddled with cracks...", "Cool air seeps out around it. One good hit would split it." },
    glint_look = { "A split boulder. Something glints deep inside the seam.", "ROCK SMASH could break it open." },
    tunnel_crack_look = { "Rubble chokes an old tunnel mouth here. The rocks are cracked through.", "A draught comes from the other side." },
    drift_look = "Snow has drifted hard against a dark gap in the rock. It's packed solid as ice.",
    -- R1 SANDCUT CELLAR
    r1_cellar_title = "SANDCUT CELLAR",
    r1_lore = { "Marks are cut deep into the stone: a ladder of lines, a sun, a cup.", "The wash-cutters kept their water here, under the sand, when the wash ran dry." },
    -- R2 OLD WASH CISTERN
    r2_lore = { "A worn plaque: \"PHENAC WATERWORKS - OUTER CISTERN No. 3.\"", "Below it, scratched by hand: \"Sealed when the pipes went to the city.\"" },
    -- R3 EMBER KILN GROTTO
    r3_brazier_look = "A cold iron brazier full of old coals. Soot streaks the rock above it.",
    kiln_door_look = { "A slab of rock closes the kiln's mouth. Soot rings it like a frame.", "The two braziers in the hall must have burned for it once." },
    kiln_door_open = "The slab has ground aside. Warm air breathes out of the kiln.",
    r3_lore = { "A potter's tablet, glazed and fired: \"Two fires to wake the kiln.", "One for the clay, one for the hand that shapes it.\"" },
    r3_holt_name = "RUIN MANIAC HOLT",
    r3_holt_intro = "You found the kiln too? Then you'll know why I never told anyone!",
    r3_holt_after = "Fired clay keeps its shape for a thousand years. I hope I do too.",
    r3_holt_beaten = "These walls were glazed by fire POKeMON, you know. Look at the shine!",
    -- R4 SEALED ADIT
    r4_board = { "A shift board, the chalk long faded: \"No. 4 ADIT - CLOSED.", "Chasm in the lower drift. Two loads of spoil to fill it.\"" },
    -- R5 FERNWATER SPRING
    r5_lore = { "Moss has grown over a carved stone. Under it: a river, a leaf, a hand.", "Someone left a cup of fresh water here, long ago." },
    climb_look = "Handholds are cut into the rock face, worn smooth by old climbers.",
    -- R6 SURVEY BUNKER
    r6_log = { "A survey log, pinned to the wall: \"Day 41. Salt in the pumps again.", "Sealed the stores behind the shutters. The plate opens the west one; the old dynamo runs the east.\"" },
    r6_shutter_look = "A steel shutter, rusted shut. A pressure plate is set in the floor nearby.",
    r6_shutter_b_look = "A steel shutter. A cable runs from it to the old dynamo.",
    r6_dynamo_look = "An old survey dynamo. Its coils are dry, but the casing is intact.",
    -- R8 OLD TOLL VAULT
    r8_lore = { "A brass plate: \"TOLL OF THE TOWER ROAD - PAID IN FULL.\"", "The coffers were walled up when the road went free." },
    r8_roan_name = "VETERAN ROAN",
    r8_roan_intro = "Nobody's come down here since the toll keepers left. Show me what you're carrying!",
    r8_roan_after = "Strong. The road's lucky to have travellers like you.",
    r8_roan_beaten = "The old keepers rolled the coffers behind boulders. Stubborn men.",
    -- R9 SNAGEM STASH
    r9_note = { "A scrap of paper, weighed down with a stone:", "\"Stash the take here. The tunnel to the Dust Road is our way out. - the boss\"" },
    -- ICE RIME HOLLOW
    ice_lore = { "Ice-cutters' marks on the wall: a saw, a sled, a star.", "\"Cold kept, cold sold. Mind the dark.\"" },
    -- the LORE tab (PlusJournal: the ROAD SECRETS survey)
    secrets_title = "ROAD SECRETS",
    secrets_none = "Hidden places lie off the roads: cracked rock, a path that ends, a glint in a seam. None found yet.",
    secrets_total = "Found {n} of {t}",
  },
}
