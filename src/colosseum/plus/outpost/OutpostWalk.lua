-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 3 (COLOSSEUM_PLUS.md 43.24): WALKING THE BUILDINGS - several storeys, stairs and basements.
-- The road's collision (road/TerrainCollision) knows only the land and circle colliders, so a base's editor pieces (the
-- ones with a datum height `dy`) add, on THIS road's collision object only (two wrapped methods, the field's own movement
-- code untouched):
--   * floorAt (FieldCollision's "the highest walkable floor at or below yFrom + up"): every WALK surface of the base -
--     floors, foundations, ceilings (flat tops) and STAIRS (a ramp along the flight) - and the DUG cells (the land inside
--     an excavated cell is the basement's floor). Land higher than Wes can reach (the side of a dug pit) is no floor (the
--     move is refused: the pit's walls hold), and inside the plot a drop of more than DROP u is refused too (no stepping off
--     a balcony or into an open pit - take the stairs).
--   * pushWalls: every SOLID part of a piece as an oriented box with its own height range (a wall on the first floor does
--     not block the ground floor; a doorway is two jambs and a lintel; anything lower than a step is stepped over).
-- Pure query functions (M.index / M.floor / M.push) work on road-local units and the base; the field installs the wraps.

local D = require("src.colosseum.plus.outpost.OutpostData")
local E = require("src.colosseum.plus.outpost.OutpostEdit")

local M = {}
M.CELL = 64
M.DROP = 14
M.STEP = 5
M.stats = { builds = 0, floorHits = 0, pushes = 0, refused = 0, surfaces = 0, boxes = 0, sides = 0 }
-- build7 (user: "built objects like foundations and houses should have collision so you can actually walk up the stairs"):
--   * PLAIN7: the placement-mode pieces (no datum height `dy`, seated on the land) join the index at their seat height
--     (M.seat[n], filled by Outpost.spawnPiece): their walk surfaces (stairs = ramps; foundations / plank floors = flat)
--     and their solid parts as boxes (Outpost.spawnPiece then adds no circle colliders for them)
--   * SIDES7: a walk surface whose top is out of step reach and whose body is in Wes's way (a stair flight's side or its
--     high end, a raised floor's edge) refuses the move instead of being walked through underneath; a ceiling above his
--     head (its underside over him) does not. Wes already standing inside one is let out.
M.PLAIN7 = true
M.SIDES7 = true
M.FLOORS_ALWAYS = true -- cpopux1: a floor-layer piece is a walk surface whether it is land-seated or a datum piece
M.BODY = 15          -- the body height a surface's underside must clear
M.seat = {}          -- [piece n] = the seat height above the datum (build7)
local floor, max, min, abs, sqrt, sin, cos, rad = math.floor, math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad

local function key(i, j) return i * 65536 + j end

-- the walk surfaces and solid boxes of a base -> index { surf = { [cell] = list }, box = { [cell] = list }, base }
function M.index(base)
  local idx = { surf = {}, box = {}, base = base, ns = 0, nb = 0 }
  local function put(map, it, x0, z0, x1, z1)
    for i = floor(x0 / M.CELL), floor(x1 / M.CELL) do
      for j = floor(z0 / M.CELL), floor(z1 / M.CELL) do
        local k = key(i, j)
        map[k] = map[k] or {}
        local l = map[k]
        l[#l + 1] = it
      end
    end
  end
  for _, p in ipairs(base.pieces or {}) do
    local bd = D.BUILD[p.b]
    local seat = (not p.dy) and M.PLAIN7 and p.n and M.seat[p.n] -- build7: a land-seated (placement-mode) piece at its seat height
    if bd and (p.dy or seat) then
      local t = E.T(p)
      if seat then t.y = seat end
      local bdWalk = bd.walk or ((seat or M.FLOORS_ALWAYS) and bd.layer == "floor" and "flat") -- build7: round-1 foundations / plank floors walk too -- cpopux1: also as datum pieces (a VISITED base's kit foundation came in with dy and no seat: no top, Wes walked through it)
      local upright = abs(t.rx) < 1 and abs(t.rz) < 1
      local a = rad(t.ry)
      local c, s = cos(a), sin(a)
      if bdWalk and upright then
        local it = { x = t.x, z = t.z, c = c, s = s, hx = bd.w / 2 * t.sx, hz = bd.d / 2 * t.sz, y = t.y, h = (bd.walkH or bd.h) * t.sy, ramp = bdWalk == "ramp", n = p.n } -- cpopux1: walkH = the model's real top (the kit foundation's slab is 1.5 u, not its 4 u box)
        local r = sqrt(it.hx * it.hx + it.hz * it.hz)
        put(idx.surf, it, t.x - r, t.z - r, t.x + r, t.z + r)
        idx.ns = idx.ns + 1
      end
      if bd.solid and upright then
        for _, b in ipairs(bd.boxes or { { -bd.w / 2, 0, -bd.d / 2, bd.w / 2, bd.h, bd.d / 2 } }) do
          local lx, lz = (b[1] + b[4]) / 2 * t.sx, (b[3] + b[6]) / 2 * t.sz
          if p.mx then lx = -lx end -- build14: a MIRRORED piece's boxes mirror too (an asymmetric house / stall stood solid on the wrong side)
          local it = { x = t.x + c * lx + s * lz, z = t.z - s * lx + c * lz, c = c, s = s, hx = (b[4] - b[1]) / 2 * t.sx, hz = (b[6] - b[3]) / 2 * t.sz,
            y0 = t.y + b[2] * t.sy, y1 = t.y + b[5] * t.sy, n = p.n }
          local r = sqrt(it.hx * it.hx + it.hz * it.hz) + 8
          put(idx.box, it, it.x - r, it.z - r, it.x + r, it.z + r)
          idx.nb = idx.nb + 1
        end
      end
    end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.surfaces, M.stats.boxes = idx.ns, idx.nb
  return idx
end

-- a point in a surface / box's own frame (yaw only): u along its X, v along its Z
local function toBox(it, x, z)
  local dx, dz = x - it.x, z - it.z
  return dx * it.c - dz * it.s, dx * it.s + dz * it.c
end

-- the top of a surface at (x, z), or nil
function M.topAt(it, x, z)
  local u, v = toBox(it, x, z)
  if abs(u) > it.hx + 0.25 or abs(v) > it.hz + 0.25 then return nil end
  if it.ramp then return it.y + (max(-1, min(1, v / it.hz)) * 0.5 + 0.5) * it.h end
  return it.y + it.h
end

-- the land under (x, z) inside a DUG cell is that cell's basement floor -> y (above the datum) | nil
function M.dugY(base, x, z)
  if not base.dig then return nil end
  local i, j = E.cellOf(base, x, z)
  local L = E.dugTo(base, i, j)
  return L and E.levelY(base, L) or nil
end

-- in the plot (with a margin)?
function M.inPlot(base, x, z, pad)
  local P = (tonumber(base.plot) or D.RULES.plot) + (pad or 0) -- build7: a bigger claim's base.plot (build8)
  return x >= base.x - P and x <= base.x + P and z >= base.z - P and z <= base.z + P
end

-- the floor: land = the land's height (above the datum), from = Wes's height, up = how far up he may step ->
-- y (above the datum) | nil (no floor: the move is refused), onLand
function M.floor(idx, x, z, land, from, up, cx, cz) -- build7: cx, cz = where Wes stands now (SIDES7's way out), optional
  local base = idx.base
  local dug = M.dugY(base, x, z)
  if dug and dug < land then land = dug end
  local lim = from + (up or M.STEP) + 0.01
  local best, onLand = nil, false
  if land <= lim then best, onLand = land, true end
  local l = idx.surf[key(floor(x / M.CELL), floor(z / M.CELL))]
  if l then
    for i = 1, #l do
      local top = M.topAt(l[i], x, z)
      if top and top <= lim and (not best or top > best) then best, onLand = top, false end
      if top and top > lim and cx and M.SIDES7 and l[i].y < from + M.BODY then -- build7: a side / riser in the way (Wes's moves only)
        local ctop = M.topAt(l[i], cx, cz)
        if not (ctop and ctop > lim) then M.stats.sides = M.stats.sides + 1; M.stats.refused = M.stats.refused + 1; return nil end
      end
    end
  end
  if not best then M.stats.refused = M.stats.refused + 1; return nil end
  if (up or M.STEP) < 50 and from - best > M.DROP and M.inPlot(base, x, z, 4) then M.stats.refused = M.stats.refused + 1; return nil end
  return best, onLand
end

-- push a body (radius r, feet at y, height h) out of the solid boxes -> x, z
function M.push(idx, x, y, z, r, h)
  local l = idx.box[key(floor(x / M.CELL), floor(z / M.CELL))]
  if not l then return x, z end
  h = h or 17
  for i = 1, #l do
    local it = l[i]
    if it.y1 > y + M.STEP and it.y0 < y + h then
      local u, v = toBox(it, x, z)
      local cu, cv = max(-it.hx, min(it.hx, u)), max(-it.hz, min(it.hz, v))
      local du, dv = u - cu, v - cv
      local d2 = du * du + dv * dv
      if d2 < r * r then
        if d2 > 1e-8 then
          local d = sqrt(d2)
          u, v = cu + du / d * r, cv + dv / d * r
        else
          -- inside: out by the shortest way
          local pu, pv = it.hx - abs(u), it.hz - abs(v)
          if pu < pv then u = (u >= 0 and 1 or -1) * (it.hx + r) else v = (v >= 0 and 1 or -1) * (it.hz + r) end
        end
        x, z = it.x + u * it.c + v * it.s, it.z - u * it.s + v * it.c
        M.stats.pushes = M.stats.pushes + 1
      end
    end
  end
  return x, z
end

-- ---- the field: the wraps on one road's collision object ------------------------------------------------------------------
M.cur = nil -- { st, base, datum, idx }

function M.set(st, base, datum)
  if not (st and base) then M.cur = nil; return end
  M.cur = { st = st, base = base, datum = datum, idx = nil }
  M.install(st)
end
function M.dirty() if M.cur then M.cur.idx = nil end end
local function cur(self)
  local c = M.cur
  if not (c and c.st.coll == self) then return nil end
  if not c.idx then c.idx = M.index(c.base) end
  return c
end

-- build14: the wraps CHAIN-CHECK themselves (BUILD-13's find: JumpBlocks.install rawsets class-based wrappers over the instance,
-- JumpBlocks.remove sets them nil, and _ob3 kept us from ever wrapping again -> every base piece walk-through). WRAP[wrapper] =
-- the function it calls; inChain walks it from the instance's own function. install runs every tick (Outpost.tick3) and costs a
-- few table looks when nothing changed; each key is re-wrapped on its own, so a surviving wrap is never doubled.
M.WRAP = M.WRAP or setmetatable({}, { __mode = "k" })
-- obuild2: JUMP_SIDES2 - while Wes is in a jump (WesJump.st), the flight planner's ground queries (yFrom = the arc's ground, Wes
-- himself up in the air) also refuse a built surface's side out of step reach (SIDES7): the flight no longer walks into a
-- foundation / deck at ground level and lands inside it; JumpPhys.BUILT_LAND2 puts it on top when the arc clears it.
M.JUMP_SIDES2 = true
function M.jumping()
  local WJ = package.loaded["src.colosseum.plus.jump.WesJump"]
  return WJ and WJ.st ~= nil and true or false
end
function M.inChain(coll, key, mine)
  if not mine then return false end
  local fn, n = rawget(coll, key), 0
  while fn and n < 16 do if fn == mine then return true end; fn, n = M.WRAP[fn], n + 1 end
  return false
end
function M.install(st)
  local coll = st and st.coll
  if not coll then return end
  local needF, needP = not M.inChain(coll, "floorAt", coll._ob3floor), not M.inChain(coll, "pushWalls", coll._ob3push)
  if not (needF or needP) then return end
  if coll._ob3 then M.stats.rewraps = (M.stats.rewraps or 0) + 1 end
  coll._ob3 = true
  local oFloor, oPush = coll.floorAt, coll.pushWalls
  if needF then coll.floorAt = function(self, x, z, yFrom, up)
    local y, t = oFloor(self, x, z, yFrom, up)
    local c = cur(self)
    if not (c and y) then return y, t end
    local lx, lz = c.st.frame:toLocal(x, z)
    if not M.inPlot(c.base, lx, lz, 40) then return y, t end
    local cx, cz -- build7: Wes's own moves (a yFrom near his feet) get SIDES7 with his current spot as the way out
    local pl = c.st.f and c.st.f.player
    if yFrom and pl and abs(yFrom - (pl.y or 0)) < 8 then cx, cz = c.st.frame:toLocal(pl.x, pl.z)
    elseif M.JUMP_SIDES2 and yFrom and pl and M.jumping() then cx, cz = c.st.frame:toLocal(pl.x, pl.z) end -- obuild2: a jump's planner (Wes up in his arc, the ground far below) gets SIDES7 too
    local fy, onLand = M.floor(c.idx, lx, lz, y - c.datum, (yFrom or y) - c.datum, up, cx, cz)
    if not fy then return nil, t end
    M.stats.floorHits = M.stats.floorHits + 1
    if onLand and abs(fy + c.datum - y) < 0.01 then return y, t end
    return fy + c.datum, { nx = 0, ny = 1, nz = 0, attr = t and t.attr, kind = t and t.kind, ob2 = (not onLand) or nil } -- obuild2: ob2 = a built surface (JumpPhys.BUILT_LAND2)
  end; coll._ob3floor = coll.floorAt; M.WRAP[coll.floorAt] = oFloor end
  if needP then coll.pushWalls = function(self, x, y, z, r, h)
    x, z = oPush(self, x, y, z, r, h)
    local c = cur(self)
    if not c then return x, z end
    local lx, lz = c.st.frame:toLocal(x, z)
    if not M.inPlot(c.base, lx, lz, 40) then return x, z end
    local nx, nz = M.push(c.idx, lx, (y or 0) - c.datum, lz, r or 4, h)
    if nx ~= lx or nz ~= lz then return c.st.frame:toWorld(nx, nz) end
    return x, z
  end; coll._ob3push = coll.pushWalls; M.WRAP[coll.pushWalls] = oPush end
end

return M
