-- COLOSSEUM+ RAILBIKE room "plus:rail_car": THE ORRE RAIL's PASSENGER CAR (COLOSSEUM_PLUS.md 42.1 / 42.5) - where every ride plays
-- (quest rail: the ride scene, now and then the CIPHER hijack).
-- railbike2 (coordinator's judgement of r1: "a wide warehouse hall, primitive cubes for luggage, grass streaks, blank windows, a
-- black void"): REBUILT as a real narrow car from ORIGINAL pieces (library rb2): one aisle down the middle, SEAT BAYS (two
-- facing benches) either side, a WINDOW BAY over each pair on the window side (open sashes, a wainscot, a sconce, the
-- overhead LUGGAGE RACK with suitcases, bags and a bedroll), a varnished plank floor with a runner, a ceiling with pendant
-- lamps (faces turned down: seen from inside, never from the field camera above), the END WALLS with their vestibule doors,
-- the CONDUCTOR'S NOOK at the east end. The car is cut away on the camera's side (the game's interiors are seen that way); it
-- stands on its track in the open desert under the sky (lib_rb2_ground) - no void - and the land outside SLIDES PAST
-- (far mesas, a rock cut, the telegraph poles: scenery strips scrolled at three speeds by plus/railbike/RailCar, with a sway).
--   ~40 u across inside (about 3.9 m: two 13 u benches and a 14 u aisle - Wes is 17.5 u tall), 400 u long.
--   entry 1 = the aisle by Wes's seat bay (the ride starts on a walk-in there); the west door = back onto the platform of the
--   ride's end (a CONTINUE inside the car is never a dead end).
local PLAIN = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 30 } -- (the hall's own surfaces: plain riveted iron under the car's floor tiles - r1's streaky diner deck is gone)
local HIJ = { flag = "rail.hijack_on" }
local props = {
  { id = "rail_car_ground", piece = "rb2.ground", x = 0, y = 0, z = 0, f = 0, solid = false, noSeat = true },
  { id = "rail_car_end_w", piece = "rb2.end", x = -200, y = 0, z = 0, f = 90 },
  { id = "rail_car_end_e", piece = "rb2.end", x = 200, y = 0, z = 0, f = 270 },
  { id = "rail_car_nook", piece = "rb2.nook", x = 182, y = 0, z = -14, f = 0 },
}
-- the floor and the ceiling, one 40 u tile a bay; the window bays along the north side (the racks' mixes alternate)
for i = 0, 9 do
  local x = -180 + i * 40
  props[#props + 1] = { id = "rail_car_floor" .. i, piece = "rb2.floor", x = x, y = 0, z = 0, f = 0, solid = false, noSeat = true }
  props[#props + 1] = { id = "rail_car_ceil" .. i, piece = "rb2.ceiling", x = x, y = 0, z = 0, f = 0, solid = false, noSeat = true }
  props[#props + 1] = { id = "rail_car_w" .. i, piece = (i % 2 == 0) and "rb2.wall_a" or "rb2.wall_b", x = x, y = 0, z = -20, f = 0, solid = false }
end
-- the seat bays: a pair of facing benches either side of the aisle, under each window (the nook's and the doors' bays free)
for i = 1, 8 do
  local x = -180 + i * 40
  if i < 8 then
    props[#props + 1] = { id = "rail_car_seat_n" .. i, piece = "rb2.seats", x = x, y = 0, z = -20, f = 0 }
    props[#props + 1] = { id = "rail_car_seat_s" .. i, piece = "rb2.seats", x = x, y = 0, z = 20, f = 180 }
  end
end
-- im1: the two free window bays at the car's ends: the padded pair with its lamp table (piece rb1.seat), turned to the window, clear of the aisle
for n, x in ipairs({ -178, 140 }) do props[#props + 1] = { id = "rail_car_pair_" .. n, piece = "rb1.seat", x = x, y = 0, z = -12, f = 90, scale = 0.66 } end
-- the land outside, sliding past (RailCar): two strips a layer, end to end
for n, x in ipairs({ -400, 400 }) do props[#props + 1] = { id = "rail_sc_far_" .. n, piece = "rb2.far", x = x, y = -16, z = -760, f = 0, scale = 1.6, solid = false, noSeat = true } end
for n, x in ipairs({ -300, 300 }) do props[#props + 1] = { id = "rail_sc_mid_" .. n, piece = "rb2.mid", x = x, y = -16, z = -240, f = 0, solid = false, noSeat = true } end
for n, x in ipairs({ -200, 200 }) do props[#props + 1] = { id = "rail_sc_near_" .. n, piece = "rb2.near", x = x, y = -16, z = -64, f = 0, solid = false, noSeat = true } end
for n, x in ipairs({ -200, 200 }) do props[#props + 1] = { id = "rail_sc_south_" .. n, piece = "rb2.near", x = x, y = -16, z = 70, f = 180, solid = false, noSeat = true } end
return {
  kind = "room",
  id = "plus:rail_car",
  base = "M1_houseA_1F",
  title = "ORRE RAIL - PASSENGER CAR",
  entries = { { -22, 0, 0, 90 } },
  ground = {
    kind = "hall", x0 = -200, z0 = -20, x1 = 200, z1 = 20,
    wallH = 3,  -- (the car's own walls are the bays' models; the hall gives the collision and a sill)
    perim = 1,  -- cpol4: the hall's walls DRAWN 1 u thin (the collision keeps HmGround.PERIM): the 24 u riveted-iron sill read as a grey slab across the default camera's foreground, past the cut-away side
    south = { h = 0.5, gaps = {}, porch = 0 },  -- (railbike2: no grey sill band across the camera's side)
    dress = { floor = PLAIN, wall = PLAIN, band = PLAIN, trim = PLAIN, plate = PLAIN },
    walls = {},
    clear = { 0.66, 0.78, 0.9 },   -- the desert sky behind everything (no void)
    light = { amb = { 0.64, 0.6, 0.54 }, inf = { { 0.35, 0.8, 0.45, 0.85, 0.78, 0.64 } },
      pts = { { -120, 36, 0, 1.0, 0.82, 0.55 }, { 0, 36, 0, 1.0, 0.82, 0.55 }, { 120, 36, 0, 1.0, 0.82, 0.55 } } },
  },
  look = {
    cam = { dist = 96, pitch = 0.29 }, -- cpol2 (coordinator: "the high camera sees over the car walls"): the eye ~37 u up, under the walls' tops (was 150 / 0.78)
    grade = { 1.0, 0.96, 0.9, 0.03, vignette = 0.35 },
  },
  npcs = {
    { id = "rail_conductor", char = 18, x = 172, y = 0, z = 6, f = 270, name = "rail.conductor_name" },
    { id = "rail_pass_a", char = 12, x = 146, y = 0, z = 12, f = 270, name = "rail.passenger_name" },
    { id = "rail_pass_b", char = 16, x = -176, y = 0, z = 12, f = 90, name = "rail.passenger_name" },
    { id = "rail_peon_a", char = 30, x = 190, y = 0, z = 4, f = 270, name = "rail.peon_name", when = HIJ },
    { id = "rail_peon_b", char = 30, x = -190, y = 0, z = 4, f = 90, name = "rail.peon_b_name", when = HIJ },
  },
  triggers = {
    { id = "rail_car_ride", x = -22, y = 0, z = 0, w = 12, d = 6, script = "rail.ride", walkIn = true, when = { flag = "rail.riding" } },
    { id = "rail_car_leave", x = -193, y = 0, z = 0, w = 6, d = 8, script = "rail.leave", walkIn = true },
    { id = "rail_car_in", x = 0, y = 0, z = 0, w = 200, d = 20, script = "rail.car_in", walkIn = true },
  },
  props = props,
}
