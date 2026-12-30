-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap2 (CPLUS-MAPS-2, 2026-12-29; user: "double check each map looks well fitting its theme with the right look,
-- models, etc in them"): A ROOM'S OWN LOOK, kept in one table.
--
-- Whole chapters shared one look: the eight rooms of the Umbral Works and the moon base's labs were the same dark purple
-- floor seen from so near that the tanks, tubes and pods that fill them stood out of the picture. The disc frames every
-- room (its landmark is on screen as you walk in) and gives each its own light. Here, per room, once when the content
-- loads: the framing camera, the light, the floor / wall pictures (BY REFERENCE, hm/HmDress records) and their colour.
-- Nothing here moves a wall, a door, a person or a trigger, and nothing adds a draw. M.ON = false: as before.
--   cam = { dist, pitch }, tint = the floor's colour (LandEdge2 floorTint), amb / key = the light's fill and main colour,
--   dress = surfaces replaced, ground = ground fields set, faces = the rock's tint, grade = look / umbral grade,
--   night = the dark past the south wall (PolishHall apron), drop = strewn filler taken out by id

local M = {}
M.ON = true
M.stats = { rooms = 0 }

local LAB = { room = "D1_labo_B1", mat = 17 }
local function lab(x, y, w, h, tile) return { room = LAB.room, mat = LAB.mat, px = { x, y, w, h }, tile = tile } end
local IRON = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 28 }
local SUBWAY = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 }
local VALLEY = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 60 }
local HALL = { 165, 0.62 } -- a 320 - 340 u hall: its landmark on screen from the door
local DARK = { tint = { 58, 46, 44 }, hold = 0.12 }
local function set(s) local t = {}; for w in s:gmatch("%S+") do t[w] = true end; return t end

M.ROOMS = {
  -- THE UMBRAL WORKS (e17): floor by floor down, from a working freight bay to the director's red room
  ["plus:e17_intake"] = { cam = HALL, amb = { 0.4, 0.36, 0.33 }, key = { 0.72, 0.6, 0.46 }, dress = { floor = lab(768, 256, 128, 128, 40) }, tint = { 244, 226, 204 } },           -- the freight bay: sodium work lights
  ["plus:e17_tanks"] = { cam = HALL, amb = { 0.27, 0.36, 0.38 }, key = { 0.42, 0.62, 0.62 }, tint = { 196, 214, 214 } },               -- the tank farm: cold sea green round the violet tanks
  ["plus:e17_pumps"] = { cam = HALL, amb = { 0.4, 0.31, 0.27 }, key = { 0.78, 0.54, 0.36 }, tint = { 236, 196, 164 } },               -- the pump hall: rust and furnace light
  ["plus:e17_ward"] = { cam = HALL, amb = { 0.42, 0.43, 0.5 }, key = { 0.66, 0.7, 0.8 } },                                             -- the tube ward: a clinic's cold white
  ["plus:e17_galleries"] = { cam = { 150, 0.7 } },                                                                                     -- (the fog is the room: only the camera)
  ["plus:e17_control"] = { cam = HALL, amb = { 0.26, 0.32, 0.44 }, key = { 0.42, 0.56, 0.8 }, tint = { 190, 206, 232 } },              -- the control room: screen blue
  ["plus:e17_core"] = { cam = { 215, 0.64 }, amb = { 0.36, 0.26, 0.42 }, key = { 0.62, 0.42, 0.74 } },                                 -- the containment core: magenta
  ["plus:e17_chamber"] = { cam = { 200, 0.62 }, amb = { 0.4, 0.27, 0.27 }, key = { 0.78, 0.5, 0.36 }, tint = { 226, 178, 168 } },      -- the director's chamber: oxblood and gold
  -- THE LAUNCH BASE (lq14)
  ["plus:lq14_lobby"] = { cam = HALL, amb = { 0.48, 0.47, 0.48 }, key = { 0.72, 0.7, 0.66 } },
  ["plus:lq14_control"] = { cam = HALL, amb = { 0.34, 0.4, 0.5 }, key = { 0.52, 0.64, 0.8 }, tint = { 198, 212, 236 } },
  ["plus:lq14_fuel"] = { cam = HALL, amb = { 0.44, 0.38, 0.32 }, key = { 0.8, 0.62, 0.42 }, tint = { 236, 206, 172 } },
  ["plus:lq14_lab0"] = { cam = HALL, amb = { 0.4, 0.42, 0.46 }, key = { 0.6, 0.66, 0.76 } },
  ["plus:lq14_lab1"] = { cam = HALL, amb = { 0.32, 0.42, 0.4 }, key = { 0.5, 0.72, 0.64 }, tint = { 204, 226, 216 } },
  ["plus:lq14_lab2"] = { cam = HALL, amb = { 0.36, 0.34, 0.46 }, key = { 0.56, 0.54, 0.8 } },
  -- THE IRONHOLLOW ENGINE SHED: pale lab panels on a rail shed's walls: Pyrite iron and soot; the strewn boxes and clamps out
  ["plus:i7_shed"] = { cam = { 185, 0.62 }, amb = { 0.46, 0.41, 0.37 }, key = { 0.92, 0.7, 0.48 }, dress = { trim = IRON, band = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24, h = 14 }, wall = SUBWAY },
    drop = set("l11_2 l11_3 l11_4 l11_5 l11_6 l11_7 l11_8 l11_9 l11_10 l11_12 l11_13 l11_14 l11_15 l11_16 l11_17") },
  -- THE ECHO GALLERY: a white floor under white glass: the mirrors stand on dusk-blue stone now
  ["plus:e14_echo"] = { cam = { 235, 0.74 }, tint = { 142, 148, 196 } },
  -- the caves of the sea: wet blue-grey stone and sand instead of cream sand in near-black rock
  ["plus:choir_cave"] = { dress = { wall = VALLEY, trim = VALLEY }, rock = VALLEY, tint = { 150, 172, 182 }, amb = { 0.5, 0.6, 0.68 } },
  ["plus:choir_heart"] = { dress = { wall = VALLEY, trim = VALLEY }, rock = VALLEY, tint = { 176, 196, 204 }, amb = { 0.5, 0.6, 0.68 } },
  -- the opening's lands
  ["plus:rl_ashen"] = { tint = { 172, 176, 212 }, surf = { dust = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 } } },
  ["plus:rl_stormplain"] = { tint = { 196, 206, 200 }, surf = { dust = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 } } },
  -- EMBER CAVE: black past the way out, not a red floor
  ["plus:cinder_cave1"] = { night = DARK }, ["plus:cinder_cave2"] = { night = DARK }, ["plus:cinder_cave3"] = { night = DARK }, ["plus:cinder_core"] = { night = DARK },
  -- THE METEOR BASIN: walk and wall were one red-brown: weathered sandstone round the dark scorched ground, real cliffs behind it
  ["plus:i3_lab"] = { drop = set("l11_1") }, -- (a strewn clamp in the way of the inner door)
  ["plus:e8_basin"] = { cam = { 340, 0.88 }, drop = set("pg12_e37"), --[[ a rock that left 15 u of a lane ]]prock = VALLEY, dress = { wall = VALLEY, trim = VALLEY }, faces = { 244, 190, 150 }, noEdge = true, noFaces = true, trock = VALLEY,
    ground = { southH = 0.6, landEdge = { h = { 56, 64 }, tint = { 250, 200, 160 }, coverTint = { 196, 152, 120 }, seed = 81 } } },
}

M.AISLE = { ["realgam2.glass_pillar"] = true, ["cipher_lab.generator"] = true, ["cipher_lab.metal_crates"] = true, ["cipher_lab.steel_cylinders"] = true }
-- a lab whose notice hung on a wooden village sign: MODELS-2's steel board (it reads LAB: the stations, docks and the
-- observatory wait for one with their own wording)
M.STEEL = { ["plus:aerie2_lab_hall"] = true }
-- one landmark a lab in view of its door, never the neighbour's (labkit, CPLUS-MODELS-2); places checked clear of people,
-- ways, doors and triggers (tests/colosseum_cpmap2_test)
M.LANDMARK = {
  ["plus:e17_intake"] = { "lab_core", 100, 106 } --[[ cpmap3: off the side lane (was 80,94: 32 of 60 u left) ]], ["plus:e17_tanks"] = { "lab_scanner", 78, 120, 0 }, ["plus:e17_pumps"] = { "lab_column", -82, 100 },
  ["plus:e17_ward"] = { "lab_scanner", 76, 100, 0 }, ["plus:e17_control"] = { "lab_core", 78, 84 }, ["plus:e17_core"] = { "lab_column", -80, 112 },
  ["plus:e17_chamber"] = { "lab_scanner", 70, 90, 0 }, ["plus:i3_lab"] = { "lab_column", 82, 52 }, ["plus:annex_lab"] = { "lab_scanner", -54, 36, 0 },
  ["plus:aerie2_lab_hall"] = { "lab_column", -80, 52 }, ["plus:aerie2_lab_main"] = { "lab_core", 100, 92 }, ["plus:aerie2_lab_wing"] = { "lab_scanner", 78, 80, 0 },
}
M.CASES = { ["plus:i7_shed"] = true, ["plus:e17_control"] = true, ["plus:e17_intake"] = true, ["plus:i3_lab"] = true } -- Pyrite's wooden crates -> steel transit cases
function M.kit(rec)
  if not (M.ON and rec and rec.props) then return end
  local okC, C = pcall(require, "src.colosseum.plus.assets.Catalog")
  if not okC then return end
  local k = M.LANDMARK[rec.id]
  if k and not rec._kit2 and C.get("labkit." .. k[1]) then
    rec._kit2 = true
    rec.props[#rec.props + 1] = { id = "cm2_landmark", piece = "labkit." .. k[1], x = k[2], y = 0, z = k[3], f = k[4] or 0 }
  end
  if M.CASES[rec.id] and C.get("labkit.lab_crate") then
    for _, p in ipairs(rec.props) do if tostring(p.piece):find("^pyrite%.crate") then p.piece, p.scale = "labkit.lab_crate", 1.3 end end
  end
  if rec.id == "plus:bt_lobby" and C.get("labkit.sick_bed") then
    for _, p in ipairs(rec.props) do if p.id == "bt_med_bed" then p.piece, p.scale, p.f = "labkit.sick_bed", nil, 0 end end -- the medic's bed (was a glass pod)
  end
end
function M.signs(rec)
  if not (M.ON and rec and M.STEEL[rec.id]) then return 0 end
  local okC, C = pcall(require, "src.colosseum.plus.assets.Catalog")
  if not okC or not C.get("labkit.lab_sign") then return 0 end
  local n = 0
  for _, o in ipairs(rec.obstacles or {}) do
    if o.kind == "sign" and (o.piece == "original3.village_sign" or o.piece == "original3.signpost_old") then o.piece = "labkit.lab_sign"; n = n + 1 end
  end
  return n
end

-- built halls 300 u and more across whose first picture is 60 u of bare floor: framed like the disc's halls, nothing else
-- changed. OFF for now: more of the room on screen costs 10 - 50 % more draws (kit cplus/maps2 out/fin2) and no map may get
-- slower; switch it on once the renderer round (GFX-ANDROID60) has made room for it.
M.WIDE_ON = false
M.WIDE = {}
for w in ([[i6_hall i6_tower i6_roof i6_vault lq13_dome lq14_drift lq14_lander lq14_dock lq14_spine i7_box i2_transfer i2_oldpump
  i2_cistern i3_lab bw_hall bw_lamp bw_records bw_nursery annex_lab annex_dock]]):gmatch("%S+") do
  local id = "plus:" .. w
  if M.WIDE_ON and not M.ROOMS[id] then M.ROOMS[id] = { cam = { 155, 0.62 } }; M.WIDE[id] = true end
end

function M.apply(rec)
  M.signs(rec)
  pcall(M.kit, rec)
  if M.ON and rec then pcall(function() require("src.colosseum.plus.polish.RoomLook3").cost(rec) end) end -- cpmap3: pieces that cost many draws, fewer or our own
  local L = M.ON and rec and M.ROOMS[rec.id]
  if M.ON and rec and not L then local ok3, R3 = pcall(require, "src.colosseum.plus.polish.RoomLook3"); L = ok3 and R3.look(rec) or nil end -- cpmap3: the second table (polish/RoomLook3)
  if not L or rec._look2 or type(rec.ground) ~= "table" then return false end
  rec._look2 = true
  local g = rec.ground
  if L.cam and not (M.WIDE[rec.id] and rec.look and rec.look.cam) then rec.look = rec.look or {}; rec.look.cam = { dist = L.cam[1], pitch = L.cam[2] } end
  if L.tint then g.floorTint = L.tint end
  if g.light then
    if L.amb then g.light.amb = L.amb end
    local k = L.key and g.light.inf and g.light.inf[1]
    if k then g.light.inf[1] = { k[1], k[2], k[3], L.key[1], L.key[2], L.key[3] } end
  end
  for s, r in pairs(L.dress or {}) do if g.dress then g.dress[s] = r end end
  for k, v in pairs(L.ground or {}) do g[k] = v end
  local P = g.polish
  if P then
    if L.faces and type(P.faces) == "table" then P.faces.tint = L.faces end
    if L.prock then P.rock = L.prock end
    if L.trock and g.terrain and g.terrain.surfaces then g.terrain.surfaces.rock = L.trock end
    if L.noFaces and type(P.faces) == "table" then P.faces.minH, P.faces.skip = 1e6, { { -1e4, -1e4, 1e4, 1e4 } } end -- (no skins on the outer walls that landEdge replaces; the rock's tint stays)
    if L.noEdge then P.edge = nil end
    if L.night and P.hall and P.hall.apron then for k, v in pairs(L.night) do P.hall.apron[k] = v end end
    if L.surf then P.surfaces = P.surfaces or {}; for k, v in pairs(L.surf) do P.surfaces[k] = P.surfaces[k] or v end end
  end
  local sh = rec.ocean and rec.ocean.shape
  if L.rock and sh then
    if sh.face then sh.face.tex = L.rock; if sh.face.crownTex then sh.face.crownTex = L.rock end end
    if sh.ledge then sh.ledge.tex = L.rock end
  end
  local works = tostring(rec.id):find("plus:e17_", 1, true) -- (marble pillars of Realgam's tower do not belong in a steel works)
  if (L.drop or works) and rec.props then
    local keep = {}
    -- (and the same double row of grey boxes stood down the middle lane of four of the eight rooms: the lane is open now)
    for _, p in ipairs(rec.props) do
      local aisle = works and tostring(p.id):find("^p12_") and M.AISLE[p.piece]
      if not ((L.drop and L.drop[p.id]) or aisle) then keep[#keep + 1] = p end
    end
    rec.props = keep
  end
  M.stats.rooms = M.stats.rooms + 1
  return true
end

local apply2 = M.apply -- cpmap4: the third table (polish/RoomLook4) has the last word
function M.apply(rec)
  local done = apply2(rec)
  if M.ON then pcall(function() require("src.colosseum.plus.polish.RoomLook4").apply(rec) end) end
  if M.ON then pcall(function() require("src.colosseum.plus.polish.RoomLook5").apply(rec) end) end -- cpmap5: the fourth table
  if M.ON then pcall(function() require("src.colosseum.plus.polish.RoomLook6").apply(rec) end) end -- cpmap6: the few pieces added
  pcall(function() require("src.colosseum.plus.polish.SunkStair6").apply(rec) end) -- cpmap6: stairs down that sink into the ground
  return done
end

return M
