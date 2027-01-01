-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ matchin1 (user 2026-12-31: "Check for other buildings that have mismatched indoors rooms compared to the exterior
-- or that don't match their themes"): a building's INSIDE wears the wall, trim, band and floor of its own OUTSIDE.
-- Runs once at content load after assets/Dress: every record's `buildings` with an `interior.room` whose town style is in
-- M.STYLES gets that room's ground.dress built from the exterior kit's surfaces (assets/catalog/bk_<style>.lua, by reference).
-- PHENAC, PYRITE, AGATE and the north keep their own rooms: those were made for each other.

local M = {}
M.OFF = false
-- per town style: how the outside's surfaces are used indoors (tiles are smaller: the wall is seen from close up)
M.STYLES = {
  under = { wall = "wall", floor = "floor", trim = "wall", band = "wall", wt = 30, ft = 26 },
  coast = { wall = "wall", floor = "floor", trim = "trim", band = "band", wt = 24, ft = 18 },
  outskirt = { wall = "wall", floor = "floor", trim = "trim", band = "band", wt = 30, ft = 36 },
  gateon = { wall = "wall", floor = "floor", trim = "trim", band = "band", wt = 34, ft = 18 },
  realgam = { wall = "wall", floor = "floor", trim = "trim", band = "band", wt = 38, ft = 30 },
  snagem = { floor = "floor", ft = 30 }, -- (its outside sheets have holes cut in them: the solid rusty plates stay on the walls)
}
-- im1 (user 2026-12-31: "check for other buildings that have mismatched indoors rooms compared to the exterior"): story halls whose
-- outside is a building of its own (their records name no interior): the style the outside wears, or the surfaces themselves
local LAB = function(px, tile, h) return { room = "D1_labo_B1", mat = 17, px = px, tile = tile, h = h } end
M.ROOMS = {
  ["plus:rustgate_rest"] = { like = "plus:rustgate_mart" }, -- MINERS' REST: orange scrap plates outside, white PHENAC plaster inside: the town's own rooms are its measure
  ["plus:lq14_lobby"] = { style = "under", floor = false },       -- the OPERATIONS BUILDING: the Under's grey patched plates outside, white laboratory panels inside
  ["plus:bt_lobby"] = { style = "realgam", floor = false }, -- the BATTLE HALL: a white hall outside, tan sandstone inside (its polished floor stays)
  ["plus:aerie2_lab_hall"] = { floor = LAB({ 896, 256, 128, 128 }, 40), wall = LAB({ 0, 0, 128, 256 }, 34), band = LAB({ 768, 640, 256, 64 }, 60, 6), trim = LAB({ 768, 640, 256, 64 }, 60), plate = LAB({ 768, 256, 128, 128 }, 40) }, -- RIMEWATCH: a white station outside, a green cellar inside
}
M.stats = { rooms = 0, skipped = 0 }

local function copy(t) if type(t) ~= "table" then return t end; local o = {}; for k, v in pairs(t) do o[k] = copy(v) end; return o end

-- pure: the indoor dress for a style's surfaces
function M.dressOf(surfaces, how, old)
  local function take(k, tile, h) local s = how[k] and surfaces[how[k]]; if type(s) ~= "table" then return old and copy(old[k]) or nil end; s = copy(s); s.tile = tile or s.tile; s.h = h; return s end
  local d = copy(old or {})
  d.wall, d.floor = take("wall", how.wt), take("floor", how.ft)
  d.trim, d.band = take("trim"), take("band", nil, 7)
  d.plate = d.plate and copy(d.floor) or d.plate
  return d
end

local function surfacesOf(style)
  local ok, B = pcall(require, "src.colosseum.plus.assets.Buildings")
  local st = ok and B.style and B.style(style)
  return type(st) == "table" and (type(st.style) == "table" and st.style.surfaces or st.surfaces) or nil
end

function M.apply(c)
  M.stats = { rooms = 0, skipped = 0, list = {} }
  if M.OFF then return M.stats end
  local function each(rec)
    for _, b in ipairs(type(rec) == "table" and type(rec.buildings) == "table" and rec.buildings or {}) do
      local how = M.STYLES[b.style or ""]
      local room = b.interior and c.rooms[b.interior.room or ""]
      local g = room and room.ground
      if how and type(g) == "table" and not g.drawn and not room.round and not room._matchIn then
        local s = surfacesOf(b.style)
        if s then
          g.dress = M.dressOf(s, how, g.dress); room._matchIn = b.style
          M.stats.rooms = M.stats.rooms + 1; M.stats.list[#M.stats.list + 1] = b.interior.room
        else M.stats.skipped = M.stats.skipped + 1 end
      end
    end
  end
  for _, r in pairs(c.rooms or {}) do each(r) end
  for _, o in pairs(c.overlays or {}) do if type(o) == "table" then each(o); for _, x in ipairs(o) do each(x) end end end
  for id, how in pairs(M.ROOMS) do
    local room = c.rooms and c.rooms[id]; local g = room and room.ground
    if type(g) == "table" and type(g.dress) == "table" and not room._matchIn then
      local st = type(how) == "string" and how or how.style; local s = st and surfacesOf(st); local old = g.dress
      local like = type(how) == "table" and how.like and c.rooms[how.like]; like = like and like.ground and like.ground.dress
      if like then g.dress = copy(like); room._matchIn = how.like; M.stats.rooms = M.stats.rooms + 1; M.stats.list[#M.stats.list + 1] = id
      elseif s or not st then
        g.dress = s and M.dressOf(s, M.STYLES[st], old) or copy(how); room._matchIn = st or "own"
        if s and type(how) == "table" and how.floor == false then g.dress.floor, g.dress.plate = copy(old.floor), copy(old.plate) end
        M.stats.rooms = M.stats.rooms + 1; M.stats.list[#M.stats.list + 1] = id
      else M.stats.skipped = M.stats.skipped + 1 end
    end
  end
  return M.stats
end

return M
