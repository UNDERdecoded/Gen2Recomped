-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpcoll1 (CPLUS-COLLIDE-1, 2026-12-29): THE TRUE SOLID SIZE of our own library pieces.
--
-- A catalog box is { "box", w = HALF x, d = HALF z } (assets/Pieces.collision); some ninety entries were typed with FULL sizes: an
-- invisible wall round the piece, twice as wide as what you see. FIT holds the box each model really fills at body height
-- (1.5 - 15 u over its foot, without guy ropes, fringes and thin spikes; measured from the .glb by
-- tools/colosseum_plus/buildright/collsize.py), its middle too where the model does not stand on its own origin.
--
--   M.ON = false    the sizes as they were typed (the one switch)
--   M.KEEP          places a box closed ON PURPOSE that the model alone does not: that prop keeps its typed box there
--
-- Catalog.load calls M.apply once; nothing here runs per frame. A new piece: type HALF sizes in its catalog entry (the
-- audit names it when they are off by more than a quarter), this table is only for the old entries.

local M = {}
M.ON = true

local function box(w, d, x, z) return { "box", w = w, d = d, x = x, z = z } end

M.FIT = {
  -- the Glass Flats / Glass Labyrinth
  ["glasslab.console"] = box(13.8, 7.2, 5, -1.5), ["glasslab.crates"] = box(13.8, 9.2, 1, 2.5), ["glasslab.lens"] = box(15.8, 7.2, 0, 0.5),
  ["glasslab.mirror"] = box(21.8, 4.2), ["glasslab.tent"] = box(16.8, 18, 0, 0.5), ["glasslab.wall"] = box(25.2, 4.8, 0.5, 0),
  -- the observatory, the rail, the ship, the coast, the wilds
  ["legends.relay_dish"] = box(6, 6.2, 0, 0.5), ["pol_b.handcar"] = box(17.2, 9.2, 0.5, 0.5),
  ["ship_k11.companion_ladder"] = box(19.2, 10.8, -2.5, 0), ["ship_k11.mast_foot"] = box(17.2, 15.2, 1.5, 0.5),
  ["sea_k16.smuggler_shack"] = box(21.2, 14.8, 2.5, 0), ["sea_k16.cave_mouth_rock"] = box(26.8, 16.2, 0, -5.5), ["sea_k16.sea_chest"] = box(8.8, 4, 3, 0),
  ["offroad1.pylon"] = box(18.8, 18.8), ["offroad1.ruin_arch"] = { "boxes", { -37, -13, -16, 13 }, { 18, -14, 42, 19 } }, -- its two feet: the way under it is open
  ["pg10.star_van"] = box(27.2, 15.8, 0.5, 5), ["pg13.signal_box"] = box(19.2, 10.8, 3.5, 0), ["pg15.stranded_boat"] = box(27.2, 10.8, -0.5, 2),
  -- the enemy camps
  ["camp1.watchtower"] = box(9.8, 10.8, 0, 1), ["camp1.palisade"] = box(24.8, 3), ["camp1.tent"] = box(10.8, 23.2, 0, 6.5), ["camp1.cargo"] = box(12.8, 6.2, -1, -0.5),
  ["camp1.rack"] = box(13.2, 3.2, 0.5, -0.5), ["camp1.cage_wood"] = box(16.8, 14.8), ["camp1.cage_iron"] = box(18.2, 15.2, 0.5, 0.5),
  ["camp1.cage_energy"] = box(18.8, 15.2, 2, 0.5), ["camp1.cage_ice"] = box(17.8, 15.8), ["raid31.rs_tent"] = box(15.8, 22.2, 0, 4.5),
  -- the League, the Aerie, the Aerie II and its station
  ["league6.healer"] = box(16.8, 10.2, 0, -0.5), ["league6.databank"] = box(8.2, 7.2, 0.5, 0.5), ["league6.mainframe"] = box(108.8, 21.8, 0, -7), -- (was 50 u short: Wes walked into both its ends)
  ["aerie.dais"] = box(41.2, 39.8, 0.5, -4), ["aerie.console"] = box(12.8, 11.2, 0, -4.5), ["aerie.crates"] = box(16.8, 14.2, -2, -2.5),
  ["aerie.hull"] = box(140.2, 28.8, 1.5, 31), -- (the hull lies z 0 .. 60: its box stood 50 u out in front of it and let him into its back)
  ["aerie2.cradle"] = box(18.8, 17.8, 0, 3), ["aerie2.holo"] = box(28.8, 29.2, 0, 0.5), ["aerie2.terminal"] = box(6.2, 6, 0.5, 2),
  ["aerie2b.tank"] = box(12.8, 12.8), ["aerie2b.server"] = box(18.8, 6.2, 0, 0.5), ["aerie2b.board"] = box(42.2, 4.2, 0.5, 1.5),
  -- Brightvein
  ["brightvein.ore_cart"] = box(10, 5.8), ["brightvein.ore_cart_empty"] = box(10, 5.8), ["brightvein.crystal_m"] = box(6.8, 6.8, -1, 0),
  ["brightvein.crystal_l"] = box(13.2, 12.2, -1.5, 0.5), ["brightvein.spire"] = box(10.8, 8.2, -1, -0.5), ["brightvein.rig"] = box(19.2, 6.2, -3.5, 0.5),
  ["brightvein.shadow_m"] = box(6.8, 6.2, -1, -0.5), ["brightvein.press"] = box(28.8, 11.2, 0, 0.5), ["brightvein.conveyor"] = box(30.8, 9, 0, 3),
  ["brightvein.vat"] = box(9.2, 9.2), ["brightvein.cradle"] = box(7.2, 14.2, 0.5, -0.5), ["brightvein.emitter"] = box(8, 10.5, 1, -1.5),
  ["brightvein.heartstone"] = box(25.8, 20.2, -4, 1.5), ["brightvein.heartstone_gold"] = box(25.8, 20.2, -4, 1.5),
  -- Skyfall Camp
  ["salvage.crates"] = box(16.2, 6.8, 2.5, 0), ["salvage.worklight"] = box(6, 6, 1, -2), ["salvage.bench"] = box(19.2, 5.8, 5.5, 0), ["salvage.barrels"] = box(10.2, 11.2, -0.5, 1.5),
  ["salvage.tarp"] = box(12, 9, -0.5, 0), ["salvage.strata"] = box(28.8, 14.8, 0, 4), ["salvage.crystal"] = box(11.8, 9.2, 0, -0.5), ["salvage.crane"] = box(32.8, 2),
  ["salvage.board"] = box(17.8, 3.2, 0, -0.5), ["salvage.tent_b"] = box(27.2, 23.8, -2.5, 8), ["salvage.tractor"] = box(25.8, 15.8, 4, 0), -- (+ tractor_b, its other half)
  ["salvage.winch"] = box(16.8, 8.8, 1, 0), ["salvage.stack"] = box(15.8, 10.8), ["salvage.shelter"] = box(18.8, 9.2, 0, 4.5), ["salvage.fin"] = box(18.2, 7.8, -4.5, 0),
  -- the other way round: the model stood out of its box and Wes walked through it
  ["legends.adobe_wall"] = box(30.2, 4.2, 6.5, -1.5), ["legends.headframe"] = { "boxes", { -13, -15, 14, 15 }, { -9, 15, 10, 40 } }, -- (+ its ore ramp)
  ["mp_town2.stall"] = box(10.8, 8.2, 0, 2.5), ["beastlands.standing_b"] = box(9.2, 5.8, 3.5, 2), ["beastlands.ruinwall_a"] = box(11.8, 10.2, 11, -4.5), ["beastlands.ruinwall_b"] = box(11.8, 12.2, 11, 1.5),
}
-- the statue pedestals: square 21, tiered 22, ruin 22 x 24 (the round ones were right)
for _, m in ipairs({ "stone", "marble", "bronze", "steel", "gold", "sand", "ice", "crystal", "obsidian", "wood", "alloy" }) do
  M.FIT["statues." .. m .. "_square"] = box(10.6, 10.6)
  M.FIT["statues." .. m .. "_tiered"] = box(11.2, 11.2)
end
for _, m in ipairs({ "stone", "marble", "sand", "crystal", "obsidian" }) do M.FIT["statues." .. m .. "_ruin"] = box(11.2, 12.2, 0.5, -1.5) end

-- room id -> { [prop id] = true }: the piece closes something there that its model alone leaves open
M.KEEP = {
  -- THE DROWNED SEAM: the mine cart stands in the mouth of the camp's siding. Past it the miners' camp and the stope reach the
  -- crane's south bank without the pumps (THE DROWNED DRIFT, the floor's first puzzle)
  ["plus:i9_seam"] = { sm_cart = true },
}

M.stats = { fitted = 0, kept = 0 }

local function half(c) -- the smaller half size of a typed box: the circle a road gives the piece (road/RoadDecor)
  if type(c) == "table" and c[1] == "box" and c.w then return math.min(c.w, c.d or 4) end
end

-- the catalog's entries (Catalog.load, before anything reads them). byRef[ref].def; the typed shape stays in def.coll0
function M.apply(byRef)
  M.stats.fitted = 0
  for ref, c in pairs(M.FIT) do
    local e = byRef and byRef[ref]
    local d = e and e.def
    if d then
      if d.coll0 == nil then d.coll0 = d.coll end
      if M.ON then
        d.coll = c
        -- a road's pieces have ONE circle (the smaller half): never wider than before
        if c[1] == "box" and c.road == nil then c.road = math.min(half(d.coll0) or 1e9, math.sqrt(c.w * c.d)) end
        M.stats.fitted = M.stats.fitted + 1
      else d.coll = d.coll0 end
    end
  end
end

-- the rooms' records (PlusContent, once per load): the props of KEEP get their typed box as their own (a prop's `coll` beats the
-- catalog's). A prop's own box is scaled with the prop, our own models and their catalog boxes are not: divided out here
function M.rooms(rooms)
  local n = 0
  if not M.ON then return n end
  local Cat = require("src.colosseum.plus.assets.Catalog")
  for id, K in pairs(M.KEEP) do
    for _, p in ipairs(rooms and rooms[id] and rooms[id].props or {}) do
      if K[p.id] and p.coll == nil and p.piece then
        local d = Cat.get(p.piece)
        local c = d and (d.coll0 or d.coll)
        if type(c) == "table" and c[1] == "box" and c.w then
          local s = tonumber(p.scale) or 1
          p.coll = { "box", w = c.w / s, d = (c.d or 4) / s, x = (c.x or 0) / s, z = (c.z or 0) / s }
          n = n + 1
        end
      end
    end
  end
  M.stats.kept = n
  return n
end

return M
