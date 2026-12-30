-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap3 (CPLUS-MAPS-3, 2026-12-29; user: "double check each map looks well fitting its theme with the right look,
-- models, etc in them" / "without being too cluttered" / "as optimized as possible"): the second table of ROOM LOOKS.
--
-- polish/RoomLook2 keeps a room's camera, light, materials and landmark; this file adds rooms to it (same fields, see
-- there) and two of its own, set before the cells' dressing (postgame/CellKit) runs:
--   put  = { { piece, x, z, f?, scale?, solid? }, ... }  the room's landmark(s), in view from its door. Ids cm3_1, cm3_2 ...
--   thin = n   a cell's strewn clusters: one every n u along the walls (34 before) and none out on the floor: the
--              landmark stands there instead, so a cell draws less than it did
--   lamps = n  the cell's wall lamps, one every n u
--   land = { r, g, b }  open air: the floor's picture carried on past the camera's edge in this colour
-- Nothing here moves a wall, a door, a person or a trigger. M.ON = false: as before.

local M = {}
M.ON = true
M.stats = { rooms = 0, put = 0 }

local EARTH = { room = "M3_cave_1F_1", mat = 2, px = { 640, 580, 160, 120 }, tile = 40 }  -- (records of the rooms' own files)
local VALLEY = { room = "D2_valley_1", mat = 1, px = { 566, 20, 245, 300 }, tile = 60 }
local NEAR = { 106, 0.88 } -- a small cave or drift seen a little more from above: the whole way in, and no more draws than before
local ICE = { 84, 0.62 }  -- the ice caves have a see-through ice roof hanging to 62 - 72 u: the eye stays under it (from above, all was one flat blue)
local CELL = { 86, 0.68 } -- a 280 u cell: its landmark, the cage-block rail and the cell hand on screen from the door

-- the Aerie's crash field: every other piece of its strewn litter (46 pieces hid the wreck itself and doubled its cost)
local WRECK = {}
for i = 2, 46, 2 do WRECK["cpw_dense" .. i] = true end

M.ROOMS = {
  -- THE RECOVERY SQUAD'S EIGHT CELLS (e2): one bare dirt entry with two candles, eight times. What each place WAS stands
  -- in view of its door now, under its own light
  ["plus:e2_cellar"] = { cam = CELL, amb = { 0.36, 0.31, 0.26 }, key = { 0.62, 0.46, 0.27 }, tint = { 226, 204, 176 }, thin = 60, lamps = 130,
    put = { { "outbuild13.water_tank", 82, 84 }, { "salvage.barrels", -82, 100, 20 } } },                                  -- the stand's old fuel tanks
  ["plus:e2_coldstore"] = { cam = CELL, amb = { 0.36, 0.46, 0.58 }, key = { 0.5, 0.64, 0.82 }, tint = { 196, 220, 244 }, thin = 60, lamps = 130,
    put = { { "camp1.cage_ice", 82, 84 }, { "crowns.icespire_b", -82, 98 } } },                                   -- Pyrite's ice house
  ["plus:e2_depot"] = { cam = CELL, amb = { 0.4, 0.39, 0.38 }, key = { 0.6, 0.55, 0.46 }, tint = { 206, 206, 208 }, thin = 60, lamps = 130,
    put = { { "cipher_lab.cipher_truck", 82, 76, 0, 0.8 } } },                                                             -- the road crew's lorry
  ["plus:e2_pit"] = { cam = CELL, amb = { 0.3, 0.29, 0.34 }, key = { 0.56, 0.4, 0.38 }, tint = { 172, 170, 186 }, thin = 60, lamps = 130,
    put = { { "crawler.deck_crane", 82, 84 }, { "labkit.lab_crate", -82, 98, 15 } } },                                     -- BRASK's concrete pit and its hoist
  ["plus:e2_pumproom"] = { cam = CELL, amb = { 0.34, 0.39, 0.4 }, key = { 0.48, 0.58, 0.57 }, tint = { 196, 200, 200 }, thin = 60, lamps = 130,
    put = { { "aerie2b.tank", 82, 84 }, { "legends2.vent_valve", -82, 98 } } },                                            -- the sump's settling tank
  ["plus:e2_quarry"] = { cam = CELL, amb = { 0.44, 0.4, 0.34 }, key = { 0.72, 0.6, 0.42 }, tint = { 246, 226, 190 }, thin = 60, lamps = 130,
    put = { { "jump1.winch", 82, 84 }, { "jump1.cart", -80, 98, 30 } } },                                                  -- the quarry store: winch and cart
  ["plus:e2_rootcellar"] = { cam = CELL, amb = { 0.37, 0.36, 0.3 }, key = { 0.56, 0.53, 0.38 }, tint = { 206, 202, 178 }, thin = 60, lamps = 130,
    put = { { "agate.root_knot", 86, 80, 0, 0.3 }, { "relic_forest.root_arch_grass", -84, 96, 90 } } },                    -- the tree's own roots
  ["plus:e2_shack"] = { cam = CELL, amb = { 0.4, 0.35, 0.31 }, key = { 0.66, 0.5, 0.38 }, tint = { 222, 206, 190 }, thin = 60, lamps = 130,
    put = { { "salvage.scrap", 80, 82, 0, 1.3 }, { "snagem.scrap_block", -82, 98, 40 } } },                                     -- DACE's scrap
  -- THE BRIGHTVEIN's drifts (i9): the same red-brown floor from 60 u away in six places. The way down goes from lamp gold
  -- to the violet of the turned crystal, one thing of the mine's own by each door
  ["plus:i9_drifts"] = { cam = NEAR, amb = { 0.36, 0.32, 0.26 }, key = { 0.7, 0.56, 0.36 }, tint = { 236, 214, 176 }, put = { { "brightvein.ore_cart_empty", -58, 174, 20 } } },
  ["plus:i9_haulage"] = { tint = { 214, 206, 200 }, put = { { "brightvein.ore_cart", -40, 176, 340 } } },
  ["plus:i9_press"] = { cam = { 98, 0.92 }, tint = { 226, 170, 150 }, put = { { "brightvein.rig", -78, 156, 90 } } },
  ["plus:i9_cradles"] = { cam = NEAR, amb = { 0.31, 0.27, 0.4 }, key = { 0.52, 0.42, 0.66 }, tint = { 190, 176, 216 }, put = { { "brightvein.shadow_m", -58, 140 } } },
  ["plus:i9_heart"] = { cam = NEAR, amb = { 0.36, 0.31, 0.4 }, key = { 0.72, 0.58, 0.6 }, tint = { 214, 190, 214 }, put = { { "brightvein.crystal_l", 74, 176 } } },
  ["plus:i9_escape"] = { cam = { 150, 0.7 }, amb = { 0.4, 0.3, 0.24 }, key = { 0.72, 0.5, 0.32 }, tint = { 232, 200, 172 } },
  -- THE GLASS HALLS (e14): a 500 u sheet of cream marble under pale glass, four times: each hall its own cold stone
  ["plus:e14_gate"] = { cam = { 235, 0.72 }, tint = { 158, 168, 204 } },
  ["plus:e14_mirrors"] = { cam = { 235, 0.72 }, tint = { 136, 164, 186 } },
  ["plus:e14_prism"] = { cam = { 235, 0.72 }, tint = { 172, 154, 204 } },
  ["plus:e14_heart"] = { cam = { 245, 0.72 }, tint = { 190, 168, 200 } },
  -- THE OLD QUARRY's vault (lq10): walls and floor were the same cobbles: trodden earth between the dressed stone
  ["plus:lq10_hall"] = { cam = { 215, 0.74 }, dress = { floor = EARTH }, tint = { 206, 184, 160 } },
  ["plus:lq10_quarry"] = { cam = { 215, 0.74 }, dress = { floor = EARTH }, tint = { 226, 200, 168 } },
  ["plus:lq10_vault"] = { cam = { 215, 0.74 }, dress = { floor = EARTH }, tint = { 176, 178, 194 } },
  -- THE SUMMIT LANDS (e6, lq09): ground and rock were one red-brown: weathered sandstone round the worn earth
  ["plus:e6_camp"] = { cam = { 270, 0.78 }, trock = VALLEY, prock = VALLEY, dress = { wall = VALLEY, trim = VALLEY }, faces = { 236, 190, 156 } },
  ["plus:lq09_crown"] = { cam = { 285, 0.76 }, trock = VALLEY, prock = VALLEY, dress = { wall = VALLEY, trim = VALLEY }, faces = { 214, 184, 176 } },
  ["plus:lq09_mesa"] = { trock = VALLEY, prock = VALLEY, dress = { wall = VALLEY, trim = VALLEY }, faces = { 244, 198, 154 } },
  -- THE SALVAGE CANYONS and the glass flats: framed 330 u away with a third of the picture past the map's end
  ["plus:salv_climb"] = { cam = { 270, 0.72 }, land = { 176, 158, 142 } }, ["plus:salv_narrows"] = { cam = { 260, 0.74 }, land = { 206, 186, 160 } }, ["plus:salv_trench"] = { cam = { 260, 0.74 }, land = { 206, 186, 160 } },
  ["plus:salv_roost"] = { cam = { 260, 0.72 }, land = { 176, 158, 142 } }, ["plus:salv_camp"] = { cam = { 290, 0.76 } }, ["plus:e14_flats"] = { cam = { 270, 0.74 }, land = { 200, 184, 164 } },
  ["plus:i9_claim"] = { land = { 206, 180, 150 } },
  -- (MT. BATTLE's far meadows, i5, are an OVERLOOK: a low lip and the far country 200 u below, by design: no cliffs round
  -- them. The ridge is seen a little more from above, so its own land fills the picture)
  ["plus:i5_ridge"] = { cam = { 215, 0.74 } },
  -- trunks and rock between the eye and Wes: seen from above
  ["plus:e9_beams"] = { cam = { 150, 0.95 } }, ["plus:i4_roots"] = { cam = { 185, 0.92 } },
  ["plus:e13_flats"] = { cam = { 270, 0.74 } }, ["plus:aerie_ruins"] = { cam = { 285, 0.76 }, drop = WRECK }, ["plus:agate_daycare"] = { cam = { 100, 1.02 } }, --[[ (the garden is ringed by trunks: from 95 u and low the eye sat in them) ]] ["plus:three_crowns"] = { cam = { 270, 0.66 } },
  -- THE COLD CAVES (lq01) and the ice cave: grey mud where the names say ice: blue rime underfoot, ice standing in view
  ["plus:lq01_ice1"] = { cam = ICE, tint = { 190, 216, 244 }, put = { { "crowns.icespire_a", 58, 98 } } },
  ["plus:lq01_ice2"] = { cam = ICE, tint = { 176, 206, 240 }, put = { { "crowns.icespire_b", -58, 98 } } },
  ["plus:lq01_ice3"] = { cam = ICE, tint = { 204, 222, 240 }, put = { { "offroad1.snow_rock", 58, 98 } } },
  ["plus:ice_cave1"] = { cam = ICE, tint = { 184, 210, 240 }, put = { { "outbuild2.diamond_vein", -58, 98 } } },
  -- open grounds entered from 95 u: the way in was a sheet of bare ground. (bw_yard, es_steppe, e4_flats, lq15_grove and
  -- e10_valley cost 13 - 36% more draws from further off: they wait for their props to be batched)
  ["plus:ds_rift"] = { cam = NEAR },["plus:p1_canyon"] = { cam = NEAR },
  ["plus:e4_flats"] = { tint = { 226, 200, 190 } }, ["plus:lq14_lab3"] = { amb = { 0.5, 0.45, 0.6 } },
  ["plus:lq04_glass"] = { cam = { 215, 0.74 }, amb = { 0.46, 0.36, 0.33 } },
}

-- the eight cells are entered from one place (0,160): their two things stand either side of the first steps, in the first picture
for id, L in pairs(M.ROOMS) do
  if id:find("^plus:e2_") then
    for i, p in ipairs(L.put) do p[2], p[3] = i == 1 and 60 or -58, i == 1 and 108 or 104 end
  end
end

function M.apply(rec) -- (after RoomLook2's own fields)
  local L = M.ON and rec and M.ROOMS[rec.id]
  if not L or rec._look3 then return false end
  rec._look3 = true
  local okC, C = pcall(require, "src.colosseum.plus.assets.Catalog")
  if L.put and okC then
    rec.props = rec.props or {}
    for i, p in ipairs(L.put) do
      if C.get(p[1]) then
        rec.props[#rec.props + 1] = { id = "cm3_" .. i, piece = p[1], x = p[2], y = 0, z = p[3], f = p[4] or 0, scale = p[5], solid = p[6] }
        M.stats.put = M.stats.put + 1
        if type(rec.cellKit) == "table" then
          rec.cellKit.keep = rec.cellKit.keep or {}
          local k = rec.cellKit.keep
          k[#k + 1] = { p[2] - 14, p[3] - 14, p[2] + 14, p[3] + 14 }
        end
      end
    end
  end
  if L.land and type(rec.ground) == "table" then -- the open side runs on as ground (one flat sheet) instead of the clear colour
    local g = rec.ground
    g.polish = g.polish or {}
    if type(g.polish.hall) ~= "table" then g.polish.hall = {} end
    if not g.polish.hall.apron then g.polish.hall.apron = { depth = 700, side = 600, tint = L.land, solid = true, y = -2 } end
  end
  if type(rec.cellKit) == "table" then
    if L.thin then
      local ck = rec.cellKit
      ck.every, ck.islands = L.thin, {}
      for i = #(rec.props or {}), 1, -1 do local id = rec.props[i].id; if id == "lamp_door_e" or id == "tank_b" or id == "gen" then table.remove(rec.props, i) elseif id == "lamp_door_w" and okC and C.get("brightvein.lantern") then rec.props[i].piece = "brightvein.lantern" end end -- (one lantern by the door; the second far tank)
      for _, p in ipairs(rec.props or {}) do if p.id == "aid_box" and okC and C.get("labkit.lab_crate") then p.piece, p.scale = "labkit.lab_crate", 0.7 end end -- the first-aid box (was two of Pyrite's crates: six draws)
    end
    if L.lamps and type(rec.cellKit.runs) ~= "table" then rec.cellKit.lamps = L.lamps end
  end
  M.stats.rooms = M.stats.rooms + 1
  return true
end

-- WHAT A ROOM PAYS FOR (kit cplus/maps3 out/cost1: each piece hidden in turn). A piece cut from a disc room keeps its many
-- materials and cannot be batched: six more office chairs in a row cost sixteen draws, a scaled-down engine thirteen.
--   drop = ids, swap = { [piece] = our own piece of the same use, scale }, vents = keep every 2nd floor vent
local function set(s) local t = {}; for w in s:gmatch("%S+") do t[w] = true end; return t end
M.COST = {
  ["plus:lq14_control"] = { drop = set("chair_m80_60 chair_80_60 chair_m80_m10 chair_80_m10 chair_m110_m10 chair_110_m10") },
  ["plus:e17_pumps"] = { drop = set("pump_e"), vents = true },
  ["plus:e17_core"] = { vents = true }, ["plus:e17_chamber"] = { vents = true },
  ["plus:e17_intake"] = {}, ["plus:e17_tanks"] = {}, ["plus:e17_ward"] = {}, ["plus:e17_control"] = {},
  ["plus:lq14_fuel"] = {}, ["plus:lq14_lab0"] = { vents = true }, ["plus:lq14_lab1"] = {}, ["plus:lq14_lab2"] = {}, ["plus:lq14_lobby"] = {},
}
M.SWAP = { ["cipher_lab.metal_crates"] = { "labkit.lab_crate", 1.4 } } -- ten draws -> one, batched with the others
-- WAYS OPENED (the walkway audit over all 315 maps, kit out/audall): loose filler that left Wes under 32 u of a wider way
-- or stood 4 - 13 u from an arrival. Nothing here is named by a quest, a text or a scene.
M.CLEAR = {
  e8_basin = "pg12_e35", e12_ridge = "pg5_rock02 pg5_rock03 pg5_rock06 pg5_rock09 pg5_rock13 pg5_rock14",
  bw_hall = "bw_bay_a_drum bw_stem_drum_w", cinderstep = "edge_t1_b", i3_adit = "l11_15", i6_yard = "y_drums", i7_cars = "c1_crates2",
  lq03_depot = "l11_32", league_m2 = "m2_boulder2 m2_cactus2", league_m4 = "m4_boulder", lq05_cage = "pe2_d2_2",
  saltwind_isles = "cp4_b_rock k13_b_rocks", -- (the headland's gorse stays: it is not solid any more, data/rooms/saltwind_isles)
 lq15_grove = "m16_43", lq15_heart = "m16_37 m16_40 m16_63 f15_34",
}
for r, ids in pairs(M.CLEAR) do local id = "plus:" .. r; M.COST[id] = M.COST[id] or { keepAll = true }; M.COST[id].drop = set(ids) end
-- THE FORESTS OPENED (user, by the coordinator: "big fir branches hang across most of the picture where the player arrives"):
-- a fir's boughs reach 25 - 40 u from its trunk at the height of the eye. No tree and no hung leaves within `near` u of the
-- walked trail or a way in, none between the eye and either; the deep wood stands behind that line, as in Agate's own.
M.WOODS = { ["plus:lq15_grove"] = 58, ["plus:lq15_heart"] = 50, ["plus:e10_valley"] = 56, ["plus:bv_basin"] = 46 }
function M.open(rec)
  local near = M.ON and rec and M.WOODS[rec.id]
  if not near or rec._open3 or type(rec.props) ~= "table" then return 0 end
  rec._open3 = true
  local D1 = require("src.colosseum.plus.polish.Declutter1")
  local pts = {}
  for _, t in ipairs(((rec.ground or {}).polish or {}).trails or {}) do
    for i = 1, #(t.pts or {}) - 1 do
      local a, b = t.pts[i], t.pts[i + 1]
      local n = math.max(1, math.ceil(math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2) / 12))
      for k = 0, n do pts[#pts + 1] = { a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n } end
    end
  end
  for _, e in ipairs(rec.entries or {}) do if e[1] and e[3] then pts[#pts + 1] = { e[1], e[3] } end end
  local keep, n = {}, 0
  for _, p in ipairs(rec.props) do
    local pc = tostring(p.piece)
    local out = false
    if p.when == nil and p.x and p.z and (pc:find("tree_", 1, true) or D1.OVER[pc])
      and not (rec.id == "plus:lq15_heart" and pc:find("canopy", 1, true)) then -- (the heart's few canopies fade by themselves when they hide Wes: legends17)
      for _, q in ipairs(pts) do
        local dx, dz = math.abs(p.x - q[1]), p.z - q[2]
        if dx * dx + dz * dz < near * near or (dx < 40 and dz > 0 and dz < 100) then out = true; break end
      end
    end
    if out then n = n + 1 else keep[#keep + 1] = p end
  end
  rec.props = keep
  M.stats.opened = (M.stats.opened or 0) + n
  return n
end

function M.cost(rec)
  M.open(rec)
  local K = M.ON and rec and M.COST[rec.id]
  if not K or rec._cost3 or type(rec.props) ~= "table" then return 0 end
  rec._cost3 = true
  local okC, C = pcall(require, "src.colosseum.plus.assets.Catalog")
  local keep, n, vents = {}, 0, 0
  for _, p in ipairs(rec.props) do
    local out = K.drop and K.drop[p.id]
    if K.vents and p.piece == "cipher_lab.floor_vent" then vents = vents + 1; out = out or vents % 2 == 0 end
    local s = not K.keepAll and M.SWAP[p.piece]
    if s and okC and C.get(s[1]) then p.piece, p.scale = s[1], s[2] end
    if out then n = n + 1 else keep[#keep + 1] = p end
  end
  rec.props = keep
  M.stats.cut = (M.stats.cut or 0) + n
  return n
end

-- RoomLook2.apply asks for every room of its own that it does not know: this table's record (its fields are RoomLook2's)
function M.look(rec)
  require("src.colosseum.plus.polish.CamEdge3") -- (loaded with the + content; field/Field asks package.loaded)
  if not M.ON then return nil end
  M.apply(rec)
  return M.ROOMS[rec.id]
end

return M
