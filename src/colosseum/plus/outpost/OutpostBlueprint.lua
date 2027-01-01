-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS BLUEPRINTS (BUILD round 1 foundation for the blueprint / prefab round, COLOSSEUM_PLUS.md 43.10). Pure.
-- A BLUEPRINT is a set of pieces relative to an origin, free of any base or road:
--   { v = 1, kind = "outpost_blueprint", name, pieces = { { b, x, y, z, rx, ry, rz, sx, sy, sz, mat, col, g } }, groups =
--     { [g] = { name } } }  (x / z relative to the origin, ry absolute degrees; defaults left out)
-- M.capture(base, filter) -> blueprint (a whole base, a group, or any list of piece numbers)
-- M.encode(bp) -> text (the shareable file / clipboard: "OBP1" + one line per piece of key=value words - readable, diffable,
--   no code; M.decode refuses anything else) ; M.decode(text) -> bp | nil, why
-- M.plan(bp, ox, oz, turn, mirror) -> placements { b, x, z, opts } for OutpostState.place (turned by quarter turns about the
--   origin, mirrored across X); M.cost(bp) -> kits needed { [build id] = n }

local D = require("src.colosseum.plus.outpost.OutpostData")
local S = require("src.colosseum.plus.outpost.OutpostState")

local M = {}
M.TAG = "OBP1"
M.MAX_PIECES = 4000
local floor = math.floor
local KEYS = { "y", "dy", "rx", "ry", "rz", "sx", "sy", "sz" } -- build3: + dy (the editor's datum height)

local function num(v) v = floor(v * 100 + 0.5) / 100; if v == floor(v) then return tostring(floor(v)) end return tostring(v) end

function M.capture(base, filter, name)
  local bp = { v = 1, kind = "outpost_blueprint", name = name or "BLUEPRINT", pieces = {}, groups = {} }
  local pick = {}
  if type(filter) == "table" then for _, n in ipairs(filter) do pick[n] = true end end
  local list = {}
  for _, p in ipairs(base.pieces or {}) do
    local ok = filter == nil or (type(filter) == "number" and p.g == filter) or pick[p.n]
    if ok and p.b ~= "claim" then list[#list + 1] = p end
  end
  if #list == 0 then return bp end
  local x0, z0 = math.huge, math.huge
  for _, p in ipairs(list) do x0, z0 = math.min(x0, p.x), math.min(z0, p.z) end
  local ox, oz = floor(x0 / 8) * 8, floor(z0 / 8) * 8
  for _, p in ipairs(list) do
    local t = S.T(p)
    local q = { b = p.b, x = p.x - ox, z = p.z - oz }
    for _, k in ipairs(KEYS) do if t[k] ~= S.DEFAULT_T[k] then q[k] = t[k] end end
    q.mat, q.col, q.g = p.mat, p.col, p.g
    q.dy = p.dy -- build3
    q.mx = p.mx and true or nil -- build4: a mirrored piece
    q.sp, q.sh = p.sp, p.sh -- cpstat2
    if q.g and base.groups and base.groups[q.g] then bp.groups[q.g] = { name = base.groups[q.g].name } end
    bp.pieces[#bp.pieces + 1] = q
  end
  return bp
end

function M.encode(bp)
  local out = { M.TAG .. " " .. (tostring(bp.name or "BLUEPRINT"):gsub("[^%w _%-]", ""):sub(1, 32)) }
  for g, gr in pairs(bp.groups or {}) do out[#out + 1] = ("group %d %s"):format(g, (tostring(gr.name):gsub("[^%w _%-]", ""):sub(1, 32))) end
  for _, q in ipairs(bp.pieces) do
    local w = { "b=" .. q.b, "x=" .. num(q.x), "z=" .. num(q.z) }
    for _, k in ipairs(KEYS) do if q[k] then w[#w + 1] = k .. "=" .. num(q[k]) end end
    if q.mat then w[#w + 1] = "mat=" .. q.mat end
    if q.col then w[#w + 1] = "col=" .. q.col end
    if q.g then w[#w + 1] = "g=" .. q.g end
    if q.mx then w[#w + 1] = "mx=1" end -- build4
    if tonumber(q.sp) then w[#w + 1] = "sp=" .. floor(tonumber(q.sp)); if q.sh then w[#w + 1] = "sh=1" end end -- cpstat2: a statue pedestal's POKeMON
    out[#out + 1] = table.concat(w, " ")
  end
  -- obuild3: a shared BASE's snapped heights (bp.seats[i] = piece i's level above the datum, u): one "group" line, because an
  -- older client refuses a whole base over an unknown key=value but reads any group line as a group's name and moves on
  if bp.seats and next(bp.seats) then
    local w = {}
    for i = 1, #bp.pieces do local v = tonumber(bp.seats[i]); if v then w[#w + 1] = ("%d:%d"):format(i, floor(v * 100 + 0.5)) end end
    if #w > 0 then out[#out + 1] = ("group %d S1 %s"):format(M.SEAT_GROUP, table.concat(w, ",")) end
  end
  -- outunlock1: pieces an older client does not know (bp.more[i] = piece i's real id; its b = a stand-in), the same way
  if bp.more and next(bp.more) then
    local w = {}
    for i = 1, #bp.pieces do if bp.more[i] then w[#w + 1] = i .. ":" .. bp.more[i] end end
    if #w > 0 then out[#out + 1] = ("group %d M1 %s"):format(M.MORE_GROUP, table.concat(w, ",")) end
  end
  return table.concat(out, "\n") .. "\n"
end
M.MORE_GROUP = 990004 -- outunlock1
M.SEAT_GROUP = 990003 -- obuild3: (no base numbers its groups that high)

function M.decode(text)
  if type(text) ~= "string" or #text > 400000 then return nil, "text" end
  local lines = {}
  for l in text:gmatch("[^\r\n]+") do lines[#lines + 1] = l end
  local head = lines[1] or ""
  if head:sub(1, #M.TAG) ~= M.TAG then return nil, "tag" end
  local bp = { v = 1, kind = "outpost_blueprint", name = head:sub(#M.TAG + 2), pieces = {}, groups = {} }
  for i = 2, #lines do
    local l = lines[i]
    local g, gname = l:match("^group (%d+) ?(.*)$")
    if g and tonumber(g) == M.SEAT_GROUP and gname:sub(1, 3) == "S1 " then -- obuild3: the snapped heights
      bp.seats = {}
      for i2, v in gname:sub(4):gmatch("(%d+):(%-?%d+)") do
        i2, v = tonumber(i2), tonumber(v)
        if i2 >= 1 and i2 <= M.MAX_PIECES and v >= -20000 and v <= 40000 then bp.seats[i2] = v / 100 end
      end
    elseif g and tonumber(g) == M.MORE_GROUP and gname:sub(1, 3) == "M1 " then -- outunlock1: the real ids of stand-ins
      bp.more = {}
      for i2, id in gname:sub(4):gmatch("(%d+):([%w_]+)") do
        i2 = tonumber(i2)
        if i2 >= 1 and i2 <= M.MAX_PIECES and #id <= 48 then bp.more[i2] = id end
      end
    elseif g then bp.groups[tonumber(g)] = { name = gname }
    else
      local q = {}
      for k, v in l:gmatch("(%w+)=(%S+)") do
        if k == "b" then if not D.BUILD[v] then return nil, "build " .. v end; q.b = v
        elseif k == "mat" then if not D.MATERIAL[v] then return nil, "mat " .. v end; q.mat = v
        elseif k == "col" then if not D.rgb(v) then return nil, "col " .. v end; q.col = v
        elseif k == "g" then q.g = tonumber(v)
        elseif k == "mx" then if v ~= "1" and v ~= "0" then return nil, "mx" end; q.mx = (v == "1") or nil -- build4
        elseif k == "sp" then local n = tonumber(v); if not n or n ~= floor(n) or n < 1 or n > 999 then return nil, "sp" end; q.sp = n -- cpstat2
        elseif k == "sh" then if v ~= "1" and v ~= "0" then return nil, "sh" end; q.sh = (v == "1") or nil -- cpstat2
        elseif k == "x" or k == "z" or k == "y" or k == "dy" or k == "rx" or k == "ry" or k == "rz" or k == "sx" or k == "sy" or k == "sz" then
          local n = tonumber(v); if not n or n ~= n or math.abs(n) > 1e5 then return nil, "num " .. k end; q[k] = n
        else return nil, "key " .. k end
      end
      if not (q.b and q.x and q.z) then return nil, "line " .. i end
      for _, k in ipairs({ "sx", "sy", "sz" }) do if q[k] and (q[k] < 0.1 or q[k] > 20) then return nil, "scale" end end
      bp.pieces[#bp.pieces + 1] = q
      if #bp.pieces > M.MAX_PIECES then return nil, "big" end
    end
  end
  return bp
end

-- the placements of a blueprint at (ox, oz) turned `turn` quarter turns (clockwise seen from above, about the origin),
-- mirrored across X when `mirror`
function M.plan(bp, ox, oz, turn, mirror)
  turn = (turn or 0) % 4
  local out = {}
  for _, q in ipairs(bp.pieces) do
    local x, z = q.x, q.z
    local ry = q.ry or 0
    if mirror then x = -x; ry = -ry end
    for _ = 1, turn do x, z = z, -x; ry = ry + 90 end
    local opts = { mat = q.mat, col = q.col, g = q.g }
    for _, k in ipairs(KEYS) do opts[k] = q[k] end
    opts.mx = q.mx -- build4
    if mirror then opts.mx = (not q.mx) or nil; opts.rz = q.rz and -q.rz or nil end -- build4: a true reflection
    opts.ry = ry % 360
    if opts.ry == 0 then opts.ry = nil end
    out[#out + 1] = { b = q.b, x = ox + x, z = oz + z, opts = opts }
  end
  return out
end

function M.cost(bp)
  local need = {}
  for _, q in ipairs(bp.pieces) do need[q.b] = (need[q.b] or 0) + 1 end
  return need
end

return M
