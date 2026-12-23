-- COLOSSEUM+ LEGENDS round 25 room "plus:sq18_line": THE OLD ORE LINE (side quest SQ18 "Cart Time Trial", chapter I3;
-- COLOSSEUM_PLUS.md 4 - Rustgate, reward "bike part"). Off the No. 3 ORE GALLERY's head (east): the miners' old ore line, a
-- cave (legends/LegendShape) ASSEMBLED BY REFERENCE as the gallery (Pyrite's rock / dirt / iron, the Under's timber, the
-- police station's rail strip); the carts are the GymMech14 riders, their camera legends/LegendRide's.
--   * the START / FINISH floor (south): TIMEKEEPER PIKE (A: "GO!" starts the clock), the trial board, a first-aid locker;
--   * the CLIMB CART up the west wall to the JUNCTION SHELF (20 u, a rock shelf only the cart reaches);
--   * on the shelf: the POINTS lever (throws the SHORT CUT live), the route board, two carts down to the finish:
--     the LONG LOOP (always live, slow round the east wall) and the SHORT CUT (only with the points thrown);
--   * the FINISH line (walk-in) stops the clock - inside the mark: PIKE's ORE SPRINGS (a + key item, the bike part).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local CONC = { room = "M4_subway_B1", mat = 14, px = { 260, 260, 248, 248 }, tile = 14 }
local RAIL = { room = "M2_police_1F", mat = 3, px = { 0, 8, 410, 37 }, tile = 60 }
local TIMBER = { room = "M4_subway_B1", mat = 10, px = { 2, 2, 60, 252 }, tile = 8 }
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local LIVE = { flag = "sq18.points" }
local RUN = { flag = "sq18.running" }
local function rails(x0, z0, x1, z1) return { x0, z0, x1, z1, s = "rail", tint = { 170, 150, 140 } } end
return {
  kind = "room",
  id = "plus:sq18_line",
  base = "M2_houseA_1F",
  title = "THE OLD ORE LINE",
  -- 1 = in from the No. 3 gallery's head (the south door); 2 = the START line (PIKE walks Wes there for a run); 3 = the FINISH
  -- platform (after a run: the room rebuilt, the stair's barrier lifted)
  entries = { { 0, 0, 150, 180 }, { -90, 0, 148, 180 }, { 100, 0, 140, 180 } },
  ground = {
    seatProps = true,
    kind = "hall", x0 = -170, z0 = -180, x1 = 170, z1 = 170,
    wallH = 90,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    camCut = { h = 10 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, band = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 40, h = 10 }, trim = ROCK, plate = CONC },
    -- the JUNCTION SHELF (20 u): only the climb cart reaches it
    levels = { { -160, -176, 160, -96, 20 } },
    -- the crews' STAIR up to the shelf (a barrier across its head while the clock runs - a run must ride)
    ramps = { { -104, -96, -82, -58, 20, 0, axis = "z" } },
    clear = { 0.04, 0.032, 0.026 },
    light = { amb = { 0.36, 0.32, 0.28 }, inf = { { 0.25, 0.85, 0.45, 0.7, 0.58, 0.44 } },
      pts = { { -80, 40, 140, 0.95, 0.62, 0.3 }, { 90, 40, 130, 0.95, 0.62, 0.3 }, { 0, 50, -136, 0.9, 0.62, 0.32 }, { -130, 34, 0, 0.6, 0.55, 0.45 }, { 140, 34, 0, 0.6, 0.55, 0.45 } } },
    terrain = {
      surfaces = { rock = ROCK, gravel = DIRT, conc = CONC, rail = RAIL, steel = RAIL },
      cliffs = { surface = "rock" },
      lumps = { { x = -20, z = 10, r = 16, h = 30, n = 7 }, { x = 30, z = -40, r = 14, h = 26, n = 7 } },
    },
    polish = {
      faces = { inset = 5, peaks = 22, tint = { 200, 176, 156 } },
      scree = { n = 1.3, r = 6, h = 4 },
      surfaces = { gravel = DIRT, conc = CONC },
      patches = { { x = -90, z = 140, r = 34, s = "conc", tint = { 160, 150, 140 } }, { x = 100, z = 140, r = 34, s = "conc", tint = { 160, 150, 140 } },
        { x = 0, z = -136, r = 50, s = "gravel", tint = { 120, 104, 90 } } },
      hall = {
        surfaces = { wood = TIMBER, iron = IRON, rail = RAIL },
        -- trestles under the climb cart's line and the long loop
        posts = {
          { x = -144, z = 20, w = 5, h = 6, s = "wood" }, { x = -144, z = -40, w = 5, h = 12, s = "wood" }, { x = -140, z = -84, w = 5, h = 18, s = "wood" },
          { x = 160, z = -20, w = 5, h = 12, s = "wood" }, { x = 160, z = 60, w = 5, h = 6, s = "wood" },
        },
        floor = {
          grates = {
            -- the rails: the climb (west), the short cut (middle-east), the long loop (east wall)
            rails(-138, -100, -134, 120), rails(-128, -100, -124, 120),
            rails(80, -40, 84, 110), rails(92, -40, 96, 110),
            rails(146, -90, 150, 110), rails(156, -90, 160, 110),
          },
          inlays = {
            -- the START and FINISH lines (painted on the platforms' concrete)
            { -116, 156, -64, 160, s = "conc", tint = { 230, 230, 230 } }, { 74, 156, 126, 160, s = "conc", tint = { 230, 230, 230 } },
            { -116, 160, -64, 164, s = "conc", tint = { 30, 30, 30 } }, { 74, 160, 126, 164, s = "conc", tint = { 30, 30, 30 } },
          },
          ao = { w = 18, a = 0.55 },
        },
        rim = { w = 120, s = "rock", face = "rock", tint = { 176, 148, 128 } },
        apron = { depth = 160, s = "floor", tint = { 160, 140, 122 } },
      },
    },
  },
  look = {
    pools = { { -90, 140, 30, c = { 1.0, 0.8, 0.5 }, a = 0.3 }, { 100, 140, 30, c = { 1.0, 0.8, 0.5 }, a = 0.3 }, { 0, -136, 40, c = { 1.0, 0.75, 0.45 }, a = 0.3 } },
    dust = { rate = 8, x0 = -170, z0 = -180, x1 = 170, z1 = 170, h = 26, c = { 1.0, 0.85, 0.6 }, a = 0.34, wind = 2 },
    glows = {
      { -90, 22, 166, 8, c = { 0.4, 1.0, 0.5 }, a = 0.45, pulse = 3 },                -- the start lamp
      { -90, 22, 166, 9, c = { 1.0, 0.3, 0.2 }, a = 0.5, pulse = 8, when = RUN },     -- ... red while the clock runs
      { 100, 22, 166, 8, c = { 1.0, 0.85, 0.4 }, a = 0.45, pulse = 3 },               -- the finish lamp
      { 0, 36, -150, 8, c = { 0.4, 1.0, 0.5 }, a = 0.4, pulse = 4, when = LIVE },     -- the points: the short cut live
    },
  },
  obstacles = {
    -- THE CLIMB CART: the start floor -> the junction shelf (A rides it; A on the shelf rides back down)
    { id = "sq18_cart_a", kind = "rider", ride = "cart", x = -124, y = 0, z = 124, speed = 40,
      path = { { -124, 0, 124 }, { -132, 0, 80 }, { -136, 4, 20 }, { -136, 10, -40 }, { -132, 16, -84 }, { -124, 20, -108 }, { -120, 20, -130 } },
      exits = { { -110, 124, 0 }, { -100, -130, 20 } }, look = "sq18.cart_a_look", ask = "sq18.cart_a_ask",
      cam = { dist = 72, pitch = 0.5, clamp = 70, ease = 2.5 } },
    -- the POINTS (the short cut live)
    { id = "sq18_points", kind = "lever", x = 0, y = 20, z = -150, f = 0, flag = "sq18.points", look = "sq18.points_look", ask = "sq18.points_ask" },
    -- THE SHORT CUT (only with the points thrown) and THE LONG LOOP (always live, slow)
    { id = "sq18_cart_short", kind = "rider", ride = "cart", x = 40, y = 20, z = -112, speed = 40, power = LIVE,
      path = { { 40, 20, -112 }, { 50, 20, -96 }, { 70, 12, -40 }, { 88, 5, 30 }, { 92, 0, 96 }, { 92, 0, 128 } },
      exits = { { 24, -112, 20 }, { 76, 128, 0 } }, look = "sq18.short_look", dead = "sq18.short_dead", ask = "sq18.short_ask",
      cam = { dist = 72, pitch = 0.5, clamp = 70, ease = 2.5 } },
    { id = "sq18_cart_long", kind = "rider", ride = "cart", x = -40, y = 20, z = -150, speed = 22,
      path = { { -40, 20, -150 }, { 40, 20, -164 }, { 120, 20, -150 }, { 148, 16, -100 }, { 153, 10, -20 }, { 153, 4, 60 }, { 146, 0, 110 }, { 128, 0, 136 } },
      exits = { { -40, -134, 20 }, { 112, 140, 0 } }, look = "sq18.long_look", ask = "sq18.long_ask",
      cam = { dist = 72, pitch = 0.5, clamp = 70, ease = 2.5 } },
    { id = "sq18_stair_bar", kind = "gate", piece = "outskirt.rust_block", scale = 2.2, x = -93, y = 20, z = -100, f = 0, w = 40, d = 6, look = "sq18.bar_look", when = { flag = "sq18.running", is = false } },
    { id = "sq18_board", kind = "sign", x = -40, y = 0, z = 164, f = 0, look = "sq18.board_look", piece = "original3.village_sign" },
    { id = "sq18_route", kind = "sign", x = -60, y = 20, z = -168, f = 0, look = "sq18.route_look", piece = "original3.village_sign" },
  },
  npcs = {
    { id = "sq18_pike", char = 12, x = -72, y = 0, z = 140, f = 0, talk = "sq18.talk_pike", name = "sq18.pike_name" },
  },
  triggers = {
    { id = "sq18_line_in", x = 0, y = 0, z = 126, w = 60, d = 16, script = "sq18.line_in", walkIn = true },
    -- the shelf's checkpoint (every way from the climb cart to the points / the two carts crosses it)
    { id = "sq18_check", x = -80, y = 20, z = -136, w = 24, d = 80, script = "sq18.check", walkIn = true },
    -- the FINISH line
    { id = "sq18_finish", x = 100, y = 0, z = 156, w = 56, d = 12, script = "sq18.finish", walkIn = true },
    { id = "sq18_aid", x = -150, y = 0, z = 150, w = 10, d = 8, script = "sq18.first_aid", uxHint = { icon = "hand" } },
  },
  props = {
    -- the start / finish platforms: lamps, the clock's bell, crates
    { id = "sq18_lamp_s", piece = "lights.barrel_lantern", x = -90, y = 0, z = 166, f = 0, solid = false },
    { id = "sq18_lamp_f", piece = "lights.barrel_lantern", x = 100, y = 0, z = 166, f = 0, solid = false },
    { id = "sq18_clock", piece = "crawler.gauge_panel", x = -56, y = 14, z = 168, f = 0, solid = false },
    { id = "sq18_aid_box", piece = "under.metal_box", x = -150, y = 0, z = 160, f = 0, scale = 0.7 },
    { id = "sq18_crates_s", piece = "pyrite.crates_low", x = -150, y = 0, z = 110, f = 90 },
    { id = "sq18_barrels_f", piece = "pyrite.barrel_sheet", x = 150, y = 0, z = 150, f = 270, solid = false },
    { id = "sq18_stop_s", piece = "outskirt.rust_block", x = -124, y = 0, z = 140, f = 0, solid = false, scale = 3 },
    { id = "sq18_stop_f", piece = "outskirt.rust_block", x = 92, y = 0, z = 140, f = 0, solid = false, scale = 3 },
    -- the shelf: the points' hut, spare wheels, lanterns
    { id = "sq18_hut", piece = "cipher_lab.metal_crates", x = 60, y = 20, z = -166, f = 0, scale = 0.8 },
    { id = "sq18_wheel", piece = "outskirt.crate_wheel", x = -110, y = 20, z = -166, f = 20, scale = 0.6 },
    { id = "sq18_lamp_j1", piece = "lights.barrel_lantern", x = -20, y = 20, z = -166, f = 0, solid = false },
    { id = "sq18_lamp_j2", piece = "lights.barrel_lantern", x = 20, y = 20, z = -166, f = 0, solid = false },
    -- the cave floor between the lines: spoil, old carts, a lantern post
    { id = "sq18_spoil", piece = "desert.rock_shards", x = 0, y = 0, z = 60, f = 0, solid = false, scale = 0.5 },
    { id = "sq18_oldcart", piece = "pol_b.handcar", x = 40, y = 0, z = 100, f = 30, scale = 0.7 },
    { id = "sq18_post", piece = "original3.lantern_post", x = -40, y = 0, z = 110, f = 0, solid = false },
  },
  doors = {
    { id = "to_gallery", x = 0, y = 0, z = 192, r = 10, to = { room = "plus:i3_gallery", entry = 4 } },
  },
}
