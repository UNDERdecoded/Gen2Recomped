-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ONLINE-BASES-1 (COLOSSEUM_PLUS.md 43.47): a visited base is SOLID - Wes walks its floors, climbs its stairs and is stopped -- obase1
-- by its walls, the way he is on his own base (outpost/OutpostWalk's surfaces and oriented boxes, build3 / build7).
--   * M.baseOf(g, recs, plot): the visited base as a walk base - each placed piece at its seat height above the base's datum
--     (`dy` = the actor's height - datum, so OutpostWalk.index takes it as a datum piece; never OutpostWalk.seat, which is
--     keyed by YOUR pieces' numbers), at the spot it was placed at.
--   * M.install(st): a second wrap on the road's collision object (after OutpostWalk's own): inside a visited plot (+40 u)
--     floorAt / pushWalls go through that base's index too.
-- Doors: a DOOR WALL stays passable (its row is not solid); hinged leaves are not built for visited bases.

local Wk = require("src.colosseum.plus.outpost.OutpostWalk")

local M = {}
M.ON = true
M.list = {}   -- { { base, idx, datum } } for the road M.st
M.st = nil
M.stats = { bases = 0, floors = 0, pushes = 0 }
local abs = math.abs

function M.clear() M.list, M.st = {}, nil end

-- g = OutpostVisit's base record { cx, cz, y = datum }; recs = { { p = piece (already shifted), a = actor, b = build id } }
function M.baseOf(g, recs, plot, src)
  local base = { x = g.cx, z = g.cz, plot = plot, pieces = {} }
  if src and type(src.dig) == "table" then base.dig = src.dig end -- obase2: the owner's dug land (OutpostPeer1.digDecode): the walk index steps down into its pits, OutpostPit draws them
  for _, r in ipairs(recs) do
    local p, a = r.p, r.a
    local q = { b = r.b or p.b, x = p.x, z = p.z, r = p.r, ry = p.ry, rx = p.rx, rz = p.rz, sx = p.sx, sy = p.sy, sz = p.sz, mx = p.mx }
    q.dy = (a and a.y or g.y) - g.y
    base.pieces[#base.pieces + 1] = q
  end
  return base
end

function M.add(st, base, datum)
  if not M.ON then return end
  if M.st ~= st then M.list, M.st = {}, st end
  M.list[#M.list + 1] = { base = base, idx = Wk.index(base), datum = datum }
  M.stats.bases = M.stats.bases + 1
  M.install(st)
end

local function hit(st, x, z)
  if M.st ~= st or #M.list == 0 then return nil end
  local lx, lz = st.frame:toLocal(x, z)
  for _, e in ipairs(M.list) do
    if Wk.inPlot(e.base, lx, lz, 40) then return e, lx, lz end
  end
  return nil
end

function M.install(st)
  local coll = st and st.coll
  if not coll then return end
  local needF, needP = not Wk.inChain(coll, "floorAt", coll._obv1floor), not Wk.inChain(coll, "pushWalls", coll._obv1push) -- build14: chain-checked like OutpostWalk.install (JumpBlocks could replace the wrap)
  if not (needF or needP) then return end
  coll._obv1 = true
  local oFloor, oPush = coll.floorAt, coll.pushWalls
  if needF then coll.floorAt = function(self, x, z, yFrom, up)
    local y, t = oFloor(self, x, z, yFrom, up)
    if not y then return y, t end
    local e, lx, lz = hit(st, x, z)
    if not e then return y, t end
    local cx, cz
    local pl = st.f and st.f.player
    if yFrom and pl and abs(yFrom - (pl.y or 0)) < 8 then cx, cz = st.frame:toLocal(pl.x, pl.z) end
    local fy, onLand = Wk.floor(e.idx, lx, lz, y - e.datum, (yFrom or y) - e.datum, up, cx, cz)
    if not fy then return nil, t end
    M.stats.floors = M.stats.floors + 1
    if onLand and abs(fy + e.datum - y) < 0.01 then return y, t end
    return fy + e.datum, { nx = 0, ny = 1, nz = 0, attr = t and t.attr, kind = t and t.kind, ob2 = (not onLand) or nil } -- obuild3: ob2 = a built surface, as OutpostWalk tags its own (a jump lands on a partner's foundation too)
  end; coll._obv1floor = coll.floorAt; Wk.WRAP[coll.floorAt] = oFloor end -- build14
  if needP then coll.pushWalls = function(self, x, y, z, r, h)
    x, z = oPush(self, x, y, z, r, h)
    local e, lx, lz = hit(st, x, z)
    if not e then return x, z end
    local nx, nz = Wk.push(e.idx, lx, (y or 0) - e.datum, lz, r or 4, h)
    if nx ~= lx or nz ~= lz then M.stats.pushes = M.stats.pushes + 1; return st.frame:toWorld(nx, nz) end
    return x, z
  end; coll._obv1push = coll.pushWalls; Wk.WRAP[coll.pushWalls] = oPush end -- build14
end

return M
