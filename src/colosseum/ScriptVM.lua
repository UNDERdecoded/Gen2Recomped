-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE ROOM SCRIPT INTERPRETER (round 6): runs .scd bytecode (ScriptCode
-- knows the lengths; FORMATS.md "Scripts" has the meanings found here).
--
-- No love.* here. A stack machine with typed operands:
--   0x08 t v   push a constant (t 3 = float, else a signed 32-bit int)
--   0x10 t n   pop an index, push n values of the variable(s) there
--   0x0F t     pop an index, push the variable there (one value)
--   0x04 f b   call function f: b = (with-this << 16) | argument count; the
--              callee's locals are the popped arguments (this first when
--              with-this); a with-this call pushes the callee's local 0 back
--   0x05       return
--   0x03 t n   pop n values
--   0x25 c n   call native: pop n arguments (the first is the native's
--              number) and the receiver, push the result
--   0x24 n     pop a frame count, wait that many frames
--   0x23 n     pop one value (not identified; logged)
--   0x06 a     jump      0x07 a   pop, jump if zero
--   0x11 t     logical not          0x14..0x22 t1 t2  binary operators
-- Operand type bytes: 0x80 set = a value on the stack; clear = the stack
-- holds a variable INDEX: 0x40 set = the frame's locals, clear = the
-- script's globals (low bits 2 int, 3 float; 0x20 a global vector).
-- Binary operators (t1 describes the top, t2 the one below):
--   0x14 *  0x15 /  0x16 %  0x17 +  0x18 -  0x19 <  0x1A <=  0x1B >
--   0x1C >=  0x1D ==  0x1E !=  0x1F assign  0x21 and  0x22 or
--
-- Threads: vm:spawn(fn, locals) starts one; vm:update() runs every thread
-- until it waits, blocks on a native (a message box, a choice) or ends.
-- Each thread runs at most STEP_CAP instructions a frame and the VM at
-- most FRAME_CAP; a thread that uses its whole cap without waiting is a
-- runaway: it is stopped and logged.

local SC = require("src.colosseum.ScriptCode")

local VM = {}
VM.__index = VM

VM.STEP_CAP = 20000
VM.FRAME_CAP = 60000
VM.BLOCK = setmetatable({}, { __tostring = function() return "BLOCK" end })
VM.LOG_MAX = 200

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return b and a * 256 + b or nil end
local function s32(v) if v >= 2147483648 then return v - 4294967296 end return v end
local function f32(v)
  local sign = v >= 2147483648 and -1 or 1
  local e = math.floor(v / 8388608) % 256
  local m = v % 8388608
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 8388608) * 2 ^ (e - 127)
end

-- opts = { natives = { [n] = fn(vm, th, args, recv) }, log = fn(line), name }
function VM.new(bytes, opts)
  opts = opts or {}
  local h, err = SC.parse(bytes)
  if not h then return nil, err end
  local self = setmetatable({
    s = bytes, h = h, ins = {}, globals = {}, threads = {}, natives = opts.natives or {},
    name = opts.name or "script", logLines = {}, logFn = opts.log, nextId = 1,
    stats = { steps = 0, natives = {}, unknown = {}, runaways = 0, errors = 0, ops = {} },
    host = opts.host,
  }, VM)
  return self
end

function VM:log(line)
  if #self.logLines < VM.LOG_MAX then self.logLines[#self.logLines + 1] = line end
  if self.logFn then self.logFn(line) end
end

-- decode one instruction (cached by offset)
function VM:at(pc)
  local I = self.ins[pc]
  if I then return I end
  local s = self.s
  local op = s:byte(pc + 1)
  local len = op and SC.LEN[op]
  if not len then return nil end
  I = { op = op, len = len, nxt = pc + len }
  if op == 0x08 then
    I.t = s:byte(pc + 2)
    local v = u32(s, pc + 2)
    I.v = I.t == 3 and f32(v) or s32(v)
  elseif op == 0x10 or op == 0x03 then
    I.t, I.n = s:byte(pc + 2), u16(s, pc + 2)
  elseif op == 0x04 then
    I.f, I.b = u32(s, pc + 1), u32(s, pc + 5)
    I.this = I.b >= 65536
    I.n = I.b % 65536
  elseif op == 0x25 then
    I.c, I.n = u16(s, pc + 1), u16(s, pc + 3)
  elseif op == 0x24 or op == 0x23 or op == 0x06 or op == 0x07 then
    I.a = u32(s, pc + 1)
  elseif op == 0x0F or op == 0x11 then
    I.t = s:byte(pc + 2)
  elseif op >= 0x14 and op <= 0x22 then
    I.t1, I.t2 = s:byte(pc + 2), s:byte(pc + 3)
  end
  self.ins[pc] = I
  return I
end

-- ---- threads ----------------------------------------------------------------------
-- locals: { [0] = ..., [1] = ... } (the engine's arguments)
function VM:spawn(fn, locals, opts)
  local pc = self.h.funcs[fn]
  if not pc or pc < 0x18 then self:log(("spawn: no function %d"):format(fn or -1)); return nil end
  local th = {
    id = self.nextId, fn = fn, pc = pc, stack = {}, sp = 0, state = "run", wait = 0,
    frames = { { locals = locals or {}, this = false, base = 0, fn = fn } },
    tag = opts and opts.tag, data = opts and opts.data, steps = 0, born = self.stats.steps,
  }
  self.nextId = self.nextId + 1
  self.threads[#self.threads + 1] = th
  return th
end

function VM:kill(th, why)
  th.state = "done"
  th.why = why
end

-- a blocked native's result arrives
function VM:resume(th, value)
  if th.state ~= "block" then return end
  th.sp = th.sp + 1
  th.stack[th.sp] = value or 0
  th.state = "run"
  th.block = nil
end

-- natives call this to block: VM.block(th, kind, data) -> VM.BLOCK
function VM.block(th, kind, data)
  th.block = { kind = kind, data = data }
  return VM.BLOCK
end

function VM:alive(tag)
  for _, th in ipairs(self.threads) do
    if th.state ~= "done" and (tag == nil or th.tag == tag) then return th end
  end
  return nil
end

-- ---- variables --------------------------------------------------------------------
local function isRef(t) return t < 0x80 end
local function isLocal(t) return t % 128 >= 64 end

function VM:get(th, t, idx)
  if isLocal(t) then
    local L = th.frames[#th.frames].locals
    return L[idx] or 0
  end
  return self.globals[idx] or 0
end

function VM:set(th, t, idx, v)
  if isLocal(t) then th.frames[#th.frames].locals[idx] = v
  else self.globals[idx] = v end
end

local function num(v)
  if type(v) == "number" then return v end
  if type(v) == "boolean" then return v and 1 or 0 end
  return 0
end

-- ---- running ----------------------------------------------------------------------
local function truth(v)
  if type(v) == "number" then return v ~= 0 end
  return v ~= nil and v ~= false
end

local BIN = {
  [0x14] = function(a, b) return num(a) * num(b) end,
  [0x15] = function(a, b)
    a, b = num(a), num(b)
    if b == 0 then return 0 end
    local q = a / b
    if a == math.floor(a) and b == math.floor(b) then q = q >= 0 and math.floor(q) or math.ceil(q) end
    return q
  end,
  [0x16] = function(a, b) a, b = num(a), num(b); if b == 0 then return 0 end; return math.fmod(a, b) end,
  [0x17] = function(a, b) return num(a) + num(b) end,
  [0x18] = function(a, b) return num(a) - num(b) end,
  [0x19] = function(a, b) return num(a) < num(b) and 1 or 0 end,
  [0x1A] = function(a, b) return num(a) <= num(b) and 1 or 0 end,
  [0x1B] = function(a, b) return num(a) > num(b) and 1 or 0 end,
  [0x1C] = function(a, b) return num(a) >= num(b) and 1 or 0 end,
  [0x1D] = function(a, b) if type(a) == "table" or type(b) == "table" then return a == b and 1 or 0 end return num(a) == num(b) and 1 or 0 end,
  [0x1E] = function(a, b) if type(a) == "table" or type(b) == "table" then return a ~= b and 1 or 0 end return num(a) ~= num(b) and 1 or 0 end,
  [0x21] = function(a, b) return (truth(a) and truth(b)) and 1 or 0 end,
  [0x22] = function(a, b) return (truth(a) or truth(b)) and 1 or 0 end,
}
VM.BIN = BIN

local function fail(self, th, why)
  self.stats.errors = self.stats.errors + 1
  self:log(("%s fn %d: %s at 0x%X"):format(self.name, th.fn, why, th.pc))
  self:kill(th, why)
end

-- run one thread until it waits / blocks / ends / reaches `cap` steps;
-- returns the steps used
function VM:run(th, cap)
  local stack = th.stack
  local n = 0
  local stats = self.stats
  while th.state == "run" do
    if n >= cap then return n, true end
    local pc = th.pc
    local I = self:at(pc)
    if not I then fail(self, th, "bad opcode"); break end
    n = n + 1
    local op = I.op
    local nxt = I.nxt
    if op == 0x08 then
      th.sp = th.sp + 1; stack[th.sp] = I.v
    elseif op == 0x10 then
      local idx = num(stack[th.sp]); th.sp = th.sp - 1
      for k = 0, math.max(1, I.n) - 1 do
        th.sp = th.sp + 1; stack[th.sp] = self:get(th, I.t, idx + k)
      end
    elseif op == 0x0F then
      -- round 17: a vector variable (type bit 0x20) passed by reference: natives that write
      -- one (172: a character's position) read the reference from th.vecRef
      if isRef(I.t) and I.t % 64 >= 32 then th.vecRef = { t = I.t, idx = num(stack[th.sp]) } end
      if isRef(I.t) then th.lastRef = { t = I.t, idx = num(stack[th.sp]) } end -- story78: an array passed by reference (native 199's message list: field/Link78)
      if isRef(I.t) then stack[th.sp] = self:get(th, I.t, num(stack[th.sp]))
      else stack[th.sp] = -num(stack[th.sp]) end
    elseif op == 0x11 then
      local v = stack[th.sp]
      if isRef(I.t) then v = self:get(th, I.t, num(v)) end
      stack[th.sp] = truth(v) and 0 or 1
    elseif op >= 0x14 and op <= 0x22 then
      if th.sp < 2 then fail(self, th, "stack underflow"); break end
      local b, a = stack[th.sp], stack[th.sp - 1]
      th.sp = th.sp - 1
      local bv = isRef(I.t1) and self:get(th, I.t1, num(b)) or b
      if op == 0x1F then
        if not isRef(I.t2) then fail(self, th, "assign to a value"); break end
        self:set(th, I.t2, num(a), bv)
        stack[th.sp] = bv
      else
        local av = isRef(I.t2) and self:get(th, I.t2, num(a)) or a
        local f = BIN[op]
        if not f then fail(self, th, ("operator 0x%02X"):format(op)); break end
        stack[th.sp] = f(av, bv)
      end
    elseif op == 0x03 then
      th.sp = math.max(0, th.sp - I.n)
    elseif op == 0x06 then
      nxt = I.a
    elseif op == 0x07 then
      local v = stack[th.sp]; th.sp = th.sp - 1
      if not truth(v) then nxt = I.a end
    elseif op == 0x25 then
      local cnt = I.n
      local base = th.sp - cnt -- receiver at base, arguments after it
      if base < 1 then fail(self, th, "native without receiver"); break end
      local args = {}
      for k = 1, cnt do args[k] = stack[base + k] end
      local recv = stack[base]
      th.sp = base - 1
      local id = num(args[1])
      stats.natives[id] = (stats.natives[id] or 0) + 1
      local f = self.natives[id]
      local r = 0
      th.pc = nxt
      if f then
        r = f(self, th, args, recv)
      else
        if not stats.unknown[id] then self:log(("%s: native %d (%d args) not handled"):format(self.name, id, cnt - 1)) end
        stats.unknown[id] = (stats.unknown[id] or 0) + 1
      end
      if r == VM.BLOCK then
        if th.state == "run" then th.state = "block" end
        return n, false
      end
      th.sp = th.sp + 1; stack[th.sp] = r == nil and 0 or r
      if th.state ~= "run" then return n, false end
    elseif op == 0x04 then
      local f = I.f
      local fpc = self.h.funcs[f]
      local cnt = I.n + (I.this and 1 or 0)
      if th.sp < cnt then fail(self, th, "call: stack underflow"); break end
      if not fpc or fpc < 0x18 then
        -- an empty slot of the function table (offset 0): nothing to run
        stats.ops.nofn = (stats.ops.nofn or 0) + 1
        if stats.ops.nofn <= 3 then self:log(("%s: call to empty function %d skipped"):format(self.name, f)) end
        th.sp = th.sp - cnt
        if I.this then th.sp = th.sp + 1; stack[th.sp] = 0 end
        th.pc = nxt
        goto continue
      end
      local L = {}
      for k = 0, cnt - 1 do L[k] = stack[th.sp - cnt + 1 + k] end
      th.sp = th.sp - cnt
      if #th.frames >= 64 then fail(self, th, "call depth"); break end
      th.frames[#th.frames + 1] = { locals = L, this = I.this, ret = nxt, base = th.sp, fn = f }
      nxt = fpc
    elseif op == 0x05 then
      local fr = th.frames[#th.frames]
      th.frames[#th.frames] = nil
      th.sp = fr.base
      if #th.frames == 0 then
        th.result = fr.locals[0]
        th.state = "done"
        break
      end
      if fr.this then th.sp = th.sp + 1; stack[th.sp] = fr.locals[0] or 0 end
      nxt = fr.ret
    elseif op == 0x24 then
      local w = num(stack[th.sp]); th.sp = th.sp - 1
      th.pc = nxt
      th.wait = math.max(1, math.floor(w))
      th.state = "wait"
      return n, false
    elseif op == 0x23 then
      local v = stack[th.sp]; th.sp = th.sp - 1
      stats.ops[0x23] = (stats.ops[0x23] or 0) + 1
      if stats.ops[0x23] <= 3 then self:log(("%s: op 0x23 (%s) skipped"):format(self.name, tostring(v))) end
    end
    if th.sp < 0 then fail(self, th, "stack underflow"); break end
    th.pc = nxt
    ::continue::
  end
  return n, false
end

-- one frame: wake waiting threads, run every runnable one
function VM:update()
  local total = 0
  local list = self.threads
  for i = 1, #list do
    local th = list[i]
    if th.state == "wait" then
      th.wait = th.wait - 1
      if th.wait <= 0 then th.state = "run" end
    end
    if th.state == "run" then
      local cap = math.min(VM.STEP_CAP, VM.FRAME_CAP - total)
      if cap <= 0 then
        self:log(("%s: frame cap reached, %d threads wait"):format(self.name, #list - i + 1))
        break
      end
      local used, hit = self:run(th, cap)
      th.steps = th.steps + used
      total = total + used
      if hit and cap == VM.STEP_CAP then
        self.stats.runaways = self.stats.runaways + 1
        self:log(("%s fn %d: runaway (%d steps without waiting) at 0x%X - stopped"):format(self.name, th.fn, used, th.pc))
        self:kill(th, "runaway")
      end
    end
  end
  self.stats.steps = self.stats.steps + total
  -- drop finished threads
  local keep = {}
  for _, th in ipairs(list) do if th.state ~= "done" then keep[#keep + 1] = th end end
  self.threads = keep
  return total
end

-- run fn to its end right now (setup functions); stops at the first block /
-- wait (the thread stays alive and continues in update). Returns the thread.
function VM:call(fn, locals, opts)
  local th = self:spawn(fn, locals, opts)
  if not th then return nil end
  local used, hit = self:run(th, VM.STEP_CAP)
  th.steps = used
  self.stats.steps = self.stats.steps + used
  if hit then
    self.stats.runaways = self.stats.runaways + 1
    self:log(("%s fn %d: runaway (%d steps) - stopped"):format(self.name, fn, used))
    self:kill(th, "runaway")
  end
  if th.state == "done" then
    for i, t in ipairs(self.threads) do if t == th then table.remove(self.threads, i); break end end
  end
  return th
end

return VM
