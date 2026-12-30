-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- BLACK / WHITE'S SEE-THROUGH PICTURES: lamp halos, light cones, the shadows
-- under houses and rocks, foam, mist, the soft edge of snow.  -- bwlight2
--
-- The mesh shader cuts a picture at half: a texel is drawn or it is not. A
-- Castelia street lamp's halo came out as hard-edged cards, and every shadow
-- under a building (texels of 73 out of 255) as nothing at all. MEASURED over
-- an import: 2,622 of the buildings' 9,131 pictures and 2,611 of the maps'
-- 22,206 hold texels in between.
--
-- THE DS decides texel by texel: a solid one is drawn and writes depth; one
-- that lets something through is drawn AFTER everything solid, blended, and
-- writes none. A material whose own polygon alpha is below 31 is all of the
-- second kind. So Gen4Model draws such a shape's solid texels with the rest
-- and leaves the others to the end of the pass (`begin` / `finish`): what
-- stands behind a halo is there before the halo is laid over it.
--
-- Only these games' maps ask for it (`of`); every other game is drawn as it was.

local Assets = require("src.render.Assets")

local M = {}

M.ENABLED = true

local kinds = {}
Assets.register(function() kinds = {} end)

-- A mostly solid picture with fewer than this share of half-clear texels (a
-- cliff's or a road's worn edge) stays with the cut: its second draw would
-- cost as much as the first and show next to nothing.
M.FEW = 0.06

-- scan(rgba) -> nil (every texel solid or empty), "clear" (no solid one),
-- "mixed": from a picture's RGBA bytes
function M.scan(bytes)
  local half, solid, all = 0, 0, #bytes / 4
  local byte = string.byte
  for i = 4, #bytes, 4 do
    local a = byte(bytes, i)
    if a == 255 then solid = solid + 1
    elseif a > 0 then half = half + 1 end
  end
  if half == 0 then return nil end
  if solid == 0 then return "clear" end
  if half < all * M.FEW and solid > all / 2 then return nil end
  return "mixed"
end

function M.kind(path)
  if type(path) ~= "string" then return nil end
  local known = kinds[path]
  if known == nil then
    known = false
    if Assets.exists(Assets.resolve(path)) then
      local ok, found = pcall(function() return M.scan(Assets.imageData(path):getString()) end)
      known = ok and found or false
    end
    kinds[path] = known
  end
  return known or nil
end

-- PLATINUM, HEARTGOLD AND SOULSILVER: a material's own alpha was read, handed
-- on by Gen4Ground and then dropped by Gen4Model, so only what is named `kage`
-- was ever see-through: ponds (22 of 31), ice, sea and the soft shades under
-- tables and trees were painted solid -- 163 of Platinum's 188 such terrain
-- shapes, 196 of HeartGold's 333. Those are now drawn as the DS does, after
-- the solid ones; their pictures stay with the cut, and `kage` as it was. -- bwlight3
M.DS4 = true

-- of(def, path, alpha, material) -> how a shape of this map is drawn, nil = as ever
function M.of(def, path, alpha, material)
  if M.ENABLED and M.DS4 and def and not def.gen5 and def.generation == 4 then -- bwlight3
    local a = tonumber(alpha) or 31
    if a <= 0 or a >= 31 or tostring(material or ""):lower():find("kage", 1, true) then return nil end
    return "clear"
  end
  if not (M.ENABLED and def and def.gen5) then return nil end
  alpha = tonumber(alpha) or 31
  if alpha <= 0 then return nil end
  if alpha < 31 then return "clear" end
  return M.kind(path)
end

-- a shape's polygon alpha. These games' imports leave out only a full one, so
-- a shadow without one is not guessed to be faint as well (Gen4Model.shapeAlpha)
function M.alpha(def, alpha)
  if alpha == nil and M.ENABLED and def and def.gen5 then return 31 end
  return alpha
end

-- ---- what is left to the end of a pass ----------------------------------

local list, pool, count, open = {}, {}, 0, false

function M.begin(def)
  count, open = 0, (M.ENABLED and def and (def.gen5 or M.DS4 and def.generation == 4)) and true or false -- (4: bwlight3)
end

-- add(model, ground, ...) -> true when the pass will draw it later
function M.add(model, ground, viewProjection, pose, materials, spread, turn, tint)
  if not open then return false end
  count = count + 1
  local e = pool[count]
  if not e then e = {} pool[count] = e end
  e.model, e.ground, e.at, e.vp, e.pose, e.materials, e.spread, e.turn, e.tint =
    model, ground and 0 or 1, count, viewProjection, pose, materials, spread, turn, tint
  -- how far its middle is from the eye (an orthographic matrix ends in 1: its depth)
  local w = viewProjection[16]
  e.far = (w == 1 and viewProjection[13] == 0 and viewProjection[14] == 0) and viewProjection[12] or w
  return true
end

-- the ground's first, then what stands on it, the farthest first
local function before(a, b)
  if a.ground ~= b.ground then return a.ground < b.ground end
  if a.ground == 1 and a.far ~= b.far then return a.far > b.far end
  return a.at < b.at
end

function M.finish()
  if not open then return 0 end
  open = false
  for i = 1, count do list[i] = pool[i] end
  for i = count + 1, #list do list[i] = nil end
  table.sort(list, before)
  local Model = require("src.render.Gen4Model")
  local turn, tint = Model.placeTurn, Model.drawTint
  Model.softOnly = true
  for i = 1, count do
    local e = list[i]
    Model.placeTurn, Model.drawTint = e.turn, e.tint
    local ok, err = pcall(e.model.draw, e.model, e.vp, e.pose, e.materials, nil, e.spread)
    if not ok then
      Model.softOnly = nil
      Model.placeTurn, Model.drawTint = turn, tint
      error(err, 0)
    end
  end
  Model.softOnly = nil
  Model.placeTurn, Model.drawTint = turn, tint
  return count
end

-- ---- pictures that face the camera --------------------------------------

-- facing(yaw, pitch, turn) -> billboardOf(matrix, yOnly) for Gen4Nsbmd.pose.
-- The DS puts the camera's own axes in the place of a node's (0x07 all three,
-- 0x08 only about the upright): a halo seen from above leans back with the
-- view, a gym's rock only turns. `turn`: the building's own, degrees.
function M.facing(yaw, pitch, turn)
  local t = math.rad(turn or 0)
  local ct, st = math.cos(t), math.sin(t)
  local cy, sy, cp, sp = math.cos(yaw), math.sin(yaw), math.cos(pitch), math.sin(pitch)
  -- a way in the world as one in the building's own space (Gen4Ground.placement)
  local function own(x, y, z) return { ct * x - st * z, y, st * x + ct * z } end
  local right = own(cy, 0, sy)
  local up, back = own(sy * sp, cp, -cy * sp), own(-sy * cp, sp, cy * cp)
  local flat = own(-sy, 0, cy)
  return function(m, yOnly)
    local function size(c) return math.sqrt(m[c] ^ 2 + m[c + 4] ^ 2 + m[c + 8] ^ 2) end
    local a, b, c = size(1), size(2), size(3)
    local u, k = up, back
    if yOnly then u, k = { 0, 1, 0 }, flat end
    return { right[1] * a, u[1] * b, k[1] * c, m[4],
             right[2] * a, u[2] * b, k[2] * c, m[8],
             right[3] * a, u[3] * b, k[3] * c, m[12], 0, 0, 0, 1 }
  end
end

return M
