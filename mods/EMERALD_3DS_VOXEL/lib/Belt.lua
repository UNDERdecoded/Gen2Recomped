-- e3ds28: the belt past the last map at its edge's levels -- Emerald 3DS
-- 3410f93's belt-level system (voxel_mesh_builder.c 3700-4668: BorderAt,
-- BeltEdgeLift/Level, BeltCornerLevel, BeltOwnerFind + BeltLookup memo,
-- BeltRebase, VoxelMesh_BeltFill, BorderWaterLevel(Find) + MapSea,
-- FillShift, VoxelMesh_BorderLevel(Find), BeltRamp, BeltSideLevel,
-- BeltFaceUV, BeltStand, EmitBorderNorth, BeltSolid, BeltStepFaceUV,
-- EmitBorderSteps, VoxelMesh_EmitBorder; voxel_relief.c VoxelRelief_EdgeFill /
-- _EdgeFillAt / _CellLift / _CellShift / _FaceTile; voxel_world.c
-- VoxelWorld_BorderMetatile / _BorderIsWater and the patched fieldmap.c's
-- CameraBorderAt / CameraBorderOf (0005-port-hooks.patch: border phases).
--
-- Each belt cell has an owner: the outdoor map whose edge it goes on from
-- (the nearest, but in the corner two maps make, the one whose edge stands
-- lower there), and stands at that edge's level: a belt of land at the edge
-- cell's outer side (ramps followed point by point), a belt of water level
-- with the owner's sea, a fill from relief_fixes.json "edges" (the EDGE
-- table) at its own height.  Steps along the belt get faces (the owner's
-- cliff, its commonest cut wall), steps up from the cell north a wall.
--
-- Pure: it reads a world W (Belt.world builds one from Render's instance
-- list; tests build their own) and emits quads through `out`.  Levels and
-- shifts are over the current map's base (instance 1), as upstream's are
-- over instance 0's.  E3DS_BELT28=0: Builder.belt's old flat belt (A/B);
-- E3DS_BORDEREDGE28=0: upstream's settings.txt voxel_border_edge=0 (the
-- belt of land back at the base, fills still at their heights).

local V = ...

local Belt = {}

local floor = math.floor

Belt.COURSES = 2              -- VOXEL_BORDER_COURSES
local SECONDARY_ID = 0x200    -- VOXEL_BELT_SECONDARY_ID (NUM_METATILES_IN_PRIMARY)
local SEA_SEARCH = 12         -- VOXEL_BORDER_SEA_SEARCH
local CORNER_REACH = 16       -- VOXEL_BELT_CORNER_REACH
local SIDE = 5                -- VOXEL_RELIEF_SIDE

function Belt.on() return os.getenv("E3DS_BELT28") ~= "0" end
function Belt.followsEdge() return os.getenv("E3DS_BORDEREDGE28") ~= "0" end

-- e3dsin1: a room (voxel_world.c: indoor = MAP_TYPE_INDOOR || MAP_TYPE_SECRET_BASE).
-- The engine's map data names the types without the prefix ("INDOOR",
-- "SECRET_BASE"), so the old test never matched: every room got the belt,
-- its black border blocks stood round it at the edge's level -- a black
-- wall south of the room over its front rows, and black blocks through the
-- side walls (flickering where their faces met).  Upstream: no belt indoors.
-- Belt.E3DSIN1 = false (or E3DS_IN1=0): the old test.
Belt.E3DSIN1 = os.getenv("E3DS_IN1") ~= "0"
function Belt.indoorType(t)
  if t == "MAP_TYPE_INDOOR" or t == "MAP_TYPE_SECRET_BASE" then return true end
  if not Belt.E3DSIN1 then return false end
  return t == "INDOOR" or t == "SECRET_BASE"
end

-- ------------------------------------------------------------ the world --

local function u16(s, o) return s:byte(o + 1) + s:byte(o + 2) * 256 end

-- W from Render's list ({ inst, ox, oy, dy, dz }, current map first).
-- hooks: water(inst, metatile) -> bool (the map's behaviour is water),
-- treePart(metatile) -> part (the current map's tree sprites, -1 none).
function Belt.world(list, hooks)
  local Data = V.require("Data")
  local W = { insts = {}, hooks = hooks, follows = Belt.followsEdge() }
  for i, e in ipairs(list) do
    local inst = e.inst
    local def = inst.map and inst.map.def or {}
    local L = Data.layouts and Data.layouts[inst.layout] or {}
    local g, n = tostring(def.id or ""):match("^MAP_G(%d+)_N(%d+)$")
    local border
    if type(def.border) == "string" and #def.border >= 8 then
      border = { [0] = u16(def.border, 0), u16(def.border, 2), u16(def.border, 4), u16(def.border, 6) }
    end
    local layout = inst.layout
    W.insts[i] = {
      inst = inst, x = e.ox or 0, y = e.oy or 0, w = inst.width or 0, h = inst.height or 0,
      layout = layout, id = g and (tonumber(g) * 256 + tonumber(n)) or 65535,
      indoor = Belt.indoorType(def.mapType),                         -- e3dsin1 (was the MAP_TYPE_ names only)
      prim = L.primary, sec = L.secondary, border = border,
      -- (Lua places a neighbour at its base plus the seam's dy / dz: its
      -- VoxelRelief_Base in the current map's frame, per axis)
      base = (inst.base or 0) + (e.dy or 0), zbase = (inst.base or 0) + (e.dz or 0),
      beltN = inst.relief and inst.relief.belt or 0,
      trees = inst.usesTrees and true or false,
      cell = function(lx, ly) return Data.reliefCell(layout, lx, ly) end,
      block = function(lx, ly) return inst.block and inst.block(lx, ly) end,
      fills = Data.relief and Data.relief.edges and Data.relief.edges[layout] or nil,
      face = Data.faceTile and Data.faceTile(layout) or -1,
    }
  end
  return Belt.prepare(W)
end

-- the phases (UpdateCameraMaps: maps with the same border block take the
-- phase of the lowest map id among them) and the memo tables
function Belt.prepare(W)
  W.ring = W.insts[1]
  W.memo, W.sea, W.meta = {}, {}, {}
  if W.follows == nil then W.follows = true end
  for _, I in ipairs(W.insts) do
    I.phaseX, I.phaseY = I.x, I.y
    local anchor = I.id
    if I.border then
      for _, K in ipairs(W.insts) do
        local b = K.border
        if K.id < anchor and b and b[0] == I.border[0] and b[1] == I.border[1]
           and b[2] == I.border[2] and b[3] == I.border[3] then
          anchor, I.phaseX, I.phaseY = K.id, K.x, K.y
        end
      end
    end
  end
  return W
end

local function key(x, y) return (y + 4096) * 8192 + (x + 4096) end

local function instanceAt(W, x, y)
  for _, I in ipairs(W.insts) do
    if x >= I.x and y >= I.y and x < I.x + I.w and y < I.y + I.h then return I end
  end
  return nil
end
Belt.instanceAt = instanceAt

local function cellOf(I, x, y) return I.cell(x - I.x, y - I.y) end

-- VoxelRelief_CellLift / CellShift (the cell's middle point, tiles)
local function cellLift(I, x, y)
  local g = cellOf(I, x, y)
  return g and g[12] / 16 or 0
end
local function cellShift(I, x, y)
  local _, d = cellOf(I, x, y)
  return d and d[12] / 16 or 0
end

-- VoxelMesh_Classify(x, y) == VOXEL_SHAPE_WATER
local function isWater(W, x, y)
  local I = instanceAt(W, x, y)
  if not I then return false end
  local id = I.block(x - I.x, y - I.y)
  return id ~= nil and W.hooks.water(I, id) and true or false
end

-- VoxelRelief_EdgeFill / _EdgeFillAt (edges: 1 west, 2 east, 4 north, 8 south)
local function edgeFill(I, edge, along, index)
  local list = I.fills
  if not list then return nil end
  for _, e in ipairs(list) do
    if e.edge == edge and not (e.first >= 0 and (along < e.first or along > e.last)) then
      return { metatile = e.metatiles[index + 1], water = floor(e.flags / 2 ^ (4 + index)) % 2 == 1,
               hasTop = floor(e.flags / 2) % 2 == 1, top = e.top }
    end
  end
  return nil
end

local function edgeFillAt(I, x, y)
  if not I or I.indoor or I.w <= 0 or I.h <= 0 or not I.fills then return nil end
  local lx, ly = x - I.x, y - I.y
  local cx = lx < 0 and 0 or (lx >= I.w and I.w - 1 or lx)
  local cy = ly < 0 and 0 or (ly >= I.h and I.h - 1 or ly)
  local index = (lx % 2) + (ly % 2) * 2
  local f
  if lx < 0 then f = edgeFill(I, 1, cy, index); if f then return f end end
  if lx >= I.w then f = edgeFill(I, 2, cy, index); if f then return f end end
  if ly < 0 then f = edgeFill(I, 4, cx, index); if f then return f end end
  if ly >= I.h then f = edgeFill(I, 8, cx, index); if f then return f end end
  return nil
end
Belt.edgeFillAt = edgeFillAt

-- ------------------------------------------------------------ the owner --

-- BeltEdgeLift: the edge cell's outer side where the belt touches it
local function edgeLift(I, x, y, ex, ey)
  local g = cellOf(I, ex, ey)
  if not g then return cellLift(I, ex, ey) end
  local top
  if y ~= ey then
    local r = y < ey and 0 or (SIDE - 1) * SIDE
    local low, high = g[r], g[r]
    for i = 1, SIDE - 1 do
      local v = g[r + i]
      if v < low then low = v end
      if v > high then high = v end
    end
    top = x < ex and g[r] or (x > ex and g[r + SIDE - 1] or (low < high and low or high))
  else
    top = g[(SIDE - 1) * SIDE + (x < ex and 0 or SIDE - 1)]
  end
  return top / 16
end

local function edgeLevel(I, x, y, ex, ey) return I.base + edgeLift(I, x, y, ex, ey) end

-- BeltCornerLevel: returns level, kept
local function cornerLevel(I, x, y, ex, ey)
  local f = edgeFillAt(I, x, y)
  if not f then return edgeLevel(I, x, y, ex, ey), false end
  if not f.hasTop or f.water then return edgeLevel(I, x, y, ex, ey), true end
  return I.base + f.top / 16, false
end

local function ownerFind(W, x, y)
  local best, bestD, bestX, bestY = {}, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }
  for _, I in ipairs(W.insts) do
    if not I.indoor and I.w > 0 and I.h > 0 then
      local ex = x < I.x and I.x or (x >= I.x + I.w and I.x + I.w - 1 or x)
      local ey = y < I.y and I.y or (y >= I.y + I.h and I.y + I.h - 1 or y)
      local dx, dy = x - ex, y - ey
      local d = dx * dx + dy * dy
      for k = 1, 3 do
        if not ((k == 2 and dx ~= 0) or (k == 3 and dy ~= 0)) then
          local b = best[k]
          if not (b and (d > bestD[k] or (d == bestD[k] and I.layout > b.layout))) then
            best[k], bestD[k], bestX[k], bestY[k] = I, d, ex, ey
          end
        end
      end
    end
  end
  if not best[1] then return nil, 0, 0 end
  local pick = 1
  local reach = CORNER_REACH * CORNER_REACH
  local lowest, measured, kept = 0, false, false
  for k = 2, 3 do
    if best[k] and best[k] ~= best[1] and bestD[k] <= reach and not kept then
      local skip = false
      if not measured then
        lowest, kept = cornerLevel(best[1], x, y, bestX[1], bestY[1])
        measured = true
        if kept then skip = true end
      end
      if not skip then
        local level = cornerLevel(best[k], x, y, bestX[k], bestY[k])
        if level < lowest - 1 / 32 or (k == 2 and level <= lowest + 1 / 32) then
          lowest, pick = level, k
        end
      end
    end
  end
  return best[pick], bestX[pick], bestY[pick]
end

-- BeltLookup: the cell's memo entry, nil with no map at all
local function lookup(W, x, y)
  if not W.ring then return nil end
  local k = key(x, y)
  local m = W.memo[k]
  if m then return m end
  m = {}
  m.owner, m.ex, m.ey = ownerFind(W, x, y)
  m.fill = m.owner and edgeFillAt(m.owner, x, y) or nil
  W.memo[k] = m
  return m
end

-- VoxelMesh_BeltOwner
function Belt.owner(W, x, y)
  local m = lookup(W, x, y)
  if not m then return nil, 0, 0 end
  return m.owner, m.ex, m.ey
end

local function rebase(W, owner)
  local ring = W.ring
  if owner == ring or not ring then return 0, 0 end
  return owner.base - ring.base, owner.zbase - ring.zbase
end

-- VoxelMesh_BeltFill: the owner's fill, where the current atlas holds it
local function beltFill(W, x, y)
  local ring = W.ring
  if not ring or ring.indoor then return nil end
  local m = lookup(W, x, y)
  if not m or not m.fill then return nil end
  local owner, f = m.owner, m.fill
  if owner == ring then return f end
  if owner.prim == ring.prim and (f.metatile < SECONDARY_ID or owner.sec == ring.sec) then return f end
  return nil
end
Belt.fill = beltFill

-- CameraBorderDrawable
local function drawable(W, I)
  local ring = W.ring
  local b = I.border
  if not b or I.prim ~= ring.prim then return false end
  if I.sec == ring.sec then return true end
  for i = 0, 3 do if b[i] % 1024 >= SECONDARY_ID then return false end end
  return true
end

local function phased(I, x, y)
  return I.border[(x - I.phaseX) % 2 + ((y - I.phaseY) % 2) * 2] % 1024
end

-- VoxelWorld_BorderMetatile: the fill, else the owner's border, else the
-- nearest drawable map's (CameraBorderAt), phased as fieldmap.c phases it
function Belt.metatile(W, x, y)
  local ring = W.ring
  if not ring then return -1 end
  local k = key(x, y)
  local m = W.meta[k]
  if m then return m end
  local f = beltFill(W, x, y)
  if f then m = f.metatile
  else
    local owner = Belt.owner(W, x, y)
    if owner and drawable(W, owner) then m = phased(owner, x, y)
    else
      local best, bestD
      for _, I in ipairs(W.insts) do
        if drawable(W, I) then
          local dx, dy = 0, 0
          if x < I.x then dx = I.x - x elseif x >= I.x + I.w then dx = x - (I.x + I.w - 1) end
          if y < I.y then dy = I.y - y elseif y >= I.y + I.h then dy = y - (I.y + I.h - 1) end
          local d = dx * dx + dy * dy
          if not best or d < bestD or (d == bestD and I.id < best.id) then best, bestD = I, d end
        end
      end
      best = best or ring
      m = best.border and phased(best, x, y) or -1
    end
  end
  W.meta[k] = m
  return m
end

-- VoxelWorld_BorderIsWater
local function borderIsWater(W, x, y)
  local m = Belt.metatile(W, x, y)
  return m >= 0 and not W.ring.indoor and W.hooks.water(W.ring, m) and true or false
end

-- MapSea: the map's lowest water cell under its base
local function mapSea(W, I)
  local s = W.sea[I]
  if s == nil then
    s = false
    local low = 0
    for y = I.y, I.y + I.h - 1 do
      for x = I.x, I.x + I.w - 1 do
        if instanceAt(W, x, y) == I and isWater(W, x, y) then
          local lift = cellLift(I, x, y)
          if lift < low then low, s = lift, { x, y } end
        end
      end
    end
    W.sea[I] = s
  end
  if not s then return nil end
  return s[1], s[2]
end

local function waterFind(W, x, y)
  local ring = W.ring
  if not ring or ring.indoor or ring.beltN ~= 0 or not borderIsWater(W, x, y) then return nil end
  local owner, ex, ey = Belt.owner(W, x, y)
  if not owner then return nil end
  local rb, rz = rebase(W, owner)
  local f = beltFill(W, x, y)
  if f and f.hasTop then return f.top / 16 + rb, cellShift(owner, ex, ey) + rz end
  local level, shift = rb, rz
  if not isWater(W, ex, ey) then
    local alongY = x < owner.x or x >= owner.x + owner.w
    for k = 1, SEA_SEARCH do
      local ax, ay = alongY and ex or ex - k, alongY and ey - k or ey
      local bx, by = alongY and ex or ex + k, alongY and ey + k or ey
      if instanceAt(W, ax, ay) == owner and isWater(W, ax, ay) then ex, ey = ax, ay; break end
      if instanceAt(W, bx, by) == owner and isWater(W, bx, by) then ex, ey = bx, by; break end
    end
  end
  if not isWater(W, ex, ey) then
    local sx, sy = mapSea(W, owner)
    if sx then ex, ey = sx, sy end
  end
  if isWater(W, ex, ey) then
    level = cellLift(owner, ex, ey) + rb
    shift = cellShift(owner, ex, ey) + rz
  end
  return level, shift
end

-- BorderWaterLevel: level, shift of a belt of water, or nil
function Belt.water(W, x, y)
  local m = lookup(W, x, y)
  if not m then return waterFind(W, x, y) end
  if m.water == nil then
    local l, s = waterFind(W, x, y)
    m.water = l and { l, s } or false
  end
  if m.water then return m.water[1], m.water[2] end
  return nil
end

-- FillShift
local function fillShift(owner, y, ex, ey, top)
  local g = cellOf(owner, ex, ey)
  local shift = cellShift(owner, ex, ey)
  if not g or ey ~= y then return shift end
  local low, high = g[0], g[0]
  for i = 1, SIDE * SIDE - 1 do
    if g[i] < low then low = g[i] end
    if g[i] > high then high = g[i] end
  end
  if low == high or top < low or top > high then return shift end
  return shift + (top - g[2 * SIDE + 2]) / 16
end

local function landFind(W, x, y)
  local ring = W.ring
  if not ring or ring.indoor or ring.beltN ~= 0 or instanceAt(W, x, y) then return false, 0, 0 end
  local owner, ex, ey = Belt.owner(W, x, y)
  if not owner then return false, 0, 0 end
  local rb, rz = rebase(W, owner)
  local f = beltFill(W, x, y)
  if f and f.hasTop and not f.water then
    return true, f.top / 16 - Belt.COURSES + rb, fillShift(owner, y, ex, ey, f.top) + rz
  end
  if not W.follows then return false, 0, 0 end
  if isWater(W, ex, ey) then return owner ~= ring, rb, rz end
  local lift = edgeLift(owner, x, y, ex, ey)
  return true, rb + lift, rz + lift
end

-- VoxelMesh_BorderLevel: is, level, shift (0, 0 where it is not)
function Belt.level(W, x, y)
  local m = lookup(W, x, y)
  if not m then return landFind(W, x, y) end
  if m.land == nil then
    local is, l, s = landFind(W, x, y)
    m.land = { is, l, s }
  end
  return m.land[1], m.land[2], m.land[3]
end

-- BeltRamp: the five points of the edge cell's side, or nil where flat
-- (kept in the cell's memo: each cell is asked again by its neighbours)
local rampFind
function Belt.ramp(W, x, y)
  local m = lookup(W, x, y)
  if not m then return rampFind(W, x, y) end
  if m.ramp == nil then m.ramp = rampFind(W, x, y) or false end
  return m.ramp or nil
end

rampFind = function(W, x, y)
  local ring = W.ring
  if not ring or ring.indoor or ring.beltN ~= 0 or not W.follows or instanceAt(W, x, y) then return nil end
  local owner, ex, ey = Belt.owner(W, x, y)
  if not owner or y == ey or x ~= ex or isWater(W, ex, ey) then return nil end
  local f = beltFill(W, x, y)
  if f and f.hasTop and not f.water then return nil end
  local g = cellOf(owner, ex, ey)
  if not g then return nil end
  local r = y < ey and 0 or (SIDE - 1) * SIDE
  local rb = rebase(W, owner)
  local out, varies = {}, false
  for i = 0, SIDE - 1 do
    if g[r + i] ~= g[r] then varies = true end
    out[i] = rb + g[r + i] / 16
  end
  return varies and out or nil
end

-- BeltSideLevel
local function sideLevel(W, x, y, east, level)
  local r = Belt.ramp(W, x, y)
  if r then return r[east and SIDE - 1 or 0] end
  return level
end

-- BeltStand: the courses a cell stands over its level
function Belt.stand(W, x, y)
  local ring = W.ring
  if not ring or not ring.trees then return Belt.COURSES end
  local f = beltFill(W, x, y)
  if f and f.hasTop and not f.water then return Belt.COURSES end
  return W.hooks.treePart(Belt.metatile(W, x, y)) >= 0 and Belt.COURSES or 0
end

-- TreeBeltAt
function Belt.treeAt(W, x, y)
  local ring = W.ring
  return ring ~= nil and instanceAt(W, x, y) == nil and ring.trees
         and W.hooks.treePart(Belt.metatile(W, x, y)) >= 0
end

local function solid(W, x, y)
  return Belt.treeAt(W, x, y) and 0 or Belt.stand(W, x, y)
end

-- BorderAt: a cell no map covers (an indoor map's VOID never reaches here:
-- the belt is not built round one)
local function borderAt(W, x, y) return instanceAt(W, x, y) == nil end

-- ------------------------------------------------------------ the faces --
-- out: uv(metatile) -> u0, v0, u1, v1 or nil; quad(a, b, c, d) with
-- { x, h, z, u, v, shade }; shades = { top, south, north, west, east }

-- BeltFaceUV: the owner's cliff (its commonest cut wall)
local function faceUV(W, out, x, y)
  local ring = W.ring
  if not ring or beltFill(W, x, y) then return nil end
  local owner = Belt.owner(W, x, y)
  if not owner or owner.prim ~= ring.prim then return nil end
  local face = owner.face or -1
  if face < 0 or (face >= SECONDARY_ID and owner.sec ~= ring.sec) then return nil end
  return out.uv(face)
end

-- BeltStepFaceUV: a fill's step down west / east of its map, the map's face
local function stepFaceUV(W, out, x, y)
  local f = beltFill(W, x, y)
  if not f or not f.hasTop or f.water then return nil end
  local owner, ex, ey = Belt.owner(W, x, y + 1)
  if not owner or ey ~= y + 1 or (x >= owner.x and x < owner.x + owner.w)
     or instanceAt(W, ex, ey) ~= owner then return nil end
  local id = owner.block(ex - owner.x, ey - owner.y)
  if not id then return nil end
  return out.uv(id)
end

local function top(out, x, z, h, u0, v0, u1, v1, s)
  out.quad({ x, h, z, u0, v0, s }, { x + 1, h, z, u1, v0, s }, { x + 1, h, z + 1, u1, v1, s }, { x, h, z + 1, u0, v1, s })
end
local function south(out, x, z, y0, y1, u0, v0, u1, v1, s)
  out.quad({ x, y0, z + 1, u0, v1, s }, { x + 1, y0, z + 1, u1, v1, s }, { x + 1, y1, z + 1, u1, v0, s }, { x, y1, z + 1, u0, v0, s })
end
local function west(out, x, z, y0, y1, u0, v0, u1, v1, s)
  out.quad({ x, y0, z, u0, v1, s }, { x, y0, z + 1, u1, v1, s }, { x, y1, z + 1, u1, v0, s }, { x, y1, z, u0, v0, s })
end
local function east(out, x, z, y0, y1, u0, v0, u1, v1, s)
  out.quad({ x + 1, y0, z + 1, u0, v1, s }, { x + 1, y0, z, u1, v1, s }, { x + 1, y1, z, u1, v0, s }, { x + 1, y1, z + 1, u0, v0, s })
end

-- EmitBorderNorth
local function borderNorth(W, out, x, y, low, lowShift, tp, shift, u0, v0, u1, v1, fu0, fv0, fu1, fv1)
  local S = out.shades
  local c = Belt.stand(W, x, y - 1)
  local za, zb = y + lowShift, y + shift
  if tp - low < 1 / 16 or zb <= za then return end
  local band = floor(low)
  while band < tp do
    local h0, h1 = math.max(low, band), math.min(tp, band + 1)
    if h1 > h0 then
      local va, vb = fv1 + (fv0 - fv1) * (h0 - band), fv1 + (fv0 - fv1) * (h1 - band)
      out.quad({ x + 1, h0, zb, fu0, va, S[3] }, { x, h0, zb, fu1, va, S[3] },
               { x, h1, zb, fu1, vb, S[3] }, { x + 1, h1, zb, fu0, vb, S[3] })
    end
    band = band + 1
  end
  local row = floor(za)
  while row < zb do
    local p0, p1 = math.max(za, row), math.min(zb, row + 1)
    if p1 > p0 then
      local a, b = v0 + (v1 - v0) * (p0 - row), v0 + (v1 - v0) * (p1 - row)
      out.quad({ x, low, p0, u0, a, S[1] }, { x + 1, low, p0, u1, a, S[1] },
               { x + 1, low, p1, u1, b, S[1] }, { x, low, p1, u0, b, S[1] })
    end
    row = row + 1
  end
  for side = 0, 1 do
    local cx = x + side
    if instanceAt(W, x + (side == 1 and 1 or -1), y) then
      if side == 1 then
        out.quad({ cx, low - c, za, u0, v1, S[1] }, { cx, low - c, zb, u1, v1, S[1] },
                 { cx, low, zb, u1, v0, S[1] }, { cx, low, za, u0, v0, S[1] })
      else
        out.quad({ cx, low - c, zb, u1, v1, S[1] }, { cx, low - c, za, u0, v1, S[1] },
                 { cx, low, za, u0, v0, S[1] }, { cx, low, zb, u1, v0, S[1] })
      end
    end
  end
end

-- EmitBorderSteps
local DIRS = { { 0, 1 }, { 1, 0 }, { -1, 0 } }
local function borderSteps(W, out, x, y, level, shift)
  local S = out.shades
  local u0, v0, u1, v1 = out.uv(Belt.metatile(W, x, y))
  if not u0 then return end
  local fu0, fv0, fu1, fv1 = u0, v0, u1, v1
  local stand, sol = Belt.stand(W, x, y), solid(W, x, y)
  local faced = false
  for d = 1, 3 do
    local nx, ny = x + DIRS[d][1], y + DIRS[d][2]
    if not instanceAt(W, nx, ny) then
      local tp = level
      local other = Belt.water(W, nx, ny)
      if not other then
        local _, l = Belt.level(W, nx, ny)
        other = l
        if d ~= 1 then
          other = sideLevel(W, nx, ny, d == 3, other)
          tp = sideLevel(W, x, y, d == 2, tp)
        end
        other = other + solid(W, nx, ny)
        tp = tp + sol
      end
      if other < tp - 0.05 then
        if not faced then
          faced = true
          local a, b, c, e = faceUV(W, out, x, y)
          if a then fu0, fv0, fu1, fv1 = a, b, c, e else fu0, fv0, fu1, fv1 = u0, v0, u1, v1 end
        end
        if d == 1 then
          local su0, sv0, su1, sv1 = stepFaceUV(W, out, x, y)
          local z = y + shift + 1
          if su0 then
            out.quad({ x, other, z, su0, sv1, S[1] }, { x + 1, other, z, su1, sv1, S[1] },
                     { x + 1, tp, z, su1, sv0, S[1] }, { x, tp, z, su0, sv0, S[1] })
          else
            south(out, x, y + shift, other, tp, fu0, fv0, fu1, fv1, S[2])
          end
        elseif d == 2 then
          east(out, x, y + shift, other, tp, fu0, fv0, fu1, fv1, S[5])
        else
          west(out, x, y + shift, other, tp, fu0, fv0, fu1, fv1, S[4])
        end
      end
    end
  end
  if not instanceAt(W, x, y - 1) then
    local low, otherShift
    local wl, ws = Belt.water(W, x, y - 1)
    if wl then low, otherShift = wl, ws
    else
      local _, l, s = Belt.level(W, x, y - 1)
      low, otherShift = l + Belt.stand(W, x, y - 1), s
    end
    if not faced and level + stand - low >= 1 / 16 and shift > otherShift then
      local a, b, c, e = faceUV(W, out, x, y)
      if a then fu0, fv0, fu1, fv1 = a, b, c, e else fu0, fv0, fu1, fv1 = u0, v0, u1, v1 end
    end
    borderNorth(W, out, x, y, low, otherShift, level + stand, shift, u0, v0, u1, v1, fu0, fv0, fu1, fv1)
  end
end

-- EmitSeamSkirt's belt half (voxel_mesh_builder.c 1281-1418): a map's edge
-- lowered under the belt beside it (north, west, east) is closed by a wall
-- of the edge cell's own drawing from the edge, point by point, up to the
-- belt's level; south, beside a belt of trees, the edge's drawing goes on
-- up to the belt.  Built here in the current map's frame (each map's
-- heights over its base plus its rebase) for every map whose tilesets are
-- the current map's (the belt's atlas).  out.tileUV(I, x, y) -> the cell's uv.
local SKIRT_DIRS = { [0] = { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }
function Belt.skirts(W, out)
  local ring = W.ring
  if not ring or ring.indoor or ring.beltN ~= 0 then return end
  local S = out.shades
  local last = SIDE - 1
  for _, I in ipairs(W.insts) do
    if not I.indoor and I.prim == ring.prim and I.sec == ring.sec then
      local rb, rz = rebase(W, I)
      local function emit(a, b, c, d)
        out.quad({ a[1], a[2] + rb, a[3] + rz, a[4], a[5], a[6] }, { b[1], b[2] + rb, b[3] + rz, b[4], b[5], b[6] },
                 { c[1], c[2] + rb, c[3] + rz, c[4], c[5], c[6] }, { d[1], d[2] + rb, d[3] + rz, d[4], d[5], d[6] })
      end
      for y = I.y, I.y + I.h - 1 do
        for x = I.x, I.x + I.w - 1 do
          if x == I.x or y == I.y or x == I.x + I.w - 1 or y == I.y + I.h - 1 then
            local u0, v0, u1, v1, uv = nil, nil, nil, nil, false
            local wx = x
            for d = 0, 3 do
              local nx, ny = x + SKIRT_DIRS[d][1], y + SKIRT_DIRS[d][2]
              if not (nx >= I.x and ny >= I.y and nx < I.x + I.w and ny < I.y + I.h) and not instanceAt(W, nx, ny) then
                if d ~= 1 then
                  local belt = ring.base - I.base
                  local beltZ = belt
                  local grid, depth = cellOf(I, x, y)
                  local wl, ws = Belt.water(W, nx, ny)
                  if wl then belt = belt + wl
                  else
                    local is, l = Belt.level(W, nx, ny)
                    if is then belt = belt + l end
                  end
                  local footH, footZ, along = {}, {}, {}
                  local lowest = belt
                  for k = 0, last do
                    local i = d == 0 and k or (k * SIDE + (d == 2 and 0 or last))
                    along[k] = k / last
                    footH[k] = (grid and grid[i] or 0) / 16
                    footZ[k] = y + (d == 0 and 0 or along[k]) + (depth and depth[i] or 0) / 16
                    if footH[k] < lowest then lowest = footH[k] end
                  end
                  if lowest < belt - 0.05 then
                    if not uv then u0, v0, u1, v1 = out.tileUV(I, x, y); uv = true end
                    if not u0 then break end
                    for k = 0, last - 1 do
                      local hA, hB = belt - footH[k], belt - footH[k + 1]
                      local fA, fB = hA < 1 and hA or 1, hB < 1 and hB or 1
                      if not (hA <= 0.05 and hB <= 0.05) then
                        if d == 0 then
                          local xa, xb = wx + along[k], wx + along[k + 1]
                          local ua, ub = u0 + (u1 - u0) * along[k], u0 + (u1 - u0) * along[k + 1]
                          emit({ xa, footH[k], footZ[k], ua, v0 + (v1 - v0) * fA, S[2] },
                               { xb, footH[k + 1], footZ[k + 1], ub, v0 + (v1 - v0) * fB, S[2] },
                               { xb, belt, y + beltZ, ub, v0, S[2] }, { xa, belt, y + beltZ, ua, v0, S[2] })
                        else
                          local za, zb = y + along[k] + beltZ, y + along[k + 1] + beltZ
                          local va, vb = v0 + (v1 - v0) * along[k], v0 + (v1 - v0) * along[k + 1]
                          if d == 2 then
                            emit({ wx, belt, zb, u0, vb, S[5] }, { wx, belt, za, u0, va, S[5] },
                                 { wx, footH[k], footZ[k], u0 + (u1 - u0) * fA, va, S[5] },
                                 { wx, footH[k + 1], footZ[k + 1], u0 + (u1 - u0) * fB, vb, S[5] })
                          else
                            emit({ wx + 1, belt, za, u1, va, S[4] }, { wx + 1, belt, zb, u1, vb, S[4] },
                                 { wx + 1, footH[k + 1], footZ[k + 1], u1 - (u1 - u0) * fB, vb, S[4] },
                                 { wx + 1, footH[k], footZ[k], u1 - (u1 - u0) * fA, va, S[4] })
                          end
                        end
                      end
                    end
                  end
                elseif Belt.treeAt(W, nx, ny) then
                  local oursH, ours = cellOf(I, x, y)
                  if oursH then
                    local belt = (ring.base - I.base) * 16
                    local beltZ = y + 1 + belt / 16
                    local is, l = Belt.level(W, nx, ny)
                    if is then belt = belt + l * 16 end
                    if not uv then u0, v0, u1, v1 = out.tileUV(I, x, y); uv = true end
                    if not u0 then break end
                    local lr = last * SIDE
                    for k = 0, last - 1 do
                      local hA, hB = oursH[lr + k], oursH[lr + k + 1]
                      local zA = y + 1 + (ours and ours[lr + k] or 0) / 16
                      local zB = y + 1 + (ours and ours[lr + k + 1] or 0) / 16
                      local xa, xb = wx + k / last, wx + (k + 1) / last
                      local ua, ub = u0 + (u1 - u0) * k / last, u0 + (u1 - u0) * (k + 1) / last
                      if not (belt - hA < 1 and belt - hB < 1) then
                        emit({ xa, hA / 16, zA, ua, v1, S[1] }, { xb, hB / 16, zB, ub, v1, S[1] },
                             { xb, belt / 16, beltZ, ub, v0, S[1] }, { xa, belt / 16, beltZ, ua, v0, S[1] })
                      end
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
  end
end

-- VoxelMesh_EmitBorder over x0 <= x < x1, y0 <= y < y1 (trees are the
-- caller's: Belt.treeAt cells, at Belt.level)
function Belt.emit(W, out, x0, y0, x1, y1)
  local ring = W.ring
  if not ring or ring.indoor then return end
  local S = out.shades
  local drawn = ring.beltN
  for y = y0, y1 - 1 do
    for x = x0, x1 - 1 do
      if borderAt(W, x, y) then
        local m = Belt.metatile(W, x, y)
        local courses = drawn > 0 and drawn or Belt.stand(W, x, y)
        local wx, wz = x, y + drawn
        local wl, ws = Belt.water(W, x, y)
        if wl then
          local u0, v0, u1, v1 = out.uv(m)
          if u0 then top(out, wx, wz + ws, wl, u0, v0, u1, v1, S[1]) end
        else
          local is, edge, edgeShift = Belt.level(W, x, y)
          if is then borderSteps(W, out, x, y, edge, edgeShift) end
          wz = wz + edgeShift
          local lift = edge
          if not (ring.trees and W.hooks.treePart(m) >= 0) then
            local s = not borderAt(W, x, y + 1) or Belt.water(W, x, y + 1) ~= nil
            local e = not borderAt(W, x + 1, y) or Belt.water(W, x + 1, y) ~= nil
            local w = not borderAt(W, x - 1, y) or Belt.water(W, x - 1, y) ~= nil
            local u0, v0, u1, v1 = out.uv(Belt.metatile(W, x, (drawn > 0 or courses == 0) and y or y - courses + 1))
            if u0 then
              local ramp = drawn == 0 and Belt.ramp(W, x, y) or nil
              if ramp then
                local step = 1 / (SIDE - 1)
                for i = 0, SIDE - 2 do
                  local xa, xb = wx + step * i, wx + step * (i + 1)
                  local ua, ub = u0 + (u1 - u0) * step * i, u0 + (u1 - u0) * step * (i + 1)
                  local ha, hb = ramp[i], ramp[i + 1]
                  out.quad({ xa, courses + ha, y + ha, ua, v0, S[1] }, { xb, courses + hb, y + hb, ub, v0, S[1] },
                           { xb, courses + hb, y + 1 + hb, ub, v1, S[1] }, { xa, courses + ha, y + 1 + ha, ua, v1, S[1] })
                end
              else
                top(out, wx, wz, courses + lift, u0, v0, u1, v1, S[1])
              end
            end
            if drawn == 0 and (s or e or w) then
              for h = 0, courses - 1 do
                local fu0, fv0, fu1, fv1 = out.uv(Belt.metatile(W, x, y - h))
                if fu0 then
                  local yb, yt = h + lift, h + 1 + lift
                  if s then south(out, wx, wz, yb, yt, fu0, fv0, fu1, fv1, S[2]) end
                  if e then east(out, wx, wz, yb, yt, fu0, fv0, fu1, fv1, S[5]) end
                  if w then west(out, wx, wz, yb, yt, fu0, fv0, fu1, fv1, S[4]) end
                end
              end
            end
          end
        end
      end
    end
  end
end

return Belt
