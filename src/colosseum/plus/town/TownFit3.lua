-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-TOWNFIT-3 (2026-12-28, "-- townfit3"; user: "make sure our adjustments to pyrite, agate, phenac etc maps
-- new original model placemeents dont mess with the normal walkways or views of things in the towns").
-- ONE TABLE of where our people and small props of the disc towns stand, off the towns' own ways (measured by the build-right
-- "walkway" audit: tools/colosseum_plus/buildright/walkway.lua, WALK_SUGGEST=1). M.apply runs once over the loaded content
-- (PlusContent, a "-- townfit3" line): it moves the entity, whatever belongs to it (`with`: its A-press box, a lamp - by the
-- same step) and every quest marker (`where`) that pointed at its old spot, or at an older one listed in `was`. Nothing else
-- of a record changes: ids, flags, scripts and conditions stay, so a save made before the move goes on as it was.
-- A row: [entity id] = { x, z, with = { ids }, was = { { x, z }, ... }, drop = true (decor only: taken away) }

local M = {}
M.NEAR = 3 -- a marker this close to the old spot belongs to it

M.MOVES = {
  -- townfit5: the lanes of the three towns townfit3 had not reached
  D1_out = { -- the west yard: ORWIN by the fence, the trail's drift, sign and cairns off the way past the truck
    e6_orwin = { -140, 152 },
    lq09_orwin = { -140, 152 },
    lq09_drift = { -173, 118 },
    lq09_vey = { -180, 128, was = { { -172, 138 } } },
    lq09_cairn_s = { -203, 134 }, -- (outside the fence, by the trail's rocks)
    lq09_cairn_n = { -203, 101 },
    lq09_trail_sign = { -150, 94 },
    e6_way_sign = { -164, 94 },
  },
  D2_out = { -- (the plaza's runner passes the summit trail's rope and sign)
    e12_trail_sign_out = { -28, -110 },
    e12_rope = { -50, -110 },
  },
  D4_out = {
    elite_regan = { -20, 169 },
    elite_lamp_w = { -30, 170 },
    e12_clerk = { -27, 166 },
  },
  S2_out_2 = {
    e3_crag = { -72, 141 }, -- cpcoll1: beside the lane's mouth, not in it (was -55,140: 15 of 27 u left); he still looks across it -- (he stood on the arrival spot of the way out of the building)
    e3_lamp_w = { -37, 92 },
  },
  S1_out = { -- (the disc's people here walk past the diner and stand by the crates in other states: the "npcrows" audit)
    bolt_crate1 = { -126, 86 },
    bolt_crate2 = { 58, 30 },
    bolt_crate3 = { 134, 38, with = { "bolt3" } },
    dnr_stand_diner_witness = { 2, 32 },
    p2_tess = { 26, 82, with = { "p2_tess_desk" } },
    p2_tess_lamp = { drop = true },
    scrap_thief = { 110, 74 },
    sq46_rusk = { 102, 30 },
  },
  M4_out = {
    sq42_merrit = { 91, -61 },
    e16_benchmark_under = { -66, -72, with = { "e16_benchstone_under", "e16_bench_at_under" } }, -- townfit6: was -47,-72 (4 u from a disc person)
    -- townfit6: the four dead lamps stood in the walk (24 u, 16 left): back against the platform's edge, their A-press spots stay
    dead_lamp1 = { 40, -40 }, dead_lamp2 = { 64, -40 }, dead_lamp3 = { 88, -40 }, dead_lamp4 = { 112, -40 },
  },
  M2_out = {
    -- USER BUG 2026-12-28: CAIL (the disc's trainer, 67,229) stood 5 u INSIDE this generator (68,222); he never moves - it does:
    -- against the east wall south of the shaft, where the crates and drums stood (the "npcrows" audit tests every disc person)
    lq12_winch = { -8, 190 }, -- cprail1: was 84,300 = PAST the way out (plane at z 265: walking to it opened the travel menu; the "reach" audit); against the west wall now
    lq12_shaft_sign = { 78, 250 }, -- cprail1: was 58,284, past it too
    e16_tripod_pyrite = { 28, 188, with = { "e16_photo_at_pyrite" } }, -- cprail1: it stood in the rail office's window (the office moved onto it in townfit3)
    lq12_crates = { drop = true },
    lq12_drum = { drop = true },
    -- townfit6: TALLY's workshop: her bike stand + parts rack flat against the west plaza's west wall, she beside it; the extra workbench is gone
    -- (bench and stand stood in the middle of the plaza, 95 u wide, 21 left beside them; in the south nook the tall rack hid whoever passed)
    bike_tally = { -124, 40 }, -- (was -30,86)
    bike_bench = { drop = true }, -- (was -106,50)
    bike_stand = { -141, 42, f = 90 }, -- (was -106,22)
    e4_gret = { 86, 238 },
    fly_mechanic = { -82, 106 },
    gcut_bench = { drop = true },
    gcut_hosk = { 30, 222, with = { "gcut_lamp" } },
    i3_minehead_sign = { 10, 222 },
    i8_relay = { drop = true },
    i8_sable = { 66, 206 },
    rail_pyrite_office = { 10, 134, with = { "rail_holt", "rail_pyrite_lamp" } },
    bld_lq12_winding = { drop = true }, -- (the shed behind the winch: its roof filled the view of the market gate; the winch itself stays)
    bld_lq12_winding_p1 = { drop = true },
    bld_lq12_winding_p2 = { drop = true },
    sq17_jeb = { 6, 202 },
    sq42_rhea = { 6, 180 }, -- townfit6: was 38,166 (5 u from a townsman)
    e16_benchmark_pyrite = { 2, 218, with = { "e16_benchstone_pyrite", "e16_bench_at_pyrite" } }, -- (E16's survey post: a quest object, never dropped)
  },
  M3_out = {
    dnr_agate_mart_g1 = { -164, -61 },
    dnr_agate_mart_g2 = { -116, -62 },
    dnr_agate_mart_witness = { -180, -41 },
    e16_benchmark_agate = { -101, 113, with = { "e16_benchstone_agate", "e16_bench_at_agate" } }, -- townfit5: was -92,111 = under the terrace beside the path; at the path's own east edge now
    e16_tripod_agate = { -148, 187, with = { "e16_photo_at_agate" } },
    fly_weaver = { -108, 195 },
    e4_eldra = { 22, 112 }, -- townfit6: was -10,140 = in the 24 u walk over the stream; on the open green past its east end, by her well's pipe
    ice_hilde = { -149, 116, was = { { -150, 156 } } }, -- (the west path's people stand at its edge: 32-40 u of its 44-48 stay free)
    sq25_bram = { -110, 152 },
    sq27_wynne = { 8, 91 },
    sq29_noor = { -145, 107 },
    sq33_margit = { -106, 144 },
  },
  M1_out = {
    brask = { -108, 120 },
    i1_trail_sign = { -8, 360 },
    tamsin = { -60, 88 },
    corwin = { -36, 100 },
    dnr_phenac_mart_g2 = { -51, 110 },
    i2_ilka_town = { -52, 246 }, -- townfit6: was -22,264 (half of the way in from the gate)
    dnr_phenac_mart_witness = { -20, 96 },
    e16_benchmark_phenac = { -88, 208, with = { "e16_benchstone_phenac", "e16_bench_at_phenac" } },
    e16_clerk = { -92, 124, with = { "e16_board" } },
    e16_desk = { drop = true },
    e16_linde = { -99, 150 },
    e16_tripod_phenac = { -80, 256, with = { "e16_photo_at_phenac" } },
    e4_ossa = { -112, -1 }, -- townfit6: with the well (was -104,-56)
    joss = { 6, 365 },
    e4_well_collar_phenac = { -102, -28 }, -- townfit6 (was -104,-64)
    rail_phenac_boardp = { -66, 273, with = { "rail_phenac_board" } }, -- townfit6: was -70,280 = in the middle of the street to the rail office (55 u, 27 left)
    rail_phenac_lamp = { -78, 270 }, -- townfit6
    fly_cook = { -108, 216 }, -- townfit6: was -146,212 = 18 u straight before the POKeMON CENTER's door -- cprail1: was -54,324 (townfit3): across from the rail office inside the gate, where the street is narrower now
    sq14_pippa = { -140, 238 }, -- cprail1: was -46,320, as above (both by the outer wall of the wide west plaza)
    i1_corra = { 77, 265, --[[ townfit6: was 56,272 (a 20 u gap) ]] with = { "sq07_hand_in" }, was = { { 116, 296 } } },
    i1_parcels = { drop = true },
    i2_dry_carrier = { -92, 240 },
    i2_dry_kid = { 47, 267 },
    sq07_odell = { -108, 184 },
    sq08_fenwick = { 140, 232, was = { { 146, 236 } } },
    sq09_nell = { -68, 264 },
    sq42_ossie = { 132, 232 },
    sq46_esker = { 144, 244 },
    -- townfit6: E4's dry well lay right before the blue house's door (-139,-66) - not solid, so only the eye saw it: at the east edge of the
    -- upper terrace now, clear of the door, the way to the stairs (the west side narrows to them) and the terrace's walkers
    e4_well_ring_phenac = { -112, -18 },
    e4_well_bucket_phenac = { -126, -26 },
    e4_well_line_phenac = { -102, -6 },
    sq44_oda = { 95, 252 }, -- townfit6: was 44,280 = in the 24 u gap between the ring's walls; on the canal's wide east walk now
  },
  -- townfit6: the rooms behind the towns' doors
  M1_shop_1F = { dnr_phenac_mart_captain = { 26, 50 } }, -- (he stood 12 u from the arrival spot, half the way to the counter)
  M3_shop_1F = { dnr_agate_mart_peon = { 38, -28, f = 270 } }, -- (the aisle along the south wall is 21 u wide; he watches the back row from its far end)
  M3_shrine_1F = { sq63_tamsin_stone = { -30, 30 }, sq24_maude = { 36, 28 } },
  S1_shop_1F = { dnr_stand_diner_peon = { -27, 22 }, dnr_stand_diner_captain = { -70, 14, f = 90 } }, -- (the aisle to the back door: 16 u, he closed it)
  M1_stadium_1F = { sq15_desma = { 10, 150 } },
}

M.LISTS = { "npcs", "props", "obstacles", "triggers", "finds" }

local function near(a, x, z) return a.x and a.z and math.abs(a.x - x) <= M.NEAR and math.abs(a.z - z) <= M.NEAR end

-- content: PlusContent's result { overlays = { [room] = set }, quests = { [id] = quest } } -> the number of entities moved
function M.apply(c)
  local n = 0
  for room, moves in pairs(M.MOVES) do
    local set = c.overlays and c.overlays[room]
    if set and not set._townfit3 then
      set._townfit3 = true
      local at = {}
      for _, l in ipairs(M.LISTS) do for i, e in ipairs(set[l] or {}) do if e.id then at[e.id] = { l, e } end end end
      local marks = {}
      for id, mv in pairs(moves) do
        local hit = at[id]
        if hit and mv.drop then
          local list = set[hit[1]]
          for i = #list, 1, -1 do if list[i] == hit[2] then table.remove(list, i) end end
          n = n + 1
        elseif hit then
          local e = hit[2]
          local dx, dz = mv[1] - e.x, mv[2] - e.z
          for _, o in ipairs(mv.was or {}) do marks[#marks + 1] = { o[1], o[2], mv[1], mv[2] } end
          marks[#marks + 1] = { e.x, e.z, mv[1], mv[2] }
          e.x, e.z = mv[1], mv[2]
          if mv.f then e.f = mv.f end -- townfit6: he looks another way from there
          for _, w in ipairs(mv.with or {}) do local o = at[w] and at[w][2]; if o and o.x then o.x, o.z = o.x + dx, o.z + dz end end
          n = n + 1
        end
      end
      local done = {}
      local function fix(w)
        if type(w) ~= "table" or w.room ~= room or done[w] then return end
        for _, m in ipairs(marks) do if near(w, m[1], m[2]) then done[w] = true; w.x, w.z = m[3], m[4]; return end end
      end
      for _, q in pairs(c.quests or {}) do
        if type(q) == "table" then
          fix(q.where)
          for _, s in ipairs(type(q.steps) == "table" and q.steps or {}) do fix(s.where) end
        end
      end
    end
  end
  return n
end

return M
