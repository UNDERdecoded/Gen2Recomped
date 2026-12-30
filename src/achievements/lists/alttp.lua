-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS: A Link to the Past (ach4). Our own words; what is read is
-- explained in src/achievements/ZeldaHost.lua: a number = the boss of that room
-- is beaten, a name = that note in the save's progress, "i:39" = that byte of
-- the inventory is there, { value = "i:3D", at = 2 } = it is at least 2.
-- Ids and keys never change or get reused once released: new ones go on the end.

local Common = require("src.achievements.lists.common")

return function()
  local b = Common.new()
  local story, side = b.story, b.side
  local BONUS = { bonus = true }

  -- the story
  story(1, "sword", "Uncle's Last Errand", "Take up your uncle's sword and shield.", 5, "sword:gray", { flag = "sword" })
  story(2, "cell", "Open Sesame", "Let Princess Zelda out of her cell.", 5, "unlock:pink", { value = "zelda", at = 1 })
  story(3, "sanctuary", "Safe for Tonight", "Bring Zelda to the sanctuary.", 10, "shield:blue", { flag = "escaped" })
  story(4, "eastern", "Six Against One", "Beat the Armos Knights in the Eastern Palace.", 10, "gem:green", { flag = 0xC8 })
  story(5, "desert", "Sand in Everything", "Beat the Lanmolas in the Desert Palace.", 10, "gem:blue", { flag = 0x33 })
  story(6, "hera", "Don't Look Down", "Beat Moldorm at the top of the Tower of Hera.", 10, "gem:red", { flag = 0x07 })
  story(7, "master", "It Was Waiting for You", "Pull the Master Sword from its pedestal.", 10, "sword:cyan", { value = "swordLevel", at = 2 })
  story(8, "agahnim", "Return to Sender", "Beat Agahnim in Hyrule Castle.", 10, "bolt:purple", { flag = 0x20 })
  story(9, "darkness", "Behind the Mask", "Beat the Helmasaur King in the Palace of Darkness.", 10, "skull:orange", { flag = 0x5A })
  story(10, "swamp", "Reeled In", "Beat Arrghus in the Swamp Palace.", 10, "fish:blue", { flag = 0x06 })
  story(11, "skull", "Moth to a Flame", "Beat Mothula in the Skull Woods.", 10, "bug:orange", { flag = 0x29 })
  story(12, "thieves", "Afraid of the Light", "Beat Blind in the Thieves' hideout.", 10, "secret:purple", { flag = 0xAC })
  story(13, "ice", "Thaw", "Beat Kholdstare in the Ice Palace.", 10, "sparkles:cyan", { flag = 0xDE })
  story(14, "mire", "Too Many Eyes", "Beat Vitreous in Misery Mire.", 10, "crosshair:green", { flag = 0x90 })
  story(15, "turtle", "Three Tempers", "Beat Trinexx in Turtle Rock.", 10, "flame:red", { flag = 0xA4 })
  story(16, "tower", "Second Opinion", "Beat Agahnim at the top of Ganon's Tower.", 25, "castle:purple", { flag = 0x0D })
  b.win(17, "triforce", "Three Golden Triangles", "Beat Ganon and touch the Triforce.", 50, "crown:gold", { flag = "ended" })

  -- the bag
  side(18, "boots", "Head First", "Put on the Pegasus Boots.", 5, "fast:red", { flag = "i:39" })
  side(19, "flippers", "Room Temperature", "Buy or find a pair of flippers.", 5, "fish:green", { flag = "i:3A" })
  side(20, "pearl", "Still Yourself", "Carry the Moon Pearl.", 5, "moon:pink", { flag = "i:3B" })
  side(21, "hookshot", "Over There, Please", "Find the Hookshot.", 5, "anchor:gray", { flag = "i:22" })
  side(22, "hammer", "Everything Is a Peg", "Find the Magic Hammer.", 5, "build:orange", { flag = "i:2D" })
  side(23, "mitt", "Heavy Lifting", "Lift the dark stones with the Titan's Mitt.", 10, "mountain:gray", { value = "i:38", at = 2 })
  side(24, "flute", "A Friend in Feathers", "Have the bird answer your flute.", 10, "music:cyan", { value = "i:2E", at = 3 })
  side(25, "rods", "Hot and Cold", "Carry the Fire Rod and the Ice Rod.", 10, "magic:red", { flags = { "i:26", "i:27" } })
  side(26, "medallions", "Weather Service", "Collect the Bombos, Ether and Quake medallions.", 10, "medal:green", { flags = { "i:28", "i:29", "i:2A" } })
  side(27, "canes", "Walking Sticks", "Find both canes.", 10, "magic:blue", { flags = { "i:33", "i:34" } })
  side(28, "cape", "Now You See Me", "Find the Magic Cape.", 10, "ghost:gray", { flag = "i:35" })
  side(29, "bottle", "Something to Keep It In", "Own a bottle.", 5, "gift:cyan", { value = "bottles", at = 1 })
  side(30, "bottles_4", "Glass Collection", "Own all four bottles.", 25, "gift:gold", { value = "bottles", at = 4 })
  side(31, "tempered", "Brothers Reunited", "Have the smiths temper your sword.", 10, "sword:red", { value = "swordLevel", at = 3 })
  side(32, "golden", "Worth Getting Wet For", "Carry the Golden Sword.", 25, "sword:gold", { value = "swordLevel", at = 4 })
  side(33, "silver", "Hunting Season", "Get the Silver Arrows.", 10, "target:cyan", { value = "i:20", at = 3 })
  side(34, "mirror_shield", "Smoke and Mirrors", "Carry the Mirror Shield.", 10, "shield:cyan", { value = "shieldLevel", at = 3 })
  side(35, "red_mail", "Dressed for the Occasion", "Wear the red mail.", 10, "shield:red", { value = "i:3F", at = 2 })
  side(36, "tools_10", "Well Prepared", "Carry 10 different tools.", 5, "puzzle:blue", { value = "tools", at = 10 })
  side(37, "tools_18", "No Free Pockets", "Carry 18 different tools.", 25, "puzzle:gold", { value = "tools", at = 18 })

  -- everything else
  side(38, "seller", "One Careful Owner", "Buy a bottle from the street seller in Kakariko.", 5, "coins:cyan", { flag = "bottleVendor" })
  side(39, "smith", "Lost and Found", "Bring the missing smith back to his partner.", 10, "together:orange", { flag = "smithHome" })
  side(40, "stumpy", "One Last Song", "Play for the flute boy in the Dark World.", 10, "leaf:purple", { flag = "stumpy" })
  side(41, "mushroom", "Kitchen Science", "Bring the witch her mushroom.", 5, "leaf:red", { flag = "witchShroom" })
  side(42, "hearts_10", "Double Digits", "Have ten hearts.", 10, "heart:red", { value = "hearts", at = 10 })
  side(43, "hearts_20", "Two Full Rows", "Have all twenty hearts.", 50, "heart:gold", { value = "hearts", at = 20 }, BONUS)
  side(44, "rupees_500", "Clinking Pockets", "Carry 500 rupees.", 10, "coins:green", { value = "rupees", at = 500 })
  side(45, "rupees_999", "Not One More", "Carry 999 rupees.", 25, "coins:gold", { value = "rupees", at = 999 })

  return b.list("A Link to the Past")
end
