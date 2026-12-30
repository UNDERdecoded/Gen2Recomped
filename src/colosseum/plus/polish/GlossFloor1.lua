-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap1 (CPLUS-MAPS-1, 2026-12-29): THE POLISHED FLOOR'S REFLECTIONS, CHEAPER, the same picture.
--
-- hm/HmGround's `gloss` rooms (the league halls, the Battle Hall) draw every prop three times: itself, its mirror image
-- under the see-through floor, and its translucent parts after the floor. The mirror images went out one prop at a time,
-- although the props themselves stand in batches (plus/render/Batch1), and the last pass was asked of every prop, also of
-- those without a translucent part. Here:
--   * a batch whose members all reflect is mirrored as ONE draw (same vertices, same materials, same lights);
--   * what is off the picture is neither drawn nor mirrored (a wide box round each prop; HmGround draws all of a room's
--     single props whatever the camera sees);
--   * the last pass only asks props that hold a translucent part;
--   * banners and emblems high on a wall have no mirror image (the wall under them has none either).
-- M.ON = false: as before.

local M = {}
M.ON = true
M.BEHIND = 120       -- u behind the camera: a mirror image farther back than this is off the picture
M.stats = { groups = 0, single = 0, skipped = 0, xlu = 0, xluSkipped = 0 }
M.REACH = 200        -- u from the camera's look point (was 360): past it a mirror image is a few faint pixels behind other things
M.R = { 1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }   -- the mirror in y = 0

-- pure: does this actor reflect in a polished floor at y 0? (sunk pieces carry a baked reflection of their own)
function M.reflects(a)
  return a ~= nil and not a.hidden and a.x ~= nil and (a.y or 0) > -1 and not (type(a.plus) == "table" and a.plus.noReflect) and true or false
end
-- pure: a point this far behind the camera (view = row-major, the camera looks along -z)
function M.behind(view, x, y, z)
  return view[9] * x + view[10] * y + view[11] * z + view[12] > M.BEHIND
end
-- pure: can a placed prop be on the picture? (a wide box round it: M.R0 u, more for a scaled one; people always)
M.R0 = 90
local BOX = { 0, 0, 0, 0, 0, 0 }
function M.seen(B1, view, a, mirrored)
  if type(a.plus) ~= "table" or a.talk or a.trainer or not a.x or not (B1 and B1.visible) or rawget(a, "world") ~= nil then return true end
  local r, y = math.max(M.R0, 60 * (tonumber(a.scale) or 1)), mirrored and -(a.y or 0) or (a.y or 0)
  BOX[1], BOX[2], BOX[3], BOX[4], BOX[5], BOX[6] = a.x - r, y - r, a.z - r, a.x + r, y + r, a.z + r
  return B1.visible(view, BOX)
end
-- pure: a piece that hangs on a wall (banner, emblem, screen): the wall under it has no mirror image, so neither has it
M.HANG = 24
-- droid602: a LIT screen or panel keeps its mirror image (it shines in the polished floor, wall or no wall)
function M.lit(a)
  local p = type(a.plus) == "table" and a.plus.piece
  return type(p) == "string" and (p:find("^signage%.screen") or p:find("^signage%.lit_")) ~= nil
end
function M.hangs(a) return type(a.plus) == "table" and a.plus.solid == false and (a.y or 0) > M.HANG and not M.lit(a) end
-- pure: how a batch is mirrored: "all" (one draw), "none", or "some" (its members one by one)
function M.kindOf(members)
  local n = 0
  for _, a in ipairs(members or {}) do if M.reflects(a) then n = n + 1 end end
  if n == 0 then return "none" end
  return n == #members and "all" or "some"
end
-- pure: has the actor anything to draw in the translucent pass? (an actor with a draw of its own is always asked)
function M.hasXlu(a)
  if rawget(a, "draw") ~= nil or a.fade ~= nil then return true end
  local mesh = a.m and a.m.mesh
  if not (mesh and mesh.parts) or type(a.plus) ~= "table" or a.talk or a.trainer then return true end
  for _, p in ipairs(mesh.parts) do if p.translucent then return true end end
  return false
end

local function drawGroup(g, vpm, vm, opts)
  for _, p in ipairs(g.obj.parts) do
    local s = p.src
    if s then p.diffuse, p.image, p.diffuseLit = s.diffuse, s.image, s.diffuseLit end
  end
  local MM = require("src.colosseum.render.ModelMesh")
  local rec = g.rep and g.rep.m and g.rep.m.rec
  local o = {}
  for k, v in pairs(opts) do o[k] = v end
  o.view = g.obj.rot and MM.mul4(vm, g.obj.rot) or vm
  o.lights = rec and rec.lights
  g.obj:draw(vpm, o)
end

-- the mirror images of Wes, the people and the props (HmGround.draw3d, before the floor sheet)
function M.mirrors(f, vp, view, B1, reach)
  local GL = require("src.colosseum.plus.spire.GlassLook")
  local MM = require("src.colosseum.render.ModelMesh")
  local st = M.stats
  st.groups, st.single, st.skipped = 0, 0, 0
  local c0 = f.camTarget or { 0, 0, 0 }
  local vpm, vm = MM.mul4(vp, M.R), MM.mul4(view, M.R)
  local opts = { flipY = -1, texMatrix = true, noSort = true, noCull = true }
  local function one(a)
    if not M.reflects(a) or (a.x - c0[1]) ^ 2 + (a.z - c0[3]) ^ 2 >= reach * reach then return end
    if M.hangs(a) or M.behind(view, a.x, -(a.y or 0), a.z) or not M.seen(B1, view, a, true) then st.skipped = st.skipped + 1; return end
    GL.drawMirrored(a, vp, view, M.R); st.single = st.single + 1
  end
  local done = {}
  local bs = B1 and not B1.OFF and B1.state
  if bs and bs.f == f then
    for _, g in ipairs(bs.groups) do
      if not g.dead and g.obj and g.obj.mesh and M.kindOf(g.members) == "all" then
        local b = g.box
        if b and B1.visible and not B1.visible(vm, b) then st.skipped = st.skipped + 1; done[g] = true -- (vm x the box = the mirrored box)
        else
          local ok = pcall(drawGroup, g, vpm, vm, opts)
          if ok then done[g] = true; st.groups = st.groups + 1 end
        end
      end
    end
  end
  if f.player and not f.playerHidden then one(f.player) end
  for _, n in ipairs(f.npcs) do
    local g = rawget(n, "_b1")
    if not (g and done[g]) then one(n) end
  end
end

return M
