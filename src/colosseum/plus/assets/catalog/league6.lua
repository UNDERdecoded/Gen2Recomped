-- COLOSSEUM+ asset library (CPLUS-LEAGUE-6, 2026-12-25, "-- league6"): original pieces for THE HALL OF FAME, the League's
-- great computer room beyond the CHAMPION's chamber (data/models/library_league6.lua,
-- tools/colosseum_plus/assets/make_library_models_league6.py). Front = the field camera (south) at f = 0; origins on the
-- ground at the piece's middle (the mainframe's at the screen wall's foot: its console reaches 16 u toward the camera,
-- its curved cabinet wings 30 u).
-- Collision (piece units, scaled with the prop): the mainframe = its screen wall + console (the wings are blocked by the
-- room's own walls behind them), the healer = its pedestal, the data bank = its column.
return {
  kind = "pieces", theme = "league6", title = "Original, league round 6 (the Hall of Fame)",
  list = {
    { id = "mainframe", model = "plus:lib_fame_mainframe_lg6", title = "Hall of Fame mainframe (156 x 46 u, 80 u tall: record screen, server banks, console)", tags = { "league", "computer", "machine", "screen", "grand" }, coll = { "box", w = 84, d = 34 } },
    { id = "healer", model = "plus:lib_fame_healer_lg6", title = "Healing machine (32 x 20 u, 34 u tall: six ball cradles, arch, coils)", tags = { "league", "machine", "heal", "pokecenter" }, coll = { "box", w = 32, d = 20 } },
    { id = "databank", model = "plus:lib_fame_databank_lg6", title = "Data bank column (16 x 14 u, 68 u tall, lit panels)", tags = { "league", "computer", "machine", "column" }, coll = { "box", w = 16, d = 14 } },
  },
}
