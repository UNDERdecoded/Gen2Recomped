-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 17: XD'S PARTICLE BANKS (GSparticle version 3.2).
-- FROM CODE (start.dol, USA): the bank loader 0x8012D5B4 takes two formats - 'GPT1' version 0x43
-- (Colosseum's, still used by XD's .pkx and the opening's GPT1 files) and the NEW one, magic 0x01F056DA
-- with version word 0x00030002, parsed by 0x80130C38. XD's 1,792 wzx particle records all carry the new one.
-- As read on the disc (layout observed, the parser 0x80130C38 not traced):
--   +0x00 magic, +0x04 version, +0x08 u16 the generator count, +0x0A u16 the texture count,
--   +0x10 the texture rows (12 bytes: u8 index, u8 -, u16 -, u32 -, u32 the texture's offset in the bank),
--   then the generator rows (16 bytes: u32 id (u16 index + u16), u32 -, u32 offset, u32 -),
--   each texture in the game's texture header (Fx4Import.texHeader: u16 w, u16 h, +5 image count,
--   +8 the format CODE, +0x28.. image offsets from the header).
-- NOT PORTED: the generators (their emitters' structs: counts, lives, speeds, colours ...). The battle side
-- draws each started generator with a STAND-IN (RECONSTRUCTED): a burst of the bank's own pictures at the
-- record's place (the record's role / joint, as SeqPlayer1 places Ps35 systems), additive, fading over the
-- record's length; generator g shows texture (g mod count).

local M = {}
M.MAGIC, M.VERSION = 0x01F056DA, 0x00030002
M.TEX_ROW, M.GEN_ROW = 12, 16
M.stats = { started = 0, particles = 0 }

local byte, floor = string.byte, math.floor
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

function M.isBank(s) return type(s) == "string" and u32(s, 0) == M.MAGIC end

-- the bank's header counts (pure)
function M.head(s)
  if not M.isBank(s) then return nil end
  return { version = u32(s, 4), gens = u16(s, 8), texs = u16(s, 0x0A) }
end

-- the texture table -> Fx1's groups: { { w, h, fmt (GX), images = { offset... } } } (pure)
function M.textures(s)
  local h = M.head(s)
  if not h or h.texs > 64 then return nil end
  local F4 = require("src.colosseum.battle.fx.Fx4Import")
  local out = {}
  for t = 0, h.texs - 1 do
    local off = u32(s, 0x10 + t * M.TEX_ROW + 8)
    local th = off and off + 0x2C <= #s and F4.texHeader(s, off)
    if th and th.fmt then
      local n = byte(s, off + 6) or 1
      n = (n >= 1 and n <= 32) and n or 1
      local imgs = {}
      for i = 0, n - 1 do
        local io = u32(s, off + 0x28 + 4 * i)
        if io and io > 0 and off + io < #s then imgs[#imgs + 1] = off + io end
      end
      if #imgs == 0 then imgs[1] = off + th.image end
      out[#out + 1] = { w = th.w, h = th.h, fmt = th.fmt, images = imgs }
    else
      out[#out + 1] = { w = 0, h = 0, images = {} }
    end
  end
  return out
end

-- ---- the stand-in system (Ps35's interface: generator, update, done, particles) ------------------------
local Sys = {}
Sys.__index = Sys
M.COUNT, M.LIFE, M.SPREAD, M.SIZE, M.RISE = 7, 36, 5, 9, 0.12

function M.new(groups, r, len)
  return setmetatable({ particles = {}, groups = groups or {}, life = math.max(M.LIFE, len or 0), t = 0, seed = (r and r.id or 1) * 7919 }, Sys)
end

function Sys:rand()
  self.seed = (self.seed * 1103515245 + 12345) % 2147483648
  return self.seed / 2147483648
end

function Sys:generator(gen)
  local n = #self.groups
  if n == 0 then return false end
  local tex = (gen or 0) % n
  local g = self.groups[tex + 1]
  local function frames(x) return x and (x.frames or x.images) end -- SeqPlayer1's groupsOf: { frames = keys }
  if not (frames(g) and #frames(g) > 0) then
    for k = 1, n do if #(frames(self.groups[k]) or {}) > 0 then tex = k - 1; g = self.groups[k]; break end end
  end
  if not (frames(g) and #frames(g) > 0) then return false end
  for i = 1, M.COUNT do
    local a = self:rand() * math.pi * 2
    local rr = self:rand() * M.SPREAD
    local p = { x = math.cos(a) * rr, y = (self:rand() - 0.3) * M.SPREAD, z = math.sin(a) * rr, size = M.SIZE * (0.6 + self:rand() * 0.8),
      tex = tex, pose = 0, rot = self:rand() * math.pi * 2, spin = (self:rand() - 0.5) * 0.08,
      vx = math.cos(a) * 0.05, vy = M.RISE * self:rand(), vz = math.sin(a) * 0.05,
      age = -floor(i * 1.5), life = floor(self.life * (0.7 + self:rand() * 0.3)), col = { 255, 255, 255, 0 }, colT = { 255, 255, 255, 0 },
      colN = 0, colR = 0, kind = 0x400 + 0x400000, texOn = true, frames = #frames(g) }
    self.particles[#self.particles + 1] = p
  end
  M.stats.started = M.stats.started + 1
  M.stats.particles = M.stats.particles + M.COUNT
  return true
end

function Sys:update()
  self.t = self.t + 1
  local keep = {}
  for _, p in ipairs(self.particles) do
    p.age = p.age + 1
    if p.age < p.life then
      if p.age >= 0 then
        p.x, p.y, p.z, p.rot = p.x + p.vx, p.y + p.vy, p.z + p.vz, p.rot + p.spin
        local k = p.age / math.max(1, p.life)
        local a = k < 0.15 and k / 0.15 or (k > 0.6 and (1 - k) / 0.4 or 1)
        p.col[4] = floor(255 * math.max(0, math.min(1, a)))
        p.colT = p.col
        if p.frames > 1 then p.pose = floor(k * p.frames) % p.frames end
      end
      keep[#keep + 1] = p
    end
  end
  self.particles = keep
end

function Sys:done() return #self.particles == 0 and self.t > 0 end

return M
