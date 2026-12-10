-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 109 (r102 102.7): THE SWORD'S CLINK SPARK AT LINK.
--
-- Spark108 drew the repulse spark for the projectiles (Sprite_PlaceRepulse-
-- Spark: at the sprite). The sword's own clink (Link_PlaceWeaponTink, GBA
-- 0x080C43DC, traced with the r109 kit py109) starts the same spark at the
-- sword's tip:
--
--   * ONLY WHEN NONE RUNS: the timer +0x15F0 (`ldr r0, =0x15F0`) must be 0;
--     then timer = 5 (`movs r0, #5` 0x080C43EA);
--   * WHERE: x = link_x_lo (+0x16C4) + player_oam_x_offset (+0x16F7,
--     `adds r3, #0x33`), y = link_y_lo (+0x16C0, `movs r0, #0xb6; lsls #5`) +
--     player_oam_y_offset (+0x16F6) -- the offsets the sword's pose wrote
--     (0x0809D3BA / 0x0809D3C6: kSwordOamYOffs / XOffs [playerOamOffs[facing
--     / 2 * 40 + yt] + rt], combat.swordOamY / X in the port); the floor
--     (+0xDA4) = Link's (+0xA10);
--   * the sound 0x71 (`movs r0, #0x71` 0x080C4426).
--
-- Its callers (bl to 0x080C43DC): Guard_ParrySwordAttacks (0x080C3A98: after
-- Link's recoil, set_when_damaging_enemies = 0x90) and the two tink paths of
-- Sprite_CheckDamageFromLink (0x080C54A2, 0x080C55A8) -- in the port
-- Guard.parry and Actors:tinkLink. getting_out (0x080C555C / 0x080C4BD4)
-- pushes Link back (speed 4, set_when_damaging_enemies 16) only while that
-- timer is 0, but tinks (0x080C55A4) on every call: a new spark (and 0x71)
-- whenever the last one ended. The 0 -> 16 frame's 0x71 is already Sfx.lua's
-- "tink"; the others are played here.
--
-- Every number is read at import ({} -> no clink spark, as before).
-- OURS: the spark's clock / drawing is Spark108's (the GBA does not reset
-- the delay +0x15F3 here; Spark108 starts it at 1).

local bit = require("bit")
local band = bit.band

local M = { NAME = "clink109" }

M.CODE = {
  fn = 0x080C43DC,
  timerLit = { 0x080C43E0, 0x15F0 },    -- ldr r0, =0x15F0
  start = 0x080C43EA,                   -- movs r0, #5
  xLit = { 0x080C43EE, 0x16C4 },        -- ldr r3, =0x16C4 (link_x_lo)
  xAdd = { 0x080C43F2, 0x33 },          -- adds r3, #0x33 (+0x16F7 player_oam_x_offset)
  yHi = { 0x080C4402, 0xB6 },           -- movs r0, #0xb6 (lsls #5: +0x16C0 link_y_lo)
  yLit = { 0x080C4408, 0x16F6 },        -- ldr r3, =0x16F6 (player_oam_y_offset)
  sfx = 0x080C4426,                     -- movs r0, #0x71
  callers = { 0x080C3A98, 0x080C54A2, 0x080C55A8 },
  oamY = { 0x0809D3BA, 0x16F6 }, oamX = { 0x0809D3C6, 0x16F7 },   -- the sword pose writes them
}

local function off(a) return a - 0x08000000 end
local function ldrLit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function imm(rom, a, hi)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= hi then return nil end
  return band(h, 0xFF)
end
-- the target of a Thumb bl pair at a
local function blTarget(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local o = band(h1, 0x7FF) * 4096 + band(h2, 0x7FF) * 2
  if o >= 0x400000 then o = o - 0x800000 end
  return a + 4 + o
end
M.blTarget = blTarget

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = {}
  local ok = ldrLit(rom, C.timerLit[1]) == C.timerLit[2] and ldrLit(rom, C.xLit[1]) == C.xLit[2]
             and imm(rom, C.xAdd[1], 0x3000) == C.xAdd[2] and imm(rom, C.yHi[1], 0x2000) == C.yHi[2]
             and ldrLit(rom, C.yLit[1]) == C.yLit[2]
             and ldrLit(rom, C.oamY[1]) == C.oamY[2] and ldrLit(rom, C.oamX[1]) == C.oamX[2]
  for _, a in ipairs(C.callers) do ok = ok and blTarget(rom, a) == C.fn end
  t.start = imm(rom, C.start, 0x2000)
  t.sfx = imm(rom, C.sfx, 0x2000)
  ok = ok and t.start and t.start > 0 and t.sfx and true or false
  check(ok, "clink109: Link_PlaceWeaponTink's start, spot, sound and callers")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.start and t
end
M.T = T

-- the sword's tip this frame: Link's spot + player_oam_x/y_offset of the pose drawn
function M.spot(game)
  local lk = game.link
  local cb = game.data and game.data.roomIdx and game.data.roomIdx.combat
  local offs = game.data and game.data.t and game.data.t.playerOamOffs
  local ox, oy = 0, 0
  if cb and cb.swordOamY and offs then
    local yt, rt = 0x27, 0
    if game.linkPose then yt, rt = game:linkPose() end
    local i = (offs[math.floor((lk.facing or 0) / 2) * 40 + (yt or 0x27) + 1] or 0) + (rt or 0)
    ox, oy = cb.swordOamX[i + 1] or 0, cb.swordOamY[i + 1] or 0
  end
  return lk.x + ox, lk.y + oy
end

-- Link_PlaceWeaponTink: true when the spark started
function M.place(game, x, y, sound)
  local t = T(game)
  if not t or M.disabled then return false end
  local S = require("src.zelda.alttp.Spark108")
  if not S.T(game) then return false end
  local s = game.spark108
  if s and s.timer > 0 then return false end
  game.spark108 = { timer = t.start, delay = 1, x = x, y = y }
  game.clinks109 = (game.clinks109 or 0) + 1
  if sound then
    local Sfx = require("src.zelda.alttp.Sfx")
    if Sfx.start then pcall(Sfx.start, game, t.sfx, "clink109") end
  end
  return true
end

function M.install(G)
  if G.clink109Installed then return end
  G.clink109Installed = true
  local A = require("src.zelda.alttp.Actors")
  local tk0 = A.tinkLink
  function A:tinkLink(a)
    local game = self.game
    local sw0 = game and (game.swde or 0)
    local x, y
    if game and T(game) then x, y = M.spot(game) end
    local r = tk0(self, a)
    -- getting_out (0x080C555C / 0x080C4BD4): the recoil only while set_when_damaging_enemies is 0, the
    -- tink (0x080C55A4) every time; the 0 -> 16 frame's 0x71 is Sfx.lua's "tink", the others are played here
    if x then M.place(game, x, y, not (sw0 == 0 and (game.swde or 0) == 16)) end
    return r
  end
  local Gd = require("src.zelda.alttp.Guard")
  local pa0 = Gd.parry
  function Gd.parry(actors, a, ...)
    local game = actors and actors.game
    local x, y
    if game and T(game) then x, y = M.spot(game) end
    local r = pa0(actors, a, ...)
    if r and x then M.place(game, x, y, true) end
    return r
  end
end

return M
