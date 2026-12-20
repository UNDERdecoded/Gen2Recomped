-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ GROUDON round 1: the way DOWN from the INNER VOLCANO (plus:cinder_core, COLOSSEUM+ r13's room - its file is
-- not edited) into THE DEEP LAVA CAVERN (LQ04 "The Dry Season", COLOSSEUM_PLUS.md 22). Applied to the LOADED content by one
-- "-- groudon1" line in PlusContent.load (before LegendRoad / LegendKeys, so the key's lock finds the hatch's door):
--   * the DEEP POINT gets the remnant's SHAFT HATCH (a steel hatch in a riveted collar, a red work lamp on a post, the
--     drain pipes running down into the rock), the door down (`lq04_hatch` -> plus:lq04_rift entry 1, shut until the key
--     quest's FURNACE KEY; LegendKeys ANDs its HAVE in), the crew's FLAME GRATE across the metal span onto the deep point
--     (TypePuzzle `fire_wall`: WATER douses it; there once HALE has asked) and a new entry
--     for the way back up (LegendEntries, key "groudon1:lq04_hatch");
--   * GEOLOGIST HALE (the key quest's giver, after the credits + E2) on the spit south of the span, and the crew's
--     LOOKOUT CINDRA at the deep point (a sight battle once HALE has asked);
--   * a trigger on the hatch (the shut line / the key handed over).
-- Idempotent (a second apply changes nothing). Original code and placement; the pieces are the disc's / the library's.

local M = {}
M.ROOM = "plus:cinder_core"
M.CAVERN = "plus:lq04_rift"
M.KEY = "groudon1:lq04_hatch"
M.HATCH = { x = -24, z = -242 }
M.OUT = { -24, 0, -222, 0 } -- back up the shaft: on the deep point, facing the camera
M.OFFER = { all = { { credits = true }, { flag = "e2.done" } } }
M.stats = { applied = 0 }

local function find(list, id) for i, e in ipairs(list or {}) do if e.id == id then return i, e end end return nil end
local function add(room, list, e)
  room[list] = room[list] or {}
  if not find(room[list], e.id) then room[list][#room[list] + 1] = e end
end

function M.apply(c)
  -- the cavern's rooms: their organic shapes (plus/lava/LavaShape) before anything else reads their collision
  for id, room in pairs(c and c.rooms or {}) do
    if tostring(id):find("^plus:lq04_") and room.shape then pcall(require("src.colosseum.plus.lava.LavaShape").apply, room) end
  end
  local core = c and c.rooms and c.rooms[M.ROOM]
  if not core then return false, "no inner volcano" end
  local entry
  if core._lava1 then entry = core._lava1 else
    local okE, LE = pcall(require, "src.colosseum.plus.legends.LegendEntries")
    if okE then entry = LE.add(core, M.ROOM, M.KEY, M.OUT) else core.entries = core.entries or {}; core.entries[#core.entries + 1] = M.OUT; entry = #core.entries end
    core._lava1 = entry
  end
  local H = M.HATCH
  add(core, "doors", { id = "lq04_hatch", x = H.x, y = 0, z = H.z, r = 8, to = { room = M.CAVERN, entry = 1 },
    when = { flag = "lq04k.key" }, _lava1 = true })
  -- the crew's FLAME GRATE across the metal span over the runnel (the only way onto the deep point): there from the gate on
  -- (an obstacle is built when the room is entered, so it may not wait for HALE's ask); WATER douses it (the ORRE RANGERS' loan when nobody can - no soft-lock)
  add(core, "obstacles", { id = "lq04_grate", kind = "type", thing = "fire_wall", x = 0, y = 0, z = -205, f = 0, w = 28, d = 10, h = 18,
    flag = "lq04k.doused", look = "lq04k.grate_look", hint = "lq04k.grate_hint", solvedLine = "lq04k.grate_done", doneLook = "lq04k.grate_after",
    when = M.OFFER })
  add(core, "triggers", { id = "lq04_hatch_at", x = H.x, y = 0, z = H.z + 16, w = 26, d = 8, script = "lq04k.hatch",
    when = { flag = "lq04k.key", is = false } })
  add(core, "npcs", { id = "lq04_hale", char = 29, x = 22, y = 0, z = -176, f = 270, talk = "lq04k.talk_hale", name = "lq04k.hale_name",
    when = { all = { M.OFFER, { flag = "lq04.done", is = false } } } })
  add(core, "npcs", { id = "lq04_cindra", char = 30, x = 6, y = 0, z = -236, f = 0, trainer = "lq04k.cindra", sight = 56, name = "lq04k.cindra_name",
    when = { all = { { flag = "lq04k.doused" }, { flag = "lq04k.key", is = false } } } })
  -- the hatch: a riveted collar (the Cipher lab's floor clamp / vent by reference), the crew's lamp post and drain pipes
  add(core, "props", { id = "lq04_collar", piece = "cipher_lab.floor_clamp", x = H.x, y = 0, z = H.z, f = 0, solid = false, scale = 1.3 })
  add(core, "props", { id = "lq04_hatch_vent", piece = "cipher_lab.floor_vent", x = H.x, y = 0.3, z = H.z, f = 0, solid = false, scale = 1.1 })
  add(core, "props", { id = "lq04_post", piece = "cipher_lab.pipe_post_b", x = H.x - 18, y = 0, z = H.z - 10, f = 0 })
  add(core, "props", { id = "lq04_lamp", piece = "lights.red_light_bar", x = H.x - 18, y = 30, z = H.z - 8, f = 0, solid = false })
  add(core, "props", { id = "lq04_pipe", piece = "under.pipe_bent", x = H.x + 16, y = 0, z = H.z - 14, f = 0, solid = false, scale = 0.8 })
  add(core, "props", { id = "lq04_crate", piece = "cipher_lab.metal_crate", x = -34, y = 0, z = -200, f = 20, scale = 0.6 })
  -- the cavern's way back up lands on the new entry
  local cav = c.rooms[M.CAVERN]
  local _, up = find(cav and cav.doors, "to_core")
  if up and up.to then up.to.room = M.ROOM; up.to.entry = entry end
  M.stats.applied = M.stats.applied + 1
  return true, entry
end

return M
