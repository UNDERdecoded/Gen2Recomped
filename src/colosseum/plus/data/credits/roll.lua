-- COLOSSEUM+ CPLUS-LEAGUE-6 (tag "-- league6"): THE RETRO RECOMPED CREDITS ROLL (COLOSSEUM_PLUS.md 50.6 / 50.9), played after
-- the HALL OF FAME and its SAVE (plus/league/LeagueFame p.credits). >>> THE PROJECT OWNER MAY EDIT THIS FILE FREELY. <<<
-- The roll scrolls `title`, `subtitle`, every section (a heading and its lines) and the `legal` lines; then the THANK-YOU
-- cards from data/credits/supporters.lua (the owner's own names list) and the `final` card. Plain text only; keep a line
-- under ~44 characters so it fits a phone screen. Original text only (no other game's credits).
return {
  kind = "credits_roll",
  title = "RETRO RECOMPED",
  subtitle = "COLOSSEUM: HEART OF ORRE", -- cprename1 / coordtitle: no "POKeMON" in the title (user)
  sections = {
    { head = "A FAN RECOMPILATION PROJECT", lines = { "Orre, rebuilt to run natively -", "played from your own disc" } },
    { head = "DIRECTION AND DESIGN", lines = { "The RETRO RECOMPED team" } },
    { head = "PROGRAMMING", lines = { "The RETRO RECOMPED team" } },
    { head = "THE HEART OF ORRE JOURNEY", lines = { "The open roads of Orre", "Towns, outposts and hidden places", "Gyms, rangers and new quests" } }, -- cprename1
    { head = "THE ORRE LEAGUE", lines = { "Victory Road", "The Elite Four and the Champion", "The Hall of Fame" } },
    { head = "MODELS, EFFECTS AND MUSIC ROWS", lines = { "The RETRO RECOMPED team" } },
    { head = "ONLINE AND THE LINK HUB", lines = { "The RETRO RECOMPED team" } },
    { head = "TESTING", lines = { "Every player who sent a bug report,", "a screenshot or an idea" } },
  },
  legal = {
    "POKeMON COLOSSEUM (c) Nintendo / Creatures /",
    "GAME FREAK / Genius Sonority.",
    "RETRO RECOMPED is an unofficial, non-commercial",
    "fan project. All game data is read from",
    "your own disc at run time.",
  },
  final = { "RETRO RECOMPED", "Thank you for playing!" },
  namesPerCard = 8,
}
