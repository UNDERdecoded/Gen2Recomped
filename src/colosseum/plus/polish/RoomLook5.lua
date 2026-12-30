-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap5 (CPLUS-MAPS-5, 2026-12-29; user: "double check each map looks well fitting its theme with the right look, models,
-- etc in them" / "without being too cluttered" / "as optimized as possible"): the fourth table of room looks, run after
-- polish/RoomLook2, 3 and 4 (once a room, when the content loads):
--   cam   = { dist, pitch }    the room's own framing
--   spots = { { x0, z0, x1, z1, dist?, pitch? }, ... }    places framed for themselves (legends/LegendLook `cam.spots`): where
--           something of the room hangs between the usual eye and Wes
--   drop  = ids, swap = { [piece] = { our own piece of the same use, scale } } (a cell's strewn clusters too: postgame/CellKit)
--   less  = { [piece] = n }    at most n of a piece that costs many draws
--   calm  = true: the strewn filler thinned and its crates made one draw (below); noRim = the walls' tops are not carried outward
--   amb / key = the light's fill and main colour, tint = the floor's colour
--   far   = the tint of the far country's floor (hall.boxes[1])
--   patches = { [old surface] = new surface | false }, ground patches of another material / left out; morePatches = { { x, z, r, s, tint } ... }
-- Nothing here closes a way, moves a door, a person or a trigger. M.ON = false: as before.

local M = {}
M.ON = true
M.stats = { rooms = 0, dropped = 0, patches = 0 }

local function set(s) local t = {}; for w in s:gmatch("%S+") do t[w] = true end; return t end

-- THE STREWN FILLER of the halls (ids l11_*: clamps, single cylinders and drums lying about, cut from disc rooms, two or three draws each
-- and never batched) goes; its crates become our own transit cases, all of them one draw. What that saves pays for a camera that
-- shows the hall from its door instead of 60 u of bare floor (RoomLook2 WIDE: "costs 10 - 50 % more draws")
M.LOOSE = set("cipher_lab.floor_clamp cipher_lab.steel_cylinder cipher_lab.steel_cylinders under.barrel under.barrel_lying pyrite.barrel pyrite.barrel_lying")
M.CASES = { ["interiors.crate_stack_small"] = { "labkit.lab_crate", 0.9 }, ["under.crate_stack"] = { "crowns.crate", 1.6 }, ["interiors.barrels_crate"] = { "crowns.crate", 1.3 },
  ["pyrite.crates_barrel"] = { "crowns.crate", 1.3 }, ["cipher_lab.metal_crates"] = { "labkit.lab_crate", 1.4 }, ["cipher_lab.metal_crate"] = { "labkit.lab_crate", 1.2 }, ["under.metal_box"] = { "labkit.lab_crate", 0.8 } }
local NEAR5, MILD = { 100, 0.8 }, { 92, 0.82 } -- between the plain 80 u and the disc's 155: as far as the draws won back allow
local LAB = { ["furnish.pc_terminal"] = { "aerie2.terminal" }, ["realgam2.lab_pod"] = { "labkit.lab_column", 0.7 }, ["under.metal_box"] = { "labkit.lab_crate", 0.8 } }
local WOOD = { ["under.crate_pair"] = { "crowns.crate", 1.3 }, ["under.crate_stack"] = { "crowns.crate", 1.6 }, ["under.crates_barrels"] = { "salvage.crates", 0.8 },
  ["pyrite.crate_pair"] = { "crowns.crate", 1.3 }, ["pyrite.crates_low"] = { "crowns.crate", 1.2 }, ["pyrite.crate_stack_a"] = { "salvage.crates", 0.8 },
  ["furnish.agate_wall_shelf"] = { "outbuild3.shelf" }, ["furnish.mart_shelf_wood"] = { "camp1.rack" } }

-- cpmap6: the rest of a hall's disc boxes and bottles (2 - 8 draws each, never batched) become our own case / tank, all of one draw or two:
-- that pays for the camera that shows the hall
local HALL6 = { ["under.barrel"] = { "labkit.lab_crate", 1 }, ["under.metal_box"] = { "labkit.lab_crate", 0.8 }, ["cipher_lab.metal_crate"] = { "labkit.lab_crate", 1.2 }, ["cipher_lab.metal_crates"] = { "labkit.lab_crate", 1.4 },
  ["cipher_lab.steel_cylinders"] = { "salvage.barrels", 1 }, ["cipher_lab.steel_cylinder"] = { "labkit.lab_crate", 1 }, ["interiors.crate_stack_small"] = { "labkit.lab_crate", 1.1 } }
-- (LEARNED: a piece that is a .glb of ours is drawn at its OWN size whatever `scale` a room gives it - assets/Pieces.fieldModel - so only
-- pieces of the right size are used here); the timber rooms' and sheds' version: one kind of case, one draw
local YARD6 = {}
for k in pairs(HALL6) do YARD6[k] = { "crowns.crate", 1 } end
YARD6["labkit.lab_crate"], YARD6["cipher_lab.steel_cylinders"] = { "crowns.crate", 1 }, { "salvage.barrels", 1 }

M.ROOMS = {
  ["plus:i6_vault"] = { calm = true, cam = { 92, 0.82 }, swap = HALL6, less = { ["cipher_lab.floor_vent"] = 0 } }, -- cpmap6
  ["plus:i7_box"] = { calm = true, cam = { 86, 0.84 }, swap = YARD6, drop = set("b_chair b_clock"), less = { ["lights.tube_light"] = 0 } }, -- cpmap6
  ["plus:i7_shed"] = { swap = YARD6 }, -- cpmap6
  ["plus:i6_hall"] = { cam = { 118, 0.74 }, swap = HALL6 }, -- cpmap6 (its ten boxes and seven barrels: 30 draws, one now)
  ["plus:i6_tower"] = { cam = { 115, 0.75 }, swap = HALL6, less = { ["lights.wall_lamp_round"] = 1 } }, -- cpmap6
  ["plus:i8_vault"] = { cam = { 88, 0.83 }, swap = YARD6 }, -- cpmap6
  ["plus:i2_transfer"] = { calm = true, cam = NEAR5, swap = { ["cipher_lab.metal_crates"] = { "labkit.lab_crate", 1.4 } }, less = { ["lights.wall_lamp_round"] = 1 } },
  ["plus:i2_cistern"] = { calm = true, cam = MILD, swap = { ["cipher_lab.steel_cylinders"] = { "salvage.barrels", 0.8 }, ["pyrite.barrel_group"] = { "salvage.barrels", 0.8 }, ["pyrite.barrel_lying"] = { "salvage.barrels", 0.6 }, ["pyrite.barrel"] = { "salvage.barrels", 0.6 }, ["under.barrel"] = { "salvage.barrels", 0.6 }, ["outskirt.crate_weathered_a"] = { "crowns.crate", 1.2 }, ["pyrite.crate_stack_b"] = { "crowns.crate", 1.5 } }, less = { ["lights.glass_lamp"] = 1 } }, -- cpmap6
  ["plus:i2_oldpump"] = { calm = true, cam = { 84, 0.845 }, swap = { ["cipher_lab.steel_cylinders"] = { "salvage.barrels", 0.8 }, ["pyrite.barrel_group"] = { "salvage.barrels", 0.8 }, ["interiors.barrels_crate"] = { "crowns.crate", 1.3 }, ["under.metal_box"] = { "crowns.crate", 0.9 }, ["pyrite.crate_stack_a"] = { "salvage.crates", 0.8 } } }, -- cpmap6
  ["plus:i3_lab"] = { calm = true, cam = MILD, swap = HALL6, less = { ["cipher_lab.floor_vent"] = 1, ["lights.tube_light"] = 1, ["lights.tube_light_b"] = 1 } }, -- cpmap6
  ["plus:bw_hall"] = { cam = { 94, 0.81 }, swap = HALL6, --[[ cpmap6 ]] less = { ["cipher_lab.floor_vent"] = 1, ["lights.tube_light"] = 1 } },
  -- WHAT CPLUS-MAPS-2 / 3's wider cameras cost, won back piece by piece (kit cplus/maps5 out/r3: each piece hidden in turn). A lab's
  -- two office terminals cost 18 draws, a cellar's wall shelf 15, four crate stacks 23
  ["plus:e17_tanks"] = { less = { ["cipher_lab.floor_vent"] = 0, ["lights.tube_light"] = 0 } },
  ["plus:e17_ward"] = { less = { ["under.lamp_platform_small"] = 0, ["lights.tube_light"] = 0, ["cipher_lab.floor_vent"] = 1 } },
  ["plus:e17_control"] = { less = { ["lights.tube_light"] = 0 } },
  ["plus:lq14_lab0"] = { swap = LAB }, ["plus:lq14_lab2"] = { swap = LAB }, ["plus:lq14_lab3"] = { swap = LAB },
  ["plus:lq14_lab1"] = { drop = set("l1_racks2 l1_lock2") },
  ["plus:lq14_control"] = { drop = set("pe2_d1_3 pe2_d2_3") },
  ["plus:lq14_fuel"] = { less ={ ["cipher_lab.floor_vent"] = 1 } },
  ["plus:e2_cellar"] = { swap = WOOD }, ["plus:e2_coldstore"] = { swap = WOOD }, ["plus:e2_quarry"] = { swap = WOOD }, ["plus:e2_pumproom"] = { swap = WOOD },
  ["plus:e2_depot"] = { swap = WOOD }, ["plus:e2_pit"] = { swap = M.CASES }, ["plus:e2_rootcellar"] = { swap = WOOD },
  ["plus:lq01_ice1"] = { calm = true }, ["plus:lq01_ice2"] = { calm = true }, ["plus:lq01_ice3"] = { calm = true },
  ["plus:e10_ridge"] = { drop = set("pD2_d5") }, ["plus:lq12_upper"] = { less = { ["cipher_lab.floor_clamp"] = 2 } }, -- cpmap6: (what RoomLook6 adds there is paid with these)
  ["plus:lq14_drift"] = { cam = { 92, 0.82 }, swap = HALL6, less = { ["signage.screen_green"] = 2, ["interiors.locker"] = 0, ["lights.tube_light_b"] = 0, ["cipher_lab.floor_clamp"] = 0 } }, -- cpmap6
  ["plus:i3_cells"] = { cam = { 104, 0.78 }, swap = HALL6 }, -- cpmap6
  ["plus:lq14_lander"] = { cam = NEAR5, swap = M.CASES, less = { ["signage.lit_panel"] = 4 } },
  ["plus:lq14_dock"] = { cam = { 98, 0.8 }, swap = HALL6, less = { ["lights.red_light_bar"] = 0, ["interiors.locker"] = 1, --[[ cpmap6 ]] ["cipher_lab.floor_vent"] = 1, ["signage.screen_green"] = 4 } }, ["plus:lq14_spine"] = { cam = NEAR5, swap = M.CASES },
  -- THE WINDWARD GYM: the stair filled the first picture: from above, with the gorge either side of it
  ["plus:gym6_wind"] = { cam = { 104, 0.85 }, drop = set("bush_l2") }, -- cpmap6: (the hedge row on the ledge beside it cost what showing the ledges costs)
  -- WES HIDDEN BY THE ROOM (buildright/wesseen): RAYQUAZA hangs over the crown's north walk; the Depths' rock leans over the
  -- side walks; a pine of the filler stood 6 u before a walked spot
  ["plus:lq09_crown"] = { spots = { { -150, -310, 150, -150, 210, 1.2 } } },
  ["plus:e9_shift"] = { spots = { { -140, -62, -92, 190, 190, 0.92 }, { 92, -62, 140, 190, 190, 0.92 } } },
  ["plus:lq15_heart"] = { drop = set("f15_2 h_t3 m16_85 c17_31 c17_32 c17_34 c17_36") }, -- cpmap6: h_t3 = the trunk that stood right before the root stair
  -- cpmap6: more of the same: the pump casing and the nursery's pod stood between the usual eye and Wes
  ["plus:e17_pumps"] = { spots = { { 118, -80, 200, 24, 52, 0.7 } } }, -- (before the casing, not over it)
  ["plus:salv_climb"] = { spots = { { -330, -470, 330, 120, 104, 0.94 }, { -330, 120, 330, 262, 150, 0.86 } } }, -- (the upper ledges: near enough that the summit's camp stays out of the picture's cost)
  ["plus:lq14_lobby"] = { drop = set("pe2_d1_1 pe2_d1_2 pe2_d2_1 pe2_d2_2"), --[[ (four lockers in the middle of the lobby's floor) ]] },
  ["plus:bw_nursery"] = { drop = set("bw_n_tube_3 bw_n_tube_4"), --[[ (two tubes hung in the air over the cut south wall) ]] spots = { { 84, -160, 160, -96, 66, 1.2 } } },
  ["plus:e10_valley"] = { drop = set("c17_42 c17_43 c17_48") },
  ["plus:lq04_glass"] = { amb = { 0.5, 0.38, 0.35 }, key = { 0.62, 0.46, 0.38 } }, -- (one dark red: the light's red kept, more of it)
  ["plus:i5_vista"] = { noRim = true, far = { 104, 122, 128 } }, -- (the overlook's low lip was carried 150 u outward as a flat plain: the far country lies below it again)
  -- BARE GROUND AT THE WAY IN: worn earth and grass in soft patches of the room's own pictures (part of the ground: no draw; a tuft of
  -- grass more costs two, and nine of them cost the basin sixteen)
  ["plus:bv_basin"] = { morePatches = { { -44, 236, 26, "trail", { 150, 128, 96 }, 40 }, { 40, 246, 22, "trail", { 146, 126, 92 }, 40 }, { 0, 200, 24, "trail", { 150, 128, 96 }, 40 }, { 64, 210, 18, "trail", { 140, 122, 90 }, 40 } } },
  ["plus:bw_yard"] = { swap = { ["cipher_lab.metal_crates"] = { "crowns.crate", 1.3 }, ["outskirt.crate_weathered_a"] = { "crowns.crate", 1.3 }, ["under.metal_box"] = { "crowns.crate", 1.0 } }, --[[ cpmap6: pays for the brush of RoomLook6 ]] patches = { rock = false }, morePatches = { { -112, 118, 26, "dirt", { 170, 140, 114 } }, { 30, -250, 30, "dirt", { 190, 164, 140 } } } }, -- (three red rock patches with bites out of them where the ground's relief stood over them)
  ["plus:es_steppe"] = { morePatches = { { -44, 236, 46, "grass", { 200, 180, 110 } }, { 60, 226, 40, "grass", { 190, 172, 104 } }, { 4, 196, 26, "earth", { 170, 140, 110 } } } },
  ["plus:e4_flats"] = { morePatches = { { -46, 176, 34, "ash", { 112, 98, 92 } }, { 48, 210, 28, "ash", { 104, 90, 84 } }, { 90, 180, 34, "ash", { 128, 112, 104 } } } },
}

local function props(rec, L)
  local okC, C = pcall(require, "src.colosseum.plus.assets.Catalog")
  rec.props = rec.props or {}
  if L.drop then
    local keep = {}
    for _, p in ipairs(rec.props) do if L.drop[p.id] then M.stats.dropped = M.stats.dropped + 1 else keep[#keep + 1] = p end end
    rec.props = keep
  end
  if L.less then -- of a costly piece at most n
    local keep, n = {}, {}
    for _, p in ipairs(rec.props) do
      local cap = p.when == nil and L.less[p.piece]
      if cap then n[p.piece] = (n[p.piece] or 0) + 1 end
      if cap and n[p.piece] > cap then M.stats.dropped = M.stats.dropped + 1 else keep[#keep + 1] = p end
    end
    rec.props = keep
  end
  if L.swap and type(rec.cellKit) == "table" and okC then -- (a cell's clusters are strewn later: postgame/CellKit)
    local s = {}; for k, v in pairs(L.swap) do if C.get(v[1]) then s[k] = v end end
    rec.cellKit.swap = s
  end
  if L.calm then
    local keep, left = {}, 0
    for _, p in ipairs(rec.props) do if tostring(p.id):find("^l11_") then left = left + 1 end end
    local band = (rec.ground and rec.ground.z1 or 1e9) - 32 -- (the camera's side keeps its low pieces: a case stands 9 u)
    for _, p in ipairs(rec.props) do
      local strewn = p.when == nil and tostring(p.id):find("^l11_")
      if strewn and M.LOOSE[p.piece] and left > 5 then M.stats.dropped = M.stats.dropped + 1; left = left - 1 -- (a hall is never swept bare)
      else
        local s = strewn and p.z <= band and M.CASES[p.piece]
        if s and okC and C.get(s[1]) then p.piece, p.scale = s[1], s[2] end
        keep[#keep + 1] = p
      end
    end
    rec.props = keep
  end
  local band6 = (rec.ground and rec.ground.z1 or 1e9) - 32 -- cpmap6: (the camera's side keeps its low strewn pieces here too)
  for _, p in ipairs(rec.props) do
    local s = L.swap and p.piece and L.swap[p.piece]
    if s and tostring(p.id):find("^l11_") and (p.z or 0) > band6 then s = nil end -- cpmap6
    if s and okC and C.get(s[1]) then p.piece, p.scale = s[1], s[2]; p.swap6 = true end
  end
  -- cpmap6: a lit piece shares its draw only with copies of the same facing and scale (render/Batch1.rotKey): the cases and tanks we
  -- put in are cubes and rounds, so they all face one way and have one size: one draw or two for all of a hall's
  if M.JOIN6 then for _, p in ipairs(rec.props) do
    local sc = M.JOIN6[p.piece]
    if sc and p.when == nil and (p.swap6 or tostring(p.id):find("^l11_") or tostring(p.id):find("^cell6_")) then p.f, p.scale = 0, sc end
  end end
end
M.JOIN6 = { ["labkit.lab_crate"] = 1.05, ["crowns.crate"] = 1.25, ["salvage.barrels"] = 1 } -- cpmap6

function M.apply(rec)
  if not M.ON or type(rec) ~= "table" or rec._look5 then return false end
  local L = M.ROOMS[rec.id]
  rec._look5 = true
  if not L then return false end
  props(rec, L)
  if L.cam or L.spots then
    rec.look = rec.look or {}
    local c = L.cam and { dist = L.cam[1], pitch = L.cam[2] } or rec.look.cam or {}
    if L.spots then
      c.spots = {}
      for i, s in ipairs(L.spots) do c.spots[i] = { s[1], s[2], s[3], s[4], dist = s[5], pitch = s[6] } end
    end
    rec.look.cam = c
  end
  local g = type(rec.ground) == "table" and rec.ground or nil
  if g then
    if L.noRim and g.polish then
      if type(g.polish.hall) == "table" then g.polish.hall.rim = nil end
      if type(g.polish.edge) == "table" then g.polish.edge.rim = false end -- (nil = PolishEdge's own default)
    end
    if L.tint then g.floorTint = L.tint end
    if g.light then
      if L.amb then g.light.amb = L.amb end
      local k = L.key and g.light.inf and g.light.inf[1]
      if k then g.light.inf[1] = { k[1], k[2], k[3], L.key[1], L.key[2], L.key[3] } end
    end
    local P = g.polish
    if P and L.patches then
      local keep = {}
      for _, p in ipairs(P.patches or {}) do
        local to = L.patches[p.s]
        if to then p.s = to end
        if to ~= false then keep[#keep + 1] = p end
      end
      P.patches = keep
    end
    if L.far and P and type(P.hall) == "table" and P.hall.boxes and P.hall.boxes[1] then P.hall.boxes[1].tint = L.far end
    if P and L.morePatches then
      P.patches = P.patches or {}
      for _, p in ipairs(L.morePatches) do P.patches[#P.patches + 1] = { x = p[1], z = p[2], r = p[3], s = p[4], tint = p[5], y = p[6] }; M.stats.patches = M.stats.patches + 1 end
    end
  end
  M.stats.rooms = M.stats.rooms + 1
  return true
end

return M
