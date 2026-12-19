-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 17: the land AROUND the prologue's hideout rooms (POLISH r10's audit, class e VOID).
--
-- The P1 rooms are the disc hideout's own floors by reference. The disc shows them from cameras that never look past
-- their walls; the + field's free / zoomed-out camera does, and saw the clear colour (void) beyond them. A room record
-- with `backdrop = { kind, x0, z0, x1, z1 }` (its floor box) gets an ORIGINAL backdrop drawn under the room in the same
-- pass (f.room.draw wrapped once per room object, the HmGround way):
--   * kind "dark"   (the building's floors): the ground the hideout stands on - a wide dark earth slab a little under
--     the floor and a dark ring of rock walls well outside the building, so past the walls the camera sees night-dark
--     ground, as the disc's black, but never the void;
--   * kind "canyon" (the yard): the canyon the hideout stands in - a wide sandstone floor and a ring of tall sandstone
--     cliff blocks (two tones, stepped) around the yard's own cliffs.
-- Built from boxes (road/RoadGate.box, vertex colours) with CmdlFormat / CmdlMesh like the road gates; nothing from the
-- disc is copied. Pure geometry: no collision (the disc room's own collision is unchanged).

local M = {}
M.stats = { builds = 0, wraps = 0 }
M.cache = setmetatable({}, { __mode = "k" })

M.KINDS = {
  dark = { floor = { 30, 26, 24 }, wall = { 40, 34, 30 }, wall2 = { 28, 24, 22 }, y0 = -3, margin = 30, h = 260 },
  canyon = { floor = { 150, 112, 82 }, wall = { 168, 124, 88 }, wall2 = { 132, 94, 66 }, y0 = -1.5, margin = 60, h = 320 },
}

function M.build(spec)
  local K = M.KINDS[spec.kind or "dark"] or M.KINDS.dark
  local RG = require("src.colosseum.plus.road.RoadGate")
  local fr = require("src.colosseum.plus.road.RoadFrame").new(0)
  local B = { v = {}, n = 0 }
  local x0, z0, x1, z1 = spec.x0 or -200, spec.z0 or -200, spec.x1 or 200, spec.z1 or 200
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  -- the slab: far wider than the room (the zoomed-out camera)
  RG.box(B, fr, cx, cz, K.y0 - 4, K.y0, 2400, 2400, K.floor, 0)
  -- the ring outside the floor box (stepped: a near low band, a far tall band)
  local m = spec.margin or K.margin
  local h = spec.h or K.h
  local w, d = (x1 - x0) / 2 + m, (z1 - z0) / 2 + m
  local T = 40
  for i, band in ipairs({ { 0, h * 0.45, K.wall }, { 90, h, K.wall2 } }) do
    local off, top, col = band[1], band[2], band[3]
    RG.box(B, fr, cx, z0 - m - off - T / 2, K.y0, top, w + off + T, T / 2, col, 0)   -- north
    RG.box(B, fr, cx, z1 + m + off + T / 2, K.y0, i == 1 and math.min(top, 18) or math.min(top, 40), w + off + T, T / 2, col, 0) -- south: low (the camera side)
    RG.box(B, fr, x0 - m - off - T / 2, cz, K.y0, top, T / 2, d + off + T, col, 0)   -- west
    RG.box(B, fr, x1 + m + off + T / 2, cz, K.y0, top, T / 2, d + off + T, col, 0)   -- east
  end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
  local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes)
  M.stats.builds = M.stats.builds + 1
  return ok and mesh or nil
end

-- Prologue.tick: the room on screen with a `backdrop` gets its wrapper (once per room object)
function M.tick(f)
  local def = f and f.rec and f.rec.plusRoom
  local spec = def and def.backdrop
  local room = f and f.room
  if not (spec and room) or rawget(room, "_p17bd") then return false end
  rawset(room, "_p17bd", true)
  local mesh = M.cache[def]
  if mesh == nil then mesh = M.build(spec) or false; M.cache[def] = mesh end
  if not mesh then return false end
  local orig = room.draw
  room.draw = function(r, vp, opts)
    local o = opts or {}
    pcall(mesh.draw, mesh, vp, { flipY = o.flipY or -1, texMatrix = o.texMatrix, view = o.view, lights = o.lights })
    return orig(r, vp, opts)
  end
  M.stats.wraps = M.stats.wraps + 1
  return true
end

return M
