-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 102: THE TROOPERS AND ARCHERS (sprites 0x44-0x4A) AND THEIR ARROWS
-- AND JAVELINS (sprite 0x1B), ported from the GBA (zelda3 names as a guide).
--
-- Before this the round-6 stand-in (Actors.soldier: patrol, turn at a wall,
-- chase at 1 px a frame) ran all of them indoors, they were not loaded
-- outdoors at all, and nothing shot or threw. Traced on the GBA (sprite
-- routine table, its literal at 0x080C3412; the prep table 0x0817451C):
--
--   0x44 (0x080E2BB8 -> 0x080E28F8, Sprite_44_BluesainBolt) and 0x45
--     (0x080E2C2C, Sprite_45_HogSpearMan): the chase theme (0x080E2A2C:
--     sprite_G counts to 16, at 15 sound 0x51, and in area 0x18 with the
--     story byte 2 music 0x16), the parry (0x080C3964), the recoil, the move
--     unless the wall bits are set, the tile test, the touch; every 16th
--     frame by slot D = head = the direction to Link, the speed towards Link
--     (the 4-byte table 0x08176E14 [slot & 3]: the SNES's 18) and along a wall
--     (the towards tables 0x08176900 / 0x08176904 by IsRightOfLink or
--     IsBelowLink + 2). 0x44's graphics are kFlailTrooperGfx (0x08176E78)
--     [(subtype2 >> 1 & 7) | D << 3]; 0x45's are Guard_TickAndUpdateBody
--     (0x080E1E70: subtype2 counts twice a frame, kSoldier_Gfx2).
--   0x46 (0x080E3CF0, the archer) / 0x48 (0x080E4260, the javelin trooper):
--     SoldierThrowing_Common (0x080E3538; the wrapper shows D / graphics from
--     kSoldier_DirectionLockSettings 0x08176908 and kSoldier_Gfx 0x0817690C /
--     the javelin's 0x08177368 while aux1 runs). A touch (or the alert flag)
--     below state 3 -> state 3, 0x20 frames; sprite_F >= 4 -> state 4, 0x3C
--     frames. States (the jump table 0x0817714C): 0 rest (delay (rng & 0x7F)
--     + 0x50, D = rng & 3, the 12-frame glance when it turns by 90 degrees),
--     1 walk (probes, kSoldier_Xvel / Yvel 0x08176910 / 0x08176914, a wall
--     turns it, kSoldier_Gfx2 0x08176918 (+16 for 0x48), 0xA0 frames -> 2),
--     2 look (probes, kSoldier_HeadDirs 0x08176938, 0x20 -> 0), 3 noticed
--     (faces Link; -> 4, 0x3C), 4 agitated (every 8th frame by slot towards
--     Link + kSolderThrowing_Xd / Yd (0x08177168.. lo / hi) at 0x18; within 6
--     px, a wall in the way (kSolderThrowing_DirFlags 0x08177164) or the timer
--     -> 5, 0x18), 5 attack (anim clock kSoldier_Tab1 0x08177188, graphics
--     kJavelinTrooper_Tab2 0x0817710C (+0x20 for 0x48), at 0x0C
--     Guard_LaunchProjectile, then 2 with 0xA0).
--   Guard_LaunchProjectile (0x080E3A94): sprite 0x1B, sound 0x63, at x / y +
--     the lo / hi tables 0x0817718C.. by D (+4 above 0x47), speeds
--     0x081771AC / 0x081771B4, flags4 0x081771BC [i & 3], z 0, A = type >
--     0x47 (the javelin), without a shield flags5 &= 0xDF.
--   0x47 (0x080E411C) / 0x49 (0x080E4438), the bush guards
--     (Sprite_BushGuard_Main 0x080E4160, its jump table 0x081772F0): hidden
--     (no touch, nothing hits it) until the timer, 1 rising (0x40 frames:
--     the sword reaches it; at 0x20 the bush flies apart -- sprite 0xEC, state
--     6, C 2; graphics 0x08177300 [delay >> 2]), 2 the throw (0x30 frames,
--     faces Link, at 0x10 the projectile; kJavelinTrooper_Tab2 + 0x20 for
--     0x49), 3 sinking (0x30, graphics 0x08177320) -> 0 (0x40). They do not
--     recoil (no Sprite_ReturnIfRecoiling).
--   0x4A (0x080E4C04) with C 0, the bomb trooper (0x080E4838): faces Link,
--     rests 0x20, throws for 0x70 frames: at 0x20 BombGuard_CreateBomb
--     (0x080E4914: sprite 0x4A C 1 at x / y + 0x0817736C.. lo / hi, speed 16
--     towards Link, z speed 0x0817737C [(|dx| | |dy|) >> 4], flags3 & 0xEE |
--     0x18, OAM flags 8, aux1 0xFF, health 0xFF (the SNES 0), sound 0x0B).
--   0x1B (0x080E4FFC, the arrow / javelin): in flight it hurts Link on his
--     level (Sprite_CheckDamageToLink_same_layer: the shield blocks it,
--     Shield84), a wall makes an arrow stick (A 2, 0x30 frames, sound 0x1C;
--     above 0x1F it wobbles every other frame by 0x08177428 / 0x08177430)
--     and breaks a javelin (0x080C4F18: sound 0x71, the tink, then
--     Sprite_ScheduleForBreakage: state 6, 0x1F frames). In state 6 (blocked
--     or broken) it bounces back: speeds inverted and halved
--     (Sprite_ApplyRicochet 0x080C50E4), z speed 0x18, delay 0xFF, z speed -2
--     a frame, D spins by 0x08177424 [delay >> 3 & 3]; gone when z < 0.
--     EnemyArrow_Draw (0x080E51B0): X / Y 0x08177438 / 0x08177448 [D * 2 +
--     i], char / flags 0x08177458 / 0x08177478 [+ A * 8].
--   Drawing: Guard_AnimateHead (0x080E2720), Guard_AnimateBody (0x080E22D0,
--     the archers' skips and 0x46's hidden 0x40 piece), Guard_AnimateWeapon,
--     SpriteDraw_GuardHead (0x080E33BC, y - 9), SpriteDraw_BNCBody
--     (0x080E3024), SpriteDraw_GuardSpear (0x080E2A88), the bow
--     (0x080E3BF0: graphics - 14 or kArcherSoldier_Tab1 [D], priority 0x20),
--     ArcherSoldier_Draw's slot offsets, BushSoldierCommon_Draw (0x080E4018),
--     BushJavelinSoldier_Draw (0x080E4354: the bush picture 8 px lower),
--     the bomb trooper's arm (0x080E4A74, char 0xCE), the shadow
--     (kSoldier_DrawShadow 0x08176A54 [D], 10 for the bomb trooper).
--   SpritePrep_TrooperAndArcherSoldier (0x080E25A8, 0x44-0x49): two frames
--     of the routine at the spawn.
-- Every table address is read at import from the routines' literal pools,
-- every immediate is checked against its instruction, the sprite routine
-- table's entries and the state jump tables are checked; the import is
-- refused (no data.t.troop102: the stand-in stays) on any mismatch.
-- Fall101's pit rule stands: 0x44-0x49 keep flags5 0x80 (knocked over a
-- pit, they never fall).
--
-- OURS: the alert flag (sprite_alert_flag, set by an ancilla's wall or
-- sprite hit, a tink, the screen shake; Sprite_Main counts it down) is
-- raised from the port's counters (Link's arrows on walls / sprites, the
-- sword's clink, the tinks); the probe's slot limit counts the room's list;
-- the bush's flying leaves are G:spawnDebris(2); the blocked / broken
-- projectile's poof overlay (SpriteDeath_DrawPoof) is not drawn; indoors
-- the bomb trooper throws nothing (no 0x4A in any room's list).

local bit = require("bit")
local band, bor, bxor, rshift, lshift = bit.band, bit.bor, bit.bxor, bit.rshift, bit.lshift

local M = { NAME = "troop102" }

M.TYPES = { [0x44] = true, [0x45] = true, [0x46] = true, [0x47] = true, [0x48] = true, [0x49] = true, [0x4A] = true }
M.ARROW = 0x1B

M.ROUTINES = { [0x1B] = 0x080E4FFC, [0x44] = 0x080E2BB8, [0x45] = 0x080E2C2C, [0x46] = 0x080E3CF0,
               [0x47] = 0x080E411C, [0x48] = 0x080E4260, [0x49] = 0x080E4438, [0x4A] = 0x080E4C04 }
M.STATES = { 0x080E35FC, 0x080E3674, 0x080E37B4, 0x080E3DFC, 0x080E3828, 0x080E39D4 }
M.BUSH = { 0x080E41B0, 0x080E3E78, 0x080E3F60, 0x080E41E8 }
-- the calls checked (bl at -> target)
M.CALLS = {
  { 0x080E2BBE, 0x080E28F8 },   -- 0x44 -> its body
  { 0x080E3DDC, 0x080E3538 },   -- 0x46 -> SoldierThrowing_Common
  { 0x080E42A4, 0x080E3538 },   -- 0x48 -> SoldierThrowing_Common
  { 0x080E3A2A, 0x080E3A94 },   -- state 5 -> Guard_LaunchProjectile
  { 0x080E3F9E, 0x080E3A94 },   -- bush state 2 -> Guard_LaunchProjectile
  { 0x080E48AA, 0x080E4914 },   -- bomb trooper -> BombGuard_CreateBomb
  { 0x080E5132, 0x080C4F18 },   -- the javelin on a wall
  { 0x080C4F2A, 0x080C6E3C },   -- -> Sprite_ScheduleForBreakage
  { 0x080E507E, 0x080C2C4C },   -- the ricochet's Sprite_MoveZ
  { 0x080E503A, 0x080C50E4 },   -- Sprite_ApplyRicochet
}
-- the literal loads (ldr rX, [pc, #]) whose words are the tables
M.LITS = {
  routines = 0x080C3412,
  spd44 = 0x080E2964, flailGfx = 0x080E29E6, towX = 0x080E29BC, towY = 0x080E29CA,
  stJump = 0x080E35C0, xvel = 0x080E36B8, yvel = 0x080E36CE, gfx2 = 0x080E377E, headDirs = 0x080E37E2,
  dirFlags = 0x080E3836, xdLo = 0x080E38A4, xdHi = 0x080E38AE, ydLo = 0x080E38D8, ydHi = 0x080E38E2,
  tab1 = 0x080E39E6, jtab2 = 0x080E3A56,
  pXlo = 0x080E3AD8, pXhi = 0x080E3AE2, pYlo = 0x080E3AF0, pYhi = 0x080E3AFA,
  pXv = 0x080E3B32, pYv = 0x080E3B40, pF4 = 0x080E3B58, shieldRam = 0x080E3B80,
  aTab1 = 0x080E3C18, aX = 0x080E3C58, aY = 0x080E3C68, aChar = 0x080E3C78, aFlags = 0x080E3C7E,
  awOff = 0x080E3D66, ahOff = 0x080E3D42, abOff = 0x080E3D58,
  dirLock = 0x080E3DC0, soldGfx = 0x080E3DC8, jGfx = 0x080E4290,
  bushGfx = 0x080E3EA6, bushJump = 0x080E417E, bushGfx2 = 0x080E420C,
  bcFlags = 0x080E406C, bcY = 0x080E409E, bcChar = 0x080E40B0,
  spX = 0x080E2AD2, spY = 0x080E2ADC, spChar = 0x080E2AF0, spFlags = 0x080E2B2E,
  bnOffs = 0x080E304A, bnNum = 0x080E3056, bnX = 0x080E3080, bnY = 0x080E3094,
  bnChar = 0x080E30A2, bnFlags = 0x080E30A8, bnBig = 0x080E30C0,
  ghChar = 0x080E33EA, ghFlags = 0x080E33F8,
  d1yd = 0x080E274C, d1char = 0x080E2766, d1flags = 0x080E2774, shadow = 0x080E269C, d2oam = 0x080E2892,
  d2big = 0x080E2318, d2char = 0x080E2334, d2yd = 0x080E234C, d2flags = 0x080E23AC, d2xd = 0x080E23EA,
  d3oam = 0x080E2492, d3yd = 0x080E24AA, d3xd = 0x080E24BC, d3char = 0x080E24DA, d3flags = 0x080E2528,
  bombX = 0x080E493A, bombXhi = 0x080E4944, bombY = 0x080E4952, bombYhi = 0x080E495C, bombZv = 0x080E49D6,
  armX = 0x080E4A9E, armY = 0x080E4AB2,
  arDirs = 0x080E5066, arXv = 0x080E516A, arYv = 0x080E5178,
  arX = 0x080E5230, arY = 0x080E5244, arChar = 0x080E5252, arFlags = 0x080E5258,
}
-- immediates: address, expected halfword (the value is the low byte)
M.IMMS = {
  boltMask = { 0x080E2946, 0x210F }, themeMax = { 0x080E2A3C, 0x2810 }, themeAt = { 0x080E2A48, 0x280F },
  themeSfx = { 0x080E2A4E, 0x2151 }, themeProg = { 0x080E2A5A, 0x2802 }, themeArea = { 0x080E2A66, 0x2818 },
  themeMusic = { 0x080E2A6E, 0x2016 },
  stAlertMax = { 0x080E3582, 0x2802 }, stAlert = { 0x080E3586, 0x2003 }, stAlertDelay = { 0x080E3590, 0x2120 },
  stF = { 0x080E359E, 0x2803 }, st4 = { 0x080E3E4C, 0x2204 }, st4Delay = { 0x080E3E56, 0x223C },
  s0Mask = { 0x080E3626, 0x217F }, s0Add = { 0x080E362A, 0x3150 }, glance = { 0x080E3654, 0x210C },
  glance2 = { 0x080E26D4, 0x210C }, s1Look = { 0x080E3716, 0x2102 }, s1Delay = { 0x080E371A, 0x20A0 },
  s1Jav = { 0x080E376E, 0x2848 }, s2Delay = { 0x080E3810, 0x2020 },
  s4Mask = { 0x080E3866, 0x2107 }, s4Jav = { 0x080E388A, 0x2848 }, s4Speed = { 0x080E38FC, 0x2118 },
  s4Near = { 0x080E3926, 0x3006 }, s4NearMax = { 0x080E392C, 0x280B }, s4Delay = { 0x080E396E, 0x2018 },
  s5Hold = { 0x080E3A18, 0x2827 }, s5Fire = { 0x080E3A24, 0x280C }, s5Jav = { 0x080E3A44, 0x2848 },
  s5Look = { 0x080E2662, 0x2102 }, s5LookDelay = { 0x080E266C, 0x20A0 },
  pType = { 0x080E3A9E, 0x201B }, pSfx = { 0x080E3AAE, 0x2163 }, pJav = { 0x080E3AC8, 0x2847 },
  pF5 = { 0x080E3B90, 0x21DF },
  awMax = { 0x080E3C14, 0x290D }, awPrio = { 0x080E3C84, 0x2420 }, gbMax = { 0x080E4138, 0x280D },
  bj2 = { 0x080E444C, 0x2802 },
  b0Delay = { 0x080E41D0, 0x2040 }, b1Leaves = { 0x080E3E96, 0x2820 }, b1Delay = { 0x080E3ED0, 0x2030 },
  fType = { 0x080E3F04, 0x20EC }, fState = { 0x080E3F20, 0x2106 }, fDelay = { 0x080E3F2A, 0x2120 },
  fFlags2 = { 0x080E3F36, 0x3003 }, fC = { 0x080E3F40, 0x2002 },
  b2Hold = { 0x080E3F8E, 0x2827 }, b2Fire = { 0x080E3F98, 0x2810 }, b2Jav = { 0x080E3FBE, 0x2849 },
  b2Delay = { 0x080E4004, 0x2030 }, b3Delay = { 0x080E4230, 0x2040 },
  aState = { 0x080E5028, 0x2809 }, aZv = { 0x080E5044, 0x2118 }, aDelay = { 0x080E504E, 0x21FF },
  aGrav = { 0x080E5090, 0x3802 }, aStick = { 0x080E510C, 0x2030 }, aStuckA = { 0x080E5110, 0x2002 },
  aSfx = { 0x080E5116, 0x211C }, aWobble = { 0x080E5142, 0x291F },
  jSfx = { 0x080C4F22, 0x2171 }, brkDelay = { 0x080C6E42, 0x211F }, brkState = { 0x080C6E62, 0x2206 },
  bgUp = { 0x080E489A, 0x284F }, bgThrow = { 0x080E48A4, 0x2820 }, bgRest = { 0x080E48EA, 0x2020 },
  bgDelay = { 0x080E4900, 0x2070 }, bgType = { 0x080E491C, 0x204A }, bgSpeed = { 0x080E4990, 0x2110 },
  bgSfx = { 0x080E4A1C, 0x210B }, bgAux = { 0x080E4A0A, 0x21FF }, bgChar = { 0x080E4AD0, 0x24CE },
}

local function off(a) return a - 0x08000000 end

-- the word an `ldr rX, [pc, #imm]` at `a` loads, or nil
function M.lit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(band(off(a) + 4, bit.bnot(3)) + band(h, 0xFF) * 4)
end

-- the target of a Thumb `bl` pair at `a`, or nil
function M.bl(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local hi = band(h1, 0x7FF)
  if hi >= 0x400 then hi = hi - 0x800 end
  return a + 4 + hi * 4096 + band(h2, 0x7FF) * 2
end

local function u8s(rom, a, n, signed)
  local t = {}
  for i = 0, n - 1 do
    local v = rom:u8(off(a) + i)
    if signed and v >= 128 then v = v - 256 end
    t[i + 1] = v
  end
  return t
end
local function s16s(rom, a, n)
  local t = {}
  for i = 0, n - 1 do
    local v = rom:u16(off(a) + i * 2)
    t[i + 1] = v >= 0x8000 and v - 0x10000 or v
  end
  return t
end
-- a lo-byte table and a hi-byte table read as one signed 16-bit value
local function lohi(rom, lo, hi, n)
  local t = {}
  for i = 0, n - 1 do
    local v = rom:u8(off(lo) + i) + rom:u8(off(hi) + i) * 256
    t[i + 1] = v >= 0x8000 and v - 0x10000 or v
  end
  return t
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local ok = true
  local L = {}
  for k, a in pairs(M.LITS) do
    L[k] = M.lit(rom, a)
    if not L[k] or L[k] < 0x02000000 then ok = false end
  end
  local I = {}
  for k, e in pairs(M.IMMS) do
    local h = rom:u16(off(e[1]))
    if h ~= e[2] then ok = false end
    I[k] = band(h, 0xFF)
  end
  for _, c in ipairs(M.CALLS) do
    if M.bl(rom, c[1]) ~= c[2] then ok = false end
  end
  if ok then
    -- the sprite routine table's entries and the two state jump tables
    for t, a in pairs(M.ROUTINES) do
      if rom:u32(off(L.routines) + t * 4) ~= a + 1 then ok = false end
    end
    for i, a in ipairs(M.STATES) do if rom:u32(off(L.stJump) + (i - 1) * 4) ~= a + 1 then ok = false end end
    for i, a in ipairs(M.BUSH) do if rom:u32(off(L.bushJump) + (i - 1) * 4) ~= a + 1 then ok = false end end
  end
  if check then check(ok, "troop102: the trooper / archer / bush / bomb guard and arrow routines (literals, immediates, calls, jump tables)") end
  if not ok then return {} end
  local t = {
    spd44 = u8s(rom, L.spd44, 4), flailGfx = u8s(rom, L.flailGfx, 32),
    towX = u8s(rom, L.towX, 4, true), towY = u8s(rom, L.towY, 4, true),
    xvel = u8s(rom, L.xvel, 4, true), yvel = u8s(rom, L.yvel, 4, true),
    gfx2 = u8s(rom, L.gfx2, 32), headDirs = u8s(rom, L.headDirs, 32),
    dirFlags = u8s(rom, L.dirFlags, 4),
    xd = lohi(rom, L.xdLo, L.xdHi, 8), yd = lohi(rom, L.ydLo, L.ydHi, 8),
    tab1 = u8s(rom, L.tab1, 4), jtab2 = u8s(rom, L.jtab2, 64),
    pX = lohi(rom, L.pXlo, L.pXhi, 8), pY = lohi(rom, L.pYlo, L.pYhi, 8),
    pXv = u8s(rom, L.pXv, 8, true), pYv = u8s(rom, L.pYv, 8, true), pF4 = u8s(rom, L.pF4, 4),
    shieldRam = L.shieldRam,
    aTab1 = u8s(rom, L.aTab1, 4), aX = s16s(rom, L.aX, 48), aY = s16s(rom, L.aY, 48),
    aChar = u8s(rom, L.aChar, 48), aFlags = u8s(rom, L.aFlags, 48),
    awOff = u8s(rom, L.awOff, 4), ahOff = u8s(rom, L.ahOff, 4), abOff = u8s(rom, L.abOff, 4),
    dirLock = u8s(rom, L.dirLock, 4), soldGfx = u8s(rom, L.soldGfx, 4), jGfx = u8s(rom, L.jGfx, 4),
    bushGfx = u8s(rom, L.bushGfx, 32), bushGfx2 = u8s(rom, L.bushGfx2, 16),
    bcFlags = u8s(rom, L.bcFlags, 14), bcY = s16s(rom, L.bcY, 14), bcChar = u8s(rom, L.bcChar, 14),
    spX = s16s(rom, L.spX, 16), spY = s16s(rom, L.spY, 16), spChar = u8s(rom, L.spChar, 16), spFlags = u8s(rom, L.spFlags, 16),
    bnOffs = u8s(rom, L.bnOffs, 24), bnNum = u8s(rom, L.bnNum, 24, true),
    bnX = s16s(rom, L.bnX, 72), bnY = s16s(rom, L.bnY, 72), bnChar = u8s(rom, L.bnChar, 72),
    bnFlags = u8s(rom, L.bnFlags, 72), bnBig = u8s(rom, L.bnBig, 72),
    ghChar = u8s(rom, L.ghChar, 4), ghFlags = u8s(rom, L.ghFlags, 4),
    d1yd = s16s(rom, L.d1yd, 26), d1char = u8s(rom, L.d1char, 4), d1flags = u8s(rom, L.d1flags, 4),
    shadow = u8s(rom, L.shadow, 4), d2oam = u8s(rom, L.d2oam, 4),
    d2big = u8s(rom, L.d2big, 104), d2char = u8s(rom, L.d2char, 104), d2yd = s16s(rom, L.d2yd, 104),
    d2flags = u8s(rom, L.d2flags, 104), d2xd = s16s(rom, L.d2xd, 104),
    d3oam = u8s(rom, L.d3oam, 4), d3yd = s16s(rom, L.d3yd, 28), d3xd = s16s(rom, L.d3xd, 28),
    d3char = u8s(rom, L.d3char, 28), d3flags = u8s(rom, L.d3flags, 28),
    bombX = lohi(rom, L.bombX, L.bombXhi, 4), bombY = lohi(rom, L.bombY, L.bombYhi, 4), bombZv = u8s(rom, L.bombZv, 16),
    armX = s16s(rom, L.armX, 8), armY = s16s(rom, L.armY, 8),
    arDirs = u8s(rom, L.arDirs, 4), arXv = u8s(rom, L.arXv, 8, true), arYv = u8s(rom, L.arYv, 8, true),
    arX = s16s(rom, L.arX, 8), arY = s16s(rom, L.arY, 8), arChar = u8s(rom, L.arChar, 32), arFlags = u8s(rom, L.arFlags, 32),
  }
  for k, v in pairs(I) do t[k] = v end
  -- the `cmp #n` / `bhi` pairs are "above n": keep the values as read
  t.mask44 = I.boltMask
  local shape = t.pXv[1] == -t.pXv[2] and t.pYv[3] == -t.pYv[4] and t.arXv[3] == -t.arXv[7]
    and t.xvel[1] == -t.xvel[2] and t.yvel[3] == -t.yvel[4] and t.xd[1] == -t.xd[2]
    and t.dirLock[1] <= 3 and t.awOff[4] ~= t.awOff[1] and t.bnNum[1] >= 0 and t.bnNum[1] <= 2
    and t.towX[1] == -t.towX[2] and t.towY[3] == -t.towY[4] and t.shadow[1] > 0
  if check then check(shape, "troop102: the tables' shapes (mirrored speeds, slot offsets, body counts)") end
  if not shape then return {} end
  return t
end

-- ------------------------------------------------------------ run time

local function T(game)
  local t = game and game.data and game.data.t and game.data.t.troop102
  return t and t.jtab2 and t or nil
end
M.tabs = T
local function cbOf(game) return game and game.data and game.data.roomIdx and game.data.roomIdx.combat end
local function Fall() return require("src.zelda.alttp.Fall101") end
local function OEH() return require("src.zelda.alttp.OwEnemies").H end
local function rng(game) return require("src.zelda.alttp.Drops").rng(game:dropRng()) end
local function sfx(game, id) if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, "troop102") end end
local OUR = { [0] = 3, 2, 1, 0 }   -- sprite_D -> our directions (0 up, 1 down, 2 left, 3 right)
M.OUR = OUR

function M.ready(game)
  return T(game) ~= nil and Fall().ready(game) and Fall().tabs(game) ~= nil and cbOf(game).probeXvel ~= nil
end

local function moveXY(a)
  local px = a.x * 16 + (a.fx or 0) + (a.vx or 0)
  local py = a.y * 16 + (a.fy or 0) + (a.vy or 0)
  a.x, a.fx = math.floor(px / 16), px % 16
  a.y, a.fy = math.floor(py / 16), py % 16
end
local function moveZ(a)
  local pz = (a.z or 0) * 16 + (a.fz or 0) + (a.vz or 0)
  a.z, a.fz = math.floor(pz / 16), pz % 16
end
local function s8(v) v = band(v, 0xFF) return v >= 128 and v - 256 or v end

-- Sprite_ProjectSpeedTowardsLocation: x / y speeds and the low-byte distances
function M.projectTo(a, tx, ty, vel)
  if vel == 0 then return 0, 0, 0, 0 end
  local dx, dy = tx - a.x, ty - a.y
  local rB, bB = band(dx, 0xFF), band(dy, 0xFF)
  local r12, r13 = math.abs(s8(bB)), math.abs(s8(rB))
  local swapped = false
  if r13 < r12 then swapped = true; r12, r13 = r13, r12 end
  local xv, yv, t = vel, 0, 0
  for _ = 1, vel do
    t = band(t + r12, 0xFF)
    if t >= r13 then t = t - r13; yv = yv + 1 end
  end
  if swapped then xv, yv = yv, xv end
  return (dx < 0) and -xv or xv, (dy < 0) and -yv or yv, rB, bB
end

-- the alert flag (OURS: from the port's counters; Sprite_Main counts it down)
local function alertTick(game, actors)
  local w = game.alert102w or {}
  local raise = 0
  local function chg(k, v, n)
    v = v or 0
    if w[k] and v > w[k] then raise = math.max(raise, n) end
    w[k] = v
  end
  chg("aw", game.arrowWalls, 3)
  chg("ah", game.arrowHits, 3)
  chg("tk", actors and actors.tinks, 2)
  chg("pr", game.parries, 2)
  local last = game.sfxLog and game.sfxLog[#game.sfxLog]
  local key = last and ((last.frame or 0) .. ":" .. tostring(last.ev)) or ""
  if key ~= w.lastKey and last and last.ev == "clink" then raise = math.max(raise, 3) end
  w.lastKey = key
  game.alert102w = w
  local f = game.alert102 or 0
  if f > 0 then f = f - 1 end
  if raise > 0 then f = raise; game.alerts102 = (game.alerts102 or 0) + 1 end
  game.alert102 = f
end
M.alertTick = alertTick

-- the tile under a point for this sprite (Fall101.attr), solid by kSprite_SimplifiedTileAttr
local function probeSolid(actors, a, x, y)
  local b = Fall().attr(actors, a, x, y)
  if b == nil then return true, nil end
  if b == false then return false, nil end
  local c = cbOf(actors.game)
  return (c.sprSimple and (c.sprSimple[b + 1] or 0) or 0) >= 1, b
end

local function liveSprites(self)
  local n = 0
  for _, b in ipairs(self.list) do
    if not b.dead then n = n + 1 + #(b.probes or {}) end
  end
  return n
end

local function camOf(self)
  local game = self.game
  if self.room == -1 and game.cam then return game.cam.x, game.cam.y end
  local inside = self.inside
  if inside and inside.camera then return inside:camera(game.link.x, game.link.y, 240, 160) end
  return 0, 0
end

-- Sprite_Guard_SendOutProbe (0x080E2094) / Sprite_SpawnProbeAlways
local function sendProbe(self, a)
  if band((a.k or 0) + self.frame, 3) ~= 0 then return end
  local c = cbOf(self.game)
  local clock = a.anim or 0
  a.anim = band(clock + 1, 0xFF)
  local r15 = band(band(clock, 0x1F) + (c.probeStagger[a.D + 1] or 0), 0x3F)
  if liveSprites(self) >= 10 then return end
  a.probes = a.probes or {}
  a.probes[#a.probes + 1] = { x = a.x + 8, y = a.y + 4, vx = c.probeXvel[r15 + 1], vy = c.probeYvel[r15 + 1] }
  self.game.probes102 = (self.game.probes102 or 0) + 1
end

-- Probe (0x85C15D): 16 px a frame; gone on a solid cell (not 9), with the
-- cape, or off screen; within 16 px of Link on the sprite's level: state 3,
-- 16 frames
local function runProbes(self, a, lk)
  if not a.probes or #a.probes == 0 then return end
  local camx, camy = camOf(self)
  local keep = {}
  local lower = (self.inside and self.inside.lower) or false
  for _, p in ipairs(a.probes) do
    p.x, p.y = p.x + p.vx, p.y + p.vy
    local alive = true
    local solid, b = probeSolid(self, { lower = a.lower }, p.x, p.y)
    if (solid and b ~= 9) or self.game.cape then
      alive = false
    else
      local dx, dy = p.x - lk.x, p.y - lk.y
      if dx >= 0 and dx < 16 and dy >= 0 and dy < 16 and (a.lower or false) == lower then
        if a.ai ~= 3 then a.ai, a.delay, a.sub2 = 3, 16, 0 end
        a.seen = (a.seen or 0) + 1
        self.game.seen102 = (self.game.seen102 or 0) + 1
        alive = false
      elseif p.x - camx < 0 or p.x - camx >= 256 or p.y - camy < 0 or p.y - camy >= 256 then
        alive = false
      end
    end
    if alive then keep[#keep + 1] = p end
  end
  a.probes = keep
end

local function contact(self, a, lk, opts)
  return require("src.zelda.alttp.Dungeons26").contact(self, a, lk, opts)
end

-- Sprite_IsRightOfLink / Sprite_IsBelowLink (.a)
local function rightNeg(a, lk) return (lk.x - a.x) < 0 and 1 or 0 end
local function belowNeg(a, lk) return (lk.y + 8 + (a.z or 0) - a.y) < 0 and 1 or 0 end
local function faceLink(a, lk) return (OEH().faceLink(a, lk)) end

local function tile(self, a) return Fall().tileCollision(self, a) end

-- ------------------------------------------------------------ the sprites

-- BoltGuard_TriggerChaseTheme (0x080E2A2C)
local function chaseTheme(self, a, t)
  local game = self.game
  local G = a.G or 0
  if G ~= t.themeMax then
    a.G = G + 1
    if G == t.themeAt then
      sfx(game, t.themeSfx)
      if game:storyProgress() == t.themeProg and game.area and game.area.parent == t.themeArea and self.room == -1 then
        if game.music and game.music.playId then pcall(game.music.playId, game.music, t.themeMusic) end
        game.chaseTheme102 = (game.chaseTheme102 or 0) + 1
      end
    end
  end
end

-- 0x44 (Sprite_44_BluesainBolt) / 0x45 (Sprite_45_HogSpearMan)
local function bolt(self, a, lk, t)
  local game = self.game
  chaseTheme(self, a, t)
  if a.recoil and self:recoilStep(a) then return end
  if (a.wall or 0) == 0 then moveXY(a) end
  tile(self, a)
  contact(self, a, lk)
  if band(bxor(a.k or 0, self.frame), t.mask44) == 0 then
    local D = faceLink(a, lk)
    a.D, a.head = D, D
    local OE = require("src.zelda.alttp.OwEnemies")
    a.vx, a.vy = OE.project(a, lk, t.spd44[band(a.k or 0, 3) + 1])
    if (a.wall or 0) ~= 0 then
      local i
      if band(a.wall, 3) == 0 then i = rightNeg(a, lk) else i = belowNeg(a, lk) + 2 end
      a.vx, a.vy = t.towX[i + 1], t.towY[i + 1]
    end
  end
  if a.type == 0x44 then
    a.sub2 = band((a.sub2 or 0) + 1, 0xFF)
    a.gfx = t.flailGfx[bor(band(rshift(a.sub2, 1), 7), lshift(a.D, 3)) + 1]
  else
    a.sub2 = band((a.sub2 or 0) + 2, 0xFF)   -- subtype2++ and Guard_TickAndUpdateBody's ++
    a.gfx = t.gfx2[a.D * 4 + band(rshift(a.sub2, 3), 3) + 1]
  end
end

-- the walk's animation (0x080E3728, "agitated_jump_to")
local function walkGfx(a, t)
  a.sub2 = band((a.sub2 or 0) + 1, 0xFF)
  if band(a.sub2, 0xF) == 0 then
    a.A = (a.A or 0) + 1
    if a.A == 2 then a.A = 0 end
  end
  local d = a.D
  if a.type == t.s1Jav then d = d + 4 end
  a.gfx = t.gfx2[d * 4 + (a.A or 0) + 1]
end

-- Guard_LaunchProjectile (0x080E3A94)
function M.launch(self, a, t)
  local game = self.game
  local i = a.D
  if a.type > t.pJav then i = i + 4 end
  local x, y = a.x + t.pX[i + 1], a.y + t.pY[i + 1]
  local p = M.spawnArrow(self, x, y, a.lower, t.pXv[i + 1], t.pYv[i + 1], band(i, 3), (a.type > t.pJav) and 1 or 0)
  if not p then return nil end
  sfx(game, t.pSfx)
  p.f4 = t.pF4[band(i, 3) + 1]
  if p.A ~= 0 and (require("src.zelda.alttp.Gear").shieldType(game) or 0) == 0 then
    p.flags5_84 = band(require("src.zelda.alttp.Shield84").flags5(game, p), t.pF5)
  end
  game.shots102 = (game.shots102 or 0) + 1
  if p.A ~= 0 then game.javelins102 = (game.javelins102 or 0) + 1 else game.arrows102 = (game.arrows102 or 0) + 1 end
  return p
end

-- SoldierThrowing_Common (0x080E3538): the archer 0x46 and the javelin trooper 0x48
local function throwing(self, a, lk, t)
  local game = self.game
  local hit = contact(self, a, lk)
  if (hit or (game.alert102 or 0) ~= 0) and a.ai <= t.stAlertMax then
    a.ai, a.delay = t.stAlert, t.stAlertDelay
  end
  if (a.recoil or 0) > t.stF then a.ai, a.delay, a.sub2 = t.st4, t.st4Delay, 0 end
  if a.recoil and self:recoilStep(a) then return end
  if (a.wall or 0) == 0 then moveXY(a) end
  tile(self, a)
  local ai = a.ai
  if ai == 0 then
    a.vx, a.vy = 0, 0
    if a.delay == 0 then
      a.ai = 1
      a.delay = band(rng(game), t.s0Mask) + t.s0Add
      local old = a.D
      a.D = band(rng(game), 3)
      if a.D ~= old and band(bxor(a.D, old), 2) == 0 then a.aux1 = t.glance end
    end
  elseif ai == 1 then
    if a.delay == 0 then
      a.ai, a.delay = t.s1Look, t.s1Delay
      return
    end
    sendProbe(self, a)
    if band(a.wall or 0, 0xF) ~= 0 then
      a.D = bxor(a.D, 1)
      a.aux1 = t.glance2
    end
    a.vx, a.vy = t.xvel[a.D + 1], t.yvel[a.D + 1]
    a.head = a.D
    walkGfx(a, t)
  elseif ai == 2 then
    a.vx, a.vy = 0, 0
    sendProbe(self, a)
    if a.delay == 0 then
      a.delay, a.ai = t.s2Delay, 0
    elseif a.delay < 0x80 then
      a.head = t.headDirs[bor(lshift(a.D, 3), band(rshift(a.delay, 3), 7)) + 1]
    end
  elseif ai == 3 then
    a.vx, a.vy = 0, 0
    a.head = faceLink(a, lk)
    if a.delay == 0 then a.ai, a.delay, a.sub2 = t.st4, t.st4Delay, 0 end
  elseif ai == 4 then
    if band(a.wall or 0, t.dirFlags[a.D + 1]) ~= 0 or a.delay == 0 then
      a.ai, a.delay = 5, t.s4Delay
      return
    end
    if band(bxor(a.k or 0, self.frame), t.s4Mask) == 0 then
      local D = faceLink(a, lk)
      a.D, a.head = D, D
      local j = D
      if a.type == t.s4Jav then j = j + 4 end
      local vx, vy, xd, yd = M.projectTo(a, lk.x + t.xd[j + 1], lk.y + t.yd[j + 1], t.s4Speed)
      a.vx, a.vy = vx, vy
      if band(xd + t.s4Near, 0xFF) <= t.s4NearMax and band(yd + t.s4Near, 0xFF) <= t.s4NearMax then
        a.ai, a.delay = 5, t.s4Delay
        return
      end
    end
    a.sub2 = band((a.sub2 or 0) + 1, 0xFF)
    walkGfx(a, t)
  elseif ai == 5 then
    a.animClock = t.tab1[a.D + 1]
    a.vx, a.vy = 0, 0
    local j = a.delay
    if j == 0 then
      a.vx, a.vy = 0, 0
      a.ai, a.delay = t.s5Look, t.s5LookDelay
      return
    end
    a.sub2 = (j > t.s5Hold) and 0xFF or 0
    if j == t.s5Fire then M.launch(self, a, t) end
    local g = bor(rshift(j, 3), lshift(a.D, 3))
    if a.type == t.s5Jav then g = g + 0x20 end
    a.gfx = t.jtab2[band(g, 0xFF) + 1]
  end
end

-- Sprite_BushGuard_Main (0x080E4160): 0x47 / 0x49
local function bush(self, a, lk, t)
  local game = self.game
  local ai = a.ai
  a.untouchable = (ai == 0) or nil
  -- r109: sprite_ignore_projectile (+0x1172) = 1 each frame (0x080E417C), 0 in state 2 (0x080E3F70)
  a.ignoreProjectile = (ai ~= 2) or nil
  if ai == 0 then
    if a.delay == 0 then a.ai, a.delay = 1, t.b0Delay end
  elseif ai == 1 then
    if a.delay == 0 then
      a.ai, a.delay = 2, t.b1Delay
      local D = faceLink(a, lk)
      a.D, a.head = D, D
    else
      if a.delay == t.b1Leaves then
        -- BushGuard_SpawnFoliage: sprite 0xEC in state 6 with C 2 (the bush flies apart)
        if game.spawnDebris then game:spawnDebris(t.fC, a.x, a.y) end
        game.bushLeaves102 = (game.bushLeaves102 or 0) + 1
      end
      a.gfx = t.bushGfx[rshift(a.delay, 2) + 1] or 0
    end
  elseif ai == 2 then
    contact(self, a, lk)
    local j = a.delay
    if j == 0 then
      a.ai, a.delay = 3, t.b2Delay
      ai = 3
    else
      a.A = (j > t.b2Hold) and 0 or 0xFF
      if j == t.b2Fire then M.launch(self, a, t) end
      local g = bor(lshift(a.D, 3), rshift(j, 3))
      if a.type == t.b2Jav then g = g + 0x20 end
      a.gfx = t.jtab2[band(g, 0xFF) + 1]
    end
  end
  if ai == 3 then
    contact(self, a, lk)
    if a.delay == 0 then a.ai, a.delay = 0, t.b3Delay
    else a.gfx = t.bushGfx2[rshift(a.delay, 2) + 1] or 0 end
  end
end

-- BombGuard (0x080E4838): 0x4A with C 0
local function bombGuard(self, a, lk, t)
  local game = self.game
  contact(self, a, lk)
  local D = faceLink(a, lk)
  a.D, a.head = D, D
  if a.ai == 0 then
    if a.delay == 0 then a.ai, a.delay = 1, t.bgDelay end
  else
    local j = a.delay
    if j == 0 then a.ai, a.delay = 0, t.bgRest return end
    a.sub2 = (j > t.bgUp) and 1 or 0
    if j == t.bgThrow then M.createBomb(self, a, lk, t) end
    a.gfx = t.jtab2[bor(lshift(a.D, 3), rshift(j, 4)) + 0x20 + 1]
  end
end

-- BombGuard_CreateBomb (0x080E4914): outdoors through OwEnemies27's sprite bomb
function M.createBomb(self, a, lk, t)
  local game = self.game
  if self.room ~= -1 then return nil end
  local O27 = require("src.zelda.alttp.OwEnemies27")
  local d = a.D
  local x, y = a.x + t.bombX[d + 1], a.y + t.bombY[d + 1]
  local OE = require("src.zelda.alttp.OwEnemies")
  local vx, vy, rB, bB = OE.project({ x = x, y = y, z = 0 }, lk, t.bgSpeed)
  local ax, ay = math.abs(s8(rB)), math.abs(s8(bB))
  local zv = t.bombZv[rshift(bor(ax, ay), 4) + 1] or 0x40
  local b = O27.spawn(self, t.bgType, x, y, { vx0 = vx, vy0 = vy, vz0 = zv, z = 0, aux1 = t.bgAux, bombC = 1, C = 1, oam = 8 })
  if b then
    b.hp = t.bgAux
    sfx(game, t.bgSfx)
    game.bombs102 = (game.bombs102 or 0) + 1
  end
  return b
end

-- ------------------------------------------------------------ the arrow / javelin (0x1B)

function M.spawnArrow(self, x, y, lower, vx, vy, D, A)
  local game = self.game
  local k
  if self.room == -1 then
    k = OEH().alloc(self, M.ARROW)
    if not k then return nil end
  else
    k = #self.list + 1
  end
  local owT = game.data.t and game.data.t.owe
  local p = { type = M.ARROW, x = x, y = y, z = 0, fx = 0, fy = 0, fz = 0, lower = lower, t = 0, index = -1, dir = OUR[D],
              k = k, vx = vx, vy = vy, vz = 0, D = D, A = A, ai = 0, delay = 0, state6 = nil, st = 9, E = 0,
              arrow102 = true, guard = true, untouchable = true, noTouch = true, state = "fly", spawned = true,
              flags2 = owT and owT.flags2 and owT.flags2[M.ARROW + 1] or 0, subtype = 0, fresh102 = true }
  if self.room == -1 then p.owe, p.owGuard = true, true end
  self.list[#self.list + 1] = p
  return p
end

-- the arrow's hit box by its flags4 (Sprite_SetupHitBox)
local function arrowBox(game, p)
  local c = cbOf(game)
  local i = band(p.f4 or (c.flags4[M.ARROW + 1] or 0), 0x1F) + 1
  local xo = (c.hitXLo[i] or 0) % 256 + (c.hitXHi[i] or 0) * 256
  local yo = (c.hitYLo[i] or 0) % 256 + (c.hitYHi[i] or 0) * 256
  if xo >= 0x8000 then xo = xo - 0x10000 end
  if yo >= 0x8000 then yo = yo - 0x10000 end
  return { p.x + xo, p.y + yo - (p.z or 0), c.hitXSize[i] or 16, c.hitYSize[i] or 16 }
end
M.arrowBox = arrowBox

-- Sprite_ScheduleForBreakage (0x080C6E4C): state 6, 0x1F frames
local function breakage(p, t)
  p.st, p.delay = t.brkState, t.brkDelay
  p.flags2 = (p.flags2 or 0) + 4
end

-- Sprite_1B_Arrow (0x080E4FFC)
function M.arrow(self, p, lk, t)
  local game = self.game
  if p.st == t.aState then
    local j = p.delay
    if j ~= 0 then
      j = j - 1
      if j == 0 then
        p.dead, p.gone = true, true
      elseif j > t.aWobble and band(j, 1) == 0 then
        local w = bor(band(lshift(self.frame, 1), 4), p.D)
        p.vx, p.vy = t.arXv[w + 1], t.arYv[w + 1]
        moveXY(p)
      end
      return
    end
    local blocks0 = game.shieldBlocks84 or 0
    contact(self, p, lk, { always = true, box = arrowBox(game, p) })
    if p.dead and (game.shieldBlocks84 or 0) > blocks0 then
      -- Sprite_CheckDamageToLink: the shield stopped it (0x1B: Sprite_ScheduleForBreakage)
      p.dead = nil
      breakage(p, t)
      game.blocks102 = (game.blocks102 or 0) + 1
      return
    end
    if p.dead then game.arrowHitsLink102 = (game.arrowHitsLink102 or 0) + 1 return end
    if (p.E or 0) == 0 and tile(self, p) ~= 0 then
      if (p.A or 0) == 0 then
        p.delay, p.A = t.aStick, t.aStuckA
        sfx(game, t.aSfx)
        game.arrowsStuck102 = (game.arrowsStuck102 or 0) + 1
      else
        sfx(game, t.jSfx)
        breakage(p, t)
        game.spark84 = { x = p.x, y = p.y, t = 5 }
        game.javelinsBroken102 = (game.javelinsBroken102 or 0) + 1
      end
      return
    end
    moveXY(p)
  else
    -- state 6 (SpriteModule_Die runs the routine while delay >= 10): the ricochet
    if p.ai == 0 then
      -- Sprite_InvertSpeed_XY + Sprite_HalveSpeed_XY (an arithmetic shift)
      p.vx, p.vy = math.floor(-(p.vx or 0) / 2), math.floor(-(p.vy or 0) / 2)
      p.vz, p.delay, p.ai = t.aZv, t.aDelay, 1
      p.inv = 0
    end
    p.D = t.arDirs[band(rshift(p.delay, 3), 3) + 1]
    moveZ(p)
    moveXY(p)
    p.vz = p.vz - t.aGrav
    if (p.z or 0) < 0 then p.dead, p.gone = true, true end
  end
end

-- ------------------------------------------------------------ one frame

local function stepOnce(self, a, lk, t)
  local ty = a.type
  if ty == 0x44 or ty == 0x45 then bolt(self, a, lk, t)
  elseif ty == 0x46 or ty == 0x48 then throwing(self, a, lk, t)
  elseif ty == 0x47 or ty == 0x49 then bush(self, a, lk, t)
  elseif ty == 0x4A then bombGuard(self, a, lk, t)
  end
end

function M.update(self, a, lk)
  local game = self.game
  local t = T(game)
  if not t then return end
  if a.arrow102 then
    -- (Sprite_SpawnDynamically takes a higher slot: Sprite_Main, counting
    -- the slots down, reaches it on the next frame)
    if a.fresh102 then a.fresh102 = nil return end
    if a.delay > 0 then a.delay = a.delay - 1 end
    if a.st ~= t.aState then
      -- SpriteDeath_MainEx (state 6): at 0 the death (no prize), every 4th
      -- frame the timer back by one, the routine only while it is >= 10
      if a.delay == 0 then a.dead, a.gone = true, true return end
      if band(self.frame, 3) == 0 then a.delay = a.delay + 1 end
      if a.delay < 10 then return end
    end
    M.arrow(self, a, lk, t)
    return
  end
  -- SpritePrep_TrooperAndArcherSoldier: two frames of the routine at the spawn
  while (a.prep102 or 0) > 0 do
    a.prep102 = a.prep102 - 1
    stepOnce(self, a, lk, t)
  end
  -- Sprite_TimersAndOam
  if a.delay > 0 then a.delay = a.delay - 1 end
  if (a.aux1 or 0) > 0 then a.aux1 = a.aux1 - 1 end
  if (a.aux2 or 0) > 0 then a.aux2 = a.aux2 - 1 end
  runProbes(self, a, lk)
  stepOnce(self, a, lk, t)
  a.dir = OUR[a.D] or 1
  a.state = (a.ai or 0) >= 3 and "chase" or "patrol"
end

-- the sprite's own setup (both indoors and outdoors)
function M.prep(a, k)
  a.trooper102, a.guard = true, true
  a.noTouch = true
  a.k = a.k or k
  a.ai, a.delay, a.aux1, a.aux2 = 0, 0, 0, 0
  a.D, a.head, a.sub2, a.anim, a.A, a.G, a.gfx = 0, 0, 0, 0, 0, 0, 0
  a.vx, a.vy, a.wall, a.fx, a.fy = 0, 0, 0, 0, 0
  a.subtype = 0
  a.probes = {}
  a.ownShadow102 = true
  if a.type ~= 0x4A then a.prep102 = 2 end
  a.untouchable = (a.type == 0x47 or a.type == 0x49) or nil
  a.dir, a.state = 1, "patrol"
end

-- ------------------------------------------------------------ drawing

local function push(list, slot, x, y, ch, fl, big) list[#list + 1] = { slot, x, y, ch, fl, big } end
local function flush(spr, list)
  table.sort(list, function(p, q) return p[1] > q[1] end)
  for _, e in ipairs(list) do spr:oam(e[2], e[3], e[4], e[5], e[6]) end
end

-- Guard_AnimateHead (0x080E2720)
local function animHead(list, t, a, x, y, slot, f, g)
  local hd = a.head or 0
  push(list, slot, x, y - (t.d1yd[g + 1] or 8), t.d1char[hd + 1] or 0, bor(t.d1flags[hd + 1] or 0, f), 2)
end
-- SpriteDraw_GuardHead (0x080E33BC)
local function guardHead(list, t, a, x, y, slot, f)
  local hd = a.head or 0
  push(list, slot, x, y - 9, t.ghChar[hd + 1] or 0, bor(f, t.ghFlags[hd + 1] or 0), 2)
end
-- Guard_AnimateBody (0x080E22D0)
local function animBody(list, t, a, x, y, slot, f, g)
  for i = 3, 0, -1 do
    local j = g * 4 + i + 1
    local ch, big = t.d2char[j] or 0, t.d2big[j] or 0
    local skip = false
    if a.type > 0x45 then
      if big == 0 then skip = true
      elseif i == 3 and ch == 0x40 then skip = true end
    end
    if not skip then
      local fl = bor(t.d2flags[j] or 0, f)
      local hide = false
      if ch == 0x40 then
        fl = bor(band(fl, 0xF1), 2)
        if a.type == 0x46 then hide = true end
      elseif big == 0 then
        fl = bor(band(fl, 0xF1), 8)
      end
      if not hide then push(list, slot + (3 - i), x + t.d2xd[j], y + t.d2yd[j], ch, fl, big) end
    end
  end
end
-- Guard_AnimateWeapon
local function animWeapon(list, t, a, x, y, f, g, D)
  local slot = rshift(t.d3oam[D + 1] or 4, 2)
  for i = 1, 0, -1 do
    local j = g * 2 + i + 1
    push(list, slot + (1 - i), x + (t.d3xd[j] or 0), y + (t.d3yd[j] or 0),
         (t.d3char[j] or 0) + (a.type < 0x43 and 3 or 0), bor(t.d3flags[j] or 0, f), 0)
  end
end
-- SpriteDraw_BNCBody (0x080E3024)
local function bncBody(list, t, a, x, y, slot, f, g)
  local n = t.bnNum[g + 1] or -1
  if n < 0 then return end
  local s = slot + rshift(t.bnOffs[g + 1] or 0, 2)
  for i = n, 0, -1 do
    local j = g * 3 + i + 1
    push(list, s, x + t.bnX[j], y + t.bnY[j], t.bnChar[j], bor(f, t.bnFlags[j]), t.bnBig[j])
    if i == 2 then s = s + 1 end
    s = s + 1
  end
end
-- SpriteDraw_GuardSpear (0x080E2A88)
local function spear(list, t, a, x, y, slot, f, D)
  local r6 = D * 4 + band(lshift(bxor(band(a.A or 0, 0xFF), 1), 1), 2)
  local s = slot
  for i = 1, 0, -1 do
    local j = r6 + i + 1
    local ch = t.spChar[j] - (a.type >= 0x48 and 3 or 0)
    push(list, s, x + t.spX[j], y + t.spY[j], ch, bor(band(bor(t.spFlags[j], f), 0xF1), 8), 0)
    s = s + 1
  end
end
-- SpriteDraw_Archer_Weapon (0x080E3BF0)
local function bow(list, t, a, x, y, slot, g, D)
  local base = (g > t.awMax) and (g - (t.awMax + 1)) or t.aTab1[D + 1]
  local s = slot
  for i = 3, 0, -1 do
    local j = base * 4 + i + 1
    push(list, s, x + t.aX[j], y + t.aY[j], t.aChar[j], bor(t.aFlags[j], t.awPrio), 0)
    s = s + 1
  end
end
-- ArcherSoldier_Draw (0x080E3D28)
local function archer(list, t, a, x, y, f, g, D)
  animHead(list, t, a, x, y, rshift(t.ahOff[D + 1], 2), f, g)
  animBody(list, t, a, x, y, rshift(t.abOff[D + 1], 2), f, g)
  bow(list, t, a, x, y, rshift(t.awOff[D + 1], 2), g, D)
end
-- BushSoldierCommon_Draw (0x080E4018)
local function bushCommon(list, t, a, x, y, f, g)
  local s = 0
  for i = 1, 0, -1 do
    local j = g * 2 + i + 1
    local fl = bor(t.bcFlags[j] or 0, 0x20)
    if i == 0 then fl = bor(band(fl, 0xF1), f) end
    push(list, s, x, y + (t.bcY[j] or 0), t.bcChar[j] or 0, fl, 2)
    s = s + 1
  end
end

local function shadow(spr, a, x, y, off)
  if spr:hasShadow(a.type) then spr:drawShadow(x, y, a.type, off) end
end

function M.draw(spr, a, x, y)
  local t = (spr.data and spr.data.t and spr.data.t.troop102)
  if not (t and t.jtab2) then return false end
  local f = a.oam or band(spr.info.flags3[a.type + 1] or 0, 0x0F)
  local list = {}
  local D, g = a.D or 0, a.gfx or 0
  local ty = a.type
  if a.arrow102 then
    local zy = (a.zdraw102 and (a.z or 0)) or 0
    local r6, r7 = (a.D or 0) * 2, (a.A or 0) * 8
    for i = 1, 0, -1 do
      local j = r6 + i
      spr:oam(x + t.arX[j + 1], y - zy + t.arY[j + 1], t.arChar[j + r7 + 1], bor(t.arFlags[j + r7 + 1], f), 0)
    end
    return true
  end
  if ty == 0x44 then
    -- PsychoTrooper_Draw (0x080E2BC8)
    guardHead(list, t, a, x, y, 3, f)
    bncBody(list, t, a, x, y, 2, f, g)
    spear(list, t, a, x, y, 0, f, D)
    flush(spr, list)
    shadow(spr, a, x, y, t.shadow[D + 1])
  elseif ty == 0x45 then
    -- Guard_HandleAllAnimation (0x080E26E4)
    animHead(list, t, a, x, y, 0, f, g)
    animBody(list, t, a, x, y, rshift(t.d2oam[D + 1] or 12, 2), f, g)
    animWeapon(list, t, a, x, y, f, g, D)
    flush(spr, list)
    shadow(spr, a, x, y, t.shadow[D + 1])
  elseif ty == 0x46 or ty == 0x48 then
    if (a.aux1 or 0) ~= 0 then
      g = (ty == 0x46) and t.soldGfx[D + 1] or t.jGfx[D + 1]
      D = t.dirLock[D + 1]
    end
    local a2 = setmetatable({ D = D, gfx = g }, { __index = a })
    if ty == 0x46 then
      archer(list, t, a2, x, y, f, g, D)
    else
      -- JavelinTrooper_Draw (0x080E42EC)
      guardHead(list, t, a2, x, y, 3, f)
      bncBody(list, t, a2, x, y, 2, f, g)
      if g < 20 then spear(list, t, a2, x, y, 0, f, D) end
    end
    flush(spr, list)
    shadow(spr, a, x, y, t.shadow[D + 1])
  elseif ty == 0x47 or ty == 0x49 then
    if (a.ai or 0) == 0 then return true end
    if ty == 0x47 then
      if g > t.gbMax then
        archer(list, t, a, x, y, f, g, D)
        flush(spr, list)
        shadow(spr, a, x, y, t.shadow[D + 1])
      else
        bushCommon(list, t, a, x, y, f, g)
        flush(spr, list)
      end
    else
      if a.ai == t.bj2 then
        -- BushJavelinSoldier_Draw (0x080E4354): the bush (graphics 0, palette 2) 8 px lower
        spr:single(a, x, y + 8, 0, 0)
        animHead(list, t, a, x, y, 4, f, g)
        bncBody(list, t, a, x, y, 3, f, g)
        if g < 20 then spear(list, t, a, x, y, 1, f, D) end
        flush(spr, list)
        shadow(spr, a, x, y, t.shadow[D + 1])
      else
        bushCommon(list, t, a, x, y, f, g)
        flush(spr, list)
      end
    end
  elseif ty == 0x4A then
    -- BombTrooper_Draw (0x080E4C34)
    guardHead(list, t, a, x, y, 2, f)
    bncBody(list, t, a, x, y, 1, f, g)
    if g < 20 then
      local j = D * 2 + band(a.sub2 or 0, 1) + 1
      push(list, 0, x + t.armX[j], y + t.armY[j], t.bgChar, bor(band(f, 0x30), 8), 2)
    end
    flush(spr, list)
    shadow(spr, a, x, y, 10)
  else
    return false
  end
  return true
end

-- ------------------------------------------------------------ install

function M.install(G)
  if G.troop102Installed then return end
  G.troop102Installed = true
  local A = require("src.zelda.alttp.Actors")
  local Guard = require("src.zelda.alttp.Guard")
  -- the troopers and the arrows run here (Actors' guard branch)
  local gu0 = Guard.update
  function Guard.update(actors, a, lk, camx, camy)
    if (a.trooper102 or a.arrow102) and not M.disabled and T(actors.game) then
      return M.update(actors, a, lk)
    end
    -- the sword guards see the alert flag too (Guard_Main 0x085C227: touch or the flag below state 3)
    if not M.disabled and (actors.game.alert102 or 0) ~= 0 and (a.ai or 0) < 3 and Guard.TYPES[a.type] then
      a.ai, a.delay, a.subtype = 3, 0x20, 0
    end
    return gu0(actors, a, lk, camx, camy)
  end
  -- indoors: the room's troopers get their prep (Actors:enterRoom)
  local er0 = A.enterRoom
  function A:enterRoom(inside)
    local r = er0(self, inside)
    if not M.disabled and inside and inside.attrs and M.ready(self.game) then
      for i, a in ipairs(self.list) do
        if M.TYPES[a.type] and not a.trooper102 then M.prep(a, a.index or i) end
      end
    end
    return r
  end
  -- the alert flag counts down once a frame (Sprite_Main)
  local up0 = A.update
  function A:update()
    if self.game and not M.disabled and T(self.game) then alertTick(self.game, self) end
    return up0(self)
  end
  -- the sprite bomb (0x4A with C != 0: SpriteBomb_ExplosionIncoming, OwEnemies27's bomb) is not a
  -- soldier: no stand-in walk after Link, no touch until it goes off (its explosion hurts by itself).
  -- (Before, a Hinox's bomb chased Link at 1 px a frame and hurt on contact.)
  local so0 = A.soldier
  function A:soldier(a, lk)
    if a.type == 0x4A and a.bombC and not M.disabled then a.noTouch = true return end
    return so0(self, a, lk)
  end
  -- the parry: 0x44's weapon is its spear (SpriteDraw_GuardSpear's last OAM offset)
  Guard.PARRY[0x44] = true
  local wb0 = Guard.weaponBox
  function Guard.weaponBox(game, a)
    local t = T(game)
    if a.trooper102 and t then
      local D = a.D or 0
      if a.type == 0x44 then
        local j = D * 4 + band(lshift(bxor(band(a.A or 0, 0xFF), 1), 1), 2) + 1
        return a.x + t.spX[j], a.y + t.spY[j], 3, 3
      elseif a.type == 0x45 then
        local j = (a.gfx or 0) * 2 + 1
        return a.x + (t.d3xd[j] or 0), a.y + (t.d3yd[j] or 0), 3, 3
      end
      return nil
    end
    return wb0(game, a)
  end
  -- outdoors: the lists' troopers are loaded (OwEnemies) and run here
  local OE = require("src.zelda.alttp.OwEnemies")
  for t in pairs(M.TYPES) do OE.TYPES[t] = true end
  local prep0 = OE.prep
  function OE.prep(game, a)
    local r = prep0(game, a)
    if M.TYPES[a.type] and not a.spawned and (M.disabled or not T(game)) then
      -- (without the port the lists' troopers were never loaded outdoors)
      a.dead, a.gone = true, true
    elseif M.TYPES[a.type] and not a.spawned and not M.disabled and T(game) then
      local keep = { hp = a.hp, flags2 = a.flags2 }
      M.prep(a, a.k)
      a.hp, a.flags2 = keep.hp, keep.flags2
      a.owGuard = true
    end
    return r
  end
  local oeu0 = OE.update
  function OE.update(self, a, lk)
    if a.trooper102 or a.arrow102 then return end
    return oeu0(self, a, lk)
  end
  -- drawing
  local S = require("src.zelda.alttp.Sprites")
  local da0 = S.drawActor
  function S:drawActor(a, x, y, frame, room)
    if (a.trooper102 or a.arrow102) and not a.fall101 then
      if a.arrow102 and room ~= -1 then a.zdraw102 = true end
      local ok, r = pcall(M.draw, self, a, x, y)
      if ok and r then return true end
    end
    return da0(self, a, x, y, frame, room)
  end
end

return M
