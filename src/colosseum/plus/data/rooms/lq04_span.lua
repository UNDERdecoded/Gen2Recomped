-- COLOSSEUM+ GROUDON round 2 room "plus:lq04_span": THE COLLAPSING SPAN (LQ04 "The Dry Season", COLOSSEUM_PLUS.md 26.5 #2).
-- West out of the containment hall the crew's maintenance CATWALK crosses a magma chasm to the CONVERTER CORE. As Wes
-- sets foot on it, KESSIT's crew knocks out its hangers: the sections DROP one after another behind him (plus/lava/
-- LavaField `lava.span`: each section a moving block, its fall timed along the route - a chase toward the camera).
-- PUZZLE: THE FORK - half-way the catwalk splits; the WEST arm is already sheared off at its tip (a dead end: the
-- collapse catches anyone who takes it); the EAST arm runs on. A section dropping under Wes = a fall: scorched (6 %),
-- hauled back up to the north ledge by the safety line, the span's sections re-hung on their hooks - never a
-- soft-lock. Across: the span is gone for good (the way back is through the core).
-- The catwalk's straight runs are exact rects (shape `open`) so its sections cover every walkable cell.
local FLOOR = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 44 }
local ROCK = { room = "D2_magma_1", mat = 1, px = { 566, 20, 240, 300 }, tile = 48 }
local WALL = { room = "D2_magma_1", mat = 1, px = { 820, 10, 200, 320 }, tile = 60 }
local BANK = { room = "D2_magma_1", mat = 1, px = { 816, 340, 208, 150 }, tile = 40 }
-- the catwalk: straight runs 28 u wide; sections 28 u long, numbered along the route (the stub after the fork)
local W = 14
local MAIN = { { 0, -236 }, { 0, -120 }, { 120, -120 }, { 120, 10 }, { -40, 10 }, { -40, 140 }, { 60, 140 }, { 60, 200 } }
local STUB = { { 0, -120 }, { -120, -120 }, { -120, -40 } }
local function runs(pts)
  local out = {}
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    out[#out + 1] = { math.min(a[1], b[1]) - W, math.min(a[2], b[2]) - W, math.max(a[1], b[1]) + W, math.max(a[2], b[2]) + W }
  end
  return out
end
local function sections(pts, k0, prefix, from)
  local out, k = {}, k0
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local L = math.abs(b[1] - a[1]) + math.abs(b[2] - a[2])
    local n = math.max(1, math.floor(L / 28 + 0.5))
    for s = 0, n - 1 do
      local t0, t1 = s / n, (s + 1) / n
      local x0, z0 = a[1] + (b[1] - a[1]) * t0, a[2] + (b[2] - a[2]) * t0
      local x1, z1 = a[1] + (b[1] - a[1]) * t1, a[2] + (b[2] - a[2]) * t1
      if not (i == 1 and s == 0 and from) then
        k = k + 1
        out[#out + 1] = { id = prefix .. k, k = k, x0 = math.min(x0, x1) - W - 1, z0 = math.min(z0, z1) - W - 1, x1 = math.max(x0, x1) + W + 1, z1 = math.max(z0, z1) + W + 1 }
      end
    end
  end
  return out, k
end
local SECT, n1 = sections(MAIN, 0, "m")
local fork = 0
for _, s in ipairs(SECT) do if s.z1 >= -120 - W - 1 and s.z0 <= -120 + W + 1 and s.x0 <= 0 + W and fork == 0 then fork = s.k end end
local stub = sections(STUB, fork, "s", true)
for _, s in ipairs(stub) do SECT[#SECT + 1] = s end
-- the stub's tip is already sheared off
stub[#stub].broken = true
local OPEN = { { -80, -286, 80, -236 }, { -10, 196, 150, 270 } }
for _, r in ipairs(runs(MAIN)) do OPEN[#OPEN + 1] = r end
for _, r in ipairs(runs(STUB)) do OPEN[#OPEN + 1] = r end
-- the magma under the catwalk (seen where a section has dropped; the steel decks are drawn over it - plus/lava/LavaLook)
local UNDER = {}
for _, r in ipairs(runs(MAIN)) do UNDER[#UNDER + 1] = { r[1], r[2], r[3], r[4], 0, flow = { 1, 0.3, 0.35 } } end
for _, r in ipairs(runs(STUB)) do UNDER[#UNDER + 1] = { r[1], r[2], r[3], r[4], 0, flow = { 1, 0.3, 0.35 } } end
return {
  kind = "room",
  id = "plus:lq04_span",
  base = "M1_houseA_1F",
  title = "THE SPAN",
  -- 1 = off the containment hall's west door (the north ledge); 2 = (unused) the south ledge
  entries = { { 0, 0, -256, 0 }, { 60, 0, 236, 180 } },
  ground = { portalsE = { { x = 0, z = -292, w = 30, h = 34, face = 0, depth = 16 } }, -- polishE: visible doorways (polish/PolishPortalE)
    kind = "cave", x0 = -200, z0 = -300, x1 = 200, z1 = 260,
    wallH = -2,
    south = { h = -2, gaps = { { 42, 78 } }, porch = 28 },
    exitMark = true,
    dress = { floor = FLOOR, wall = WALL, trim = WALL },
    blocks = {},
    clear = { 0.1, 0.03, 0.02 },
    light = { amb = { 0.5, 0.36, 0.32 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.36, 0.28 } },
      pts = { { 0, 20, -150, 1.0, 0.44, 0.15, k = { 1, 0.003, 0.00006 } }, { 120, 20, -40, 1.0, 0.44, 0.15, k = { 1, 0.003, 0.00006 } },
        { -40, 20, 80, 1.0, 0.44, 0.15, k = { 1, 0.003, 0.00006 } }, { 60, 40, 230, 0.6, 0.5, 0.4, k = { 1, 0.004, 0.0001 } },
        { 0, 40, -266, 0.6, 0.5, 0.4, k = { 1, 0.004, 0.0001 } } },
      fog = { 300, 1100, 0.18, 0.06, 0.03 } },
    terrain = {
      surfaces = { rock = ROCK, bank = BANK, ash = ROCK },
      sink = 9,
      lumps = { { x = -140, y = -9, z = 60, r = 14, h = 30 }, { x = 160, y = -9, z = 120, r = 12, h = 24 }, { x = -100, y = -9, z = -200, r = 10, h = 20 },
        { x = 180, y = -9, z = -200, r = 14, h = 32 }, { x = 40, y = -9, z = 80, r = 9, h = 16 } },
    },
  },
  shape = {
    cell = 6, fill = "lava", crags = 0.03, sculpt = true,
    fillRects = { { -200, -300, 200, -250, fill = "rock" }, { -200, 230, 200, 260, fill = "rock" } },
    open = OPEN,
    paths = {},
  },
  look = {
    cam = { dist = 250, pitch = 0.8 },
    cave = {
      pts = { { -200, 266 }, { -200, 120 }, { -200, -60 }, { -196, -220 }, { -180, -290 }, { -60, -300 }, { 60, -300 }, { 180, -290 },
        { 196, -220 }, { 200, -60 }, { 200, 120 }, { 200, 266 } },
      h = 230, over = 12, amp = 16, scale = 30, foot = 4, tile = 60, seed = 71, drips = 22,
      tex = WALL, crownTex = WALL, crown = 240, tint = { 200, 150, 130 }, topDark = 0.9,
      lip = { pts = { { -210, 30 }, { 90, 210 } }, z = 266, h = 6, r = 8 },
      apron = { z = 264, depth = 260, drop = 0, bump = 1, under = 0.9, dark = true, tex = ROCK },
    },
    mist = { { 0, 0, 200, y = 2, c = { 0.6, 0.3, 0.2 }, a = 0.14, rise = 8, top = 140 } },
    grade = { 0.3, 0.12, 0.04, 0.06, vignette = 0.5, vr = 0.05, vg = 0.01, vb = 0.0 },
  },
  lava = {
    span = { sections = SECT, start = { 0, -256 }, rate = 0.46, lead = 1.4, goal = { -10, 206, 150, 270 }, flag = "lq04.span_crossed",
      armed = { flag = "lq04.seen_span" } },
    cracks = { { pts = { { -60, -270 }, { -20, -262 }, { 30, -270 } }, w = 1.8 }, { pts = { { 20, 230 }, { 70, 240 }, { 120, 230 } }, w = 1.8, ph = 1.2 } },
  },
  fx = {
    lava = UNDER,
    falls = { { -150, -100, -296, 140, 0, face = 1, reach = 30 }, { 110, 160, -296, 150, 0, face = 1, reach = 30 } },
    vents = { { -160, 0, -40 }, { 150, 0, 60, dark = true }, { -60, 0, 200 } },
    embers = 70,
    haze = { 1, 0.38, 0.12, 0.1 },
  },
  npcs = {},
  triggers = {
    { id = "lq04_span_in", x = 0, y = 0, z = -246, w = 80, d = 14, script = "lq04.span", when = { flag = "lq04.seen_span", is = false } },
  },
  props = {
    { id = "n_post_w", piece = "cipher_lab.pipe_post_b", x = -30, y = 0, z = -240, f = 0 },
    { id = "n_post_e", piece = "cipher_lab.pipe_post_b", x = 30, y = 0, z = -240, f = 0 },
    { id = "n_lamp", piece = "lights.red_light_bar", x = 0, y = 40, z = -284, f = 0, solid = false },
    { id = "n_crates", piece = "cipher_lab.metal_crates", x = -60, y = 0, z = -270, f = 0, scale = 0.6 },
    { id = "n_drums", piece = "under.barrels_pair", x = 60, y = 0, z = -272, f = 0 },
    { id = "s_lantern", piece = "lights.barrel_lantern", x = 20, y = 0, z = 210, f = 0, solid = false },
    { id = "s_lantern2", piece = "lights.barrel_lantern", x = 130, y = 0, z = 220, f = 0, solid = false },
    { id = "s_rock", piece = "mt_battle.magma_rock", x = 130, y = 0, z = 252, f = 120, scale = 0.36, solid = false },
  },
  doors = {
    { id = "to_rig", x = 0, y = 0, z = -292, r = 10, to = { room = "plus:lq04_rig", entry = 2 } },
    { id = "to_core", x = 60, y = 0, z = 282, r = 10, to = { room = "plus:lq04_core", entry = 1 } },
  },
}
