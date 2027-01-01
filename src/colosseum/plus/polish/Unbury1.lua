-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- UNBURY1 (user 2026-12-30, the trail to DACE's camp: "there bushes inside walls, assets inside walls"). Rooms were laid out
-- first and their rock was cut round the walk later (legends/LegendShape, polish/PolishSculpt, the town fits): loose dressing
-- stayed where it stood, inside the rock (520 pieces in 84 rooms, kit cutanim5 audit bury; about half of those are cliff
-- faces, wall fittings and far scenery that belong there). Once per room, when its things are first asked for: a LOOSE piece
-- (boulder, bush, crate, drum, bone ...) with solid rock at its middle and on all four sides goes to the nearest open floor
-- at the rock's foot, clear of people, doors, triggers and finds - or is left out when none is near. Never touched: anything
-- a script, a quest, a condition or an animation names, wall fittings, cliffs, far scenery.
-- No game data here.

local M = {}
M.ON = os.getenv("UNBURY1") ~= "0"
M.REACH = 56      -- u: how far a piece may be moved
M.CLEAR = 22      -- u from a person, a door, a trigger, a find, an obstacle
M.stats = { rooms = 0, moved = 0, dropped = 0 }
-- what is loose: the piece's own name (after the theme's dot)
M.LOOSE = { "^boulder", "^stone_[abc]$", "^rock_cluster", "^rock_shards", "^rock_trio", "^rock_pair_low", "^rock_flat", "^rock_blocks", "^rock_scatter",
  "^rock_moss", "^dry_grass", "^desert_shrub", "shrub", "^bush", "^fern", "^sprout", "^prickly", "^cactus", "^bones", "^barrel", "^crate", "^drum", "^wagon",
  "^metal_crate", "^metal_box", "^lab_crate", "^scrap", "^workbench", "^stone_bench", "^produce", "^camp_tent", "^basalt_rock", "^hay_bales", "^trough",
  "^rust_block", "^cipher_truck", "^fallen_log", "^hoodoo", "^mushroom_rock", "^rock_stack", "^rock_ledge", "^palm" }
M.BIG = { cipher_truck = 26, camp_tent = 18, wagon = 16, hoodoo_pair = 16, rock_ledge = 16, hay_bales = 12 }

function M.loose(e)
  if type(e) ~= "table" or type(e.piece) ~= "string" or not (e.x and e.z) then return false end
  if e.when or e.script or e.talk or e.anim or e.sandDrift or e.keep or e.pocket or (e.y or 0) > 30 or (e.scale or 1) > 2.6 then return false end
  local n = e.piece:match("%.(.+)$") or e.piece
  for _, p in ipairs(M.LOOSE) do if n:find(p) then return true, M.BIG[n] or 7 end end
  return false
end

-- pure: solid(x, z) -> is there rock; keep = { { x, z } } spots to stay clear of -> x, z | nil
function M.spot(solid, x, z, r, keep)
  for d = 8, M.REACH, 6 do
    local n = math.max(8, math.floor(d / 3))
    for k = 0, n - 1 do
      local a = k * 2 * math.pi / n
      local px, pz = x + math.sin(a) * d, z + math.cos(a) * d
      local ok = not solid(px, pz)
      for q = 0, 3 do local b = q * math.pi / 2; ok = ok and not solid(px + math.sin(b) * r * 0.7, pz + math.cos(b) * r * 0.7) end
      if ok then
        for _, c in ipairs(keep or {}) do if (c[1] - px) ^ 2 + (c[2] - pz) ^ 2 < (M.CLEAR + r) ^ 2 then ok = false; break end end
        -- (at the rock's foot, not out in the walk)
        if ok then local near = false; for q = 0, 7 do local b = q * math.pi / 4; if solid(px + math.sin(b) * (r + 12), pz + math.cos(b) * (r + 12)) then near = true; break end end; ok = near end
      end
      if ok then return px, pz end
    end
  end
  return nil
end

-- props = the room's list (its own record's, or an overlay's); def = the room; -> the list without what stayed buried
function M.fix(def, props)
  local g = def and def.ground
  if not (M.ON and type(g) == "table" and g.x0 and props) or (g.kind or "hall") == "hall" then return props end -- (halls: crates and benches there are part of the walls' own boxes)
  local CG = require("src.colosseum.plus.polish.PolishCamGuard")
  local function solidAt(y) return function(x, z) return CG.solidAt(g, x, y, z, 0) and true or false end end
  local keep
  local out, moved, dropped = {}, 0, 0
  for _, e in ipairs(props) do
    local is, r = M.loose(e)
    local gone = false
    if is then
      local solid = solidAt((e.y or 0) + 6)
      if solid(e.x, e.z) and solid(e.x + 7, e.z) and solid(e.x - 7, e.z) and solid(e.x, e.z + 7) and solid(e.x, e.z - 7) then
        if not keep then
          keep = {}
          for _, k in ipairs({ "npcs", "doors", "triggers", "finds", "obstacles" }) do for _, o in ipairs(def[k] or {}) do if o.x and o.z then keep[#keep + 1] = { o.x, o.z } end end end
          for _, en in ipairs(def.entries or {}) do keep[#keep + 1] = { en[1], en[3] } end
        end
        local px, pz = M.spot(solid, e.x, e.z, r, keep)
        if px and (e.y or 0) == 0 then e.x, e.z = px, pz; keep[#keep + 1] = { px, pz }; moved = moved + 1
        else gone = true; dropped = dropped + 1 end
      end
    end
    if not gone then out[#out + 1] = e end
  end
  if moved + dropped > 0 then
    M.stats.rooms, M.stats.moved, M.stats.dropped = M.stats.rooms + 1, M.stats.moved + moved, M.stats.dropped + dropped
    pcall(function() require("src.core.Logger").info("colosseum+ unbury1: %s: %d pieces out of the rock, %d left out", tostring(def.id), moved, dropped) end)
  end
  return out
end

-- once per room record
function M.room(def)
  if type(def) ~= "table" or rawget(def, "_unbury1") then return end
  rawset(def, "_unbury1", true)
  if def.props then def.props = M.fix(def, def.props) end
end

return M
