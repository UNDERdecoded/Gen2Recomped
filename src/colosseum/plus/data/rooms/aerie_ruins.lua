-- COLOSSEUM+ CPLUS-CREDITS-1 (cpcred1, user 2026-12-26: "In the ruins make it a playable area as well as an entrance into the
-- crashed ship"): THE AERIE WRECK - the crash site of the floating lab from the opening cinematic (docs/colosseum/CPLUS_INTRO.md
-- 4.4 "Years later - deep in the Orre desert"), at the end of R15 THE CRASH ROAD, deep in the desert west of R1. MEW and MEWTWO
-- broke out of it before it fell (they are not here: the Collector holds MEW, Captain VANE hunts MEWTWO in the GLASS LABYRINTH
-- - the fused sand of the crash's heat runs out toward those flats). What the wreck still holds is the AERIE's RECORDS: the
-- tracking log and the psi trace that lead to them (quests/cpwreck.lua).
-- The look follows the cinematic's 4.4: a dune bowl, the torn ROTOR RING arching out of the sand (north), the hull section
-- half-buried along the bowl's north side with its TORN HATCH (the way in: plus:aerie_hall), plating and racks strewn down a
-- furrow from the east (where R15 comes in), fused-glass sheets where the reactor burned. The backers' salvage crew has a
-- winch rig and a crate stack by the hatch (one trainer outside). Original layout; disc textures / library pieces BY
-- REFERENCE. Wild: cpwreck.ruins_floor.
-- 1 = in from R15 (east track), 2 = out of the wreck's hatch.
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local DIRT = { room = "M2_out", mat = 7, px = { 532, 498, 244, 116 }, tile = 64 }
local GLASS = { room = "D4_out_2", mat = 43, px = { 0, 0, 512, 512 }, tile = 70 }
local function glassPatch(x, z, r, t) return { x = x, z = z, r = r, s = "glass", tint = t or { 200, 214, 222 } } end
-- THE WRECK ITSELF: the opening cinematic's own crash-site layout (intro/CpiWreckLayout.lua M.PIECES, catalog "aerie.*",
-- CPLUS-INTRO-4's original Blender models) copied here at the same relative spots, shifted north by OZ (data files load
-- sandboxed, without require: keep the two lists in step). The BREACH's opening (36 u wide) faces south: the door into
-- THE TORN HALL stands inside its passage.
local OZ = -250
local WRECK = {
  -- cpwreck2: the breach's one catalog box swallowed THE TORN HATCH (build-right) - non-solid now, `blocks` wall it, the passage open
  { "breach", 0, -40, 0, 1.0, false }, { "hull", -175, -95, 25, 1.0, true }, { "ring", 200, -130, -35, 1.0, true }, { "dais", -95, 60, 15, 1.0, true },
  { "console", -40, 95, -20, 1.0, true }, { "debris", 120, 40, -15, 1.0, false }, { "debris", -230, 70, 60, 0.9, false }, { "debris", 60, 170, 150, 0.8, false },
  { "debris", 290, 10, -100, 0.85, false },
}
local HULL = {
  -- the strewn furrow from the east (where R15 comes in) and the salvage crew's rig at the breach
  { "crawler.racks", 300, 60, 120, 1.0 }, { "crawler.racks", 220, 160, 150, 0.9 },
  { "glasslab.crates", -70, -200, 20, 1.0 }, { "glasslab.crates", 80, -210, 340, 0.9 }, { "glasslab.console", 120, -190, 300, 1.0 },
  { "glasslab.tent", 300, -80, 250, 1.0 }, { "original3.lantern_post", -40, -222, 0, 1.0 }, { "original3.lantern_post", 40, -222, 0, 1.0 },
}
local props = {}
for i, p in ipairs(WRECK) do props[#props + 1] = { id = "cpw_wreck" .. i, piece = "aerie." .. p[1], x = p[2], y = 0, z = p[3] + OZ, f = p[4], scale = p[5], solid = p[6], noSeat = true } end
-- cpwreck2 (CPLUS-INTRO-5's detailed crash-site models): each wreck piece's non-solid DETAIL companion (aerie.<id>_det) at
-- the same x / z / f / scale, and the layout's SET DRESSING (CpiWreckLayout M.DETAIL / M.DRESSING - keep in step), shifted
-- by OZ like the pieces. The trench is flat (walk over it); the two solid crate piles sit off the road and the yard.
local DETAIL = { breach = "breach_det", hull = "hull_det", ring = "ring_det", dais = "dais_det", debris = "debris_det", console = "console_det" }
for i, p in ipairs(WRECK) do
  if DETAIL[p[1]] then props[#props + 1] = { id = "cpw_wreckd" .. i, piece = "aerie." .. DETAIL[p[1]], x = p[2], y = 0, z = p[3] + OZ, f = p[4], scale = p[5], solid = false, noSeat = true } end
end
local DRESSING = {
  { "crater", 170, 100, 8, 1.0, false }, { "scatter", 60, 10, 30, 1.0, false }, { "scatter", -135, 5, 200, 1.0, false }, { "scatter", 30, 125, 95, 0.9, false },
  { "crates", -160, 150, 30, 1.0, true }, { "crates", 245, -45, -60, 0.9, true }, { "shards", -45, 40, 20, 1.0, false }, { "shards", -175, 115, -40, 0.85, false },
}
for i, p in ipairs(DRESSING) do props[#props + 1] = { id = "cpw_dress" .. i, piece = "aerie." .. p[1], x = p[2], y = 0, z = p[3] + OZ, f = p[4], scale = p[5], solid = p[6], noSeat = true } end
for i, p in ipairs(HULL) do props[#props + 1] = { id = "cpw_ruin" .. i, piece = p[1], x = p[2], y = 0, z = p[3], f = p[4], scale = p[5], solid = false } end
for i, s in ipairs({ { -200, 40, 0, 1.0 }, { -120, 180, 80, 0.9 }, { 140, -80, 160, 1.1 }, { -300, -60, 220, 0.8 }, { 60, 260, 300, 0.9 } }) do
  props[#props + 1] = { id = "cpw_glass" .. i, piece = (i % 2 == 0) and "glasslab.fulgurite" or "glasslab.shards", x = s[1], y = 0, z = s[2], f = s[3], scale = s[4], solid = false }
end
-- cpwreck5: the density pass - the field around the hull read bare past the dressing. A ring of the crash's litter (debris,
-- plating, crates, torn cable / pipe) and wind-cut rock toward the canyon walls, denser on the furrow side (+x, where the hull
-- slid in). A fixed LCG; nothing on the trail to the hatch, the crew's yard, the breach or the two ways in. Not solid.
do
  local seed = 151707
  local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
  local TRAIL = { { 450, 120 }, { 320, 100 }, { 180, 20 }, { 60, -120 }, { 0, -230 } }
  local function nearTrail(x, z)
    for k = 1, #TRAIL - 1 do
      local a, b = TRAIL[k], TRAIL[k + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local t = math.max(0, math.min(1, ((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz)))
      if (x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2 < 55 * 55 then return true end
    end
    return false
  end
  local function clear(x, z)
    if nearTrail(x, z) then return false end
    if (x ^ 2 + (z + 230) ^ 2) < 110 * 110 then return false end                 -- the hatch yard
    if x > -90 and x < 90 and z < -230 then return false end                     -- the breach
    if (x - 390) ^ 2 + (z - 120) ^ 2 < 70 * 70 then return false end            -- the east way in
    for _, p in ipairs(props) do if p.solid and (x - p.x) ^ 2 + (z - p.z) ^ 2 < 50 * 50 then return false end end
    for _, q in ipairs({ { -60, 60 }, { 50, -195 }, { 40, -244 }, { 150, -240 }, { -330, 200 }, { 300, 220 } }) do -- the trainers, sign, plate, finds (+ their walk-up)
      if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < 75 * 75 then return false end
    end
    return true
  end
  local LIT = { "aerie.debris", "aerie.scatter", "aerie.shards", "aerie.debris_det", "aerie.scatter", "glasslab.shards", "aerie.crates" } -- (crawler cable / pipe stood up on sand: out)
  local RK = { "desert.rock_pair_low", "desert.boulder_e", "desert.rock_shards", "desert.rock_flat_b", "desert.boulder_g", "desert.rock_cluster" }
  local n = 0
  for _ = 1, 90 do
    local x, z = -400 + rnd() * 820, -360 + rnd() * 700
    local edge = math.max(math.abs(x) / 420, math.abs(z) / 370)
    if clear(x, z) and n < 46 then
      local rock = edge > 0.72 and rnd() < 0.7
      if rock or rnd() < 0.5 + (x > 0 and 0.3 or 0) then
        n = n + 1
        local list = rock and RK or LIT
        local pc = list[1 + math.floor(rnd() * #list)]
        local flat = pc == "aerie.scatter" or pc == "aerie.shards" or pc == "glasslab.shards"
        props[#props + 1] = { id = "cpw_dense" .. n, piece = pc, x = math.floor(x), y = 0, z = math.floor(z), f = math.floor(rnd() * 360), scale = (rock and 0.9 or 0.65) + rnd() * 0.5, solid = not flat, noSeat = true } -- (rocks / debris / crates block: the build-right density audit read the field as open floor)
      end
    end
  end
  -- the east way in: a rock shoulder and a torn plate either side of the trail (the audit's "near" from the spawn was 246 u)
  for i, r in ipairs({ { "desert.rock_cluster", 404, 156, 20, 1.1 }, { "desert.boulder_e", 370, 76, 70, 1.0 }, { "aerie.debris_det", 430, 70, 140, 0.55 } }) do
    props[#props + 1] = { id = "cpw_mouth" .. i, piece = r[1], x = r[2], y = 0, z = r[3], f = r[4], scale = r[5], solid = true, noSeat = true }
  end
end
-- cpwreck6: the build-right density audit on a played save still read the field as open floor (def walk 0.84 / zoom 0.90,
-- near 78 at the reach's middle, beside the trail). Wind-cut rock formations now crowd the trail's flanks (a walking lane of
-- ~40 u stays open on its line) and stand across the field as outcrops between the litter - solid (their auto / box
-- footprints block), a fixed LCG, clear of the yard, the breach, the two ways in, the trainer, the signs and the finds.
do
  local seed = 260326
  local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
  local TRAIL = { { 450, 120 }, { 320, 100 }, { 180, 20 }, { 60, -120 }, { 0, -230 } }
  local function trailDist(x, z)
    local best = math.huge
    for k = 1, #TRAIL - 1 do
      local a, b = TRAIL[k], TRAIL[k + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local t = math.max(0, math.min(1, ((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz)))
      best = math.min(best, math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2))
    end
    return best
  end
  local SPURS = { { { 320, 100 }, { 300, 220 } }, { { 180, 20 }, { 40, 40 }, { -60, 60 } }, { { 60, -120 }, { -120, -60 }, { -330, 200 } }, { { 0, -230 }, { 150, -240 } } } -- (r2: lanes from the trail to the find, the trainer, the dune find, the ring plate)
  local function spurDist(x, z)
    local best = math.huge
    for _, sp in ipairs(SPURS) do
      for k = 1, #sp - 1 do
        local a, b = sp[k], sp[k + 1]
        local dx, dz = b[1] - a[1], b[2] - a[2]
        local t = math.max(0, math.min(1, ((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz)))
        best = math.min(best, math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2))
      end
    end
    return best
  end
  local base = #props -- (r2: every prop placed before this pass - a crag never lifts litter / dressing onto its back via seatProps)
  local function clear(x, z, r)
    if trailDist(x, z) < 20 + r then return false end                             -- the walking lane on the trail
    if spurDist(x, z) < 16 + r then return false end                              -- r2: the side lanes
    for i = 1, base do local p = props[i]; if (x - p.x) ^ 2 + (z - p.z) ^ 2 < (r + (p.solid and 26 or 16)) ^ 2 then return false end end
    if (x ^ 2 + (z + 230) ^ 2) < (110 + r) ^ 2 then return false end            -- the hatch yard
    if x > -90 - r and x < 90 + r and z < -230 then return false end              -- the breach
    if (x - 390) ^ 2 + (z - 120) ^ 2 < (80 + r) ^ 2 then return false end      -- the east way in
    if x < -410 or x > 430 or z < -360 or z > 350 then return false end           -- (inside the canyon's walls)
    for _, q in ipairs({ { -60, 60 }, { 50, -195 }, { 40, -244 }, { 150, -240 }, { -330, 200 }, { 300, 220 } }) do -- the trainer, signs, finds (+ walk-up)
      if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < (60 + r) ^ 2 then return false end
    end
    for _, p in ipairs(props) do if p.solid and (x - p.x) ^ 2 + (z - p.z) ^ 2 < (r + 26) ^ 2 then return false end end
    return true
  end
  -- { piece, collider radius per unit scale (auto = 0.85 x the smaller half footprint; box pieces their footprint) }
  local FORM = { { "desert.rock_trio", 25 }, { "desert.rock_blocks", 26 }, { "desert.rock_stack", 19 }, { "desert.rock_cluster", 15 },
    { "desert.rock_pair_tall", 14 }, { "desert.boulder_g", 7 }, { "desert.rock_split", 12 } }
  local n = 0
  local function place(x, z, big)
    local fm = FORM[1 + math.floor(rnd() * (big and 3 or #FORM))]
    local sc = (big and 1.3 or 1.0) + rnd() * 0.5
    local r = fm[2] * sc
    if not clear(x, z, r) then return false end
    n = n + 1
    props[#props + 1] = { id = "cpw_crag" .. n, piece = fm[1], x = math.floor(x), y = 0, z = math.floor(z), f = math.floor(rnd() * 360), scale = sc, solid = true, noSeat = true }
    return true
  end
  -- (a) the trail's flanks: a formation every ~60 u along the line, alternating sides, just outside the lane
  local side = 1
  for k = 1, #TRAIL - 1 do
    local a, b = TRAIL[k], TRAIL[k + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local L = math.sqrt(dx * dx + dz * dz)
    local nx, nz = -dz / L, dx / L
    for s = 30, L - 10, 60 do
      local off = 46 + rnd() * 20
      local cx, cz = a[1] + dx * s / L + nx * off * side, a[2] + dz * s / L + nz * off * side
      if not place(cx, cz, false) then place(a[1] + dx * s / L - nx * off * side, a[2] + dz * s / L - nz * off * side, false) end
      side = -side
    end
  end
  -- (b) the field: a jittered 84 u grid of outcrops (bigger toward the walls)
  for gx = -390, 410, 84 do
    for gz = -340, 330, 84 do
      local x, z = gx + (rnd() - 0.5) * 50, gz + (rnd() - 0.5) * 50
      local edge = math.max(math.abs(x) / 420, math.abs(z) / 360)
      place(x, z, edge > 0.6)
    end
  end
  -- (c) the trail's middle (the zoomed frame still read 0.72 open after (a) + (b)): rock packed round the lanes
  -- r3: a 40 u grid, the biggest piece that fits at each node (rock trios / blocks / stacks, then small boulders in the gaps);
  -- flat litter (scatter / shards) may lie under a crag, anything standing (dressing, crates, chairs, detail) may not
  local FLAT = { ["aerie.scatter"] = true, ["aerie.shards"] = true, ["glasslab.shards"] = true, ["glasslab.fulgurite"] = true }
  local function clear3(x, z, r)
    if trailDist(x, z) < 20 + r or spurDist(x, z) < 16 + r then return false end -- (r4 tried 16 / 13 + a 34 u grid: the reach's middle moved and the zoomed frame read 0.64 - kept 20 / 16, 40 u)
    if (x ^ 2 + (z + 230) ^ 2) < (110 + r) ^ 2 or (x - 390) ^ 2 + (z - 120) ^ 2 < (80 + r) ^ 2 then return false end
    if x > -90 - r and x < 90 + r and z < -230 then return false end
    if x < -410 or x > 430 or z < -360 or z > 350 then return false end
    for _, q in ipairs({ { -60, 60 }, { 50, -195 }, { 40, -244 }, { 150, -240 }, { -330, 200 }, { 300, 220 } }) do
      if (x - q[1]) ^ 2 + (z - q[2]) ^ 2 < (44 + r) ^ 2 then return false end
    end
    for _, p in ipairs(props) do
      local gap = p.solid and (tostring(p.id):match("^cpw_crag") and r + 14 or r + 22) or (not FLAT[p.piece] and r + 14) or nil
      if gap and (x - p.x) ^ 2 + (z - p.z) ^ 2 < gap * gap then return false end
    end
    return true
  end
  local TRY = { { "desert.rock_trio", 25, 0.9 }, { "desert.rock_blocks", 26, 0.85 }, { "desert.rock_stack", 19, 0.9 }, { "desert.rock_cluster", 15, 1.0 }, { "desert.boulder_g", 7, 1.6 } } -- (aerie.debris is a 110 x 70 u field, not a plate: out)
  for gx = -60, 430, 40 do
    for gz = -200, 340, 40 do
      local x, z = gx + (rnd() - 0.5) * 16, gz + (rnd() - 0.5) * 16
      if (x - 216) ^ 2 + (z - 36) ^ 2 < 330 * 330 then
        local start = 1 + math.floor(rnd() * 2)
        for t = start, #TRY do
          local pc, r0, sc = TRY[t][1], TRY[t][2], TRY[t][3] + rnd() * 0.25
          if clear3(x, z, r0 * sc) then
            n = n + 1
            props[#props + 1] = { id = "cpw_crag" .. n, piece = pc, x = math.floor(x), y = 0, z = math.floor(z), f = math.floor(rnd() * 360), scale = sc, solid = true, noSeat = true }
            break
          end
        end
      end
    end
  end
  -- r3: a wind-cut rock from the earlier litter pass that a crew's ladder / drums / crates now ride on (seatProps lifted them
  -- onto its back): the rock gives way to the dressing
  for i = #props, 1, -1 do
    local p = props[i]
    if tostring(p.id):match("^cpw_dense") and p.solid and tostring(p.piece):match("^desert%.") then
      for _, q in ipairs(props) do
        local stands = tostring(q.id):match("^cpw_dress") or (tostring(q.id):match("^cpw_dense") and not tostring(q.piece):match("^desert%.") and not FLAT[q.piece])
        if q ~= p and stands and not FLAT[q.piece] and (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < 46 * 46 then table.remove(props, i); break end
      end
    end
  end
end
return {
  kind = "room",
  outdoors = true,
  id = "plus:aerie_ruins",
  base = "S1_out",
  title = "THE AERIE WRECK",
  entries = { { 390, 0, 120, 270 }, { 0, 0, -250, 180 } },
  ground = {
    seatProps = true,
    kind = "canyon", x0 = -440, z0 = -440, x1 = 460, z1 = 380,
    camCut = { h = 12 },
    blocks = { { -440, -440, 440, -380 },   -- the hull's buried length (behind the props)
    -- cpwreck2: the BREACH wall (model x -69..69, z -343..-248 at OZ) either side of its 36 u opening + the passage's back
    { -69, -343, -19, -256 }, { 19, -343, 69, -256 }, { -19, -343, 19, -332 } },
    dress = { floor = SAND, wall = ROCK, trim = ROCK, plate = DIRT },
    polish = { edge = { h = 6, s = "wall", cap = "trim", face = "wall", drop = 18, clear = { 0 }, apron = { s = "floor", tint = { 200, 176, 140 }, hold = 0.5 } },
      faces = { inset = 2, peaks = 5, tint = { 196, 156, 120 } }, scree = { n = 3, r = 7, h = 5 },
      surfaces = { glass = GLASS, dirt = DIRT },
      patches = {
        glassPatch(-180, -120, 110), glassPatch(-40, 60, 70), glassPatch(-300, 120, 60), glassPatch(120, -40, 60), glassPatch(-260, -300, 70),
        { x = 0, z = -220, r = 90, s = "dirt", tint = { 160, 130, 104 } },    -- the crew's trodden yard at the hatch
        { x = 260, z = 120, r = 120, s = "dirt", tint = { 150, 122, 98 } },   -- the furrow
      },
      trails = {
        { pts = { { 450, 120 }, { 320, 100 }, { 180, 20 }, { 60, -120 }, { 0, -230 } }, w = 22, lift = 1.0, tint = { 166, 138, 108 } },
      },
      relief = { seed = 1517, noise = { amp = 4.2, scale = 52 }, trails = 1.0, -- cpwreck5: rougher ground + the furrow's berms
        mounds = { { -360, 300, 80, 60, 16, 20 }, { 340, 320, 70, 50, 12, -10 }, { -380, -100, 60, 80, 14, 0 }, { 200, 280, 60, 40, 9, 30 }, { -100, 260, 70, 40, 10, 0 },
          { 300, 200, 90, 26, 8, 15 }, { 250, 40, 80, 22, 7, 20 }, { -260, 180, 50, 40, 8, 40 }, { 120, 330, 60, 30, 9, 0 } }, -- cpwreck5
        flat = { { 400, 120, 40 }, { 0, -230, 70 } },
        shade = { k = 0.35 } } },
    clear = { 0.7, 0.58, 0.5 },
    light = { amb = { 0.66, 0.58, 0.52 }, inf = { { 0.5, 0.7, 0.5, 1.0, 0.84, 0.7 } },
      pts = { { 0, 40, -230, 1.0, 0.74, 0.46, k = { 1, 0.006, 0.0002 } } } },
    terrain = { surfaces = { rock = ROCK, dust = SAND, glass = GLASS }, cliffs = { surface = "rock" } },
  },
  fx = { haze = { 0.86, 0.72, 0.6, 0.08 } },
  look = {
    cam = { dist = 340, pitch = 0.82 },
    dust = { rate = 10, x0 = -420, z0 = -420, x1 = 440, z1 = 360, h = 80, c = { 0.95, 0.82, 0.66 }, a = 0.3, wind = 2 },
    glows = { { 0, 30, -300, 18, c = { 0.6, 0.3, 1.0 }, a = 0.35, pulse = 1.4 } },   -- a cell still alive in the hull (the procedure's violet)
    grade = { 1.04, 0.94, 0.84, 0.05, vignette = 0.5 },
  },
  props = props,
  doors = {
    { id = "to_aerie_hall", x = 0, y = 0, z = -300, r = 16, to = { room = "plus:aerie_hall", entry = 1 } },   -- THE TORN HATCH
  },
  zones = { { id = "cpw_floor", x = -60, y = 0, z = 60, w = 300, d = 220, h = 60, table = "dex_cpwreck.ruins_floor", rate = 0.05 } },
  npcs = {
    { id = "cpw_kett", char = 43, x = 50, y = 0, z = -195, f = 180, trainer = "cpwreck.kett", sight = 70, name = "cpwreck.kett_name" }, -- cpwreck2: was 60,18,-190 (build-right: his front only at another height)
  },
  obstacles = {
    { id = "cpw_hatch_sign", kind = "sign", x = 40, y = 0, z = -244, f = 180, look = "cpwreck.hatch_sign", piece = "original3.signpost_old" }, -- cpwreck2: was z -262, inside the breach wall's block
    { id = "cpw_ring_plate", kind = "sign", x = 150, y = 0, z = -240, f = 200, look = "cpwreck.ring_plate", piece = "original3.signpost_old" },
  },
  finds = {
    { id = "cpw_ruin_box1", x = -330, z = 200, item = 21, n = 1, f = 90 },              -- a HYPER POTION in the dunes
    { id = "cpw_ruin_hid1", x = 300, z = 220, item = 26, n = 1, hidden = true },       -- under the plating: a REVIVE
  },
}
