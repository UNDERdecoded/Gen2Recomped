-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE PARTICLE SYSTEM (round 35): sysdolphin's particles as start.dol runs
-- them, on a GPT1 bank's particle part. Pure (no love.*): the caller draws
-- `sys.particles` (pos, size, colours, texture group / frame).
--
-- FROM CODE (start.dol, USA):
--   0x8016A17C the bank load (psInitDataBank): bank < 0x40; version (u16 at
--     +0) 0, or 0x40..0x43; v0: +4 count, offsets from +8; v4x: +4 count,
--     +8 total, offsets from +0x0C, the table indexed from (+0x0C - count*4)
--     and holding count + total rows (0x8016A2D0 relocates them)
--   0x80173718 the generator setup: descriptor +0x00 type (low 4 bits the
--     shape 0..8), +0x02 texture group, +0x04 the generator's life, +0x06 the
--     particles' life, +0x08 kind bits, +0x0C gravity, +0x10 friction,
--     +0x14..+0x1C velocity, +0x20 radius, +0x24 angle, +0x28 the rate
--     ("random": < 0 a fixed count per frame, else rate * rand), +0x2C size,
--     +0x30..+0x38 the shape's parameters, +0x3C the particle program
--   0x8017424C the generator's frame (rate accumulator, life, the shapes)
--   0x80169B40 a new particle: life + 1, wait 1 when it has a program, primary
--     colour 255 x 4, environment colour 0 x 4, then the program runs at once
--   0x8016F500 the program interpreter: a byte < 0x80 is a wait (low 5 bits,
--     +1 byte when 0x20 is set) or, in 0x40..0x7F, a texture frame (one byte);
--     >= 0x80: 0x80 / 0x88 / 0x90 / 0x98 + xyz bits = set / add position /
--     velocity, 0xC0 / 0xD0 + rgba bits = primary / environment colour, the
--     rest one opcode each (jump table 0x8036BFE0, 65 of 128 used); 0xFA / 0xFB
--     loop, 0xFC / 0xFD mark / jump, 0xFE / 0xFF end; then life - 1, gravity
--     (kind bit 1: vel.y -= grav), friction (bit 2: vel *= fric), pos += vel,
--     or the tornado (bit 4)
--   0x801735BC a count (1 byte, 2 when the top bit is set), 0x801735EC a float
--     (4 bytes, big-endian, unaligned)
-- The Melee decompilation (same HAL library) was read for names only.
-- Round 37: the tornado shape (type 2) runs the game's orbit (M.tornado,
-- 0x801723C4; was RECONSTRUCTED as plain motion until round 36). RECONSTRUCTED: child indices are not remapped through the bank's
-- reference table (identity); render-state opcodes (mirror, blend, alpha
-- compare, flips, JObj links, callbacks, AppSRT) are read and kept as flags;
-- a generator's own orientation (JObj / billboard) is the identity.

local M = {}
M.VERSION = 1
M.MAX_PARTICLES, M.MAX_GENERATORS = 600, 48
M.MAX_GENERATORS_XD = 256 -- xd36c12/13: XD's banks (a system made with opts.maxGens, Xd18Battle): wzx_relive_main (x119 gen 1) keeps ~45 spent gen-24 generators alive (their children live on: 0x8017424C) and its frame-170 streams / stars (gens 32 33 36 39 40) were refused at 48. Colosseum keeps 48 (c13 scan: 1,125 of 8,873 descriptors run alone pass 48 - a visual change there would need its own Dolphin check)
M.stats = { banks = 0, generators = 0, particles = 0, ops = 0, unknown = 0 }

local byte, floor, sqrt, sin, cos, atan2, pi = string.byte, math.floor, math.sqrt, math.sin, math.cos, math.atan2 or math.atan, math.pi

local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function f32(s, o)
  local v = u32(s, o)
  if not v then return 0 end
  local sign = v >= 0x80000000 and -1 or 1
  local e = floor(v / 0x800000) % 256
  local m = v % 0x800000
  if e == 0 then return sign * m * 2 ^ -149 end
  if e == 255 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
M.f32 = f32
local function band(a, b) return floor(a / b) % 2 == 1 end
local function rdCount(s, q) local c = byte(s, q + 1) or 0; q = q + 1; if c >= 0x80 then c = (c - 0x80) * 256 + (byte(s, q + 1) or 0); q = q + 1 end; return c, q end

-- ---- the bank -------------------------------------------------------------------------------------
-- s = the bytes, o = the GPT1 bank's offset (or the particle part's when raw = true)
function M.parseBank(s, o, raw)
  local cmd = o
  if not raw then
    if s:sub(o + 1, o + 4) ~= "GPT1" then return nil, "not GPT1" end
    cmd = o + (u32(s, o + 4) or 0)
  end
  local ver = u16(s, cmd)
  if not ver then return nil, "short" end
  local bank = { s = s, at = cmd, version = ver, rows = {} }
  if ver == 0 then
    local n = u32(s, cmd + 4) or 0
    if n > 4096 then return nil, "count" end
    bank.first, bank.n = 0, n
    for i = 0, n - 1 do bank.rows[i] = cmd + (u32(s, cmd + 8 + i * 4) or 0) end
  elseif ver >= 0x40 and ver < 0x44 then
    local count, total = u32(s, cmd + 4) or 0, u32(s, cmd + 8) or 0
    if count > 4096 or total > 4096 then return nil, "count" end
    bank.first, bank.n = count, count + total
    -- the table starts count rows before +0x0C: rows count .. count + total - 1 are the file's
    for i = 0, total - 1 do
      local off = u32(s, cmd + 0x0C + i * 4) or 0
      if off ~= 0 then bank.rows[count + i] = cmd + off end
    end
  else
    return nil, "psInitDataBanks: unknown version"
  end
  M.stats.banks = M.stats.banks + 1
  return bank
end

-- a descriptor (0x80173718's reads)
function M.descriptor(bank, idx)
  local a = bank.rows[idx]
  if not a then return nil end
  local d = bank._desc and bank._desc[idx]
  if d then return d end
  local s = bank.s
  d = {
    idx = idx, at = a,
    type = u16(s, a), texGroup = u16(s, a + 2) % 256, genLife = u16(s, a + 4), life = u16(s, a + 6),
    kind = u32(s, a + 8),
    grav = f32(s, a + 0x0C), fric = f32(s, a + 0x10),
    vx = f32(s, a + 0x14), vy = f32(s, a + 0x18), vz = f32(s, a + 0x1C),
    radius = f32(s, a + 0x20), angle = f32(s, a + 0x24), random = f32(s, a + 0x28), size = f32(s, a + 0x2C),
    p1 = f32(s, a + 0x30), p2 = f32(s, a + 0x34), p3 = f32(s, a + 0x38),
    prog = a + 0x3C,
  }
  bank._desc = bank._desc or {}
  bank._desc[idx] = d
  return d
end

-- ---- a static scan of the programs: which descriptors other programs start ----------------------------
-- (the same operand sizes as the interpreter; no execution)
local FIXED = { [0xA1] = 0, [0xA2] = 4, [0xA3] = 4, [0xA6] = 4, [0xA7] = 1, [0xA8] = 12, [0xA9] = 4, [0xAB] = 4, [0xAD] = 0,
  [0xAE] = 0, [0xAF] = 0, [0xB0] = 0, [0xB1] = 0, [0xB2] = 0, [0xB4] = 0, [0xB5] = 0, [0xB7] = 1, [0xB8] = 9, [0xBA] = 4, [0xBB] = 4,
  [0xBC] = 2, [0xBD] = 8, [0xBE] = 12, [0xBF] = 1, [0xE0] = 4, [0xE2] = 0, [0xE3] = 1, [0xE4] = 1, [0xE5] = 1, [0xE6] = 0, [0xE7] = 0,
  [0xE8] = 4, [0xED] = 9, [0xF4] = 16, [0xF5] = 0, [0xF6] = 0, [0xF7] = 0, [0xFA] = 1, [0xFB] = 0, [0xFC] = 0, [0xFD] = 0 }
function M.scan(bank)
  local s = bank.s
  local gens, parts = {}, {}
  for i = bank.first, bank.n - 1 do
    local d = M.descriptor(bank, i)
    local q = d and d.prog
    for _ = 1, 2048 do
      if not q then break end
      local op = byte(s, q + 1)
      if not op then break end
      q = q + 1
      if op < 0x80 then
        if op % 64 >= 0x20 then q = q + 1 end
        if op >= 0x40 then q = q + 1 end
      else
        local c = op - op % 8
        if c > 0x98 then c = op - op % 16; if c ~= 0xC0 and c ~= 0xD0 then c = op end end
        local bits = op - c
        if c <= 0x98 then
          for k = 0, 2 do if band(bits, 2 ^ k) then q = q + 4 end end
        elseif c == 0xA0 or c == 0xAC or c == 0xB6 or c == 0xB3 then
          local _, q2 = rdCount(s, q); q = q2 + ((c == 0xA0 or c == 0xB6) and 4 or (c == 0xAC and 8 or 3))
        elseif c == 0xA4 or c == 0xF1 or c == 0xB9 or c == 0xF2 then parts[u16(s, q) or -1] = true; q = q + 2
        elseif c == 0xAA then local b0, r = u16(s, q) or 0, u16(s, q + 2) or 0; for k = b0, b0 + r do parts[k] = true end; q = q + 4
        elseif c == 0xA5 or c == 0xEF or c == 0xF0 then gens[u16(s, q) or -1] = true; q = q + (c == 0xA5 and 2 or 3)
        elseif c == 0xC0 or c == 0xD0 then local _, q2 = rdCount(s, q); q = q2; for k = 0, 3 do if band(bits, 2 ^ k) then q = q + 1 end end
        elseif c == 0xE9 then local fl = byte(s, q + 1) or 0; q = q + 2; for k = 0, 3 do if band(fl, 2 ^ k) then q = q + 1 end end
        elseif c == 0xEA or c == 0xEB then local _, q2 = rdCount(s, q); q = q2; local fl = byte(s, q + 1) or 0; q = q + 1; if band(fl, 1) then q = q + 3 end; if band(fl, 8) then q = q + 1 end
        elseif c == 0xF3 then q = q + 9; local _, q2 = rdCount(s, q); q = q2
        elseif c == 0xFE or c == 0xFF then break
        elseif FIXED[c] then q = q + FIXED[c]
        else break end
      end
    end
  end
  local roots = {}
  for i = bank.first, bank.n - 1 do if bank.rows[i] and not gens[i] and not parts[i] then roots[#roots + 1] = i end end
  return { gens = gens, parts = parts, roots = roots }
end

-- ---- a system: generators + particles over one bank -------------------------------------------------
local Sys = {}
Sys.__index = Sys

-- opts: rand() -> [0, 1) (default math.random), scale
function M.new(bank, opts)
  opts = opts or {}
  return setmetatable({ bank = bank, gens = {}, particles = {}, rand = opts.rand or math.random, frame = 0, maxGens = opts.maxGens }, Sys) -- xd36c13: maxGens
end


function Sys:generator(idx, x, y, z)
  local d = M.descriptor(self.bank, idx)
  if not d or #self.gens >= (self.maxGens or M.MAX_GENERATORS) then return nil end -- xd36c13: per system
  local r = self.rand
  local g = { d = d, type = d.type % 16, kind = d.kind, genLife = d.genLife, x = x or 0, y = y or 0, z = z or 0,
    vx = d.vx, vy = d.vy, vz = d.vz, random = d.random, numChild = 0, step = 0 }
  if band(d.kind, 0x100) then g.count = d.random < 0 and ((1 + d.random > 1.19e-7) and 1 or 0) or 0.9999999
  else g.count = d.random < 0 and 0 or r() end
  if g.type == 0 or g.type == 3 or g.type == 4 or g.type == 6 or g.type == 7 then
    g.minA, g.maxA = d.p1, d.p2
    if d.p1 == 0 and d.p2 == 0 then g.minA, g.maxA = 0, 2 * pi end
    g.height = d.p3
  end
  self.gens[#self.gens + 1] = g
  M.stats.generators = M.stats.generators + 1
  return g
end

-- a particle (0x80169B40)
function Sys:particle(d, prog, x, y, z, vx, vy, vz, gen, kindOr)
  if #self.particles >= M.MAX_PARTICLES then return nil end
  local p = { d = d, kind = d.kind + (kindOr or 0), tex = d.texGroup, pose = 0, x = x, y = y, z = z, vx = vx, vy = vy, vz = vz,
    size = d.size, grav = d.grav, fric = d.fric, life = d.life + 1, prog = prog, ptr = prog, wait = prog and 1 or 0,
    col = { 255, 255, 255, 255 }, colT = { 255, 255, 255, 255 }, colN = 0, colR = 0,
    env = { 0, 0, 0, 0 }, envT = { 0, 0, 0, 0 }, envN = 0, envR = 0,
    sizeN = 0, sizeT = d.size, rot = 0, rotT = 0, rotN = 0, rotV = 0, gen = gen, loop = 0 }
  if self._tor then p.tor, self._tor = self._tor, nil end -- round 37: a tornado particle's orbit (Ps35.tornado)
  if gen then gen.numChild = gen.numChild + 1 end
  self.particles[#self.particles + 1] = p
  M.stats.particles = M.stats.particles + 1
  if prog then self:interpret(p) end
  return p
end

-- cbfx9, FROM CODE: the particle's ALPHA COMPARE (data only here; drawn by battle/fx/SeqDepth9, Colosseum battles).
-- New particle (0x80169CA8..0x80169D28): +0x56 mode 0x33, ref0 +0x57 = 0 when the kind's blend (bits 22-23) >= 2
-- else 1, ref1 +0x58 = 255, no fade. Opcode 0xB3 (0x80170B44): bake the refs reached so far, then count n (+0x54 /
-- +0x7C) and 3 bytes: mode, ref0 / ref1 targets (+0x7E / +0x7F; n = 0 sets them at once). The head (0x8016F6B4)
-- counts +0x7C down; at 0 the refs = the targets. Shown: ref = target + (start - target) x remain / n (0x8016B264).
-- The draw (0x8016B2F8 -> GXSetAlphaCompare 0x800BC618): comp0 = mode >> 3 & 7, op = mode >> 6 & 3, comp1 = mode & 7.
function M.aref9(p)
  if p.acm == nil then
    local b = floor((tonumber(p.kind) or 0) / 4194304) % 4
    return 0x33, b >= 2 and 0 or 1, 255
  end
  if (p.aN or 0) == 0 then return p.acm, p.aS0, p.aS1 end
  local k = p.aR / p.aN
  return p.acm, floor(p.aT0 + (p.aS0 - p.aT0) * k), floor(p.aT1 + (p.aS1 - p.aT1) * k)
end
function M.acmp9(p, n, mode, r0, r1)
  local _, a0, a1 = M.aref9(p)
  p.acm, p.aS0, p.aS1, p.aT0, p.aT1, p.aN, p.aR = mode, a0, a1, r0, r1, n, n
  if n == 0 then p.aS0, p.aS1 = r0, r1 end
end

-- ---- the interpreter (0x8016F500) -----------------------------------------------------------------------
local function clamp(v) return v < 0 and 0 or (v > 255 and 255 or v) end
local function s8(v) return v >= 128 and v - 256 or v end
local function lerpCol(c, t, n, r) -- the colour shown: the target reached as remain counts down
  if n == 0 or r == 0 then return t end
  local k = r / n
  return { t[1] + (c[1] - t[1]) * k, t[2] + (c[2] - t[2]) * k, t[3] + (c[3] - t[3]) * k, t[4] + (c[4] - t[4]) * k }
end
M.lerpCol = lerpCol

-- returns false when the particle ended
function Sys:interpret(p)
  local s, rand = self.bank.s, self.rand
  -- size / colour / rotation steps (the interpreter's head)
  if p.sizeN > 0 then p.size = p.size + (p.sizeT - p.size) / p.sizeN; p.sizeN = p.sizeN - 1 end
  if p.colN > 0 then p.colR = p.colR - 1; if p.colR <= 0 then p.colN = 0; p.col = { p.colT[1], p.colT[2], p.colT[3], p.colT[4] } end end
  if p.envN > 0 then p.envR = p.envR - 1; if p.envR <= 0 then p.envN = 0; p.env = { p.envT[1], p.envT[2], p.envT[3], p.envT[4] } end end
  if (p.aN or 0) > 0 then p.aR = p.aR - 1; if p.aR <= 0 then p.aN = 0; p.aS0, p.aS1 = p.aT0, p.aT1 end end -- cbfx9: the alpha compare refs' fade (0x8016F6B4)
  if p.rotN > 0 then
    if p.rotV ~= 0 then -- a spin (0xF3): the angle steps by rotT, rotT grows by rotV away from 0
      p.rot = p.rot + p.rotT
      if p.rotT >= 0 then p.rotT = p.rotT + p.rotV else p.rotT = p.rotT - p.rotV end
      p.rotN = p.rotN - 1; if p.rotN == 0 then p.rotT, p.rotV = 0, 0 end
    else p.rot = p.rot + (p.rotT - p.rot) / p.rotN; p.rotN = p.rotN - 1 end
  end
  if p.wait > 0 then
    p.wait = p.wait - 1
    if p.wait == 0 and p.ptr then
      local q = p.ptr
      for _ = 1, 4096 do
        local op = byte(s, q + 1)
        if not op then p.life = 1; break end
        q = q + 1
        M.stats.ops = M.stats.ops + 1
        local wait = 0
        if op < 0x80 then
          local v = op % 32
          if band(op, 0x20) then v = v * 256 + (byte(s, q + 1) or 0); q = q + 1 end
          if op >= 0x40 then -- a texture frame
            p.pose = byte(s, q + 1) or 0; q = q + 1; p.texOn = true -- fx: a frame sets the kind bit 0x400 (0x8016F878): textured
          else wait = v end
        else
          local c = op - op % 8
          if c > 0x98 then c = op - op % 16; if c ~= 0xC0 and c ~= 0xD0 then c = op end end
          local bits = op - c
          if c == 0x80 or c == 0x88 or c == 0x90 or c == 0x98 then
            local fx, fy, fz
            if band(bits, 1) then fx = f32(s, q); q = q + 4 end
            if band(bits, 2) then fy = f32(s, q); q = q + 4 end
            if band(bits, 4) then fz = f32(s, q); q = q + 4 end
            if c == 0x80 then p.x, p.y, p.z = fx or p.x, fy or p.y, fz or p.z
            elseif c == 0x88 then p.x, p.y, p.z = p.x + (fx or 0), p.y + (fy or 0), p.z + (fz or 0)
            elseif c == 0x90 then p.vx, p.vy, p.vz = fx or p.vx, fy or p.vy, fz or p.vz
            else p.vx, p.vy, p.vz = p.vx + (fx or 0), p.vy + (fy or 0), p.vz + (fz or 0) end
          elseif c == 0xA0 or c == 0xAC then
            local n; n, q = rdCount(s, q)
            local t = f32(s, q); q = q + 4
            if c == 0xAC then t = t + f32(s, q) * rand(); q = q + 4 end
            p.sizeN, p.sizeT = n, t
            if n == 0 then p.size = t end
          elseif c == 0xA1 then p.noTex = true
          elseif c == 0xA2 then p.grav = f32(s, q); q = q + 4; p.kind = p.grav == 0 and (band(p.kind, 1) and p.kind - 1 or p.kind) or (band(p.kind, 1) and p.kind or p.kind + 1)
          elseif c == 0xA3 then p.fric = f32(s, q); q = q + 4; p.kind = p.fric == 1 and (band(p.kind, 2) and p.kind - 2 or p.kind) or (band(p.kind, 2) and p.kind or p.kind + 2)
          elseif c == 0xA4 or c == 0xF1 or c == 0xB9 or c == 0xF2 then
            local idx = u16(s, q) or 0; q = q + 2
            local d = M.descriptor(self.bank, idx)
            if d then
              local cv = (c == 0xB9 or c == 0xF2)
              self:particle(d, d.prog, p.x, p.y, p.z, cv and p.vx or 0, cv and p.vy or 0, cv and p.vz or 0, p.gen)
            end
          elseif c == 0xAA then
            local idx, rng = u16(s, q) or 0, u16(s, q + 2) or 0; q = q + 4
            local d = M.descriptor(self.bank, idx + floor(rng * rand()))
            if d then self:particle(d, d.prog, p.x, p.y, p.z, 0, 0, 0, p.gen) end
          elseif c == 0xA5 or c == 0xEF or c == 0xF0 then
            local idx = u16(s, q) or 0; q = q + 2
            if c ~= 0xA5 then q = q + 1 end
            self:generator(idx, p.x, p.y, p.z)
          elseif c == 0xA6 then
            local base, rng = u16(s, q) or 0, u16(s, q + 2) or 0; q = q + 4
            p.life = base + floor(rng * rand())
          elseif c == 0xA7 then
            local th = byte(s, q + 1) or 0; q = q + 1
            if th >= 100 * rand() then p.life = 1; break end
          elseif c == 0xA8 then
            for _, k in ipairs({ "x", "y", "z" }) do local f = f32(s, q); q = q + 4; p[k] = p[k] + 2 * f * rand() - f end
          elseif c == 0xA9 then
            local a = f32(s, q); q = q + 4
            local sp = sqrt(p.vx * p.vx + p.vy * p.vy + p.vz * p.vz)
            if sp > 1e-10 then
              local th, ph = a * rand(), 2 * pi * rand()
              -- a direction within the cone of half-angle a round the current one
              local ux, uy, uz = p.vx / sp, p.vy / sp, p.vz / sp
              local ax, ay, az = math.abs(ux) < 0.9 and 1 or 0, math.abs(ux) < 0.9 and 0 or 1, 0
              local bx, by, bz = uy * az - uz * ay, uz * ax - ux * az, ux * ay - uy * ax
              local bl = sqrt(bx * bx + by * by + bz * bz); bx, by, bz = bx / bl, by / bl, bz / bl
              local cx, cy, cz = uy * bz - uz * by, uz * bx - ux * bz, ux * by - uy * bx
              local st, ct, sp2, cp = sin(th), cos(th), sin(ph), cos(ph)
              p.vx = sp * (ux * ct + (bx * cp + cx * sp2) * st)
              p.vy = sp * (uy * ct + (by * cp + cy * sp2) * st)
              p.vz = sp * (uz * ct + (bz * cp + cz * sp2) * st)
            end
          elseif c == 0xAB then local k = f32(s, q); q = q + 4; p.vx, p.vy, p.vz = p.vx * k, p.vy * k, p.vz * k
          elseif c == 0xAD then p.primEnv = true
          elseif c >= 0xAE and c <= 0xB1 then p.mirror = c - 0xAE
          elseif c == 0xB2 then -- AppSRT detach: no SRT in the port
          elseif c == 0xB3 then local n; n, q = rdCount(s, q); M.acmp9(p, n, byte(s, q + 1) or 0x33, byte(s, q + 2) or 0, byte(s, q + 3) or 255); q = q + 3 -- cbfx9: alpha compare (0x80170B44)
          elseif c == 0xB4 or c == 0xB5 then p.near = c == 0xB4
          elseif c == 0xB6 then
            local n; n, q = rdCount(s, q)
            local a = f32(s, q); q = q + 4
            p.rotN, p.rotT, p.rotV = n, p.rotT + a, 0
            if n == 0 then p.rot = p.rotT end
          elseif c == 0xB7 then q = q + 1
          elseif c == 0xB8 then q = q + 9
          elseif c == 0xBA or c == 0xBB then
            local t = c == 0xBA and p.colT or p.envT
            for i = 1, 4 do local dlt = s8(byte(s, q + 1) or 0); q = q + 1; t[i] = clamp(t[i] + floor(dlt * 2 * rand()) - dlt) end
            if c == 0xBA then if p.colN == 0 then p.col = { t[1], t[2], t[3], t[4] } else p.colR = p.colN end
            else if p.envN == 0 then p.env = { t[1], t[2], t[3], t[4] } else p.envR = p.envN end end
          elseif c == 0xBC then
            local b0, rr = byte(s, q + 1) or 0, byte(s, q + 2) or 0; q = q + 2
            p.pose = b0 + floor(rr * rand()); p.texOn = true -- fx: 0x80171358 sets 0x400 too
          elseif c == 0xBD then
            local base, rng = f32(s, q), f32(s, q + 4); q = q + 8
            local sp = sqrt(p.vx * p.vx + p.vy * p.vy + p.vz * p.vz)
            local v = base + rng * rand()
            if sp > 1e-10 then p.vx, p.vy, p.vz = p.vx / sp * v, p.vy / sp * v, p.vz / sp * v end
          elseif c == 0xBE then
            p.vx = p.vx * f32(s, q); p.vy = p.vy * f32(s, q + 4); p.vz = p.vz * f32(s, q + 8); q = q + 12
          elseif c == 0xBF then q = q + 1
          elseif c == 0xC0 or c == 0xD0 then
            local cur, tgt = c == 0xC0 and "col" or "env", c == 0xC0 and "colT" or "envT"
            local nk, rk = c == 0xC0 and "colN" or "envN", c == 0xC0 and "colR" or "envR"
            p[cur] = lerpCol(p[cur], p[tgt], p[nk], p[rk])
            local n; n, q = rdCount(s, q)
            local t = { p[cur][1], p[cur][2], p[cur][3], p[cur][4] }
            for i = 1, 4 do if band(bits, 2 ^ (i - 1)) then t[i] = byte(s, q + 1) or 0; q = q + 1 end end
            p[tgt], p[nk], p[rk] = t, n, n
            if n == 0 then p[cur] = { t[1], t[2], t[3], t[4] } end
          elseif c == 0xE0 then
            for i = 1, 4 do
              local dlt = s8(byte(s, q + 1) or 0); q = q + 1
              local v = floor(dlt * 2 * rand()) - dlt
              p.colT[i] = clamp(p.colT[i] + v); p.envT[i] = clamp(p.envT[i] + v)
            end
            p.colR, p.envR = p.colN, p.envN
          elseif c == 0xE2 then p.edge = true
          elseif c == 0xE3 then p.pal = byte(s, q + 1) or 0; q = q + 1
          elseif c == 0xE4 or c == 0xE5 then
            local m = (byte(s, q + 1) or 0) % 4; q = q + 1
            local k = c == 0xE4 and "flipS" or "flipT"
            if m == 0 then p[k] = false elseif m == 1 then p[k] = true elseif m == 2 then p[k] = not p[k] else p[k] = rand() < 0.5 end
          elseif c == 0xE6 or c == 0xE7 then p.dirVec = c == 0xE6
          elseif c == 0xE8 then local f = f32(s, q); q = q + 4; p.trail = f >= 0 and f or nil
          elseif c == 0xE9 then
            local fl, tm = byte(s, q + 1) or 0, byte(s, q + 2) or 0; q = q + 2
            local k = tm > 0 and floor((tm + 1) * rand()) / tm or rand()
            for i = 1, 3 do
              if band(fl, 2 ^ (i - 1)) then
                local dlt = s8(byte(s, q + 1) or 0); q = q + 1
                if band(fl, 0x10) then p.colT[i] = clamp(p.colT[i] + floor(dlt * k)) end
                if band(fl, 0x20) then p.envT[i] = clamp(p.envT[i] + floor(dlt * k)) end
              end
            end
            if band(fl, 8) then local dlt = s8(byte(s, q + 1) or 0); q = q + 1; p.colT[4] = clamp(p.colT[4] + floor(dlt * k)) end
          elseif c == 0xEA or c == 0xEB then local n; n, q = rdCount(s, q); local fl = byte(s, q + 1) or 0; q = q + 1; if band(fl, 1) then q = q + 3 end; if band(fl, 8) then q = q + 1 end
          elseif c == 0xED then
            local base, rng = f32(s, q), f32(s, q + 4); local tm = byte(s, q + 9) or 0; q = q + 9
            local v = base + (tm > 0 and rng * floor((tm + 1) * rand()) / tm or rng * rand())
            p.rotT, p.rot = p.rotT + v, p.rot + v
          elseif c == 0xF3 then -- a spin: count, speed, its change (0x8017220C)
            local mode = byte(s, q + 1) or 0; q = q + 1
            local sp, acc = f32(s, q), f32(s, q + 4); q = q + 8
            local n; n, q = rdCount(s, q)
            p.rotT, p.rotV, p.rotN = sp, acc, n
            if n == 0 then p.rotT, p.rotV = 0, 0
            elseif mode == 0 then p.rotT = p.rotT + p.rotV * 0.5
            else p.rotT = -p.rotT - p.rotV * 0.5 end
          elseif c == 0xF4 then q = q + 16 -- the generator's AppSRT (four floats)
          elseif c == 0xF5 or c == 0xF6 or c == 0xF7 then -- AppSRT flags / a kind bit
          elseif c == 0xFA then p.loop = byte(s, q + 1) or 0; q = q + 1; p.loopAt = q
          elseif c == 0xFB then p.loop = (p.loop - 1) % 256; if p.loop ~= 0 and p.loopAt then q = p.loopAt end
          elseif c == 0xFC then p.mark = q
          elseif c == 0xFD then if p.mark then q = p.mark end
          elseif c == 0xFE or c == 0xFF then p.life = 1; p.ptr = nil; break
          else M.stats.unknown = M.stats.unknown + 1; p.life = 1; p.ptr = nil; break end
        end
        if wait > 0 then p.wait = wait; break end
      end
      if p.ptr then p.ptr = q end
    end
  end
  -- life, then the motion (0x80172324)
  p.life = p.life - 1
  if p.life <= 0 then return false end
  if p.tor then M.tornado(p) -- round 37: 0x801723C4 (no gravity / friction on this path)
  else do
    if band(p.kind, 1) then p.vy = p.vy - p.grav end
    if band(p.kind, 2) then p.vx, p.vy, p.vz = p.vx * p.fric, p.vy * p.fric, p.vz * p.fric end
    p.x, p.y, p.z = p.x + p.vx, p.y + p.vy, p.z + p.vz
  end end
  return true
end

-- ---- the tornado (round 37, start.dol) --------------------------------------------------------------------
-- 0x8017424C shape 2 starts a particle with its orbit in the velocity / gravity / friction slots: the angle
-- (+0x2C: 2 pi x random, or a step when the generator's angle < 0), the scale (+0x30: random, or 1 when the
-- radius < 0), the height (+0x34: 0), two tilts (+0x38 / +0x3C) from the generator's z axis u (b = atan2(u.y,
-- u.z), a = atan2(u.x, u.y sin b + u.z cos b); the axis here = the generator's velocity, as Sys:emit turns the
-- other shapes), and kind bit 4; the generator's +0x54 = its speed. 0x801723C4 each frame: height += speed,
-- angle += the descriptor's +0x0C (the generator's +0x38), r = (height x tan |angle| + |radius|) x scale, then
-- the position = the generator's + the orbit point (r cos t, r sin t, height) turned by the two tilts.
-- RECONSTRUCTED: the angle step for a negative generator angle (the golden step Sys:emit uses).
function M.tornadoStart(g, sp, rand)
  local d = g.d
  local th
  if d.angle < 0 then g.step = g.step + 1; th = 2 * pi * ((g.step * 0.618034) % 1) else th = 2 * pi * rand() end
  local scale = d.radius < 0 and 1 or rand()
  local ux, uy, uz = 0, 0, 1
  if sp > 1.19e-7 then ux, uy, uz = g.vx / sp, g.vy / sp, g.vz / sp end
  local b = (math.abs(uz) < 1e-6) and (uy >= 0 and pi / 2 or -pi / 2) or atan2(uy, uz)
  local den = uy * sin(b) + uz * cos(b)
  local a = (math.abs(den) < 1e-6) and (ux >= 0 and pi / 2 or -pi / 2) or atan2(ux, den)
  return { th = th, scale = scale, h = 0, a = a, b = b, speed = sp, spin = d.grav or 0 }
end

function M.tornado(p)
  local t, g, d = p.tor, p.gen, p.d
  t.h = t.h + t.speed
  t.th = t.th + t.spin
  local r = (t.h * math.tan(math.abs(d.angle or 0)) + math.abs(d.radius or 0)) * t.scale
  local X, Y, h = r * cos(t.th), r * sin(t.th), t.h
  local sa, ca, sb, cb = sin(t.a), cos(t.a), sin(t.b), cos(t.b)
  local gx, gy, gz = g and g.x or 0, g and g.y or 0, g and g.z or 0
  if M.TOR24 then
    -- xd40b24: the two tilts turn the orbit's axis (local z, the height) ONTO u: b about x (z toward y), then a in the
    -- plane of x and that axis (toward x) - h -> (sin a, cos a sin b, cos a cos b) = u. The old composition sent h to
    -- (sin b, sin a cos b, cos a cos b): right for u = z or x, but for u = +y (wzx_redup_status x533 #4, v 0,0.1,0) the
    -- ring stood VERTICAL, face-on, and rose sideways (port s23f m1_156: a big upright fire ring over SALAMENCE);
    -- Dolphin auS D178..186: a FLAT fire ring round the feet. XD24TOR=0: before. (Colosseum and XD share this code.)
    local q = h * ca - X * sa
    p.x = gx + X * ca + h * sa
    p.y = gy + Y * cb + q * sb
    p.z = gz - Y * sb + q * cb
    return
  end
  p.x = gx + X * cb + h * sb
  p.y = gy + Y * ca - X * sa * sb + h * sa * cb
  p.z = gz - X * ca * sb - Y * sa + h * ca * cb
end
M.TOR24 = not (os.getenv and os.getenv("XD24TOR") == "0") -- xd40b24
M.ANG24 = not (os.getenv and os.getenv("XD24ANG") == "0") -- xd40b24

-- ---- a generator's frame (0x8017424C) -----------------------------------------------------------------
function Sys:emit(g)
  local d, r = g.d, self.rand
  local sp = sqrt(g.vx * g.vx + g.vy * g.vy + g.vz * g.vz)
  local t = g.type
  local x, y, z, vx, vy, vz = 0, 0, 0, g.vx, g.vy, g.vz
  if t == 0 or t == 3 or t == 4 or t == 6 or t == 7 then
    local rr
    if d.radius < 0 then rr = 1 else rr = r(); if t == 3 or t == 4 then rr = sqrt(rr) end end
    local s = rr * math.abs(d.radius)
    local phi
    if d.angle < 0 then g.step = g.step + 1; phi = g.minA + (g.maxA - g.minA) * ((g.step * 0.618034) % 1) else phi = g.minA + (g.maxA - g.minA) * r() end
    local th
    if t == 6 or t == 7 then
      local u = r()
      local k = t == 6 and (1 - u) or 1
      x, y, z = s * cos(phi) * k, s * sin(phi) * k, u * (g.height or 0)
      th = (t == 6 and (pi / 2 - atan2(g.height or 0, s)) or pi / 2) + (d.angle < 0 and -d.angle or d.angle) * (d.angle < 0 and -1 or 1)
      -- xd40b24 (ANG24): the tilt is |angle| - a negative angle is the golden-step FLAG (phi above; the tornado's
      -- tan |angle|, shapes 0/3/4's |angle|). With the sign kept, wzx_redup_status x533 #1 (u -y, angle -1.31) fell
      -- BELOW the floor while #2 (angle 1.40) rose, and wzx_reddown_status x532 (u +y, -1.57 / 1.57) split the same
      -- way; with |angle| every streak of the stat-UP bank rises and every one of the stat-DOWN bank falls. Dolphin
      -- auS D176..191: the redup streaks all rise from the ring at the feet, none below. RECONSTRUCTED (0x8017424C's
      -- shape 6 / 7 tilt not traced). XD24ANG=0: before. (Colosseum and XD share this code.)
      if M.ANG24 then th = (t == 6 and (pi / 2 - atan2(g.height or 0, s)) or pi / 2) + math.abs(d.angle) end
    else
      x, y, z = s * cos(phi), s * sin(phi), 0
      th = rr * math.abs(d.angle)
    end
    local k = (t == 3) and rr or 1
    -- the shape is round the generator's z axis; the descriptor's velocity sets the speed
    vx, vy, vz = sp * k * sin(th) * cos(phi), sp * k * sin(th) * sin(phi), sp * k * cos(th)
    -- turn the shape's z axis onto the velocity's direction (0x8017424C: the velocity-aligned rotation)
    if sp > 1.19e-7 then
      local ux, uy, uz = g.vx / sp, g.vy / sp, g.vz / sp
      local function turn(ax, ay, az)
        -- a frame whose z is u
        local bx, by, bz = 0, 1, 0
        if math.abs(uy) > 0.99 then bx, by, bz = 1, 0, 0 end
        local ex, ey, ez = by * uz - bz * uy, bz * ux - bx * uz, bx * uy - by * ux
        local el = sqrt(ex * ex + ey * ey + ez * ez); ex, ey, ez = ex / el, ey / el, ez / el
        local fx, fy, fz = uy * ez - uz * ey, uz * ex - ux * ez, ux * ey - uy * ex
        return ex * ax + fx * ay + ux * az, ey * ax + fy * ay + uy * az, ez * ax + fz * ay + uz * az
      end
      x, y, z = turn(x, y, z)
      vx, vy, vz = turn(vx, vy, vz)
    end
  elseif t == 1 then
    local u = r()
    x, y, z = u * d.p1, u * d.p2, u * d.p3
  elseif t == 5 then
    x, y, z = (r() - 0.5) * d.p1, (r() - 0.5) * d.p2, (r() - 0.5) * d.p3
    vx, vy, vz = 0, 0, sp
  elseif t == 8 then
    local lat = (pi / 2) * sqrt(r())
    if r() < 0.5 then lat = pi - lat end
    local lon = 2 * pi * r()
    local rad = d.radius < 0 and -d.radius or d.radius * sqrt(r())
    local dx, dy, dz = sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon)
    x, y, z = rad * dx, rad * dy, rad * dz
    vx, vy, vz = dx * sp, dy * sp, dz * sp
  elseif t == 2 then
    x, y, z = 0, 0, 0
    self._tor = M.tornadoStart(g, sp, r) -- round 37: 0x8017424C's shape 2
  end
  self:particle(d, d.prog, g.x + x, g.y + y, g.z + z, vx, vy, vz, g, t == 2 and 4 or 0)
end

-- one frame (60 per second): generators emit, particles run
function Sys:update()
  self.frame = self.frame + 1
  local keepG = {}
  for _, g in ipairs(self.gens) do
    if g.random < 0 then g.count = g.count + (-g.random) else g.count = g.count + g.random * self.rand() end
    local n = 0
    while g.count >= 1 and n < 64 do g.count = g.count - 1; n = n + 1; self:emit(g) end
    local alive = true
    if g.genLife ~= 0 then
      g.genLife = g.genLife - 1
      if g.genLife <= 0 then
        if g.numChild ~= 0 then g.random, g.genLife = 0, 1 else alive = false end
      end
    end
    if alive then keepG[#keepG + 1] = g end
  end
  self.gens = keepG
  local keep = {}
  for _, p in ipairs(self.particles) do
    if self:interpret(p) then keep[#keep + 1] = p elseif p.gen then p.gen.numChild = p.gen.numChild - 1 end
  end
  self.particles = keep
end

function Sys:done() return #self.gens == 0 and #self.particles == 0 end

-- the colour a particle shows now (0..1)
function M.colour(p)
  local c = lerpCol(p.col, p.colT, p.colN, p.colR)
  return c[1] / 255, c[2] / 255, c[3] / 255, c[4] / 255
end

return M
