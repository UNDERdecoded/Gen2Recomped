-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 12: THE CAMERA-IN-GEOMETRY GUARD for the assembled + rooms (hm/HmGround). The field camera of
-- a + room had no wall test at all (Field.occ is the disc room's mesh: HmGround.enter clears it), so a zoomed-out or
-- turned camera could sit INSIDE a rock mass / behind a tall wall (the frame showed the rock's inside, the void past the
-- perimeter, or a wall face pressed on the lens). This module answers "where does the line from the target to the eye
-- first enter solid geometry" over the room's own ground record - the wall boxes with their DRAWN heights (the camera
-- cut's shelves: polish/PolishEdge.drawWalls), the perimeter (the camera-side `southH` / the cut south wall), raised
-- levels, and the sculpted rock surface (polish/PolishSculpt.heightAt) - and pulls the eye in before it.
--
-- API (pure; any agent may call it - scene cameras, cutscene cameras, editors):
--   local Guard = require("src.colosseum.plus.polish.PolishCamGuard")
--   Guard.solidAt(def, x, y, z, pad?)            -> true when (x, y, z) (grown by pad u) is inside the room's geometry
--   Guard.firstHit(def, tx, ty, tz, ex, ey, ez, opts?) -> t (0..1 along target -> eye) of the first solid sample, or nil
--       opts = { step = 2 u, pad = 2.5 u (the near plane's reach), skip = 4 u (samples this close to the target are
--       never solid: Wes stands against walls) }
--   Guard.eye(def, tx, ty, tz, ex, ey, ez, opts?) -> ex, ey, ez, t   the eye pulled in to the first hit (minus margin
--       opts.margin = 3 u, never closer than opts.min = 10 u); unchanged + nil when the line is clear
--   Guard.field(f, c, want)  -> want'   Field.lua's follow camera (one "-- polish12" line): the distance pulled in for
--       the + room on screen (hm/HmGround.state); `want` unchanged anywhere else
--   Guard.scene(f, pos, fx, fy, fz) -> pos'  a script / scene camera (field/FieldCutscene C:camera, one line): an eye
--       INSIDE geometry is moved along its view direction (fx, fy, fz) until it is clear (at most 120 u); else unchanged
-- A room opts out with ground.camGuard = false. Not a love.* module (tests run it under plain Lua).

local M = {}
M.stats = { checks = 0, pulled = 0, scene = 0 }
-- rpol1 (ROAD-POLISH r1): the follow camera's pull-in stops MIN_FIELD u from its target (a turned / side camera next to a
-- jump terrace or a room wall was pulled to 10 u - inside Wes, an extreme close-up of his coat). At 36 u Wes (~17.5 u) fills
-- about half the frame height; a wall closer than that is seen through (the game's own rule: back faces are culled).
M.MIN_FIELD = 36

local min, max, sqrt = math.min, math.max, math.sqrt

local function HG() return require("src.colosseum.plus.hm.HmGround") end

-- the solid boxes of a ground def: { x0, z0, x1, z1, y0, y1 } (drawn heights), cached per wall list
local function solids(def)
  local c = def._guard12
  local walls = def.walls or {}
  if c and c.src == walls and c.n == #walls then return c.list end
  local G = HG()
  local list = {}
  local H = def.wallH or (G.WALL_H and G.WALL_H[def.kind or "hall"]) or 34
  local P = def.perim or G.PERIM or 16
  local x0, z0, x1, z1 = def.x0, def.z0, def.x1, def.z1
  local BIG = 4000
  -- the perimeter: the far rock / walls carried out (a camera past them would see the void), the camera side low
  list[#list + 1] = { x0 - BIG, z0 - BIG, x1 + BIG, z0, -100, H }
  list[#list + 1] = { x0 - BIG, z0, x0, z1 + BIG, -100, H }
  list[#list + 1] = { x1, z0, x1 + BIG, z1 + BIG, -100, H }
  local so = G.south and G.south(def)
  if so then -- (an interior's cut south wall: its pieces, the doorways' porches open)
    list[#list + 1] = { 0, 0, 0, 0, 0, 0 }
    for _, pc in ipairs((G.southPieces(def, so))) do list[#list + 1] = { pc[1], z1, pc[2], z1 + (so.porch or 0) + P, -100, so.h or 9 } end
  else
    list[#list + 1] = { x0, z1, x1, z1 + P, -100, def.southH or H }
  end
  local okE, E = pcall(require, "src.colosseum.plus.polish.PolishEdge")
  local okS, Sc = pcall(require, "src.colosseum.plus.polish.PolishSculpt")
  local sculpt = okS and Sc.active(def)
  local drawn = okE and E.drawWalls(def, true) or walls
  for _, w in ipairs(drawn) do list[#list + 1] = { w[1], w[2], w[3], w[4], -100, w[5] or H } end
  for _, l in ipairs(def.levels or {}) do list[#list + 1] = { l[1], l[2], l[3], l[4], -100, l[5] or 30 } end
  -- a 32 u bucket grid over the finite boxes (the four perimeter slabs are tested always)
  local CB, buckets = 32, {}
  for k = 5, #list do
    local bx = list[k]
    for i = math.floor((bx[1] - 4) / CB), math.floor((bx[3] + 4) / CB) do
      for j = math.floor((bx[2] - 4) / CB), math.floor((bx[4] + 4) / CB) do
        local key = i * 65536 + j
        local bk = buckets[key]
        if not bk then bk = {}; buckets[key] = bk end
        bk[#bk + 1] = bx
      end
    end
  end
  local out = { src = walls, n = #walls, list = list, sculpt = sculpt, CB = CB, buckets = buckets }
  def._guard12 = out
  return list, sculpt
end
M.solids = solids

local function inBox(b, x, y, z, pad)
  return x > b[1] - pad and x < b[3] + pad and z > b[2] - pad and z < b[4] + pad and y < b[6] + pad and y > b[5]
end
function M.solidAt(def, x, y, z, pad)
  pad = math.min(pad or 0, 4)
  local list = solids(def)
  for k = 1, 4 do if inBox(list[k], x, y, z, pad) then return true end end
  local c0 = def._guard12
  local bk = c0.buckets[math.floor(x / c0.CB) * 65536 + math.floor(z / c0.CB)]
  if bk then for _, b in ipairs(bk) do if inBox(b, x, y, z, pad) then return true end end end
  local c = def._guard12
  if c and c.sculpt then
    local Sc = require("src.colosseum.plus.polish.PolishSculpt")
    local h = Sc.heightAt(def, x, z)
    if h > 0.5 and y < h + pad then return true end
    if pad > 0 then
      for _, d in ipairs({ { pad, 0 }, { -pad, 0 }, { 0, pad }, { 0, -pad } }) do
        local h2 = Sc.heightAt(def, x + d[1], z + d[2])
        if h2 > 0.5 and y < h2 then return true end
      end
    end
  end
  return false
end

function M.firstHit(def, tx, ty, tz, ex, ey, ez, opts)
  if not def or def.camGuard == false then return nil end
  opts = opts or {}
  local dx, dy, dz = ex - tx, ey - ty, ez - tz
  local L = sqrt(dx * dx + dy * dy + dz * dz)
  if L < 1e-6 then return nil end
  local step = opts.step or math.max(2, L / 80)
  local pad = opts.pad or 2.5
  local skip = opts.skip or 4
  M.stats.checks = M.stats.checks + 1
  local n = math.ceil(L / step)
  local clear = false -- (a hit counts only after a clear sample: Wes in a doorway / against a wall is not "inside")
  for k = 1, n do
    local t = k / n
    if t * L >= skip then
      if M.solidAt(def, tx + dx * t, ty + dy * t, tz + dz * t, pad) then
        if clear then return max(0, (k - 1) / n) end
      else clear = true end
    end
  end
  return nil
end

function M.eye(def, tx, ty, tz, ex, ey, ez, opts)
  local t = M.firstHit(def, tx, ty, tz, ex, ey, ez, opts)
  if not t then return ex, ey, ez, nil end
  opts = opts or {}
  local dx, dy, dz = ex - tx, ey - ty, ez - tz
  local L = sqrt(dx * dx + dy * dy + dz * dz)
  local d = max(opts.min or 10, t * L - (opts.margin or 3))
  local k = min(1, d / L)
  M.stats.pulled = M.stats.pulled + 1
  return tx + dx * k, ty + dy * k, tz + dz * k, t
end

local function roomOf(f)
  local okG, G = pcall(HG)
  local st = okG and G.state
  if not (st and st.f == f and type(st.def) == "table") then return nil end
  if st.def.camGuard == false then return nil end
  return st.def
end
M.roomOf = roomOf

function M.field(f, c, want)
  local def = roomOf(f)
  if not def or type(want) ~= "number" or not c then return want end
  local cp = math.cos(f.camPitch or 0.85)
  local yaw, pitch = f.camYaw or 0, f.camPitch or 0.85
  local ex = c[1] + math.sin(yaw) * cp * want
  local ey = c[2] + math.sin(pitch) * want
  local ez = c[3] + math.cos(yaw) * cp * want
  -- (a still camera asks once: the answer is kept per target / angle / distance, 2 u / 0.01 rad / 4 u steps)
  local key = string.format("%d|%d|%d|%d|%d|%d", math.floor(c[1] / 2), math.floor(c[2] / 2), math.floor(c[3] / 2), math.floor(yaw * 100), math.floor(pitch * 100), math.floor(want / 4))
  local memo = f._guardMemo12
  local t
  if memo and memo.def == def and memo.key == key then t = memo.t
  else t = M.firstHit(def, c[1], c[2], c[3], ex, ey, ez); f._guardMemo12 = { def = def, key = key, t = t } end
  f.camGuarded12 = t ~= nil
  if t then M.stats.pulled = M.stats.pulled + 1; return max(min(want, M.MIN_FIELD), t * want - 3) end -- rpol1: never closer than MIN_FIELD (was 10 u: inside Wes)
  return want
end

function M.scene(f, pos, fx, fy, fz)
  local def = roomOf(f)
  if not def or not pos then return pos end
  if not M.solidAt(def, pos[1], pos[2], pos[3], 1.5) then return pos end
  local l = sqrt((fx or 0) ^ 2 + (fy or 0) ^ 2 + (fz or 0) ^ 2)
  if l < 1e-6 then return { pos[1], pos[2] + 20, pos[3] } end
  fx, fy, fz = fx / l, fy / l, fz / l
  for d = 2, 120, 2 do
    local p = { pos[1] + fx * d, pos[2] + fy * d, pos[3] + fz * d }
    if not M.solidAt(def, p[1], p[2], p[3], 1.5) then M.stats.scene = M.stats.scene + 1; return p end
  end
  return pos
end

return M
