-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- FLOORS THAT ONLY EXIST AS RAILS, ON MAPS THAT HAVE A GRID (Black / White):
-- Village Bridge (zone 255) and the Pokemon League's ramps (zone 137).  -- bwvb1
-- The same fault as Celestial Tower's stairs (Gen5TowerStairs), fixed the same
-- way: at run time, from the cache's own gen5_rails, so no re-import.
--
-- VILLAGE BRIDGE. READ FROM THE ROM (Black and White identical): the bridge is
-- rail file 12 (attributes: file 29), one straight line west to east up to 17
-- lanes wide, climbing 0 / 32 / 64 / 96 and down again. The grid under it is the river and
-- the banks. The two meet where the grid's 0xA3 columns stand: x 7 at the west
-- end and x 88 at the east, rows 29..34. Six houses open onto it, their warps
-- placed on the rail six lanes north of its middle.
-- Gen5Field opened the rail's middle line as flat floor (all of row 32, over
-- the river's water too): a path one tile wide at height 0, with no floor in
-- front of the houses. Here row 32 is the ground's again and the deck is a
-- second floor over it. Who is on it carries `gen5Flight` (the mark
-- Gen5TowerStairs uses, so Collision and the talk check keep the two apart).
--
-- THE LEAGUE. Rail file 4: four one-lane ramps from the hall to the Elite
-- Four's doors (16 -> 64 and 16 -> 32, a door part of the way up each), and a
-- ring behind the doors that is blocked all along. The port had the ramps flat
-- and the ring open. Here the ramps have the rail's height and what lies past
-- a door is a wall.

local TS = require("src.world.Gen5TowerStairs")

local M = {}

M.ENABLED = true
M.BRIDGE = 255
M.LEAGUE = 137

-- the deck's open rows: { first x, last x, first row, last row }, from the
-- rail's attributes (a lane is a row, a rail step the column its point is in)
M.DECK = {
  { 8, 10, 29, 34 }, { 11, 14, 27, 35 }, { 15, 15, 27, 36 }, { 16, 17, 24, 40 }, { 18, 21, 27, 35 },
  { 22, 22, 27, 36 }, { 23, 24, 24, 40 }, { 25, 29, 27, 35 }, { 30, 30, 28, 34 }, { 31, 38, 28, 35 },
  { 39, 39, 29, 34 }, { 40, 53, 28, 35 }, { 54, 54, 29, 34 }, { 55, 64, 28, 35 }, { 65, 65, 28, 34 },
  { 66, 66, 28, 35 }, { 67, 70, 27, 35 }, { 71, 72, 24, 40 }, { 73, 77, 27, 35 }, { 78, 79, 24, 40 },
  { 80, 84, 27, 35 }, { 85, 87, 29, 34 },
}
-- the two ends: the ground's column, the deck's beside it, the rows they join on
M.ENDS = { { ground = 7, deck = 8 }, { ground = 88, deck = 87 } }
M.END_ROWS = { 29, 34 }
M.LINE_ROW, M.TRUE_ROW = 32, 31   -- the row the importer rewrote, and the one beside it that reads the same on the cartridge
M.NEAR = 3

local function key(x, y) return x .. "," .. y end

local function generated(name)
  local G = package.loaded["src.core.Game"]
  local held = G and G.data and rawget(G.data, name)
  if type(held) == "table" then return held end
  local ok, t = pcall(require, "data.generated." .. name)
  return ok and t or nil
end

function M.floorOf(def)
  if not (M.ENABLED and def and def.gen5) then return nil end
  local h = tonumber(def.header)
  return h == M.BRIDGE and "bridge" or h == M.LEAGUE and "league" or nil
end

local function setCell(s, i, size, bytes) return s:sub(1, i * size) .. bytes .. s:sub((i + 1) * size + 1) end

local function railOf(def, rails)
  rails = rails or generated("gen5_rails")
  local file = def.gen5Rail and def.gen5Rail.file
  local rail = rails and file and (rails[file] or rails[tostring(file)])
  return rail and rail.points and rail.lines and rail or nil
end

-- ---- Village Bridge -----------------------------------------------------

-- the deck's height at a world x: the rail's points, joined
function M.deckY(F, px)
  local p = F.profile
  if px <= p[1][1] then return p[1][2] end
  for i = 2, #p do
    local a, b = p[i - 1], p[i]
    if px <= b[1] then return a[2] + (b[2] - a[2]) * (px - a[1]) / math.max(b[1] - a[1], 1) end
  end
  return p[#p][2]
end

local function endAt(x, y, side)
  if y < M.END_ROWS[1] or y > M.END_ROWS[2] then return nil end
  for _, e in ipairs(M.ENDS) do if e[side] == x then return e end end
end

local function attachBridge(def, rail)
  local F = { cells = {}, doors = {}, profile = {}, def = def, deck = true }
  for _, p in pairs(rail.points) do F.profile[#F.profile + 1] = { p.x, p.y } end
  if #F.profile < 2 then return nil end
  table.sort(F.profile, function(a, b) return a[1] < b[1] end)
  for _, s in ipairs(M.DECK) do
    for x = s[1], s[2] do for y = s[3], s[4] do F.cells[key(x, y)] = true end end
  end
  for i, w in ipairs(def.warps or {}) do if w.rail then F.doors[key(w.x, w.y)] = i end end
  local w = def.width
  local from, to = M.TRUE_ROW * w, M.LINE_ROW * w
  def.blocks = def.blocks:sub(1, to * 2) .. def.blocks:sub(from * 2 + 1, (from + w) * 2) .. def.blocks:sub((to + w) * 2 + 1)
  if type(def.behaviorCells) == "string" then
    def.behaviorCells = def.behaviorCells:sub(1, to) .. def.behaviorCells:sub(from + 1, from + w) .. def.behaviorCells:sub(to + w + 1)
  end
  def.gen5Deck = F
  def.gen4CollisionHook = function(_, x, y, mover) return M.collides(F, x, y, mover) end
  def.gen4StepHook = function(ow, x, y) return M.step(ow, F, x, y) end
  def.gen5HeightHook = function(px, py) return M.heightAt(F, px, py) end
  return F
end

-- true = a wall, false = open whatever the tile says, nil = the tile decides
function M.collides(F, x, y, mover)
  if mover and mover.gen5Flight then
    if F.cells[key(x, y)] then return false end
    local e = mover == M.player and endAt(x, y, "ground")
    return not (e and mover.cellX == e.deck and mover.cellY == y)
  end
  local e = mover and mover == M.player and not mover.surfing and endAt(x, y, "deck")
  if e and mover.cellX == e.ground and mover.cellY == y then return false end
  -- a person below while the player is up: `sync`'s map answers for the deck
  if F.under and mover and mover ~= M.player and M.player and M.player.gen5Flight == F then return not F.under(x, y) end
  return nil
end

-- the save's note of who stands on the deck: Celestial Tower's own field
local function remember(ow, on)
  local G = package.loaded["src.core.Game"]
  local save = G and G.save
  if not save then return end
  local p = ow.player
  save.gen5TowerFlight = on and p and { map = ow.map and ow.map.id, x = p.cellX, y = p.cellY } or nil
end

function M.step(ow, F, x, y)
  local p = ow.player
  if not p then return false end
  if p.gen5Flight then
    if endAt(x, y, "ground") and not F.cells[key(x, y)] then p.gen5Flight = nil end
  elseif endAt(x, y, "deck") then
    p.gen5Flight = F -- (the ground is walled there: only the way up leads to it)
  end
  remember(ow, p.gen5Flight ~= nil)
  return false
end

-- the deck's height under (px, py) where the player on it stands; its people
-- carry theirs as a lift (`sync`), everybody else is on the ground
function M.heightAt(F, px, py)
  local p = M.player
  if not (p and p.gen5Flight == F and p.px) then return nil end
  if math.abs(px - (p.px + (p.shiftPx or 0) + 8)) > M.NEAR or math.abs(py - (p.py + 8)) > M.NEAR then return nil end
  return M.deckY(F, px)
end

local function bridgeArrival(def, F, x, y, facing, boot, held, surfing)
  local k = key(x, y)
  if F.doors[k] then return x, y, facing, true end
  local open = TS.groundOpen(def, x, y)
  if not boot then return x, y, facing, not open and F.cells[k] == true end
  if held and held.map == def.id and held.x == x and held.y == y and F.cells[k] then return x, y, facing, true end
  if open and surfing then return x, y, facing, false end
  -- A SAVE MADE ON THE OLD PATH (row 32: in the banks' walls, on the river, or
  -- on a strip of bank under the bridge): that path was the bridge, so the
  -- player is on it
  local joined
  for _, e in ipairs(M.ENDS) do
    local reach = TS.floorCells(def, e.ground, M.TRUE_ROW)
    if reach[k] and not (def.behaviorCells and def.behaviorCells:byte(y * def.width + x + 1) == 0x3F) then joined = true end
  end
  if joined then return x, y, facing, false end
  if y == M.LINE_ROW and F.cells[k] then return x, y, facing, true end
  if not open then
    if F.cells[k] then return x, y, facing, true end
    -- the walled exits' own cells: back to the floor beside them
    if y == M.LINE_ROW then
      for d = 1, 3 do
        for _, nx in ipairs({ x + d, x - d }) do if TS.groundOpen(def, nx, y) then return nx, y, facing, false end end
      end
    end
  end
  return x, y, facing, false
end

local function syncBridge(ow, F, on)
  local p, map = ow.player, ow.map
  M.player = p
  if not p then return end
  p.gen5Flight = on and F or nil
  for _, n in ipairs(ow.npcs or {}) do
    if n.def and n.def.rail and F.cells[key(n.cellX, n.cellY)] then
      n.gen5Flight = F
      local edits = F.def.gen4HeightEdits or {}
      n.spriteOffset = { lift = M.deckY(F, n.cellX * 16 + 8) - (tonumber(edits[key(n.cellX, n.cellY)]) or 0), gen4Stand = true }
    end
  end
  if map.warpAtCell and not map.gen5DeckWrapped then
    map.gen5DeckWrapped = true
    -- what is underfoot and ahead of a player on the deck is the deck's
    local function up() return M.player and M.player.gen5Flight == F end
    local warpAt, behaviour, water, blocked = map.warpAtCell, map.cellBehaviour, map.isWaterCell, map.gen4TerrainBlocked
    map.warpAtCell = function(m, x, y)
      if up() ~= (F.doors[key(x, y)] ~= nil) then return nil end
      return warpAt(m, x, y)
    end
    -- (a door's walk-out asks this: Gen5BuildingAnim.exitDoor)
    local walkable = map.isWalkableCell
    if walkable then
      F.under = function(x, y) return walkable(map, x, y) end
      map.isWalkableCell = function(m, x, y) if up() then return F.cells[key(x, y)] == true end return walkable(m, x, y) end
    end
    if behaviour then
      map.cellBehaviour = function(m, x, y) if up() then return 0 end return behaviour(m, x, y) end
    end
    if water then
      map.isWaterCell = function(m, x, y) if up() then return false end return water(m, x, y) end
    end
    if blocked then
      map.gen4TerrainBlocked = function(m, x, y)
        if up() then return not (F.cells[key(x, y)] or endAt(x, y, "ground")) end
        return blocked(m, x, y)
      end
    end
  end
  remember(ow, p.gen5Flight ~= nil)
end

-- ---- the League's ramps -------------------------------------------------

-- the cells a line crosses, as Gen5Field walked it: f(x, y, t)
local function walkLine(rail, line, f)
  local p, q = rail.points[line.a], rail.points[line.b]
  local steps = math.max(1, math.ceil(math.sqrt((q.x - p.x) ^ 2 + (q.z - p.z) ^ 2) / 4))
  for k = 0, steps do
    local t = k / steps
    f(math.floor((p.x + (q.x - p.x) * t) / 16), math.floor((p.z + (q.z - p.z) * t) / 16), t)
  end
end

local function attachLeague(def, rail)
  local door = {}
  for _, w in ipairs(def.warps or {}) do if w.rail then door[w.rail.line] = w end end
  local F = { ramps = {}, cells = {}, shut = {}, def = def }
  local keep, all = {}, {}
  for i, line in pairs(rail.lines) do
    local a, b = rail.points[line.a], rail.points[line.b]
    local w = door[i]
    local n = math.max(tonumber(line.raw and line.raw[6]) or 1, 1)
    local flat = a.y == b.y and rail.points[line.a].y or nil
    walkLine(rail, line, function(x, y, t)
      local k = key(x, y)
      all[k] = { x, y }
      if w then
        if t * n <= w.rail.along + 0.001 or (x == w.x and y == w.y) then
          keep[k] = true
          F.cells[k] = F.cells[k] or line
        end
      elseif flat and n <= 2 then keep[k] = true end -- the ramps' feet
    end)
  end
  if not next(F.cells) then return nil end
  for k, c in pairs(all) do
    if not keep[k] and c[1] >= 0 and c[2] >= 0 and c[1] < def.width and c[2] < def.height then
      F.shut[k] = true
      local i = c[2] * def.width + c[1]
      def.blocks = setCell(def.blocks, i, 2, "\255\0")
      if type(def.behaviorCells) == "string" then def.behaviorCells = setCell(def.behaviorCells, i, 1, "\1") end
    end
  end
  F.points = rail.points
  def.gen5Ramps = F
  def.gen5HeightHook = function(px, py) return M.rampY(F, px, py) end
  return F
end

function M.rampY(F, px, py)
  local line = F.cells[key(math.floor(px / 16), math.floor(py / 16))]
  if not line then return nil end
  local a, b = F.points[line.a], F.points[line.b]
  local dx, dz = b.x - a.x, b.z - a.z
  local t = ((px - a.x) * dx + (py - a.z) * dz) / (dx * dx + dz * dz)
  return a.y + (b.y - a.y) * math.max(0, math.min(1, t))
end

local function leagueArrival(def, F, x, y, facing, boot)
  if not (boot and F.shut[key(x, y)]) then return x, y, facing, false end
  -- a save made on the ring behind the doors: the nearest floor of the hall
  local door = def.warps and def.warps[1]
  local best, gap
  for _, c in pairs(door and TS.floorCells(def, door.x + 1, door.y - 2) or {}) do
    local d = (c[1] - x) ^ 2 + (c[2] - y) ^ 2
    if not F.cells[key(c[1], c[2])]
       and (not gap or d < gap or (d == gap and (c[2] < best[2] or (c[2] == best[2] and c[1] < best[1])))) then best, gap = c, d end
  end
  if best then return best[1], best[2], facing, false end
  return x, y, facing, false
end

-- ---- hooked on by OverworldController.setMap ----------------------------

function M.attach(def, rails)
  local kind = M.floorOf(def)
  if not kind then return nil end
  if def.gen5Deck or def.gen5Ramps then return def.gen5Deck or def.gen5Ramps end
  if type(def.blocks) ~= "string" then return nil end
  local rail = railOf(def, rails)
  if not rail then return nil end
  if kind == "bridge" then return attachBridge(def, rail) end
  return attachLeague(def, rail)
end

-- where a player set down at (x, y) really stands: x, y, facing, on the deck.
-- `boot` = a saved game loading, with the save's note and whether it surfs
function M.arrival(def, x, y, facing, boot, held, surfing)
  if M.floorOf(def) and x and y then
    if def.gen5Deck then return bridgeArrival(def, def.gen5Deck, x, y, facing, boot, held, surfing) end
    if def.gen5Ramps then return leagueArrival(def, def.gen5Ramps, x, y, facing, boot) end
  end
  return x, y, facing, false
end

function M.sync(ow, onDeck)
  local F = ow.map and ow.map.def and ow.map.def.gen5Deck
  if F then syncBridge(ow, F, onDeck) end
end

return M
