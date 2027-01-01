-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- HOW TO PLAY ONLINE: the players' instructions, one text for every place
-- that shows them (onlhelp1, user 2026-12-31: "some are confused where to
-- find it how to use it"):
--   * the launcher: Online Hub > HOW TO PLAY ONLINE (LauncherHubScreen)
--   * Colosseum / Heart of Orre / XD: LINK > HOW TO PLAY ONLINE (ColoScreens)
--   * the cartridge games: LINK, then START (LinkState), the SHORT text
-- The long version for the web is docs/online-guide.md. Plain words, and the
-- names exactly as the buttons show them. ASCII only (the games' own fonts).

local H = {}

H.TITLE = "HOW TO PLAY ONLINE"
H.INTRO = "Online is inside every game, in a menu called LINK. No account is needed. Tap a question to open it."

-- { id, q = the question, steps = numbered lines, notes = plain lines,
--   orre = { steps, notes }: what Colosseum / Heart of Orre / XD's own LINK menu shows instead }
H.TOPICS = {
  { id = "where", q = "WHERE IS IT IN MY GAME?",
    notes = {
      "Game Boy, GBA and DS games: press START and choose LINK.",
      "Colosseum and Heart of Orre: open the P*DA and choose ONLINE LINK. Shortcut: click the right stick (R3), or press L on a keyboard.",
      "XD: click the right stick (R3), press L on a keyboard, or use OPTIONS > LINK MENU.",
      "Zelda games: open the game menu (hold START, or the MENU button on a touch screen) and choose LINK PLAY.",
      "From the launcher: the HOST WITH FRIENDS and JOIN FRIEND buttons on the Online Hub page start a game and open LINK for you.",
    } },
  { id = "friend", q = "TRADE OR BATTLE WITH A FRIEND",
    steps = {
      "Both open your game and load your save.",
      "One of you picks LINK > HOST. The game shows a code.",
      "Send the code to your friend (COPY puts it on the clipboard).",
      "Your friend picks LINK > JOIN > ENTER A CODE and types or pastes it.",
      "The host picks TRADE or BATTLE.",
    },
    notes = {
      "In Colosseum, Heart of Orre and XD the host picks LINK > TRADE / BATTLE, and the friend picks LINK > ENTER A CODE.",
      "On the same Wi-Fi your friend's game is usually listed under JOIN, with no code to type.",
      "A code contains the host's internet address. Only send it to people you trust.",
    },
    orre = {
      steps = {
        "One of you picks LINK > TRADE / BATTLE and chooses TRADE, DOUBLE BATTLE or SINGLE BATTLE. The game shows a code.",
        "Send the code to your friend. Pressing A on it copies it.",
        "Your friend picks LINK > ENTER A CODE and types or pastes it.",
      },
      notes = { "A code contains the host's internet address. Only send it to people you trust." },
    } },
  { id = "world", q = "WALK AROUND TOGETHER",
    steps = {
      "One of you hosts: LINK > WORLDS > HOST A WORLD (Colosseum, Heart of Orre, XD: LINK > HOST A WORLD).",
      "Send the world code to your friends.",
      "They pick LINK > WORLDS > JOIN A WORLD > ENTER A CODE (Colosseum, Heart of Orre, XD: LINK > ENTER A CODE).",
      "You see each other when you are in the same place. Walk up to a player and press A to trade or battle.",
    },
    notes = {
      "Everyone keeps their own story and save.",
      "If the host's menu also shows a GUEST CODE, send both, joined with a plus sign: world code+guest code.",
      "Chat: T on a keyboard or the left trigger. In Colosseum, Heart of Orre and XD: Y on a keyboard or click the left stick (L3).",
    },
    orre = {
      steps = {
        "One of you picks LINK > HOST A WORLD and sends the code to the others.",
        "They pick LINK > ENTER A CODE.",
        "You see each other when you are in the same place. Walk up to a player and press A to trade or battle.",
      },
      notes = {
        "Everyone keeps their own story and save.",
        "If the host's menu also shows a GUEST CODE, send both, joined with a plus sign: world code+guest code.",
        "Chat: Y on a keyboard, or click the left stick (L3).",
      },
    } },
  { id = "official", q = "PLAY ON THE OFFICIAL SERVER",
    steps = {
      "In the launcher: Online Hub > JOIN FRIEND > OFFICIAL SERVER.",
      "Press JOIN A WORLD and pick your game.",
    },
    notes = {
      "In a game: LINK > JOIN > OFFICIAL SERVER > JOIN THEIR WORLD. In Colosseum, Heart of Orre and XD: LINK > OFFICIAL WORLD.",
      "You meet whoever else is there, and nobody has to send a code.",
      "Each game has its own world. If yours is not offered, the server has no world for it yet.",
    },
    orre = {
      steps = { "Pick LINK > OFFICIAL WORLD." },
      notes = {
        "You meet whoever else is there, and nobody has to send a code.",
        "From the launcher: Online Hub > JOIN FRIEND > OFFICIAL SERVER, then JOIN A WORLD.",
      },
    } },
  { id = "friends", q = "ADD FRIENDS AND INVITE THEM",
    steps = {
      "On the Online Hub page press LINK HUB NAME and choose a name. Write down the recovery code it shows.",
      "Press FRIENDS > ADD FRIEND and enter your friend's name. They accept it the same way.",
      "Pick your friend in the list and press INVITE: WORLD, BATTLE or TRADE.",
    },
    notes = {
      "This is optional: codes work without a name.",
      "You can sign in with Discord instead, if you use it.",
    } },
  { id = "coop", q = "TEAM UP: COLOSSEUM, HEART OF ORRE",
    steps = {
      "Be in the same world (see WALK AROUND TOGETHER).",
      "The leader opens LINK > CO-OP TEAM, turns CO-OP on and invites the others.",
      "When one of you meets a trainer, the others are asked JOIN BATTLE?",
    },
    notes = { "Each of you can snag your own copy of the SHADOW POKeMON, into your own save." } },
  { id = "who", q = "WHICH GAMES CAN PLAY TOGETHER?",
    notes = {
      "The same game always works. Use the same version of this app on both devices.",
      "Games of one family can battle, and can trade what both have: Emerald and FireRed, Platinum and HeartGold.",
      "Gen 1 and Gen 2 link through the Time Capsule.",
      "Gen 3 to Gen 4, and Gen 4 to Gen 5: one way only, as a gift.",
      "Colosseum can link with the Gen 3 games when GEN 3 LINKS is on in its LINK menu. XD links with XD only.",
      "Mods: both need the same ones, or none. The game tells you when they do not match.",
    } },
  { id = "help", q = "IT DOES NOT CONNECT",
    notes = {
      "Same Wi-Fi: check that neither device is on mobile data or a guest network.",
      "Windows asks about the firewall: choose ALLOW.",
      "Different homes: let your friend host instead. Only the host has to be reachable.",
      "Phones on mobile data can usually join but not host.",
      "Use LINK > SETTINGS > CONNECTION TEST in a game to see if friends can reach you.",
      "Still stuck? Meet on the official server: it needs no code and no router settings.",
    } },
}

function H.topic(id)
  for _, t in ipairs(H.TOPICS) do if t.id == id then return t end end
end

-- a topic as plain lines: "1. ..." steps, then "- ..." notes
function H.lines(t, game)
  if game and t[game] then t = t[game] end
  local out = {}
  for i, s in ipairs(t.steps or {}) do out[#out + 1] = ("%d. %s"):format(i, s) end
  for _, n in ipairs(t.notes or {}) do out[#out + 1] = ((t.steps or game) and "- " or "") .. n end
  return out
end

-- the cartridge games' LINK screen (160 x 144 at its smallest): short pages
H.SHORT = {
  { "WITH A FRIEND", "One picks HOST and sends the code. The other picks JOIN and enters it. The host picks TRADE or BATTLE." },
  { "WORLDS", "Walk around together. One picks HOST A WORLD, the others JOIN with its code. Press A at a player." },
  { "NO FRIEND NEAR?", "JOIN, OFFICIAL SERVER, JOIN THEIR WORLD. No code needed." },
  { "NO LUCK?", "Let your friend host. Use the same version and mods. SETTINGS has a CONNECTION TEST." },
}

return H
