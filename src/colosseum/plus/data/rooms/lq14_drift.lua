-- COLOSSEUM+ DEOXYS round 1 room "plus:lq14_drift": THE HALO PLATFORM - DRIFT BAY (LQ14 The Fallen Star, COLOSSEUM_PLUS.md
-- 22). Past the docking ring's sealed breach. The platform's cargo bay, its gravity ring DEAD: ZERO-G. Push off and float
-- in a straight line until a crate stops you (the drift is hm/HmGym11's ICE slide - one sheet over the whole bay; its
-- glossy ice is NOT drawn here: plus/space/SpaceLook hides it and draws floating debris, frost motes and the CARGO CRATES
-- whose collision is this room's ground.walls). The bay's air is THIN: an O2 meter drains while Wes is over the bay floor
-- (45 s; out of air = back at the south mag-deck with a full tank - no damage, never a soft-lock); an ELECTRIC-type
-- POKeMON can restart the dead AIR PLANT on the south mag-deck (TYPE PUZZLE `generator`, optional) and the drain stops.
-- The way: the south mag-deck (in) -> onto the bay ONLY at the middle column (the racks close the rest) -> eleven pushes
-- (solved by the kit's gen/drift.py: 11 moves; every reachable spot can still float back to the start or out) -> off
-- the bay ONLY at the east gap of the north racks -> VOID HAND ISOLDE (sight) -> THE SPINE HATCH (welded: round 2).
-- Grid: 11 x 12 cells of 28 u (x -154..154, z -196..140). A NEW room in the Cipher lab's panels by reference, dark;
-- ORIGINAL: the windows on space (Earth), the crates, the debris, the grab rails.
local FLOOR = { room = "D1_labo_B1", mat = 17, px = { 768, 256, 128, 128 }, tile = 40 }
local WALL = { room = "D1_labo_B1", mat = 17, px = { 0, 0, 128, 256 }, tile = 34 }
local BAND = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60 }
local PLATE = { room = "D1_labo_B1", mat = 17, px = { 896, 256, 128, 128 }, tile = 40 }
local CRATES = {
  { -154, -56, -126, -28, 22 }, { -126, -112, -98, -84, 22 }, { -70, 56, -42, 84, 22 }, { -14, -84, 14, -56, 22 },
  { 14, -196, 42, -168, 22 }, { 14, -56, 42, -28, 22 }, { 14, 84, 42, 112, 22 }, { 42, 0, 70, 28, 22 },
  { 42, 112, 70, 140, 22 }, { 98, 56, 126, 84, 22 }, { 126, -28, 154, 0, 22 },
}
local walls = {
  -- the north wall (the windows) and the north mag-deck's racks: off the bay only at the east gap (x 70..98)
  { -154, -250, 154, -238, 70 },
  { -154, -206, 66, -196, 12 }, { 102, -206, 154, -196, 12 }, -- (the gap 4 u wider than its column each side: no grazing)
  -- the south mag-deck's racks: onto the bay only at the middle (x -14..14)
  { -154, 140, -14, 150, 12 }, { 14, 140, 154, 150, 12 },
  -- deoxys1 (no square boxes): the north mag-deck's EQUIPMENT BAY fills its west end; the suit room juts into the south
  -- mag-deck's east end
  { -154, -238, -60, -206, 44 }, { 110, 176, 154, 210, 12 },
}
local blocks = {}
for _, c in ipairs(CRATES) do blocks[#blocks + 1] = { c[1], c[2], c[3], c[4] } end -- (collision only: SpaceLook draws the crates)
return {
  kind = "room",
  id = "plus:lq14_drift",
  base = "M1_houseA_1F",
  title = "DRIFT BAY",
  -- 1 = in from the docking ring (south mag-deck); 2 = back from the spine (deoxys2: the north mag-deck, by the hatch)
  entries = { { 0, 0, 182, 180 }, { 84, 0, -222, 0 } },
  ground = { portalsE = { { x = 84, z = -238, w = 18, h = 25, frame = 9, face = 0, kind = "steel", depth = 6 } }, -- townfit6: was z -250 depth 12 = inside the 12 u wall (its face is z -238): the hatch could not be seen -- polishE: visible doorways (polish/PolishPortalE)
    kind = "hall", camCut = { h = 12 }, -- deoxys1: the POLISH audit's c SOUTH rows - walls south of a walk drawn as low shelves (collision unchanged)
    x0 = -154, z0 = -250, x1 = 154, z1 = 210,
    wallH = 80,
    south = { h = 9, gaps = { { -16, 16 } }, porch = 24 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, band = { room = "D1_labo_B1", mat = 17, px = { 768, 640, 256, 64 }, tile = 60, h = 6 }, trim = BAND, plate = PLATE },
    walls = walls,
    blocks = blocks,
    plates = { { -154, 150, 154, 210, 0.6 }, { -154, -238, 154, -206, 0.6 } },
    clear = { 0.0, 0.0, 0.01 },
    light = { amb = { 0.24, 0.25, 0.3 }, inf = { { -0.3, 0.8, -0.5, 0.55, 0.6, 0.72 } },
      pts = { { 0, 50, 180, 0.8, 0.7, 0.55 }, { 84, 50, -222, 0.55, 0.85, 0.7 }, { -100, 46, -60, 0.4, 0.5, 0.75 }, { 100, 46, 40, 0.4, 0.5, 0.75 } } },
    polish = {
      faces = false,
      hall = {
        pilasters = { every = 56, w = 8, d = 4, s = "band", base = { h = 5, d = 2, s = "plate" }, cap = { h = 4, d = 3, s = "band" } },
        cornice = { h = 6, d = 4, s = "band" },
        skirting = { h = 5, d = 1.5, s = "plate" },
        floor = {
          -- the bay floor's tie-down grid (darker plates) and the two mag-decks' yellow-framed plates
          -- deoxys2 (coordinator: "the drift bay's grid look"): the tie-down grid only on the float lanes; the rest
          -- worn deck plates of mixed tints, scuffed by the crates
          grates = { { -14, -196, 14, 140, s = "band", tint = { 70, 72, 84 } }, { 70, -196, 98, -120, s = "band", tint = { 70, 72, 84 } } },
          patches = nil,
          inlays = { { -150, 152, 150, 206, s = "plate", tint = { 150, 150, 164 }, frame = { w = 2.5, h = 0.8, s = "band" } },
            { -150, -236, 150, -208, s = "plate", tint = { 150, 150, 164 }, frame = { w = 2.5, h = 0.8, s = "band" } } },
          ao = { w = 16, a = 0.6 },
        },
        rim = { w = 100, s = "band", face = "wall", tint = { 100, 100, 118 } },
        apron = { depth = 120, s = "floor", tint = { 110, 110, 126 } },
      },
    },
  },
  space = {
    sky = { stars = 1400, seed = 14, earth = { dir = { -0.5, 0.35, -1 }, size = 16, sun = { 0.8, 0.3, 0.55 } }, sun = { dir = { 0.9, 0.5, -0.6 }, size = 2.5 } },
    windows = { { x0 = -140, x1 = -24, z = -238, y0 = 18, y1 = 62, earth = 0.3 }, -- townfit6: the east window (24..140) ran straight across the hatch at x 84: two windows, one each side of it
      { x0 = 4, x1 = 58, z = -238, y0 = 18, y1 = 62, earth = 0.7 }, { x0 = 110, x1 = 144, z = -238, y0 = 18, y1 = 62, earth = 0.9 } },
    stage = 2,
    crates = CRATES,
    drift = { { x0 = -154, z0 = -196, x1 = 154, z1 = 140 } },
    rails = { { x = -90, z = 150, w = 40 }, { x = 90, z = 150, w = 40 }, { x = 30, z = -204, w = 30 }, { x = 128, z = -204, w = 30 } },
    air = { secs = 45, zones = { { x0 = -154, z0 = -196, x1 = 154, z1 = 140, sealed = { flag = "lq14.airplant" } } }, home = { x = 0, z = 182, f = 180 } },
    grade = { 0.55, 0.7, 1.0, 0.05 },
    -- deoxys2: cargo NETS slung between crates (sagging cables), loose cable runs drifting off the racks, a vent's frost
    cables = {
      { pts = { { -140, 24, -42 }, { -112, 26, -98 } }, sag = 5, n = 4 }, { pts = { { 28, 24, -42 }, { 56, 24, 14 } }, sag = 4, n = 4 },
      { pts = { { 28, 24, 98 }, { 56, 24, 126 } }, sag = 4, n = 4 }, { pts = { { -150, 40, 146 }, { 150, 40, 146 } }, pipe = true, r = 1.6 },
      { pts = { { -150, 60, -204 }, { 66, 60, -204 } }, pipe = true, r = 1.8 },
    },
    steam = { { -120, 2, 196, rate = 2, vy = 6, life = 2.0, c = { 0.75, 0.85, 1.0 } } },
  },
  look = {
    pools = { { 0, 180, 40, c = { 1.0, 0.85, 0.6 }, a = 0.18 }, { 84, -222, 30, c = { 0.6, 0.9, 0.7 }, a = 0.18 }, { -100, -60, 50, c = { 0.5, 0.6, 1.0 }, a = 0.1 },
      { 100, 40, 50, c = { 0.5, 0.6, 1.0 }, a = 0.1 } },
  },
  obstacles = {
    -- THE DRIFT: one ice sheet over the bay floor (hm/HmGym11's slide; not drawn - SpaceLook)
    { id = "lq14_drift_sheet", kind = "ice", x = 0, y = 0, z = -28, w = 308, d = 336 },
    -- the AIR PLANT (TYPE PUZZLE: ELECTRIC - optional; the loan POKeMON otherwise)
    { id = "lq14_airplant", kind = "type", thing = "generator", x = -110, y = 0, z = 178, f = 0, flag = "lq14.airplant",
      look = "lq14.airplant_look", hint = "lq14.airplant_hint", solvedLine = "lq14.airplant_solved", doneLook = "lq14.airplant_done" },
    { id = "lq14_drift_board", kind = "sign", x = 60, y = 0, z = 196, f = 0, look = "lq14.drift_board", piece = "signage.chalkboard" },
  },
  npcs = {
    { id = "lq14_isolde", char = 75, x = 134, y = 0, z = -224, f = 270, trainer = "lq14.isolde", sight = 64, name = "lq14.isolde_name" },
  },
  triggers = {
    { id = "lq14_drift_in", x = 0, y = 0, z = 170, w = 40, d = 14, script = "lq14.drift" },
    { id = "lq14_drift_out", x = 84, y = 0, z = -212, w = 26, d = 8, script = "lq14.drift_out" },
    { id = "lq14_spine_at", x = 84, y = 0, z = -228, w = 26, d = 6, script = "lq14.spine", when = { flag = "lq14.welds", is = false } },
  },
  props = {
    -- the south mag-deck: lockers, the suit rack, lamps; the north: the spine hatch's frame, lamps
    { id = "lock_1", piece = "interiors.locker", x = 104, y = 0, z = 190, f = 270 },
    { id = "lock_2", piece = "interiors.locker", x = 146, y = 0, z = 160, f = 0 },
    { id = "box_s", piece = "under.metal_box", x = -146, y = 0, z = 196, f = 0, scale = 0.7 },
    { id = "hatch_l", piece = "cipher_lab.pipe_post_b", x = 64, y = 0, z = -240, f = 0 },
    { id = "hatch_r", piece = "cipher_lab.pipe_post_b", x = 104, y = 0, z = -240, f = 0 },
    { id = "hatch_lamp", piece = "lights.red_light_bar", x = 84, y = 56, z = -240, f = 0, solid = false },
    { id = "fan_n", piece = "cipher_lab.fan_frame", x = -84, y = 66, z = -240, f = 0, solid = false },
    { id = "tube_s1", piece = "lights.tube_light_b", x = -152, y = 50, z = 170, f = 90, solid = false },
    { id = "tube_s2", piece = "lights.tube_light_b", x = 152, y = 50, z = 120, f = 270, solid = false },
    { id = "tube_n1", piece = "lights.tube_light", x = 0, y = 68, z = -240, f = 0, solid = false },
    { id = "clamp_1", piece = "cipher_lab.floor_clamp", x = -100, y = 0, z = 100, f = 0, solid = false },
    { id = "clamp_2", piece = "cipher_lab.floor_clamp", x = 100, y = 0, z = -120, f = 0, solid = false },
  },
  doors = {
    { id = "to_dock", x = 0, y = 0, z = 228, r = 10, to = { room = "plus:lq14_dock", entry = 2 } },
    { id = "to_spine", x = 84, y = 0, z = -236, r = 8, stepIn = true, _bld = "polishE", look = { room = "M4_out", set = 2, x = 84, y = 0, z = -235.6, f = 0 --[[ townfit6: was z -240, behind the wall's face ]] }, to = { room = "plus:lq14_spine", entry = 1 }, when = { flag = "lq14.welds" } }, -- deoxys2 -- polishE: the game's door panel (hm/HmDoor; shut while locked) - Wes stops, it opens, he walks in (polish/DoorStepB)
  },
}
