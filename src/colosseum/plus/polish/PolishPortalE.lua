-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH E (2026-12-21, user: "the doorways are proper doorways ... no warp along a blank wall"): a VISIBLE
-- DOORWAY on any wall of a + room, where polish/PolishExit's `mouths` only stand on north walls. Visual only, added to
-- the dressed mesh (hm/HmGround.dressParts, one "-- polishE" line); the door's trigger and collision stay the room's own.
--
--   ground.portalsE = { { x, z, y?, w?, h?, face = 0 | 90 | 180 | 270, depth?, frame?, fillH?, s?, tint?, kind = "rock" | "steel" } }
--     (x, z) = the middle of the opening at the wall's face; `face` = the way the opening LOOKS (into the room):
--     0 = toward +z (a door in a north wall), 90 = toward +x (west wall), 270 = toward -x (east wall), 180 = toward -z.
--     rock:  rough jambs, a lintel and shoulders, a short tunnel behind darkening to black (a cave mouth / mine adit)
--     steel: a squared frame (posts, a header with a hazard band, a sill), a dark recess and a lit strip over it (a
--            hatchway for the labs / stations / hulls)
-- Every picture is a disc atlas sub-rectangle BY REFERENCE (hm/HmDress.resolve) through the room's own surfaces.

local M = {}
M.stats = { builds = 0, portals = 0, tris = 0 }
local max = math.max

-- local (u along the wall, v out of the wall into the room, y) -> world, for a portal at (cx, cz) looking `face`
local function mapper(cx, cz, face)
  face = (face or 0) % 360
  if face == 90 then return function(u, v) return cx + v, cz - u end, { 0, 0, -1 }, { 1, 0, 0 } end
  if face == 270 then return function(u, v) return cx - v, cz + u end, { 0, 0, 1 }, { -1, 0, 0 } end
  if face == 180 then return function(u, v) return cx - u, cz - v end, { -1, 0, 0 }, { 0, 0, -1 } end
  return function(u, v) return cx + u, cz + v end, { 1, 0, 0 }, { 0, 0, 1 }
end

function M.extend(f, def, parts)
  local list = def and def.portalsE
  if type(list) ~= "table" or #list == 0 or type(parts) ~= "table" then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local Models = require("src.colosseum.plus.hm.HmModels")
  local PH = require("src.colosseum.plus.polish.PolishHall")
  local recs = {}
  for k, v in pairs(def.dress or {}) do recs[k] = v end
  for k, v in pairs((def.terrain and def.terrain.surfaces) or {}) do recs[k] = v end
  for k, v in pairs((def.polish and def.polish.surfaces) or {}) do recs[k] = v end
  for k, v in pairs((def.polish and def.polish.hall and def.polish.hall.surfaces) or {}) do recs[k] = v end
  local S, BUF, ORDER = {}, {}, {}
  local function buf(name)
    if BUF[name] then return BUF[name], S[name] end
    if S[name] == nil then S[name] = (recs[name] and D.resolve(f, recs[name])) or false end
    if not S[name] then return nil end
    BUF[name] = Models.buf()
    ORDER[#ORDER + 1] = name
    return BUF[name], S[name]
  end
  local function pick(...)
    for _, n in ipairs({ ... }) do local B, Sf = buf(n); if B then return B, Sf end end
    return nil
  end
  local tris = 0
  for _, k in ipairs(list) do
    local cx, cz, y = k.x or k[1], k.z or k[2], k.y or 0
    local w, h, dp = k.w or 30, k.h or 30, k.depth or 16
    local fw = k.frame or 7
    local P, U, V = mapper(cx, cz, k.face)
    local steel = k.kind == "steel"
    local B, Sf
    if k.s then B, Sf = pick(k.s, "wall") elseif steel then B, Sf = pick("trim", "band", "wall") else B, Sf = pick("rock", "wall", "bank") end
    local function box(u0, y0, v0, u1, y1, v1, tint)
      if not B then return end
      local x0, z0 = P(u0, v0)
      local x1, z1 = P(u1, v1)
      tris = tris + PH.box(B, Sf, x0, y0, z0, x1, y1, z1, tint or k.tint)
    end
    -- the frame stands OUT of the wall's face (v = 0) by dp; the recess is inside it, black at the wall (as PolishExit's mouths)
    if steel then
      box(-w / 2 - fw, y, 0, -w / 2, y + h + 2, dp)                   -- posts
      box(w / 2, y, 0, w / 2 + fw, y + h + 2, dp)
      box(-w / 2 - fw - 1, y + h, 0, w / 2 + fw + 1, y + h + 7, dp + 1) -- the header
      box(-w / 2 - fw - 1, y, dp - 4, w / 2 + fw + 1, y + 1.2, dp + 2) -- the sill
      local Bh, Sh = pick("band", "trim")
      if Bh then -- a warning band across the header's face
        local x0, z0 = P(-w / 2 - fw, dp + 1.1)
        local x1, z1 = P(w / 2 + fw, dp + 1.4)
        tris = tris + PH.box(Bh, Sh, x0, y + h + 2, z0, x1, y + h + 5, z1, { 230, 190, 70 })
      end
    else
      box(-w / 2 - fw, y, 0, -w / 2, y + h + 2, dp)                   -- rock jambs, a little irregular
      box(w / 2, y, 0, w / 2 + fw, y + h + 4, dp + 1)
      box(-w / 2 - fw - 2, y + h, 0, w / 2 + fw + 3, y + h + 9, dp + 1.5) -- the lintel
      box(-w / 2 - fw - 5, y, 0, -w / 2 - fw, y + h * 0.55, dp - 3)    -- shoulders
      box(w / 2 + fw, y, 0, w / 2 + fw + 6, y + h * 0.7, dp - 2)
    end
    if k.fillH and k.fillH > h + 7 then box(-w / 2 - fw - 1, y + h + 7, 0, w / 2 + fw + 1, y + k.fillH, dp * 0.5) end -- a wall over the header up to the room's wall height
    -- the recess inside the frame: two side walls, a ceiling, a floor and a black back at the wall, darker with depth
    local Bt, St = pick(steel and "wall" or "rock", "wall")
    if Bt then
      local function at(u, yy, v) local x, z = P(u, v); return { x, yy, z } end
      local function shadeT(t, base) return { base * (1 - t), base * 0.86 * (1 - t), base * 0.76 * (1 - t), 255 } end
      local inV = { -V[1], 0, -V[3] } -- into the wall
      tris = tris + PH.face(Bt, St, at(-w / 2, y, dp), inV, { 0, 1, 0 }, dp, h, { U[1], 0, U[3] }, function(a) return shadeT(a / dp, 80) end)
      tris = tris + PH.face(Bt, St, at(w / 2, y, dp), inV, { 0, 1, 0 }, dp, h, { -U[1], 0, -U[3] }, function(a) return shadeT(a / dp, 80) end)
      tris = tris + PH.face(Bt, St, at(-w / 2, y + h, dp), { U[1], 0, U[3] }, inV, w, dp, { 0, -1, 0 }, function(_, b) return shadeT(b / dp, 60) end)
      tris = tris + PH.face(Bt, St, at(-w / 2, y + 0.15, dp), { U[1], 0, U[3] }, inV, w, dp, { 0, 1, 0 }, function(_, b) return shadeT(b / dp, 100) end)
      tris = tris + PH.face(Bt, St, at(-w / 2, y, 0.3), { U[1], 0, U[3] }, { 0, 1, 0 }, w, h, { V[1], 0, V[3] }, { 0, 0, 0, 255 })
    end
    M.stats.portals = M.stats.portals + 1
  end
  for _, name in ipairs(ORDER) do
    local B = BUF[name]
    if B.n > 0 then parts[#parts + 1] = { verts = B.v, tex = S[name].tex, surface = "polish_portalE_" .. name } end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = tris
  return parts
end

return M
