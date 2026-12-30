-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap6 (CPLUS-MAPS-6, 2026-12-29; user: "double check each map looks well fitting its theme ... polish add detail" / "without being
-- too cluttered" / "as optimized as possible"): what RoomLook5's table cannot do (it only takes away and swaps): a few pieces ADDED
-- where a way in was bare. Run after polish/RoomLook5, once a room, when the content loads:
--   add   = { { piece, x, z, scale }, ... }   soft pieces of our own (never solid, all facing one way: render/Batch1 draws them at once)
--   boxes = { { x0, y0, z0, x1, y1, z1, surface, tint = { r, g, b } }, ... }   shapes in a surface the room shows already (no draw more)
--   piece = { [id] = piece }                  a sign / prop whose piece did not fit the place
--   drop  = { [id] = true }                   what pays for it
-- Nothing here closes a way, moves a door, a person or a trigger. M.ON = false: as before.

local M = {}
M.ON = true
M.stats = { rooms = 0, added = 0 }

-- the far country under the Highmesa overlook: fields, a wood and a river on the one flat plain (its own floor picture, tinted)
local function country()
  local out, seed = {}, 7
  local function rnd(a, b) seed = (seed * 16807) % 2147483647; return a + (b - a) * seed / 2147483647 end
  local TINT = { { 176, 186, 118 }, { 128, 152, 104 }, { 196, 184, 122 }, { 104, 132, 92 }, { 150, 172, 112 }, { 86, 112, 84 } }
  for i = 0, 5 do for j = 0, 4 do
    local x, z = -1560 + i * 540 + rnd(-60, 60), -1560 + j * 440 + rnd(-50, 50)
    if not (math.abs(x + 170) < 420 and z > -420) then -- (not under the overlook itself)
      out[#out + 1] = { x, -203, z, x + rnd(260, 420), -199.2 + (i + j) * 0.05, z + rnd(200, 320), "floor", tint = TINT[(i * 2 + j) % #TINT + 1] }
    end
  end end
  for k = 0, 5 do out[#out + 1] = { -1700 + k * 560, -203, -640 + (k % 3) * 46, -1700 + (k + 1) * 560 + 20, -198.6, -590 + (k % 3) * 46, "floor", tint = { 116, 150, 176 } } end -- the river
  return out
end

M.ROOMS = {
  -- the mouth of the Dry Gully: brush and broken stone at the foot of its walls (the lane up the middle stays bare)
  ["plus:bw_yard"] = { same = { ["original3.dry_grass"] = 1 }, add = { { "offroad1.rock_scatter", 46, 252, 1 }, { "offroad1.rock_scatter", -56, 262, 1 } } },
  -- a straight brown wall 56 u high down the side of the dunes: a low rock lip now, and the sand goes on beyond it
  ["plus:aerie_ruins"] = { wallH = 14, rim = { 206, 180, 142 } }, ["plus:salv_camp"] = { wallH = 14, rim = { 210, 184, 146 } },
  -- (OceanField took the rock below its rim for a tall face and pulled the eye in to half its distance: only the eye's own place counts)
  ["plus:salv_climb"] = { eyeOnly = true },
  ["plus:e10_ridge"] = { same = { ["original3.dry_grass"] = 1 }, add = { { "offroad1.rock_scatter", -48, 30, 1 } } },
  ["plus:i5_vista"] = { boxes = country() },
  ["plus:lq13_dome"] = { piece = { dome_plaque = "labkit.lab_sign" } }, -- (a carved village signboard stood in the observatory)
  -- the way out leads UP there: its strip drew as steps going down into the dark (hm/HmDress `south.up`)
  ["plus:i4_stair"] = { up = true }, ["plus:i4_roots"] = { up = true }, ["plus:e9_well"] = { up = true },
  -- the mine's west passage ended in black beside the freight stair: the rock goes on
  ["plus:lq12_upper"] = { boxes = { { -520, -10, -320, -205, 62, 262, "wall", tint = { 96, 74, 64 } } } },
}

function M.apply(rec)
  if not M.ON or type(rec) ~= "table" or rec._look6 then return false end
  local L = M.ROOMS[rec.id]
  rec._look6 = true
  if not L then return false end
  local okC, C = pcall(require, "src.colosseum.plus.assets.Catalog")
  rec.props = rec.props or {}
  if L.drop then
    local keep = {}
    for _, p in ipairs(rec.props) do if not L.drop[p.id] then keep[#keep + 1] = p end end
    rec.props = keep
  end
  if L.piece and okC then for _, l in ipairs({ rec.props, rec.obstacles or {} }) do for _, p in ipairs(l) do
    local to = L.piece[p.id]
    if to and C.get(to) then p.piece = to end
  end end end
  for i, a in ipairs(L.add or {}) do
    if okC and C.get(a[1]) then
      rec.props[#rec.props + 1] = { id = "m6_" .. i, piece = a[1], x = a[2], y = a[5] or 0, z = a[3], f = 0, scale = a[4], solid = false, seat = a[5] and false or nil }
      M.stats.added = M.stats.added + 1
    end
  end
  if L.same then for _, p in ipairs(rec.props) do local sc = L.same[p.piece]; if sc and p.solid == false and p.when == nil then p.f, p.scale = 0, sc end end end -- (grass tufts of one facing: one draw)
  if L.eyeOnly and type(rec.ocean) == "table" then rec.ocean.eyeOnly = true end
  local g = rec.ground
  if L.wallH and type(g) == "table" then
    g.wallH = L.wallH
    local e = g.polish and g.polish.edge
    if type(e) == "table" then e.rimS, e.rimTint = "floor", L.rim end
    if g.polish and g.polish.faces then g.polish.faces = false end -- (no rock skin on a 14 u lip: squeezed that low it lay on itself, tests/colosseum_zfight1; the loose stones at its foot stay)
  end
  if L.up and type(g) == "table" and type(g.south) == "table" then g.south.up = true end
  if L.boxes and type(g) == "table" then
    g.polish = g.polish or {}
    g.polish.hall = g.polish.hall or {}
    local B = g.polish.hall.boxes or {}
    g.polish.hall.boxes = B
    for _, b in ipairs(L.boxes) do B[#B + 1] = b end
  end
  M.stats.rooms = M.stats.rooms + 1
  return true
end

return M
