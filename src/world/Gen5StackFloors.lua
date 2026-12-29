-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- TWO FLOORS ON ONE TILE (Black / White).  -- bwsf1
--
-- Route 11's bridge could not be crossed on foot: 25 tiles where the deck
-- lies over the river path, and the port had only the path. READ FROM THE
-- ROM: a GC chunk has two permission layers, and where both are open ground
-- the field takes, of the two, the one NEAREST THE WALKER'S OWN HEIGHT (ov21
-- 0x218DAEC, see Gen5DragonGym). The importer's grid keeps one record a tile
-- (Gen5Field.mergeLayers), so the other floor was a 20-unit wall
-- (Gen4HeightRule.gen5Blocks) and whoever came along it was stopped.
--
-- The dropped record is not in the cache. What is there tells where it was:
-- the open ground at either end of the crossing, and the map's own MODEL,
-- which has a surface at that height through every tile between. So a tile is
-- given its second floor when it lies on a straight run between two open
-- tiles of one height, stands 20 or more away from it itself, and the model
-- has a surface there at the run's height. Checked against both layers of
-- the ROM for every zone; the tiles where the model has a floor the grid
-- blocks (the bridges' piers) are M.PIERS. A cache that carries the records
-- themselves (`def.gen5Floors2`) is read instead.
--
-- Everybody on such a map has a height of their own (`e.gen5FloorY`), and on
-- a two-floor tile it picks the floor: where they walked in from.

local M = {}

M.ENABLED = true
M.STEP = 20            -- the height rule's own step (Gen4HeightRule.MAX_STEP)
M.LONGEST = 14         -- tiles a run may cross
M.FLAT, M.SLOPED = 6, 3   -- how near the model's surface must lie to the run's height, over a flat tile / a slope
-- zones whose raised pieces are solid (their model has the room's floor
-- under them), or whose floors other code moves
M.SKIP = { [121] = true, [137] = true, [255] = true, [145] = true, [192] = true }
M.PIERS = {
  [107] = "43,18 51,18",
  [113] = "37,36 37,37 37,38",
  [152] = "23,7 32,7 33,7 22,10 23,10 49,11 39,12 46,12 49,12 39,13 46,13 49,13 39,14 23,16 23,17",
  [337] = "50,1 50,3 52,3 41,8 47,8 52,8 41,11 47,11 47,20 54,20 47,22 54,22 47,24 54,24 11,50 19,50",
}
M.PIERS[291], M.PIERS[292], M.PIERS[306] = M.PIERS[107], M.PIERS[113], M.PIERS[337]   -- the same towns' other zones

local function key(x, y) return x .. "," .. y end
local DIRS = { { 1, 0 }, { 0, 1 } }

-- ---- the model's floors -------------------------------------------------

-- the heights a chunk's model has at its 1,024 tiles' centres:
-- { [tile] = { y, ... } }. `slice(at, bytes)` reads the chunk store.
function M.modelFloors(record, slice)
  local out = {}
  local scale = record and record.posScale or 1
  local k = scale / 4096
  local floor, max, min, abs = math.floor, math.max, math.min, math.abs
  for _, sh in ipairs(record and record.shapes or {}) do
    local v, ix = slice(sh.vertexAt, sh.vertexBytes), slice(sh.indexAt, sh.indexBytes)
    if v and ix then
      local X, Y, Z = {}, {}, {}
      for i = 0, sh.vertexCount - 1 do
        local a, b, c, d, e, f = v:byte(i * 16 + 1, i * 16 + 6)
        local x, y, z = a + b * 256, c + d * 256, e + f * 256
        X[i] = (x >= 32768 and x - 65536 or x) * k + 256
        Y[i] = (y >= 32768 and y - 65536 or y) * k
        Z[i] = (z >= 32768 and z - 65536 or z) * k + 256
      end
      for i = 0, sh.triangleCount - 1 do
        local a, b, c, d, e, f = ix:byte(i * 6 + 1, i * 6 + 6)
        a, b, c = a + b * 256, c + d * 256, e + f * 256
        local ax, az, bx, bz, cx, cz = X[a], Z[a], X[b], Z[b], X[c], Z[c]
        local den = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz)
        if abs(den) > 1e-6 then
          for tz = max(0, floor((min(az, bz, cz) - 8) / 16)), min(31, floor((max(az, bz, cz) - 8) / 16) + 1) do
            for tx = max(0, floor((min(ax, bx, cx) - 8) / 16)), min(31, floor((max(ax, bx, cx) - 8) / 16) + 1) do
              local px, pz = tx * 16 + 8 - cx, tz * 16 + 8 - cz
              local p = ((bz - cz) * px + (cx - bx) * pz) / den
              local q = ((cz - az) * px + (ax - cx) * pz) / den
              if p >= -1e-4 and q >= -1e-4 and p + q <= 1.0001 then
                local t = tz * 32 + tx
                local list = out[t]
                if not list then list = {} out[t] = list end
                list[#list + 1] = p * Y[a] + q * Y[b] + (1 - p - q) * Y[c]
              end
            end
          end
        end
      end
    end
  end
  return out
end

-- ---- finding the second floors ------------------------------------------

-- build(def, floorsAt) -> { ["x,y"] = { y = height, beh = behaviour byte } }, count
-- `floorsAt(x, y)`: the model's heights at a tile's centre, or nil
function M.build(def, floorsAt)
  local cells, n = {}, 0
  if type(def.gen5Floors2) == "table" then
    for k, r in pairs(def.gen5Floors2) do cells[k] = { y = r[1], beh = r[2] } n = n + 1 end
    return cells, n
  end
  local w, h = def.width, def.height
  local edits, slopes = def.gen4HeightEdits or {}, def.gen5SlopeTiles or {}
  local blocks, behaviours = def.blocks, def.behaviorCells
  if type(blocks) ~= "string" or not next(edits) then return cells, 0 end
  local piers = {}
  for k in (M.PIERS[tonumber(def.header) or -1] or ""):gmatch("%S+") do piers[k] = true end
  local kind, height = {}, {}   -- 1 flat, 2 slope; the flat height
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local i = y * w + x
      local a, b = blocks:byte(i * 2 + 1, i * 2 + 2)
      if a ~= 255 and not (b and b >= 0x80) then
        local k = key(x, y)
        if slopes[k] then kind[i] = 2 else kind[i], height[i] = 1, tonumber(edits[k]) or 0 end
      end
    end
  end
  local function has(x, y, L, near)
    for _, v in ipairs(floorsAt(x, y) or {}) do if math.abs(v - L) <= near then return true end end
    return false
  end
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local L = height[y * w + x]
      if L then
        for _, d in ipairs(DIRS) do
          local run, ended = {}, nil
          for s = 1, M.LONGEST + 1 do
            local cx, cy = x + d[1] * s, y + d[2] * s
            local i = cy * w + cx
            if cx >= w or cy >= h or not kind[i] or piers[key(cx, cy)] then break end
            if kind[i] == 1 and math.abs(height[i] - L) < M.STEP then ended = i break end
            run[s] = { cx, cy, kind[i] == 2 }
          end
          if ended and run[1] then
            -- slopes only under a deck (Route 13's river bank): with raised
            -- ground beside them they are its stairs, crossed sideways
            local through, sloped, raised = false, false, false
            for _, c in ipairs(run) do
              if c[3] then sloped = true
              else through = true raised = raised or height[c[2] * w + c[1]] > L end
            end
            if sloped and raised then through = false end
            for _, c in ipairs(run) do
              if not through then break end
              if not has(c[1], c[2], L, c[3] and M.SLOPED or M.FLAT) then through = false break end
            end
            if through then
              local beh = type(behaviours) == "string" and behaviours:byte(y * w + x + 1) or 0
              for _, c in ipairs(run) do
                local k = key(c[1], c[2])
                if not cells[k] then cells[k] = { y = L, beh = beh } n = n + 1 end
              end
            end
          end
        end
      end
    end
  end
  return cells, n
end

-- the model's floors under a live map's tile, off its own ground (so a
-- season's swapped chunks answer for themselves)
function M.groundFloors(def, ground)
  local grid, terrain = ground and ground.grid, ground and ground.terrain
  if not (grid and grid.land and terrain and terrain.chunks and ground.slice) then return nil end
  local held = {}
  return function(x, y)
    local gx, gy = x + (def.originX or 0), y + (def.originY or 0)
    local cx, cy = math.floor(gx / 32), math.floor(gy / 32)
    if cx < 0 or cy < 0 or cx >= grid.width or cy >= (grid.height or 0) then return nil end
    local land = grid.land[cy * grid.width + cx + 1]
    if not land then return nil end
    if not held[land] then held[land] = M.modelFloors(terrain.chunks[land], function(at, n) return ground:slice(at, n) end) end
    return held[land][(gy % 32) * 32 + gx % 32]
  end
end

function M.wants(def)
  return M.ENABLED and def and def.gen5 and not def.gen5NoGrid and not def.gen5ChunkScale
    and not M.SKIP[tonumber(def.header) or -1]
end

-- the def's second floors, or nil when it has none. Built once a set of
-- heights: a season's chunks replace the heights table, and are built again.
function M.attach(def, floorsAt)
  if not M.wants(def) then
    if def then def.gen5Stack = nil end
    return nil
  end
  local held = def.gen5StackBuilt
  if held and held.edits == def.gen4HeightEdits and held.slopes == def.gen5SlopeTiles then
    def.gen5Stack = held.any and held or nil
    return def.gen5Stack
  end
  if not (floorsAt or def.gen5Floors2) then return nil end
  local cells, n = M.build(def, floorsAt)
  local S = { cells = cells, any = n > 0, def = def, edits = def.gen4HeightEdits, slopes = def.gen5SlopeTiles }
  def.gen5StackBuilt = S
  def.gen5Stack = S.any and S or nil
  return def.gen5Stack
end

-- ---- which floor --------------------------------------------------------

-- the height of a tile's kept floor as seen from (dx, dy) off its middle
-- (a slope's differs across it)
local function keptY(S, x, y, dx, dy)
  local k = key(x, y)
  if S.def.gen5SlopeTiles and S.def.gen5SlopeTiles[k] then
    local g = S.ground
    return g and g.bwSlopeHeight and g:bwSlopeHeight(x * 16 + 8 + (dx or 0) * 7, y * 16 + 8 + (dy or 0) * 7) or 0, true
  end
  return S.def.gen4HeightEdits and tonumber(S.def.gen4HeightEdits[k]) or 0, false
end

local function sign(v) return v > 0 and 1 or v < 0 and -1 or 0 end

-- somebody at height `y` coming to tile (tx, ty) from (fx, fy): the height
-- they take there, whether it is the second floor, and whether a slope
function M.floorFrom(S, y, fx, fy, tx, ty)
  local kept, sloped = keptY(S, tx, ty, sign(fx - tx), sign(fy - ty))
  local c = S.cells[key(tx, ty)]
  if c and math.abs(c.y - y) < math.abs(kept - y) then return c.y, true, false end
  return kept, false, sloped
end

-- the height somebody stands at, kept on them from step to step: on a
-- two-floor tile it is the floor nearest the one they came from. With no
-- step to go by (set down there) an object has its record's level.
function M.standing(S, e)
  local x, y = e.cellX, e.cellY
  if not (x and y) then return 0 end
  if e.gen5FloorOn == S and e.gen5FloorX == x and e.gen5FloorCY == y then return e.gen5FloorY, e.gen5FloorUp end
  local from, fx, fy
  if e.gen5FloorOn == S and math.abs(e.gen5FloorX - x) + math.abs(e.gen5FloorCY - y) <= 2 then
    fx, fy = e.gen5FloorX, e.gen5FloorCY
    from = e.gen5FloorUp and e.gen5FloorY or keptY(S, fx, fy, sign(x - fx), sign(y - fy))
  end
  local h, second
  if from then h, second = M.floorFrom(S, from, fx, fy, x, y)
  else
    local level = e.def and tonumber(e.def.gen5Level)
    local kept = keptY(S, x, y)
    local c = S.cells[key(x, y)]
    if c and level and math.abs(c.y - level * 16) < math.abs(kept - level * 16) then h, second = c.y, true
    elseif c and e.def and e.def.gen5 and not level and math.abs(c.y) < math.abs(kept) then h, second = c.y, true
    else h, second = kept, false end
  end
  e.gen5FloorOn, e.gen5FloorX, e.gen5FloorCY, e.gen5FloorY, e.gen5FloorUp = S, x, y, h, second
  return h, second
end

-- set somebody down on the second floor of the tile they are on (or not)
function M.put(S, e, second)
  local c = S.cells[key(e.cellX, e.cellY)]
  second = second and c ~= nil
  e.gen5FloorOn, e.gen5FloorX, e.gen5FloorCY = S, e.cellX, e.cellY
  e.gen5FloorY, e.gen5FloorUp = second and c.y or keptY(S, e.cellX, e.cellY), second
end

-- Gen4HeightRule.gen5Blocks on a map with second floors: true / false, or
-- nil where neither tile has one and the rule stands as it was
function M.blocks(S, mover, tx, ty)
  local fk, tk = key(mover.cellX, mover.cellY), key(tx, ty)
  local _, up = M.standing(S, mover)
  if not (S.cells[fk] or S.cells[tk]) then return nil end
  local here, sloped
  if up then here = S.cells[fk].y
  else here, sloped = keptY(S, mover.cellX, mover.cellY, sign(tx - mover.cellX), sign(ty - mover.cellY)) end
  local ahead, _, toSlope = M.floorFrom(S, here, mover.cellX, mover.cellY, tx, ty)
  if sloped or toSlope then return false end
  return math.abs(ahead - here) >= M.STEP
end

-- two people who are not on the same floor, where at least one of them is on
-- a two-floor tile: they neither bump, talk nor see one another
function M.apart(a, b)
  local S = a and b and a.gen5FloorOn
  if not (S and M.ENABLED and S.live) then return false end
  if not (S.cells[key(a.cellX, a.cellY)] or S.cells[key(b.cellX, b.cellY)]) then return false end
  return math.abs(M.standing(S, a) - M.standing(S, b)) >= M.STEP
end

-- ---- drawing ------------------------------------------------------------

M.NEAR = 3
-- the second floor's height at (px, py) when that is where somebody on it
-- stands or steps; nil for everything else, which the kept floor answers
function M.heightAt(S, px, py)
  local x, y = math.floor(px / 16), math.floor(py / 16)
  local c = S.cells[key(x, y)]
  if not c then return nil end
  local ow = S.ow
  if not ow then return nil end
  local function on(e)
    if not (e and e.px and e.cellX) or e.hidden then return nil end
    if math.abs(px - (e.px + (e.shiftPx or 0) + 8)) > M.NEAR or math.abs(py - (e.py + 8)) > M.NEAR then return nil end
    local h, up = M.standing(S, e)
    if e.cellX == x and e.cellY == y then return up end
    if up then h = S.cells[key(e.cellX, e.cellY)].y else h = keptY(S, e.cellX, e.cellY, sign(x - e.cellX), sign(y - e.cellY)) end
    local _, second = M.floorFrom(S, h, e.cellX, e.cellY, x, y)
    return second
  end
  if S.drawing then local up = on(S.drawing) if up ~= nil then return up and c.y or nil end end
  local up = on(ow.player)
  if up ~= nil then return up and c.y or nil end
  for _, e in ipairs(ow.entities or ow.npcs or {}) do
    up = on(e)
    if up ~= nil then return up and c.y or nil end
  end
  return nil
end

-- ---- hooked on by OverworldController.setMap ----------------------------

-- once the map, its people and the player exist. `held`: the save's note of
-- a player on a second floor
function M.sync(ow, held)
  local map, p = ow.map, ow.player
  local def = map and map.def
  -- walked over a zone's border (one matrix, the next tile or the same): the
  -- height is carried, or Route 13's path came up on Lacunosa's bridge
  local old, carried = p and p.gen5FloorOn, nil
  if old and old.def ~= def and def and old.def.layout == def.layout
     and math.abs(p.gen5FloorX + (old.def.originX or 0) - p.cellX - (def.originX or 0))
       + math.abs(p.gen5FloorCY + (old.def.originY or 0) - p.cellY - (def.originY or 0)) <= 2 then
    carried = p.gen5FloorY
  end
  if M.live and M.live.def ~= def then M.live.live, M.live.ow = false, nil end
  M.live = nil
  if not (def and def.gen5) then return nil end
  local ground = map.renderer and map.renderer.gen4Ground
  local S = M.attach(def, M.groundFloors(def, ground))
  if not S then return nil end
  S.ground, S.ow, S.live, M.live = ground, ow, true, S
  if p then
    local second = held and held.map == map.id and held.x == p.cellX and held.y == p.cellY
    local c = S.cells[key(p.cellX, p.cellY)]
    if c and carried and not held then second = math.abs(c.y - carried) < math.abs(keptY(S, p.cellX, p.cellY) - carried) end
    M.put(S, p, second)
    for _, n in ipairs(ow.npcs or {}) do n.gen5FloorOn = nil M.standing(S, n) end
  end
  if map.cellBehaviour and map.gen5StackWrapped ~= S then
    map.gen5StackWrapped = S
    -- what the tile is, for the player: the floor they are on, or would step to
    local function second(x, y)
      local c = S.cells[key(x, y)]
      local me = S.live and S.ow and S.ow.player
      if not (c and me and me.cellX) then return nil end
      local h, up = M.standing(S, me)
      if me.cellX == x and me.cellY == y then return up and c or nil end
      if math.abs(me.cellX - x) + math.abs(me.cellY - y) > 2 then return nil end
      if not up then h = keptY(S, me.cellX, me.cellY, sign(x - me.cellX), sign(y - me.cellY)) end
      local _, to = M.floorFrom(S, h, me.cellX, me.cellY, x, y)
      return to and c or nil
    end
    S.second = second
    local behaviour = map.cellBehaviour
    map.cellBehaviour = function(m, x, y)
      local c = second(x, y)
      if c then return c.beh end
      return behaviour(m, x, y)
    end
  end
  return S
end

-- the save's note, beside the player's place
function M.note(ow)
  local S, p = M.live, ow and ow.player
  if not (S and p and p.cellX and ow.map and ow.map.def == S.def) then return nil end
  local _, up = M.standing(S, p)
  return up and { map = ow.map.id, x = p.cellX, y = p.cellY } or nil
end

return M
