-- COLOSSEUM+ DEOXYS round 1 room "plus:lq14_control": THE STARFALL RANGE - MISSION CONTROL (LQ14's key quest, COLOSSEUM_PLUS.md
-- 22). Past the propellant hall's interlocked door. A NEW layout (hm/HmGround "hall") in the Cipher lab's panels
-- (D1_labo_B1) by reference; rows of the disc's office desks and chairs with green screens, terminals (DiscSets), tube
-- lights. ORIGINAL: the wall-sized TRACKING SCREEN (plus/space/SpaceLook: the flight's arc to the moon - violet glitches
-- while the crew hold the range, clean green once it is retaken), the crew's darkness over the FLIGHT CONSOLE (an UMBRAL
-- FILM) and the lines they ran from it (plus/umbral/UmbralLook).
--   * three rows of consoles facing the screen, a centre aisle; LIEUTENANT ODILE HARKE (a double) before the console;
--   * THE TAKEOVER at the FLIGHT CONSOLE (a LIGHT POKeMON's glow): every darkness line on the range turns gold, the pods
--     in the propellant hall open, the screen comes clean; NOEMI ODA comes in to her desk (west): the LAUNCH KEY + a rest.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local TAKEN = { flag = "lq14k.takeover" }
local rows = {}
-- the console rows: desk + chair + screen at x = +-50 / +-110, z = 40 / -30 (the aisle x -24..24 stays clear)
-- the operators' chairs behind the console rows (the consoles themselves are SpaceLook's, original)
local function row(z, y)
  for _, x in ipairs({ -110, -80, -50, 50, 80, 110 }) do
    rows[#rows + 1] = { id = ("chair_%s_%s"):format((tostring(x):gsub("-", "m")), (tostring(z):gsub("-", "m"))), piece = "interiors.office_chair", x = x, y = y, z = z, f = 180, solid = false }
  end
end
row(60, 12); row(-10, 6)
local props = {
    { id = "pe2_d1_1", piece = "legends.relay_rack", x = -6, y = 0, z = -92, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_2", piece = "signage.wall_terminal", x = 8, y = 0, z = -92, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d1_3", piece = "interiors.locker", x = -20, y = 0, z = -92, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_1", piece = "legends.relay_rack", x = -66, y = 0, z = -94, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_2", piece = "signage.wall_terminal", x = -52, y = 0, z = -94, f = 0 }, -- polishE2: density (REF11 near / walk)
    { id = "pe2_d2_3", piece = "interiors.locker", x = -80, y = 0, z = -94, f = 0 }, -- polishE2: density (REF11 near / walk)
  -- the FLIGHT CONSOLE under the screen (its darkness is the film), ODA's desk (west), the crew's crates
  { id = "console_l", piece = "signage.wall_terminal", x = -36, y = 0, z = -184, f = 0 },
  { id = "console_r", piece = "signage.wall_terminal", x = 36, y = 0, z = -184, f = 0 },
  { id = "oda_desk", piece = "interiors.desk", x = -120, y = 0, z = -120, f = 90 },
  { id = "oda_chair", piece = "interiors.office_chair", x = -136, y = 0, z = -120, f = 90, solid = false },
  { id = "crates", piece = "cipher_lab.metal_crates", x = 130, y = 0, z = -96, f = 270, scale = 0.6 },
  { id = "booth_lamp", piece = "lights.wall_lamp_round", x = 98, y = 30, z = -150, f = 90, solid = false },
  { id = "records_1", piece = "interiors.locker", x = -104, y = 0, z = 150, f = 270 },
  { id = "records_2", piece = "interiors.locker", x = -104, y = 0, z = 176, f = 270 },
  { id = "box", piece = "under.metal_box", x = 140, y = 0, z = 132, f = 0, scale = 0.8 }, -- polishE3: moved off the new corner mass
  { id = "rail_t2w", piece = "cipher_lab.pipe_post_a", x = -30, y = 12, z = 96, f = 0 },
  { id = "rail_t2e", piece = "cipher_lab.pipe_post_a", x = 30, y = 12, z = 96, f = 0 },

  { id = "planter_e", piece = "realgam.planter_box", x = 102, y = 0, z = 170, f = 0 }, -- polishE3: moved off the new corner mass
  { id = "tube_1", piece = "lights.tube_light", x = -112, y = 66, z = -198, f = 0, solid = false }, -- polishE3: moved off the new corner mass
  { id = "tube_2", piece = "lights.tube_light", x = 120, y = 66, z = -198, f = 0, solid = false },
  { id = "tube_w", piece = "lights.tube_light_b", x = -158, y = 56, z = 40, f = 90, solid = false },
  { id = "tube_e", piece = "lights.tube_light_b", x = 158, y = 56, z = 40, f = 270, solid = false },
}
for _, r in ipairs(rows) do props[#props + 1] = r end
return {
  kind = "room",
  id = "plus:lq14_control",
  base = "M1_houseA_1F",
  title = "MISSION CONTROL",
  -- 1 = in from the propellant hall (south)
  entries = { { 0, 0, 166, 180 } },
  ground = {
    kind = "hall", camCut = { h = 12 }, -- deoxys1: the POLISH audit's c SOUTH rows - walls south of a walk drawn as low shelves (collision unchanged)
    x0 = -160, z0 = -230, x1 = 160, z1 = 196,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = {
      { -160, -198, -120, -170, 70 }, -- polishE3: corner mass (NW; shape standard 23 - no square corners)
      { 110, 140, 160, 196, 12 }, -- polishE3: corner mass (SE; shape standard 23 - no square corners)
      { -160, -230, 160, -198, 90 },
      -- deoxys1 (user 2026-12-18, "no square boxes"): the flight director's GLASS BOOTH fills the north-east corner (an L plan)
      -- and the records wall closes the south-west one
      { 100, -198, 160, -110, 40 }, { -160, 124, -110, 196, 12 },
      -- polishwrap1 (POLISH E's leftover: the hall read as one rectangle from the default / zoomed camera): wall bays and
      -- column pairs break the long side walls into steps and alcoves (shape standard 23); every prop / person / trigger kept clear
      { 136, 104, 160, 124, 40, pw1 = true }, { -160, 70, -140, 100, 52, pw1 = true }, { 140, -60, 160, -24, 46, pw1 = true },
    },
    -- deoxys1: SPLIT LEVELS - the hall steps DOWN toward the screen: the back tier (12), the front tier (6), the pit (0);
    -- the centre aisle's ramps join them (as the disc's gyms' levels / ramps: a tier edge is a wall from below)
    levels = { { -160, 20, 160, 100, 12 }, { -160, -60, 160, 20, 6 } },
    ramps = { { -24, 100, 24, 124, 12, 0 }, { -24, 4, 24, 20, 6, 12 }, { -24, -76, 24, -60, 0, 6 } },
    -- collision only (drawn by SpaceLook): the console rows - the centre aisle and the side aisles stay open - and the
    -- flight console's desk
    blocks = { { -134, 28, -26, 50 }, { 26, 28, 134, 50 }, { -134, -42, -26, -20 }, { 26, -42, 134, -20 }, { -52, -196, 52, -172 } },
    plates = { { -24, -170, 24, 190, 0.6 } },
    clear = { 0.03, 0.03, 0.05 },
    light = { amb = { 0.3, 0.3, 0.36 }, inf = { { 0.3, 0.85, 0.4, 0.44, 0.44, 0.5 } },
      pts = { { 0, 50, -170, 0.6, 0.35, 1.0 }, { -110, 54, 60, 0.85, 0.85, 0.8 }, { 110, 54, 60, 0.85, 0.85, 0.8 }, { -120, 50, -120, 0.9, 0.82, 0.7 },
        { 120, 46, -120, 0.5, 0.3, 0.8 }, { 0, 46, 140, 0.8, 0.8, 0.78 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 60, w = 10, d = 5, s = "band", base = { h = 6, d = 2, s = "plate" }, cap = { h = 5, d = 3, s = "band" } },
        ledges = { { y = 84, h = 4, d = 4, s = "band" } },
        cornice = { h = 8, d = 5, s = "band" },
        skirting = { h = 6, d = 1.5, s = "plate" },
        floor = {
          inlays = { { -22, -168, 22, 188, s = "plate", tint = { 160, 162, 178 } } --[[ polishwrap1: no raised band frame (it boxed the way in: the hall read as a rectangle from the default camera) ]] },
          ao = { w = 16, a = 0.5 },
        },
        rim = { w = 110, s = "band", face = "wall", tint = { 120, 118, 136 } },
        apron = { depth = 140, s = "floor", tint = { 132, 130, 148 } },
      },
    },
  },
  space = {
    screens = { { x0 = -118, x1 = 118, z = -198, y0 = 22, y1 = 82 } },
    consoles = { { -134, 28, -26, 50, y = 12 }, { 26, 28, 134, 50, y = 12 }, { -134, -42, -26, -20, y = 6 }, { 26, -42, 134, -20, y = 6 }, { -52, -196, 52, -172, h = 14, screens = 4 } },
    screenLit = TAKEN,
  },
  look = { -- deoxys2: light pools under the console tiers and the screen's spill
    pools = { { 0, -160, 70, c = { 0.5, 0.9, 0.7 }, a = 0.16 }, { -80, 40, 40, c = { 1.0, 0.85, 0.6 }, a = 0.12 }, { 80, 40, 40, c = { 1.0, 0.85, 0.6 }, a = 0.12 },
      { 130, -150, 30, c = { 0.6, 0.8, 1.0 }, a = 0.15 } },
  },
  umbral = {
    section = TAKEN,
    tubes = {
      { id = "ctl_w", pts = { { -40, 30, -188 }, { -40, 96, -196 }, { -156, 96, -196 }, { -156, 96, 160 }, { -156, 10, 160 } }, r = 2.0 },
      { id = "ctl_e", pts = { { 40, 30, -188 }, { 40, 96, -196 }, { 156, 96, -196 }, { 156, 96, 160 }, { 156, 10, 160 } }, r = 2.0 },
    },
    films = { { id = "console_film", x0 = -34, x1 = 34, z = -168, h = 30, open = TAKEN } },
    glows = { { 0, 20, -160, 40, a = 0.4 } },
    stripes = { { -54, -170, 54, -166 } },
    lamps = { { -156, 50, -120 }, { 156, 50, -120 } },
    grade = { a = 0.04, vignette = 0.45 },
  },
  discSets = {
    { id = "lq14_term_ctl_w", room = "D1_garage_1F", set = 3, x = -150, y = 12, z = 60, f = 90, mode = "loop", clip = 1 },
    { id = "lq14_term_ctl_e", room = "D1_garage_1F", set = 3, x = 150, y = 6, z = 0, f = 270, mode = "loop", clip = 1 },
  },
  npcs = {
    { id = "lq14k_harke", char = 75, x = 0, y = 0, z = -140, f = 0, talk = "lq14k.talk_harke", name = "lq14k.harke_name", when = { flag = "lq14k.beat_harke", is = false } },
    { id = "lq14k_oda_ctl", char = 31, x = -110, y = 0, z = -96, f = 90, talk = "lq14k.talk_oda_ctl", name = "lq14k.oda_name", when = TAKEN },
  },
  triggers = {
    { id = "lq14_control_in", x = 0, y = 0, z = 150, w = 44, d = 14, script = "lq14k.control" },
    { id = "lq14_console_at", x = 0, y = 0, z = -158, w = 46, d = 10, script = "lq14k.takeover" },
  },
  props = props,
  doors = {
    { id = "to_fuel", x = 0, y = 0, z = 214, r = 10, to = { room = "plus:lq14_fuel", entry = 2 } },
  },
}
