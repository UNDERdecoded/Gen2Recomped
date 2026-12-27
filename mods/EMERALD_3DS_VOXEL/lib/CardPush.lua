-- e3ds24: walkers' cards pushed in front of furniture (Emerald 3DS 3410f93   -- e3ds24
-- voxel_entities.c ModelPush / PushCompute, voxel_building.c CollectFronts /
-- FrontCellAt / VoxelBuildings_FrontAt, voxel_sprite_slots.c
-- VoxelSlots_ModelFacePush).
--
-- Furniture against a room's back wall is modelled from its drawing, and the
-- drawing comes forward of the wall: half a cell, to the middle of the cell
-- before it, where a walker's card stands (a Pokemon Center's PC two pixels
-- past it).  Card and model front then share a depth, or the card is behind,
-- and the model hid the walker standing in front of it - the nurse behind
-- her counter, someone seated at a table, the player at the PC.  Upstream
-- brings the card along the line of sight to a pixel in front of the model's
-- face, looked for under either edge of the card a quarter tile up; a face
-- more than half a tile past the feet is not furniture's front.  A card in a
-- model's cell with no such face comes a pixel forward.  Not on a deck (a
-- bridge's walkers stand on the model).  Env A/B switch: E3DS_PUSH24=0.

local V = ...
local Data = V.require("Data")
local Bin = V.require("Bin")

local CardPush = {}
local floor = math.floor

CardPush.CLEAR = 1 / 16          -- VOXEL_CARD_CLEAR: one sprite pixel
CardPush.MAX = 0.5               -- VOXEL_MODEL_PUSH_MAX
CardPush.HEIGHT = 0.25           -- VOXEL_MODEL_PUSH_HEIGHT
local SLACK = 1 / 256            -- VOXEL_FACE_SLACK

-- CollectFronts: the upright faces looking south in cell (x, y) of the
-- instance's layout that cross `height` above the model's base: { lo, hi, z }
-- in the instance's cells; every live model reaching the cell.
function CardPush.collect(layout, x, y, height, block)
  local B = Data.buildings
  local out = {}
  if not B then return out end
  local F, verts = Bin.float, B.verts
  for _, p in ipairs(Data.placements(layout) or {}) do
    local pm = B.pageModels[p.pageModel]
    local m = pm and B.models[pm.model]
    local lx, ly = x - p.x, y - p.y
    if m and lx >= 0 and ly >= 0 and lx < m.w and ly < m.h and Data.placementLive(p, block) then
      local north = ly
      for t = 0, floor(m.count / 3) - 1 do
        local o = (m.first + t * 3) * 6
        local ax, ay, az = F(verts, o), F(verts, o + 1), F(verts, o + 2)
        local bx, by, bz = F(verts, o + 6), F(verts, o + 7), F(verts, o + 8)
        local cx, cy, cz = F(verts, o + 12), F(verts, o + 13), F(verts, o + 14)
        local y0, y1 = math.min(ay, by, cy), math.max(ay, by, cy)
        -- upright, in the cell, at the height; looking south (winds outwards)
        if az == bz and az == cz and az >= north - 0.01 and az <= north + 1.01 and y0 <= height and y1 >= height
           and (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) > 0 then
          local lo, hi = math.min(ax, bx, cx) + p.x, math.max(ax, bx, cx) + p.x
          local z = p.y + az
          local merged = false
          for _, f in ipairs(out) do
            if f[3] == z and lo <= f[2] and hi >= f[1] then
              if lo < f[1] then f[1] = lo end
              if hi > f[2] then f[2] = hi end
              merged = true
              break
            end
          end
          if not merged then out[#out + 1] = { lo, hi, z } end
        end
      end
    end
  end
  return out
end

-- FrontCellAt's cache, kept on the instance (a live setmetatile starts it again)
local function fronts(inst, x, y)
  local c = inst.e3ds24Fronts
  if not c or c.seen ~= inst.patchSeen then
    c = { seen = inst.patchSeen }
    inst.e3ds24Fronts = c
  end
  local key = y * 1024 + x
  local f = c[key]
  if not f then
    f = CardPush.collect(inst.layout, x, y, CardPush.HEIGHT, inst.block)
    c[key] = f
  end
  return f
end

-- VoxelBuildings_FrontAt: the southmost face across [x0, x1], or nil
function CardPush.frontAt(faces, x0, x1)
  local z
  for _, f in ipairs(faces) do
    if not (f[1] >= x1 or f[2] <= x0) and (z == nil or f[3] > z) then z = f[3] end
  end
  return z
end

-- VoxelSlots_ModelFacePush
function CardPush.facePush(front, cz, clear, maxFace)
  if front + clear <= cz then return nil end           -- already in front of it
  local ahead = front - cz
  if ahead > maxFace + SLACK then return nil end       -- past the walker's own cell
  return ahead + clear
end

local function cellOwned(inst, x, y)
  return Data.buildingCell(inst.layout, x, y, 0, function() return false end) ~= nil
end

-- the instance under current-map cell (x, y) and the cell in its own grid
local function instanceAt(list, x, y)
  for _, e in ipairs(list) do
    local i = e.inst
    local lx, ly = x - (e.ox or 0), y - (e.oy or 0)
    if i and lx >= 0 and ly >= 0 and lx < (i.width or 0) and ly < (i.height or 0) then return e, lx, ly end
  end
  return nil
end

-- ModelPush: how far a card standing at (cx, cz) (current map's cells, the
-- feet), halfW tiles each side, comes towards the camera; 0 none.
function CardPush.model(list, cx, cz, halfW)
  if os.getenv("E3DS_PUSH24") == "0" or not Data.buildings then return 0 end
  local CLEAR = CardPush.CLEAR
  local y = floor(cz)
  local left, right = cx - halfW + CLEAR, cx + halfW - CLEAR
  local push = 0
  local e0, fx, fy = instanceAt(list, floor(cx), y)
  if e0 and Data.deckAt(e0.inst.layout, fx, fy) then return 0 end   -- up on a deck: nothing before it
  for x = floor(left), floor(right) do
    local e, lx, ly = instanceAt(list, x, y)
    if e then
      local inst, ox, oy = e.inst, e.ox or 0, e.oy or 0
      local need = 0
      local front = CardPush.frontAt(fronts(inst, lx, ly), left - ox, right - ox)
      local faced = front and CardPush.facePush(front + oy, cz, CLEAR, CardPush.MAX)
      if faced then need = faced elseif cellOwned(inst, lx, ly) then need = CLEAR end
      if need > push then push = need end
    end
  end
  return push
end

-- ----------------------------------------------------- doorways (e3ds24) --
-- voxel_entities.c DoorLight / FindDoorWall / VoxelBuildings_DoorWall: a
-- walker in a doorway's column darkens from 1 to VOXEL_DOOR_DARK over the
-- half tile before the door's wall and is gone, shadow and all, once
-- through it.  Upstream does it while the game shows a door's open frame
-- (field_door.c); this engine has no Gen 3 door animation, so every
-- animated-door cell (behaviour 0x69) counts as a doorway: walking in, the
-- walker fades into the dark; coming out, they come out of it.  The door's
-- open frame itself is not drawn (no frame to draw).  E3DS_DOOR24=0 off.
CardPush.DOOR_DEPTH, CardPush.DOOR_DUSK, CardPush.DOOR_DARK = 0.03, 0.5, 0.35
local DOOR_BEHAVIOUR = 0x69

-- the door wall's z in cell (x, y) of the instance (instance cells), or
-- false: not a door
local function doorAt(inst, x, y)
  local c = inst.e3ds24Doors
  if not c or c.seen ~= inst.patchSeen then
    c = { seen = inst.patchSeen }
    inst.e3ds24Doors = c
  end
  local key = y * 1024 + x
  local z = c[key]
  if z == nil then
    z = false
    local map = inst.map
    local okB, b = pcall(map.cellBehaviour, map, x, y)
    if okB and b == DOOR_BEHAVIOUR then
      z = y + 1                                          -- flat: the cell's south edge
      if cellOwned(inst, x, y) then                      -- upright: the model's wall, half a tile up
        local f = CardPush.frontAt(CardPush.collect(inst.layout, x, y, 0.5, inst.block), x + 0.49, x + 0.51)
        if f then z = f end
      end
    end
    c[key] = z
  end
  return z
end

-- DoorLight: 1 out of every doorway, 0 through one
function CardPush.doorLight(list, cx, cz)
  if os.getenv("E3DS_DOOR24") == "0" then return 1 end
  local x, light = floor(cx), 1
  for y = floor(cz) - 1, floor(cz) do
    local e, lx, ly = instanceAt(list, x, y)
    local z = e and doorAt(e.inst, lx, ly)
    if z then
      z = z + (e.oy or 0)
      if cz >= y and cz < z + CardPush.DOOR_DEPTH + CardPush.DOOR_DUSK then
        if cz <= z + CardPush.DOOR_DEPTH then return 0 end
        local t = (cz - z - CardPush.DOOR_DEPTH) / CardPush.DOOR_DUSK
        t = CardPush.DOOR_DARK + (1 - CardPush.DOOR_DARK) * t
        if t < light then light = t end
      end
    end
  end
  return light
end

return CardPush
