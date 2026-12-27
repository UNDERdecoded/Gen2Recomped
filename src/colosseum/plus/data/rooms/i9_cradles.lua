-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4, user 2026-12-26) room "plus:i9_cradles": B4 THE WORKS - THE CRADLE HALL (chapter I9,
-- quests/i9.lua). The end of the line: concentrate from the vats is piped into DOSING CRADLES where captured POKeMON lie under
-- violet light, being "primed" for Cipher's machines. The DISPATCH BOARD names the deliveries - Realgam's domes, the lab, and
-- one old line: PROJECT AERIE - 2 units master grade - DELIVERED. mine/MineShapes: in from the press hall (south), the CRADLE
-- HALL (two rows of cradles), the VAT GALLERY west, the DISPATCH OFFICE east (the board, the REFINERY LEDGER), the north
-- DESCENT behind the works' blast door (opens with i9.shutdown), a dead-end cable run NE (a find).
-- After THE SHUTDOWN (plus:i9_press) the cradles open: the six POKeMON are freed (not Shadow yet); one CHIMECHO stays with Wes
-- (a gift, its bell ringing true again; quests/i9.lua chimecho). Trainers: SCIENTIST ORIEL (the office), REFINERY FOREMAN
-- GRAMM (Shadow PUPITAR) at the blast door. Original models: brightvein.cradle / vat / shadow_* (make_library_models_i9b.py).
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 46 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local OFF = { flag = "i9.shutdown" }
local RUN = { flag = "i9.shutdown", is = false }
local VIO = { 0.62, 0.32, 0.95 }
local props = {
  { id = "cr_lan1", piece = "brightvein.lantern", x = 36, y = 0, z = 230, f = 0 },
  { id = "cr_shore1", piece = "brightvein.timber_set", x = 0, y = 0, z = 190, f = 0, scale = 1.0, solid = false },
  -- the vat gallery: three vats on their catwalk rings, pipes into the hall
  { id = "cr_vat1", piece = "brightvein.vat", x = -210, y = 0, z = -6, f = 0, scale = 1.0 },
  { id = "cr_vat2", piece = "brightvein.vat", x = -250, y = 0, z = -50, f = 0, scale = 1.0 },
  { id = "cr_vat3", piece = "brightvein.vat", x = -180, y = 0, z = 40, f = 0, scale = 0.9 },
  { id = "cr_pipes", piece = "cipher_lab.machine_pipes", x = -120, y = 0, z = 50, f = 90, scale = 0.7 },
  -- the dispatch office: the board (a gauge panel), the desk with the ledger, crates stencilled for Realgam
  { id = "cr_board", piece = "crawler.gauge_panel", x = 240, y = 0, z = -40, f = 270, scale = 0.9 },
  { id = "cr_desk", piece = "original3.workbench", x = 206, y = 0, z = 6, f = 0, scale = 0.8 },
  { id = "cr_crates", piece = "cipher_lab.metal_crates", x = 236, y = 0, z = 30, f = 20, scale = 0.6 },
  -- the descent: the blast door's frame, shadow crystal spilled by the door, a lantern
  { id = "cr_shadow1", piece = "brightvein.shadow_s", x = -40, y = 0, z = -150, f = 30, solid = false },
  { id = "cr_shadow2", piece = "brightvein.shadow_m", x = 50, y = 0, z = -226, f = 200, scale = 0.8, solid = false },
  { id = "cr_lan2", piece = "brightvein.lantern", x = 40, y = 0, z = -170, f = 0 },
  { id = "cr_post", piece = "cipher_lab.pipe_post_a", x = 170, y = 0, z = -214, f = 0, scale = 0.8 },
}
-- the six cradles, two rows facing the aisle; their violet light dies at the shutdown
local CRADLES = { { -70, 110 }, { -70, 50 }, { -70, -10 }, { 70, 110 }, { 70, 50 }, { 70, -10 } }
local glows = {}
for i, c in ipairs(CRADLES) do
  props[#props + 1] = { id = "cr_cradle" .. i, piece = "brightvein.cradle", x = c[1], y = 0, z = c[2], f = c[1] < 0 and 90 or 270, scale = 0.95 }
  glows[#glows + 1] = { c[1], 10, c[2], 14, c = VIO, a = 0.42, pulse = 1.5 + i * 0.2, when = RUN }
  glows[#glows + 1] = { c[1], 10, c[2], 12, c = { 0.95, 0.85, 0.6 }, a = 0.2, when = OFF }
end
glows[#glows + 1] = { -210, 20, -6, 14, c = VIO, a = 0.34, pulse = 3 }
glows[#glows + 1] = { -250, 20, -50, 14, c = VIO, a = 0.34, pulse = 2.6 }
return {
  kind = "room",
  id = "plus:i9_cradles",
  base = "M2_houseA_1F",
  title = "THE BRIGHTVEIN - B4 THE WORKS (CRADLE HALL)",
  densityClass = "cave",
  -- 1 = in from the press hall (south); 2 = back up the descent from the Heartvein (north)
  entries = { { 0, 0, 262, 180 }, { 0, 0, -276, 0 } },
  ground = {
    seatProps = true,
    kind = "cave", x0 = -320, z0 = -320, x1 = 320, z1 = 320,
    wallH = 110,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 28 },
    exitMark = true,
    dress = { floor = DIRT, wall = ROCK, trim = ROCK },
    clear = { 0.014, 0.008, 0.02 },
    light = { amb = { 0.3, 0.24, 0.34 }, inf = { { 0.2, 0.9, 0.4, 0.5, 0.4, 0.56 } },
      pts = { { 0, 50, 50, 0.7, 0.4, 1.0 }, { 222, 40, -20, 1.0, 0.8, 0.5 }, { -230, 40, -30, 0.6, 0.36, 0.9 }, { 0, 40, 250, 1.0, 0.7, 0.4 } } },
    terrain = { surfaces = { rock = ROCK, gravel = DIRT }, cliffs = { surface = "rock" } },
    polish = {
      rock = ROCK,
      faces = { inset = 4, peaks = 14, tint = { 132, 118, 146 } },
      scree = { n = 0.6, r = 5, h = 3 },
      surfaces = { gravel = DIRT },
    },
  },
  fx = { haze = { 0.06, 0.03, 0.09, 0.14 } },
  look = {
    dust = { rate = 6, x0 = -320, z0 = -320, x1 = 320, z1 = 320, h = 60, c = { 0.75, 0.55, 0.95 }, a = 0.24, wind = 0.4 },
    mist = { { 0, 0, 50, y = 3, c = { 0.32, 0.22, 0.42 }, a = 0.18 } },
    glows = glows,
    grade = { 0.98, 0.9, 1.04, 0.06, vignette = 0.52 },
  },
  obstacles = {
    -- the works' BLAST DOOR across the descent (opens with the shutdown)
    { id = "cr_blast", kind = "gate", x = 4, y = 0, z = -196, w = 90, d = 10, when = OFF, look = "i9.blast_look", piece = "brightvein.seal" },
    { id = "cr_sign", kind = "sign", x = 36, y = 0, z = 214, f = 0, look = "i9.sign_cradles", piece = "original3.signpost_old" },
  },
  npcs = {
    { id = "cr_oriel", char = 23, x = 196, y = 0, z = -30, f = 270, trainer = "i9.oriel", sight = 50, name = "i9.oriel_name" },
    { id = "cr_gramm", char = 43, x = -24, y = 0, z = -150, f = 0, trainer = "i9.gramm", sight = 60, name = "i9.gramm_name" },
  },
  triggers = {
    { id = "i9_cradles_in", x = 0, y = 0, z = 240, w = 50, d = 16, script = "i9.cradles_in", walkIn = true },
    { id = "i9_cradle", x = 0, y = 0, z = 50, w = 60, d = 140, script = "i9.cradle", walkIn = false },
    { id = "i9_dispatch", x = 228, y = 0, z = -40, w = 14, d = 14, script = "i9.dispatch_board", walkIn = false },
    { id = "i9_ledger", x = 206, y = 0, z = 20, w = 14, d = 10, script = "i9.ledger", walkIn = false },
    { id = "i9_descent", x = 0, y = 0, z = -286, w = 40, d = 10, script = "i9.descent", walkIn = true },
  },
  props = props,
  finds = {
    { id = "cr_f1", x = 186, z = -200, item = 25, n = 1 },                     -- MAX REVIVE (the cable run's end)
    { id = "cr_f2", x = -262, z = 38, item = 23, n = 2 },                      -- FULL HEAL x2 (the vat gallery's nook)
  },
  doors = {
    { id = "to_press", x = 0, y = 0, z = 300, r = 12, to = { room = "plus:i9_press", entry = 2 } },
    { id = "to_heart", x = 0, y = 0, z = -306, r = 12, to = { room = "plus:i9_heart", entry = 1 }, when = OFF },
  },
}
