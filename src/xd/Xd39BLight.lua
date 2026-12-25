-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (round 39 r19, -- xd39o19): THE BATTLE'S LIGHTS ON THE CHARACTERS. No game data here.
--
-- FROM RAM + CODE: sysdolphin's lobj.c (start.dol 0x80253xxx - 0x80255xxx, its assert string "lobj.c" at 0x804EF028)
-- keeps the current light list (an HSD SList) at 0x804EBA4C and the active count at 0x804EBA50. In battle 224 (Dolphin
-- state at the end of movie b224i, the battle running) the list is the battle STAGE file's own scene_data light set
-- (M5_out_bf: ambient 000000, infinite e6ffe6 / fff3e6 / f3ffe6 / e6f3ff, one black point) - the record the cache keeps
-- as colosseum_lights["M5_out_bf"] (GfxLights.forOwner(app, "battle")). No model's own pkx light set is in the list
-- (just before the battle it is the opening's cam_light_15 set). HSD moves each light into view space with the camera,
-- as it does the normals, so the set is fixed in the stage's world: every lit character and POKeMON is lit by it.
-- The port drew each model with its own pkx light set in model space (rinto_1102: ambient 0.3 + 0.5 / 1.0 / 0.5 white,
-- two of them along the model's +z), so a face toward the camera summed past 1 and clamped (Michael ~1.8x Dolphin, r18).
-- DRAWN: the stage set's infinite lights (all of them, up to 4: CmdlMesh's lit slots, `four19`) turned with the stage
-- (Xd40Bfx's STAGE_YAW: port = RotY x game) and then into each actor's model space (FieldActor's world matrix,
-- transposed); point lights as an infinite light from the actor toward them, colour x GX's distance attenuation (as
-- Xd39Lights); the ambient x 0.5 = HSD's ambient register (material ambient x the ambient light; every MObj of
-- pkx_rinto_1102 has material ambient 0x80, kit tools18 mv18).
-- RECONSTRUCTED: one state read (battle 224); other battles assumed to use their own stage's set the same way. The
-- material ambient taken as 0x80 for every part (CmdlMesh has no per-part ambient). The lights' specular half and the
-- sets' clips are not drawn. XD19LIGHT=0 = before (each model's own lights).

local M = { ON = true, AMB_MAT = 0.5, MAX = 4 }
do local e = os.getenv and os.getenv("XD19LIGHT"); if e == "0" then M.ON = false end end
M.stats = { sets = 0, draws = 0, none = 0 }

local function lum(r, g, b) return 0.299 * r + 0.587 * g + 0.114 * b end

-- (pure) a GfxLightsImport record turned by the 3x3 row-major R (game -> port world): { amb, inf = { {dx,dy,dz,r,g,b} },
-- pts = { {x,y,z,r,g,b,k} } } in the port's world
function M.worldSet(rec, R)
  if type(rec) ~= "table" then return nil end
  R = R or { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
  local function rot(x, y, z) return R[1] * x + R[2] * y + R[3] * z, R[4] * x + R[5] * y + R[6] * z, R[7] * x + R[8] * y + R[9] * z end
  local out = { inf = {}, pts = {} }
  local a = rec.amb or { 0, 0, 0 }
  out.amb = { (a[1] or 0) * M.AMB_MAT, (a[2] or 0) * M.AMB_MAT, (a[3] or 0) * M.AMB_MAT }
  for _, l in ipairs(rec.inf or {}) do
    if not l.hidden and lum(l[4] or 0, l[5] or 0, l[6] or 0) > 0.004 then
      local x, y, z = rot(l[1], l[2], l[3])
      out.inf[#out.inf + 1] = { x, y, z, l[4], l[5], l[6] }
    end
  end
  for _, p in ipairs(rec.pts or {}) do
    if not p.hidden and lum(p[4] or 0, p[5] or 0, p[6] or 0) > 0.004 then
      local x, y, z = rot(p[1], p[2], p[3])
      out.pts[#out.pts + 1] = { x, y, z, p[4], p[5], p[6], k = p.k }
    end
  end
  return out
end

-- (pure) the world set as CmdlMesh's opts.lights for an actor at (px, py, pz) whose row-major 4x4 world matrix is w
-- (rotation part used, transposed: world -> model)
function M.forActor(ws, w, px, py, pz)
  if not ws then return nil end
  local list = {}
  for _, l in ipairs(ws.inf) do list[#list + 1] = { l[1], l[2], l[3], l[4], l[5], l[6] } end
  for _, p in ipairs(ws.pts) do
    local dx, dy, dz = p[1] - (px or 0), p[2] - (py or 0), p[3] - (pz or 0)
    local d = math.sqrt(dx * dx + dy * dy + dz * dz)
    if d > 1e-3 then
      local k = p.k or { 1, 0, 0 }
      local att = math.min(1, 1 / math.max(1e-6, (k[1] or 1) + (k[2] or 0) * d + (k[3] or 0) * d * d))
      if lum(p[4], p[5], p[6]) * att > 0.004 then list[#list + 1] = { dx / d, dy / d, dz / d, p[4] * att, p[5] * att, p[6] * att } end
    end
  end
  table.sort(list, function(a, b) return lum(a[4], a[5], a[6]) > lum(b[4], b[5], b[6]) end)
  local inf = {}
  for i = 1, math.min(M.MAX, #list) do
    local l = list[i]
    local x, y, z = l[1], l[2], l[3]
    if w then
      -- model = W^T x world (W's columns are the model axes in the world); rows of w: 1-3, 5-7, 9-11
      x, y, z = w[1] * l[1] + w[5] * l[2] + w[9] * l[3], w[2] * l[1] + w[6] * l[2] + w[10] * l[3], w[3] * l[1] + w[7] * l[2] + w[11] * l[3]
      local n = math.sqrt(x * x + y * y + z * z)
      if n > 1e-6 then x, y, z = x / n, y / n, z / n end
    end
    inf[i] = { x, y, z, l[4], l[5], l[6] }
  end
  return { amb = { ws.amb[1], ws.amb[2], ws.amb[3] }, inf = inf, four19 = true, xd19 = true }
end

-- the stage turn (Xd40Bfx: port = RotY(STAGE_YAW) x game) as a 3x3
function M.stageTurn(app)
  local ok, B = pcall(require, "src.xd.Xd40Bfx")
  if not (ok and B and B.ON and B.STAGE_YAW and B.STAGE_YAW ~= 0 and app and app.xd17) then return nil end
  local r = B.rotY(B.STAGE_YAW)
  return { r[1], r[2], r[3], r[5], r[6], r[7], r[9], r[10], r[11] }
end

-- after loadScene (XdBattle): the stage's set -> app.lights19 (FieldActor calls it per actor through BattleApp's opts)
function M.attach(app)
  if not (M.ON and app) then return false end
  local okG, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
  local rec = okG and GL.forOwner(app, "battle") or nil
  if not rec then M.stats.none = M.stats.none + 1; return false end
  M.stats.sets = M.stats.sets + 1
  app.lights19rec = rec
  app.lights19 = function(actor, w)
    if not M.ON then return nil end
    local ws = app.lights19ws
    local R = M.stageTurn(app)
    local key = R and R[1] .. "," .. R[3] or "id"
    if not ws or app.lights19key ~= key then ws = M.worldSet(rec, R); app.lights19ws, app.lights19key = ws, key end
    M.stats.draws = M.stats.draws + 1
    return M.forActor(ws, w, actor.x, (actor.y or 0) + 10, actor.z)
  end
  return true
end

return M
