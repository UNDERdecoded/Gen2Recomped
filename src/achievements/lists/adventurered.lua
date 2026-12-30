-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: Adventure Red (ach5). Titles and descriptions are our own.
-- Flags are the port's FLAG_G3_xxxx story flags, the ones the game's scripts
-- set at the end of each chapter (src/world/AdventureRedJournal.lua).
--
-- THE KANTO SAGA ONLY: the Orange Islands are "coming soon" in the port
-- (AdventureRedJournal.ORANGE_READY), so nothing here needs them, and the win is
-- the Indigo League. When they open, add entries with NEW ids: from 80 on.
--   progression = the game itself waits for that flag later on.
--   Left out: Blue's and Green's tales, Bill's flag 0093 and the Power Plant
--   (their end flags are also set when the player says no or walks past), and a
--   full party (two tales lend the player a team of six).

local Common = require("src.achievements.lists.common")

local function F(n) return ("FLAG_G3_%04X"):format(n) end
local function FF(...) return Common.names("FLAG_G3_%04X", ...) end

local function build()
  local b = Common.new()
  local story, side = b.story, b.side

  -- the Kanto Saga
  story(1, "phantom", "Something in the Woods", "Follow your rival into the forest and see the phantom Pokemon for yourself.", 5, "ghost:gray", { flag = F(0x2A) })
  story(2, "missing", "Who Left the Lab Open?", "Track down the Pokemon that ran away from Professor Oak.", 5, "target:green", { flag = F(0x40) })
  story(3, "kangaskhan", "Mother Knows Best", "Help the Kangaskhan in Viridian Forest.", 5, "heart:orange", { flag = F(0x42) })
  story(4, "pikachu", "Shoplifter with a Tail", "Stop the Pikachu that robs the shops of Pewter City.", 5, "bolt:gold", { flag = F(0x56) })
  story(5, "badge_boulder", "Last One in the Bracket", "Get through Pewter's tournament and take the Boulder Badge from Brock.", 10, "medal:gray", { flag = F(0x820) })
  story(6, "mt_moon", "Two Against a Tunnel", "Cross Mt. Moon with Misty and upset Team Rocket's plans inside.", 10, "mountain:purple", { anyFlag = FF(0x6A, 0x7E) }) -- 006A is taken back at Misty's house
  story(7, "badge_cascade", "Guest, Pupil, Winner", "Train at Misty's house and earn the Cascade Badge.", 10, "medal:blue", { flag = F(0x821) })
  story(8, "ss_anne", "Cargo with a Heartbeat", "Find the stolen Pokemon aboard the S.S. Anne.", 10, "anchor:blue", { flag = F(0x9A) })
  story(9, "bike_race", "Pedal First, Ask Later", "Ride the bike contest east of Vermilion City to its end.", 5, "fast:cyan", { flag = F(0xC3) })
  story(10, "tower", "The Dead Don't Fight Fair", "Clear up what is wrong in Lavender's Pokemon Tower.", 10, "ghost:purple", { flag = F(0xD1) })
  story(11, "blue", "Buyer Beware", "Catch up with the girl who sells fakes in Celadon City.", 5, "coins:blue", { flag = F(0xFB) })
  story(12, "hideout", "Dressed for the Job", "Slip into Team Rocket's hideout under Celadon in one of their own uniforms.", 10, "secret:red", { flag = F(0x112) })
  story(13, "mew", "Blink and It's Gone", "Join the chase for Mew through Celadon City.", 10, "sparkles:pink", { flag = F(0x10D) })
  story(14, "ninetales", "Tail Count", "Follow the Porygon west of Celadon and settle what waits there.", 5, "flame:orange", { flag = F(0x121) })
  story(15, "eevee", "Three Ways to Change", "Find the runaway Eevee before Team Rocket gets it back.", 10, "dice:pink", { flag = F(0x126) })
  story(16, "badge_rainbow", "Archery Practice", "Beat Erika in Celadon City for the Rainbow Badge.", 10, "medal:green", { flag = F(0x823) })
  side(17, "museum_fire", "Do Not Touch the Exhibits", "Put an end to the fire in Pewter's museum.", 10, "flame:red", { flag = F(0x15F) })
  story(18, "surf", "Lost Property, Sea Floor", "Dive near Fuchsia City with Misty and bring back the secret of Surf.", 10, "fish:cyan", { flag = F(0x166) })
  story(19, "articuno", "Snow on the Islands", "Reach Articuno on the Seafoam Islands and get out alive.", 10, "gem:cyan", { flag = F(0x168) })
  story(20, "badge_volcano", "Three Things for Blaine", "Fight beside Blaine on Cinnabar's volcano and leave with his badge.", 10, "medal:red", { flag = F(0x826) })
  story(21, "pallet", "Nobody Home", "Find out where all of Pallet Town has gone.", 10, "build:orange", { flag = F(0x1A9) })
  side(22, "barrier", "It Was There a Second Ago", "Break the invisible wall round Saffron City.", 5, "puzzle:pink", { flag = F(0x1AE) })
  story(23, "badge_soul", "Silent Steps", "Win the Soul Badge from Koga inside Silph Co.", 10, "medal:pink", { flag = F(0x824) })
  story(24, "badge_thunder", "Pull the Plug", "Win the Thunder Badge from Lt. Surge inside Silph Co.", 10, "medal:orange", { flag = F(0x822) })
  story(25, "badge_marsh", "She Saw You Coming", "Win the Marsh Badge from Sabrina inside Silph Co.", 10, "medal:gold", { flag = F(0x825) })
  story(26, "three_in_one", "Three Birds, One Problem", "Bring down the thing on Silph Co.'s roof.", 25, "bolt:purple", { flag = F(0x1E7) })
  story(27, "mewtwo", "What the Lab Left Behind", "Face Mewtwo in the caves by Cerulean City and see it through with Blaine.", 25, "magic:purple", { flag = F(0x1FD) })
  side(28, "yellow", "The Girl from the Forest", "Bring a girl named Yellow safely home to Viridian City.", 10, "leaf:gold", { flag = F(0x1EE) })
  story(29, "giovanni", "The Empty Gym Fills Up", "Get your team back in Viridian's Gym and beat its Leader.", 25, "swords:orange", { flag = F(0x22B) })
  side(30, "block_c", "Name on the List", "Qualify on Route 23 and sign up for the Indigo League.", 10, "flag:green", { flag = F(0x234) })
  side(31, "plateau", "The Long Way Up", "Come out of Victory Road at the Indigo Plateau.", 10, "steps:cyan", { flag = F(0x238) })
  b.win(32, "league", "One Name on the Trophy", "Win the final of the Indigo League and stay for the ceremony.", 50, "trophy:gold", { flag = F(0x241) })

  -- bonus chapters of the Kanto Saga
  side(40, "bill", "Stuck in the System", "Get Bill out of trouble and have him improve your storage boxes.", 5, "unlock:cyan", { flag = F(0x834) })
  side(41, "maiden", "Cabin at Midnight", "Give the angry spirit aboard the S.S. Anne her peace.", 10, "moon:purple", { flag = F(0xB7) })
  side(42, "love_letter", "Special Delivery", "See a love letter all the way to its happy end.", 5, "heart:red", { flag = F(0xDC) })
  side(43, "safari", "Baobo's Favourite Guest", "Finish the bonus chapter in Fuchsia's Safari Zone.", 5, "leaf:green", { flag = F(0x141) })
  side(44, "village", "Nap in a Pouch", "Find the village nobody talks about, and come back from it.", 10, "map:green", { flag = F(0x19C) })
  side(45, "drawing", "Hold Still, Pikachu", "Take part in the drawing contest of Celadon's store.", 5, "award:pink", { flag = F(0x116) })
  side(46, "raccoon", "Brutella's Mistake", "Settle the business of old Brutella's magical raccoon.", 10, "magic:orange", { flag = F(0x59C) })
  side(47, "broken_bird", "House of Carmichael", "Learn the truth about the broken bird in Saffron City.", 10, "crosshair:blue", { flag = F(0x1EB) })
  side(48, "sammy", "Don't Say Yes", "See Sammy's story at the Pokemon Tower to its end.", 10, "skull:gray", { flag = F(0x221) }, { secret = true })
  side(49, "stardom", "Encore, Please", "Give a runaway Jigglypuff its night on stage.", 10, "music:pink", { flag = F(0x19A) })
  side(50, "omen", "Bad Feeling About This", "Look into the Cinnabar Mansion's ill omen and get home to Mom.", 10, "castle:red", { flag = F(0x242) })
  side(51, "festival", "In Full Bloom", "Stay to the end of the festival in Floral City.", 10, "sun:gold", { flag = F(0x1F0) })
  side(52, "hayden", "Rest in Peace, Steve", "Stay at old Hayden's house and find out what he is hiding.", 10, "ghost:red", { flag = F(0x12F) }, { secret = true })
  side(53, "joy", "Night Shift", "Uncover the secret of Saffron's Nurse Joy after dark.", 10, "moon:pink", { flag = F(0x220) })
  side(54, "steve", "This Just In", "After the League, follow a story from your own TV to its end.", 10, "book:red", { flag = F(0x31D) })
  side(55, "three_calls", "One Bird Each", "After the League, finish Instinct, Mystic and Valor.", 25, "shield:gold", { flags = FF(0x32A, 0x32D, 0x331) })

  -- the Pokedex
  side(56, "dex_25", "First Few Pages", "Register 25 kinds of Pokemon as owned.", 5, "book:green", { owned = 25 })
  side(57, "dex_75", "Running Out of Boxes", "Register 75 kinds of Pokemon as owned.", 25, "book:blue", { owned = 75 })
  side(58, "dex_150", "Stranger Than the Manual", "Register 150 kinds of Pokemon as owned.", 50, "book:gold", { owned = 150 })
  side(59, "seen_150", "Seen It All, Almost", "See 150 kinds of Pokemon.", 10, "target:cyan", { seen = 150 })

  b.raising(60, { full_party = true, level_100 = true, clears_3 = true })
  side(70, "level_100", "Not the Ceiling", "Raise a Pokemon to level 100. Here, that is not the end of it.", 25, "steps:gold", { level = 100 })
  return b.list("Pokemon Adventure Red")
end

return build
