-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A ROOM SCRIPT (.scd, fsys type 0x0E): header, instruction lengths and a
-- small stack walk (round 5).
--
-- No love.* here. Big-endian, offsets from the file start (FORMATS.md
-- "Scripts"):
--   0x00 u32 0x01000101   0x04 u16 function count N   0x08 u16 ?
--   0x0C u32 data offset  0x10 u32 data offset (equal on the disc)  0x14 u32 0
--   0x18 N x u32 function offsets (the last is the first code byte: the
--        room's setup function); code follows the table
--
-- The bytecode is a byte stream of a stack machine (lengths surveyed over
-- all 175 scripts: every function decodes to its end):
--   0x08 t v32   push a constant (t 2 = int, 3 = float)          6 bytes
--   0x10 t u16   convert the top (t 0x42 = object handle, 2 int, 3 float)  4
--   0x04 a32 b32 push a variable (scope / index)                   9
--   0x03 t u16   pop                                                4
--   0x25 u16 n16 call a native: receiver, function number, n arguments  5
--   0x24 / 0x23 u32  call a built-in (wait, ...)                    5
--   0x06 a32     jump      0x07 a32  jump if false                 5
--   0x05         return                                              1
--   0x0F / 0x11 t    unary operators                                 2
--   0x14..0x22 t t   binary operators (compare, arithmetic, logic)   3
--
-- A native call pops its receiver (an object handle: 0 = the system) and
-- its arguments; the first argument is the native's number. 54 shows a
-- message: (54, speaker, listener, message id). The room's interaction
-- table in common_rel (RoomLinks) names functions of this script as
-- 0x0100xxxx and of the common script as 0x0596xxxx.

local S = {}
local unpack = table.unpack or unpack

S.MAGIC = 0x01000101
S.NATIVE_MESSAGE = 54 -- (speaker, listener, message id)

local LEN = { [0x08] = 6, [0x10] = 4, [0x04] = 9, [0x03] = 4, [0x25] = 5, [0x24] = 5, [0x23] = 5,
  [0x06] = 5, [0x07] = 5, [0x05] = 1, [0x0F] = 2, [0x11] = 2 }
for op = 0x14, 0x22 do LEN[op] = 3 end
S.LEN = LEN

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return b and a * 256 + b or nil end

-- { count, funcs = { [0-based index] = offset }, starts = sorted offsets } or nil, why
function S.parse(s)
  if type(s) ~= "string" or #s < 0x1C then return nil, "too short for a script" end
  if u32(s, 0) ~= S.MAGIC then return nil, "not a room script" end
  local n = u16(s, 4)
  if 0x18 + n * 4 > #s then return nil, "function table outside the file" end
  local funcs, set, starts = {}, {}, {}
  for i = 0, n - 1 do
    local o = u32(s, 0x18 + i * 4)
    if o >= #s then return nil, "function outside the file" end
    funcs[i] = o
    if not set[o] then set[o] = true; starts[#starts + 1] = o end
  end
  table.sort(starts)
  return { count = n, funcs = funcs, starts = starts, size = #s }
end

-- the end of the function starting at o (the next function's start)
local function stopOf(h, o)
  for _, v in ipairs(h.starts) do if v > o then return v end end
  return h.size
end

-- the instructions of function fn: { { at, op, bytes } }; stops at an
-- unknown opcode (returned as the second value)
function S.instructions(s, h, fn)
  local start = h.funcs[fn]
  if not start then return {}, "no such function" end
  local stop = stopOf(h, start)
  local out, p = {}, start
  while p < stop do
    local op = s:byte(p + 1)
    local l = LEN[op]
    if not l then return out, ("unknown opcode 0x%02X at 0x%X"):format(op, p) end
    out[#out + 1] = { at = p, op = op, len = l }
    p = p + l
  end
  return out
end

local function f32(v)
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end

-- The native calls of function fn in code order, with constant arguments
-- where the stack walk can tell them: { { at, native, args = {...} } }.
-- Not an interpreter: branches are walked straight through.
function S.calls(s, h, fn)
  local ins, err = S.instructions(s, h, fn)
  local st, out = {}, {}
  for _, I in ipairs(ins) do
    local op, p = I.op, I.at
    if op == 0x08 then
      local t, v = s:byte(p + 2), u32(s, p + 2)
      st[#st + 1] = t == 3 and f32(v) or v
    elseif op == 0x10 then
      if #st > 0 then st[#st] = { kind = s:byte(p + 2), value = st[#st] } end
    elseif op == 0x04 then
      st[#st + 1] = { var = true }
    elseif op == 0x25 then
      local n = u16(s, p + 3)
      local base = #st - n -- receiver at base, arguments after it
      local args = {}
      for i = math.max(1, base + 1), #st do args[#args + 1] = st[i] end
      for i = #st, math.max(1, base), -1 do st[i] = nil end
      if base >= 1 then
        out[#out + 1] = { at = p, native = args[1], args = { unpack(args, 2) } }
      end
      st[#st + 1] = { result = true }
    elseif op == 0x03 then
      st[#st] = nil
    elseif op == 0x07 then
      st[#st] = nil
    elseif op == 0x05 then
      st = {}
    elseif op >= 0x14 and op <= 0x22 then
      local b = st[#st]; st[#st] = nil
      if #st > 0 then st[#st] = { expr = op, a = st[#st], b = b } end
    end
  end
  return out, err
end

-- The first message function fn shows (the native 54's message id), or nil.
-- `valid` (optional set) keeps only ids the room's message table has.
function S.firstMessage(s, h, fn, valid)
  local calls = S.calls(s, h, fn)
  for _, c in ipairs(calls) do
    if c.native == S.NATIVE_MESSAGE then
      local id = c.args[3]
      if type(id) == "number" and (not valid or valid[id]) then return id end
    end
  end
  return nil
end

return S
