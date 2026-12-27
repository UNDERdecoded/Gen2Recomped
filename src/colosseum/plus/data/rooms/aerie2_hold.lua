-- COLOSSEUM+ CPLUS-AERIE2-1 (cpaerie2, user 2026-12-26: "make the new ship a location they have to go to"): THE AERIE II -
-- THE CARGO HOLD. The hunters' carrier of the post-credits montage, moored over the NORTHREACH's great glacier; the BOARDING
-- TETHER's lift (the ice road, quests/cpaerie2.lua roadMark) comes up through the belly hatch in the south of the hold.
-- Two rows of STASIS CRADLES - every pod gone, each shipped to its buyer (the montage's THE MANIFEST) -, the winch gantry, the
-- crew's cargo. The hunters' REARGUARD holds it (trainers/cpaerie2.lua: VASK, RHEA, HOLD MASTER BRISK at the deck hatch; the
-- hatch opens once BRISK is beaten). Original layout; disc textures and library pieces BY REFERENCE; aerie2.* = this round's
-- original Blender models (make_library_models_cpaerie2.py).
-- 1 = up the lift (from the ice road), 2 = back from the research deck (north hatch).
-- cpaerie2c (USER 2026-12-26: "it should look like the inside of our cutscenes ship the rooms should be round"): the hold is
-- now a ROUND hall drawn from the opening cinematic's set (plus/aerie/AerieRound + intro/CpiSet*): the ring of tall panels
-- with neon strips, the overhead light rings, the stepped dais, EIGHT EMPTY STASIS CAPSULES (the intro's, frosted) round the
-- ring - every pod shipped to its buyer - and the winch consoles in an arc by the deck hatch. No cargo fill. The rectangular
-- ground below gives the floor and bounds; `blocks` (built here) keep Wes inside the ring and off the capsules / consoles.
local BEAT = { flag = "cpaerie2.beat_brisk" }
local P = {}
local RR, RH = 175, 104                   -- the ring's radius / wall height (rd1: at 210 Wes read tiny beside the hall)
local WALK = RR - 12                      -- the walkable radius (rd1: at RR - 8 Wes stood inside the panels)
local CAPS, CAPA = {}, { -155, -125, -55, -25, 10, 40, 140, 170 }
for _, d in ipairs(CAPA) do local a = math.rad(d); CAPS[#CAPS + 1] = { math.floor(math.cos(a) * 122 + 0.5), math.floor(math.sin(a) * 122 + 0.5) } end
local CONS = { -112, -68, 25, 155 }
local BLOCKS = {}
-- the ring: 8 u strips outside the walkable circle (the north hatch's strip keeps its doorway open)
for z = -184, 176, 8 do
  local zc = z + 4
  local w = (math.abs(zc) < WALK) and math.sqrt(WALK * WALK - zc * zc) or 0
  if zc < -WALK + 16 then w = math.max(w, 24) end
  BLOCKS[#BLOCKS + 1] = { -200, z, -w, z + 8 }
  BLOCKS[#BLOCKS + 1] = { w, z, 200, z + 8 }
end
for _, c in ipairs(CAPS) do BLOCKS[#BLOCKS + 1] = { c[1] - 16, c[2] - 16, c[1] + 16, c[2] + 16 } end
for _, d in ipairs(CONS) do
  local a = math.rad(d); local x, z = math.cos(a) * (RR - 44), math.sin(a) * (RR - 44)
  BLOCKS[#BLOCKS + 1] = { x - 11, z - 11, x + 11, z + 11 }
end
local more = {
  { id = "a2_lift", piece = "aerie2.lift", x = 0, y = 0, z = 136, f = 180, scale = 1.0, solid = false, noSeat = true },
  -- cpaerie2c (USER 2026-12-26: "looks too cluttered ... the rooms should be round"): the crate / barrel / cylinder fill
  -- that br1-br10 piled up for the density audit is gone; the hold is the intro's round hall now (plus/aerie/AerieRound)
}
for _, p in ipairs(more) do P[#P + 1] = p end
return {
  kind = "room",
  id = "plus:aerie2_hold",
  base = "M3_out",
  title = "THE AERIE II - CARGO HOLD",
  entries = { { 0, 0, 100, 180 }, { 0, 0, -142, 0 } },   -- cpaerie2c: 2 = inside the round hold's north hatch
  -- cpaerie2c: the intro's round hall (plus/aerie/AerieRound): ring, panels, light ring, dais, capsules, consoles
  round = { kind = "hold", cx = 0, cz = 0, R = RR, H = RH, low = 14, gaps = { { -90, 8 } }, dais = { 0, -8, 50 },
    caps = CAPS, capR = 12, capY0 = 8, capY1 = 48, consoles = CONS, consR = RR - 46,
    pts = { { 0, 64, -8, 0.9, 1.2, 1.5 }, { -124, 54, 26, 1.1, 0.45, 1.8 }, { 124, 54, 26, 1.1, 0.45, 1.8 }, { 0, 46, -150, 0.5, 1.1, 1.4 } } },
  densityClass = "scifi",   -- cpaerie2c: the user's clean sci-fi direction beats the interior density line (buildright/rules.lua)
  ground = {
    seatProps = true,
    kind = "hall", x0 = -180, z0 = -180, x1 = 180, z1 = 180,
    wallH = 14,   -- cpaerie2c: the ground mesh is not drawn (HmGround roundHide); only its floor / bounds count
    blocks = BLOCKS,
    clear = { 0.02, 0.02, 0.04 },
    light = { amb = { 0.36, 0.36, 0.5 }, inf = { { 0.3, 0.9, 0.3, 0.42, 0.44, 0.62 } },
      pts = { { 0, 64, -8, 0.55, 0.8, 1.0 }, { -124, 46, 26, 0.7, 0.35, 1.0 }, { 124, 46, 26, 0.7, 0.35, 1.0 }, { 0, 46, 130, 0.5, 0.9, 1.0 } } },
  },
  look = {
    cam = { dist = 270, pitch = 0.86 },
    glows = { { 0, 26, 136, 14, c = { 0.5, 0.9, 1.0 }, a = 0.35, pulse = 1.6 },
      { 0, 40, -172, 12, c = { 1.0, 0.4, 0.3 }, a = 0.3, pulse = 2.0, when = { flag = "cpaerie2.beat_brisk", is = false } },
      { 0, 40, -172, 12, c = { 0.4, 1.0, 0.6 }, a = 0.3, pulse = 0.8, when = BEAT } },
    mist = { { 0, 140, 34 } },   -- the cold coming up the open belly hatch
    grade = { 0.92, 0.92, 1.06, 0.06, vignette = 0.55 },
  },
  props = P,
  obstacles = {
    { id = "a2_tag_look", kind = "sign", x = -50, y = 0, z = 108, f = 270, look = "cpaerie2.hold_tag_look", piece = "original3.signpost_old" },
  },
  npcs = {
    -- cpaerie2b: sight 90 - each line crosses the centre (x 0) Wes walks up from the lift to the hatch
    { id = "a2_vask", char = 29, x = -62, y = 0, z = -16, f = 90, trainer = "cpaerie2.vask", sight = 90, name = "cpaerie2.vask_name" },
    { id = "a2_rhea", char = 19, x = 48, y = 0, z = -72, f = 270, trainer = "cpaerie2.rhea", sight = 90, name = "cpaerie2.rhea_name" },
    { id = "a2_brisk", char = 30, x = -30, y = 0, z = -132, f = 20, talk = "cpaerie2.talk_brisk", name = "cpaerie2.brisk_name" },
  },
  triggers = {
    { id = "a2_hold_in", x = 0, y = 0, z = 94, w = 60, d = 24, h = 200, script = "cpaerie2.hold_in", when = { flag = "cpaerie2.hold_scene", is = false } },
    { id = "a2_hold_lock", x = 0, y = 0, z = -156, w = 40, d = 10, h = 200, script = "cpaerie2.door_locked", when = { flag = "cpaerie2.beat_brisk", is = false } },
    { id = "a2_cradle_at", x = -52, y = 0, z = -76, w = 14, d = 14, h = 200, script = "cpaerie2.cradle_look", uxHint = { icon = "look" } },
  },
  finds = {
    { id = "a2_hold_box1", x = 96, z = -120, item = 37, n = 2, f = 270 },          -- MAX ELIXIR x2 (the crew's stores)
    { id = "a2_hold_hid1", x = -140, z = -14, item = 69, n = 1, hidden = true },   -- behind a capsule: a PP UP
  },
  doors = {
    { id = "to_ice_road", x = 0, y = 0, z = 140, r = 14, to = { room = "plus:ice_road", entry = 10 }, stepIn = true },   -- down the lift (LegendRoad newEntry.backDoor sets the entry)
    { id = "to_aerie2_deck", x = 0, y = 0, z = -164, r = 10, to = { room = "plus:aerie2_deck", entry = 1 }, when = BEAT,
      look = { room = "M4_out", set = 2, x = 0, y = 0, z = -172, f = 0 }, stepIn = true },   -- cpaerie2c: in the ring's north gap
  },
}
