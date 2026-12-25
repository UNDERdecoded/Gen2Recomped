-- COLOSSEUM+ CPLUS-LEAGUE-1 (tag "-- league1"): THE SUPPORTERS LIST for the RETRO RECOMPED credits roll
-- (COLOSSEUM_PLUS.md 50.6). >>> THIS IS THE FILE FOR THE PROJECT OWNER'S OWN NAMES. <<<
--
-- After the HALL OF FAME the game saves and plays the RETRO RECOMPED credits; its last cards are the THANK-YOU cards.
-- The roll always shows the generic thanks (`thanks` below). Names added to `names` are shown after it, a few to a
-- card, in the order written here. Leave `names` empty and the roll shows the generic thanks only (the shipped state).
--
-- How to add names: one quoted string per person, a comma after each, e.g.
--   names = {
--     "A. Supporter",
--     "Another Name",
--   },
-- Plain text only (letters, digits, spaces and . , ' - &). Keep each under 28 characters so it fits the card.
-- `groups` (optional) titles a block of names, e.g. { title = "PLAYTESTERS", names = { "..." } }.
return {
  kind = "credits_supporters",
  thanks = {
    "THANK YOU",
    "to everyone who helped support the project -",
    "every player, tester, bug report and kind word",
    "made RETRO RECOMPED what it is.",
  },
  names = {
    -- (the project owner's supporter names go here)
  },
  groups = {
    -- { title = "PLAYTESTERS", names = { } },
  },
}
