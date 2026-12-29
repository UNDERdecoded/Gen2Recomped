-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap1 (CPLUS-MAPS-1, 2026-12-29; user: "all of the maps and areas in the game are revamped to fit the game as well
-- without being too cluttered"): THE FILLER THINNED OUT, room by room.
--
-- Earlier rounds filled rooms to a density number (COLOSSEUM_PLUS.md 22): grass tufts, shrubs, stone chips and small
-- boulders strewn over the open ground, the same few pieces again and again. The disc's own areas keep their ground open:
-- a landmark, a few things at its foot, clear walks. For the rooms listed here the FILLER (M.FILL: small dressing pieces
-- that nothing names) is thinned once, when the content loads:
--   * nothing on a trail;
--   * what stays gathers at the foot of the real things (buildings, big rocks, machines, signs): nearest first;
--   * the same piece not twice within `same` u, never more than `keep` of what stood there;
--   * a rock beside a quest thing, a find, a trigger or an obstacle stays (it may close a way or mark a place).
-- The rooms' files keep their lists; props are not saved, so saves are untouched. M.ON = false: as before.

local M = {}
M.ON = true
M.stats = { rooms = 0, dropped = 0 }

local function set(s) local t = {}; for w in s:gmatch("%S+") do t[w] = true end; return t end
-- plants and chips that never carry a meaning of their own (rocks = "r": kept beside quest things)
M.PLANT = set([[original3.dry_grass original.desert_shrub original3.prickly_pear original3.cactus_barrel mt_battle.sprout
  mt_battle.fern_a mt_battle.fern_b mt_battle.fern_cluster_a mt_battle.fern_cluster_b mt_battle.leaf_plant
  mt_battle.flower_orange mt_battle.flower_pink mt_battle.bush_a mt_battle.bush_b mt_battle.bush_e
  relic_forest.tall_plants relic_forest.rock_moss_a]])
M.ROCK = set([[desert.rock_shards desert.stone_a desert.stone_b desert.stone_c desert.rock_flat_a desert.rock_flat_b
  desert.boulder_c desert.boulder_e desert.rock_pair_low glasslab.shards glasslab.fulgurite]])
M.OVER = set("relic_forest.canopy_a relic_forest.canopy_b relic_forest.bough_a") -- leaves hung over a forest: they hid Wes and the way
M.NEAR = 34         -- u: a rock this near a trigger / find / obstacle / door stays

-- the rooms: keep = the share that may stay, same = u between two of the same piece, any = u between any two,
-- also = more pieces to thin in this room, drop = props taken out by id
M.ROOMS = {
  ["plus:e8_basin"] = { keep = 0.36, same = 60, any = 16, also = set("legends.meteorite") },
  ["plus:es_steppe"] = { keep = 0.42, same = 46, any = 14 },
  -- cpmap2: over the frame budget (460 - 480 draws): sixteen strewn singles (each its own draws) out, the plants to a quarter
  ["plus:e10_ranch"] = { keep = 0.3, same = 56, any = 16, drop = set([[d17_106 d17_108 d17_109 d17_110 d17_111 d17_113 d17_114 d17_115
    d17_116 d17_117 d17_118 d17_119 d17_120 d17_121 d17_122 d17_123]]) },
  ["plus:ds_rift"] = { keep = 0.4, same = 60, any = 16 },
  ["plus:e11_deep"] = { keep = 0.45, same = 54, any = 14 },
  ["plus:e11_stair"] = { keep = 0.45, same = 54, any = 14 },
  ["plus:e11_archive"] = { keep = 0.45, same = 54, any = 14 },
  ["plus:sq56_wash"] = { keep = 0.45, same = 56, any = 14 },
  ["plus:bw_yard"] = { keep = 0.45, same = 50, any = 14 },
  -- the forests: over = the share of the hung leaves that stays (Agate's own wood is open overhead along its paths)
  ["plus:e10_valley"] = { keep = 0.5, same = 44, any = 12, over = 0.45 },
  ["plus:lq15_grove"] = { keep = 0.5, same = 44, any = 12, over = 0.42 },
  ["plus:lq15_heart"] = { keep = 0.55, same = 44, any = 12, over = 0.58 },
  ["plus:bv_basin"] = { keep = 0.5, same = 44, any = 12 },
  -- the ORRE LEAGUE's halls (user on the lobby: "pretty cluttered without a clear path ... remove some stuff"): the runner
  -- is open from door to door - no fountain on it, no palms with their fronds over it, no shop cases in a marble hall. The
  -- champion's ring keeps its fountain (its landmark, "look" names it), four palms less
  ["plus:league_hall1"] = { keep = 1, same = 0, any = 0, drop = set("h1_fount h1_case1 h1_case2 h1_case3 h1_case4"),
    move = { h1_plant3 = { -44, -152 }, h1_plant4 = { 44, -152 }, h1_plant5 = { 46, 60 }, h1_plant6 = { -46, -60 } } }, -- (off the runner: pairs with plant1 / 2, and by the far door)
  ["plus:league_hall2"] = { keep = 1, same = 0, any = 0, drop = set("h2_fount h2_palm7 h2_palm8") },
  ["plus:league_hall3"] = { keep = 1, same = 0, any = 0, drop = set("h3_fount h3_palm7 h3_palm8") },
  ["plus:league_hall4"] = { keep = 1, same = 0, any = 0, drop = set("h4_fount h4_palm7 h4_palm8") },
  ["plus:league_champ"] = { keep = 1, same = 0, any = 0, drop = set("ch_palm7 ch_palm8 ch_palm9 ch_palm10") },
}

local function d2(a, b) return (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 end
-- distance from a point to a polyline { {x, z}, ... }
function M.toLine(x, z, pts)
  local best = 1e18
  for i = 1, #pts - 1 do
    local ax, az, bx, bz = pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]
    local dx, dz = bx - ax, bz - az
    local l = dx * dx + dz * dz
    local t = l > 0 and math.max(0, math.min(1, ((x - ax) * dx + (z - az) * dz) / l)) or 0
    best = math.min(best, (x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2)
  end
  return math.sqrt(best)
end

-- pure: which props of a room go; returns the kept list, how many went, how much filler there was
function M.thin(rec, rule)
  local fill, anchors, marks, out = {}, {}, {}, {}
  local function mark(t) for _, e in ipairs(type(t) == "table" and t or {}) do if type(e) == "table" and e.x and e.z then marks[#marks + 1] = e end end end
  mark(rec.triggers); mark(rec.finds); mark(rec.obstacles); mark(rec.doors); mark(rec.trainers)
  for i, p in ipairs(rec.props or {}) do
    local plant, rock = M.PLANT[p.piece], M.ROCK[p.piece] or (rule.also and rule.also[p.piece])
    local free = (plant or rock) and p.x and p.z and p.when == nil and p.talk == nil and p.look == nil
    if free and rock then for _, m in ipairs(marks) do if d2(p, m) < M.NEAR * M.NEAR then free = false; break end end end
    if free then fill[#fill + 1] = { p = p, i = i } elseif p.x and p.z then anchors[#anchors + 1] = p end
  end
  for _, n in ipairs(rec.npcs or {}) do if n.x and n.z then anchors[#anchors + 1] = n end end
  for _, m in ipairs(rec.obstacles or {}) do if type(m) == "table" and m.x and m.z then anchors[#anchors + 1] = m end end
  for _, e in ipairs(fill) do
    e.d = 1e9
    for _, a in ipairs(anchors) do e.d = math.min(e.d, d2(e.p, a)) end
  end
  table.sort(fill, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.i < b.i end)
  local P = rec.ground and rec.ground.polish
  local trails = type(P) == "table" and type(P.trails) == "table" and P.trails or {}
  local kept, gone, cap = {}, {}, math.floor(#fill * rule.keep + 0.5)
  for _, e in ipairs(fill) do
    local ok = #kept < cap
    if ok then for _, t in ipairs(trails) do if type(t.pts) == "table" and M.toLine(e.p.x, e.p.z, t.pts) < (t.w or 20) / 2 + 5 then ok = false; break end end end
    if ok then
      for _, k in ipairs(kept) do
        local q = d2(e.p, k.p)
        if q < rule.any * rule.any or (k.p.piece == e.p.piece and q < rule.same * rule.same) then ok = false; break end
      end
    end
    if ok then kept[#kept + 1] = e else gone[e.p] = true end
  end
  if rule.over then                                      -- the leaves hung over the forest: off the trails and the ways in first
    local over = {}
    for i, p in ipairs(rec.props or {}) do
      if M.OVER[p.piece] and p.solid == false and p.x and p.z and p.when == nil then
        local d = 1e9
        for _, t in ipairs(trails) do if type(t.pts) == "table" then d = math.min(d, M.toLine(p.x, p.z, t.pts)) end end
        for _, e in ipairs(rec.entries or {}) do d = math.min(d, math.sqrt((p.x - e[1]) ^ 2 + (p.z - e[3]) ^ 2)) end
        for _, m in ipairs(marks) do d = math.min(d, math.sqrt(d2(p, m))) end
        over[#over + 1] = { p = p, i = i, d = d }
      end
    end
    table.sort(over, function(a, b) if a.d ~= b.d then return a.d > b.d end return a.i < b.i end)
    for i = math.floor(#over * rule.over + 0.5) + 1, #over do gone[over[i].p] = true end
  end
  local n = 0
  for _, p in ipairs(rec.props or {}) do
    local mv = rule.move and rule.move[p.id]
    if mv then p.x, p.z = mv[1], mv[2] end
    if gone[p] or (rule.drop and rule.drop[p.id]) then n = n + 1 else out[#out + 1] = p end
  end
  return out, n, #fill
end

-- content load (polish/PolishEdge.apply, after every patch that adds props)
function M.apply(rec)
  local rule = M.ON and rec and rec.id and M.ROOMS[rec.id]
  if not rule or rec._thin1 or type(rec.props) ~= "table" then return false end
  rec._thin1 = true
  local out, n = M.thin(rec, rule)
  rec.props = out
  M.stats.rooms, M.stats.dropped = M.stats.rooms + 1, M.stats.dropped + n
  return true, n
end

return M
