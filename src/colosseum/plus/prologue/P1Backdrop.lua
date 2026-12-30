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

-- round 18 (the user's bug "the upstairs floor is see through"): a cutscene room's STAIRWELL is a hole in its model with
-- nothing under it (the movie never looked down it), so the field camera saw the clear colour through the floor. `well`
-- = { x0, z0, x1, z1, top, depth, steps, axis } builds the flight down: a shaft (four walls), its landing, and steps
-- descending from the floor's edge - the hideout's own concrete / rust tones.
function M.buildWell(w)
  local RG = require("src.colosseum.plus.road.RoadGate")
  local fr = require("src.colosseum.plus.road.RoadFrame").new(0)
  local B = { v = {}, n = 0 }
  local x0, z0, x1, z1 = w.x0, w.z0, w.x1, w.z1
  local top, bot = w.top or 0, (w.top or 0) - (w.depth or 26)
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  local hw, hd = (x1 - x0) / 2, (z1 - z0) / 2
  local WALL, FLOOR, STEP = { 92, 96, 88 }, { 112, 104, 92 }, { 150, 136, 112 }
  RG.box(B, fr, cx, cz, bot - 2, bot, hw, hd, FLOOR, 0)                                 -- the landing
  RG.box(B, fr, cx, z0 + 0.5, bot, top - 2, hw, 0.5, WALL, 0)                             -- the shaft's four walls
  RG.box(B, fr, cx, z1 - 0.5, bot, top - 2, hw, 0.5, WALL, 0)
  RG.box(B, fr, x0 + 0.5, cz, bot, top - 2, 0.5, hd, WALL, 0)
  RG.box(B, fr, x1 - 0.5, cz, bot, top - 2, 0.5, hd, WALL, 0)
  local n = w.steps or 6
  for i = 1, n do
    local yTop = top - (top - bot) * i / (n + 1)
    if (w.axis or "x") == "x" then
      local sx = x1 - (x1 - x0) * (i - 0.5) / (n + 1)
      -- user bug 2026-12-27 "stairs ... pointed at the wall": `fromLow` starts the flight at the low-x (room) edge and
      -- descends toward the high-x side, so the top step meets the floor you walk off instead of the outer wall
      if w.fromLow then sx = x0 + (x1 - x0) * (i - 0.5) / (n + 1) end -- coordfix stairs
      RG.box(B, fr, sx, cz, bot, yTop, (x1 - x0) / (2 * (n + 1)), hd * 0.8, STEP, 0)
    else
      local sz = z1 - (z1 - z0) * (i - 0.5) / (n + 1)
      if w.fromLow then sz = z0 + (z1 - z0) * (i - 0.5) / (n + 1) end -- coordfix stairs
      RG.box(B, fr, cx, sz, bot, yTop, hw * 0.8, (z1 - z0) / (2 * (n + 1)), STEP, 0)
    end
  end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
  local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes)
  M.stats.wells = (M.stats.wells or 0) + 1
  return ok and mesh or nil, #B.v
end

function M.build(spec)
  if spec.flight then return require("src.colosseum.plus.prologue.P1Stairs").build(spec.flight) end -- cpstair1: a proper flight (up or down) in place of the well's boxes
  if spec.kind == "well" then return M.buildWell(spec) end
  if spec.kind == "none" then return nil end -- (polish13: only an `around`)
  local K = M.KINDS[spec.kind or "dark"] or M.KINDS.dark
  local Y0 = spec.y0 or K.y0 -- (polish13: an `around` under a well sits below the shaft)
  local RG = require("src.colosseum.plus.road.RoadGate")
  local fr = require("src.colosseum.plus.road.RoadFrame").new(0)
  local B = { v = {}, n = 0 }
  local x0, z0, x1, z1 = spec.x0 or -200, spec.z0 or -200, spec.x1 or 200, spec.z1 or 200
  local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
  -- the slab: far wider than the room (the zoomed-out camera)
  RG.box(B, fr, cx, cz, Y0 - 4, Y0, 2400, 2400, K.floor, 0)
  -- the ring outside the floor box (stepped: a near low band, a far tall band)
  local m = spec.margin or K.margin
  local h = spec.h or K.h
  local w, d = (x1 - x0) / 2 + m, (z1 - z0) / 2 + m
  local T = 40
  for i, band in ipairs({ { 0, h * 0.45, K.wall }, { 90, h, K.wall2 } }) do
    local off, top, col = band[1], band[2], band[3]
    RG.box(B, fr, cx, z0 - m - off - T / 2, Y0, top, w + off + T, T / 2, col, 0)   -- north
    RG.box(B, fr, cx, z1 + m + off + T / 2, Y0, i == 1 and math.min(top, 18) or math.min(top, 40), w + off + T, T / 2, col, 0) -- south: low (the camera side)
    RG.box(B, fr, x0 - m - off - T / 2, cz, Y0, top, T / 2, d + off + T, col, 0)   -- west
    RG.box(B, fr, x1 + m + off + T / 2, cz, Y0, top, T / 2, d + off + T, col, 0)   -- east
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
  if not (spec and room) then return false end
  if spec.flight then pcall(require("src.colosseum.plus.prologue.P1Stairs").keep, f, spec.flight) end -- cpstair1: an old save under the new steps
  -- polish13 (audit e VOID, p1_lounge: 62 % of the zoomed-out frame was the clear colour): `around` = a second backdrop
  -- drawn with the first (a "well" room still gets the dark ground and ring round it); "auto" = the disc collision's
  -- floor box (f.coll.floorMin / floorMax; retried each tick until the collision is up)
  if spec.around and not rawget(spec, "_p13around") and M.cache[def] ~= nil then
    local a = spec.around
    if a == "auto" or a.auto then
      local co = f.coll and (f.coll.hmBase or f.coll)
      local lo, hi = co and co.floorMin, co and co.floorMax
      if lo and hi and hi[1] > lo[1] then a = { kind = (type(a) == "table" and a.kind) or "dark", x0 = lo[1], z0 = lo[3], x1 = hi[1], z1 = hi[3], margin = type(a) == "table" and a.margin or nil, y0 = spec.kind == "well" and -((spec.depth or 30) + 8) or nil } else a = nil end
    end
    local m2 = a and M.build(a)
    if m2 then
      local m1 = M.cache[def]
      M.cache[def] = { draw = function(_, vp, o) pcall(m2.draw, m2, vp, o); if m1 then return m1.draw(m1, vp, o) end end }
      M.stats.around = (M.stats.around or 0) + 1
      rawset(spec, "_p13around", true)
    end
  end
  if rawget(room, "_p17bd") then return false end
  rawset(room, "_p17bd", true)
  local mesh = M.cache[def]
  if mesh == nil then mesh = M.build(spec) or false; M.cache[def] = mesh end
  if not mesh and not spec.around then return false end
  local orig = room.draw
  room.draw = function(r, vp, opts)
    local o = opts or {}
    local mm = M.cache[def] or mesh -- (polish13: the cache, so an `around` built later is drawn too)
    if mm then pcall(mm.draw, mm, vp, { flipY = o.flipY or -1, texMatrix = o.texMatrix, view = o.view, lights = o.lights }) end
    return orig(r, vp, opts)
  end
  M.stats.wraps = M.stats.wraps + 1
  return true
end

return M
