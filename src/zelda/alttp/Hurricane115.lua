-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 115: THE HURRICANE SPIN (the GBA-only technique the riddle carver
-- teaches; his reward sets the byte 0x020023F0 = 1, here progress.riddleFlag,
-- Sprites31).
--
--   The charge (Player_Sword_SpinAttackJerks_HoldDown's tail, 0x0809D2A4):
--     with the byte == 1 (the literal at 0x0809D2A4, `cmp r0, #1`
--     0x0809D2A8) the counter +0x1739 goes on past the SNES's 0x40: while
--     <= 0x5F (`cmp r3, #0x5f` 0x0809D2B6) it counts (and sounds 0x19 at
--     0x30 as always, 0x0809D324 / 0x0809D328); at 0x60 (`cmp r3, #0x60`
--     0x0809D2BA) the charge sound again (`movs r0, #0x19` 0x0809D2BE) and
--     0x61, where it stays; every 8 frames (`movs r0, #7` 0x0809D2D0) the
--     charge sparkle (ancilla 0x3C) is restarted. Without the byte it stops
--     at 0x40 (`cmp r1, #0x3f` 0x0809D312), as the port's 64.
--   The release (0x0809D0EC): above 0x2F (`cmp r0, #0x2f` 0x0809D10C) the
--     spin; above 0x5F (`cmp r0, #0x5f` 0x0809D110) also +0x17A8 = 0x80
--     (`movs r3, #0x80` 0x0809D0F6, literal 0x17A8 at 0x0809D114).
--   LinkState_SpinAttack (GBA 0x0809CB6C..): its step is the high byte of
--     +0x17A6 (the low byte state_for_spin_attack), the delay +0x16EB.
--     Each frame: with +0x17A8 & 0x80 and the sword button NEWLY pressed
--     (+0x547 & 0x80: filtered B, the input routine's +0x540 = new keys & 2)
--     during steps 3..11 ((step << 8) - 0x201 <= 0x9FE: literals -0x201 /
--     0x09FE0000 at 0x0809CC84 / 0x0809CC8A): +0x17A8 |= 0x40 (0x0809CC90). At step 12 (0xC00,
--     0x0809CCD8) the spin ends -- unless +0x17A8 & 0x40 (0x0809CD14) and
--     LinkCheckMagicCost(9) (`movs r0, #9` 0x0809CD1C) pays: then
--     button_b_frames 0x90 (0x0809CD2C), +0x17A6 = 0x300 (step 3, picture
--     0; 0x0809CD34), Link's state 3 again, +0x17A8 = (| 1) ^ 0x40
--     (0x0809CD44 / 0x0809CD48), sound 5 (`movs r0, #5` 0x0809CD4E) and the
--     spin sparkle ancilla 0x2B (0x080C19B4). Else +0x17A8 = 0.
--   LinkCheckMagicCost(9) (0x080A3B64): kLinkItem_MagicCosts[kIdx[9] +
--     consumption] (literals 0x08169113 / 0x081690F5 at 0x080A3B6E /
--     0x080A3B84; the GBA's index 9 points past the SNES table: its three
--     bytes are read at import); not enough: sound 0x40 (0x080A3BCC) and,
--     for index 9 (`cmp r0, #9` 0x080A3BD6), no message.
--   +0x17A8 & 1 (the repeats, 0x0809CB84 / 0x0809C6DC / 0x0809C7EC): Link
--     moves while he spins: link_direction = the held d-pad (+0x545 & 0x0F);
--     at step 3 with no velocity the facing's push (kTab 0x0816803C, literal
--     at 0x0809C726: up / down on Y, left / right on X); with no direction
--     held he keeps his velocity's direction; the speed is kSpeedMod[0x1A +
--     diagonal] (`adds r0, #0x1a` 0x0809C8DA, the table's literal at
--     0x0809C962).
--
-- OURS: the charge / spin sparkles (ancillae 0x3C / 0x2B) are not drawn
-- (the port draws neither for the plain spin attack); the walk during the
-- repeats is the port's walk (Doors.move indoors, Link.update outdoors) at
-- speed setting 0x1A with the facing kept; ice / sand speed changes
-- (+0x1712 / +0x1716) are left out; the repeat's own frame (picture 0) is
-- the GBA's.

local bit = require("bit")
local band, bor, bxor = bit.band, bit.bor, bit.bxor

local M = { NAME = "hurricane115" }

-- (address, opcode high byte) -> the 8-bit immediate
M.IMM = {
  flagOn = { 0x0809D2A8, 0x2800 }, cap = { 0x0809D2B6, 0x2B00 }, top = { 0x0809D2BA, 0x2B00 },
  sfx = { 0x0809D2BE, 0x2000 }, spark = { 0x0809D2D0, 0x2000 }, plainCap = { 0x0809D312, 0x2900 },
  charged = { 0x0809D324, 0x2800 }, spinAt = { 0x0809D10C, 0x2800 }, hurAt = { 0x0809D110, 0x2800 },
  hurFlag = { 0x0809D0F6, 0x2300 }, contBit = { 0x0809CC90, 0x2000 }, contTest = { 0x0809CD14, 0x2000 },
  magicIdx = { 0x0809CD1C, 0x2000 }, bFrames = { 0x0809CD2C, 0x2000 }, restart = { 0x0809CD34, 0x2000 },
  state = { 0x0809CD3E, 0x2000 }, moveBit = { 0x0809CD44, 0x2000 }, toggle = { 0x0809CD48, 0x2100 },
  repSfx = { 0x0809CD4E, 0x2000 }, endStep = { 0x0809CCD8, 0x2000 }, speed = { 0x0809C8DA, 0x3000 },
  noMagicSfx = { 0x080A3BCC, 0x2000 }, noMsg = { 0x080A3BD6, 0x2800 },
}
M.LIT = {
  flag = 0x0809D2A4, var = 0x0809D114, keys = 0x0809CC6A, lo = 0x0809CC84, span = 0x0809CC8A,
  push = 0x0809C726, speedTab = 0x0809C962, costIdx = 0x080A3B6E, costs = 0x080A3B84,
}

local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not rom then return {} end
  local A113 = require("src.zelda.alttp.Ambient113")
  local imm8, lit = A113.imm8, A113.lit
  local v, L, ok = {}, {}, true
  for k, s in pairs(M.IMM) do v[k] = imm8(rom, s[1], s[2]); if v[k] == nil then ok = false end end
  for k, a in pairs(M.LIT) do L[k] = lit(rom, a); if not L[k] then ok = false end end
  -- the two shifted immediates (0xC0 << 4 = step 12, 0xC0 << 2 = step 3)
  ok = ok and rom:u16(off(M.IMM.endStep[1] + 2)) == 0x0100 and rom:u16(off(M.IMM.restart[1] + 2)) == 0x0080
  ok = ok and L.var == 0x17A8 and L.keys == 0x547 and band(L.flag, 0xFFFFFF00) == 0x02002300
       and band(L.push, 0xFF000000) == 0x08000000 and band(L.speedTab, 0xFF000000) == 0x08000000
       and band(L.costIdx, 0xFF000000) == 0x08000000 and band(L.costs, 0xFF000000) == 0x08000000
  if not ok then check(false, "hurricane115: the charge / release / spin repeat / magic / walk (immediates / literals)") return {} end
  local lo = L.lo >= 0x80000000 and L.lo - 0x100000000 or L.lo
  -- (step << 8) - 0x201 <= 0x9FE as a u16: steps 3..11
  local first = math.ceil(-lo / 0x100)
  local last = math.floor((L.span / 0x10000 - lo) / 0x100)
  local t = {
    flagOn = v.flagOn, cap = v.cap, top = v.top, sfx = v.sfx, spark = v.spark + 1, plainCap = v.plainCap + 1,
    charged = v.charged, spinAt = v.spinAt, hurAt = v.hurAt, hur = v.hurFlag, cont = v.contBit,
    magicIdx = v.magicIdx, bFrames = v.bFrames, restart = v.restart * 4 / 0x100, endStep = v.endStep * 16 / 0x100,
    moveBit = v.moveBit, toggle = v.toggle, repSfx = v.repSfx, speed = v.speed,
    noMagicSfx = v.noMagicSfx, noMsg = v.noMsg,
    first = first, last = last,
    push = { rom:u8(off(L.push)), rom:u8(off(L.push) + 1), rom:u8(off(L.push) + 2), rom:u8(off(L.push) + 3) },
    vel = { rom:u8(off(L.speedTab) + v.speed), rom:u8(off(L.speedTab) + v.speed + 1) },
    cost = {},
  }
  for i = 1, 4 do if t.push[i] >= 128 then t.push[i] = t.push[i] - 256 end end
  local ci = rom:u8(off(L.costIdx) + t.magicIdx)
  for c = 0, 2 do t.cost[c + 1] = rom:u8(off(L.costs) + ci + c) end
  ok = t.cont == t.toggle and t.hur == 0x80 and t.top == t.cap + 1 and t.charged < t.cap and t.plainCap == 0x40
       and t.first == 3 and t.last == 11 and t.restart == 3 and t.endStep == 12 and t.noMsg == t.magicIdx
       and t.vel[1] > 0 and t.vel[2] > 0 and t.push[1] == -t.push[2]
  check(ok, "hurricane115: the numbers agree (flag, steps 2..11, restart 3, end 12, speeds)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.cap and t
end
M.T = T

local function inv(game) return require("src.zelda.alttp.Menu").inventory(game) end
local function sfx(game, id) if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, "hurricane115") end end

function M.learned(game, t)
  local p = game.progress or {}
  return p.riddleFlag == true or p.riddleFlag == t.flagOn
end

-- LinkCheckMagicCost(9): the GBA's own three bytes for index 9
function M.magic(game, t)
  local cons = inv(game)[0x5B] or 0
  local cost = t.cost[math.min(2, math.max(0, cons)) + 1] or 0
  local a = game.stats and game.stats.magic or 0
  if a ~= 0 and a - cost >= 0 then
    game.stats.magic = a - cost
    return true
  end
  sfx(game, t.noMagicSfx)
  return false
end

local DIRBIT = { [0] = 8, [2] = 4, [4] = 2, [6] = 1 }   -- facing -> link_direction bit

-- before the sword's frame
function M.pre(game, t, inp)
  local s = game.swing
  local h = game.hur115
  local st = { s = s, held = s and s.held, spin = s and s.spin, step = s and s.step, delay = s and s.delay,
               charge = s and s.charge, flag = h and h.flag or 0 }
  if h and s and s.spin and band(h.flag, t.hur) ~= 0 and inp and inp.b
     and (s.step or 0) >= t.first and (s.step or 0) <= t.last then
    h.flag = bor(h.flag, t.cont)
    h.presses = (h.presses or 0) + 1
  end
  return st
end

-- after the sword's frame: the longer charge, the hurricane's start, the repeats.
-- Returns true when Link walks on this frame (the repeats).
function M.post(game, t, inp, st)
  local s = game.swing
  local lk = game.link
  local learned = M.learned(game, t)
  -- the charge past 0x40
  if learned and s and s == st.s and s.held and st.held and s.step == 9 and (game.swde or 0) == 0
     and game.swordHeld == 9 and (st.charge or 0) >= t.plainCap and s.charge == st.charge then
    if s.charge <= t.cap then s.charge = s.charge + 1
    elseif s.charge == t.top then sfx(game, t.sfx); s.charge = s.charge + 1 end
    game.hurCharge115 = s.charge
  end
  -- the release
  if s and s == st.s and st.held and s.spin and (s.step or 0) == 0 then
    if learned and (st.charge or 0) > t.hurAt then
      game.hur115 = { flag = t.hur, facing = lk.facing, spins = 1 }
      game.hurricanes115 = (game.hurricanes115 or 0) + 1
    else
      game.hur115 = nil
    end
  end
  local h = game.hur115
  if not h then return false end
  -- the spin's end
  if st.spin and not game.swing then
    local natural = (st.step or 0) >= 11 and (st.delay or 0) <= 0
    if natural and band(h.flag, t.cont) ~= 0 and M.magic(game, t) then
      local sw = st.s
      sw.step, sw.delay, sw.gfx, sw.spin, sw.held = t.restart, 0, 0, true, nil
      game.swing = sw
      game.swordHeld = t.bFrames
      h.flag = bxor(bor(h.flag, t.moveBit), t.toggle)
      h.spins = (h.spins or 1) + 1
      sfx(game, t.repSfx)
      game.hurricaneRepeats115 = (game.hurricaneRepeats115 or 0) + 1
    else
      game.hur115 = nil
      game.hurEnds115 = (game.hurEnds115 or 0) + 1
      return false
    end
  elseif not (game.swing and game.swing.spin) then
    game.hur115 = nil
    return false
  end
  -- the walk (the repeats: bit 0 set before this frame)
  return band(st.flag or 0, t.moveBit) ~= 0 and game.swing ~= nil and game.swing.spin == true
end

-- the repeats' walk: the held d-pad, else the velocity's direction (the facing's push at first)
function M.steer(game, t, inp)
  local h = game.hur115
  local lk = game.link
  local joy = (inp.up and 8 or 0) + (inp.down and 4 or 0) + (inp.left and 2 or 0) + (inp.right and 1 or 0)
  if not h.vdir then h.vdir = DIRBIT[h.facing or lk.facing] or 4 end
  local dir = joy ~= 0 and joy or h.vdir
  h.vdir = dir
  inp.up, inp.down, inp.left, inp.right = band(dir, 8) ~= 0, band(dir, 4) ~= 0, band(dir, 2) ~= 0, band(dir, 1) ~= 0
  inp.a, inp.b, inp.y = false, false, false
  local sm = game.data.t and game.data.t.speedMod
  if sm and sm[t.speed + 2] == nil then sm[t.speed + 1], sm[t.speed + 2] = t.vel[1], t.vel[2] end
  h.speed0 = h.speed0 or lk.speedSetting or 0
  lk.speedSetting = t.speed
  h.walked = game.frame
  game.hurWalks115 = (game.hurWalks115 or 0) + 1
end

-- after the frame: the facing kept, the walking speed back
function M.after(game)
  local h = game.hur115
  local lk = game.link
  if h and h.walked == game.frame then
    if h.facing then lk.facing = h.facing end
  end
  if (not h or h.walked ~= game.frame) and lk and lk.speedSetting == (T(game) or {}).speed then
    lk.speedSetting = 0
  end
end

function M.install(G)
  if G.hurricane115Installed then return end
  G.hurricane115Installed = true
  -- indoors (Escape's room frame: the sword, then the rest of the room frame walks)
  local er0 = G.escapeRoomFrame
  function G:escapeRoomFrame(inp, ...)
    local t = T(self)
    if not t or M.disabled or not inp then return er0(self, inp, ...) end
    local st = M.pre(self, t, inp)
    local r = er0(self, inp, ...)
    local ok, walk = pcall(M.post, self, t, inp, st)
    if ok and walk and r then
      M.steer(self, t, inp)
      return false
    end
    return r
  end
  -- outdoors (OwSword's frame: false lets the overworld walk run with this frame's input)
  local OS = require("src.zelda.alttp.OwSword")
  local of0 = OS.frame
  function OS.frame(game, ...)
    local t = T(game)
    local inp = game.owInp
    if not t or M.disabled or not inp then return of0(game, ...) end
    local st = M.pre(game, t, inp)
    local r = of0(game, ...)
    local ok, walk = pcall(M.post, game, t, inp, st)
    if ok and walk and r == true then
      M.steer(game, t, inp)
      return false
    end
    -- the spin may have ended this frame and come back (a repeat): the sword's frame
    if r == nil and game.swing and game.swing.spin then return true end
    return r
  end
  local up0 = G.update
  function G:update(dt, ...)
    local r = up0(self, dt, ...)
    pcall(M.after, self)
    return r
  end
end

return M
