-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE TCOD SCRIPT INTERPRETER (round 2). No love.* here.
--
-- Mirrors start.dol 0x8023B900 (docs/xd/FORMATS.md "Scripts: TCOD"), the
-- same shape as the Colosseum ScriptVM (threads, step caps, a BLOCK result
-- from a native that waits) with XD's own instruction set:
--   0x00 nop          0x01 operator SUB (< 0x20 unary on the top, else
--                     binary: the one below OP the top, one value popped)
--   0x02 push SUB     0/1/2/0x35: the next word (int / float); 3 a string
--                     (STRG + PARAM); 4 a vector (VECT row PARAM); 0x2C a GIRI row
--   0x03 load L       0x11 ref L (the same value, by reference in the game)
--   0x04 store L      pop into the variable
--   0x05 setvec L,c   pop into component c (SUB >> 4) of a vector variable
--   0x06 pop n        0x07 call f (push the return address, the frame)
--   0x08 return       (the top is the return address; 0 ends the thread)
--   0x09 native C.F   class C, function F (the arguments stay on the stack;
--                     the script pops them after); the result goes to L2[0]
--   0x0A jump if true 0x0B jump if false (pop the test)   0x0C jump
--   0x0D reserve n    (n zero locals)  0x0E release n (pop n)
--   0x0F exit thread  0x10 line PARAM (a debug line number)
-- Variable levels (SUB & 15): 0 the script's globals (GVAR), 1 the frame
-- (PARAM signed: > 0 the arguments below the return address, < 0 the
-- reserved locals above it), 2 the result registers, 3 objects: PARAM
-- 0x80..0x120 the room's characters (GIRI row PARAM - 0x80), 0x200..0x2FF
-- arrays (ARRY), below 0x80 the singleton object of class PARAM.
-- Operators (start.dol 0x8023C898 unary / 0x8023C5C8 binary):
--   0x10 not  0x11 negate  0x16 / 0x17 / 0x18 a vector's x / y / z
--   0x20 xor  0x21 or  0x22 and  0x23 +  0x24 -  0x25 *  0x26 /  0x27 %
--   0x30 ==  0x31 >  0x32 >=  0x33 <  0x34 <=  0x35 !=   (below OP top)
--
-- Natives: opts.natives[class] = { [fn] = function(vm, th, n) ... end } where
-- n is the call's view of the stack: n.recv (the receiver, classes other
-- than 0), n.arg(i) (the i-th argument in PUSH order of `count`), n.top(k)
-- (the k-th value under the receiver, 1 = nearest). A native returns its
-- result value (stored in L2[0]) or VM.BLOCK to wait (the instruction runs
-- again on the next update, as the game re-enters a waiting native).
-- Unknown natives log once and return 0.

local C = require("src.xd.XdScriptCode")
local T, OP = C.T, C.OP

local VM = {}
VM.__index = VM
VM.STEP_CAP = 20000
VM.BLOCK = setmetatable({}, { __tostring = function() return "BLOCK" end })
VM.LOG_MAX = 200

local function V(t, v) return { t = t, v = v } end
VM.V = V
local ZERO = function() return V(T.INT, 0) end

-- opts = { natives, log = fn(line), name, host }
function VM.new(bytes, opts)
  opts = opts or {}
  local sc, err = C.parse(bytes)
  if not sc then return nil, err end
  local self = setmetatable({ sc = sc, natives = opts.natives or {}, host = opts.host, name = opts.name or "script",
    logLines = {}, logFn = opts.log, globals = {}, L2 = {}, threads = {}, unknown = {},
    stats = { steps = 0, natives = 0, unknown = 0, runaways = 0, errors = 0 } }, VM)
  for i, g in pairs(sc.gvar) do self.globals[i] = V(g.t, g.v) end
  self.bytes13 = bytes -- xd13: the script's bytes (its ARRY values, read on demand: Xd13Heal.array)
  return self
end

function VM:log(line)
  if #self.logLines < VM.LOG_MAX then self.logLines[#self.logLines + 1] = line end
  if self.logFn then self.logFn(line) end
end

function VM:hasFunction(name) return self.sc.byName[name] ~= nil end

-- A thread running function `fn` (name or word index) with `args` (values
-- or numbers) pushed in order; its frame is as a CALL from nowhere (the
-- return address 0 ends it).
function VM:spawn(fn, args)
  local at = type(fn) == "string" and self.sc.byName[fn] or fn
  if type(at) ~= "number" then return nil, "no function " .. tostring(fn) end
  local th = { pc = at, s = {}, sp = 0, fp = 0, frames = {}, done = false, fn = fn, steps = 0 }
  for _, a in ipairs(args or {}) do
    th.sp = th.sp + 1
    th.s[th.sp] = type(a) == "table" and a or V(math.floor(a) == a and T.INT or T.FLOAT, a)
  end
  th.sp = th.sp + 1
  th.s[th.sp] = V(T.RETURN, 0)
  th.fp = th.sp
  self.threads[#self.threads + 1] = th
  return th
end

local function copy(v)
  if not v then return ZERO() end
  local o = { t = v.t, v = v.v }
  if v.t == T.VECTOR and type(v.v) == "table" then o.v = { v.v[1], v.v[2], v.v[3] } end
  return o
end
VM.copy = copy

-- a variable's value (a copy) / its slot setter
function VM:load(th, level, p, ps)
  if level == C.LEVEL.GLOBAL then return copy(self.globals[p])
  elseif level == C.LEVEL.LOCAL then return copy(th.s[th.fp - ps])
  elseif level == C.LEVEL.RESULT then return copy(self.L2[p])
  end
  -- objects
  if p >= C.CHAR_FIRST and p <= C.CHAR_LAST then return V(T.CHARACTER, p - C.CHAR_FIRST) end
  if p >= C.ARRAY_FIRST and p <= C.ARRAY_LAST then return V(T.ARRAY, p - C.ARRAY_FIRST) end
  return V(p, 0) -- the singleton of class p (33 ..)
end

function VM:store(th, level, p, ps, val)
  if level == C.LEVEL.GLOBAL then self.globals[p] = val
  elseif level == C.LEVEL.LOCAL then th.s[th.fp - ps] = val
  elseif level == C.LEVEL.RESULT then self.L2[p] = val
  end -- objects: the host's store (not modelled)
end

local function num(v)
  if not v then return 0 end
  if type(v.v) == "number" then return v.v end
  return 0
end
VM.num = num

local function truthy(v) return v ~= nil and v.v ~= nil and v.v ~= 0 and v.v ~= false end

local function intOf(x) if x >= 0 then return math.floor(x) end return -math.floor(-x) end
local function bxor(a, b) local bit = require("bit"); return bit.bxor(a, b) end
local function bor(a, b) local bit = require("bit"); return bit.bor(a, b) end
local function band(a, b) local bit = require("bit"); return bit.band(a, b) end

function VM:unary(sub, a)
  if sub == 0x10 then return V(T.INT, truthy(a) and 0 or 1) end
  if sub == 0x11 then
    if a.t == T.VECTOR and type(a.v) == "table" then return V(T.VECTOR, { -a.v[1], -a.v[2], -a.v[3] }) end
    return V(a.t == T.FLOAT and T.FLOAT or T.INT, -num(a))
  end
  if sub >= 0x16 and sub <= 0x18 then
    local vec = type(a.v) == "table" and a.v or { 0, 0, 0 }
    return V(T.FLOAT, vec[sub - 0x15] or 0)
  end
  self:log(("unary operator 0x%02X not modelled"):format(sub))
  return a
end

function VM:binary(sub, a, b)
  if sub >= 0x30 and sub <= 0x35 then
    local x, y = a.v, b.v
    if type(x) == "number" and type(y) == "number" then
      local r = (sub == 0x30 and x == y) or (sub == 0x31 and x > y) or (sub == 0x32 and x >= y)
        or (sub == 0x33 and x < y) or (sub == 0x34 and x <= y) or (sub == 0x35 and x ~= y)
      return V(T.INT, r and 1 or 0)
    end
    local eq = x == y
    if sub == 0x30 then return V(T.INT, eq and 1 or 0) end
    if sub == 0x35 then return V(T.INT, eq and 0 or 1) end
    return V(T.INT, 0)
  end
  local va, vb = a.t == T.VECTOR and type(a.v) == "table", b.t == T.VECTOR and type(b.v) == "table"
  if va or vb then
    local p = va and a.v or { num(a), num(a), num(a) }
    local q = vb and b.v or { num(b), num(b), num(b) }
    local f = ({ [0x23] = function(x, y) return x + y end, [0x24] = function(x, y) return x - y end,
      [0x25] = function(x, y) return x * y end, [0x26] = function(x, y) return y ~= 0 and x / y or 0 end })[sub]
    if f then return V(T.VECTOR, { f(p[1], q[1]), f(p[2], q[2]), f(p[3], q[3]) }) end
    return V(T.VECTOR, p)
  end
  local fl = a.t == T.FLOAT or b.t == T.FLOAT
  local x, y = num(a), num(b)
  local r
  if sub == 0x20 then r = bxor(x, y) elseif sub == 0x21 then r = bor(x, y) elseif sub == 0x22 then r = band(x, y)
  elseif sub == 0x23 then r = x + y elseif sub == 0x24 then r = x - y elseif sub == 0x25 then r = x * y
  elseif sub == 0x26 then
    if y == 0 then r = 0 elseif fl then r = x / y else r = intOf(x / y) end
  elseif sub == 0x27 then r = (y ~= 0) and math.fmod(x, y) or 0
  else self:log(("binary operator 0x%02X not modelled"):format(sub)); r = x end
  if sub <= 0x22 then return V(T.INT, r) end
  return V(fl and T.FLOAT or T.INT, r)
end

local function push(th, v) th.sp = th.sp + 1; th.s[th.sp] = v end
local function pop(th) local v = th.s[th.sp]; th.s[th.sp] = nil; th.sp = th.sp - 1; return v end

-- the native's view of the stack
local function view(th, class)
  local base = class == 0 and th.sp + 1 or th.sp -- with a receiver the arguments start under it
  local n = { recv = class ~= 0 and th.s[th.sp] or nil }
  function n.top(k) return th.s[base - k] end
  function n.arg(i, count) return th.s[base - count - 1 + i] end
  function n.num(i, count) return num(th.s[base - count - 1 + i]) end
  return n
end

function VM:native(th, class, fn)
  local t = self.natives[class]
  local f = t and t[fn]
  self.stats.natives = self.stats.natives + 1
  if not f then
    local k = class .. "." .. fn
    if not self.unknown[k] then
      self.unknown[k] = true
      self.stats.unknown = self.stats.unknown + 1
      self:log("native " .. k .. " not modelled (returns 0)")
    end
    self.L2[0] = ZERO()
    return true
  end
  local ok, r = pcall(f, self, th, view(th, class))
  if not ok then
    self.stats.errors = self.stats.errors + 1
    self:log(("native %d.%d: %s"):format(class, fn, tostring(r)))
    self.L2[0] = ZERO()
    return true
  end
  if r == VM.BLOCK then return false end
  if type(r) == "number" then r = V(math.floor(r) == r and T.INT or T.FLOAT, r)
  elseif type(r) == "boolean" then r = V(T.INT, r and 1 or 0)
  elseif type(r) ~= "table" then r = ZERO() end
  self.L2[0] = r
  return true
end

-- Run one thread until it blocks, ends or uses `cap` steps. Returns
-- "done", "blocked" or "runaway".
function VM:step(th, cap)
  local sc = self.sc
  cap = cap or VM.STEP_CAP
  for _ = 1, cap do
    if th.done then return "done" end
    local w = sc.code[th.pc]
    if not w then th.done = true; self:log(("pc %d past CODE"):format(th.pc)); return "done" end
    local op, sub, p, ps = C.split(w)
    local nextPc = th.pc + 1
    th.steps = th.steps + 1
    self.stats.steps = self.stats.steps + 1
    if op == OP.NOP or op == OP.LINE then
      if op == OP.LINE then th.line = p end
    elseif op == OP.OPERATOR then
      if sub < 0x20 then th.s[th.sp] = self:unary(sub, th.s[th.sp] or ZERO())
      else
        local b = pop(th)
        th.s[th.sp] = self:binary(sub, th.s[th.sp] or ZERO(), b or ZERO())
      end
    elseif op == OP.PUSH then
      if C.WIDE[sub] then
        local x = sc.code[th.pc + 1] or 0
        nextPc = th.pc + 2
        if sub == T.FLOAT then push(th, V(T.FLOAT, C.f32(x)))
        elseif sub == T.RETURN then push(th, V(T.INT, x))
        else push(th, V(sub == T.NONE and T.NONE or T.INT, x >= 2147483648 and x - 4294967296 or x)) end
      elseif sub == T.STRING then push(th, V(T.STRING, C.string(sc, p)))
      elseif sub == T.VECTOR then
        local vct = sc.vect[p] or { 0, 0, 0 }
        push(th, V(T.VECTOR, { vct[1], vct[2], vct[3] }))
      elseif sub == T.GIRI then push(th, V(T.GIRI, p))
      else push(th, V(sub, p)) end
    elseif op == OP.LOAD or op == OP.REF then
      push(th, self:load(th, sub % 16, p, ps))
    elseif op == OP.STORE then
      self:store(th, sub % 16, p, ps, pop(th) or ZERO())
    elseif op == OP.SETVEC then
      local level, comp = sub % 16, math.floor(sub / 16)
      local val = pop(th)
      local cur = self:load(th, level, p, ps)
      if cur.t ~= T.VECTOR or type(cur.v) ~= "table" then cur = V(T.VECTOR, { 0, 0, 0 }) end
      cur.v[comp + 1] = num(val)
      self:store(th, level, p, ps, cur)
    elseif op == OP.POP then
      for _ = 1, sub do pop(th) end
    elseif op == OP.CALL then
      push(th, V(T.RETURN, th.pc + 1))
      th.frames[#th.frames + 1] = th.fp
      th.fp = th.sp
      nextPc = sub * 65536 + p
    elseif op == OP.RETURN then
      th.fp = table.remove(th.frames) or 0
      local ret = pop(th)
      local to = ret and ret.v or 0
      if #th.frames == 0 and to == 0 then th.done = true; return "done" end
      if to == 0 then th.done = true; return "done" end
      nextPc = to
    elseif op == OP.NATIVE then
      if not self:native(th, sub, p) then return "blocked" end
    elseif op == OP.JUMP_TRUE or op == OP.JUMP_FALSE then
      local v = pop(th)
      local t = truthy(v)
      if (op == OP.JUMP_TRUE and t) or (op == OP.JUMP_FALSE and not t) then nextPc = sub * 65536 + p end
    elseif op == OP.JUMP then nextPc = sub * 65536 + p
    elseif op == OP.RESERVE then for _ = 1, sub do push(th, ZERO()) end
    elseif op == OP.RELEASE then for _ = 1, sub do pop(th) end
    elseif op == OP.EXIT then th.done = true; return "done"
    else
      self.stats.errors = self.stats.errors + 1
      self:log(("opcode 0x%02X at %d"):format(op, th.pc))
      th.done = true
      return "done"
    end
    th.pc = nextPc
  end
  self.stats.runaways = self.stats.runaways + 1
  self:log(("thread %s used %d steps without waiting: stopped"):format(tostring(th.fn), cap))
  th.done = true
  return "runaway"
end

-- run every live thread once; drop finished ones
function VM:update(cap)
  local live = {}
  for _, th in ipairs(self.threads) do
    if not th.done then self:step(th, cap) end
    if not th.done then live[#live + 1] = th end
  end
  self.threads = live
end

-- run function `fn` to its end (or `cap` steps) right away; returns the
-- thread (th.done, its last state)
function VM:call(fn, args, cap)
  local th, err = self:spawn(fn, args)
  if not th then return nil, err end
  th.state = self:step(th, cap)
  return th
end

return VM
