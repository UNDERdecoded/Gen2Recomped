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
  },
  M2_out = {
    -- USER BUG 2026-12-28: CAIL (the disc's trainer, 67,229) stood 5 u INSIDE this generator (68,222); he never moves - it does:
    -- against the east wall south of the shaft, where the crates and drums stood (the "npcrows" audit tests every disc person)
    lq12_winch = { 84, 300 },
    lq12_crates = { drop = true },
    lq12_drum = { drop = true },
    bike_tally = { -30, 86 },
    bike_bench = { -106, 50, with = { "bike_stand" } },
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
    sq42_rhea = { 38, 166 },
    e16_benchmark_pyrite = { 2, 218, with = { "e16_benchstone_pyrite", "e16_bench_at_pyrite" } }, -- (E16's survey post: a quest object, never dropped)
  },
  M3_out = {
    dnr_agate_mart_g1 = { -164, -61 },
    dnr_agate_mart_g2 = { -116, -62 },
    dnr_agate_mart_witness = { -180, -41 },
    e16_benchmark_agate = { -92, 111, with = { "e16_benchstone_agate", "e16_bench_at_agate" } },
    e16_tripod_agate = { -148, 187, with = { "e16_photo_at_agate" } },
    fly_weaver = { -108, 195 },
    ice_hilde = { -149, 116, was = { { -150, 156 } } }, -- (the west path's people stand at its edge: 32-40 u of its 44-48 stay free)
    e4_eldra = { 4, 107 },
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
    i2_ilka_town = { -23, 270 },
    dnr_phenac_mart_witness = { -20, 96 },
    e16_benchmark_phenac = { -88, 208, with = { "e16_benchstone_phenac", "e16_bench_at_phenac" } },
    e16_clerk = { -95, 130, with = { "e16_board" } },
    e16_desk = { drop = true },
    e16_linde = { -99, 150 },
    e16_tripod_phenac = { -80, 256, with = { "e16_photo_at_phenac" } },
    e4_ossa = { -104, -56 },
    joss = { 6, 365 },
    e4_well_collar_phenac = { -104, -64 },
    fly_cook = { -55, 330 },
    i1_corra = { 56, 272, with = { "sq07_hand_in" }, was = { { 116, 296 } } },
    i1_parcels = { drop = true },
    i2_dry_carrier = { -92, 240 },
    i2_dry_kid = { 49, 274 },
    sq07_odell = { -108, 184 },
    sq08_fenwick = { 140, 232, was = { { 146, 236 } } },
    sq09_nell = { -68, 264 },
    sq42_ossie = { 132, 232 },
    sq46_esker = { 144, 244 },
  },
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
