-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 135: POLISHED CRYSTAL'S GROUNDING ITEMS, read off the
-- player's ROM (field.gen2RomTables.polishedItems135; Polished only).
--
--   airborne   CheckAirborne_GotAbility: `ld c, a / sub n / ret z` (the held
--              effect that grounds outright -- Iron Ball), the code a Flying
--              type answers (`ld a, k / jr z` after CheckIfUserIsFlyingType),
--              `ld a, c / cp n / ld a, k / jr z` (the held effect that floats --
--              Air Balloon) and `ld a, b / cp n / ld a, k / jr z` (the ability
--              that floats -- Levitate)
--   matchup    CheckTypeMatchup: the move type that asks (`ld a, BATTLE_VAR /
--              call GetBattleVar / cp T`), the held effect and the battle type
--              that skip the Flying check (`cp n / ld d, 1` and `ld a,
--              [wBattleType] / cp n`)
--   boots      SpikesDamage_GotAbility: after the airborne farcall, the item
--              predef's `ld a, b / cp n / pop bc / ret z` (Heavy-Duty Boots
--              skip every hazard)
--   lines      HandleEntryItems' `cp balloon / jr z` arm's `ld hl, text`
--              (announced on arrival) and BattleCommand_posthiteffects'
--              `call CheckAirBalloon / jr nz / ld hl, text` (the pop)
--   speed      GetSpeed: the paralysis arm (`cp ability / ld a, mod / call
--              nz MultiplyAndDivide`) and the item arm (`cp n / ld a, mod /
--              jr z` for the Iron Ball, `ld a, b / cp E / jr nz / ld a, c /
--              cp P / jr nz / ld a, mod` for the choice item's speed variant)
-- Nothing here holds cartridge data; opcode values are the SM83 ISA (and
-- `rst $38 / db n` is the Polished predef call shape).
local H = require("src.import.Gen2Parity133")._h
local byte, sym = H.byte, H.sym

local M = {}

-- the first offset in [a, a + span) where `pat` matches; `false` entries are
-- wildcards, captured in order
local function find(x, bank, a, span, pat)
  for p = a, a + span - 1 do
    local caps, ok = {}, true
    for i, v in ipairs(pat) do
      local b = byte(x, bank, p + i - 1)
      if b == nil then ok = false break end
      if v == false then caps[#caps + 1] = b
      elseif b ~= v then ok = false break end
    end
    if ok then return p, caps end
  end
  return nil
end

local function textOf(x, addr)
  local bt = sym(x, "BattleText")
  if not (bt and addr) or addr < 0x4000 or addr >= 0x8000 then return nil end
  local cm
  local okC, c = pcall(x.readSourceTable, x, "charmap")
  if okC then cm = c end
  local ok, s = pcall(x.decodeGen2TextAt, x, bt.bank, addr, cm, true)
  if ok and type(s) == "string" then
    s = s:gsub("%s+$", "")
    if s ~= "" then return s end
  end
  return nil
end

local function airborne(x, out)
  local s = sym(x, "CheckAirborne_GotAbility")
  if not s then return end
  local b, a = s.bank, s.address
  -- ld c, a / sub n / ret z
  local p, c = find(x, b, a, 16, { 0x4F, 0xD6, false, 0xC8 })
  if p then out.groundEffect = c[1] end
  -- call CheckIfUserIsFlyingType / pop bc / ld a, k / jr z
  local f = sym(x, "CheckIfUserIsFlyingType")
  if f then
    p, c = find(x, b, a, 32, { 0xCD, f.address % 256, math.floor(f.address / 256), 0xC1, 0x3E, false, 0x28 })
    if p then out.flyingCode = c[1] end
  end
  -- ld a, c / cp n / ld a, k / jr z
  p, c = find(x, b, a, 48, { 0x79, 0xFE, false, 0x3E, false, 0x28 })
  if p then out.floatEffect, out.floatCode = c[1], c[2] end
  -- ld a, b / cp n / ld a, k / jr z
  p, c = find(x, b, a, 48, { 0x78, 0xFE, false, 0x3E, false, 0x28 })
  if p then out.floatAbility, out.levitateCode = c[1], c[2] end
end

local function matchup(x, out)
  local s = sym(x, "CheckTypeMatchup")
  local gv = sym(x, "GetBattleVar")
  if not (s and gv) then return end
  local b, a = s.bank, s.address
  local lo, hi = gv.address % 256, math.floor(gv.address / 256)
  -- ld a, BATTLE_VAR_MOVE_TYPE / call GetBattleVar / cp T / jr nz
  local p, c = find(x, b, a, 24, { 0x3E, false, 0xCD, lo, hi, 0xFE, false, 0x20 })
  if p then out.groundType = c[2] end
  -- pop bc / cp n / ld d, 1  (the held effect that drops the Flying check)
  p, c = find(x, b, a, 48, { 0xFE, false, 0x16, 0x01 })
  if p then out.ringEffect = c[1] end
  -- ld a, [wBattleType] / cp n / jr z
  local bt = sym(x, "wBattleType")
  if bt then
    p, c = find(x, b, a, 48, { 0xFA, bt.address % 256, math.floor(bt.address / 256), 0xFE, false, 0x28 })
    if p then out.inverseBattleType = c[1] end
  end
end

local function boots(x, out)
  local s = sym(x, "SpikesDamage_GotAbility")
  if not s then return end
  -- rst $38 / db n / ld a, b / cp E / pop bc / ret z
  local p, c = find(x, s.bank, s.address, 32, { 0xFF, false, 0x78, 0xFE, false, 0xC1, 0xC8 })
  if p then out.bootsEffect = c[2] end
end

local function lines(x, out)
  local std = sym(x, "StdBattleTextbox", "StdBattleTextBox")
  if not std then return end
  local slo, shi = std.address % 256, math.floor(std.address / 256)
  local e = sym(x, "HandleEntryItems.air_balloon", "HandleEntryItems")
  if e then
    local p, c = find(x, e.bank, e.address, 40, { 0x21, false, false, 0xCD, slo, shi })
    if p then out.notifyText = textOf(x, c[1] + c[2] * 256) end
  end
  local ph, cb = sym(x, "BattleCommand_posthiteffects"), sym(x, "CheckAirBalloon")
  if ph and cb then
    local p, c = find(x, ph.bank, ph.address, 120,
      { 0xCD, cb.address % 256, math.floor(cb.address / 256), 0x20, false, 0x21, false, false, 0xCD, slo, shi })
    if p then out.popText = textOf(x, c[2] + c[3] * 256) end
  end
end

local function speed(x, out)
  local s = sym(x, "GetSpeed")
  if not s then return end
  local b, a = s.bank, s.address
  -- the paralysis arm: cp ability / ld a, mod / call nz MultiplyAndDivide
  local p, c = find(x, b, a, 64, { 0xFE, false, 0x3E, false, 0xC4 })
  if p then out.parAbility, out.parMod = c[1], c[2] end
  -- the item arm, ground effect: cp n / ld a, mod / jr z
  if out.groundEffect then
    p, c = find(x, b, a, 120, { 0xFE, out.groundEffect, 0x3E, false, 0x28 })
    if p then out.groundSpeedMod = c[1] end
  end
  -- the choice item: ld a, b / cp E / jr nz / ld a, c / cp P / jr nz / ld a, mod
  p, c = find(x, b, a, 120, { 0x78, 0xFE, false, 0x20, false, 0x79, 0xFE, false, 0x20, false, 0x3E, false })
  if p then out.choiceEffect, out.choiceParam, out.choiceSpeedMod = c[1], c[3], c[5] end
end

local function polishedItems135(x)
  if x.version ~= "polishedcrystal" then return nil end
  local out = {}
  for _, f in ipairs({ airborne, matchup, boots, lines, speed }) do pcall(f, x, out) end
  if not (out.floatEffect and out.groundEffect) then return nil end
  return out
end

-- ===================================================================== PRISM
-- prismAbilities135 (Prism only):
--   klutz      GetItemHeldEffect: `ld a, [de] / cp n / jr z, SetBCToZero` --
--              the holder's ability that makes every held effect none
--   moldBreaker GetAbility_CheckMoldBreaker: `cp n / jr z` on the other side's
--              ability, then `ld hl, list` -- the FF-ended list of abilities
--              that count as none against it
--   innerFocus CheckPlayerTurn's flinch arm: `res 3, [hl] / call
--              GetPlayerAbility / cp n / ld hl, FlinchedText / jr z, X`; X's
--              `ld hl, text / call StdBattleTextBox` (the move goes ahead)
--   unburden   UseOpponentItem / BattleCommand_Thief: `call GetTargetAbility /
--              cp n` then `ld a, var / call GetBattleVarAddr / set k, [hl]`;
--              GetSpeed's `ld a, var' / call GetBattleVar / bit k, a / jr z /
--              sla b / rl c` (speed x2)
--   pickup     CheckPickup: the ability (`call CalcMonAbility / pop de / cp n`),
--              the chance (`call RandomPercentage / cp n / jr nc`), the
--              cumulative percentage rows (`ld hl, t / inc hl / cp [hl] / jr
--              nc`), the item rows (`ld bc, n / ... / ld hl, items / rst
--              AddNTimes`), the level column (`ld a, MON_LEVEL / call
--              GetPartyParam / dec a / call SimpleDivide`) and the line
--   accuracy   BattleCommand_CheckHit's hit chance: `ld a, 6 / add b / sub c`
--              clamped to the ratio rows (`ld hl, rows / ... / ld c, [hl+] /
--              ld b, [hl]`), Tangled Feet (`cp n / jr nz / ld a, var / call
--              GetBattleVar / bit 7, a / jr z / sla b`), the weather evasion
--              rows (`ld hl, t / ld a, [hl+] / cp $ff`), the held effect that
--              takes x4/5 (`cp n / call z, X`), the user's two abilities
--              (`cp H / jr z / cp C / ret nz`; their arms' shift-and-add shapes
--              checked against x13/10 and x4/5), Keen Eye's clamp (`cp n /
--              ret nz / ld a, c / cp 7 / ret c / ld c, 7`)
local function bytesAt(x, bank, a, n)
  local out = {}
  for i = 0, n - 1 do out[#out + 1] = byte(x, bank, a + i) end
  return out
end

local function lohi(w) return w % 256, math.floor(w / 256) end

local function prismText(x, addr)
  return H.battleText(x, addr)
end

local function prismKlutz(x, out)
  local s = sym(x, "GetItemHeldEffect")
  if not s then return end
  local p, c = find(x, s.bank, s.address, 6, { 0x1A, 0xFE, false, 0x28 })
  if p then out.klutz = c[1] end
end

local function prismMoldBreaker(x, out)
  local s = sym(x, "GetAbility_CheckMoldBreaker")
  if not s then return end
  local p, c = find(x, s.bank, s.address, 4, { 0xFE, false, 0x28 })
  if not p then return end
  local id = c[1]
  local q, d = find(x, s.bank, s.address, 16, { 0x21, false, false, 0x2A, 0xFE, 0xFF })
  if not q then return end
  local a = d[1] + d[2] * 256
  local list = {}
  for i = 0, 63 do
    local v = byte(x, s.bank, a + i)
    if v == nil or v == 0xFF then break end
    list[#list + 1] = v
  end
  out.moldBreaker = { ability = id, list = list }
end

local function prismInnerFocus(x, out)
  local gp, std = sym(x, "GetPlayerAbility"), sym(x, "StdBattleTextBox", "StdBattleTextbox")
  local ct = sym(x, "CheckPlayerTurn")
  if not (gp and std) then return end
  local bank = ct and ct.bank or 0x0D
  local lo, hi = lohi(gp.address)
  local slo, shi = lohi(std.address)
  -- search the battle core bank for the arm
  local base = ct and ct.address or 0x4000
  local p, c = find(x, bank, base, 0x400, { 0xCB, 0x9E, 0xCD, lo, hi, 0xFE, false, 0x21, false, false, 0x28, false })
  if not p then return end
  local target = p + 12 + (c[4] > 127 and c[4] - 256 or c[4])
  local q, d = find(x, bank, target, 1, { 0x21, false, false, 0xCD, slo, shi })
  if not q then return end
  out.innerFocus = { ability = c[1], text = prismText(x, d[1] + d[2] * 256) }
end

local function prismUnburden(x, out)
  local uo, gt, gva, gv = sym(x, "UseOpponentItem"), sym(x, "GetTargetAbility"), sym(x, "GetBattleVarAddr"), sym(x, "GetBattleVar")
  local gs = sym(x, "GetSpeed")
  if not (uo and gt and gva and gv and gs) then return end
  local tl, th = lohi(gt.address)
  local al, ah = lohi(gva.address)
  local p, c = find(x, uo.bank, uo.address, 80, { 0xCD, tl, th, 0xFE, false, 0xC0, 0x3E, false, 0xCD, al, ah, 0xCB, false })
  if not p then return end
  local setOp = c[3]
  if setOp < 0xC6 or setOp % 8 ~= 6 then return end
  local bitN = math.floor((setOp - 0xC0) / 8)
  -- GetSpeed reads the user's own copy of that substatus: bit k, a / jr z / sla b / rl c
  local vl, vh = lohi(gv.address)
  local q, d = find(x, gs.bank, gs.address, 40, { 0x3E, false, 0xCD, vl, vh, 0xCB, 0x47 + 8 * bitN, 0x28, false, 0xCB, 0x20, 0xCB, 0x11 })
  if not q then return end
  out.unburden = { ability = c[1], bit = bitN, speedMul = 2 }
end

local function prismPickup(x, out)
  local s = sym(x, "CheckPickup")
  local rp = sym(x, "RandomPercentage")
  local std = sym(x, "StdBattleTextBox", "StdBattleTextbox")
  if not (s and rp and std) then return end
  local b, a = s.bank, s.address
  local cm = sym(x, "CalcMonAbility")
  local P = {}
  if cm then
    local l, h = lohi(cm.address)
    local p, c = find(x, b, a, 64, { 0xCD, l, h, 0xD1, 0xFE, false, 0x20 })
    if p then P.ability = c[1] end
  end
  local rl, rh = lohi(rp.address)
  local p, c = find(x, b, a, 64, { 0xCD, rl, rh, 0xFE, false, 0x30 })
  if p then P.chance = c[1] end
  -- the cumulative rows: ld hl, t / inc hl / cp [hl] / jr nc
  p, c = find(x, b, a, 96, { 0x21, false, false, 0x23, 0xBE, 0x30 })
  if p then
    local t = c[1] + c[2] * 256 + 1
    local rows = {}
    for i = 0, 31 do
      local v = byte(x, b, t + i)
      if v == nil then break end
      rows[#rows + 1] = v
      if v >= 100 then break end
    end
    P.thresholds = rows
  end
  -- ld bc, n / ld a, l / sub lo(t) / ld hl, items / rst AddNTimes
  p, c = find(x, b, a, 120, { 0x01, false, 0x00, 0x7D, 0xD6, false, 0x21, false, false, 0xDF })
  if p and P.thresholds then
    local stride = c[1]
    local base = c[3] + c[4] * 256
    local rows = {}
    for r = 0, #P.thresholds - 1 do
      rows[r + 1] = bytesAt(x, b, base + r * stride, stride)
    end
    P.items = rows
    P.levelStep = stride
  end
  local sl, sh = lohi(std.address)
  p, c = find(x, b, a, 160, { 0x21, false, false, 0xCD, sl, sh })
  if p then P.text = prismText(x, c[1] + c[2] * 256) end
  if P.ability and P.chance and P.thresholds and P.items then out.pickup = P end
end

-- the two user-ability arms' shapes (SM83 instruction encodings, not ROM data):
-- x13/10  ld h,b / ld l,c / add hl,hl x2 / push hl / add hl,hl / add hl,bc /
--         pop bc / add hl,bc / ld b,h / ld c,l / sla e / rl d / ld h,d /
--         ld l,e / add hl,hl x2 / add hl,de / ld d,h / ld e,l / ret
-- x4/5    ld l,c / ld h,b / add hl,hl x2 / ld b,h / ld c,l / ld l,e / ld h,d /
--         add hl,hl x2 / add hl,de / ld d,h / ld e,l / ret
local SHAPE_13_10 = { 0x60, 0x69, 0x29, 0x29, 0xE5, 0x29, 0x09, 0xC1, 0x09, 0x44, 0x4D, 0xCB, 0x23,
  0xCB, 0x12, 0x62, 0x6B, 0x29, 0x29, 0x19, 0x54, 0x5D, 0xC9 }
local SHAPE_4_5 = { 0x69, 0x60, 0x29, 0x29, 0x44, 0x4D, 0x6B, 0x62, 0x29, 0x29, 0x19, 0x54, 0x5D, 0xC9 }

local function prismAccuracy(x, out)
  local s = sym(x, "BattleCommand_CheckHit")
  local gt, gv, go = sym(x, "GetTargetAbility"), sym(x, "GetBattleVar"), sym(x, "GetOpponentItem")
  local gu = sym(x, "GetUserAbility_IgnoreMoldBreaker")
  if not (s and gt and gv and go and gu) then return end
  local b, a = s.bank, s.address
  local A = {}
  -- ld a, 6 / add b / sub c / jr nc / xor a / cp 13 / jr c / ld a, 12
  local p, c = find(x, b, a, 0x200, { 0x3E, false, 0x80, 0x91, 0x30, 0x01, 0xAF, 0xFE, false, 0x38, 0x02, 0x3E, false })
  if not p then return end
  A.neutral, A.maxIndex = c[1], c[3]
  -- Keen Eye: the call just before
  local q, d = find(x, b, p - 3, 1, { 0xCD, false, false })
  if q then
    local k = d[1] + d[2] * 256
    local ul, uh = lohi(gu.address)
    local r, e = find(x, b, k, 1, { 0xCD, ul, uh, 0xFE, false, 0xC0, 0x79, 0xFE, false, 0xD8, 0x0E, false })
    if r and e[2] == e[3] then A.keenEye, A.keenEyeClamp = e[1], e[2] end
  end
  p, c = find(x, b, p, 16, { 0x4F, 0x21, false, false, 0x06, 0x00, 0x09, 0x09, 0x2A, 0x4F, 0x46 })
  if not p then return end
  local rows = {}
  local t = c[1] + c[2] * 256
  for i = 0, A.maxIndex do
    rows[#rows + 1] = { byte(x, b, t + 2 * i), byte(x, b, t + 2 * i + 1) }
  end
  A.ratios = rows
  local tl, th = lohi(gt.address)
  local vl, vh = lohi(gv.address)
  -- Tangled Feet
  p, c = find(x, b, p, 32, { 0xCD, tl, th, 0xFE, false, 0x20, false, 0x3E, false, 0xCD, vl, vh, 0xCB, false, 0x28, 0x02, 0xCB, 0x20 })
  if p and c[4] >= 0x47 and c[4] <= 0x7F and c[4] % 8 == 7 then
    A.tangledFeet = c[1]
    A.confusedBit = math.floor((c[4] - 0x47) / 8)
  end
  -- the weather evasion rows: ld hl, t / ld a, [hl+] / cp $ff
  p, c = find(x, b, a, 0x300, { 0xD5, 0xCD, tl, th, 0x57, 0x21, false, false, 0x2A, 0xFE, 0xFF })
  if p then
    local w = c[1] + c[2] * 256
    local list = {}
    for i = 0, 15 do
      local ab = byte(x, b, w + 2 * i)
      if ab == nil or ab == 0xFF then break end
      list[#list + 1] = { ability = ab, weather = byte(x, b, w + 2 * i + 1) }
    end
    A.weatherEvasion = list
    -- its arm: sla c x2 (x4) / ld a, b / add a,a x2 / add b (x5)
    local r = find(x, b, p, 48, { 0xCB, 0x21, 0xCB, 0x21, 0x78, 0x87, 0x87, 0x80, 0x47 })
    if r then A.weatherMod = { 4, 5 } end
  end
  -- the held effect: call GetOpponentItem / ld a, b / pop de / pop bc / cp n / call z, X
  local ol, oh = lohi(go.address)
  p, c = find(x, b, a, 0x300, { 0xCD, ol, oh, 0x78, 0xD1, 0xC1, 0xFE, false, 0xCC, false, false })
  if p then
    local arm = c[2] + c[3] * 256
    local ok = true
    for i, v in ipairs(SHAPE_4_5) do if byte(x, b, arm + i - 1) ~= v then ok = false break end end
    if ok then A.itemEffect, A.itemMod = c[1], { 4, 5 } end
    -- the user's ability arms: call GetUserAbility_IgnoreMoldBreaker / call Y
    local ul, uh = lohi(gu.address)
    local r, e = find(x, b, p + 11, 4, { 0xCD, ul, uh, 0xCD, false, false })
    if r then
      local y = e[1] + e[2] * 256
      -- cp H / jr z, h / cp C / ret nz / <x13/10>
      local u, f = find(x, b, y, 1, { 0xFE, false, 0x28, false, 0xFE, false, 0xC0 })
      if u then
        local okC = true
        for i, v in ipairs(SHAPE_13_10) do if byte(x, b, y + 7 + i - 1) ~= v then okC = false break end end
        if okC then A.compoundEyes, A.compoundMod = f[3], { 13, 10 } end
        -- Hustle's arm: ld a, var / call GetBattleVar / and mask / ret nz / <x4/5>
        local hA = y + 4 + (f[2] > 127 and f[2] - 256 or f[2])
        local hv, hd = find(x, b, hA, 1, { 0x3E, false, 0xCD, vl, vh, 0xE6, false, 0xC0 })
        if hv then
          local okH = true
          for i, v in ipairs(SHAPE_4_5) do if byte(x, b, hA + 8 + i - 1) ~= v then okH = false break end end
          if okH then A.hustle, A.hustleMask, A.hustleMod = f[1], hd[2], { 4, 5 } end
        end
      end
    end
  end
  -- the roll: call BattleRandomPercentage / cp h / ret c (percent out of 100)
  local brp = sym(x, "BattleRandomPercentage")
  if brp then
    local l, h = lohi(brp.address)
    if find(x, b, a, 0x80, { 0xCD, l, h, 0xBC, 0xD8 }) then A.percentRoll = true end
  end
  if A.percentRoll and A.ratios and #A.ratios == A.maxIndex + 1 then out.accuracy = A end
end

local function prismAbilities135(x)
  if x.version ~= "prism" then return nil end
  local out = {}
  for _, f in ipairs({ prismKlutz, prismMoldBreaker, prismInnerFocus, prismUnburden, prismPickup, prismAccuracy }) do
    pcall(f, x, out)
  end
  -- the ability-line texts this round needs (BattleText labels)
  local t = {}
  for _, k in ipairs({ "AbilityStatUpText", "AbilityStatDropText", "InnerFocusText", "MonPickedUpPickupItem" }) do
    local s = sym(x, k)
    if s then
      local ok, v = pcall(H.prismText, x, s.bank, s.address)
      if ok and v then t[k] = v end
    end
  end
  if next(t) then out.texts = t end
  return next(out) and out or nil
end

function M.register(T)
  T.readers.polishedItems135 = polishedItems135
  T.readers.prismAbilities135 = prismAbilities135
end

M._polishedItems135 = polishedItems135
M._prismAbilities135 = prismAbilities135
M._find = find
return M
