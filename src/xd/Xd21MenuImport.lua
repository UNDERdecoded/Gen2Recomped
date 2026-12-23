-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 21 (XD-MENUS) IMPORT PIECE (cacheVersion 21): THE WINDOW SYSTEM'S TABLES.
-- No love.* here, no game data in this file: every number below is a start.dol ADDRESS or a code
-- pattern; the tables are read from the player's own start.dol at import (docs/xd/FORMATS.md
-- "Round 21").
--
--   * WINDOWS (0x802FC8F0, 0x1C rows, count [r13 - 0x7FD8]): +0x00 byte: (>> 5) & 7 = the element
--     GROUP (0x8007CB7C picks one of seven element tables by it), +0x01 high nibble = the sound set,
--     +0x06 the first element, +0x08 / +0x0A the window's home spot, +0x10 / +0x14 / +0x18 callbacks.
--   * ELEMENTS (seven tables, 0x1C rows): +0x00 byte (0x80 = a cursor row, 0x40 = the window's last,
--     low nibble -> instance +0x74, (>> 4) & 3 -> +0x75), +0x01 (>> 6) & 3 = the draw mode, +0x02 the
--     element's alpha, +0x04 the picture part, +0x06 x, +0x08 y, +0x0A w, +0x0C h (s16; negative =
--     mirrored), +0x0E the cursor's picture part, +0x12 a text id, +0x14 a callback, +0x18 the next.
--   * PICTURE PARTS (0x803001A8, 0x48 rows, count [r13 - 0x7FC8]): +0x00 u16 = flags (high 4) and
--     the part's own ANIMATION (low 12, started when an element takes the part: 0x80115D68);
--     +0x00 byte (>> 4) & 3 = the kind (1 = a texture), (>> 6) & 1 = sized by the window;
--     +0x03 / +0x04 s8 = a cursor part's offset; +0x05 = the part's alpha (x the element's / 255);
--     +0x08 five language variants (0x8005C070: the US game = the first) of { u16 u, v, w, h;
--     u32 texture = file id << 16 | file type << 8 }; +0x44 the next part of a cursor chain.
--   * ANIMATIONS (0x802FEA20, 12-byte commands, count [r13 - 0x7FD0]; an animation id = its first
--     row): +0x00 flags (0x80 relative, 0x60 the ease: 0 / 0x60 linear, 0x20 (t)^2, 0x40 sqrt(t);
--     0x08 / 0x10 keep x / y), +0x01 the op, +0x02 s16 a frame count, +0x04 / +0x08 s32 a / b.
--     Run by 0x8010C6C4 (the runtime: src/xd/Xd21Win.lua).
--   * WINDOW OPEN / CLOSE ANIMATIONS: the li r4, N before each bl 0x8010D0E4 (start a window's
--     animation) in the window's callbacks; the SAVE window's in the save code 0x80038034.
--   * RESIDENT TEXTURES: start.dol carries some GTX itself (the 9-slice window frame 0x16BF, the
--     cursors 0x16C1, ...): 0x80110900's lis r3 / addi r3 (the texture) -> bl 0x80102BCC, then
--     lis r5 (the id) -> bl 0x80105BC0. Kept as files: data/generated/xd_ui21/<id>.gtx.
--   * DISC TEXTURES the parts name: collected by id from the archives (type 0x12) into the same
--     folder (the US archive wins over _fr / _ge / _it / _sp).
-- Written: xd_r21.lua = { windows = { [id] = {...} }, els = { [group] = { [i] = {...} } },
--   parts = { [i] = {...} }, anims = { [i] = { f, op, n, a, b } }, tex = { [id] = path } }

local X = {}
X.PATH = "data/generated/xd_r21.lua"
X.DIR = "data/generated/xd_ui21/"
X.R13 = 0x804EFE20
X.WIN, X.WIN_N = 0x802FC8F0, -0x7FD8
X.PART, X.PART_N = 0x803001A8, -0x7FC8
X.ANIM, X.ANIM_N = 0x802FEA20, -0x7FD0
X.GROUPS = { [0] = 0x803CD2F0, 0x803123B0, 0x80322CE8, 0x803CE7B0, 0x803C25E0, 0x803C8198, 0x803CD508 }
X.START_ANIM = 0x8010D0E4
X.TEX_REG, X.TEX_ID = 0x80102BCC, 0x80105BC0
X.SAVE_FN, X.SAVE_WIN = 0x80038034, 0x64
X.MAX_ELS = 4096

local byte = string.byte
local function u8(s, o) return byte(s, o + 1) end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function s8(v) return v >= 0x80 and v - 0x100 or v end
local function s16(v) return v >= 0x8000 and v - 0x10000 or v end
local function s32(v) return v >= 0x80000000 and v - 0x100000000 or v end
X.s16 = s16

function X.dolAt(dol, addr)
  for i = 0, 17 do
    local off, a, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 and addr >= a and addr < a + size then return off + addr - a end
  end
  return nil
end
local function word(dol, addr) local o = X.dolAt(dol, addr); return o and u32(dol, o) end
local function count(dol, rel) local n = word(dol, X.R13 + rel); return n and n < 0x10000 and n or 0 end

-- (pure) one element row (0x1C bytes at file offset o)
function X.element(dol, o)
  local b0, b1 = u8(dol, o), u8(dol, o + 1)
  return { f = b0, mode = math.floor(b1 / 64) % 4, alpha = u8(dol, o + 2), part = u16(dol, o + 4),
    x = s16(u16(dol, o + 6)), y = s16(u16(dol, o + 8)), w = s16(u16(dol, o + 0xA)), h = s16(u16(dol, o + 0xC)),
    csr = u16(dol, o + 0xE), text = u16(dol, o + 0x12), cb = u32(dol, o + 0x14), next = u16(dol, o + 0x18) }
end
-- (pure) one picture part row (0x48 bytes at o), the US variant
function X.part(dol, o)
  local v = o + 8
  local tex = u32(dol, v + 8)
  return { f = u8(dol, o), anim = u16(dol, o) % 0x1000, dx = s8(u8(dol, o + 3)), dy = s8(u8(dol, o + 4)), alpha = u8(dol, o + 5),
    u = s16(u16(dol, v)), v = s16(u16(dol, v + 2)), w = s16(u16(dol, v + 4)), h = s16(u16(dol, v + 6)),
    tex = math.floor(tex / 0x10000), ttype = math.floor(tex / 0x100) % 0x100, next = u16(dol, o + 0x44),
    n2 = (math.floor(u8(dol, o) / 16) % 4 == 2) and tex % 0x100 or nil } -- xd20 (r22 menus): a kind-2 part's N (0x0001000N: the shape 0x8010DBAC draws)
end
-- (pure) one animation command (12 bytes at o)
function X.anim(dol, o)
  return { u8(dol, o), u8(dol, o + 1), s16(u16(dol, o + 2)), s32(u32(dol, o + 4)), s32(u32(dol, o + 8)) }
end

-- (pure) the animation ids a function starts on its window (li r4, N; ... bl START_ANIM), in order
function X.fnAnims(dol, fn)
  local out, r4 = {}, nil
  for k = 0, 1500 do
    local pc = fn + 4 * k
    local w = word(dol, pc)
    if not w then break end
    if k > 0 and math.floor(w / 0x10000) == 0x9421 then break end -- the next function's stwu r1
    local hi = math.floor(w / 0x10000)
    if hi == 0x3880 then r4 = s16(w % 0x10000) -- li r4, N
    elseif math.floor(w / 0x4000000) == 18 and w % 4 == 1 then
      local d = w % 0x4000000 - 1
      if d >= 0x2000000 then d = d - 0x4000000 end
      if (pc + d) % 0x100000000 == X.START_ANIM and r4 then out[#out + 1] = r4 end
      r4 = nil
    end
  end
  return out
end

-- (pure) the start.dol-resident textures: { [id] = { addr, size } }
function X.residents(dol, from, to)
  local out = {}
  local lastR3, lastHi3, lastHi5 = nil, nil, nil
  for pc = from, to, 4 do
    local w = word(dol, pc)
    if not w then break end
    local op, rD, imm = math.floor(w / 0x4000000), math.floor(w / 0x200000) % 32, w % 0x10000
    if op == 15 and rD == 3 then lastHi3 = s16(imm) * 0x10000
    elseif op == 14 and rD == 3 and math.floor(w / 0x10000) % 32 == 3 and lastHi3 then lastR3 = (lastHi3 + s16(imm)) % 0x100000000
    elseif op == 15 and rD == 5 then lastHi5 = imm
    elseif op == 18 and w % 4 == 1 then
      local d = w % 0x4000000 - 1
      if d >= 0x2000000 then d = d - 0x4000000 end
      local t = (pc + d) % 0x100000000
      if t == X.TEX_ID and lastHi5 and lastR3 then out[lastHi5] = { addr = lastR3 }; lastR3 = nil end
      if t ~= X.TEX_REG and t ~= X.TEX_ID then lastR3 = nil end
    end
  end
  for id, r in pairs(out) do
    local o = X.dolAt(dol, r.addr)
    local wpx, hpx, bpp = o and u16(dol, o), o and u16(dol, o + 2), o and u8(dol, o + 4)
    if o and wpx and hpx and (bpp == 4 or bpp == 8) then
      local po = u32(dol, o + 0x48) or 0
      if po >= 0x80 and po < 0x100000 then r.size = po + (bpp == 8 and 512 or 32); r.o = o else out[id] = nil end -- paletted only (the direct I4 ones are not drawn by windows)
    else out[id] = nil end
  end
  return out
end

-- (pure) every table from start.dol
function X.tables(dol)
  local doc = { windows = {}, els = {}, parts = {}, anims = {}, tex = {}, resident = {} }
  local nw = count(dol, X.WIN_N)
  local wo = X.dolAt(dol, X.WIN)
  for i = 0, nw - 1 do
    local o = wo + i * 0x1C
    local cbs = { u32(dol, o + 0x10), u32(dol, o + 0x14), u32(dol, o + 0x18) }
    local w = { g = math.floor(u8(dol, o) / 32) % 8, set = math.floor(u8(dol, o + 1) / 16), el = u16(dol, o + 6),
      x = s16(u16(dol, o + 8)), y = s16(u16(dol, o + 0xA)) }
    local anims = {}
    for _, c in ipairs(cbs) do
      if c and c ~= 0 then for _, a in ipairs(X.fnAnims(dol, c)) do anims[#anims + 1] = a end end
    end
    if i == X.SAVE_WIN and #anims == 0 then anims = X.fnAnims(dol, X.SAVE_FN) end
    if #anims > 0 then w.anims = anims; w.open = anims[1]; w.close = anims[2] end
    doc.windows[i] = w
    -- the element chain
    local base = X.GROUPS[w.g]
    doc.els[w.g] = doc.els[w.g] or {}
    local E = doc.els[w.g]
    local k, n = w.el, 0
    while k and n < 256 do
      if not E[k] then
        local eo = X.dolAt(dol, base + k * 0x1C)
        if not eo then break end
        E[k] = X.element(dol, eo)
      end
      local e = E[k]
      if e.f % 128 >= 64 or e.next == 0 or e.next == k then break end
      k, n = e.next, n + 1
    end
  end
  local np = count(dol, X.PART_N)
  local po = X.dolAt(dol, X.PART)
  local texIds = {}
  for i = 0, np - 1 do
    local p = X.part(dol, po + i * 0x48)
    doc.parts[i] = p
    if p.ttype == 0x12 and p.tex > 0 then texIds[p.tex] = true end
  end
  local na = count(dol, X.ANIM_N)
  local ao = X.dolAt(dol, X.ANIM)
  for i = 0, na - 1 do doc.anims[i] = X.anim(dol, ao + i * 12) end
  doc.texIds = texIds
  return doc
end

-- the ids the parts name (once per import)
local function wanted(imp)
  if imp._xd21ids ~= nil then return imp._xd21ids or nil end
  local okD, dol = pcall(imp.disc.readDol, imp.disc)
  if not (okD and type(dol) == "string") then imp._xd21ids = false; return nil end
  local okT, doc = pcall(X.tables, dol)
  imp._xd21ids = okT and doc.texIds or false
  return imp._xd21ids or nil
end

local function lang(archive) return archive:match("_fr$") or archive:match("_ge$") or archive:match("_it$") or archive:match("_sp$") end

-- every archive: the parts' GTX by id
function X.collect(imp, fs, archive)
  local ids = wanted(imp)
  if not ids then return end
  imp.xd21tex = imp.xd21tex or {}
  local got = imp.xd21tex
  local isLang = type(archive) == "string" and lang(archive) or false
  for _, e in ipairs(fs.entries) do
    if e.fileType == 0x12 and ids[e.id] and (not got[e.id] or (got[e.id].lang and not isLang)) then
      local ok, s = pcall(fs.read, fs, e)
      if ok and type(s) == "string" then
        local rel = X.DIR .. e.id .. ".gtx"
        imp:_write(rel, s)
        got[e.id] = { path = rel, lang = isLang, name = e.name, archive = archive }
      end
    end
  end
end

function X.finish(imp, dol)
  if type(dol) ~= "string" then return nil end
  local doc = X.tables(dol)
  doc.texIds = nil
  for id, t in pairs(imp.xd21tex or {}) do doc.tex[id] = t.path; doc.resident[id] = nil end
  for id, r in pairs(X.residents(dol, 0x80110800, 0x80110C00)) do
    local rel = X.DIR .. "r" .. id .. ".gtx"
    imp:_write(rel, dol:sub(r.o + 1, r.o + r.size))
    doc.tex[id] = rel
    doc.resident[id] = true
  end
  imp:_write(X.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.xd21tex, imp._xd21ids = nil, nil
  return doc
end

function X.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

return X
