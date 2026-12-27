-- COLOSSEUM+ CPLUS-WRECK-2 (cpwreck2, user 2026-12-26): THE AERIE WRECK - THE REACTOR CORE, behind THE TORN HALL's CORE BULKHEAD
-- (it opens with the pass-chip in the Collector's COAT: LQ17 done). The AERIE's heart: the PSI CHAMBER's cradle under the
-- torn rotor arch, where the lab recorded what it did to its specimens - and MEWTWO's MIND-PRINT, the PSI TRACE (+ row
-- 0x7E7E, `cpwreck2.key`, E14's pre-credits gate), still humming in the core's RECORDER.
-- THE POWER COUPLERS (hm/HmObstacles STRENGTH crates on floor switches): the containment rail's gate stays shut until both
-- COUPLER PLATES carry a shielding crate (cpwreck.cpl1 / cpwreck.cpl2 latch; the gate's `when` needs both). Each crate sits
-- three cells south of its plate (x -120 / 120, z 20 -> -52). A room load puts the crates back; the latched plates stay.
-- The board has sent its own man ahead of the crew: RECOVERY AGENT SORREL (trainers/cpwreck.lua) waits at the recorder;
-- TECH HALE keeps the outer ring. Original layout; aerie.* = CPLUS-INTRO-4/5's original models, disc textures BY REFERENCE.
-- 1 = in from the hall (south, through the bulkhead).
-- cpwround1 (USER 2026-12-26: "Yes for the wreck rooms"): the core is the cinematic's ROUND hall, wrecked (plus/aerie/AerieRound
-- + AerieWreck), under the broken rotor arch: a torn BREACH in the north-east to the dusk desert, buckled panels, dead neon, red
-- beacons over the chamber, sparking cables, a tilted plate, a fallen girder and light-ring arc, two burst capsules west of the
-- cradle, two of the intro's consoles on the ring. The rail is drawn by the wreck set (its collision stays ground.walls); the
-- coupler crates / plates keep their 24 u grid. Generators / pipe banks / crates / lamps gone (densityClass scifi).
local BOTH = { all = { { flag = "cpwreck.cpl1" }, { flag = "cpwreck.cpl2" } } }
local CRATE = "cipher_lab.metal_crate"
local CZ, RR, RH = -50, 220, 120
local WALK = RR - 12
local CAPS = { { -109, -180 }, { -147, -135 } }
local CONS = { 20, 160 }
local BLOCKS = {}
for z = CZ - RR - 16, CZ + RR + 8, 8 do
  local zc = z + 4 - CZ
  local w = (math.abs(zc) < WALK) and math.sqrt(WALK * WALK - zc * zc) or 0
  BLOCKS[#BLOCKS + 1] = { -RR - 30, z, -w, z + 8 }
  BLOCKS[#BLOCKS + 1] = { w, z, RR + 30, z + 8 }
end
for _, c in ipairs(CAPS) do BLOCKS[#BLOCKS + 1] = { c[1] - 16, c[2] - 16, c[1] + 16, c[2] + 16 } end
for _, d in ipairs(CONS) do
  local a = math.rad(d); local x, z = math.cos(a) * (RR - 46), CZ + math.sin(a) * (RR - 46)
  BLOCKS[#BLOCKS + 1] = { x - 12, z - 12, x + 12, z + 12 }
end
for _, b in ipairs({
  { -70, -256, -54, -240 }, { 54, -256, 70, -240 },   -- the rotor arch's feet
  { 82, 62, 138, 98 },                                -- the fallen girder
  { -50, -199, -30, -151 },                           -- the fallen arc of the light ring
  { -47, -117, -40, -103 }, { 40, -117, 47, -103 },   -- cpwround2: the blast gate's posts
}) do BLOCKS[#BLOCKS + 1] = b end
-- cpwround2: the cradle dais's footprint = its visible disc (38 u x 0.9) as 4 u strips (was a 66 x 48 box: Wes walked into
-- the disc's front / back curve)
do
  local x, z, r = 0, -214, 38 * 0.9
  for dz = -r, r - 0.01, 4 do
    local zn = (dz < 0 and dz + 4 > 0) and 0 or math.min(math.abs(dz), math.abs(dz + 4))
    local hw = math.sqrt(math.max(0, r * r - zn * zn))
    BLOCKS[#BLOCKS + 1] = { x - hw, z + dz, x + hw, z + math.min(dz + 4, r) }
  end
end
return {
  kind = "room",
  id = "plus:aerie_core",
  base = "S1_out",
  title = "THE AERIE WRECK - THE REACTOR CORE",
  entries = { { 0, 0, 130, 180 } },   -- cpwround1: inside the ring's south hatch
  -- cpwround1: the intro's round hall, wrecked (plus/aerie/AerieRound + AerieWreck)
  round = { kind = "wreck", cx = 0, cz = CZ, R = RR, H = RH, low = 14, gaps = { { 90, 9 } },
    caps = CAPS, capR = 12, capY0 = 8, capY1 = 48, consoles = CONS, consR = RR - 46,
    rails = { { -199, -110, -47, -110, 14 }, { 47, -110, 199, -110, 14 } },   -- cpwround2: to the gate posts
    gates = { { id = "cpw_core_gate", x = 0, z = -110, w = 80, h = 22, d = 8, post = 27 } },   -- cpwround2: the wrecked blast gate (AerieWreck; was the hm gate's sandstone courses)
    plates = { { id = "cpw_core_cpl1", x = -120, z = -52, r = 13 }, { id = "cpw_core_cpl2", x = 120, z = -52, r = 13 } },   -- cpwround2: the coupler sockets (lit cyan when latched)
    plaques = { { 81, 210, 8, 17, 3.2 } },   -- cpwround2: REACTOR CORE - PSI CHAMBER, on the south hatch's east post (cpw_core_board)
    ambTop = { 0.24, 0.2, 0.32 }, fog = 0.0009,
    pts = { { 0, 70, CZ, 0.6, 0.7, 1.1, "flick" }, { 169, 40, -191, 1.5, 0.85, 0.45 }, { 0, 60, -214, 0.9, 0.4, 1.2 }, { 0, 60, -150, 1.3, 0.12, 0.08, "emer" } },
    damage = {
      breaches = { { -40, 12 } },
      panels = { 21, 33 },
      dead = { 19, 24, 30 }, flick = { 22, 27 },
      emer = { -110, -70 },
      cables = { { -100, 52 }, { -20, 40 }, { 200, 46 } },
      tilt = { { 120, 150, 150, 216, 7 } },
      cracks = { { 0, -20, 90, 260 }, { -60, 60, 60, 120 }, { 90, 40, 50, 20 } },
      scorch = { { 0, -150, 26 }, { 70, 70, 16 } },
      debris = { { "girder", 110, 80, 30, 1 }, { "arc", -40, -175, 10, 1 } },
      sand = { { 130, -140, 20, 3 } },   -- cpwround2: was (-150, 120): half outside the parapet on the camera side (a tan disc floating past the wall); now inside, below the breach
    } },
  densityClass = "scifi",   -- cpwround1: the clean sci-fi direction (buildright/rules.lua)
  ground = {
    seatProps = true,
    kind = "hall", x0 = -RR - 10, z0 = CZ - RR - 10, x1 = RR + 10, z1 = CZ + RR + 10,
    wallH = 14,   -- cpwround1: the ground mesh is not drawn (HmGround roundHide); only its floor / bounds count
    walls = {
      { -200, -114, -40, -106, 14 }, { 40, -114, 200, -106, 14 },   -- the containment rail (cpwround1: drawn by the round set's `rails`)
    },
    blocks = BLOCKS,
    clear = { 0.02, 0.015, 0.035 },
    light = { amb = { 0.36, 0.32, 0.46 }, inf = { { 0.3, 0.85, 0.4, 0.5, 0.46, 0.62 } },
      pts = { { 0, 60, -214, 0.8, 0.35, 1.1 }, { -120, 40, -52, 0.4, 0.8, 1.0 }, { 120, 40, -52, 0.4, 0.8, 1.0 }, { 0, 60, 110, 1.0, 0.72, 0.45 },
        { 100, 40, -180, 0.5, 0.9, 1.0 } } },
  },
  look = {
    cam = { dist = 320, pitch = 0.86 },
    dust = { rate = 4, x0 = -200, z0 = -250, x1 = 200, z1 = 150, h = 70, c = { 0.8, 0.7, 1.0 }, a = 0.2, wind = 0.3 },
    pools = { { 0, -214, 60, c = { 0.7, 0.35, 1.0 }, a = 0.3 }, { -120, -52, 22, c = { 0.4, 0.85, 1.0 }, a = 0.35, when = { flag = "cpwreck.cpl1" } },
      { 120, -52, 22, c = { 0.4, 0.85, 1.0 }, a = 0.35, when = { flag = "cpwreck.cpl2" } }, { 0, -110, 50, c = { 0.5, 0.9, 1.0 }, a = 0.25, when = BOTH } },
    glows = { { 0, 30, -214, 26, c = { 0.75, 0.35, 1.0 }, a = 0.45, pulse = 1.1 }, { 100, 24, -180, 10, c = { 0.5, 0.9, 1.0 }, a = 0.4, pulse = 2.0 } },
    decals = { { 0, -40, 60, 30, 0, kind = "blot", c = { 120, 90, 150 }, a = 0.3 } },
    grade = { 0.94, 0.9, 1.08, 0.07, vignette = 0.6 },
  },
  props = {
    -- cpwround1: inside the ring; the generators / pipe banks / pylon / crates / scatter / lamps are gone (the round wreck set)
    { id = "cpw_core_arch", piece = "aerie.ring", x = 0, y = 0, z = -248, f = 0, scale = 0.5, solid = false, noSeat = true },
    { id = "cpw_core_archd", piece = "aerie.ring_det", x = 0, y = 0, z = -248, f = 0, scale = 0.5, solid = false, noSeat = true },
    { id = "cpw_core_cradle", piece = "aerie.dais", x = 0, y = 0, z = -214, f = 0, scale = 0.9, solid = false }, -- cpwround1: a tight block instead
    { id = "cpw_core_cradled", piece = "aerie.dais_det", x = 0, y = 0, z = -214, f = 0, scale = 0.9, solid = false, noSeat = true },
    { id = "cpw_core_rec", piece = "aerie.console", x = 100, y = 0, z = -180, f = 270, scale = 1.1 },   -- the RECORDER
    { id = "cpw_core_recd", piece = "aerie.console_det", x = 100, y = 0, z = -180, f = 270, scale = 1.1, solid = false, noSeat = true },
    { id = "cpw_core_shards", piece = "aerie.shards", x = -70, y = 0, z = -215, f = 80, scale = 0.9, solid = false },
    -- cpwround2: the desert crash site's debris field (aerie.debris + _det at -60, 110: sand mounds that read as pale blobs by
    -- the south hatch) is out - the wreck set's own girder / arc / tilted plate are the core's fallen pieces
  },
  obstacles = {
    { id = "cpw_core_crate1", kind = "boulder", x = -120, y = 0, z = 20, piece = CRATE, scale = 0.7 },
    { id = "cpw_core_crate2", kind = "boulder", x = 120, y = 0, z = 20, piece = CRATE, scale = 0.7 },
    { id = "cpw_core_cpl1", kind = "switch", x = -120, y = 0, z = -52, flag = "cpwreck.cpl1", toast = "The west COUPLER locks - half the core's power is back.", model = false },   -- cpwround2: model = false (round.plates draws the socket)
    { id = "cpw_core_cpl2", kind = "switch", x = 120, y = 0, z = -52, flag = "cpwreck.cpl2", toast = "The east COUPLER locks - half the core's power is back.", model = false },
    { id = "cpw_core_gate", kind = "gate", x = 0, y = 0, z = -110, w = 80, d = 8, when = BOTH, look = "cpwreck.core_gate", model = false },   -- cpwround2: drawn by round.gates (same collision / `when`)
    { id = "cpw_core_board", kind = "sign", x = 32, y = 0, z = 154, f = 0, look = "cpwreck.core_board", model = false },   -- cpwround1: inside the ring -- cpwround2: no wooden signpost in the ship: the stencilled plaque on the south hatch's east post (round.plaques; x 60 z 110 -> 32, 154)
  },
  npcs = {
    { id = "cpw_hale", char = 20, x = 0, y = 0, z = 60, f = 0, trainer = "cpwreck.hale", sight = 60, name = "cpwreck.hale_name" },
    { id = "cpw_sorrel", char = 75, x = 45, y = 0, z = -150, f = 0, talk = "cpwreck.talk_sorrel", name = "cpwreck.sorrel_name" },   -- cpwround1: by the recorder
  },
  triggers = {
    -- cpwround1: moved with the entry / the recorder
    { id = "cpw_core_in", x = 0, y = 0, z = 112, w = 80, d = 20, h = 200, script = "cpwreck.core_in", when = { flag = "cpwreck.core_scene", is = false } },
    { id = "cpw_core_rec_at", x = 80, y = 0, z = -180, w = 12, d = 30, h = 200, script = "cpwreck2.take", uxHint = { icon = "hand", spent = { flag = "cpwreck2.key" } } },
    { id = "cpw_core_done", x = 60, y = 0, z = -180, w = 70, d = 70, h = 200, script = "cpwreck.trace_done", walkIn = true,
      when = { all = { { flag = "cpwreck2.key" }, { flag = "cpwreck.done", is = false } } } },
  },
  finds = {
    { id = "cpw_core_box1", x = -150, z = -80, item = 19, n = 1, f = 90 },             -- a FULL RESTORE by the west capsules (cpwround1: x -170 -> -150)
    { id = "cpw_core_hid1", x = -80, z = -200, item = 109, n = 1, hidden = true },    -- in the chamber glass: a STAR PIECE (cpwround1: inside the ring)
  },
  doors = {
    { id = "to_aerie_hall", x = 0, y = 0, z = 159, r = 10, to = { room = "plus:aerie_hall", entry = 2 } },   -- cpwround1: the ring's south gap
  },
}
