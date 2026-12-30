-- COLOSSEUM+ INTERIORS round 1: the town interiors dressed with the interior kit (assets/Furnish styles, the disc's
-- interior proportions: ~100 x 76 u rooms, 25 u walls, thin walls, the south side open). Plain data (assets/Dress).
return {
  kind = "dress_list",
  list = {
    { kind = "dress", room = "plus:agate_daycare_house", furnish = "agate_daycare",
      move = { dc_visitor = { x = -22, z = 24, f = 30 } } },
    { kind = "dress", room = "plus:agate_daycare_cottage", furnish = "agate_herbs" },
    { kind = "dress", room = "plus:phenac_canal_house", furnish = "phenac_home" },
    { kind = "dress", room = "plus:phenac_canal_shop", furnish = "mart" },
    { kind = "dress", room = "plus:pyrite_market_shop", furnish = "mart_scrap" },
    { kind = "dress", room = "plus:pyrite_market_house", furnish = "scrap_room" },
    -- cpmap2: HOLLOWMERE's two were never furnished (bare sand walls, a desk): a real POKeMON CENTER and MART as in the other towns
    { kind = "dress", room = "plus:hollowmere_house", furnish = "pc" },
    { kind = "dress", room = "plus:hollowmere_stores", furnish = "mart" },
    { kind = "dress", room = "plus:saltwind_pc", furnish = "pc" },
    { kind = "dress", room = "plus:saltwind_mart", furnish = "mart_wood" }, -- polish1: the cove store in wood (it was the canal mart's white Phenac copy)
    { kind = "dress", room = "plus:saltwind_house", furnish = "agate_home" },
  },
}
