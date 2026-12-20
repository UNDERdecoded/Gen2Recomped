-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 3: E4 THE DRY SEASON joined to the LOADED content (COLOSSEUM_PLUS.md 3.5 E4, 9 #13, 26).
-- Applied once per content load from postgame/CellKit.apply (one "-- postgame3" line there; no shared file edited):
--   * the SUNSCAR CALDERA's rooms (`plus:e4_*`): their organic shapes (plus/lava/LavaShape, as LavaLink does for LQ04's
--     rooms) before anything draws them;
--   * CINDERSTEP's TOP TIER (plus:cinderstep, COLOSSEUM+ r12's room - its file is not edited): the EMBER STATION's
--     SURVEY TRAIL - a framed trail mouth on T3's north edge (gate posts, the station's sign, lanterns, a rope barrier
--     tagged by KESSIT DRILLING until E4's wells are read), the door up to the RIM TRAIL (open with `e4.wells`) and its
--     way-back entry (legends/LegendEntries, key "postgame3:e4_trail");
--   * the INNER VOLCANO (plus:cinder_core): E4's last beat - walking up to GEOLOGIST HALE once the drain head is shut
--     (`e4.drained`) runs `e4.hale` (E4 DONE; HALE's own talk then offers LQ04's key quest lq04k, GROUDON r1).
-- Pure Lua (the tests run it on the loaded content).

local M = {}
M.CINDER = "plus:cinderstep"
M.CORE = "plus:cinder_core"
M.RIM = "plus:e4_rim"
M.KEY = "postgame3:e4_trail"
M.MOUTH = { x = 40, y = 72, z = -474 }      -- the trail mouth on T3's north edge (between the shrine and the viewpoint)
M.OUT = { 40, 72, -446, 0 }                   -- back down: just inside the mouth, facing the camera
M.stats = { applied = 0, shaped = 0 }
M.ASH = { floor = { 58, 48, 44 }, wall = { 66, 54, 48 }, wall2 = { 50, 42, 38 }, y0 = -6, margin = 220, h = 110 }

local function find(list, id) for i, e in ipairs(list or {}) do if e.id == id then return i, e end end return nil end
local function add(room, list, e)
  room[list] = room[list] or {}
  if not find(room[list], e.id) then room[list][#room[list] + 1] = e end
end

-- postgame4: an ORGANIC SHORE (coordinator: "the lava pools and the crust are hard rectangles with stair-step corners").
-- LavaShape's lakes are 6 u cells, so every lava edge is a staircase. Along each lava cell that touches free floor (and
-- round the crust lobes / the island, which are "open" cells), low half-sunk rocks of varied size sit ON the stepped edge,
-- with small scree on the floor side: the outline reads as a rough, rounded bank. Drawn only (TownTerrain lumps); the
-- collision stays the cells'. Deterministic (a hash per cell). Returns the count.
local function hash(i, j, s) local n = math.sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - math.floor(n) end
function M.shore(room, opts)
  local G = room and room._lavaGrid
  local g = room and room.ground
  if not (G and g and g.terrain) or room._e4shore then return 0 end
  room._e4shore = true
  opts = opts or {}
  local cells = G.cells
  local function at(i, j) local r = cells[j]; if not r then return "out" end; return r[i] end
  local function free(i, j) local v = at(i, j); return v == nil or v == false end
  g.terrain.lumps = g.terrain.lumps or {}
  local n, cap = 0, opts.cap or 320
  for j = 0, G.nz - 1 do
    for i = 0, G.nx - 1 do
      if at(i, j) == "lava" and n < cap then
        local edge = free(i + 1, j) or free(i - 1, j) or free(i, j + 1) or free(i, j - 1)
        if edge and hash(i, j, 41) < (opts.p or 0.55) then
          local x = G.x0 + (i + 0.5) * G.C + (hash(i, j, 42) - 0.5) * G.C
          local z = G.z0 + (j + 0.5) * G.C + (hash(i, j, 43) - 0.5) * G.C
          g.terrain.lumps[#g.terrain.lumps + 1] = { x = x, y = -5, z = z, r = 4 + hash(i, j, 44) * 6, h = 5 + hash(i, j, 45) * 5 }
          n = n + 1
        end
      elseif free(i, j) and n < cap then
        local near = at(i + 1, j) == "lava" or at(i - 1, j) == "lava" or at(i, j + 1) == "lava" or at(i, j - 1) == "lava"
        if near and hash(i, j, 46) < (opts.q or 0.18) then
          local x = G.x0 + (i + 0.5) * G.C + (hash(i, j, 47) - 0.5) * G.C
          local z = G.z0 + (j + 0.5) * G.C + (hash(i, j, 48) - 0.5) * G.C
          g.terrain.lumps[#g.terrain.lumps + 1] = { x = x, z = z, r = 2.5 + hash(i, j, 49) * 3, h = 1.2 + hash(i, j, 50) * 2.2 }
          n = n + 1
        end
      end
    end
  end
  M.stats.shore = (M.stats.shore or 0) + n
  return n
end

function M.apply(c)
  local rooms = c and c.rooms
  if type(rooms) ~= "table" then return false, "no rooms" end
  -- the caldera rooms' backdrop (prologue/P1Backdrop `backdrop`): an "ash" kind next to its "dark" / "canyon" - grey-brown
  -- volcanic ground round the room and a low ring of darker rock (vertex colours only; registered, the module not edited)
  local okB, BD = pcall(require, "src.colosseum.plus.prologue.P1Backdrop")
  if okB and type(BD.KINDS) == "table" and not BD.KINDS.ash then BD.KINDS.ash = M.ASH end
  -- the caldera's rooms: their organic shapes first
  for id, room in pairs(rooms) do
    if tostring(id):find("^plus:e4_") and room.shape and not room._lavaShape then
      local ok = pcall(require("src.colosseum.plus.lava.LavaShape").apply, room)
      if ok then M.stats.shaped = M.stats.shaped + 1; if room.shore ~= false then M.shore(room, room.shore) end end
    end
  end
  -- CINDERSTEP's trail mouth
  local town = rooms[M.CINDER]
  local entry
  if town then
    if town._e4trail then entry = town._e4trail else
      local okE, LE = pcall(require, "src.colosseum.plus.legends.LegendEntries")
      if okE then entry = LE.add(town, M.CINDER, M.KEY, M.OUT) else town.entries = town.entries or {}; town.entries[#town.entries + 1] = M.OUT; entry = #town.entries end
      town._e4trail = entry
    end
    local X, Y, Z = M.MOUTH.x, M.MOUTH.y, M.MOUTH.z
    local OPEN = { flag = "e4.wells" }
    local SHUT = { flag = "e4.wells", is = false }
    add(town, "doors", { id = "e4_trail", x = X, y = Y, z = Z, r = 10, to = { room = M.RIM, entry = 1 }, when = OPEN, _e4 = true })
    add(town, "triggers", { id = "e4_trail_closed", x = X, y = Y, z = Z + 16, w = 30, d = 8, script = "e4.trail_closed", when = SHUT, uxHint = false })
    add(town, "obstacles", { id = "e4_trail_sign", kind = "sign", x = X + 32, y = Y, z = Z + 14, f = 0, look = "e4.trail_sign", piece = "original3.signpost_old" })
    add(town, "props", { id = "e4_trail_post_w", piece = "original3.lantern_post", x = X - 20, y = Y, z = Z - 4, f = 0 })
    add(town, "props", { id = "e4_trail_post_e", piece = "original3.lantern_post", x = X + 20, y = Y, z = Z - 4, f = 0 })
    add(town, "props", { id = "e4_trail_rock_w", piece = "desert.rock_pair_low", x = X - 42, y = Y, z = Z - 10, f = 20, scale = 0.5 })
    add(town, "props", { id = "e4_trail_rock_e", piece = "original3.basalt_rock", x = X + 46, y = Y, z = Z - 12, f = 200, scale = 0.7 })
    add(town, "props", { id = "e4_trail_lamp_w", piece = "lights.barrel_lantern", x = X - 28, y = Y, z = Z + 6, f = 0, solid = false })
    add(town, "props", { id = "e4_trail_lamp_e", piece = "lights.barrel_lantern", x = X + 28, y = Y, z = Z + 6, f = 0, solid = false })
    add(town, "props", { id = "e4_trail_rope", piece = "original.road_barrier", x = X, y = Y, z = Z + 2, f = 0, scale = 0.8, when = SHUT })
    -- the rim's way back down lands on the new entry
    local rim = rooms[M.RIM]
    local _, down = find(rim and rim.doors, "to_cinder")
    if down and down.to then down.to.room = M.CINDER; down.to.entry = entry end
  end
  -- the INNER VOLCANO: E4's last beat at HALE (she stands at 22, -176 facing west)
  local core = rooms[M.CORE]
  if core then
    add(core, "triggers", { id = "e4_hale_at", x = 14, y = 0, z = -176, w = 52, d = 40, script = "e4.hale", uxHint = false,
      when = { all = { { flag = "e4.drained" }, { flag = "e4.done", is = false }, { flag = "lq04.done", is = false } } } })
  end
  M.stats.applied = M.stats.applied + 1
  return true, entry
end

return M
