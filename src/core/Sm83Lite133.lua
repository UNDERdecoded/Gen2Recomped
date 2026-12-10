-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- A SMALL SM83 (Game Boy CPU) INTERPRETER, round 133.
--
-- Some cartridge routines are arithmetic the port must reproduce bit for bit
-- -- Prism's StableRandom, which CalcTrainerMonAbility runs five times over a
-- trainer mon's bytes to pick its ability, is a chain of shifts, xors and
-- table lookups.  Rather than copy that arithmetic by hand, the import keeps
-- the routine's own instructions (from the player's ROM, in the import cache)
-- and this runs them.  Nothing here holds cartridge data: it is the CPU's
-- instruction set (the SM83 ISA), a flat RAM table and a caller-supplied ROM
-- reader.
--
--   local cpu = Sm83.new{ rom = function(bank, addr) return byte_or_nil end,
--                         hooks = { [0x0008] = function(cpu) ... end } }
--   cpu.a, cpu.hl ... ; cpu:call(bank, addr, maxSteps) -> true | nil, why
--
-- `rom(bank, addr)` answers for 0x0000-0x7FFF (bank 0 below 0x4000); a nil
-- byte stops the run ("unmapped").  Writes to 0x2000-0x3FFF switch the ROM
-- bank the way an MBC does.  `hooks[pc]` (bank-0 addresses) run in place of
-- the instruction there -- a cartridge's rst vector can be given natively.
local bit = require("bit")
local band, bor, bxor, lshift, rshift = bit.band, bit.bor, bit.bxor, bit.lshift, bit.rshift

local M = {}
local CPU = {}
CPU.__index = CPU

function M.new(opts)
  opts = opts or {}
  local c = setmetatable({
    a = 0, b = 0, c = 0, d = 0, e = 0, h = 0, l = 0,
    fz = false, fn = false, fh = false, fc = false,
    sp = 0xDFF0, pc = 0, bank = 1,
    ram = opts.ram or {}, romRead = opts.rom, hooks = opts.hooks or {},
    steps = 0,
  }, CPU)
  return c
end

-- ------------------------------------------------------------------ memory
function CPU:read(addr)
  addr = band(addr, 0xFFFF)
  if addr < 0x4000 then
    local v = self.romRead and self.romRead(0, addr)
    if v == nil then error({ unmapped = true, bank = 0, addr = addr }, 0) end
    return v
  elseif addr < 0x8000 then
    local v = self.romRead and self.romRead(self.bank, addr)
    if v == nil then error({ unmapped = true, bank = self.bank, addr = addr }, 0) end
    return v
  end
  return self.ram[addr] or 0
end

function CPU:write(addr, v)
  addr = band(addr, 0xFFFF)
  v = band(v, 0xFF)
  if addr < 0x8000 then
    if addr >= 0x2000 and addr < 0x4000 then self.bank = (v == 0) and 1 or v end
    return
  end
  self.ram[addr] = v
end

function CPU:read16(addr) return self:read(addr) + self:read(addr + 1) * 256 end

function CPU:push(v)
  self.sp = band(self.sp - 1, 0xFFFF) self:write(self.sp, rshift(v, 8))
  self.sp = band(self.sp - 1, 0xFFFF) self:write(self.sp, band(v, 0xFF))
end

function CPU:pop()
  local lo = self:read(self.sp) self.sp = band(self.sp + 1, 0xFFFF)
  local hi = self:read(self.sp) self.sp = band(self.sp + 1, 0xFFFF)
  return hi * 256 + lo
end

function CPU:fetch()
  local v = self:read(self.pc)
  self.pc = band(self.pc + 1, 0xFFFF)
  return v
end

function CPU:fetch16()
  local lo = self:fetch()
  return lo + self:fetch() * 256
end

-- ---------------------------------------------------------------- registers
function CPU:getF()
  return (self.fz and 0x80 or 0) + (self.fn and 0x40 or 0) + (self.fh and 0x20 or 0) + (self.fc and 0x10 or 0)
end
function CPU:setF(v)
  self.fz, self.fn, self.fh, self.fc = band(v, 0x80) ~= 0, band(v, 0x40) ~= 0, band(v, 0x20) ~= 0, band(v, 0x10) ~= 0
end

local R16 = { [0] = { "b", "c" }, { "d", "e" }, { "h", "l" } }
function CPU:get16(i)
  if i == 3 then return self.sp end
  local p = R16[i]
  return self[p[1]] * 256 + self[p[2]]
end
function CPU:set16(i, v)
  v = band(v, 0xFFFF)
  if i == 3 then self.sp = v return end
  local p = R16[i]
  self[p[1]], self[p[2]] = rshift(v, 8), band(v, 0xFF)
end
function CPU:hl() return self.h * 256 + self.l end
function CPU:setHL(v) v = band(v, 0xFFFF) self.h, self.l = rshift(v, 8), band(v, 0xFF) end

local R8 = { [0] = "b", "c", "d", "e", "h", "l", false, "a" }
function CPU:get8(i)
  if i == 6 then return self:read(self:hl()) end
  return self[R8[i]]
end
function CPU:set8(i, v)
  if i == 6 then self:write(self:hl(), v) return end
  self[R8[i]] = band(v, 0xFF)
end

function CPU:cond(i)
  if i == 0 then return not self.fz elseif i == 1 then return self.fz
  elseif i == 2 then return not self.fc end
  return self.fc
end

-- --------------------------------------------------------------------- ALU
function CPU:alu(op, v)
  local a = self.a
  if op == 0 or op == 1 then -- add / adc
    local cin = (op == 1 and self.fc) and 1 or 0
    local r = a + v + cin
    self.fh = band(a, 0xF) + band(v, 0xF) + cin > 0xF
    self.fc = r > 0xFF
    self.a = band(r, 0xFF)
    self.fz, self.fn = self.a == 0, false
  elseif op == 2 or op == 3 or op == 7 then -- sub / sbc / cp
    local cin = (op == 3 and self.fc) and 1 or 0
    local r = a - v - cin
    self.fh = band(a, 0xF) - band(v, 0xF) - cin < 0
    self.fc = r < 0
    r = band(r, 0xFF)
    self.fz, self.fn = r == 0, true
    if op ~= 7 then self.a = r end
  elseif op == 4 then
    self.a = band(a, v) self.fz, self.fn, self.fh, self.fc = self.a == 0, false, true, false
  elseif op == 5 then
    self.a = bxor(a, v) self.fz, self.fn, self.fh, self.fc = self.a == 0, false, false, false
  else
    self.a = bor(a, v) self.fz, self.fn, self.fh, self.fc = self.a == 0, false, false, false
  end
end

function CPU:cb()
  local op = self:fetch()
  local x, y, z = rshift(op, 6), band(rshift(op, 3), 7), band(op, 7)
  local v = self:get8(z)
  if x == 0 then
    local r, c
    if y == 0 then c = rshift(v, 7) r = band(lshift(v, 1), 0xFF) + c
    elseif y == 1 then c = band(v, 1) r = rshift(v, 1) + lshift(c, 7)
    elseif y == 2 then c = rshift(v, 7) r = band(lshift(v, 1), 0xFF) + (self.fc and 1 or 0)
    elseif y == 3 then c = band(v, 1) r = rshift(v, 1) + (self.fc and 0x80 or 0)
    elseif y == 4 then c = rshift(v, 7) r = band(lshift(v, 1), 0xFF)
    elseif y == 5 then c = band(v, 1) r = rshift(v, 1) + band(v, 0x80)
    elseif y == 6 then c = 0 r = band(lshift(v, 4), 0xF0) + rshift(v, 4)
    else c = band(v, 1) r = rshift(v, 1) end
    self:set8(z, r)
    self.fz, self.fn, self.fh, self.fc = r == 0, false, false, c == 1
  elseif x == 1 then
    self.fz, self.fn, self.fh = band(v, lshift(1, y)) == 0, false, true
  elseif x == 2 then
    self:set8(z, band(v, bxor(0xFF, lshift(1, y))))
  else
    self:set8(z, bor(v, lshift(1, y)))
  end
end

-- ------------------------------------------------------------------ step
function CPU:step()
  self.steps = self.steps + 1
  local hook = self.pc < 0x4000 and self.hooks[self.pc]
  -- (round 134) a banked routine given natively: bankHooks[bank * 65536 + pc]
  if not hook and self.bankHooks and self.pc >= 0x4000 and self.pc < 0x8000 then
    hook = self.bankHooks[self.bank * 65536 + self.pc]
  end
  if hook then hook(self) return end
  local op = self:fetch()
  local x, y, z = rshift(op, 6), band(rshift(op, 3), 7), band(op, 7)
  local p, q = rshift(y, 1), band(y, 1)
  if x == 1 then
    if op == 0x76 then return end -- halt: no interrupts here
    self:set8(y, self:get8(z))
    return
  end
  if x == 2 then self:alu(y, self:get8(z)) return end
  if x == 0 then
    if z == 0 then
      if y == 0 then return end
      if y == 1 then local a = self:fetch16() self:write(a, band(self.sp, 0xFF)) self:write(a + 1, rshift(self.sp, 8)) return end
      if y == 2 then self:fetch() return end -- stop
      local d = self:fetch()
      if d > 127 then d = d - 256 end
      if y == 3 or self:cond(y - 4) then self.pc = band(self.pc + d, 0xFFFF) end
      return
    end
    if z == 1 then
      if q == 0 then self:set16(p, self:fetch16()) return end
      local hl, v = self:hl(), self:get16(p)
      local r = hl + v
      self.fn, self.fh, self.fc = false, band(hl, 0xFFF) + band(v, 0xFFF) > 0xFFF, r > 0xFFFF
      self:setHL(r)
      return
    end
    if z == 2 then
      local addr
      if p == 0 then addr = self:get16(0) elseif p == 1 then addr = self:get16(1)
      else addr = self:hl() self:setHL(addr + (p == 2 and 1 or -1)) end
      if q == 0 then self:write(addr, self.a) else self.a = self:read(addr) end
      return
    end
    if z == 3 then self:set16(p, self:get16(p) + (q == 0 and 1 or -1)) return end
    if z == 4 or z == 5 then
      local v = self:get8(y)
      local r = band(v + (z == 4 and 1 or -1), 0xFF)
      self:set8(y, r)
      self.fz, self.fn = r == 0, z == 5
      if z == 4 then self.fh = band(v, 0xF) == 0xF else self.fh = band(v, 0xF) == 0 end
      return
    end
    if z == 6 then self:set8(y, self:fetch()) return end
    -- z == 7: rotates / daa / cpl / scf / ccf
    local a = self.a
    if y == 0 then self.fc = rshift(a, 7) == 1 self.a = band(lshift(a, 1), 0xFF) + (self.fc and 1 or 0) self.fz = false
    elseif y == 1 then self.fc = band(a, 1) == 1 self.a = rshift(a, 1) + (self.fc and 0x80 or 0) self.fz = false
    elseif y == 2 then local c = self.fc self.fc = rshift(a, 7) == 1 self.a = band(lshift(a, 1), 0xFF) + (c and 1 or 0) self.fz = false
    elseif y == 3 then local c = self.fc self.fc = band(a, 1) == 1 self.a = rshift(a, 1) + (c and 0x80 or 0) self.fz = false
    elseif y == 4 then
      local adj, c = 0, self.fc
      if self.fn then
        if self.fh then adj = adj + 0x06 end
        if self.fc then adj = adj + 0x60 end
        a = band(a - adj, 0xFF)
      else
        if self.fh or band(a, 0xF) > 9 then adj = adj + 0x06 end
        if self.fc or a > 0x99 then adj = adj + 0x60 c = true end
        a = band(a + adj, 0xFF)
      end
      self.a, self.fz, self.fc = a, a == 0, c
      self.fh = false
      return
    elseif y == 5 then self.a = bxor(a, 0xFF) self.fn, self.fh = true, true return
    elseif y == 6 then self.fc = true
    else self.fc = not self.fc end
    self.fn, self.fh = false, false
    return
  end
  -- x == 3
  if z == 0 then
    if y < 4 then if self:cond(y) then self.pc = self:pop() end return end
    if y == 4 then self:write(0xFF00 + self:fetch(), self.a) return end
    if y == 6 then self.a = self:read(0xFF00 + self:fetch()) return end
    local d = self:fetch()
    if d > 127 then d = d - 256 end
    local sp = self.sp
    self.fz, self.fn = false, false
    self.fh = band(sp, 0xF) + band(d, 0xF) > 0xF
    self.fc = band(sp, 0xFF) + band(d, 0xFF) > 0xFF
    if y == 5 then self.sp = band(sp + d, 0xFFFF) else self:setHL(sp + d) end
    return
  end
  if z == 1 then
    if q == 0 then
      local v = self:pop()
      if p == 3 then self.a = rshift(v, 8) self:setF(band(v, 0xF0)) else self:set16(p, v) end
      return
    end
    if p == 0 or p == 1 then self.pc = self:pop() return end -- ret / reti
    if p == 2 then self.pc = self:hl() return end
    self.sp = self:hl() return
  end
  if z == 2 then
    if y < 4 then local a = self:fetch16() if self:cond(y) then self.pc = a end return end
    if y == 4 then self:write(0xFF00 + self.c, self.a) return end
    if y == 6 then self.a = self:read(0xFF00 + self.c) return end
    local a = self:fetch16()
    if y == 5 then self:write(a, self.a) else self.a = self:read(a) end
    return
  end
  if z == 3 then
    if y == 0 then self.pc = self:fetch16() return end
    if y == 1 then self:cb() return end
    return -- di / ei
  end
  if z == 4 then
    local a = self:fetch16()
    if y < 4 and self:cond(y) then self:push(self.pc) self.pc = a end
    return
  end
  if z == 5 then
    if q == 0 then
      if p == 3 then self:push(self.a * 256 + self:getF()) else self:push(self:get16(p)) end
      return
    end
    local a = self:fetch16()
    self:push(self.pc) self.pc = a
    return
  end
  if z == 6 then self:alu(y, self:fetch()) return end
  -- rst
  self:push(self.pc) self.pc = y * 8
end

-- Run the routine at (bank, addr) until it returns to the caller.  true, or
-- nil and a reason (step cap, an unmapped read).
local SENTINEL = 0xFFFE
function CPU:call(bank, addr, maxSteps)
  self.bank = (bank == 0) and 1 or bank
  self:push(SENTINEL)
  local depth = self.sp
  self.pc = addr
  local cap = maxSteps or 200000
  local ok, err = pcall(function()
    for _ = 1, cap do
      if self.pc == SENTINEL and self.sp > depth then return end
      self:step()
    end
    error({ cap = true }, 0)
  end)
  if ok then return true end
  if type(err) == "table" then
    if err.cap then return nil, "step cap" end
    if err.unmapped then return nil, ("unmapped %02X:%04X"):format(err.bank, err.addr) end
  end
  return nil, tostring(err)
end

-- Prism's `rst $08`: `db bank / dw address` inline after the rst; bit 7 of
-- the bank byte makes it a jump (no return).  Given natively so the run never
-- needs the cartridge's bank-switching home code.
function M.prismFarcallHook(cpu)
  local ret = cpu:pop()
  local saved = cpu.pc
  cpu.pc = ret
  local bank = cpu:fetch()
  local addr = cpu:fetch16()
  local back, oldBank = cpu.pc, cpu.bank
  local jump = band(bank, 0x80) ~= 0
  bank = band(bank, 0x7F)
  if jump then
    cpu.bank = bank == 0 and 1 or bank
    cpu.pc = addr
    return
  end
  -- call it, then come back to the caller's bank
  local stop = SENTINEL - 1
  cpu:push(stop)
  local depth = cpu.sp
  cpu.bank = bank == 0 and 1 or bank
  cpu.pc = addr
  for _ = 1, 100000 do
    if cpu.pc == stop and cpu.sp > depth then break end
    cpu:step()
  end
  cpu.bank = oldBank
  cpu.pc = back
  local _ = saved
end

return M
