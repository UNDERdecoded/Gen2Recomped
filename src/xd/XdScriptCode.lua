-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: A TCOD SCRIPT'S PARTS AND ITS INSTRUCTION WORDS (round 2).
-- No love.* here. docs/xd/FORMATS.md "Scripts: TCOD" has the evidence; the
-- interpreter this mirrors is start.dol 0x8023B900 (the opcode switch, 18
-- cases through the jump table at 0x8041889C), its section loader
-- 0x8023D680.. (HEAD -> +0x940, CODE -> +0x944, GVAR -> +0x94C, STRG ->
-- +0x954, VECT -> +0x95C, GIRI -> +0x964, then FTBL and ARRY).
--
-- An instruction is one big-endian word: u8 OPCODE, u8 SUB, u16 PARAM
-- (signed where it indexes locals). Only "push immediate" (2) with SUB 0, 1,
-- 2 or 0x35 carries a second word (the value). Jump / call targets are word
-- indexes into CODE: (SUB << 16) | PARAM. FTBL's code offsets are word
-- indexes too.

local C = {}

C.OP = {
  NOP = 0x00, OPERATOR = 0x01, PUSH = 0x02, LOAD = 0x03, STORE = 0x04, SETVEC = 0x05, POP = 0x06,
  CALL = 0x07, RETURN = 0x08, NATIVE = 0x09, JUMP_TRUE = 0x0A, JUMP_FALSE = 0x0B, JUMP = 0x0C,
  RESERVE = 0x0D, RELEASE = 0x0E, EXIT = 0x0F, LINE = 0x10, REF = 0x11,
}
C.NAMES = {}
for k, v in pairs(C.OP) do C.NAMES[v] = k:lower() end

-- value types (the stack's s16 tag; start.dol's push / load cases)
C.T = { NONE = 0, INT = 1, FLOAT = 2, STRING = 3, VECTOR = 4, ARRAY = 7, CHARACTER = 0x23, GIRI = 0x2C, RETURN = 0x35 }
-- PUSH sub-types that carry the value in the next word
C.WIDE = { [0] = true, [1] = true, [2] = true, [0x35] = true }

-- variable levels (LOAD / STORE / SETVEC / REF: SUB's low nibble)
C.LEVEL = { GLOBAL = 0, LOCAL = 1, RESULT = 2, OBJECT = 3 }
-- level-3 parameters (the field host's load, start.dol 0x801BD228)
C.CHAR_FIRST, C.CHAR_LAST = 0x80, 0x120 -- GIRI row (p - 0x80), type 0x23
C.ARRAY_FIRST, C.ARRAY_LAST = 0x200, 0x2FF -- ARRY entry (p - 0x200), type 7

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function s16(v) return v >= 32768 and v - 65536 or v end
local function f32(v)
  if not v then return nil end
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end
C.u32, C.f32, C.s16 = u32, f32, s16

-- one word -> op, sub, param (u16), param (s16)
function C.split(w)
  local op = math.floor(w / 16777216)
  local sub = math.floor(w / 65536) % 256
  local p = w % 65536
  return op, sub, p, s16(p)
end

-- the instruction's length in words
function C.length(w)
  local op, sub = C.split(w)
  if op == C.OP.PUSH and C.WIDE[sub] then return 2 end
  return 1
end

-- Parse a TCOD file into the parts the VM reads. Returns the script or nil, why.
-- { code = { [0..n-1] = word }, n, funcs = { {name, at} }, byName, gvar = { {t, v} },
--   strg = bytes, vect = { {x,y,z} }, giri = { [0..] = {group, index} }, arry = { [0..] = { ... } } }
function C.parse(s)
  local XD = require("src.xd.XdFormats")
  local t, why = XD.tcod(s)
  if not t then return nil, why end
  local sc = { code = {}, n = 0, funcs = t.functions, byName = {}, gvar = {}, vect = {}, giri = {}, arry = {}, strg = "" }
  local code = t.by.CODE
  if not code then return nil, "a TCOD script with no CODE" end
  local body, words = code.offset + 0x20, math.floor((code.size - 0x20) / 4)
  for i = 0, words - 1 do sc.code[i] = u32(s, body + i * 4) end
  sc.n = words
  for _, f in ipairs(t.functions) do if f.name then sc.byName[f.name] = f.at end end
  local gv = t.by.GVAR
  if gv then
    for i = 0, math.min(gv.count or 0, 4096) - 1 do
      local o = gv.offset + 0x20 + i * 8
      -- a row: u32 the value's type (the stack's tag), u32 its initial value
      local tag, v = (u32(s, o) or 0) % 65536, u32(s, o + 4) or 0
      sc.gvar[i] = { t = tag, v = tag == C.T.FLOAT and f32(v) or (v >= 2147483648 and v - 4294967296 or v) }
    end
  end
  local st = t.by.STRG
  if st then sc.strg = s:sub(st.offset + 0x20 + 1, st.offset + st.size) end
  for i, v in ipairs(t.vectors) do sc.vect[i - 1] = v end
  local gi = t.by.GIRI
  if gi then
    for i = 0, math.min(gi.count or 0, 4096) - 1 do
      local o = gi.offset + 0x20 + i * 8
      sc.giri[i] = { group = u32(s, o), index = u32(s, o + 4) }
    end
  end
  -- ARRY: a table of u32 offsets (from the body), each array's header + values
  -- (kept as raw offsets; the VM hands arrays out as references only)
  local ar = t.by.ARRY
  if ar then
    for i = 0, math.min(ar.count or 0, 4096) - 1 do sc.arry[i] = { at = u32(s, ar.offset + 0x20 + i * 4) } end
  end
  return sc
end

-- the string at STRG offset p
function C.string(sc, p)
  local e = sc.strg:find("\0", p + 1, true)
  return sc.strg:sub(p + 1, (e or (#sc.strg + 1)) - 1)
end

-- ---- the census (docs/xd/FORMATS.md; the kit's survey runs this over every script) ----
-- c = C.census(sc, c): counts opcodes, push types, variable levels, operators,
-- natives (class.fn), and checks every call lands on an FTBL entry and every
-- jump inside CODE.
function C.census(sc, c)
  c = c or { files = 0, words = 0, ops = {}, push = {}, levels = {}, operators = {}, natives = {}, classes = {},
    badOps = 0, callsOk = 0, callsBad = 0, jumpsOk = 0, jumpsBad = 0 }
  c.files = c.files + 1
  local starts = {}
  for _, f in ipairs(sc.funcs) do starts[f.at] = true end
  local i = 0
  while i < sc.n do
    local w = sc.code[i]
    local op, sub, p = C.split(w)
    c.words = c.words + 1
    c.ops[op] = (c.ops[op] or 0) + 1
    if op > C.OP.REF then c.badOps = c.badOps + 1 end
    if op == C.OP.PUSH then c.push[sub] = (c.push[sub] or 0) + 1
    elseif op == C.OP.LOAD or op == C.OP.STORE or op == C.OP.SETVEC or op == C.OP.REF then
      local k = op * 16 + sub % 16
      c.levels[k] = (c.levels[k] or 0) + 1
    elseif op == C.OP.OPERATOR then c.operators[sub] = (c.operators[sub] or 0) + 1
    elseif op == C.OP.NATIVE then
      local k = sub .. "." .. p
      c.natives[k] = (c.natives[k] or 0) + 1
      c.classes[sub] = (c.classes[sub] or 0) + 1
    elseif op == C.OP.CALL then
      if starts[sub * 65536 + p] then c.callsOk = c.callsOk + 1 else c.callsBad = c.callsBad + 1 end
    elseif op == C.OP.JUMP or op == C.OP.JUMP_TRUE or op == C.OP.JUMP_FALSE then
      if sub * 65536 + p < sc.n then c.jumpsOk = c.jumpsOk + 1 else c.jumpsBad = c.jumpsBad + 1 end
    end
    i = i + C.length(w)
  end
  return c
end

return C
