-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-ROOMLIGHT-1 (-- xdlight1): THE SCRIPTED ROOM LIGHTS (natives 44.20 / 44.21 / 44.22 / 44.23) DRAWN.
-- Installed from XdCut1.install after XdCut6 (outermost of the 44.xx natives). Env XDLIGHT1=0 = before (44.21 only
-- recorded by XdCut5, 44.20 / 44.22 / 44.23 unmodelled).
-- FROM CODE (start.dol USA):
--   * The light index i -> 0x80294190: 0x8011DDB0 reads the room's light BASE id (0x80446F2C +0x58) and COUNT (+0x5C);
--     i < count -> 0x80105AA4 (base | i) = the light list entry with that id (+0x0C) -> its light wrapper (+0x04);
--     i == count -> [r13 - 0x4288] (a light outside the room's file); else none.
--   * Base / count are set by 0x8011DDE4 from the room loader 0x8002E864 (and 0x8009E090): base = (file id << 16) |
--     0x1600 (0x8002F1CC; the same 0x16 kind GfxLights.LIGHT_KIND keeps), count = the number of entries in the room
--     scene_data's light-set list (+0x08). Each set i is made by 0x800EE830 (wrapper of 0x74 bytes, +0x0C = the LObj
--     chain loaded by 0x802538AC); the id counter steps for every set, made or not.
--     => script light i = the room's light SET i (GfxLightsImport's `set`), and every native below acts on the
--        wrapper's +0x0C = the FIRST LObj of that set's chain (`slot` 0).
--   * 44.20 (i, kind) = 0x800EE6D4: LObj flags &= ~3 (0x80255D64), then kind 1 / 2 / 3 ORed in (0x80255D7C); any other
--     value leaves the kind bits 0 = AMBIENT; wrapper +0x04 = kind. (HSD kinds: 0 ambient, 1 infinite, 2 point, 3 spot.)
--   * 44.21 (i, vec) = 0x800EE660 -> 0x80253EB8: the LObj's position WObj (+0x18, made by 0x80243618 when missing)
--     set to vec (0x8024375C). = MOVE LIGHT i.
--   * 44.22 (i, r, g, b, a) = five ints, each & 0xFF, -> 0x800EE684 -> 0x80253F4C: LObj +0x10 colour = RGBA.
--   * 44.23 (i) = 0x800EE564 -> 0x80253E78: the position WObj's vector (0x80243674) -> returned as the thread's
--     vector (type 4); a light without a position object leaves it unset (the port returns 0, 0, 0).
--   None of the four checks the light for nil before use (the game's scripts only name lights that exist).
-- PORT: per room, s.light1.sets[i] = { pos, col, kind } (cleared on a room change). GfxLights.forOwner (the field's
--   room record, both the CLASSIC CmdlMesh light set (ambient + 3 infinite) and the NEXT-GEN locals (point / spot))
--   is wrapped: the record is copied with set i's slot-0 light changed (and moved between amb / inf / pts / spots on a
--   kind change). GfxLights.animate still runs after it, so a light-set clip (natives 191 / 190 / 193) that drives the
--   same light wins, as the AObj update does in the game. CLASSIC draws no point / spot lights at all (GfxLights
--   .classic), so 44.21 / 44.22 on a point light show only in NEXT-GEN.
-- RECONSTRUCTED: an INFINITE light's direction is (position - interest); the cache keeps only the direction, so a moved
--   infinite light takes its interest as the origin. The index == count light ([r13 - 0x4288]) is counted, not drawn.
--   No game data here.

local M = { ON = os.getenv("XDLIGHT1") ~= "0" }
M.stats = { kind = 0, pos = 0, col = 0, get = 0, extra = 0, none = 0, applied = 0, copies = 0 }
M.calls = {} -- the first calls (harness lines)

local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end
local function argVec(n, k)
  local v = n and n.top and n.top(k)
  if v and type(v.v) == "table" then return { v.v[1] or 0, v.v[2] or 0, v.v[3] or 0 } end
  return nil
end
local function note(s)
  if #M.calls < 24 then M.calls[#M.calls + 1] = s end
end

-- ---- the per-room state ------------------------------------------------------------------------
function M.stateOf(s)
  local f = s and s.f
  local room = f and f.rec and f.rec.archive or false
  local L = s.light1
  if not L or L.room ~= room then
    L = { room = room, ver = 0, sets = {}, n = 0 }
    s.light1 = L
  end
  return L
end

-- the room's light count (the script's i == count names the extra light)
function M.count(rec)
  local hi = -1
  for _, list in ipairs({ rec and rec.inf, rec and rec.pts, rec and rec.spots, rec and rec.ambs }) do
    for _, l in ipairs(list or {}) do if type(l.set) == "number" and l.set > hi then hi = l.set end end
  end
  return hi + 1
end

-- (pure) the kind 44.20 stores: 1 / 2 / 3 kept, anything else = 0 (ambient)
function M.kindOf(k)
  k = math.floor(tonumber(k) or 0)
  if k == 1 or k == 2 or k == 3 then return k end
  return 0
end

-- (pure) 44.22's colour: four ints, each & 0xFF, as 0..1
function M.colourOf(r, g, b, a)
  local function c(x) return (math.floor(tonumber(x) or 0) % 256) / 255 end
  return { c(r), c(g), c(b), c(a) }
end

function M.set(s, i, field, v)
  local L = M.stateOf(s)
  local e = L.sets[i]
  if not e then e = {}; L.sets[i] = e; L.n = L.n + 1 end
  e[field] = v
  L.ver = L.ver + 1
  return L
end

-- ---- applying the overrides to a room record (pure) --------------------------------------------
local function norm(x, y, z)
  local d = math.sqrt(x * x + y * y + z * z)
  if d < 1e-6 then return 0, -1, 0 end
  return x / d, y / d, z / d
end

local function copy(t)
  local c = {}
  for k, v in pairs(t) do c[k] = v end
  return c
end

-- the record with sets' slot-0 lights changed; rec itself when nothing applies
function M.apply(rec, sets)
  if not (rec and sets and next(sets)) then return rec, 0 end
  local found = {}
  local out = copy(rec)
  out.inf, out.pts, out.spots, out.ambs = {}, {}, {}, rec.ambs and {} or nil
  local n = 0
  local function place(l, kind0, isAmb)
    local e = (l.slot == 0 or l.slot == nil) and type(l.set) == "number" and sets[l.set] or nil
    if not e then
      if isAmb then out.ambs[#out.ambs + 1] = l
      elseif kind0 == 1 then out.inf[#out.inf + 1] = l
      elseif kind0 == 3 then out.spots[#out.spots + 1] = l
      else out.pts[#out.pts + 1] = l end
      return
    end
    found[l.set] = true
    n = n + 1
    local kind = e.kind or kind0
    local c = copy(l)
    -- colour (an ambient entry keeps it in [1..3], the others in [4..6])
    local r, g, b
    if isAmb then r, g, b = l[1], l[2], l[3] else r, g, b = l[4], l[5], l[6] end
    if e.col then r, g, b = e.col[1], e.col[2], e.col[3] end
    -- position (an infinite entry holds its unit direction toward the light)
    local x, y, z
    if not isAmb then x, y, z = l[1], l[2], l[3] end
    if e.pos then x, y, z = e.pos[1], e.pos[2], e.pos[3] end
    if kind == 0 then
      out.ambs = out.ambs or {}
      out.ambs[#out.ambs + 1] = { r, g, b, set = l.set, slot = l.slot, hidden = l.hidden }
      return
    end
    x, y, z = x or 0, y or 0, z or 0
    if kind == 1 then
      if e.pos or kind0 ~= 1 then x, y, z = norm(x, y, z) end
      c[1], c[2], c[3] = x, y, z
    else
      c[1], c[2], c[3] = x, y, z
      c.k = c.k or { 1, 0, 0 }
    end
    c[4], c[5], c[6] = r, g, b
    for k = 7, 9 do c[k] = nil end
    if kind == 1 then out.inf[#out.inf + 1] = c
    elseif kind == 3 then
      c.dir = c.dir or { 0, -1, 0 }
      c.a = c.a or { 1, 0, 0 }
      out.spots[#out.spots + 1] = c
    else out.pts[#out.pts + 1] = c end
  end
  for _, l in ipairs(rec.inf or {}) do place(l, 1) end
  for _, l in ipairs(rec.pts or {}) do place(l, 2) end
  for _, l in ipairs(rec.spots or {}) do place(l, 3) end
  for _, l in ipairs(rec.ambs or {}) do place(l, 0, true) end
  if n == 0 then return rec, 0 end
  if out.ambs then
    local a = { 0, 0, 0 }
    for _, l in ipairs(out.ambs) do a[1], a[2], a[3] = a[1] + (l[1] or 0), a[2] + (l[2] or 0), a[3] + (l[3] or 0) end -- as the import / GfxLights.animate sum them
    out.amb = { math.min(1, a[1]), math.min(1, a[2]), math.min(1, a[3]) }
  end
  out.light1 = n
  return out, n, found
end

-- a light's position as 44.23 reads it: the override, else the record's (point / spot), else 0
function M.position(rec, L, i)
  local e = L and L.sets[i]
  if e and e.pos then return e.pos end
  for _, list in ipairs({ rec and rec.pts, rec and rec.spots }) do
    for _, l in ipairs(list or {}) do
      if l.set == i and (l.slot == 0 or l.slot == nil) then return { l[1], l[2], l[3] } end
    end
  end
  return { 0, 0, 0 }
end

-- the field record through the overrides (cached per record + version)
local cache = setmetatable({}, { __mode = "k" })
function M.through(rec, L)
  if not (rec and L and L.n > 0) then return rec end
  local c = cache[rec]
  if c and c.L == L and c.ver == L.ver then return c.out end
  local out, n = M.apply(rec, L.sets)
  M.stats.copies = M.stats.copies + 1
  M.stats.applied = n
  cache[rec] = { L = L, ver = L.ver, out = out }
  return out
end

local function roomRec(s)
  local f = s and s.f
  local okG, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
  local okR, r = pcall(function() return okG and GL.forOwner(f, "field") end)
  return okR and r or nil
end

-- ---- the natives -------------------------------------------------------------------------------
function M.natives(s, nat)
  nat[44] = nat[44] or {}
  local function idx(n, what)
    local i = math.floor(argN(n, 1))
    local rec = roomRec(s)
    local cnt = rec and M.count(rec) or nil
    if cnt and i == cnt then M.stats.extra = M.stats.extra + 1; note(what .. " i=" .. i .. " (extra light)"); return nil end
    if i < 0 or (cnt and i > cnt) then M.stats.none = M.stats.none + 1; note(what .. " i=" .. i .. " (none)"); return nil end
    return i
  end
  nat[44][20] = function(_, _, n)
    local i = idx(n, "44.20")
    if i then
      local k = M.kindOf(argN(n, 2))
      M.set(s, i, "kind", k)
      M.stats.kind = M.stats.kind + 1
      note(("44.20 i=%d kind %d"):format(i, k))
    end
    return 0
  end
  nat[44][21] = function(_, _, n)
    local i = idx(n, "44.21")
    local p = argVec(n, 2)
    if i and p then
      M.set(s, i, "pos", p)
      s.lights21 = s.lights21 or {}
      s.lights21[i] = p -- XdCut5's record kept
      M.stats.pos = M.stats.pos + 1
      note(("44.21 i=%d pos %.1f %.1f %.1f"):format(i, p[1], p[2], p[3]))
    end
    return 0
  end
  nat[44][22] = function(_, _, n)
    local i = idx(n, "44.22")
    if i then
      local c = M.colourOf(argN(n, 2), argN(n, 3), argN(n, 4), argN(n, 5))
      M.set(s, i, "col", c)
      M.stats.col = M.stats.col + 1
      note(("44.22 i=%d rgba %d %d %d %d"):format(i, c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5, c[4] * 255 + 0.5))
    end
    return 0
  end
  nat[44][23] = function(_, _, n)
    local i = idx(n, "44.23")
    M.stats.get = M.stats.get + 1
    local p = i and M.position(roomRec(s), s.light1, i) or { 0, 0, 0 }
    local okV, VM = pcall(require, "src.xd.XdScriptVM")
    local okT, SC = pcall(require, "src.xd.XdScriptCode")
    if okV and okT and VM.V and SC.T and SC.T.VECTOR then return VM.V(SC.T.VECTOR, { p[1], p[2], p[3] }) end
    return 0
  end
end

function M.install(XS)
  if not M.ON or XS._xdlight1 then return end
  XS._xdlight1 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oL = XS.loadRoom
  if oL then
    XS.loadRoom = function(s, rec)
      s.light1 = nil -- a new room: its lights as the file has them
      return oL(s, rec)
    end
  end
  local okG, GL = pcall(require, "src.colosseum.render.gfx.GfxLights")
  if okG and GL and not GL._xdlight1 then
    GL._xdlight1 = true
    local oF = GL.forOwner
    GL.forOwner = function(owner, kind, ...)
      local rec = oF(owner, kind, ...)
      if rec and (kind == nil or kind == "field") and type(owner) == "table" then
        local f = owner.f or owner
        local s = f.scripts
        local L = type(s) == "table" and s.light1
        if L and L.n > 0 and f.rec and L.room == f.rec.archive then rec = M.through(rec, L) end
      end
      return rec
    end
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdlight1: on %s 44.20 %d 44.21 %d 44.22 %d 44.23 %d extra %d none %d applied %d copies %d | %s"):format(
    tostring(M.ON), t.kind, t.pos, t.col, t.get, t.extra, t.none, t.applied, t.copies, table.concat(M.calls, "; "))
end

return M
