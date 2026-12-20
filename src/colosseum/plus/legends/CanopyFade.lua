-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 17: THE CAMERA-OCCLUDER FADE for leafy cover. A forest room needs its canopies, boughs and
-- tall trees (round 16 removed them over the walk and the grove read as a park from the high camera), but one standing
-- between the camera and Wes hides him. Here such a piece FADES OUT while it is in the way and back in once clear.
-- No shared fade existed: polish/PolishCamGuard and field/CamWalls pull the camera IN (walls, rock), SceneCam frames
-- subjects; neither can thin a tree (a pull-in under a canopy would put the eye inside the leaves).
--
--   which pieces: + room props whose piece is a canopy / bough / tall tree (M.PIECES patterns) or that say `fade = true`;
--     `fade = false` opts one out; a room opts IN with ground.canopyFade = true (the forest rooms of LEGENDS).
--   the line: the camera's eye (from the field's last view matrix: the follow camera AND a scene's SceneCam camera)
--     to Wes (body + head) and to RUI when she is on screen; a piece is "in the way" when that line passes through its
--     bounds (the cut's scaled box as a vertical cylinder, the canopy's radius), or the eye itself is inside it.
--   the fade: per actor a._cf17 eases to 0 (in the way: cut away) or 1 (clear) over ~0.2 s; drawn alpha-blended between
--     (the parts made translucent for that one draw, then restored: the meshes are shared per piece). The SHADOW pass
--     draws them whole, so the dappled shade stays on the floor.
-- Called from legends/LegendField.tick (one line); installs one FieldActor.draw wrapper (no file edits).

local M = {}
M.MIN = 0         -- faded right out: a half-faded clump drew as dark facets over Wes (its back faces, no depth; l17 grove_1)
M.RATE = 12       -- per second (out ~0.2 s)
M.ON = true
M.PIECES = { "canopy", "bough", "%.tree_", "spire_tree", "%.trunk_", "root_arch" } -- (relic_forest pines / clumps / boughs, agate spire trees, any library tree_)
M.stats = { checks = 0, inWay = 0, fadedDraws = 0, installs = 0 }
M.state = { f = nil, eye = nil, targets = {} }

local sqrt, max, min, abs = math.sqrt, math.max, math.min, math.abs

-- pure: does this prop fade?
function M.fades(e)
  if type(e) ~= "table" then return false end
  if e.fade == false then return false end
  if e.fade == true then return true end
  local pc = tostring(e.piece or "")
  if pc == "" then return false end
  for _, pat in ipairs(M.PIECES) do if pc:find(pat) then return true end end
  return false
end

-- pure: the eye of a row-major view matrix (world -> camera, rotation + translation)
function M.eyeOf(v)
  if type(v) ~= "table" or #v < 12 then return nil end
  local a, b, c = v[1], v[2], v[3]
  local d, e, f = v[5], v[6], v[7]
  local g, h, i = v[9], v[10], v[11]
  local det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g)
  if abs(det) < 1e-9 then return nil end
  local tx, ty, tz = -v[4], -v[8], -v[12]
  -- solve R * p = -t
  local px = (tx * (e * i - f * h) - b * (ty * i - f * tz) + c * (ty * h - e * tz)) / det
  local py = (a * (ty * i - f * tz) - tx * (d * i - f * g) + c * (d * tz - ty * g)) / det
  local pz = (a * (e * tz - ty * h) - b * (d * tz - ty * g) + tx * (d * h - e * g)) / det
  return px, py, pz
end

-- pure: the bounds of an actor as { x, z, r, y0, y1 } (rec.bmin / bmax are the scaled cut's, about the pivot)
function M.boundsOf(a)
  local rec = a and a.m and a.m.rec
  local bn, bx = rec and rec.bmin, rec and rec.bmax
  if not (bn and bx) then return nil end
  local r = max(abs(bn[1]), abs(bx[1]), abs(bn[3]), abs(bx[3])) * 0.85
  local cx, cz = (bn[1] + bx[1]) / 2, (bn[3] + bx[3]) / 2
  local rr = math.rad(a.facing or 0)
  local c, s = math.cos(rr), math.sin(rr)
  return { x = a.x + c * cx + s * cz, z = a.z - s * cx + c * cz, r = max(3, r * 0.9), y0 = a.y + bn[2], y1 = a.y + bx[2] }
end

-- pure: does the segment p -> q pass through the vertical cylinder b?
function M.blocks(b, px, py, pz, qx, qy, qz)
  local n = 28
  for k = 0, n do
    local t = k / n
    local x, y, z = px + (qx - px) * t, py + (qy - py) * t, pz + (qz - pz) * t
    local dx, dz = x - b.x, z - b.z
    if dx * dx + dz * dz < b.r * b.r and y >= b.y0 and y <= b.y1 then return true end
  end
  return false
end

local function targets(f)
  local list = {}
  local p = f.player
  if p then
    list[#list + 1] = { p.x, p.y + 6, p.z }
    list[#list + 1] = { p.x, p.y + 17, p.z }
  end
  local pa = f.partner
  local cut = f.scripts and f.scripts.cut
  if pa and cut and cut.partnerShown and cut:partnerShown() then list[#list + 1] = { pa.x, pa.y + 12, pa.z } end
  return list
end

function M.install()
  local FA = require("src.colosseum.field.FieldActor")
  if FA._cf17installed then return end
  FA._cf17installed = true -- (not `_cf17`: actors read the class table through __index)
  M.stats.installs = M.stats.installs + 1
  local oDraw = FA.draw
  FA.draw = function(self, vp, view, opts)
    local a = rawget(self, "_cf17")
    if type(a) ~= "number" or a >= 0.99 or not M.ON then return oDraw(self, vp, view, opts) end
    local G0 = package.loaded["src.colosseum.render.gfx.Gfx"]
    if a < 0.04 and not (G0 and G0.frame and G0.frame.inShadow) then return 0 end -- (cut away; its shadow still falls)
    local G = package.loaded["src.colosseum.render.gfx.Gfx"]
    if G and G.frame and G.frame.inShadow then return oDraw(self, vp, view, opts) end
    local mesh = self.m and self.m.mesh
    if not (mesh and mesh.parts) then return oDraw(self, vp, view, opts) end
    local saved = {}
    for k, p in ipairs(mesh.parts) do
      saved[k] = { p.translucent, p.diffuse, p.alphaCut, p.zRec, p.xluZ, p.noZUpdate }
      local d = p.diffuse or { 1, 1, 1, 1 }
      p.diffuse = { d[1] or 1, d[2] or 1, d[3] or 1, (d[4] or 1) * a }
      p.translucent, p.alphaCut, p.zRec, p.xluZ, p.noZUpdate = true, 0.01, nil, false, true
    end
    M.stats.fadedDraws = M.stats.fadedDraws + 1
    local ok, r = pcall(oDraw, self, vp, view, opts)
    for k, p in ipairs(mesh.parts) do
      local s = saved[k]
      p.translucent, p.diffuse, p.alphaCut, p.zRec, p.xluZ, p.noZUpdate = s[1], s[2], s[3], s[4], s[5], s[6]
    end
    if not ok then error(r, 0) end
    return r
  end
end

-- each field update: which fading pieces stand in the way, and their alpha eased
function M.tick(session, f, dt)
  if not (f and f.npcs and f.rec and f.rec.plusRoom) then return end
  local g = f.rec.plusRoom.ground
  if not (g and g.canopyFade) then return end -- (opt-in: ground.canopyFade = true - the forest rooms; other agents' rooms unchanged)
  M.install()
  dt = tonumber(dt) or (1 / 60)
  local ex, ey, ez = M.eyeOf(f.viewMat)
  if not ex then return end
  local ts = targets(f)
  local k = 1 - math.exp(-dt * M.RATE)
  for _, a in ipairs(f.npcs) do
    if a.plusKind == "props" and M.fades(a.plus) then
      local b = a._cf17b
      if not b or a._cf17bx ~= a.x or a._cf17bz ~= a.z then b = M.boundsOf(a); a._cf17b, a._cf17bx, a._cf17bz = b, a.x, a.z end
      local inWay = false
      if b then
        M.stats.checks = M.stats.checks + 1
        local dx, dz = ex - b.x, ez - b.z
        if dx * dx + dz * dz < b.r * b.r and ey >= b.y0 and ey <= b.y1 then inWay = true end
        for _, t in ipairs(ts) do
          if inWay then break end
          if M.blocks(b, ex, ey, ez, t[1], t[2], t[3]) then inWay = true end
        end
      end
      if inWay then M.stats.inWay = M.stats.inWay + 1 end
      local want = inWay and M.MIN or 1
      local cur = a._cf17 or 1
      cur = cur + (want - cur) * k
      if abs(cur - want) < 0.01 then cur = want end
      a._cf17 = cur
    end
  end
end

return M
