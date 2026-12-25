-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 14 (COLOSSEUM_PLUS.md 43.49, tag "-- build14"): DOORS AND INTERIORS. Pure (no love.*), applied onto
-- OutpostData by its "-- build14" line (after round 13). User: "make some doors warp doors and others not warp doors".
--   * TWO DOOR KINDS in the editor's OPENINGS palette, labelled: OPEN DOOR (round 4's plank door: the leaf swings open as
--     someone comes near and shuts behind them, into whatever room you built round it - no warp) and WARP DOOR (an arched
--     sandstone frame with a lantern and a house plaque, the same hinged leaf: walking through it takes you into a room of
--     its own). The house kits with a front door (BUILD-13's cottage, workshop, greenhouse, bike garage: bd.door) are warp
--     doors too: walk into the door and you are inside.
--   * THE ROOMS (make_library_models_b14.py, catalog outbuild14): a floor with fixed furnishings + back / side / front walls,
--     sized to the kit (the house's own footprint, so two houses' rooms never overlap). A room stands in the base's POCKET:
--     the same plot, high above the land (`POCKET` u over the base's datum; free-standing warp doors' rooms at POCKET_W), so
--     the furniture you place inside is an ordinary base piece with that `dy` - saved with the base and sent online with it
--     (OB2 carries dy) - and the walk / collision index is the base's own (outpost/OutpostWalk).
--   * the SHELL rows (`i14_<room>_floor` / `_shell`) are collision only, never offered (in D.BUILD, not in D.BUILDS).
--   * RESIZING + TIERS (users 2026-12-23: "allow them to resize the interior of the buildings that the doors warp to",
--     "warp doors unlocked later should be able to make bigger rooms"): a room grows in STEPs - WIDTH adds a 32 u bay on each
--     side, DEPTH a 32 u bay at the back; the front wall with its door never moves, so the way in / out stays put and every
--     furnishing / placed piece stays where it stood. The size is a SIZE MARKER piece (`i14_size`, never drawn) at the room's
--     middle + (gw, gd) road units, with the room's dy: an ordinary base piece, so it is saved and synced (OB2: b, x, z, dy).
--     The max size is the door's TIER: WARP DOOR I / II / III (`m_door_w` / `_w2` / `_w3`, builder levels TIERS[id].lvl);
--     house kits' rooms grow up to HOUSE_MAX. A higher tier swapped into the same spot keeps the room (same middle, same dy).
-- Units: piece-local, FRONT = +Z; a room's local frame is its middle at the floor, its way out on the +Z side.

local M = {}

M.POCKET = 2600     -- a house's room: its floor top this far above the base's datum
M.POCKET_W = 2900   -- a free-standing WARP DOOR's room
M.BAND = 250        -- a piece with dy >= POCKET - 50 belongs to a room (pocket pieces); rooms are found by their band
M.T = 2             -- wall thickness

-- the rooms (make_library_models_b14.py ROOMS / FURN): W x D floor, H walls, door = { x along the front, w, h } (the way out),
-- furn = the fixed furnishings' collision { x, z, w, d, h } (room-local)
M.ROOMS = {
  cottage = { W = 52, D = 46, H = 30, door = { 0, 10, 19 }, title = "COTTAGE",
    furn = { { -17, -14, 14, 22, 8 }, { 12, -2, 14, 10, 9 }, { 20, 12, 8, 14, 22 }, { -19, 12, 8, 8, 6 } }, fire = true },
  workshop = { W = 62, D = 44, H = 30, door = { -13, 12, 20 }, title = "WORKSHOP",
    furn = { { 6, -15, 30, 10, 10 }, { -22, -12, 10, 14, 12 }, { 22, 10, 8, 8, 10 }, { -4, 4, 6, 6, 8 } } },
  greenhouse = { W = 42, D = 24, H = 30, door = { 0, 9, 18 }, title = "GREENHOUSE",
    furn = { { -13, -2, 12, 14, 6 }, { 13, -2, 12, 14, 6 }, { 0, -8, 12, 6, 9 } } },
  garage = { W = 54, D = 40, H = 28, door = { 0, 20, 16 }, title = "GARAGE",
    furn = { { -19, -12, 12, 10, 18 }, { 14, -14, 22, 8, 9 }, { 21, 8, 8, 8, 10 } } },
  room = { W = 64, D = 48, H = 30, door = { 0, 12, 20 }, title = "ROOM",
    furn = { { -20, -14, 14, 10, 9 }, { 22, -16, 12, 8, 7 }, { 22, 10, 8, 12, 20 } } },
}

-- which pieces lead into which room. House kits: the room's middle = the house's middle (pocket POCKET). The WARP DOOR: the
-- room's middle behind the door (local -Z), its way out at the door (pocket POCKET_W).
M.HOUSES = { h_cottage = "cottage", h_workshop = "workshop", h_greenhouse = "greenhouse", h_garage = "garage" }
M.WARP_ID = "m_door_w"
M.WARP_ROOM = "room"
M.STEP = 32         -- a resize step: WIDTH = one 32 u bay on each side, DEPTH = one 32 u bay at the back
M.SIZE_ID = "i14_size"
M.TIERS = {         -- the WARP DOOR tiers: the most a room behind it grows (gw width steps, gd depth steps), the builder level
  m_door_w = { tier = 1, gw = 1, gd = 1, lvl = 4, roman = "I" },
  m_door_w2 = { tier = 2, gw = 2, gd = 3, lvl = 14, roman = "II", cost = { plank = 4, metal = 3, stone = 4, brick = 2 } },
  m_door_w3 = { tier = 3, gw = 3, gd = 5, lvl = 26, roman = "III", cost = { plank = 6, metal = 5, stone = 6, brick = 4, glass = 2 } },
}
M.TIER_ORDER = { "m_door_w", "m_door_w2", "m_door_w3" }
M.HOUSE_MAX = { gw = 1, gd = 2 }
function M.isWarp(id) return M.TIERS[id] ~= nil end
-- is a warp tier open for this save (gating off, the builder level reached, or unlocked with a token: o.unlocked[id])
function M.open(o, id)
  local t = M.TIERS[id]
  if not t or not o then return true end
  local D = M.D
  if D and D.XP and not D.XP.GATE then return true end
  if o.unlocked and o.unlocked[id] then return true end
  local S = require("src.colosseum.plus.outpost.OutpostState")
  return S.levelOf(o.xp or 0) >= t.lvl
end
function M.maxOf(p)
  if M.HOUSES[p.b] then return M.HOUSE_MAX.gw, M.HOUSE_MAX.gd end
  local t = M.TIERS[p.b]
  if t then return t.gw, t.gd end
  return 0, 0
end
-- a room's grown extents (room-local): u in [-W2/2, W2/2], v in [v0, v1] (v1 = the front wall, fixed)
function M.grow(room, gw, gd)
  local R = M.ROOMS[room.kind]
  gw, gd = math.max(0, math.floor(gw or 0)), math.max(0, math.floor(gd or 0))
  room.gw, room.gd = gw, gd
  room.W2 = R.W + 2 * M.STEP * gw
  room.v0, room.v1 = -R.D / 2 - M.STEP * gd, R.D / 2
  room.D2 = room.v1 - room.v0
  return room
end
function M.cardInfo(id)
  local t = M.TIERS[id]
  if not t then return nil end
  local R = M.ROOMS[M.WARP_ROOM]
  return ("TIER %s - ROOM UP TO %d x %d"):format(t.roman, R.W + 2 * M.STEP * t.gw, R.D + M.STEP * t.gd)
end

-- the WARP DOOR's row (the editor's OPENINGS palette, next to the OPEN DOOR): round 4's leaf + hinge in its own frame
M.WARP_ROW = { id = "m_door_w", name = "WARP DOOR (LEADS INSIDE)", piece = "outbuild14.warp_frame", w = 17, d = 5, h = 26, layer = "object",
  solid = false, cat = "OPENINGS", attach = "wall", cost = { plank = 2, metal = 1, stone = 2 }, grid = 8, editor = true, scale = 1,
  warp14 = true }
M.OPEN_NAME = "OPEN DOOR (SWINGS OPEN)"

-- the collision rows of a room (pure: also used by the tests)
function M.rowIds(kind, gw, gd)
  local sfx = ((gw or 0) > 0 or (gd or 0) > 0) and ("_g%dx%d"):format(gw, gd) or ""
  return "i14_" .. kind .. "_floor" .. sfx, "i14_" .. kind .. "_shell" .. sfx
end
function M.shellRows(kind, gw, gd)
  local R = M.ROOMS[kind]
  if not R then return nil end
  gw, gd = gw or 0, gd or 0
  local W, D, H, T = R.W + 2 * M.STEP * gw, R.D, R.H, M.T
  local v0, v1 = -D / 2 - M.STEP * gd, D / 2
  local boxes = {
    { -W / 2 - T, 0, v0 - T, W / 2 + T, H, v0 },                -- back
    { -W / 2 - T, 0, v1, W / 2 + T, H, v1 + T },                -- front (its door is shut: walking into it is the way out)
    { -W / 2 - T, 0, v0, -W / 2, H, v1 },                       -- left
    { W / 2, 0, v0, W / 2 + T, H, v1 },                         -- right
  }
  for _, f in ipairs(R.furn or {}) do boxes[#boxes + 1] = { f[1] - f[3] / 2, 0, f[2] - f[4] / 2, f[1] + f[3] / 2, f[5], f[2] + f[4] / 2 } end
  local fid, sid = M.rowIds(kind, gw, gd)
  local floorRow = { id = fid, name = R.title .. " FLOOR", w = W + T * 2, d = (v1 - v0) + T * 2, h = 2, layer = "floor", walk = "flat",
    solid = false, i14 = kind, grid = 8 }
  local shellRow = { id = sid, name = R.title .. " WALLS", w = W + T * 2, d = (v1 - v0) + T * 2, h = H, layer = "object",
    solid = true, boxes = boxes, i14 = kind, grid = 8 }
  return floorRow, shellRow
end

-- a room's spot for a door piece p (piece-local -> the room's middle in road-local units, its turn, its pocket height)
-- -> { kind, cx, cz, ry (deg), dy (floor top above the datum) } | nil
function M.roomOf(p, base)
  if type(p) ~= "table" then return nil end
  local kind = M.HOUSES[p.b]
  local ry = p.ry or ((p.r or 0) * 90)
  local room
  if kind then room = { kind = kind, cx = p.x, cz = p.z, ry = ry, dy = M.POCKET } end
  if M.isWarp(p.b) then
    local R = M.ROOMS[M.WARP_ROOM]
    local back = R.D / 2 + M.T + 2
    local a = math.rad(ry)
    room = { kind = M.WARP_ROOM, cx = p.x - math.sin(a) * back, cz = p.z - math.cos(a) * back, ry = ry, dy = M.POCKET_W, warp = true }
  end
  if not room then return nil end
  room.maxW, room.maxD = M.maxOf(p)
  local gw, gd = 0, 0
  if base then
    local mk = M.marker(base, room)
    if mk then gw, gd = M.markerSize(room, mk) end
  end
  return M.grow(room, math.min(gw, room.maxW), math.min(gd, room.maxD))
end

-- the SIZE MARKER of a room in a base (nearest i14_size within 6 u of its middle at its dy) | nil; its size (gw, gd)
function M.marker(base, room)
  local best, bd2
  for _, q in ipairs(base and base.pieces or {}) do
    if q.b == M.SIZE_ID and q.dy and math.abs(q.dy - room.dy) < 30 then
      local d2 = (q.x - room.cx) ^ 2 + (q.z - room.cz) ^ 2
      if d2 < 36 and (not bd2 or d2 < bd2) then best, bd2 = q, d2 end
    end
  end
  return best
end
function M.markerSize(room, q) return math.max(0, math.floor(q.x - room.cx + 0.5)), math.max(0, math.floor(q.z - room.cz + 0.5)) end

-- the road-local box round a grown room (axis-aligned, for the overlap rule) -> x0, z0, x1, z1
function M.rect(room)
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  local W2 = room.W2 or M.ROOMS[room.kind].W
  local v0, v1 = room.v0 or -M.ROOMS[room.kind].D / 2, room.v1 or M.ROOMS[room.kind].D / 2
  for _, c in ipairs({ { -W2 / 2, v0 }, { W2 / 2, v0 }, { -W2 / 2, v1 }, { W2 / 2, v1 } }) do
    local x, z = M.toRoad(room, c[1], c[2])
    x0, z0, x1, z1 = math.min(x0, x), math.min(z0, z), math.max(x1, x), math.max(z1, z)
  end
  return x0 - M.T, z0 - M.T, x1 + M.T, z1 + M.T
end
-- may this room grow to (gw, gd)? -> ok, why ("max" | "room" (another room in the way))
function M.canGrow(base, room, gw, gd)
  if gw < 0 or gd < 0 or gw > (room.maxW or 0) or gd > (room.maxD or 0) then return false, "max" end
  local test = M.grow({ kind = room.kind, cx = room.cx, cz = room.cz, ry = room.ry, dy = room.dy }, gw, gd)
  local a0, b0, a1, b1 = M.rect(test)
  for _, p in ipairs(base and base.pieces or {}) do
    local other = (not p.i14) and (M.HOUSES[p.b] or M.isWarp(p.b)) and M.roomOf(p, base)
    if other and not (math.abs(other.cx - room.cx) < 0.01 and math.abs(other.cz - room.cz) < 0.01) and math.abs(other.dy - room.dy) < 60 then
      local c0, d0, c1, d1 = M.rect(other)
      if a0 < c1 and c0 < a1 and b0 < d1 and d0 < b1 then return false, "room" end
    end
  end
  return true
end

-- the synthetic collision pieces of a room (the walk index adds them; never saved)
function M.shellPieces(room)
  local R = M.ROOMS[room.kind]
  if not R then return {} end
  local gw, gd = room.gw or 0, room.gd or 0
  local fid, sid = M.rowIds(room.kind, gw, gd)
  if M.D and not M.D.BUILD[sid] then local fr, sh = M.shellRows(room.kind, gw, gd); M.D.BUILD[fr.id] = fr; M.D.BUILD[sh.id] = sh end
  local fx, fz = M.toRoad(room, 0, -M.STEP * gd / 2) -- (the floor's middle: the grown floor reaches back)
  return {
    { b = fid, x = fx, z = fz, ry = room.ry ~= 0 and room.ry or nil, dy = room.dy - 2, i14 = true },
    { b = sid, x = room.cx, z = room.cz, ry = room.ry ~= 0 and room.ry or nil, dy = room.dy, i14 = true },
  }
end

-- room-local (u, v) -> road-local (x, z), and back (the pieces' own turn rule: OutpostWalk / OutpostState.matrix)
function M.toRoad(room, u, v)
  local a = math.rad(room.ry or 0)
  local c, s = math.cos(a), math.sin(a)
  return room.cx + c * u + s * v, room.cz - s * u + c * v
end
function M.toRoom(room, x, z)
  local a = math.rad(room.ry or 0)
  local c, s = math.cos(a), math.sin(a)
  local dx, dz = x - room.cx, z - room.cz
  return dx * c - dz * s, dx * s + dz * c
end

-- is a road-local point (with a pocket height above the datum) inside a room (pad u in from the walls)?
function M.inRoom(room, x, z, dy, pad)
  local R = M.ROOMS[room.kind]
  if not R then return false end
  if dy and math.abs(dy - room.dy) > 60 then return false end
  local u, v = M.toRoom(room, x, z)
  pad = pad or 0
  local W2, v0, v1 = room.W2 or R.W, room.v0 or -R.D / 2, room.v1 or R.D / 2
  return math.abs(u) <= W2 / 2 - pad and v >= v0 + pad and v <= v1 - pad
end

-- the way IN, for a door piece p: the trigger box in piece-local units { x0, x1, z0, z1 } on its front, and the side Wes must
-- face (into the door). House kits: in front of bd.door. WARP DOOR: across its opening (either side; the leaf opens first).
function M.trigger(p, bd)
  if M.HOUSES[p.b] and bd and bd.door then
    local d = bd.door
    return { x0 = d.x - d.w / 2 + 0.5, x1 = d.x + d.w / 2 - 0.5, z0 = d.z - 2, z1 = d.z + 6.5, face = -1 }
  end
  if M.isWarp(p.b) then return { x0 = -4.5, x1 = 4.5, z0 = -1.2, z1 = 1.2, cross = true } end
  return nil
end

-- the way OUT of a room, room-local: Wes pressing on the shut inner door (the front wall's inside face at D / 2)
function M.exitBox(kind)
  local R = M.ROOMS[kind]
  local dx, dw = R.door[1], R.door[2]
  return { u0 = dx - dw / 2 - 1, u1 = dx + dw / 2 + 1, v0 = R.D / 2 - 6.5, v1 = R.D / 2 + 1 }
end

-- where Wes comes back out, piece-local (in front of the door), and where he arrives inside (room-local, facing -Z = in)
function M.outSpot(p, bd)
  if M.HOUSES[p.b] and bd and bd.door then return bd.door.x, bd.door.z + 12 end
  return 0, 12
end
function M.inSpot(kind)
  local R = M.ROOMS[kind]
  return R.door[1], R.D / 2 - 9
end

-- COLLISION AUDIT (user 2026-12-23: "many of the objects for bases like walls can just be walked through still"): every row
-- was walked into in the real app (scratch kit build14, out/coll_real_*.txt). Rows that were NOT solid but stand in Wes's way:
M.SOLID_FIX = {
  m_chair = true, m_shelf = true, m_planter = true,                          -- furniture that was walk-through
  wall_door = { { -16, 0, -2, -6, 26, 2 }, { 6, 0, -2, 16, 26, 2 }, { -6, 21, -2, 6, 26, 2 } }, -- round 1's DOOR WALL: its jambs and lintel
}

function M.extend(D)
  for id, fix in pairs(M.SOLID_FIX) do
    local bd = D.BUILD[id]
    if bd then bd.solid = true; if type(fix) == "table" then bd.boxes = fix end end
  end
  local open = D.BUILD.m_door
  if open then open.name = M.OPEN_NAME end
  if not D.BUILD[M.WARP_ID] then
    local w = {}
    for k, v in pairs(M.WARP_ROW) do w[k] = v end
    if D.DOOR then w.leaf = D.DOOR.leaf; w.hinge = D.DOOR.hinge end
    w.cardRef = "outbuild14.warp_frame"
    D.BUILDS[#D.BUILDS + 1] = w; w.ix = #D.BUILDS; D.BUILD[w.id] = w
    if D.LOD_DETAIL then D.LOD_DETAIL[w.id] = true end
  end
  local base1 = D.BUILD[M.WARP_ID]
  base1.name = "WARP DOOR I (LEADS INSIDE)"
  for _, id in ipairs(M.TIER_ORDER) do
    local t = M.TIERS[id]
    local w = D.BUILD[id]
    if not w then
      w = {}
      for k, v in pairs(base1) do w[k] = v end
      w.id, w.cost = id, t.cost or base1.cost
      D.BUILDS[#D.BUILDS + 1] = w; w.ix = #D.BUILDS; D.BUILD[id] = w
      if D.LOD_DETAIL then D.LOD_DETAIL[id] = true end
    end
    if id ~= M.WARP_ID then w.name = ("WARP DOOR %s (BIGGER ROOM)"):format(t.roman) end
    w.tier14, w.info14 = t.tier, M.cardInfo(id)
    w.lvl14 = t.lvl -- (its own level, not RECIPE_LVL: that table is for recipes only)
  end
  D.BUILD[M.SIZE_ID] = { id = M.SIZE_ID, name = "ROOM SIZE", piece = "outbuild14.void", w = 1, d = 1, h = 1, layer = "object", solid = false,
    i14 = "size", grid = 1 } -- (never offered, never drawn: OutpostDoor14 hides it)
  M.D = D
  for kind in pairs(M.ROOMS) do
    local fr, sh = M.shellRows(kind)
    D.BUILD[fr.id] = fr; D.BUILD[sh.id] = sh -- (collision only: not in D.BUILDS, so never in a menu)
  end
  D.B14 = M
  return D
end

return M
