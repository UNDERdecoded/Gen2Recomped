-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ITEMS AND MARTS (round 7): found on the user's disc at import, by shape.
--
-- No love.* here. Two tables (FORMATS.md "Items and marts"):
--   * the ITEM TABLE in the main executable (start.dol): 0x28-byte rows,
--     row 0 blank; +0x04 u8 the bag pocket, +0x0A u16 the price, +0x0C u16
--     the coupon price, +0x14 u32 the name's message id, +0x18 u32 the
--     description's message id, +0x1C u32 a parameter (the HP a potion
--     restores ...). Found as the longest run of rows whose name ids and
--     description ids both count up by one (a few gaps allowed).
--   * the MART LISTS in pocket_menu's REL: u16 item ids, each list ended by
--     a 0; a table of u32 words (u8 kind, u8 sub, u16 start index into the
--     id array) gives each mart's first item: the scripts' native 25 takes
--     the table's row number. Found as a run of words whose start indices
--     rise, each one landing just after a 0 of the id array.
-- Written to data/generated/colosseum_items.lua (the user's cache).

local I = {}

I.PATH = "data/generated/colosseum_items.lua"
I.ROW = 0x28
I.MIN_RUN = 40

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return b and a * 256 + b or nil end

-- ---- the item table ---------------------------------------------------------------
-- returns { at = row 0's offset, n = rows } or nil
function I.findItemTable(dol)
  if type(dol) ~= "string" then return nil end
  local R = I.ROW
  local best
  local o = 0
  local size = #dol
  while o + R * (I.MIN_RUN + 1) <= size do
    local n1, d1 = u32(dol, o + 0x14), u32(dol, o + 0x18)
    local ok = n1 and n1 > 0 and n1 < 0x10000 and d1 and d1 > n1 and d1 < 0x10000
    if ok then
      -- count consecutive rows whose ids rise by one
      local k = 1
      while true do
        local q = o + k * R
        local n2, d2 = u32(dol, q + 0x14), u32(dol, q + 0x18)
        if not (n2 and n2 == n1 + k and d2 == d1 + k) then break end
        k = k + 1
      end
      if k >= I.MIN_RUN then
        -- row 0 is the blank row just before the first named one
        local start = o - R
        -- the table goes on past blank rows (unused ids); a row that is
        -- neither blank nor named in range ends it
        local n, last = k + 1, k
        while n < 1200 do
          local q = start + n * R
          local nm, ds = u32(dol, q + 0x14), u32(dol, q + 0x18)
          if not nm then break end
          if nm ~= 0 or ds ~= 0 then
            if (nm ~= 0 and (nm < n1 or nm > n1 + 4000)) or not ds or (ds ~= 0 and (ds < d1 or ds > d1 + 4000)) then break end
            last = n
          end
          n = n + 1
        end
        n = last + 1
        if not best or n > best.n then best = { at = start, n = n } end
        o = o + k * R
      else
        o = o + 4
      end
    else
      o = o + 4
    end
  end
  return best
end

function I.decodeItems(dol, t)
  local items = {}
  for id = 1, t.n - 1 do
    local q = t.at + id * I.ROW
    local name = u32(dol, q + 0x14)
    if name and name > 0 then
      items[id] = { n = name, d = u32(dol, q + 0x18), p = u16(dol, q + 0x0A), c = u16(dol, q + 0x0C),
        b = dol:byte(q + 5), v = u32(dol, q + 0x1C) }
    end
  end
  return items
end

-- ---- the mart lists ---------------------------------------------------------------
-- returns { [0-based mart] = { item ids } } or nil
function I.findMarts(rel)
  if type(rel) ~= "string" then return nil end
  local size = #rel
  -- candidate index tables: words whose low half rises from 0
  local cands = {}
  for o = 0, size - 16, 4 do
    -- (the next word's start is past 0: padding zeros before the table are not a mart)
    if u16(rel, o + 2) == 0 and rel:byte(o + 2) == 0 and rel:byte(o + 1) <= 8 and (u16(rel, o + 6) or 0) > 0 then
      local idx = { 0 }
      local q = o + 4
      while q + 4 <= size do
        local v = u16(rel, q + 2)
        if v < idx[#idx] or v - idx[#idx] > 80 or rel:byte(q + 1) > 8 or rel:byte(q + 2) > 8 then break end
        idx[#idx + 1] = v
        q = q + 4
        if #idx > 64 then break end
      end
      -- mostly rising (the lists are not empty; a few marts share one)
      local rising = 0
      for k = 2, #idx do if idx[k] > idx[k - 1] then rising = rising + 1 end end
      if rising >= 4 then cands[#cands + 1] = { at = o, idx = idx } end
    end
  end
  table.sort(cands, function(a, b) return #a.idx > #b.idx end)
  -- the id array: a 0 right before every later start, an id at every start
  local function fits(a, idx)
    if a < 0 or a + 2 * (idx[#idx] + 1) > size then return false end
    for k = 1, #idx do
      local s = idx[k]
      local v = u16(rel, a + 2 * s)
      if not v or v == 0 or v > 1000 then return false end
      if s > 0 and u16(rel, a + 2 * (s - 1)) ~= 0 then return false end
    end
    return true
  end
  local arr, idx, best
  for _, c in ipairs(cands) do
    for a = 0, c.at - 2, 2 do if fits(a, c.idx) then arr = a; break end end
    if arr then idx, best = c.idx, c; break end
  end
  if not arr then return nil end
  local marts = {}
  for k = 1, #idx do
    local list = {}
    local p = arr + 2 * idx[k]
    while p + 2 <= size do
      local v = u16(rel, p)
      if v == 0 or #list >= 64 then break end
      list[#list + 1] = v
      p = p + 2
    end
    marts[k - 1] = list
  end
  return marts, { table = best.at, array = arr }
end

-- ---- writing ----------------------------------------------------------------------
local function ser(t)
  local out = { "return {\n" }
  local function list(name, tbl, fn)
    out[#out + 1] = name .. "={\n"
    local ks = {}
    for k in pairs(tbl) do ks[#ks + 1] = k end
    table.sort(ks)
    for _, k in ipairs(ks) do out[#out + 1] = ("[%d]=%s,\n"):format(k, fn(tbl[k])) end
    out[#out + 1] = "},\n"
  end
  list("items", t.items or {}, function(v)
    return ("{n=%d,d=%d,p=%d,c=%d,b=%d,v=%d}"):format(v.n or 0, v.d or 0, v.p or 0, v.c or 0, v.b or 0, v.v or 0)
  end)
  list("marts", t.marts or {}, function(v)
    local s = {}
    for i, id in ipairs(v) do s[i] = tostring(id) end
    return "{" .. table.concat(s, ",") .. "}"
  end)
  out[#out + 1] = "}\n"
  return table.concat(out)
end
I.serialize = ser

-- import: dol = the main executable, rel = pocket_menu's REL (either may be nil)
function I.build(dol, rel)
  local doc = { items = {}, marts = {} }
  local t = I.findItemTable(dol)
  if t then doc.items = I.decodeItems(dol, t); doc.itemTable = t end
  local m = I.findMarts(rel)
  if m then doc.marts = m end
  return doc
end

function I.write(imp, dol, rel)
  local doc = I.build(dol, rel)
  local ni, nm = 0, 0
  for _ in pairs(doc.items) do ni = ni + 1 end
  for _ in pairs(doc.marts) do nm = nm + 1 end
  if ni == 0 and nm == 0 then return nil end
  imp:_write(I.PATH, ser(doc))
  imp.stats.items = ni
  imp.stats.marts = nm
  return I.PATH
end

return I
