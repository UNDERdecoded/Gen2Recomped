-- ADVENTURE RED'S JOURNAL: which chapter the player is in and what to do next.
-- It saves nothing of its own.  Every row is answered from the story flags the ROM's own scripts set (the flag beside
-- each chapter's title card and "End of ..." card), so it is right on any save, also one made before the journal existed.
--
-- MAIN chapters follow one another: a chapter is over when its own end flag is set, or when any later chapter has begun
-- (that also covers a game started with "skip the Kanto Saga").  BONUS chapters are free: `from` is the main chapter from
-- which each can be played, `on` / `off` the flags of its two cards.  How to play each one is in AdventureRedBonusGuide.lua.
local M = {}

-- THE ORANGE ISLANDS ARE NOT FINISHED YET.  While this is false the journal calls them "coming soon", the new game asks
-- neither of its two questions (src/ui/AdventureRedStart.lua) and the harbour does not open the saga's first scene
-- (Gen3ScriptVM.compile).  Set it to true and all of it comes back.
M.ORANGE_READY = os.getenv("POKEPORT_ORANGE") == "1"   -- (only the test routes set it)
M.ORANGE_DOOR = "S08CA262"          -- Vermilion Harbour: "Orange Archipelago Saga, Chapter 1"
M.SOON = "The Orange Islands saga is still being made. It opens in a later version."

-- { title, begun, over, what to do, steps = { { flag, what to do until it is set }, ... } }
M.KANTO = {
  { "Phantom Pokémon", nil, 0x2A, "Follow Green into the forest west of Pallet Town and look for the phantom Pokémon." },
  { "Missing Pokémon", 0x2A, 0x40, "Visit Prof. Oak's Lab in Pallet Town, then search Route 1 and Viridian City for the Pokémon that got away." },
  { "Saving Kangaskhan", 0x40, 0x42, "Explore Viridian Forest, north of Viridian City. A Kangaskhan there is in trouble." },
  { "Electric Rodent", 0x42, 0x56, "Go on to Pewter City. A Pikachu is stealing from its shops: catch it." },
  { "Boulder Badge", 0x56, 0x50B, "Win Pewter City's tournament at the Gym, then beat Brock. Ask Brent outside the Gym how it works." },
  { "Mount Moon", 0x50B, 0x6A, "Head east along Route 3 and cross Mt. Moon with Misty. Team Rocket is inside." },
  { "Cascade Badge", 0x6A, 0x7E, "Reach Cerulean City, train with Misty at her house and win the Cascade Badge at the Gym." },
  { "S.S. Anne Robbery", 0x98, 0x9A, "Go south to Vermilion City. Officer Jenny is looking for stolen Pokémon: search the S.S. Anne." },
  { "Bike Contest", 0x9A, 0xC3, "Enter the bike contest east of Vermilion City, on Route 11, and ride it to the end." },
  { "Lavender Tower", nil, 0xD1, "In Lavender Town, find out what haunts the Pokémon Tower. Koga waits near the top." },
  { "Wartortle Wars", 0xD1, 0xFB, "Go west to Celadon City and find the girl who sells fake goods: Blue and her Wartortle." },
  { "Breaking In", 0xFB, 0x112, "Get a uniform from the Grunt southeast of the Game Corner, wear it (Fashion Box) and enter the hideout." },
  { "Mew Hunt", 0x112, 0x10D, "Return to the Game Corner, then look for Mew near the Celadon Gym." },
  { "Ninetale Tails", 0x10D, 0x121, "Follow the Porygon west of Celadon, north along Route 16." },
  { "Eeveelution", 0x121, 0x126, "Speak to Erika in the Celadon Gym, get HM01 Cut and find the runaway Eevee on Route 17." },
  { "Rainbow Badge", 0x126, 0x823, "Beat the Trainers of the Celadon Gym, then Erika, for the Rainbow Badge." },
  { "Molten Magmar", 0x15E, 0x15F, "The Pewter Museum is burning. Go there and deal with the Magmar inside." },
  { "Deep Sea Search", 0x163, 0x166, "Find HM03 Surf under the sea near Fuchsia City. A Dragonite takes it: corner it with Misty." },
  { "Articuno", 0x167, 0x172, "Surf to the Seafoam Islands and climb to Articuno. Team Rocket wants it as well." },
  { "Volcano Badge", 0x174, 0x17D, "Help Blaine on Cinnabar Island against Team Rocket.", {
    { 0x175, "Speak to Blaine on Cinnabar Island." }, { 0x177, "Blaine needs three things. Find the Volcanic Rock in the volcano." },
    { 0x178, "Pick the Flame Petals near Blaine." }, { 0x179, "Collect the Dry Leaves." }, { 0x17A, "Bring the three things to Blaine." },
    { 0x17E, "Climb the volcano and face Moltres." }, { 0x17D, "Meet Blaine again and win the Volcano Badge." } } },
  { "Pallet Heroes", 0x17D, 0x1A9, "Go home to Pallet Town, then to Saffron City, which is behind a barrier.", {
    { 0x1A6, "Return to Pallet Town. Something is wrong there." }, { 0x1AD, "Look round the empty town, then go to Route 7, west of Saffron City, and look through the barrier." }, { 0x1A9, "Follow the trace of the Mr. Mime who holds the barrier." } } },
  { "Mime Game", 0x1A9, 0x1AE, "Break the invisible wall round Saffron City and enter from Route 7." },
  { "Saffron City", 0x1B1, 0x1BA, "Meet Delia in Saffron City, visit the Gym and the Dojo, then find a way into Silph Co." },
  { "Hero vs Villain", 0x1BA, 0x825, "Climb Silph Co. and stop Team Rocket.", {
    { 0x1BC, "Find the switch behind the painting that opens the barricade." }, { 0x1C0, "Find the Card Key." }, { 0x1C1, "Open the door the Card Key fits." },
    { 0x1D6, "Go on to Sabrina." }, { 0x824, "Face Koga for the Soul Badge." },
    { 0x1DA, "Find the Voltorb that feeds the fence." }, { 0x822, "Face Lt. Surge for the Thunder Badge." },
    { 0x1E4, "Reach the Plate Device behind the last door." }, { 0x825, "Beat Sabrina for the Marsh Badge." } } },
  { "Zapmolcuno", 0x825, 0x1E9, "Beat the three legendary birds in Silph Co., then the thing they become on the roof.", {
    { 0x1E6, "Beat Articuno, Zapdos and Moltres." }, { 0x1E7, "Fight Zapmolcuno on the roof." }, { 0x196, "End the fight for Silph Co." }, { 0x1E9, "Speak to John Silph, then say goodbye to the others." } } },
  { "Unknown Dungeon", 0x1FF, 0x1FD, "Go to Cerulean City and find Mewtwo in the caves northwest of it.", {
    { 0x1FF, "Visit Bill north of Cerulean City, then the caves." }, { 0x201, "Search the caves for Mewtwo." }, { 0x208, "Meet Blaine in the caves." },
    { 0x20C, "Follow Mewtwo deeper and cross the maze." }, { 0x1FD, "Face Mewtwo once more, then leave with Blaine." } } },
  { "Yellow's Gift", nil, 0x1EE, "A girl named Yellow is missing. Ask her parents in Viridian City, then search Viridian Forest.", {
    { 0x226, "Look at the pool in Viridian Forest and drive off the Arbok." }, { 0x1EE, "Bring Yellow home." } } },
  { "Team Rocket", 0x10D8, 0x22B, "Viridian City's Gym is open again. Its Leader is waiting.", {
    { 0x10D8, "Enter the Viridian Gym." }, { 0x229, "Cross the slide panels to the Gym Leader." }, { 0x22A, "Get your Pokémon back in the four corners, then beat Giovanni." }, { 0x22B, "Return to your friends." } } },
  { "Indigo League", 0x22C, 0x241, "Go west along Route 22 to the Indigo League.", {
    { 0x22D, "Speak to Jasmine on Route 22." }, { 0x22E, "Hear the rules from Officer Jenny inside." }, { 0x234, "Beat all Trainers of Block C on Route 23." },
    { 0x238, "Cross Victory Road to the Indigo Plateau." }, { 0x240, "Win your matches at the Plateau. Speak to your friends between them." },
    { 0x245, "Watch the other match." }, { 0x59B, "Win the final." }, { 0x241, "Take part in the ceremony." } } },
}

M.ORANGE = {
  { "Thrill Ride", 0x282, 0x28D, "Show Captain Cook at Vermilion's pier your Ticket and board the blimp." },
  { "Professor Ivy", 0x28D, 0x2A0, "Explore Valencia Island and visit Prof. Ivy." },
  { "Wildlife Park", 0x2A0, 0x2A3, "Go to the Wildlife Park on Tangelo Island." },
  { "Jailbreak", 0x2A3, nil, "Break out of Team Rocket's cells with Blue and get your Pokémon back." },
  { "Mikan Island Gym", 0x2C4, 0x2C6, "Travel to Mikan Island and take Cissy's Gym challenge." },
  { "Drowsing Drowzee", 0x2DA, 0x2DB, "Travel to Kinkan Island, where everybody is falling asleep." },
  { "Pink Rhyhorn", 0x2F3, 0x2F6, "Find the pink Rhyhorn on Pinkan Island." },
  { "Red Moon", 0x306, 0x303, "Explore the Kabuto cave on the next island." },
  { "Freak Show", 0x311, 0x314, "Watch the Pokémon show on Kinnow Island, then speak to its actors." },
  { "International Police", 0x347, 0x355, "The lake on Key Lime Island is poisoned. Find the Remeyo Weed that cures its Shellder." },
  { "Navel Island Gym", 0x363, 0x36C, "Climb Mt. Navel on Navel Island and win Danny's Gym challenge." },
  { "Snoring Snorlax", 0x36D, 0x377, "A Snorlax eats Grapefruit Island bare. Find a way to stop it." },
  { "The Grand Plan", 0x39B, 0x397, "Green is held in a cave on Murcott Island. Free him." },
  { "Royal Battle", 0x3A9, 0x3BE, "Take part in the festival on Mandarin Island." },
  { "Empathy", 0x3BE, 0x3CD, "Speak to Green at Mandarin's port, sail to Trovita Island and win over its Gym Leader Rudy." },
  { "Fair Child", 0x3E3, 0x3E4, "Meet Ash and Delia on Fairchild Island and join their picnic." },
  { "Bush Fire", nil, 0x3FA, "The forest is burning. Find Martin and beat Team Rocket's Grunts." },
  { "Urgent Supplies", 0x405, 0x1007, "Butwal Island's Pokémon Center runs short. Bring the supplies." },
  { "Killer Hotel", 0x1018, 0x1021, "Stay at Kumquat Island's hotel, then face Luana." },
  { "Rampage", 0x1030, 0x103D, "Rudy calls: the Pokémon of Trovita Island are raging in a storm. Go there." },
  { "Coma", 0x103D, 0x105D, "Prof. Ivy is in trouble on Valencia Island." },
  { "Missingno", 0x105D, 0x103E, "Find the way out of the broken world." },
  { "Always Behind You", 0x103E, 0x1078, "Return to Kumquat Island and take Route 13." },
  { "Orange League", 0x1087, 0x109F, "Enter the Orange League on Pumello Island." },
  { "Pokémon Association", 0x109F, 0x10C2, "Storm the Pokémon Association's headquarters and climb Pumello's summit." },
}

-- { number, title, from (main chapter, Kanto 1-29, Orange 30-54), begun, over, where it starts, night only }
M.BONUS = {
  { 1, "Dirty Carp Salesman", 6, nil, 0x19B, "Pokémon Center near Mt. Moon: Jun Jun sells a 'wonderful' Pokémon." },
  { 2, "Saving Bill", 7, 0x8B, 0x93, "Nugget Bridge north of Cerulean City." },
  { 3, "Evolution", 9, 0xAD, 0xAF, "Dive off the deck of the S.S. Anne after Lt. Surge is beaten." },
  { 4, "Vengeful Maiden", 9, 0xB3, 0xB7, "A cabin of the S.S. Anne at midnight.", true },
  { 5, "Love Letter", 9, 0xC0, 0xDC, "Bring the Love Letter to Greg at Vermilion's Fan Club." },
  { 6, "Abandoned Gym", 9, 0xBB, 0xEF, "Vermilion City's Gym." },
  { 7, "Green's Tale 1", 10, nil, 0xD3, "The gate past Lavender Town. Say Yes to playing as Green." },
  { 8, "Relic Beast", 11, nil, 0xE2, "Lavender's graveyard: old Aigami at the great stone." },
  { 9, "Blue's Tale 1", 11, nil, 0x102, "Celadon's Pokémon Center. Say Yes to playing as Blue." },
  { 10, "Ancient Turtle", 17, 0x13E, 0x487, "Fuchsia City: Alan, right of the Poké Mart." },
  { 11, "Safari Zone", 17, 0x142, 0x141, "Fuchsia's Safari Zone: speak to Baobo in the first area." },
  { 12, "One-Tailed Vulpix", 17, nil, 0x153, "Route 14 at midnight.", true },
  { 13, "Secret Village", 19, nil, 0x19C, "Fuchsia's Safari Zone: nap in the Kangaskhan's pouch." },
  { 14, "Pikachu and Friends", 19, 0x100, 0x116, "Speak to Babe about the drawing contest in Celadon's store." },
  { 15, "Lake Monster", 19, 0x80, 0x82, "Cerulean City's lake shore in the southeast: a pale woman." },
  { 16, "Magical Raccoon", 19, 0x259, 0x59C, "Route 9: old Brutella wants a raccoon gone." },
  { 17, "Arbok Patterns", 19, 0x194, 0x499, "Route 9, like Brutella: Jafar, the man with the strange Arbok." },
  { 18, "Zapdos", 19, 0x18D, 0x18F, "The Power Plant." },
  { 19, "Icy Snorlax", 20, 0x173, 0x492, "Seafoam Islands from 9 PM to midnight: Kurt and Snow.", true },
  { 20, "Blue's Tale 2", 24, nil, 0x825, "Silph Co. Say Yes to playing as Blue." },
  { 21, "Green's Tale 2", 24, nil, 0x825, "Silph Co., after Koga. Say Yes to playing as Green." },
  { 22, "The Broken Bird", 26, 0x1EA, 0x1EB, "Saffron City: the Carmichael house." },
  { 23, "The Return", 26, 0x222, 0x221, "Lavender Town: Sammy outside the Pokémon Tower. Say No." },
  { 24, "Road to Stardom", 26, 0x199, 0x19A, "Prof. Oak in his Lab: Jigglypuff ran off again." },
  { 25, "Ill Omen", 26, 0x246, 0x242, "Cinnabar Island's Mansion." },
  { 26, "Festival", 26, 0x1ED, 0x1F0, "Celadon's gate to Floral City." },
  { 27, "Hospitality", 26, 0x12A, 0x12F, "North of Celadon, northeast part: old Hayden's house." },
  { 28, "Secret of Joy", 26, 0x21E, 0x220, "Saffron's Pokémon Center at night: Nurse Joy.", true },
  { 29, "Battle Network", 30, 0x26E, 0x26F, "Silph Co., floor 4." },
  { 30, "Goodbye Steve", 30, 0x315, 0x31D, "Turn on the TV in your room." },
  { 31, "Janine", 30, nil, 0x5DE, "Fuchsia City's Gym." },
  { 32, "Dark Relic", 30, 0x24A, 0x256, "Bring the Dark Relic from Route 12 to Lavender's graveyard." },
  { 33, "Mewtwo Strikes Back", 30, 0x25B, 0x26C, "Cinnabar's Pokémon Center, with the Invitation and a Venusaur." },
  { 34, "Instinct", 30, 0x329, 0x32A, "Speak to Mom, then go to Vermilion's Pokémon Center." },
  { 35, "Mystic", 30, 0x32C, 0x32D, "Speak to Mom again after Instinct." },
  { 36, "Valor", 30, 0x32F, 0x331, "Speak to Mom again after Mystic." },
  { 37, "Dolly", 34, 0x2B4, 0x2B9, "Mikan Island's river: dive at the east end." },
  { 38, "Lucky Stars", 35, 0x333, 0x4EE, "Kinkan Island's caves: the man who looks for a Tripstar." },
  { 39, "Voodoo", 36, 0x2BB, 0x2BA, "Valencia Island: the Yuuki house." },
  { 40, "Controversial", 38, 0x344, 0x3EF, "A cave past Key Lime Island: two Officer Jennys and Santa." },
  { 41, "Rose Red", 39, 0x359, 0x35C, "The girl by the pool on Key Lime Island, at night.", true },
  { 42, "Cheating Heart", 41, 0x378, 0x379, "Grapefruit Island: old Fiona." },
  { 43, "New Hope", 41, 0x37B, 0x37D, "Grapefruit Island's hotel: Samantha, dressed in black." },
  { 44, "Grapefruit Hotel", 41, nil, 0x370, "Sleep twice at Grapefruit Island's hotel." },
  { 45, "Cat of Bounty", 41, 0x392, 0x396, "Golden Island: Samantha and Marguerite." },
  { 46, "Ghost Ship", 41, 0x385, 0x391, "The abandoned ship near Moro Island." },
  { 47, "Candle Light", 44, 0x3DE, 0x3E2, "Tangor Island: a dark basement." },
  { 48, "Power of One", 44, 0x3E9, 0x3EB, "Go north from Fairchild Island." },
  { 49, "Joyful World", 47, 0x100E, 0x1028, "Butwal's Pokémon Center at night: read the diary.", true },
  { 50, "Siren", 47, 0x100A, 0x1027, "Butwal Island at night: Runuko.", true },
  { 51, "Street Rats", 49, 0x1016, 0x1017, "Surf the western path near Kumquat Island." },
  { 52, "Blue's Tale 3", 53, 0x1092, 0x1093, "The Orange League, after Drake. Say Yes to playing as Blue." },
  { 53, "Hypno Nap Time", 55, 0x1079, 0x1082, "Surf northeast from Kumquat Island." },
  { 54, "All Alone", 55, 0x10E2, 0x10E9, "Meet Green in the forest by Pallet Town." },
  { 55, "Museum Heist", 55, 0x10F4, 0x10FD, "Pewter City's Museum." },
  { 56, "Twisted Fate", 55, 0x10EC, 0x10F1, "Green by the rocks northwest in Pallet Town." },
  { 57, "Forgotten Predator", 55, 0x1107, 0x1109, "Pumello's eastern beach: the swimmer Marlene." },
  { 58, "Nightmare Eater", 55, 0x1134, 0x113C, "Sudachi Island's monoliths." },
  { 59, "Haunted House", 55, 0x1145, 0x1140, "North of Sudachi town after 7 PM: the locked house.", true },
  { 60, "Cissy's Trial", 55, 0x115E, 0x1160, "Tangerine Island's prison." },
  { 61, "Timekeeper", 55, 0x1117, 0x1129, "Mirage Island, southeast of Hamlin Island: Milly." },
  { "61B", "Untold Truth", 55, 0x118C, 0x118E, "Pallet Town, if you saved Pink in Timekeeper." },
  { 62, "Mirage Tower", 55, 0x112A, 0x1130, "Speak to Milly after Timekeeper." },
  { 63, "New Hope (Continued)", 55, 0x1192, 0x33A, "Prof. Ivy on Valencia Island, about the Lunar Wing." },
  { 64, "Star Crossed Lovers", 55, 0x1195, 0x1196, "Hoenn, southwest of Mt. Crystal's homes." },
  { 65, "New Leads", 55, 0x1184, 0x11AC, "Grey in Pallet Town's Pokémon Center." },
  { 66, "Time Passenger", 55, 0x116A, 0x116F, "Tarroco Island: Kai and Karen." },
  { 67, "Ancient Race", 55, 0x10FE, 0x1105, "Shangjuan Island's cemetery, after Hypno Nap Time." },
  { 68, "Final Stardom", 55, nil, 0x1183, "Prof. Oak's Lab, once Jigglypuff has had its Road to Stardom." },
  { 69, "Joyful World B", 55, 0x100E, 0x1028, "What Joyful World turns into after the main story.", true },
  { 70, "Bruno", 55, 0x11A4, 0x70B, "Bruno waits at the summit of Mt. Moon." },
}

local function has(save, id)
  return id ~= nil and ((save and save.flags) or {})[("FLAG_G3_%04X"):format(id)] == true
end
M.has = has

--- All main chapters in order, 1..54.
function M.main()
  if not M._main then
    M._main = {}
    for i, c in ipairs(M.KANTO) do M._main[i] = { saga = "Kanto", n = i, title = c[1], on = c[2], off = c[3], text = c[4], steps = c[5] } end
    for i, c in ipairs(M.ORANGE) do M._main[#M._main + 1] = { saga = "Orange", n = i, title = c[1], on = c[2], off = c[3], text = c[4], steps = c[5] } end
  end
  return M._main
end

--- The index of the main chapter being played (55 = all of them are over).
function M.current(save)
  local list, at = M.main(), 1
  for i, c in ipairs(list) do
    if has(save, c.off) then at = i + 1 elseif has(save, c.on) and i > at then at = i end
  end
  return at
end

--- Where on the Town Map each chapter is played: region map section numbers.  A step may name its own.
M.PLACE = { 88, 101, 126, 90, 90, 127, 91, 93, 111, 92, 94, 94, 94, 116, 94, 94, 90, 95, 139, 96, 88, 107, 98, 98, 98, 141, 126, 89, 97 }
M.STEP_PLACE = { [21] = { 88, 107, 107 }, [26] = { 125 }, [27] = { 126, 89 }, [29] = { 122, 122, 123, 132 } }
M.GUIDE = require("src.world.AdventureRedBonusGuide")
M.BONUS_PLACE = { 104, 124, 93, 128, 93, 93, 92, 108, 94, 95, 136, 114, 136, 94, 124, 110, 110, 142, 139, 98, 98, 98, 92, 88, 96, 94, 94, 98,
  98, 88, 95, 92, 96, 88, 88, 88 }

local function step(save, c)
  for i, s in ipairs(c.steps or {}) do if not has(save, s[1]) then return s, i end end
end

--- What to do now in main chapter `i`: the first step whose flag is not set, else the chapter's own line.
function M.objective(save, i)
  local c = M.main()[i]
  if c and c.saga == "Orange" and not M.ORANGE_READY then
    return "The Kanto Saga is over! The Orange Islands are coming soon. Until then, look for bonus chapters." end
  if not c then return "The main story is over. Bonus chapters are still open." end
  local s = step(save, c)
  return s and s[2] or c.text
end

--- The Town Map section the main story goes on in, or nil.
function M.goal(save)
  local at = M.current(save)
  local c = M.main()[at]
  if not c or c.saga ~= "Kanto" then return nil end
  local _, i = step(save, c)
  return i and (M.STEP_PLACE[at] or {})[i] or M.PLACE[at]
end

--- A chapter's title card came up: "Chapter 12 - Breaking In".  The one thing the journal keeps for itself, because the ROM
--- sets no flag of its own for most cards.  True when the card is a new one.
function M.card(save, text)
  if not (save and type(text) == "string") then return false end
  local n = text:match("Chapter (%d+) %- ")
  if not n or text:find("Epilogue", 1, true) then return false end
  local list, at = M.main(), M.current(save)
  -- (the end card of a chapter can carry the next one's name, and the ROM calls the 9th chapter "8": the title decides)
  local flat = text:match("Chapter %d+ %- (.*)"):gsub("[^%a]", ""):lower()
  local found
  for pass = 1, 2 do
    for i = math.max(1, at - 1), math.min(#list, at + 2) do
      if not found and (pass == 1 and flat:find((list[i].title:gsub("[^%a]", ""):lower()), 1, true) or pass == 2 and list[i].n == tonumber(n)) then found = i end
    end
  end
  if not found or (save.arChapterCard or 0) >= found then return false end
  save.arChapterCard = found
  return true
end

--- Has main chapter `i` shown its name yet?  Over, card seen, a flag of its own set, or one of its steps done.
function M.named(save, i)
  local c, at = M.main()[i], M.current(save)
  if not c or i > at then return false end
  if i < at or i == 1 or (save and save.arChapterCard or 0) >= i then return true end
  local before = M.main()[i - 1]
  if c.on and c.on ~= before.off and has(save, c.on) then return true end
  for _, s in ipairs(c.steps or {}) do if has(save, s[1]) then return true end end
  return false
end

--- Is bonus chapter `b` over?
function M.bonusOver(save, b)
  if has(save, b[5]) then return true end
  if b[1] == 59 then return has(save, 0x114E) and not has(save, 0x114F) end   -- (the portal closed without the player)
  if b[1] == 61 then return has(save, 0x1122) end                             -- (the past was changed: 61B follows)
  return false
end

--- "done" | "now" | "open" | "later"
function M.bonusState(save, b, at)
  if M.bonusOver(save, b) then return "done" end
  at = at or M.current(save)
  local g = M.GUIDE[b[1]]
  if b[1] ~= 69 and has(save, b[4]) or at >= b[3] and #g > 1 and has(save, g[1][1]) then return "now" end
  if b[1] == "61B" then return at >= b[3] and has(save, 0x1122) and "open" or "later" end
  return at >= b[3] and "open" or "later"
end

--- HOW TO PLAY A BONUS CHAPTER: { need, steps = { { state = "done" | "now" | "later", text, place } }, now = index or nil }.
--- A chapter that has begun counts every step before the last finished one as done, except steps marked `any`, which can be
--- played in any order.
function M.guide(save, number)
  local g = M.GUIDE[number]
  if not g then return nil end
  local b
  for _, x in ipairs(M.BONUS) do if x[1] == number then b = x end end
  local over = b ~= nil and M.bonusOver(save, b)
  local begun, last, off = over or #g == 1 or has(save, g[1][1]) or (b and has(save, b[4])), 0, 0
  for i, s in ipairs(g) do
    if begun and not s.any and has(save, s[1]) then last = i end
    if b and s[1] == b[5] then off = i end
  end
  if over then last = math.max(last, off) end
  local out = { need = g.need, steps = {} }
  for i, s in ipairs(g) do
    local done = i <= last or begun and s.any and has(save, s[1])
    if not done and not out.now and not (over and not has(save, b[5])) then out.now = i end   -- (after the end: only an extra)
    out.steps[i] = { state = done and "done" or i == out.now and "now" or "later", text = s[2], place = s[3] }
  end
  return out
end

-- THE TIPS PAGE: what this port adds, for someone who was told none of it.  { title, text }; a text has three lines.
M.TIPS = {
  { "What to do next", "Your chapter has a red arrow in this journal. Press A on it to see the place on the map." },
  { "Bonus chapters", "Press A on a bonus chapter in this journal for a guide: what to do now, step by step." },
  { "Finding Pokémon", "Start menu, Finder: the wild Pokémon living where you stand, how common they are and their levels." },
  { "In battle", "Arrows beside a move show how well it works. Hold L on a move to read about it." },
  { "Catching faster", "In a wild battle, press R at the first menu to throw the ball you used last." },
  { "Running", "With the Running Shoes, hold B to run. Auto Run in the Option menu turns that around: B walks." },
  { "Faster text", "Turn on Instant Text in the Option menu to show each message at once." },
  { "Autosave", "The game also saves by itself, beside your own save. Continue asks if the autosave is newer." },
  { "A tidy bag", "Press Start in the bag to sort the open pocket. Press it again for another order." },
  { "Seeing it in 3D", "With the Dramatic Shapes mod on, key 3 or Select+B changes the view. Key 8 is for 3D battles." },
  { "Phone and PC saves", "The launcher can import a .sav file from an emulator, and export your save back to one." },
}

--- Rows of one page: { state, label, title, text, place }.  A chapter has its name once it has begun; until then it is ???,
--- so nothing is given away.
function M.rows(save, page)
  local at, rows = M.current(save), {}
  if page == "tips" then
    for i, t in ipairs(M.TIPS) do rows[i] = { state = "tip", label = ("%02d"):format(i), title = t[1], text = t[2] } end
    return rows
  end
  if page == "bonus" then
    for _, b in ipairs(M.BONUS) do
      if M.ORANGE_READY or b[3] <= #M.KANTO + 1 then
        local st = M.bonusState(save, b, at)
        local g = st == "now" and M.guide(save, b[1])
        rows[#rows + 1] = { state = st, bonus = b[1], label = type(b[1]) == "number" and ("%02d"):format(b[1]) or b[1], title = (st == "later" or st == "open") and "???" or b[2],
          text = st == "later" and (b[1] == "61B" and at >= b[3] and "Only for those who save Pink in chapter 61." or "Go on with the main story first.")
            or g and g.now and g.steps[g.now].text or b[6], night = b[7], place = st ~= "later" and M.BONUS_PLACE[b[1]] or nil }
      end
    end
    return rows
  end
  if page == "orange" and not M.ORANGE_READY then return { { state = "soon", label = "", title = "COMING SOON", text = M.SOON } } end
  for i, c in ipairs(M.main()) do
    if (page == "kanto") == (c.saga == "Kanto") then
      local st = i < at and "done" or i == at and "now" or "later"
      rows[#rows + 1] = { state = st, label = ("%02d"):format(c.n), title = M.named(save, i) and c.title or "???",
        text = st == "later" and "Go on with the main story first." or st == "now" and M.objective(save, i) or c.text,
        place = st == "now" and M.goal(save) or st == "done" and page == "kanto" and M.PLACE[i] or nil }
    end
  end
  return rows
end

--- Finished and total of a page.
function M.count(save, page)
  local done, all = 0, 0
  if page == "bonus" then
    for _, b in ipairs(M.BONUS) do
      -- (69 is 49 played late, and 61B is only for one of Timekeeper's two ends: neither may keep the page from being full)
      local extra = b[1] == 69 or b[1] == "61B" and not has(save, 0x1122)
      if not extra and (M.ORANGE_READY or b[3] <= #M.KANTO + 1) then all = all + 1; if M.bonusOver(save, b) then done = done + 1 end end
    end
    return done, all
  end
  if page == "orange" and not M.ORANGE_READY then return 0, 0 end
  for _, r in ipairs(M.rows(save, page)) do all = all + 1; if r.state == "done" then done = done + 1 end end
  return done, all
end

return M
