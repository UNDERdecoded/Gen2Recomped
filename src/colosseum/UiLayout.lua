-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S MENU LAYOUTS (round 11, cacheVersion 10), read from the main
-- executable at import. Nothing ships: the tables go to the user's cache.
--
-- Round 10 found the sprite table (UiSprites). Its getter in start.dol sits
-- next to three more getters of the same shape, the game's whole menu
-- system as DATA (FORMATS.md "Menu windows"):
--
--   lwz r0,-d(r13) ; cmplw r3,r0 ; blt +12 ; li r3,0 ; blr ;
--   mulli r4,r3,SIZE ; lis r3,hi ; addi r0,r3,lo ; add r3,r0,r4 ; blr
--   (the windows' getter clamps instead: cmpwi r3,0 / li r3,1 on overflow)
--
--   * ANIMATIONS (12-byte commands, an animation = the row its id names,
--     run until an op-0 row): +0 u8 flags (0x80 relative, 0x60 the curve,
--     0x18 keep x / keep y), +1 u8 op, +2 i16 frames, +4 i32 a, +8 i32 b.
--     Ops (read from the interpreter): 0 end, 1 wait, 2 hide flag, 3 move
--     to (a, b), 6 scale to (a, b) percent, 7 colour to RGBA a, 8 sprite a,
--     9 move home, 10 loop to row a (frames = count; flag 0x80: forever),
--     11 a flag. Curves: 1 linear, 2 (t/d)^2, 3 sqrt(t/d).
--   * SPRITES (24-byte rows, by ROW INDEX - the code's sprite number; the
--     u16 at +4 that round 10 took for the id differs from the index on
--     ~150 rows): the atlas piece.
--   * ELEMENTS (28-byte rows): +0 u8 flags (0x80 a choosable entry, 0x40 the
--     window's last element), +1 u8 alpha, +2 i16 x, y, w, h (screen pixels
--     in the 640 x 480 frame; a negative width mirrors), +0x0A u16 sprite,
--     +0x0C u16 a second sprite, +0x12 u16 a message id, +0x14 u32 a draw
--     callback (code), +0x18 u16 the next element.
--   * WINDOWS (28-byte rows): +0 u16 flags, +2 u8 x2, +4 i16 the first
--     element, +6 i16 x, +8 i16 y, +0x0C.. callbacks (code).
--
-- Written to PATH:
--   { windows = { [id] = { f, first, x, y, cb = 1 when it has callbacks } },
--     elements = { [i] = { f, a, x, y, w, h, s, s2, m, n = next, cb } },
--     anims = { [row] = { flags, op, frames, a, b } },
--     sprites = { [index] = { t = texture name or file id, x, y, w, h, f, a } } }

local L = {}

L.PATH = "data/generated/colosseum_layout.lua"

local byte, floor = string.byte, math.floor
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function i16(s, o) local v = u16(s, o); if v and v >= 0x8000 then v = v - 0x10000 end; return v end
local function i32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end
local function lo16(w) local v = w % 0x10000; if v >= 0x8000 then v = v - 0x10000 end; return v end

-- ---- the DOL's sections: address <-> file offset --------------------------------------
function L.sections(dol)
  local out = {}
  for i = 0, 17 do
    local off, addr, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if off and size and size > 0 then out[#out + 1] = { off = off, addr = addr, size = size, text = i < 7 } end
  end
  return out
end
function L.offsetOf(secs, a)
  for _, s in ipairs(secs) do if a >= s.addr and a < s.addr + s.size then return s.off + a - s.addr end end
  return nil
end

-- r13 (the small-data base): lis r13,hi ; ori r13,r13,lo
function L.findR13(dol, secs)
  for _, s in ipairs(secs) do
    if s.text then
      for o = s.off, s.off + s.size - 8, 4 do
        local w = u32(dol, o)
        if floor(w / 0x10000) == 0x3DA0 then
          local w2 = u32(dol, o + 4)
          if floor(w2 / 0x10000) == 0x61AD then return (w % 0x10000) * 0x10000 + w2 % 0x10000 end
        end
      end
    end
  end
  return nil
end

-- a table getter at file offset o: { size, base, countAt (r13 offset), clamp }
function L.getterAt(dol, o)
  local w = u32(dol, o)
  if not w then return nil end
  local clamp = false
  local p = o
  if w == 0x2C030000 then -- cmpwi r3,0 ; bge ; li r3,0
    if u32(dol, o + 8) ~= 0x38600000 then return nil end
    clamp, p = true, o + 12
  end
  local lw = u32(dol, p)
  if not lw or floor(lw / 0x10000) ~= 0x800D then return nil end -- lwz r0,d(r13)
  if u32(dol, p + 4) ~= 0x7C030040 then return nil end           -- cmplw r3,r0
  local k = clamp and p + 16 or p + 20
  if clamp then
    if u32(dol, p + 12) ~= 0x38600001 then return nil end        -- li r3,1
  else
    if u32(dol, p + 12) ~= 0x38600000 or u32(dol, p + 16) ~= 0x4E800020 then return nil end
  end
  local mul, lis, addi = u32(dol, k), u32(dol, k + 4), u32(dol, k + 8)
  if not (mul and lis and addi) then return nil end
  if floor(mul / 0x10000) ~= 0x1C83 and floor(mul / 0x10000) ~= 0x1CA3 and floor(mul / 0x10000) ~= 0x1CC3 then return nil end
  if floor(lis / 0x10000) ~= 0x3C60 or floor(addi / 0x10000) ~= 0x3803 then return nil end
  local base = (lis % 0x10000) * 0x10000 + lo16(addi)
  return { size = mul % 0x10000, base = base, countAt = lo16(lw), clamp = clamp, at = o }
end

-- the four getters: the sprite table's (by its base) and its neighbours
function L.findGetters(dol, secs, spriteBase)
  local sg
  for _, s in ipairs(secs) do
    if s.text and not sg then
      for o = s.off, s.off + s.size - 48, 4 do
        if u32(dol, o + 4) == 0x7C030040 then
          local g = L.getterAt(dol, o)
          if g and g.size == 24 and (not spriteBase or g.base == spriteBase or g.base == spriteBase + 8) then
            -- the sprite rows: texture words of type 0x12 among the first rows
            local so, hits = L.offsetOf(secs, g.base - 8), 0
            for i = 0, 15 do if so and byte(dol, so + i * 24 + 3) == 0x12 and byte(dol, so + i * 24 + 4) == 0 then hits = hits + 1 end end
            if hits >= 4 then sg = g; break end
          end
        end
      end
    end
  end
  if not sg then return nil end
  local out = { sprites = sg }
  for o = sg.at - 0x200, sg.at + 0x400, 4 do
    local g = o ~= sg.at and L.getterAt(dol, o)
    if g then
      if g.size == 12 and not out.anims and o < sg.at then out.anims = g
      elseif g.size == 28 and g.clamp and not out.windows then out.windows = g
      elseif g.size == 28 and not g.clamp and not out.elements then out.elements = g end
    end
  end
  return out
end

-- ---- the tables -------------------------------------------------------------------------
function L.read(dol, names)
  if type(dol) ~= "string" or #dol < 0x100 then return nil, "no DOL" end
  names = names or {}
  local secs = L.sections(dol)
  local r13 = L.findR13(dol, secs)
  if not r13 then return nil, "no r13" end
  local g = L.findGetters(dol, secs)
  if not (g and g.anims and g.elements and g.windows) then return nil, "getters not found" end
  local function count(gt)
    local o = L.offsetOf(secs, r13 + gt.countAt)
    return o and u32(dol, o) or 0
  end
  local out = { windows = {}, elements = {}, anims = {}, sprites = {} }
  local st = { windows = 0, elements = 0, anims = 0, sprites = 0 }
  -- sprites: the getter returns the row's +8 (its flags): the row starts 8 before
  local n = count(g.sprites)
  local sb = L.offsetOf(secs, g.sprites.base - 8)
  if sb and n > 0 and n < 4096 then
    for i = 0, n - 1 do
      local o = sb + i * 24
      local tex = u32(dol, o + 24) -- front: the getter's row (base = +8 here) holds its texture at +0x10 = the next 24-byte row's +0 (UiSprites.texAfter)
      local w, h = u16(dol, o + 20), u16(dol, o + 22)
      if tex and tex ~= 0 and w and w > 0 and h > 0 then
        local file = tex >= 0x10000 and floor(tex / 65536) or nil
        out.sprites[i] = { t = file and (names[file] or file) or 0, x = u16(dol, o + 16), y = u16(dol, o + 18), w = w, h = h,
          f = floor(u32(dol, o + 8) / 0x1000000), a = u16(dol, o + 14), k = (floor(tex / 256) % 256 ~= 0x12) and 1 or nil }
        st.sprites = st.sprites + 1
      end
    end
  end
  n = count(g.anims)
  local ab = L.offsetOf(secs, g.anims.base)
  if ab and n > 0 and n < 8192 then
    for i = 0, n - 1 do
      local o = ab + i * 12
      local fl, op = byte(dol, o + 1, o + 2)
      if op and op ~= 0 then
        out.anims[i] = { fl, op, i16(dol, o + 2), i32(dol, o + 4), i32(dol, o + 8) }
        st.anims = st.anims + 1
      end
    end
  end
  n = count(g.elements)
  local eb = L.offsetOf(secs, g.elements.base)
  if eb and n > 0 and n < 32768 then
    for i = 0, n - 1 do
      local o = eb + i * 28
      local f, a = byte(dol, o + 1, o + 2)
      out.elements[i] = { f = f, a = a, x = i16(dol, o + 2), y = i16(dol, o + 4), w = i16(dol, o + 6), h = i16(dol, o + 8),
        s = u16(dol, o + 10), s2 = u16(dol, o + 12), m = u16(dol, o + 18), n = u16(dol, o + 24),
        cb = (u32(dol, o + 20) or 0) ~= 0 and 1 or nil }
      st.elements = st.elements + 1
    end
  end
  n = count(g.windows)
  local wb = L.offsetOf(secs, g.windows.base)
  if wb and n > 0 and n < 4096 then
    for i = 0, n - 1 do
      local o = wb + i * 28
      local first = i16(dol, o + 4)
      local cb = false
      for k = 0, 3 do if (u32(dol, o + 12 + k * 4) or 0) ~= 0 then cb = true end end
      out.windows[i] = { f = u16(dol, o), first = first, x = i16(dol, o + 6), y = i16(dol, o + 8), cb = cb and 1 or nil }
      st.windows = st.windows + 1
    end
  end
  return out, st
end

-- the elements of a window in order (the next links up to the 0x40 flag)
function L.walk(doc, first, cap)
  local out, i = {}, first
  for _ = 1, cap or 512 do
    local e = doc.elements[i]
    if not e then break end
    out[#out + 1] = i
    if floor(e.f / 0x40) % 2 == 1 then break end
    i = e.n
  end
  return out
end

-- an animation's commands from its row (until op 0), as a list
function L.anim(doc, id, cap)
  local out = {}
  for i = id, id + (cap or 64) do
    local c = doc.anims[i]
    if not c then break end
    out[#out + 1] = c
  end
  return out
end

-- import: names = the menu textures' file ids (UiSprites.collect)
function L.finish(imp, dol)
  local doc, st = L.read(dol, imp.spriteNames)
  if not doc then return false end
  imp:_write(L.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.uiWindows, imp.stats.uiElements, imp.stats.uiAnims = st.windows, st.elements, st.anims
  return true
end

return L
