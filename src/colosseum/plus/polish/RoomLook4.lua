-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap4 (CPLUS-MAPS-4, 2026-12-29; user: "double check each map looks well fitting its theme with the right look, models,
-- etc in them" / "pathways arent too narrow" / "as optimized as possible"): the third table of room looks, run after
-- polish/RoomLook2 and 3 (once a room, when the content loads):
--   rails = { x0, z0, z1 }     a mine drift's own track down its way in: a plank bed and two rails, flat, part of the floor
--   put   = { { piece, x, z, f?, scale?, solid? }, ... }    ids cm4_1, cm4_2 ...
--   move  = { [prop / person id] = { x, z, f?, piece? } }, drop = ids, swap = { [piece] = { our own piece of the same use, scale } }
--   cam   = { dist, pitch }
--   pillars = the surface of the hall's wall pillars
-- Nothing here closes a way, moves a door or a trigger. M.ON = false: as before.

local M = {}
M.ON = true
M.stats = { rooms = 0, put = 0, moved = 0, dropped = 0, walls = 0 }

local function set(s) local t = {}; for w in s:gmatch("%S+") do t[w] = true end; return t end
local PLANK = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 10 } -- (cut from the same Pyrite picture as the drift's rock and earth: no picture more, no draw more)
local RAIL = { room = "M2_out", mat = 7, px = { 912, 562, 110, 80 }, tile = 24 }
local CRATES = { ["cipher_lab.metal_crates"] = { "labkit.lab_crate", 1.4 } } -- ten draws -> one

M.ROOMS = {
  -- THE BRIGHTVEIN's drifts: the way in was bare floor between two rock walls: the mine's track runs down it, with what
  -- each level moves standing on it
  ["plus:i9_drifts"] = { rails = { -34, 290, 150 }, move = { cm3_1 = { -24, 204, 0 }, dr_lan1 = { 32, 246 } }, drop = set("dr_rocks1 dr_rocks2") }, -- (the lantern off the track)
  ["plus:i9_press"] = { rails = { -34, 290, 150 }, swap = CRATES, move = { cm3_1 = { -24, 204, 0, "brightvein.ore_cart" } } },
  ["plus:i9_cradles"] = { rails = { -34, 290, 150 }, swap = CRATES, move = { cm3_1 = { -24, 206, 0 } }, drop = set("cr_post") },
  ["plus:i9_heart"] = { rails = { -34, 290, 176 }, move = { cm3_1 = { -24, 212, 0, "brightvein.ore_cart" } }, drop = set("ht_cart2") },
  -- WAYS OPENED (walkway audit with the true boxes, kit out/ab1): what stood in the middle of a walk or on an arrival stands
  -- beside it; the League's water hall loses the eight pieces that left 16 u round its pool
  ["plus:annex_dock"] = { move = { s11_ad_u1 = { -17, -121 }, s11_ad_u2 = { 17, -121 }, s11_ad_u5 = { -36, 92 }, s11_ad_u6 = { 36, 92 },
    s11_ad_b1 = { -58, -10 }, s11_ad_b2 = { 58, -10 }, post_1 = { -52, 40 }, post_2 = { 52, 40 } }, drop = set("s11_ad_u3 s11_ad_u4") },
  ["plus:annex_slides"] = { move = { s11_as_u1 = { -17, 196 }, s11_as_u2 = { 17, 196 } } }, -- (a lamp either side of the way in: polish12 wants them within 18 u)
  ["plus:bw_nursery"] = { move = { bw_n_pod_e = { 118, -92 } }, drop = set("bw_n_pod_e2") },
  ["plus:league_m1"] = { drop = set("m1_barn1 m1_barn2 m1_barn3 m1_barn4 m1_bol3 m1_bol4 m1_palm7 m1_palm8") },
  ["plus:league_m2"] = { drop = set("m2_boulder1 m2_cactus1") }, -- (their twins on the other side went in RoomLook3.CLEAR)
  ["plus:lq09_mesa"] = { drop = set("apron_crates") }, -- (1 u from an arrival)
  ["plus:lq15_heart"] = { drop = set("h_post2") }, ["plus:salv_narrows"] = { drop = set("na_rock2") }, ["plus:vr_sunken"] = { drop = set("vs_coral1") },
  ["plus:cinderstep"] = { drop = set("t0_bench") },
  ["plus:e4_rim"] = { move = { e4_odell = { 108, 154 } } }, -- (he stood 6 u from where Wes arrives; by his tent now, clear of the boulders)
  -- THE DROWNED SEAM: the cart that bars the siding is dug into its own spoil: the way that is shut is seen to be shut (its
  -- box is assets/TrueColl KEEP's, x 101 - 123, z -148 - -108; the heaps are look only)
  ["plus:i9_seam"] = { put = { { "jump1.spoil", 112, -140, 40, nil, false }, { "jump1.spoil", 112, -116, 200, nil, false } } },
  -- THE LEAGUE: the "black arch" beside the windows is the floor's round emblem (black ring, red eye) wound up the wall's
  -- pillars: the pillars are the wall's own carved marble now, the emblem stays on the floor
  ["plus:league_champ"] = { pillars = "wall" }, ["plus:league_m3"] = { pillars = "wall" }, ["plus:league_fame"] = { pillars = "wall" },
}

local function props(rec, L)
  local okC, C = pcall(require, "src.colosseum.plus.assets.Catalog")
  rec.props = rec.props or {}
  if L.drop then
    local keep = {}
    for _, p in ipairs(rec.props) do if L.drop[p.id] then M.stats.dropped = M.stats.dropped + 1 else keep[#keep + 1] = p end end
    rec.props = keep
  end
  for _, list in ipairs({ rec.props, rec.npcs or {} }) do
    for _, p in ipairs(list) do
      local m = L.move and L.move[p.id]
      if m then p.x, p.z = m[1], m[2]; if m[3] then p.f = m[3] end; if m[4] and okC and C.get(m[4]) then p.piece, p.scale = m[4], nil end; M.stats.moved = M.stats.moved + 1 end
      local s = L.swap and p.piece and L.swap[p.piece]
      if s and okC and C.get(s[1]) then p.piece, p.scale = s[1], s[2] end
    end
  end
  for i, p in ipairs(L.put or {}) do
    if okC and C.get(p[1]) then
      rec.props[#rec.props + 1] = { id = "cm4_" .. i, piece = p[1], x = p[2], y = 0, z = p[3], f = p[4] or 0, scale = p[5], solid = p[6] }
      M.stats.put = M.stats.put + 1
    end
  end
end

local function rails(rec, R)
  local g = rec.ground
  g.polish = g.polish or {}
  if type(g.polish.hall) ~= "table" then g.polish.hall = {} end
  local H = g.polish.hall
  H.surfaces = H.surfaces or {}
  H.surfaces.wood = H.surfaces.wood or PLANK
  H.surfaces.rail = H.surfaces.rail or RAIL
  H.floor = H.floor or {}
  H.floor.inlays, H.floor.grates = H.floor.inlays or {}, H.floor.grates or {}
  local x, z1, z0 = R[1], R[2], R[3]
  table.insert(H.floor.inlays, { x, z0, x + 20, z1, s = "wood", tint = { 176, 118, 78 } })
  table.insert(H.floor.grates, { x + 4, z0, x + 6, z1, s = "wood", tint = { 220, 205, 195 } }) -- (one surface for bed and rails: one draw)
  table.insert(H.floor.grates, { x + 14, z0, x + 16, z1, s = "wood", tint = { 170, 150, 140 } })
end

function M.apply(rec)
  if not M.ON or type(rec) ~= "table" or rec._look4 then return false end
  local L = M.ROOMS[rec.id]
  rec._look4 = true
  if not L then return false end
  props(rec, L)
  if L.rails and type(rec.ground) == "table" then rails(rec, L.rails) end
  local pil = L.pillars and ((rec.ground or {}).polish or {}).hall
  if pil and pil.pilasters then pil.pilasters.s = L.pillars; M.stats.walls = M.stats.walls + 1 end
  if L.cam then rec.look = rec.look or {}; rec.look.cam = { dist = L.cam[1], pitch = L.cam[2] } end
  M.stats.rooms = M.stats.rooms + 1
  return true
end

return M
