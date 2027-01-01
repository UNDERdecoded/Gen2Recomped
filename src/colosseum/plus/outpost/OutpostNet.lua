-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS ONLINE (BUILD round 1, COLOSSEUM_PLUS.md 43.8): the COMPACT BASE STRING other players' games will show on
-- their roads. Pure. Round 1 defines and tests the format and the local "seen bases" list the field draws (M.seen); the
-- wire (a WS8 host SERVICE "outpost": member -> host w_svc { svc = "outpost" }, then w_relay { sid, m = { op = "put",
-- s = <string> } } on change and { op = "get", room } on entering a road; the host's WorldStore keeps the last string per
-- player id, at most MAX_LEN characters, and answers with the strings of every member on that road) is a later round.
--
--   "OB1|<room>|<cx>|<cz>|<pieces>"   room = the road room's name without "plus:"; cx / cz = the plot centre (road units,
--   integers, signed); pieces = 8 characters each:
--     bb  build index (D.BUILDS order) base 36      xx / zz  (offset from the centre / 2) + 48, base 36 (0..96)
--     r   quarter turns 0..3                        s   state: "0" off, "1" on / working, "2" a POKeMON at work
--   then, when s == "2", "~" + the worker's species base 36 (3 characters).
-- Nothing personal rides in it (no names, no PIDs); a string that fails to parse is dropped whole.

local D = require("src.colosseum.plus.outpost.OutpostData")

local M = {}
M.MAX_LEN = 1400
M.TAG = "OB1"
M.seen = {} -- [player key] = { room, base (decoded), t } - filled by the wire (a later round) or the tests

local floor = math.floor
local DIG = "0123456789abcdefghijklmnopqrstuvwxyz"

local function b36(n, w)
  n = floor(n)
  local s = ""
  for _ = 1, w do local d = n % 36; s = DIG:sub(d + 1, d + 1) .. s; n = floor(n / 36) end
  return s
end
local function un36(s)
  local n = 0
  for i = 1, #s do
    local d = DIG:find(s:sub(i, i), 1, true)
    if not d then return nil end
    n = n * 36 + d - 1
  end
  return n
end
M.b36, M.un36 = b36, un36

-- base (OutpostState) + per-piece state fn(p) -> "0" | "1" | "2", species | nil
function M.encode(room, base, stateOf)
  if not (base and type(room) == "string") then return nil end
  local parts = {}
  for _, p in ipairs(base.pieces or {}) do
    local bd = D.BUILD[p.b]
    if bd then
      local dx, dz = floor((p.x - base.x) / 2 + 0.5) + 48, floor((p.z - base.z) / 2 + 0.5) + 48
      if dx >= 0 and dx <= 96 and dz >= 0 and dz <= 96 then
        local s, sp = "1", nil
        if stateOf then s, sp = stateOf(p) end
        local t = b36((D.BUILD[bd.old] or bd).ix, 2) .. b36(dx, 2) .. b36(dz, 2) .. tostring((p.r or 0) % 4) .. (s or "1")
        if s == "2" and sp then t = t .. "~" .. b36(sp, 3) end
        parts[#parts + 1] = t
      end
    end
  end
  local out = ("%s|%s|%d|%d|%s"):format(M.TAG, room:gsub("^plus:", ""), floor(base.x), floor(base.z), table.concat(parts))
  if #out > M.MAX_LEN then return nil, "long" end
  return out
end

-- build4: BLUEPRINT SHARING (the hooks for BUILD r5's outpost service): a share code (outpost/OutpostLibrary.shareCode:
-- "OBZ1:" / "OBT1:" + base64) rides the same service as the base string - member -> host w_relay { sid, m = { op =
-- "bp_put", s = <code>, name } } to publish, { op = "bp_get" } to ask; the host answers { op = "bp_list", list = { { from,
-- name, s } } } and the member files each one with OutpostLibrary.receive(s, from, name). Codes are capped (BP_MAX) and carry
-- no names or IDs beyond the blueprint's own title.
M.BP_MAX = 64000
function M.blueprintMsg(code, name)
  if type(code) ~= "string" or #code > M.BP_MAX then return nil end
  return { svc = "outpost", op = "bp_put", s = code, name = tostring(name or "BLUEPRINT"):gsub("[^%w _%-]", ""):sub(1, 32) }
end
function M.blueprintList(msg)
  local Lib = require("src.colosseum.plus.outpost.OutpostLibrary")
  local n = 0
  if type(msg) == "table" and msg.op == "bp_list" and type(msg.list) == "table" then
    for _, e in ipairs(msg.list) do
      if type(e) == "table" and type(e.s) == "string" and #e.s <= M.BP_MAX and Lib.receive(e.s, tostring(e.from or "?"):sub(1, 20), e.name) then n = n + 1 end
    end
  end
  return n
end

-- build5: OB2 = THE WHOLE BASE as other players see it (BUILD r5, COLOSSEUM_PLUS.md 43.35): OB1 keeps a grid piece's kind /
-- cell / quarter turn only, so an editor base (storeys, free turns, sizes, materials, colours, mirrored pieces) would arrive
-- flattened. OB2 = "OB2|<room>|<cx>|<cz>|" + a SHARE CODE (OutpostLibrary.shareCode: zlib'd OBP1 text, base64) of the base's
-- pieces RELATIVE TO THE PLOT CENTRE; capped at MAX2 characters (the hub's baseMax). Still nothing personal in it.
M.MAX2 = 32000
M.TAG2 = "OB2"
M.SEAT3 = true -- obuild3 (OUTPOST-BUILD-2's leftover: a partner saw snapped kit pieces on the bumpy ground): the snapped heights travel with the base
function M.encode2(room, base)
  if not (base and type(room) == "string") then return nil end
  local S = require("src.colosseum.plus.outpost.OutpostState")
  local Lib = require("src.colosseum.plus.outpost.OutpostLibrary")
  local bp = { v = 1, kind = "outpost_blueprint", name = "BASE", pieces = {}, groups = {} }
  local function r2(v) return floor(v * 100 + 0.5) / 100 end
  for _, p in ipairs(base.pieces or {}) do
    if D.BUILD[p.b] then
      local t = S.T(p)
      local q = { b = p.b, x = r2(p.x - base.x), z = r2(p.z - base.z), dy = p.dy, y = (not p.dy) and p.y or nil }
      for _, k in ipairs({ "rx", "ry", "rz" }) do local v = r2((t[k] or 0) % 360); if v ~= 0 then q[k] = v end end
      for _, k in ipairs({ "sx", "sy", "sz" }) do local v = r2(t[k] or 1); if v ~= 1 then q[k] = v end end
      q.mat, q.col, q.mx = p.mat, p.col, p.mx and true or nil
      if D.BUILD[p.b].statue and tonumber(p.sp) then q.sp, q.sh = floor(tonumber(p.sp)), p.sh and true or nil end -- cpstat2: a statue's species index + purified flag (nothing personal)
      bp.pieces[#bp.pieces + 1] = q
      do local old = D.BUILD[p.b].old; if old then q.b = old; bp.more = bp.more or {}; bp.more[#bp.pieces] = p.b end end -- outunlock1: an older client gets a stand-in, the real id rides beside it (OutpostBlueprint.MORE_GROUP)
      if M.SEAT3 and p.seatY and not p.dy then bp.seats = bp.seats or {}; bp.seats[#bp.pieces] = p.seatY end -- obuild3: a snapped kit piece's level (OutpostBlueprint.SEAT_GROUP; an older client skips it)
    end
  end
  local code, why = Lib.shareCode(bp)
  if not code then return nil, why end
  local out = ("%s|%s|%d|%d|%s"):format(M.TAG2, (room:gsub("^plus:", "")), floor(base.x), floor(base.z), code)
  if #out > M.MAX2 and bp.seats then -- obuild3: a base only just under the cap: better seen without the heights than not at all
    bp.seats = nil
    code = Lib.shareCode(bp)
    out = code and ("%s|%s|%d|%d|%s"):format(M.TAG2, (room:gsub("^plus:", "")), floor(base.x), floor(base.z), code) or out
  end
  if #out > M.MAX2 then return nil, "long" end
  return out, #bp.pieces
end
function M.decode2(s)
  if type(s) ~= "string" or #s > M.MAX2 then return nil end
  local room, cx, cz, code = s:match("^OB2|([%w_]+)|(%-?%d+)|(%-?%d+)|(OB[ZT]1:[%w%+/=]+)$")
  if not room then return nil end
  local Lib = require("src.colosseum.plus.outpost.OutpostLibrary")
  local bp = Lib.fromCode(code)
  if not bp then return nil end
  cx, cz = tonumber(cx), tonumber(cz)
  local base = { room = "plus:" .. room, x = cx, z = cz, pieces = {}, v2 = true }
  for i, q in ipairs(bp.pieces) do
    local p = { n = i, b = q.b, x = cx + q.x, z = cz + q.z, dy = q.dy, y = q.y, rx = q.rx, rz = q.rz, sx = q.sx, sy = q.sy, sz = q.sz, mat = q.mat, col = q.col, mx = q.mx }
    p.sp, p.sh = q.sp, q.sh -- cpstat2
    do local m = bp.more and bp.more[i]; if m and D.BUILD[m] then p.b = m end end -- outunlock1: (a piece newer than this client keeps its stand-in)
    if not p.dy and bp.seats then p.seatY = bp.seats[i] end -- obuild3
    local ry = (q.ry or 0) % 360
    if ry % 90 == 0 then p.r = floor(ry / 90) % 4 else p.ry = ry end
    base.pieces[#base.pieces + 1] = p
  end
  return base
end
function M.decodeAny(s)
  if type(s) ~= "string" then return nil end
  if s:sub(1, 4) == "OB2|" then return M.decode2(s) end
  return M.decode(s)
end

function M.decode(s)
  if type(s) ~= "string" or #s > M.MAX_LEN then return nil end
  local tag, room, cx, cz, body = s:match("^(%w+)|([%w_]+)|(%-?%d+)|(%-?%d+)|([%w~]*)$")
  if tag ~= M.TAG then return nil end
  cx, cz = tonumber(cx), tonumber(cz)
  local base = { room = "plus:" .. room, x = cx, z = cz, pieces = {} }
  local i, n = 1, 0
  while i <= #body do
    local chunk = body:sub(i, i + 7)
    if #chunk < 8 then return nil end
    local bi, dx, dz = un36(chunk:sub(1, 2)), un36(chunk:sub(3, 4)), un36(chunk:sub(5, 6))
    local r, st = tonumber(chunk:sub(7, 7)), chunk:sub(8, 8)
    local bd = bi and D.BUILDS[bi]
    if not (bd and dx and dz and r and r <= 3 and dx <= 96 and dz <= 96 and (st == "0" or st == "1" or st == "2")) then return nil end
    i = i + 8
    n = n + 1
    local p = { n = n, b = bd.id, x = cx + (dx - 48) * 2, z = cz + (dz - 48) * 2, r = r, state = st }
    if body:sub(i, i) == "~" then
      p.species = un36(body:sub(i + 1, i + 3))
      if not p.species then return nil end
      i = i + 4
    end
    base.pieces[#base.pieces + 1] = p
  end
  return base
end

return M
