-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ORRE OUTPOSTS, BUILD round 4 (COLOSSEUM_PLUS.md 43.29): BLUEPRINTS AND PREFABS - the player's BLUEPRINT LIBRARY. Pure
-- except for the file system it is handed (M.fs: love.filesystem by default, a table in the tests).
--   * CAPTURE a selection / a group / a whole building / the base as a blueprint RELATIVE to its footprint's centre and its
--     bottom (outpost/OutpostBlueprint's OBP1 text: one `key=value` line a piece, no code; a mirrored piece keeps mx=1).
--   * the LIBRARY: every blueprint is one small text FILE in the save folder (colosseum_plus/blueprints/<name>.obp): SAVE,
--     LIST, LOAD, DELETE; the built-in PREFABS (a cottage, a two-storey house, a market stall, a guard tower, a garden wall)
--     sit before the player's own; blueprints SHARED by other players (the online inbox) after them.
--   * EXPORT = the file copied to colosseum_plus/blueprints/export/ + its text on the clipboard; IMPORT = OBP1 text or a
--     SHARE CODE from the clipboard, or every .obp dropped into colosseum_plus/blueprints/import/ (moved into the library).
--   * a SHARE CODE ("OBZ1:" + base64 of the zlib'd OBP1 text; "OBT1:" + base64 when no zlib) is one line a chat or the online
--     layer can carry; the SHARING HOOKS for BUILD r5 (the outpost service, COLOSSEUM_PLUS.md 43.8): M.share puts the code in
--     M.outbox and hands it to M.transport (nil until the wire lands: OutpostNet.blueprintMsg builds the relay message);
--     M.receive files what arrives into M.inbox (shown as SHARED in the library).
--   * PLAN a blueprint anywhere: centred on a point, on a level, turned by quarter turns, mirrored (a true reflection);
--     its COST in materials and kits; DUPLICATE A WHOLE BUILDING (the touching pieces around one, pasted beside it).

local D = require("src.colosseum.plus.outpost.OutpostData")
local BP = require("src.colosseum.plus.outpost.OutpostBlueprint")

local M = {}
M.DIR = "colosseum_plus/blueprints"
M.EXPORT = M.DIR .. "/export"
M.IMPORT = M.DIR .. "/import"
M.EXT = ".obp"
M.MAX_CODE = 600000
M.outbox, M.inbox = {}, {}
M.transport = nil -- BUILD r5: fn(msg) sends { op = "bp_put", s = code, name } through the outpost service
M.stats = { saved = 0, loaded = 0, exported = 0, imported = 0, shared = 0, placed = 0, dups = 0, refused = 0 }

local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local function E() return require("src.colosseum.plus.outpost.OutpostEdit") end

-- ---- the file system (injectable) ------------------------------------------------------------------------------------------
function M.fsys()
  if M.fs then return M.fs end
  local lf = love and love.filesystem
  if not lf then return nil end
  return {
    read = function(p) local ok, s = pcall(lf.read, p); return ok and s or nil end,
    write = function(p, s) local ok, r = pcall(lf.write, p, s); return ok and r and true or false end,
    list = function(d) local ok, l = pcall(lf.getDirectoryItems, d); return ok and l or {} end,
    remove = function(p) local ok, r = pcall(lf.remove, p); return ok and r end,
    mkdir = function(d) pcall(lf.createDirectory, d) end,
    real = function(p) local ok, s = pcall(lf.getSaveDirectory); return ok and s and (s .. "/" .. p) or p end,
  }
end

function M.slug(name)
  local s = tostring(name or "BLUEPRINT"):lower():gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
  if s == "" then s = "blueprint" end
  return s:sub(1, 40)
end

-- ---- capture (relative to the footprint centre / the bottom) ---------------------------------------------------------------
-- ns = piece numbers (a selection, a group's members, a building) -> bp, size { w, d, h }
function M.capture(base, ns, name)
  local Ed = E()
  local list = {}
  for _, n in ipairs(ns or {}) do local p = Ed.pieceAt(base, n); if p and p.b ~= "claim" and D.BUILD[p.b] then list[#list + 1] = n end end
  local bp = { v = 1, kind = "outpost_blueprint", name = tostring(name or "BLUEPRINT"):upper():gsub("[^%w _%-]", ""):sub(1, 32), pieces = {}, groups = {} }
  if #list == 0 then return bp, { w = 0, d = 0, h = 0 } end
  local b = Ed.bounds(base, list)
  local cx, cz, y0 = (b[1] + b[4]) / 2, (b[3] + b[6]) / 2, b[2]
  if b[2] < -1.5 and b[5] > 0 then y0 = 0 end -- (a building with a basement keeps its ground floor at the ground: placed, it digs its own pit)
  local function r2(v) return floor(v * 100 + 0.5) / 100 end
  for _, n in ipairs(list) do
    local p = Ed.pieceAt(base, n)
    local t = Ed.T(p)
    local q = { b = p.b, x = r2(t.x - cx), z = r2(t.z - cz), dy = r2(t.y - y0) }
    if q.dy == 0 then q.dy = nil end
    for _, k in ipairs({ "rx", "ry", "rz" }) do local v = r2((t[k] or 0) % 360); if v ~= 0 then q[k] = v end end
    for _, k in ipairs({ "sx", "sy", "sz" }) do local v = r2(t[k] or 1); if v ~= 1 then q[k] = v end end
    q.mat, q.col, q.mx = p.mat, p.col, p.mx and true or nil
    bp.pieces[#bp.pieces + 1] = q
  end
  return bp, { w = b[4] - b[1], d = b[6] - b[3], h = b[5] - b[2] }
end

-- the blueprint's size (from its pieces' boxes)
function M.size(bp)
  local Ed = E()
  local tmp = { pieces = {} }
  local ns = {}
  for i, q in ipairs(bp.pieces) do
    local p = { n = i, b = q.b, x = q.x, z = q.z }
    Ed.setT(p, { y = q.dy or q.y or 0, rx = q.rx, ry = q.ry, rz = q.rz, sx = q.sx, sy = q.sy, sz = q.sz })
    tmp.pieces[#tmp.pieces + 1] = p
    ns[#ns + 1] = i
  end
  if #ns == 0 then return { w = 0, d = 0, h = 0, b = { 0, 0, 0, 0, 0, 0 } } end
  local b = Ed.bounds(tmp, ns)
  return { w = b[4] - b[1], d = b[6] - b[3], h = b[5] - b[2], b = b }
end

-- ---- plan / cost -----------------------------------------------------------------------------------------------------------
-- the blueprint centred on (x, z) with its bottom at y (above the datum), turned `turn` quarter turns, mirrored across its X
-- -> a builder plan { { b, t = { x, y, z, rx, ry, rz, sx, sy, sz }, mat, col, mx } } for OutpostEdit.build (one command)
function M.planAt(bp, x, y, z, turn, mirror)
  local out = {}
  for _, it in ipairs(BP.plan(bp, x, z, turn or 0, mirror)) do
    local o = it.opts
    local t = { x = it.x, z = it.z, y = (y or 0) + (o.dy or o.y or 0), rx = o.rx or 0, ry = o.ry or 0, rz = o.rz or 0, sx = o.sx or 1, sy = o.sy or 1, sz = o.sz or 1 }
    out[#out + 1] = { b = it.b, t = t, mat = o.mat, col = o.col, mx = o.mx or nil }
  end
  return out
end

-- what the blueprint takes from the bag: { [material or "b:<kit>"] = n }
function M.cost(bp)
  local Ed = E()
  local need = {}
  for _, q in ipairs(bp.pieces) do
    local p = { b = q.b, x = 0, z = 0 }
    Ed.setT(p, { y = 0, sx = q.sx or 1, sy = q.sy or 1, sz = q.sz or 1 })
    for id, n in pairs(Ed.cost(p)) do need[id] = (need[id] or 0) + n end
  end
  return need
end

-- ---- the library -----------------------------------------------------------------------------------------------------------
M.cache = nil
function M.invalidate() M.cache = nil end
-- entries: { id, name, n, kind = "prefab" | "saved" | "shared", path?, bp? }
function M.list()
  if M.cache then return M.cache end
  local out = {}
  for _, pf in ipairs(M.PREFABS) do out[#out + 1] = { id = "prefab:" .. pf.id, name = pf.name, kind = "prefab", prefab = pf, desc = pf.desc } end
  local fs = M.fsys()
  if fs then
    local files = fs.list(M.DIR)
    table.sort(files)
    for _, fn in ipairs(files) do
      if fn:sub(-#M.EXT) == M.EXT then
        local text = fs.read(M.DIR .. "/" .. fn)
        local head = text and text:match("^(OBP1[^\r\n]*)")
        if head then
          local n = 0
          for _ in text:gmatch("\nb=") do n = n + 1 end
          out[#out + 1] = { id = "file:" .. fn, name = head:sub(6) ~= "" and head:sub(6) or fn, kind = "saved", path = M.DIR .. "/" .. fn, n = n }
        end
      end
    end
  end
  for i, s in ipairs(M.inbox) do out[#out + 1] = { id = "shared:" .. i, name = s.name or "SHARED", kind = "shared", code = s.code, from = s.from } end
  M.cache = out
  return out
end

-- an entry -> its blueprint
function M.load(e)
  if not e then return nil, "none" end
  if e.bp then return e.bp end
  local bp, why
  if e.kind == "prefab" then bp = M.prefab(e.prefab.id)
  elseif e.kind == "shared" then bp, why = M.fromCode(e.code)
  else
    local fs = M.fsys()
    local text = fs and fs.read(e.path)
    if not text then return nil, "read" end
    bp, why = BP.decode(text)
  end
  if bp then e.bp = bp; e.n = #bp.pieces; M.stats.loaded = M.stats.loaded + 1 end
  return bp, why
end

-- SAVE a blueprint into the library -> entry id, path | nil, why
function M.save(bp, name)
  local fs = M.fsys()
  if not fs then return nil, "fs" end
  if not (bp and #bp.pieces > 0) then return nil, "empty" end
  if #bp.pieces > BP.MAX_PIECES then return nil, "big" end
  bp.name = tostring(name or bp.name or "BLUEPRINT"):upper():gsub("[^%w _%-]", ""):sub(1, 32)
  fs.mkdir(M.DIR)
  local stem = M.slug(bp.name)
  local fn = stem .. M.EXT
  local k = 1
  local have = {}
  for _, f in ipairs(fs.list(M.DIR)) do have[f] = true end
  while have[fn] do k = k + 1; fn = stem .. "_" .. k .. M.EXT end
  if not fs.write(M.DIR .. "/" .. fn, BP.encode(bp)) then return nil, "write" end
  M.invalidate()
  M.stats.saved = M.stats.saved + 1
  return "file:" .. fn, M.DIR .. "/" .. fn
end

function M.delete(e)
  if not (e and e.kind == "saved") then return false, "prefab" end
  local fs = M.fsys()
  if not (fs and fs.remove(e.path)) then return false, "remove" end
  M.invalidate()
  return true
end

-- EXPORT: the blueprint's file into export/ (its real path for the player) + its text on the clipboard
function M.export(bp)
  local fs = M.fsys()
  if not (fs and bp) then return nil, "fs" end
  fs.mkdir(M.EXPORT)
  local path = M.EXPORT .. "/" .. M.slug(bp.name) .. M.EXT
  local text = BP.encode(bp)
  if not fs.write(path, text) then return nil, "write" end
  if love and love.system and love.system.setClipboardText then pcall(love.system.setClipboardText, text) end
  M.stats.exported = M.stats.exported + 1
  return fs.real and fs.real(path) or path, text
end

-- IMPORT text (OBP1 or a share code) -> bp | nil, why
function M.importText(text)
  if type(text) ~= "string" then return nil, "text" end
  text = text:gsub("^%s+", "")
  if text:sub(1, 5) == "OBZ1:" or text:sub(1, 5) == "OBT1:" then return M.fromCode(text:match("^(%S+)")) end
  return BP.decode(text)
end
-- IMPORT from the clipboard into the library -> entry id | nil, why
function M.importClipboard()
  local text
  if love and love.system and love.system.getClipboardText then local ok, s = pcall(love.system.getClipboardText); text = ok and s or nil end
  local bp, why = M.importText(text)
  if not bp then M.stats.refused = M.stats.refused + 1; return nil, why or "text" end
  local id = M.save(bp, bp.name)
  if id then M.stats.imported = M.stats.imported + 1 end
  return id, bp
end
-- every .obp in import/ checked and moved into the library -> count, refused
function M.importFolder()
  local fs = M.fsys()
  if not fs then return 0, 0 end
  fs.mkdir(M.IMPORT)
  local n, bad = 0, 0
  for _, fn in ipairs(fs.list(M.IMPORT)) do
    if fn:sub(-#M.EXT) == M.EXT or fn:sub(-4) == ".txt" then
      local text = fs.read(M.IMPORT .. "/" .. fn)
      local bp = text and M.importText(text)
      if bp and M.save(bp, bp.name) then fs.remove(M.IMPORT .. "/" .. fn); n = n + 1 else bad = bad + 1 end
    end
  end
  M.stats.imported = M.stats.imported + n
  M.stats.refused = M.stats.refused + bad
  return n, bad
end

-- ---- share codes -----------------------------------------------------------------------------------------------------------
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
function M.b64(s)
  local out = {}
  for i = 1, #s, 3 do
    local a, b, c = s:byte(i, i + 2)
    local n = a * 65536 + (b or 0) * 256 + (c or 0)
    local c1, c2, c3, c4 = floor(n / 262144) % 64, floor(n / 4096) % 64, floor(n / 64) % 64, n % 64
    out[#out + 1] = B64:sub(c1 + 1, c1 + 1) .. B64:sub(c2 + 1, c2 + 1) .. (b and B64:sub(c3 + 1, c3 + 1) or "=") .. (c and B64:sub(c4 + 1, c4 + 1) or "=")
  end
  return table.concat(out)
end
local UN = {}
for i = 1, 64 do UN[B64:byte(i)] = i - 1 end
function M.unb64(s)
  s = s:gsub("[^%w%+/=]", "")
  if #s % 4 ~= 0 then return nil end
  local out = {}
  for i = 1, #s, 4 do
    local a, b, c, d = s:byte(i, i + 3)
    local va, vb = UN[a], UN[b]
    if not (va and vb) then return nil end
    local vc, vd = UN[c], UN[d]
    local n = va * 262144 + vb * 4096 + (vc or 0) * 64 + (vd or 0)
    out[#out + 1] = string.char(floor(n / 65536) % 256)
    if c ~= 61 then if not vc then return nil end; out[#out + 1] = string.char(floor(n / 256) % 256) end
    if d ~= 61 then if not vd then return nil end; out[#out + 1] = string.char(n % 256) end
  end
  return table.concat(out)
end
local function zlib() return love and love.data and love.data.compress and love.data.decompress end
function M.shareCode(bp)
  local text = BP.encode(bp)
  local code
  if zlib() then
    local ok, z = pcall(love.data.compress, "string", "zlib", text, 9)
    if ok and z then code = "OBZ1:" .. M.b64(z) end
  end
  code = code or ("OBT1:" .. M.b64(text))
  if #code > M.MAX_CODE then return nil, "big" end
  return code
end
function M.fromCode(code)
  if type(code) ~= "string" or #code > M.MAX_CODE then return nil, "code" end
  local tag, body = code:sub(1, 5), code:sub(6)
  local raw = M.unb64(body)
  if not raw then return nil, "b64" end
  if tag == "OBZ1:" then
    if not zlib() then return nil, "zlib" end
    local ok, t = pcall(love.data.decompress, "string", "zlib", raw)
    if not ok or type(t) ~= "string" then return nil, "zlib" end
    raw = t
  elseif tag ~= "OBT1:" then return nil, "tag" end
  return BP.decode(raw)
end

-- SHARING HOOKS (BUILD r5 wires them to the outpost service): out -> M.outbox (+ M.transport), in -> M.inbox
function M.share(bp)
  local code, why = M.shareCode(bp)
  if not code then return nil, why end
  local msg = require("src.colosseum.plus.outpost.OutpostNet").blueprintMsg(code, bp.name)
  M.outbox[#M.outbox + 1] = { code = code, name = bp.name, msg = msg }
  while #M.outbox > 16 do table.remove(M.outbox, 1) end
  if M.transport and msg then pcall(M.transport, msg) end
  if love and love.system and love.system.setClipboardText then pcall(love.system.setClipboardText, code) end
  M.stats.shared = M.stats.shared + 1
  return code, msg
end
function M.receive(code, from, name)
  local bp = M.fromCode(code)
  if not bp then M.stats.refused = M.stats.refused + 1; return false end
  for _, s in ipairs(M.inbox) do if s.code == code then return true end end
  M.inbox[#M.inbox + 1] = { code = code, from = from, name = name or bp.name }
  while #M.inbox > 32 do table.remove(M.inbox, 1) end
  M.invalidate()
  return true
end

-- ---- buildings -------------------------------------------------------------------------------------------------------------
-- the BUILDING around piece n: every piece whose box touches it, and theirs ... (64 u buckets) -> ns
function M.building(base, n, pad)
  local Ed = E()
  pad = pad or 1.5
  if not Ed.pieceAt(base, n) then return {} end
  local boxes, buckets = {}, {}
  local CELL = 64
  for _, p in ipairs(base.pieces) do
    if p.b ~= "claim" and D.BUILD[p.b] then
      local b = Ed.bounds({ pieces = { p } }, { p.n })
      boxes[p.n] = b
      for i = floor((b[1] - pad) / CELL), floor((b[4] + pad) / CELL) do
        for j = floor((b[3] - pad) / CELL), floor((b[6] + pad) / CELL) do
          local k = i * 100000 + j
          buckets[k] = buckets[k] or {}
          local bk = buckets[k]
          bk[#bk + 1] = p.n
        end
      end
    end
  end
  local function touch(a, b)
    return a[1] - pad <= b[4] and b[1] - pad <= a[4] and a[3] - pad <= b[6] and b[3] - pad <= a[6] and a[2] - pad <= b[5] and b[2] - pad <= a[5]
  end
  local seen, out, queue = { [n] = true }, { n }, { n }
  while #queue > 0 do
    local cur = table.remove(queue)
    local b = boxes[cur]
    if b then
      for i = floor((b[1] - pad) / CELL), floor((b[4] + pad) / CELL) do
        for j = floor((b[3] - pad) / CELL), floor((b[6] + pad) / CELL) do
          for _, m in ipairs(buckets[i * 100000 + j] or {}) do
            if not seen[m] and touch(b, boxes[m]) then seen[m] = true; out[#out + 1] = m; queue[#queue + 1] = m end
          end
        end
      end
    end
  end
  table.sort(out)
  return out
end

-- DUPLICATE A WHOLE BUILDING (the one around piece n): pasted beside it (+X, -X, +Z, -Z: the first side with room) -> ok, ns | why
function M.dupBuilding(ed, n, gap)
  local Ed = E()
  local ns = M.building(ed.base, n)
  if #ns == 0 then return false, "none" end
  local clip = Ed.copySel(ed, ns)
  local cx, _, cz, b = Ed.centre(ed.base, ns)
  gap = gap or 8
  local w, d = b[4] - b[1], b[6] - b[3]
  local why
  local mine = {}
  for _, k in ipairs(ns) do mine[k] = true end
  local others = {}
  for _, p in ipairs(ed.base.pieces) do if not mine[p.n] and p.b ~= "claim" and D.BUILD[p.b] then others[#others + 1] = Ed.bounds({ pieces = { p } }, { p.n }) end end
  for _, s in ipairs({ { w + gap, 0 }, { -(w + gap), 0 }, { 0, d + gap }, { 0, -(d + gap) } }) do
    -- (room = the copy's box clear of every other piece)
    local bx0, bz0, bx1, bz1 = b[1] + s[1] + 0.5, b[3] + s[2] + 0.5, b[4] + s[1] - 0.5, b[6] + s[2] - 0.5
    local clear = true
    for _, o in ipairs(others) do if o[1] < bx1 and bx0 < o[4] and o[3] < bz1 and bz0 < o[6] and o[2] < b[5] and b[2] < o[5] then clear = false; break end end
    if clear then
      local ok, r = Ed.paste(ed, clip, cx + s[1], b[2], cz + s[2], 0)
      if ok then M.stats.dups = M.stats.dups + 1; return true, r end
      why = r
    else why = why or "room" end
  end
  M.stats.refused = M.stats.refused + 1
  return false, why
end

-- ---- PREFABS (built-in blueprints, made from the modular kit by code: original) ------------------------------------------
local function Pc(list, b, x, dy, z, ry, ex)
  local q = { b = b, x = x, z = z, dy = dy ~= 0 and dy or nil, ry = (ry and ry % 360 ~= 0) and ry % 360 or nil }
  for k, v in pairs(ex or {}) do q[k] = v end
  list[#list + 1] = q
  return q
end
local function roof(list, box, y, spec)
  for _, it in ipairs(E().roofPlan(box, y, spec)) do
    local t = it.t
    local q = { b = it.b, x = t.x, z = t.z, dy = t.y }
    for _, k in ipairs({ "rx", "ry", "rz" }) do local v = (t[k] or 0) % 360; if math.abs(v) > 1e-6 then q[k] = floor(v * 100 + 0.5) / 100 end end
    for _, k in ipairs({ "sx", "sy", "sz" }) do local v = t[k] or 1; if math.abs(v - 1) > 1e-6 then q[k] = floor(v * 1000 + 0.5) / 1000 end end
    list[#list + 1] = q
  end
end
-- four walls round a square of `half` u (32 u panels), bottom at dy; kinds[side][i] picks the panel (N, E, S, W; west -> east /
-- south -> north order)
local function ring(list, half, dy, kinds, default)
  local n = floor(half * 2 / 32)
  for i = 1, n do
    local u = -half + 16 + (i - 1) * 32
    Pc(list, (kinds.N and kinds.N[i]) or default, u, dy, half, 0)
    Pc(list, (kinds.S and kinds.S[i]) or default, u, dy, -half, 180)
    Pc(list, (kinds.E and kinds.E[i]) or default, half, dy, u, 90)
    Pc(list, (kinds.W and kinds.W[i]) or default, -half, dy, u, 270)
  end
end
local function grid(list, b, half, dy)
  local n = floor(half * 2 / 32)
  for i = 1, n do for j = 1, n do Pc(list, b, -half + 16 + (i - 1) * 32, dy, -half + 16 + (j - 1) * 32, 0) end end
end

M.PREFABS = {
  { id = "cottage", name = "COTTAGE", desc = "a one-room cottage: stone plinth, framed walls, a door, three windows, a gable roof, a table and chairs inside",
    build = function(L)
      grid(L, "m_foundation", 32, 0)
      ring(L, 32, 4, { N = { "m_window_wall", "m_wall" }, S = { "m_doorway", "m_window_wall" }, E = { "m_wall", "m_window_wall" } }, "m_wall")
      Pc(L, "m_door", -16, 4, -32, 180)
      roof(L, { -32, -32, 32, 32 }, 30, { style = "gable", pitch = 32, over = 4, axis = "x" })
      Pc(L, "m_chimney", 20, 40, 10, 0)
      Pc(L, "m_table", 6, 4, 8, 0); Pc(L, "m_chair", 6, 4, 0, 180); Pc(L, "m_chair", 6, 4, 16, 0)
      Pc(L, "m_shelf", -29.5, 12, 12, 90)
      Pc(L, "m_planter", -16, 12, 35, 0); Pc(L, "m_awning", -16, 25, -36, 180)
    end },
  { id = "house2", name = "TWO-STOREY HOUSE", desc = "two storeys over a stone plinth: a doorway and windows, a stair up through a stairwell, a hip roof",
    build = function(L)
      grid(L, "m_foundation", 32, 0)
      ring(L, 32, 4, { N = { "m_window_wall", "m_window_wall" }, S = { "m_doorway", "m_wall" }, W = { "m_window_wall", "m_wall" } }, "m_wall")
      Pc(L, "m_door", -16, 4, -32, 180)
      Pc(L, "m_stairs", 20, 4, -14, 0)                                    -- up from the front room, out onto the upper floor
      for _, c in ipairs({ { -16, -16 }, { -16, 16 }, { 16, 16 } }) do Pc(L, "m_ceiling", c[1], 29, c[2], 0) end -- (the stairwell left open)
      Pc(L, "m_railing", 1, 32, -16, 90)                                  -- the stairwell's guard on the upper floor
      ring(L, 32, 32, { N = { "m_window_wall", "m_window_wall" }, S = { "m_window_wall", "m_window_wall" }, E = { "m_wall", "m_window_wall" }, W = { "m_window_wall", "m_wall" } }, "m_wall")
      roof(L, { -32, -32, 32, 32 }, 58, { style = "hip", pitch = 34, over = 4 })
      Pc(L, "m_table", -12, 4, 10, 0); Pc(L, "m_chair", -12, 4, 2, 180); Pc(L, "m_shelf", -29.5, 12, -12, 90)
    end },
  { id = "stall", name = "MARKET STALL", desc = "an open stall on a board floor: four posts, a shed roof, two trestle tables, flower boxes",
    build = function(L)
      Pc(L, "m_floor", -16, 0, 0, 0); Pc(L, "m_floor", 16, 0, 0, 0)
      for _, c in ipairs({ { -29, -13 }, { 29, -13 }, { -29, 13 }, { 29, 13 } }) do Pc(L, "m_column", c[1], 2, c[2], 0) end
      roof(L, { -32, -16, 32, 16 }, 28, { style = "shed", pitch = 14, over = 3, axis = "x" })
      Pc(L, "m_table", -12, 2, -6, 0); Pc(L, "m_table", 12, 2, -6, 0)
      Pc(L, "m_planter", -12, 2, -16.5, 180); Pc(L, "m_planter", 12, 2, -16.5, 180)
      Pc(L, "m_beam", 0, 24, 13, 0, { sx = 2 })
    end },
  { id = "tower", name = "GUARD TOWER", desc = "a three-storey stone tower with arched door, windows up top and a hip roof",
    build = function(L)
      Pc(L, "m_foundation", 0, 0, 0, 0)
      Pc(L, "m_arch", 0, 4, -16, 180); Pc(L, "m_wall_stone", 0, 4, 16, 0); Pc(L, "m_wall_stone", 16, 4, 0, 90); Pc(L, "m_wall_stone", -16, 4, 0, 270)
      Pc(L, "m_ceiling", 0, 29, 0, 0)
      for _, w in ipairs({ { 0, 16, 0 }, { 0, -16, 180 }, { 16, 0, 90 }, { -16, 0, 270 } }) do Pc(L, "m_wall_stone", w[1], 32, w[2], w[3]) end
      Pc(L, "m_ceiling", 0, 57, 0, 0)
      for _, w in ipairs({ { 0, 16, 0 }, { 0, -16, 180 }, { 16, 0, 90 }, { -16, 0, 270 } }) do Pc(L, "m_window_wall", w[1], 60, w[2], w[3]) end
      roof(L, { -16, -16, 16, 16 }, 86, { style = "hip", pitch = 40, over = 4 })
    end },
  { id = "garden", name = "GARDEN WALL", desc = "a curved low stone wall with posts at its ends and flower boxes along it",
    build = function(L)
      for _, it in ipairs(E().arcPlan(0, 0, 0, { radius = 56, sweep = 180, start = 270, segs = 7, piece = "m_wall_stone", sy = 0.4 })) do
        local t = it.t
        L[#L + 1] = { b = it.b, x = floor(t.x * 100 + 0.5) / 100, z = floor(t.z * 100 + 0.5) / 100, ry = floor((t.ry % 360) * 100 + 0.5) / 100, sx = floor(t.sx * 1000 + 0.5) / 1000, sy = 0.4 }
      end
      Pc(L, "m_column", -56, 0, 0, 0, { sy = 0.55 }); Pc(L, "m_column", 56, 0, 0, 0, { sy = 0.55 })
      for k = 1, 3 do local a = math.rad(270 + k * 45); Pc(L, "m_planter", floor(math.sin(a) * 6000 + 0.5) / 100, 3, floor(math.cos(a) * 6000 + 0.5) / 100, (270 + k * 45) % 360) end
    end },
}
M.PREFAB = {}
for _, pf in ipairs(M.PREFABS) do M.PREFAB[pf.id] = pf end

function M.prefab(id)
  local pf = M.PREFAB[id]
  if not pf then return nil end
  local list = {}
  pf.build(list)
  -- (normalised as a capture would be: the footprint centred, the bottom at 0)
  local bp = { v = 1, kind = "outpost_blueprint", name = pf.name, pieces = list, groups = {} }
  local sz = M.size(bp)
  local cx, cz, y0 = (sz.b[1] + sz.b[4]) / 2, (sz.b[3] + sz.b[6]) / 2, sz.b[2]
  for _, q in ipairs(list) do
    q.x, q.z = floor((q.x - cx) * 100 + 0.5) / 100, floor((q.z - cz) * 100 + 0.5) / 100
    local dy = floor(((q.dy or 0) - y0) * 100 + 0.5) / 100
    q.dy = dy ~= 0 and dy or nil
  end
  return bp
end

return M
