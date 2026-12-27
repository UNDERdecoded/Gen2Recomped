-- e3ds27: EMERALD'S BACK ANIMATIONS, for the player's side of the IDLE TAUNTS.
--
-- Emerald 3DS (3ds_port/src/3ds_battle_taunt.c Act, 3410f93) moves the
-- player's Pokemon with the cartridge's own BattleAnimateBackSprite: its
-- species' BACK_ANIM_* set (sSpeciesToBackAnimSet, 0 = none -> set 0), and
-- of that set's three ANIM_* ids the one its nature picks
-- (sBackAnimNatureModTable[personality % 25]; sBackAnimationIds).  The three
-- tables come from the player's ROM at import (src/import/Gen3E3dsArt.lua ->
-- data.gen3_e3ds_art.backAnims); nothing of them is in this file.
--
-- The movement is pret pokeemerald's pokemon_animation.c, stepped frame by
-- frame the way the sprite callbacks run on hardware (sprite->data[0..7],
-- x2/y2, the OAM affine matrix, BlendPalette), for every ANIM_* id a back
-- set can name: the 64 back-only routines (87-150) and the 11 front ones the
-- sets share (2, 3, 15, 19, 20, 58, 62, 63, 70, 76, 79).  A run is played
-- once into a per-frame table when it starts (at most MAX_FRAMES, ~2 KB),
-- then read back by the battle draw like src/pokemon/MonAnim
-- (start / restart / update / active / transform), so BattleState's own
-- drawMonAnimated draws it.  sDontFlip is data[1] as on hardware (TRUE for a
-- battle sprite; the SHAKE_GLOW routines reuse data[1] for their colour, so
-- the red one flips its shake, as the cartridge does).
--
-- Affine: the OAM matrix maps screen to texture, so the picture's size is
-- 256 / scale and the rotation turns the other way; the cartridge scales
-- about the picture's centre (ST_OAM_AFFINE_DOUBLE), the draw about its feet,
-- so transform() moves the feet to keep the centre where it was.
--
-- g3send1: moved here from mods/EMERALD_3DS_VOXEL/lib/BackAnim.lua (now a
-- one-line shim onto this file) so the base battle plays it at every
-- send-out, with or without the mod: SpriteCB_PlayerMonFromBall ->
-- BattleAnimateBackSprite once the ball's emerge has ended (BattleState
-- gen3BackAnimSendOut).  Only Emerald has the tables (FireRed / LeafGreen
-- and Ruby / Sapphire never animate the back picture: pokefirered has no
-- sSpeciesToBackAnimSet), so on those caches - and on an Emerald cache
-- older than emerald-e3ds-art-v2 - new() returns nil and nothing moves.
-- Pure Lua, no LOVE calls: the mod's taunts and the core share one copy.   -- g3send1

local BackAnim = {}
BackAnim.__index = BackAnim

local floor, ceil, abs, sin, cos, pi = math.floor, math.ceil, math.abs, math.sin, math.cos, math.pi
BackAnim.MAX_FRAMES = 400
BackAnim.PIC = 64                      -- Gen 3 battle pictures are 64x64

-- gSineTable: sin(x * pi / 128) as Q8.8, truncated toward zero (trig.c), 0..319
local SIN = {}
for x = 0, 319 do
  local v = sin(x * pi / 128) * 256
  local a = floor(abs(v) + 1e-6)
  SIN[x] = v < 0 and -a or a
end
local function tab(i)
  local v = SIN[i]
  if v == nil then v = SIN[i % 256] end   -- out of the table: hardware reads past it
  return v
end
local function Sin(i, amp) return floor(amp * tab(i) / 256) end          -- (amp * t) >> 8
local function Cos(i, amp) return floor(amp * tab(i + 64) / 256) end
local function idiv(a, b) local q = a / b return q < 0 and ceil(q) or floor(q) end   -- C '/'
local function cmod(a, b) return a - idiv(a, b) * b end                               -- C '%'
local function u8(v) return v % 256 end
local function s16(v) v = v % 65536 return v >= 32768 and v - 65536 or v end
BackAnim.Sin, BackAnim.Cos = Sin, Cos

-- ---------------------------------------------------------------------------
-- the sprite and its helpers (pokemon_animation.c)
-- ---------------------------------------------------------------------------
local WAIT = "wait"

local function dontFlip(s) return s.d[1] ~= 0 end
local function tryFlipX(s) if not dontFlip(s) then s.x2 = -s.x2 end end
local function setAffine(s, xs, ys, rot) s.xs, s.ys, s.rot = xs, ys, s16(rot) end
local function handleSetAffine(s, xs, ys, rot)
  if not dontFlip(s) then xs, rot = -xs, -rot end
  setAffine(s, xs, ys, rot)
end
local function blend(s, coeff, color) s.coeff, s.color = coeff, color end
local function wait(s) s.cb = WAIT end

local RGB = { yellow = { 1, 1, 0 }, red = { 1, 0, 0 }, green = { 0, 1, 0 }, blue = { 0, 0, 1 } }

local F = {}   -- ANIM_* id -> callback

-- HorizontalShake / VerticalShakeBack ---------------------------------------
local function horizontalShake(s)
  local d = s.d
  if d[2] > 2304 then wait(s) s.x2 = 0 else s.x2 = Sin(d[2] % 256, d[7]) end
  d[2] = d[2] + d[0]
end
local function verticalShakeBack(s)
  local d = s.d
  if d[2] > 2304 then wait(s) s.y2 = 0 else s.y2 = Sin((d[2] + 192) % 256, d[7]) + d[7] end
  d[2] = d[2] + d[0]
end
local function startWith(step, d0, d7)
  return function(s) s.d[0] = d0 if d7 then s.d[7] = d7 end step(s) s.cb = step end
end
F[15] = startWith(horizontalShake, 60, 3)    -- H_SHAKE
F[76] = startWith(horizontalShake, 30, 3)    -- H_SHAKE_SLOW
F[93] = startWith(horizontalShake, 70, 6)    -- H_SHAKE_FAST
F[87] = startWith(verticalShakeBack, 60, 3)  -- V_SHAKE_BACK
F[88] = startWith(verticalShakeBack, 30, 3)  -- V_SHAKE_BACK_SLOW
F[97] = startWith(verticalShakeBack, 70, 6)  -- V_SHAKE_BACK_FAST

-- HorizontalSlide -------------------------------------------------------------
local function horizontalSlide(s)
  local d = s.d
  tryFlipX(s)
  if d[2] > d[0] then wait(s) s.x2 = 0
  else s.x2 = Sin(cmod(idiv(d[2] * 384, d[0]), 256), 6) end
  d[2] = d[2] + 1
  tryFlipX(s)
end
F[3] = startWith(horizontalSlide, 40)        -- H_SLIDE
F[70] = startWith(horizontalSlide, 80)       -- H_SLIDE_SLOW
F[94] = startWith(horizontalSlide, 20)       -- H_SLIDE_FAST

-- HorizontalVibrate -----------------------------------------------------------
local function hVibrate(amp)
  return function(s)
    local d = s.d
    if d[2] > 40 then wait(s) s.x2 = 0
    else
      local sign = (d[2] % 2 == 0) and 1 or -1
      s.x2 = Sin(idiv(d[2] * 128, 40) % 256, amp) * sign
    end
    d[2] = d[2] + 1
  end
end
F[2] = hVibrate(6)                           -- H_VIBRATE
F[95] = hVibrate(9)                          -- H_VIBRATE_FAST
F[96] = hVibrate(12)                         -- H_VIBRATE_FASTEST

-- VerticalShakeHorizontalSlide ------------------------------------------------
local function vShakeHSlide(step, mod)
  return function(s)
    local d = s.d
    tryFlipX(s)
    if d[2] > 2048 then wait(s) d[6] = 0
    else
      local case, r = idiv(d[2], 512) % 4, d[2] % 512
      if case == 0 then s.x2 = idiv(r, 32)
      elseif case == 2 then s.x2 = -idiv(r * 16, 512)
      elseif case == 1 then s.x2 = -idiv(r * 16, 512) + 16
      else s.x2 = idiv(r, 32) - 16 end
      s.y2 = Sin(d[2] % mod, 4)
      d[2] = d[2] + step
    end
    tryFlipX(s)
  end
end
F[89] = vShakeHSlide(24, 128)                -- V_SHAKE_H_SLIDE_SLOW
F[102] = vShakeHSlide(48, 128)               -- V_SHAKE_H_SLIDE
F[103] = vShakeHSlide(64, 96)                -- V_SHAKE_H_SLIDE_FAST

-- VerticalStretchBothEnds / HorizontalStretchFar / GrowStutter ----------------
local function stretchStep(kind)
  return function(s)
    local d = s.d
    local index1 = 0
    if d[5] > d[6] then
      if kind ~= "h" then s.y2 = 0 end
      d[5] = 0
      handleSetAffine(s, 256, 256, 0)
      if d[4] <= 1 then wait(s) else d[4] = d[4] - 1 d[7] = 0 end
    else
      local index2 = idiv(d[5] * 128, d[6])
      local c1 = u8(idiv(d[6], 4))
      local c2 = u8(c1 * 3)
      if d[5] >= c1 and d[5] < c2 then
        d[7] = d[7] + 51
        index1 = d[7] % 256
      end
      local amp = u8(d[3])
      if kind == "v" then
        local xs = dontFlip(s) and 256 + Sin(index2, 16) or -256 - Sin(index2, 16)
        setAffine(s, xs, 256 - Sin(index2, amp) - Sin(index1, idiv(amp, 5)), 0)
      elseif kind == "h" then
        local w = Sin(index2, amp) + Sin(index1, idiv(amp, 5) * 2)
        setAffine(s, dontFlip(s) and 256 - w or -256 + w, 256, 0)
      else
        local xs = dontFlip(s) and 256 - Sin(index1, idiv(amp, 5) * 2) - Sin(index2, amp)
                   or Sin(index2, amp) + (Sin(index1, idiv(amp, 5) * 2) - 256)
        setAffine(s, xs, 256 - Sin(index1, idiv(amp, 5)) - Sin(index2, amp), 0)
      end
      d[5] = d[5] + 1
    end
  end
end
local function stretchAnim(kind, d4, d6, d3)
  local step = stretchStep(kind)
  return function(s)
    local d = s.d
    if d[2] == 0 then d[2], d[4], d[6], d[3], d[5], d[7] = 1, d4, d6, d3, 0, 0 end
    step(s)
  end
end
F[90] = stretchAnim("v", 1, 40, 40)          -- V_STRETCH_BOTH_ENDS_SLOW
F[115] = stretchAnim("v", 1, 30, 60)         -- V_STRETCH_BOTH_ENDS
F[116] = stretchAnim("v", 2, 20, 70)         -- V_STRETCH_BOTH_ENDS_TWICE
F[91] = stretchAnim("h", 1, 40, 40)          -- H_STRETCH_FAR_SLOW
F[118] = stretchAnim("h", 1, 30, 60)         -- H_STRETCH_FAR
F[117] = stretchAnim("h", 2, 20, 70)         -- H_STRETCH_FAR_TWICE
F[101] = stretchAnim("g", 1, 40, 40)         -- GROW_STUTTER_SLOW
F[120] = stretchAnim("g", 1, 30, 60)         -- GROW_STUTTER
F[119] = stretchAnim("g", 2, 20, 70)         -- GROW_STUTTER_TWICE

-- VerticalShakeLowTwice (sVerticalShakeData) ----------------------------------
local VSD = { { 6, 30 }, { 254, 15 }, { 6, 30 }, { 255, 0 } }   -- as u8: -2, -1
local function vShakeLowTwice(s)
  local d = s.d
  local row = VSD[d[5] + 1] or VSD[4]
  local var8, var9 = u8(d[2]), u8(d[6])
  local var5 = row[1]
  if var5 ~= 255 then var5 = u8(d[7]) end
  local var6 = row[2]
  local var7 = 0
  if row[1] ~= 254 and var6 ~= 0 then var7 = u8(idiv((var6 - var9) * var5, var6)) end
  if var5 == 255 then wait(s) s.y2 = 0
  else
    s.y2 = Sin((var8 + 192) % 256, var7) + var7
    if var9 == var6 then d[5] = d[5] + 1 d[6] = 0
    else d[2] = d[2] + d[0] d[6] = d[6] + 1 end
  end
end
F[92] = startWith(vShakeLowTwice, 40, 6)     -- V_SHAKE_LOW_TWICE
F[98] = startWith(vShakeLowTwice, 24, 6)     -- V_SHAKE_LOW_TWICE_SLOW
F[99] = startWith(vShakeLowTwice, 56, 9)     -- V_SHAKE_LOW_TWICE_FAST

-- CircleCounterclockwise (sAnims[id].rotation / data / speed) -----------------
local function circle(s)
  local d, c = s.d, s.circle
  tryFlipX(s)
  if d[2] > c.rotation then s.x2, s.y2 = 0, 0 wait(s)
  else
    local index = (d[2] + 192) % 256
    s.x2 = -Cos(index, c.data * 2)
    s.y2 = Sin(index, c.data) + c.data
  end
  d[2] = d[2] + c.speed
  tryFlipX(s)
end
local function circleAnim(rotation, data, speed)
  return function(s)
    s.circle = { rotation = rotation, data = data, speed = speed }
    s.d[0] = 1
    circle(s)
    s.cb = circle
  end
end
F[20] = circleAnim(512, 6, 24)               -- CIRCLE_C_CLOCKWISE
F[79] = circleAnim(512, 3, 12)               -- CIRCLE_C_CLOCKWISE_SLOW
F[100] = circleAnim(1024, 6, 24)             -- CIRCLE_C_CLOCKWISE_LONG

-- TriangleDown ------------------------------------------------------------------
local TRI = { { 1, 1, 12 }, { -2, 0, 12 }, { 1, -1, 12 }, { 0, 0, 0 } }
local function triangleDown(s)
  local d = s.d
  tryFlipX(s)
  if d[2] == 0 then d[3] = 0 end
  local row = TRI[d[3] + 1] or TRI[4]
  if idiv(row[3], d[5]) == d[2] then d[3] = d[3] + 1 d[2] = 0 end
  row = TRI[d[3] + 1] or TRI[4]
  if idiv(row[3], d[5]) == 0 then
    d[6] = d[6] - 1
    if d[6] == 0 then wait(s) else d[2] = 0 end
  else
    s.x2 = s.x2 + row[1] * d[5]
    s.y2 = s.y2 + row[2] * d[5]
    d[2] = d[2] + 1
    tryFlipX(s)
  end
end
local function triangleAnim(d5, d6)
  return function(s) s.d[5], s.d[6] = d5, d6 triangleDown(s) s.cb = triangleDown end
end
F[104] = triangleAnim(1, 1)                  -- TRIANGLE_DOWN_SLOW
F[105] = triangleAnim(2, 1)                  -- TRIANGLE_DOWN
F[106] = triangleAnim(2, 2)                  -- TRIANGLE_DOWN_TWICE

-- Grow / GrowInStages ---------------------------------------------------------
local function grow(s)
  local d = s.d
  if d[7] > 255 then
    if d[5] <= 1 then wait(s) handleSetAffine(s, 256, 256, 0)
    else d[5] = d[5] - 1 d[7] = 0 end
  else
    d[7] = d[7] + d[6]
    if d[7] > 256 then d[7] = 256 end
    local scale = Sin(idiv(d[7], 2), 64)
    handleSetAffine(s, 256 - scale, 256 - scale, 0)
  end
end
local function growAnim(d6, d5)
  return function(s)
    local d = s.d
    tryFlipX(s)
    if d[2] == 0 then d[2] = d[2] + 1 d[7], d[6], d[5] = 0, d6, d5 end
    grow(s)
    tryFlipX(s)
  end
end
F[107] = growAnim(4, 1)                      -- GROW
F[108] = growAnim(8, 2)                      -- GROW_TWICE

F[58] = function(s)                          -- GROW_IN_STAGES
  local d = s.d
  tryFlipX(s)
  if d[2] == 0 then d[5], d[6], d[7] = 0, 0, 0 d[2] = d[2] + 1 end
  if d[6] > 0 then
    d[6] = d[6] - 1
    if d[5] ~= 3 then
      local scale = Sin(d[7] - idiv(8 * d[6], 20), 64)
      handleSetAffine(s, 256 - scale, 256 - scale, 0)
    end
  else
    local var
    if d[5] == 3 then
      if d[7] > 63 then d[7] = 64 handleSetAffine(s, 256, 256, 0) wait(s) end
      var = Cos(d[7], 64)
    else
      var = Sin(d[7], 64)
      if d[7] > 63 then d[5], d[6], d[7] = 3, 10, 0
      elseif var > 48 and d[5] == 1 then d[5], d[6] = 2, 20
      elseif var > 16 and d[5] == 0 then d[5], d[6] = 1, 20 end
    end
    d[7] = d[7] + 2
    handleSetAffine(s, 256 - var, 256 - var, 0)
  end
  tryFlipX(s)
end

-- HorizontalSpring / HorizontalRepeatedSpring ---------------------------------
local function spring(repeated)
  return function(s)
    local d = s.d
    if d[7] > d[5] then
      s.x2 = 0 wait(s) handleSetAffine(s, 256, 256, 0)
    else
      s.x2 = Sin(d[7] % 256, d[4])
      d[7] = d[7] + d[6]
      local xs = repeated and Sin((d[7] % 64) * 2, 128) or Sin(d[7] % 128, 96)
      handleSetAffine(s, 256 + xs, 256, 0)
    end
  end
end
local function springAnim(repeated, d6, d5, d4)
  local step = spring(repeated)
  return function(s)
    local d = s.d
    if d[2] == 0 then d[2] = d[2] + 1 d[7], d[6], d[5], d[4] = 0, d6, d5, d4 end
    step(s)
  end
end
F[62] = springAnim(false, 8, 512, 8)         -- H_SPRING
F[109] = springAnim(false, 8, 512, 16)       -- H_SPRING_FAST
F[110] = springAnim(false, 4, 256, 16)       -- H_SPRING_SLOW
F[63] = springAnim(true, 4, 256, 16)         -- H_REPEATED_SPRING_SLOW
F[111] = springAnim(true, 8, 512, 16)        -- H_REPEATED_SPRING_FAST
F[112] = springAnim(true, 8, 512, 8)         -- H_REPEATED_SPRING

-- ShrinkGrow --------------------------------------------------------------------
local function shrinkGrowAnim(d7, d6)
  return function(s)
    local d = s.d
    if d[2] == 0 then d[7], d[6] = d7, d6 end
    if d[2] > idiv(128, d[6]) * d[7] then
      handleSetAffine(s, 256, 256, 0) s.y2 = 0 wait(s)
    else
      local posY = 0
      local ys = Sin(d[4], 32) + 256
      if ys > 256 then posY = idiv(256 - ys, 8) end
      s.y2 = -posY
      handleSetAffine(s, Sin(d[4], 48) + 256, ys, 0)
      d[2] = d[2] + 1
      d[4] = (d[4] + d[6]) % 256
    end
  end
end
F[19] = shrinkGrowAnim(3, 8)                 -- SHRINK_GROW
F[113] = shrinkGrowAnim(5, 8)                -- SHRINK_GROW_FAST
F[114] = shrinkGrowAnim(3, 4)                -- SHRINK_GROW_SLOW

-- ConcaveArc / ConvexDoubleArc ------------------------------------------------
local function concaveArc(s)
  local d = s.d
  if d[7] > 255 then
    if d[6] <= 1 then wait(s) s.x2, s.y2 = 0, 0
    else d[7] = d[7] % 256 d[6] = d[6] - 1 end
  else
    s.x2 = -Sin(d[7], d[5])
    local y = Sin((d[7] + 192) % 256, d[4])
    if y > 0 then y = -y end
    s.y2 = y + d[4]
    d[7] = d[7] + d[3]
  end
end
local function convexDoubleArc(s)
  local d = s.d
  if d[7] > 256 then
    if d[6] <= d[4] then wait(s) else d[4] = d[4] + 1 d[7] = 0 end
    s.x2, s.y2 = 0, 0
  else
    if d[7] > 159 then
      if d[7] > 256 then d[7] = 256 end
      s.y2 = -Sin(d[7] % 256, 8)
    elseif d[7] > 95 then
      s.y2 = Sin(96, 6) - Sin((d[7] - 96) * 2, 4)
    else
      s.y2 = Sin(d[7], 6)
    end
    local x = -Sin(idiv(d[7], 2), d[5])
    if d[4] % 2 == 0 then x = -x end
    s.x2 = x
    d[7] = d[7] + d[3]
  end
end
local function arcAnim(step, d6, d5, d4, d3)
  return function(s)
    local d = s.d
    if d[2] == 0 then d[2], d[6], d[7], d[5], d[4], d[3] = 1, d6, 0, d5, d4, d3 end
    step(s)
  end
end
F[121] = arcAnim(concaveArc, 1, 12, 12, 4)   -- CONCAVE_ARC_LARGE_SLOW
F[122] = arcAnim(concaveArc, 1, 12, 12, 6)   -- CONCAVE_ARC_LARGE
F[123] = arcAnim(concaveArc, 2, 12, 12, 8)   -- CONCAVE_ARC_LARGE_TWICE
F[127] = arcAnim(concaveArc, 1, 4, 6, 4)     -- CONCAVE_ARC_SMALL_SLOW
F[128] = arcAnim(concaveArc, 1, 4, 6, 6)     -- CONCAVE_ARC_SMALL
F[129] = arcAnim(concaveArc, 2, 4, 6, 8)     -- CONCAVE_ARC_SMALL_TWICE
F[124] = arcAnim(convexDoubleArc, 2, 16, 1, 4)   -- CONVEX_DOUBLE_ARC_SLOW
F[125] = arcAnim(convexDoubleArc, 2, 16, 1, 6)   -- CONVEX_DOUBLE_ARC
F[126] = arcAnim(convexDoubleArc, 3, 16, 1, 8)   -- CONVEX_DOUBLE_ARC_TWICE

-- HorizontalDip (SetPosForRotation) -------------------------------------------
local function setPosForRotation(s, index, ax, ay)
  ax, ay = -ax, -ay
  local xAdd = Cos(index, ax) - Sin(index, ay)
  local yAdd = Cos(index, ay) + Sin(index, ax)
  ax, ay = -ax, -ay
  s.x2, s.y2 = xAdd + ax, yAdd + ay
end
local function dipAnim(d7, d3)
  return function(s)
    local d = s.d
    if d[2] == 0 then d[7], d[5], d[4], d[3], d[0] = d7, 8, -32, d3, 0 end
    if d[2] > d[7] then
      handleSetAffine(s, 256, 256, 0)
      s.x2, s.y2 = 0, 0
      d[0] = d[0] + 1
      if d[3] <= d[0] then wait(s) return end
      d[2] = 0
    else
      local index = Sin(idiv(d[2] * 128, d[7]), d[5]) % 65536
      d[6] = s16(-(index * 256))
      setPosForRotation(s, index, d[4], 0)
      handleSetAffine(s, 256, 256, d[6])
    end
    d[2] = d[2] + 1
  end
end
F[130] = dipAnim(60, 1)                      -- H_DIP
F[131] = dipAnim(90, 1)                      -- H_DIP_FAST
F[132] = dipAnim(30, 2)                      -- H_DIP_TWICE

-- ShrinkGrowVibrate -----------------------------------------------------------
local function shrinkGrowVibrateAnim(d6, d7)
  return function(s)
    local d = s.d
    if d[2] == 0 then s.y2 = s.y2 + 2 d[6], d[7] = d6, d7 end
    if d[2] > d[7] then
      s.y2 = 0 handleSetAffine(s, 256, 256, 0) wait(s)
    else
      local index = idiv((cmod(d[2], d[6]) * 256) % 65536, d[6]) % 256
      local amp = (d[2] % 2 == 0) and 32 or 8
      d[4] = Sin(index, amp) + 256
      d[5] = Sin(index, amp) + 256
      s.y2 = s16(idiv(Sin(index, amp), 8) % 65536)
      handleSetAffine(s, d[4], d[5], 0)
    end
    d[2] = d[2] + 1
  end
end
F[133] = shrinkGrowVibrateAnim(40, 80)       -- SHRINK_GROW_VIBRATE_FAST
F[134] = shrinkGrowVibrateAnim(40, 40)       -- SHRINK_GROW_VIBRATE
F[135] = shrinkGrowVibrateAnim(80, 80)       -- SHRINK_GROW_VIBRATE_SLOW

-- JoltRight -------------------------------------------------------------------
local jolt0, jolt1, jolt2, jolt3
local function jolt(s)
  local d = s.d
  tryFlipX(s)
  s.x2 = s.x2 - d[2]
  if s.x2 <= -d[6] then s.x2 = -d[6] d[7] = 2 s.cb = jolt0 end
  tryFlipX(s)
end
jolt0 = function(s)
  local d = s.d
  tryFlipX(s)
  s.x2 = s.x2 + d[7] d[7] = d[7] + 1
  if s.x2 >= 0 then s.cb = jolt1 end
  tryFlipX(s)
end
jolt1 = function(s)
  local d = s.d
  tryFlipX(s)
  s.x2 = s.x2 + d[7] d[7] = d[7] + 1
  if s.x2 > d[6] then s.x2 = d[6] s.cb = jolt2 end
  tryFlipX(s)
end
jolt2 = function(s)
  local d = s.d
  tryFlipX(s)
  if d[3] >= d[5] then s.cb = jolt3
  else s.x2 = s.x2 + d[4] d[4] = -d[4] d[3] = d[3] + 1 end
  tryFlipX(s)
end
jolt3 = function(s)
  tryFlipX(s)
  s.x2 = s.x2 - 2
  if s.x2 <= 0 then s.x2 = 0 wait(s) end
  tryFlipX(s)
end
local function joltAnim(d7, d6, d5, d4, d2)
  return function(s)
    local d = s.d
    d[7], d[6], d[5], d[4], d[3], d[2] = d7, d6, d5, d4, 0, d2
    s.cb = jolt
  end
end
F[136] = joltAnim(4, 12, 16, 4, 2)           -- JOLT_RIGHT_FAST
F[137] = joltAnim(2, 8, 12, 2, 1)            -- JOLT_RIGHT
F[138] = joltAnim(0, 6, 6, 2, 1)             -- JOLT_RIGHT_SLOW

-- ShakeFlashYellow (sShakeYellowFlashData_*) ----------------------------------
local FLASH = {
  [0] = { { false, 1 }, { true, 2 }, { false, 15 }, { true, 1 }, { false, 15 }, { true, 1 }, { false, 15 },
          { true, 1 }, { false, 1 }, { true, 1 }, { false, 1 }, { true, 1 }, { false, 1 }, { true, 1 },
          { false, 1 }, { true, 1 }, { false, 1 }, { true, 1 }, { false, 1 }, { false, 255 } },
  [1] = { { false, 5 }, { true, 1 }, { false, 15 }, { true, 4 }, { false, 2 }, { true, 2 }, { false, 2 },
          { true, 2 }, { false, 2 }, { true, 2 }, { false, 2 }, { true, 2 }, { false, 2 }, { false, 255 } },
  [2] = { { false, 1 }, { true, 1 }, { false, 20 }, { true, 1 }, { false, 20 }, { true, 1 }, { false, 20 },
          { true, 1 }, { false, 1 }, { false, 255 } },
}
local function flashAnim(which)
  return function(s)
    local d = s.d
    d[2] = d[2] + 1
    if d[2] == 1 then d[6], d[5], d[4], d[3] = 0, 0, 0, which end
    local arr = FLASH[d[3]]
    s.x2 = d[1]                                              -- SetShakeFlashYellowPos
    if d[0] > 1 then d[1] = -d[1] d[0] = 0 else d[0] = d[0] + 1 end
    local e = arr[d[6] + 1] or arr[#arr]
    if e[2] == 255 then s.x2 = 0 wait(s) return end
    if d[4] == 1 then blend(s, e[1] and 16 or 0, RGB.yellow) d[4] = 0 end
    if e[2] == d[5] then d[4] = 1 d[5] = 0 d[6] = d[6] + 1 else d[5] = d[5] + 1 end
  end
end
F[139] = flashAnim(0)                        -- SHAKE_FLASH_YELLOW_FAST
F[140] = flashAnim(1)                        -- SHAKE_FLASH_YELLOW
F[141] = flashAnim(2)                        -- SHAKE_FLASH_YELLOW_SLOW

-- ShakeGlow (red 0 / green 1 / blue 2 in data[1]) -----------------------------
local GLOW = { [0] = RGB.red, [1] = RGB.green, [2] = RGB.blue }
local function glowAnim(color, d0, d4)
  return function(s)
    local d = s.d
    if d[2] == 0 then d[0], d[5], d[4], d[3], d[1] = d0, 0, d4, 0, color end
    if d[2] % 2 == 0 then                                    -- ShakeGlow_Blend
      if d[2] > 127 then blend(s, 0, RGB.red) wait(s)
      else d[6] = Sin(d[2], 12) blend(s, d[6], GLOW[d[1]] or RGB.red) end
    end
    if d[2] >= idiv(128 - d[0] * d[4], 2) and d[3] < d[4] then   -- ShakeGlow_Move
      tryFlipX(s)
      if d[5] > d[0] then
        d[3] = d[3] + 1
        if d[3] < d[4] then d[5] = 0 end
        s.x2 = 0
      else
        local sign = 1 - (d[3] % 2) * 2
        s.x2 = sign * Sin(idiv(d[5] * 384, d[0]) % 256, 6)
        d[5] = d[5] + 1
      end
      tryFlipX(s)
    end
    d[2] = d[2] + 1
  end
end
F[142] = glowAnim(0, 10, 2)                  -- SHAKE_GLOW_RED_FAST
F[143] = glowAnim(0, 20, 1)                  -- SHAKE_GLOW_RED
F[144] = glowAnim(0, 80, 1)                  -- SHAKE_GLOW_RED_SLOW
F[145] = glowAnim(1, 10, 2)                  -- SHAKE_GLOW_GREEN_FAST
F[146] = glowAnim(1, 20, 1)                  -- SHAKE_GLOW_GREEN
F[147] = glowAnim(1, 80, 1)                  -- SHAKE_GLOW_GREEN_SLOW
F[148] = glowAnim(2, 10, 2)                  -- SHAKE_GLOW_BLUE_FAST
F[149] = glowAnim(2, 20, 1)                  -- SHAKE_GLOW_BLUE
F[150] = glowAnim(2, 80, 1)                  -- SHAKE_GLOW_BLUE_SLOW

BackAnim.FUNCS = F

-- ---------------------------------------------------------------------------
-- running one
-- ---------------------------------------------------------------------------

-- every frame of ANIM_* `id` as { x2, y2, xs, ys, rot, coeff, color }, or nil
function BackAnim.frames(id)
  local fn = F[id]
  if not fn then return nil end
  -- Task_HandleMonAnimation: data[] cleared, data[1] = sDontFlip = TRUE
  local s = { d = { [0] = 0, 1, 0, 0, 0, 0, 0, 0 }, x2 = 0, y2 = 0, xs = 256, ys = 256, rot = 0, coeff = 0, cb = fn }
  local out = {}
  for f = 1, BackAnim.MAX_FRAMES do
    if s.cb == WAIT then break end
    s.cb(s)
    out[f] = { s.x2, s.y2, s.xs, s.ys, s.rot, s.coeff or 0, s.color }
  end
  return out
end

-- the ANIM_* id the cartridge would pick for `mon` (species name), or nil
function BackAnim.animIdFor(data, mon)
  local art = data and data.gen3_e3ds_art
  local back = art and art.backAnims
  if not (back and back.sets and back.ids and back.natureMod and mon) then return nil end
  local c = data.constants or {}
  local order = c.speciesOrder
  local num
  if type(mon.species) == "number" then num = mon.species
  elseif type(order) == "table" then
    for i, sp in ipairs(order) do if sp == mon.species then num = i break end end
  end
  if not num then return nil end
  local set = back.sets[num] or 0
  set = set ~= 0 and set - 1 or 0                            -- GetSpeciesBackAnimSet
  local nature = 0
  if type(mon.personality) == "number" then nature = mon.personality % 25
  elseif mon.nature and type(c.natureOrder) == "table" then
    for i, n in ipairs(c.natureOrder) do if n == mon.nature then nature = i - 1 break end end
  end
  local id = back.ids[set * 3 + (back.natureMod[nature + 1] or 0) + 1]
  return id, set, nature
end

-- a player like src/pokemon/MonAnim's, or nil
function BackAnim.new(data, mon)
  local id = BackAnim.animIdFor(data, mon)
  local frames = id and BackAnim.frames(id)
  if not frames then return nil end
  return setmetatable({
    id = id, frames = frames, mon = mon,
    rec = { delay = 0, id = id, anim = "BACK_" .. id },
    shape = { dur = math.max(1, #frames) },
    paused = true, clock = 0, done = false,
  }, BackAnim)
end

-- built paused; a battle draw's start() must not set it off (the taunt does)
function BackAnim:start() end
function BackAnim:restart()
  self.paused, self.clock, self.done = false, 0, false
end
function BackAnim:update(dt)
  if self.paused or self.done then return end
  self.clock = self.clock + (dt or 0) * 60
  if self.clock >= #self.frames then self.clock, self.done = #self.frames, true end
end
function BackAnim:active() return not (self.paused or self.done) end

local IDENTITY = { dx = 0, dy = 0, sx = 1, sy = 1, rot = 0, alpha = 1 }
BackAnim.IDENTITY = IDENTITY

-- frame f as drawMonAnimated's transform (feet-pivoted)
function BackAnim.toTransform(fr, pic)
  if not fr then return IDENTITY end
  local h = (pic or BackAnim.PIC) / 2
  local xs, ys = fr[3] ~= 0 and fr[3] or 1, fr[4] ~= 0 and fr[4] or 1
  local sx, sy = 256 / xs, 256 / ys
  local rot = -fr[5] * 2 * pi / 65536
  local tf = {
    dx = fr[1] - h * sy * sin(rot),
    dy = fr[2] - h + h * sy * cos(rot),
    sx = sx, sy = sy, rot = rot, alpha = 1,
  }
  if fr[6] and fr[6] > 0 and fr[7] then
    tf.tint = { fr[7][1], fr[7][2], fr[7][3], fr[6] / 16 }
  end
  return tf
end

function BackAnim:transform()
  if self.paused or self.done then return IDENTITY end
  local f = floor(self.clock) + 1
  return BackAnim.toTransform(self.frames[math.min(f, #self.frames)])
end

-- g3send1: the battler's back-animation player, kept on it as its monAnim
-- (BattleState ticks and draws monAnim for either side), rebuilt when another
-- Pokemon stands there; nil when the cache has no back sets, the battler is
-- not the player's, or something else owns monAnim (a Transform's, ...)
function BackAnim.forBattler(data, b)
  if not (b and b.isPlayer and b.mon) then return nil end
  local m = b.monAnim
  if m and getmetatable(m) ~= BackAnim then return nil end
  if m and m.mon == b.mon then return m end
  local anim = BackAnim.new(data, b.mon)
  b.monAnim = anim
  return anim
end

-- g3send1: BattleAnimateBackSprite at a send-out.  The cartridge launches it
-- from the sprite callback on the frame the emerge affine anim has ended;
-- Task_HandleMonAnimation installs the routine on its first run and the
-- sprite steps it from then on, so the first moved frame is one later
-- (clock -1: frame 0 draws the still).  G3SEND1_BACKANIM=0 switches it off.
BackAnim.LAUNCH_DELAY = 1
function BackAnim.sendOut(data, b)
  if os.getenv("G3SEND1_BACKANIM") == "0" then return nil end
  local anim = BackAnim.forBattler(data, b)
  if not anim then return nil end
  anim:restart()
  anim.clock = -BackAnim.LAUNCH_DELAY
  return anim
end

return BackAnim
