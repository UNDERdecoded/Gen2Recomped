-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 120: THE CHIME WHEN A TOOL OPENS AN OUTDOOR SECRET, AND ITS ORDER.
--
-- Overworld_RevealSecret on the GBA (0x0813386C; Link's block 0x03002230):
-- the area's secret list (+0x9C6 the area, the list pointer table at the
-- literal of 0x08133890) is searched for the tile's position; a found value
-- above 0x7F (`cmp r4, #0x7f` 0x081338C4: the holes / stairs) plays the
-- secret chime (`movs r0, #id` 0x08133940 -> 0x0812A324) unless
--   * it is 0x84 (`cmp r4, #0x84` 0x081338DC: the pile's stairs, no chime --
--     the pile plays its own, Pile106), or
--   * it is not 0x82 (`cmp r4, #0x82` 0x081338E0: always chimes) and the
--     area's event byte (the literal of 0x081338EA) has the bit of
--     `movs r0, #mask` (0x081338F0), or the area is `cmp r2, #area`
--     (0x081338F8: the pyramid) without follower `cmp r0, #f` (0x08133902:
--     the super bomb) -- there the cartridge does not open it either.
-- Its callers are the tool routines (the sword / shovel 0x0808C57C, the
-- lift 0x0808CDA8, the rocks, the pile, the hammer, the bomb / dash
-- smashes). The hammer plays its own sound first (0x0808C440), then calls
-- RevealSecret (0x0808C456), then the debris / drop; the cut / lift / dig
-- routines play none before it (their sound is the debris').
--
-- The port's owTileChange (Escape.lua) revealed the secret but played no
-- chime at all. Here it is played when the tile change finds a secret of
-- that rule, in the cartridge's order: for the hammer (Tiles119.smash) the
-- chime is held (M.defer) until the hammer's own sound is out (M.flush).
-- The immediates / literal are read at import (data.t.secret120); the peg
-- (Tools.PEG: the hammer's peg branch calls no RevealSecret) is left out.

local bit = require("bit")
local band, bor = bit.band, bit.bor

local M = { NAME = "secret120" }

M.SITES = {
  top = 0x081338C4,     -- cmp r4, #0x7f
  quiet = 0x081338DC,   -- cmp r4, #0x84
  always = 0x081338E0,  -- cmp r4, #0x82
  evLit = 0x081338EA,   -- ldr r1, =event bytes
  mask = 0x081338F0,    -- movs r0, #mask
  area = 0x081338F8,    -- cmp r2, #area
  follower = 0x08133902, -- cmp r0, #f
  sound = 0x08133940,   -- movs r0, #id
  call = 0x08133944,    -- bl the sound player
  player = 0x0812A324,
}

local function off(a) return a - 0x08000000 end
local function imm8(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end
local function lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function blTarget(rom, a)
  local h, l = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h, 0xF800) ~= 0xF000 or band(l, 0xF800) ~= 0xF800 then return nil end
  local hi = band(h, 0x7FF)
  if hi >= 0x400 then hi = hi - 0x800 end
  return a + 4 + hi * 4096 + band(l, 0x7FF) * 2
end
M.imm8, M.lit, M.blTarget = imm8, lit, blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {
    top = imm8(rom, S.top, 0x2C00), quiet = imm8(rom, S.quiet, 0x2C00), always = imm8(rom, S.always, 0x2C00),
    mask = imm8(rom, S.mask, 0x2000), area = imm8(rom, S.area, 0x2A00), follower = imm8(rom, S.follower, 0x2800),
    sound = imm8(rom, S.sound, 0x2000),
  }
  local ev = lit(rom, S.evLit)
  local ok = t.top and t.quiet and t.always and t.mask and t.area and t.follower and t.sound
             and ev and ev >= 0x02000000 and ev < 0x02040000 and blTarget(rom, S.call) == S.player
             and t.quiet > t.top and t.always > t.top
  if not ok then check(false, "secret120: Overworld_RevealSecret's chime rule") return {} end
  check(true, "secret120: Overworld_RevealSecret's chime rule")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game) return game.data and game.data.t and game.data.t.secret120 end
M.T = T

-- the secret's value at the 16 x 16 tile of world (x, y), or nil
function M.secretAt(game, x, y)
  local O = require("src.zelda.alttp.Overworld")
  if not (game.ow and game.link and game.data and game.data.roomIdx) then return nil end
  local tx, ty = math.floor(x / 16) * 16, math.floor(y / 16) * 16
  local screen = O.screenAt(game.link.world, tx, ty)
  if not screen then return nil end
  local area = game.ow:area(screen)
  if not area then return nil end
  local pos = math.floor((ty - area.y) / 16) * 128 + math.floor((tx - area.x) / 16) * 2
  local list = game.data.roomIdx.owSecrets and game.data.roomIdx.owSecrets[area.parent + 1]
  for _, sc in ipairs(list or {}) do
    if sc.pos == pos then return sc.type, area.parent end
  end
  return nil, area.parent
end

-- the follower the pyramid's rule asks for (the super bomb: the port keeps it as game.superBomb)
local function follower(game)
  if game.superBomb then return "superBomb" end
  return game.progress and game.progress.follower
end

-- does a found secret of value v in area a chime? (Overworld_RevealSecret)
function M.chimes(t, v, a, events, fol)
  if not (t and v) or v <= t.top then return false end
  if v == t.quiet then return false end
  if v == t.always then return true end
  if band(events or 0, t.mask) ~= 0 then return false end
  if a ~= t.area then return true end
  return fol == t.follower or fol == "superBomb"
end

local function play(game, id)
  game.secretChimes120 = (game.secretChimes120 or 0) + 1
  pcall(require("src.zelda.alttp.Sfx").start, game, id, "secret120")
end

-- hold the next chime (the hammer: its own sound goes first)
function M.defer(game) game.chimeHold120 = game.chimeHold120 or {} end
function M.flush(game)
  local q = game.chimeHold120
  game.chimeHold120 = nil
  for _, id in ipairs(q or {}) do play(game, id) end
end

function M.install(G)
  if G.secret120Installed then return end
  G.secret120Installed = true
  local change0 = G.owTileChange
  if not change0 then return end
  function G:owTileChange(x, y, fromTo, ...)
    local t = T(self)
    local v, a
    if t and not M.disabled and not self.interior and fromTo ~= require("src.zelda.alttp.Tools").PEG then
      v, a = M.secretAt(self, x, y)
    end
    local r = change0(self, x, y, fromTo, ...)
    if r and v then
      local ev = self.progress and self.progress.owEvents
      if M.chimes(t, v, a, ev and ev[tostring(a)], follower(self)) then
        self.lastChime120 = { value = v, area = a, frame = self.frame }
        if self.chimeHold120 then
          local q = self.chimeHold120
          q[#q + 1] = t.sound
        else
          play(self, t.sound)
        end
      end
    end
    return r
  end
end

return M
