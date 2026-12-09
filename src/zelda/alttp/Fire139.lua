-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 139: A SPAT FIREBALL'S SOUND (Sprite_SpawnFireball).
--
-- Sprite_SpawnFireball (0x080E89E4) allocates sprite 0x55 (`movs r0, #0x55`
-- 0x080E89EA, the allocator `bl` 0x080E89F0, `blt` past everything on a full
-- table 0x080E89F8) and then, before it places the fireball, starts a sound
-- with the spitter's pan: `movs r1, #n` 0x080E89FC, `bl` 0x080CF140 (the
-- sprite pan wrapper, id in r1, into the player 0x0812A324). Its six callers
-- (every Thumb `bl` to it in the ROM, scratch scan): the Debirando
-- (0x080D6DEC), the Zora's attack (0x080E8768, the state with the surfacing
-- graphics' table), the Medusa statue (0x080F53C6, every 0x80 frames on
-- Link's level), the catfish's second gift (0x080F79B2, not ported --
-- Catfish79), Blind's spit (0x08101660) and the fireball junction
-- (0x0810B70E, at delay 0x18). Played (r139, Lake Hylia with the Fire
-- Shield): the Zora's fireballs came in silence -- the port's spawn sites
-- (OwEnemies27's Zora, DesertPalace's Debirando, Traps27's Medusa / junction,
-- ThievesTown's Blind) count their fireballs (game.zoraFireballs /
-- .fireballs / .blindFireballs) but start no sound. Now each new count in a
-- frame starts the import's id once (Sfx.start, ev "fire139").
-- OURS: the sound starts after the frame's sprites (the cartridge: inside
-- the spitter's own routine); no pan (Sfx has none yet).

local M = { NAME = "fire139" }

M.SITES = {
  spawn = 0x080E89E4, typeMovs = 0x080E89EA, alloc = 0x080E89F0, fullBlt = 0x080E89F8,
  sfxMovs = 0x080E89FC, sfxCall = 0x080E89FE, pan = 0x080CF140,
  callers = { 0x080D6DEC, 0x080E8768, 0x080F53C6, 0x080F79B2, 0x08101660, 0x0810B70E },
}
M.COUNTERS = { "zoraFireballs", "fireballs", "blindFireballs" }

local F = require("src.zelda.alttp.Fairy123")
local imm8, blTarget = F.imm8, F.blTarget
local MOVS = 0x2000

function M.extract(rom, R, check)
  if not (rom and rom.data and rom.u16 and rom.u32) then return {} end
  local S = M.SITES
  local bit = require("bit")
  local ok = imm8(rom, S.typeMovs, 0xFF00, MOVS) == 0x55
    and blTarget(rom, S.alloc) ~= nil
    and bit.band(rom:u16(S.fullBlt - 0x08000000), 0xFF00) == 0xDB00   -- blt
    and blTarget(rom, S.sfxCall) == S.pan
  local id = imm8(rom, S.sfxMovs, 0xFF00, 0x2100)                       -- movs r1, #n
  ok = ok and id ~= nil
  local n = 0
  for _, a in ipairs(S.callers) do if blTarget(rom, a) == S.spawn then n = n + 1 end end
  ok = ok and n == #S.callers
  if check then check(ok, "fire139: Sprite_SpawnFireball's sound and its callers") end
  if not ok then return {} end
  return { ok = true, sfx = id, callers = n }
end

local function tab(game) return game and game.data and game.data.t and game.data.t.fire139 end
M.tab = tab

function M.count(game)
  local n = 0
  for _, k in ipairs(M.COUNTERS) do n = n + (game[k] or 0) end
  return n
end

-- the sounds for the fireballs spawned between two counts
function M.after(game, before)
  local t = tab(game)
  if M.disabled or not (t and t.ok and t.sfx) then return 0 end
  local d = M.count(game) - before
  if d <= 0 then return 0 end
  local Sfx = require("src.zelda.alttp.Sfx")
  for _ = 1, d do pcall(Sfx.start, game, t.sfx, "fire139") end
  game.fire139Sounds = (game.fire139Sounds or 0) + d
  return d
end

function M.install(G)
  if G.fire139Installed then return end
  G.fire139Installed = true
  local up0 = G.update
  G.update = function(self, ...)
    local before = M.count(self)
    local r = up0(self, ...)
    M.after(self, before)
    return r
  end
end

return M
