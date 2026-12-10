-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 134: THE REST OF PRISM'S ABILITIES, read off the player's ROM
-- (field.gen2RomTables.prismAbilities134; Prism only).
--
--   residual   EndTurn_ResidualDamage's ability arms: the one that rolls
--              BattleRandomPercentage (`cp k / jr nc`) and clears the status
--              before the poison / burn bite (Shed Skin), the one whose arm
--              swaps the poison line for its own and heals instead (Poison
--              Heal, `ld hl, text / ld de, 0`), the one that halves the burn
--              (`srl b / rr c`, Heatproof); the max-HP fraction they share
--   weather    HandleWeather's ability arms, per weather (`cp W / jr z` on
--              GetWeatherAfterAbilities, `cp 4 / jr nz` on the hail check):
--              which Get<n>MaxHP, Restore or Subtract, the full-HP check, the line
--   moody      BattleCommand_Moody: how many stats it picks (`and n / jr z /
--              dec a` -- 1..n, less one), which pick goes down and which go up
--              (the order of its StatDown / StatUp calls), and the ability
--              DoStatUpMessage prints the plain line for (`cp n / jp z`)
--   stats      SimpleAndContraryCheck's two abilities; DoStatDownMessage's
--              Competitive (`cp n / ret nz` then the StatUp command it runs,
--              whose `ld b, n` is stat | amount)
--   noGuard    BattleCommand_CheckHit's `ld a, [wPlayerAbility] / cp n / ret z`
--   crit       BattleCommand_Critical: the stage each source adds (count of
--              `inc c`), the high-crit move list, the ability that adds one,
--              the stage that always lands (`cp n / jr nc`) and the BattleRandom
--              masks below it; BattleCommand_DamageCalc's crit bit and the
--              ability that sets the other one (`cp n / jr nz / set 5`)
--   stab       BattleCommand_TypeMatchup's STAB arm: the ability that `inc`s
--              the damage exponent (x2) instead of AddHalfDamage, the one whose
--              arm multiplies by five and `dec`s it (x5/2) inside RegionCheck's
--              first region, and RegionCheck's landmark thresholds
--   matchup    the ability that doubles a not-very-effective hit (`inc`), the
--              one that cuts a super-effective one (`dec / dec / jp Triple...`)
--   scrappy    GetTypeMatchupFromBitArray: the defending type the immunity is
--              lifted for (`ld a, e / cp T`) and the ability (`cp n / jr nz`)
--   steadfast  CheckPlayerTurn's flinch arm: `cp n / jr nz / ld [..], a / call
--              DoSpeedUpCommandWithStatUpMessage`, and that command's `ld b, n`
--   leafGuard  LeafGuardActive's ability and weather, and the status commands
--              that call it
--   power      AbilityBasePowerBoosts and FlashFireBuff KEPT AS CODE with every
--              routine they reach (src/core/Sm83Lite133.lua runs them over the
--              move power fraction), wPlayerMoveStruct's power byte, the move
--              power fraction's three bytes, CheckOppositeGender's address, and
--              each move's Moves row (what GetBattleVar hands those routines)
-- Nothing here holds cartridge data; opcode values are the SM83 ISA, and the
-- move-struct order is the Moves row's own.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym, decode, labelOf = H.byte, H.word, H.sym, H.decode, H.labelOf

local M = {}

local function std(x) return sym(x, "StdBattleTextBox", "StdBattleTextbox") end

-- the instructions from a, following unconditional local jumps, up to a stop
local function path(x, bank, a, cap)
  local out, seen = {}, {}
  for _ = 1, cap or 40 do
    if seen[a] then break end
    seen[a] = true
    local d = decode(x, bank, a, 1, true)[1]
    if not d then break end
    out[#out + 1] = d
    if d.op == 0x18 then
      local r = d.b1
      a = d.pc + 2 + (r > 127 and r - 256 or r)
    elseif d.op == 0xC3 and d.w and d.w >= 0x4000 and not labelOf(x, bank, d.w, "^Std") then
      local l = labelOf(x, bank, d.w) or ""
      if l:find("^Get%a+MaxHP") or l:find("HPFrom") or l:find("^Restore") then break end
      a = d.w
    elseif d.op == 0xC9 or d.op == 0xC3 or d.op == 0xE9 then
      break
    else
      a = d.pc + d.n
    end
  end
  return out
end

local function rel(d)
  local r = d.b1
  return d.pc + 2 + (r > 127 and r - 256 or r)
end

-- what an arm does: the max-HP fraction, heal or hurt, the full-HP check,
-- the line it prints
local DIV = { Eighth = 8, Sixteenth = 16, Quarter = 4, Half = 2, Third = 3 }
local function arm(x, bank, a)
  local s = std(x)
  local out = {}
  local lastHL
  for _, d in ipairs(path(x, bank, a, 30)) do
    if d.op == 0x21 then lastHL = d.w end
    if d.op == 0xCD or d.op == 0xC3 then
      local l = labelOf(x, bank, d.w) or ""
      local n = l:match("^Get(%a+)MaxHP$")
      if n and DIV[n] then out.div = DIV[n] end
      if l == "CheckFullHP" then out.fullCheck = true end
      if l:find("^RestoreUserHP") then out.heal = true end
      if l:find("^SubtractHPFromUser") then out.hurt = true end
      if s and d.w == s.address and lastHL then out.text = H.battleText(x, lastHL) break end
    end
  end
  return out
end

-- ------------------------------------------------------------- residual
local function residual(x)
  local r, gab, brp = sym(x, "EndTurn_ResidualDamage"), sym(x, "GetUserAbility_IgnoreMoldBreaker"), sym(x, "BattleRandomPercentage")
  if not (r and gab) then return nil end
  local d = decode(x, r.bank, r.address, 160, true)
  local out = {}
  for i, o in ipairs(d) do
    if o.op == 0xCD and o.w == gab.address and d[i + 1] and d[i + 1].op == 0xFE and d[i + 2] then
      local id, br = d[i + 1].b1, d[i + 2]
      -- the arm taken when it is this ability
      local eq = (br.op == 0x20) and (br.pc + br.n) or ((br.op == 0x28) and rel(br) or nil)
      if eq then
        local p = path(x, r.bank, eq, 14)
        local roll, pct, hl, hlde, halve
        for k, q in ipairs(p) do
          if q.farAddr and brp and q.farAddr == brp.address then roll = true end
          if roll and q.op == 0xFE and not pct then pct = q.b1 end
          if q.op == 0x21 and not hl then hl = q.w; if p[k + 1] and p[k + 1].op == 0x11 and p[k + 1].w == 0 then hlde = true end end
          if q.op == 0xCB and q.b1 == 0x38 and p[k + 1] and p[k + 1].op == 0xCB and p[k + 1].b1 == 0x19 then halve = true end
        end
        if roll and pct and not out.shedSkin then
          local a = arm(x, r.bank, eq)
          out.shedSkin = { ability = id, pct = pct, text = a.text }
        elseif hlde and not out.poisonHeal then
          out.poisonHeal = { ability = id, text = H.battleText(x, hl) }
        elseif halve and not out.heatproof then
          out.heatproof = { ability = id }
        end
      end
    end
    -- the poison / burn bite: the first Get<n>MaxHP after the lines
    if (o.op == 0xCD) and not out.div then
      local l = labelOf(x, r.bank, o.w) or ""
      local n = l:match("^Get(%a+)MaxHP$")
      if n and DIV[n] and out.poisonHeal then out.div = DIV[n] end
    end
  end
  return next(out) and out or nil
end

-- -------------------------------------------------------------- weather
-- HandleWeather's dispatch: `call GetWeatherAfterAbilities / cp W / jr z, arm`
local function weather(x)
  local h, gw, gab = sym(x, "HandleWeather"), sym(x, "GetWeatherAfterAbilities"), sym(x, "GetUserAbility_IgnoreMoldBreaker")
  if not (h and gw and gab) then return nil end
  local d = decode(x, h.bank, h.address, 220, true)
  local arms = {}
  for i, o in ipairs(d) do
    if o.op == 0xCD and o.w == gw.address then
      -- the per-battler dispatch: the chain of `cp W / jr z` after it
      local k = i + 1
      while d[k] and d[k].op == 0xFE and d[k + 1] do
        local w, br = d[k].b1, d[k + 1]
        if br.op == 0x28 then arms[#arms + 1] = { start = rel(br), weathers = { w } }
        elseif br.op == 0xC0 then
          -- `cp W / ret nz`: the fall-through is W's arm (and the last jr z's)
          local last = arms[#arms]
          if last and last.start == br.pc + 1 then last.weathers[#last.weathers + 1] = w
          else arms[#arms + 1] = { start = br.pc + 1, weathers = { w } } end
        end
        k = k + 2
      end
    end
  end
  if #arms == 0 then return nil end
  table.sort(arms, function(p, q) return p.start < q.start end)
  local function armOf(pc)
    local best
    for _, a in ipairs(arms) do if a.start <= pc then best = a end end
    return best
  end
  local out = {}
  for i, o in ipairs(d) do
    if o.op == 0xCD and o.w == gab.address and d[i + 1] and d[i + 1].op == 0xFE and d[i + 2] then
      local id, br = d[i + 1].b1, d[i + 2]
      local eq = (br.op == 0x20 or br.op == 0xC0) and (br.pc + br.n) or ((br.op == 0x28) and rel(br) or nil)
      local a = armOf(o.pc)
      if eq and a then
        local w = a.weathers[1]
        -- the sand / hail arm splits on `ld a, [wWeather] / cp W / jr nz`
        if #a.weathers > 1 then
          for k = i - 1, 1, -1 do
            local q = d[k]
            if q.pc < a.start then break end
            if q.op == 0xFE and d[k + 1] and d[k + 1].op == 0x20 then w = q.b1 break end
          end
        end
        local r = arm(x, h.bank, eq)
        -- an arm-wide full-HP check ahead of the ability compare
        for k = i - 1, 1, -1 do
          local q = d[k]
          if q.pc < a.start then break end
          local l = q.op == 0xCD and labelOf(x, h.bank, q.w) or ""
          if l == "CheckFullHP" then r.fullCheck = true end
        end
        if (r.heal or r.hurt) and r.div then
          out[#out + 1] = { ability = id, weather = w, div = r.div, heal = r.heal or nil, hurt = r.hurt or nil,
            fullCheck = r.fullCheck or nil, text = r.text }
        end
      end
    end
  end
  return #out > 0 and out or nil
end

-- ---------------------------------------------------------------- moody
local function moody(x)
  local m, down, up = sym(x, "BattleCommand_Moody"), sym(x, "BattleCommand_StatDown"), sym(x, "BattleCommand_StatUp")
  if not (m and down and up) then return nil end
  local d = decode(x, m.bank, m.address, 40, true)
  local picker, picks, order = nil, 0, {}
  for _, o in ipairs(d) do
    if o.op == 0xCD and o.w == down.address then order[#order + 1] = "down"
    elseif o.op == 0xCD and o.w == up.address then order[#order + 1] = "up"
    elseif o.op == 0xCD and o.w >= 0x4000 and not labelOf(x, m.bank, o.w) then
      picker = picker or o.w
      if o.w == picker then picks = picks + 1 end
    end
    if o.op == 0xC9 then break end
  end
  if not picker or #order == 0 then return nil end
  -- the picker: BattleRandom / and n / jr z (retry) / dec a / cp b / jr z / cp c / jr z
  local p = decode(x, m.bank, picker, 10, true)
  local mask
  for i, o in ipairs(p) do
    if o.op == 0xE6 and p[i + 1] and p[i + 1].op == 0x28 and p[i + 2] and p[i + 2].op == 0x3D then mask = o.b1 end
  end
  if not mask then return nil end
  -- the skeleton read above: three picks into b, c, then b again; the third
  -- (b) goes down, then the first (b, popped) and the second (`ld b, c`) up
  if not (picks == 3 and #order == 3 and order[1] == "down" and order[2] == "up" and order[3] == "up") then return nil end
  local out = { statCount = mask, downPick = 3, upPicks = { 1, 2 } }
  -- DoStatUpMessage: `ld a, [wAbility..] / and a / jr z / cp n / jp z, BattleTextBox`
  local du = sym(x, "DoStatUpMessage")
  if du then
    for i, o in ipairs(decode(x, du.bank, du.address, 14, true)) do
      local n = decode(x, du.bank, du.address, 14, true)[i + 1]
      if o.op == 0xFE and n and n.op == 0xCA then out.plainLines = o.b1 break end
    end
  end
  return out
end

-- ----------------------------------------------------------------- stats
local function stats(x)
  local s = sym(x, "SimpleAndContraryCheck")
  if not s then return nil end
  local d = decode(x, s.bank, s.address, 8, true)
  local out = {}
  -- `cp S / jr nz / bit 4, b / set 4, b / jr z / set 5, b / cp C`
  if d[1] and d[1].op == 0xFE and d[2] and d[2].op == 0x20 and d[3] and d[3].op == 0xCB and d[3].b1 == 0x60
     and d[4] and d[4].op == 0xCB and d[4].b1 == 0xE0 and d[6] and d[6].op == 0xCB and d[6].b1 == 0xE8 then
    out.simple = d[1].b1
    if d[7] and d[7].op == 0xFE then out.contrary = d[7].b1 end
  end
  -- Competitive: DoStatDownMessage `call GetTargetAbility_IgnoreMoldBreaker / cp n / ret nz`, then the StatUp command
  local dd = sym(x, "DoStatDownMessage")
  local gt = sym(x, "GetTargetAbility_IgnoreMoldBreaker")
  if dd and gt then
    local e = decode(x, dd.bank, dd.address, 20, true)
    for i, o in ipairs(e) do
      if o.op == 0xCD and o.w == gt.address and e[i + 1] and e[i + 1].op == 0xFE and e[i + 2] and e[i + 2].op == 0xC0 then
        local id = e[i + 1].b1
        for k = i + 3, #e do
          local q = e[k]
          if q.op == 0xCD then
            local l = labelOf(x, dd.bank, q.w) or ""
            if l:find("^BattleCommand_%a+Up%d?$") then
              local c = decode(x, dd.bank, q.w, 1, true)[1]
              if c and c.op == 0x06 then
                out.competitive = { ability = id, stat = c.b1 % 16, stages = math.floor(c.b1 / 16) + 1 }
              end
              break
            end
          end
        end
        break
      end
    end
  end
  return next(out) and out or nil
end

-- -------------------------------------------------------------- noGuard
local function noGuard(x)
  local c = sym(x, "BattleCommand_CheckHit")
  if not c then return nil end
  local d = decode(x, c.bank, c.address, 14, true)
  for i, o in ipairs(d) do
    if o.op == 0xFA and d[i + 1] and d[i + 1].op == 0xFE and d[i + 2] and d[i + 2].op == 0xC8
       and d[i + 3] and d[i + 3].op == 0xFA and d[i + 4] and d[i + 4].op == 0xFE and d[i + 4].b1 == d[i + 1].b1 then
      return d[i + 1].b1
    end
  end
  return nil
end

-- ------------------------------------------------------------------ crit
local function crit(x)
  local c = sym(x, "BattleCommand_Critical")
  local isa, gua = sym(x, "IsInSingularArray"), sym(x, "GetUserAbility")
  if not (c and isa and gua) then return nil end
  local d = decode(x, c.bank, c.address, 60, true)
  local out = {}
  local function incs(k)
    local n = 0
    while d[k] and d[k].op == 0x0C do n = n + 1 k = k + 1 end
    return n
  end
  for i, o in ipairs(d) do
    -- Focus Energy: `bit n, a / jr z / inc c ...`
    if o.op == 0xCB and o.b1 >= 0x40 and o.b1 < 0x80 and d[i + 1] and d[i + 1].op == 0x28 and not out.focusAdd then
      out.focusAdd = incs(i + 2)
    end
    -- the high-crit moves: `ld hl, list / push bc / call IsInSingularArray / pop bc / jr nc / inc c`
    if o.op == 0x21 and d[i + 2] and d[i + 2].op == 0xCD and d[i + 2].w == isa.address and not out.highMoves then
      out.highMoves = {}
      for k = 0, 40 do
        local m = byte(x, c.bank, o.w + k)
        if not m or m == 0xFF then break end
        out.highMoves[#out.highMoves + 1] = m
      end
      out.highAdd = incs(i + 5)
    end
    -- `call GetUserAbility / cp n / jr nz / inc c`
    if o.op == 0xCD and o.w == gua.address and d[i + 1] and d[i + 1].op == 0xFE and d[i + 2] and d[i + 2].op == 0x20 then
      out.ability = d[i + 1].b1
      out.abilityAdd = incs(i + 3)
    end
    -- `ld a, c / cp n / jr nc, always / ld hl, masks`
    if o.op == 0x79 and d[i + 1] and d[i + 1].op == 0xFE and d[i + 2] and d[i + 2].op == 0x30
       and d[i + 3] and d[i + 3].op == 0x21 then
      out.always = d[i + 1].b1
      out.masks = {}
      for k = 0, out.always - 1 do out.masks[k + 1] = byte(x, c.bank, d[i + 3].w + k) end
    end
  end
  if not (out.masks and out.highMoves and out.focusAdd) then return nil end
  -- BattleCommand_DamageCalc: `call GetUserAbility_IgnoreMoldBreaker / cp n / jr nz / set 5, [hl] / jr / set 4, [hl]`
  local dc, gab = sym(x, "BattleCommand_DamageCalc"), sym(x, "GetUserAbility_IgnoreMoldBreaker")
  if dc and gab then
    local e = decode(x, dc.bank, dc.address, 40, true)
    for i, o in ipairs(e) do
      if o.op == 0xCD and o.w == gab.address and e[i + 1] and e[i + 1].op == 0xFE and e[i + 2] and e[i + 2].op == 0x20
         and e[i + 3] and e[i + 3].op == 0xCB and e[i + 5] and e[i + 5].op == 0xCB then
        -- set b, [hl]: b = (cb - 0xC6) / 8
        out.sniper = e[i + 1].b1
        out.sniperBit = math.floor((e[i + 3].b1 - 0xC6) / 8)
        out.critBit = math.floor((e[i + 5].b1 - 0xC6) / 8)
      end
    end
  end
  -- the multiplier the bits stand for: the damage engine counts the two
  -- 2-bit fields (`and $33 / ld c, a / swap c / add c / and 7`) and multiplies
  -- by three (`ld h, b / ld l, c / add hl, hl / add hl, bc`) that many times
  -- while shifting the divisor as often -- (3/2)^count
  local f = sym(x, "PlayerAttackDamage")
  local found = false
  if f then
    for b0 = 0x4000, 0x7FF0 do
      if byte(x, f.bank, b0) == 0xE6 and byte(x, f.bank, b0 + 1) == 0x33 and byte(x, f.bank, b0 + 2) == 0x4F
         and byte(x, f.bank, b0 + 3) == 0xCB and byte(x, f.bank, b0 + 4) == 0x31 and byte(x, f.bank, b0 + 5) == 0x81
         and byte(x, f.bank, b0 + 6) == 0xE6 and byte(x, f.bank, b0 + 7) == 0x07 then
        for k = 8, 40 do
          if byte(x, f.bank, b0 + k) == 0x60 and byte(x, f.bank, b0 + k + 1) == 0x69 and byte(x, f.bank, b0 + k + 2) == 0x29
             and byte(x, f.bank, b0 + k + 3) == 0x09 then found = true break end
        end
        break
      end
    end
  end
  if found and out.critBit then out.factor = { 3, 2 } end
  return out
end

-- ------------------------------------------------------------------ stab
local function stab(x)
  local t = sym(x, "BattleCommand_TypeMatchup")
  local gab, gta = sym(x, "GetUserAbility_IgnoreMoldBreaker"), sym(x, "GetTargetAbility")
  local ahd, tdm = sym(x, "AddHalfDamage"), sym(x, "TripleDamageModifier")
  if not (t and gab and ahd) then return nil end
  local d = decode(x, t.bank, t.address, 220, true)
  local out = {}
  for i, o in ipairs(d) do
    -- `call GetUserAbility_IgnoreMoldBreaker / cp A / jr z / cp N / jr z / call AddHalfDamage / jr join`
    if o.op == 0xCD and o.w == gab.address and d[i + 1] and d[i + 1].op == 0xFE and d[i + 2] and d[i + 2].op == 0x28
       and d[i + 3] and d[i + 3].op == 0xFE and d[i + 4] and d[i + 4].op == 0x28 and d[i + 5] and d[i + 5].op == 0xCD
       and d[i + 5].w == ahd.address and d[i + 6] and d[i + 6].op == 0x18 then
      out.normal = { 3, 2 }
      local join = rel(d[i + 6])
      for _, pair in ipairs({ { d[i + 1].b1, rel(d[i + 2]) }, { d[i + 3].b1, rel(d[i + 4]) } }) do
        local p = path(x, t.bank, pair[2], 60)
        -- `ld hl, exp / inc [hl]` = x2; `add hl, hl` x2 then `add hl, bc` = x5 and `dec [hl]` = /2
        local inc, dec, five, region = 0, 0, false, false
        for k, q in ipairs(p) do
          if q.pc == join then break end
          if q.op == 0x34 then inc = inc + 1 end
          if q.op == 0x35 then dec = dec + 1 end
          if q.op == 0x29 and p[k + 2] and p[k + 2].op == 0x29 and p[k + 4] and p[k + 4].op == 0x09 then five = true end
          if q.farAddr and (labelOf(x, q.farBank % 128, q.farAddr) or "") == "RegionCheck" then region = true end
          if q.op == 0xCD and q.w == ahd.address then break end
        end
        if five and dec == 1 then out.region = { ability = pair[1], factor = { 5, 2 }, needsRegion = region and 0 or nil }
        elseif inc == 1 and dec == 0 and not five then out.doubled = { ability = pair[1], factor = { 2, 1 } } end
      end
    end
    -- the not-very-effective / super-effective tail: `cp 10 / jr c, nve` ...
    if o.op == 0xFE and o.b1 == 0x0A and d[i + 1] and d[i + 1].op == 0x38 then
      local nve = path(x, t.bank, rel(d[i + 1]), 6)
      if nve[1] and nve[1].op == 0xCD and nve[2] and nve[2].op == 0xFE and nve[3] and nve[3].op == 0xC0
         and nve[4] and nve[4].op == 0x21 and nve[5] and nve[5].op == 0x34 then
        out.tinted = { ability = nve[2].b1, factor = { 2, 1 } }
      end
      -- super effective: `call GetTargetAbility / cp n / ret nz / ld hl / dec [hl] / dec [hl] / jp TripleDamageModifier`
      for k = i + 2, math.min(#d, i + 20) do
        local q = d[k]
        if gta and q.op == 0xCD and q.w == gta.address and d[k + 1] and d[k + 1].op == 0xFE and d[k + 2] and d[k + 2].op == 0xC0
           and d[k + 4] and d[k + 4].op == 0x35 and d[k + 5] and d[k + 5].op == 0x35 and d[k + 6] and d[k + 6].op == 0xC3
           and tdm and d[k + 6].w == tdm.address then
          out.solid = { ability = d[k + 1].b1, factor = { 3, 4 } }
          break
        end
      end
    end
  end
  -- RegionCheck: `ld e, 0 / ld hl, thresholds / cp [hl] / ret c / inc e`
  local rc = sym(x, "RegionCheck")
  if rc and out.region then
    for _, o in ipairs(decode(x, rc.bank, rc.address, 10, true)) do
      if o.op == 0x21 then
        out.region.thresholds = {}
        for k = 0, 12 do
          local v = byte(x, rc.bank, o.w + k)
          if not v or v == 0xFF then break end
          out.region.thresholds[#out.region.thresholds + 1] = v
        end
        break
      end
    end
  end
  return next(out) and out or nil
end

-- --------------------------------------------------------------- scrappy
local function scrappy(x)
  local g, gab = sym(x, "GetTypeMatchupFromBitArray"), sym(x, "GetUserAbility_IgnoreMoldBreaker")
  if not (g and gab) then return nil end
  local d = decode(x, g.bank, g.address, 120, true)
  for i, o in ipairs(d) do
    -- `ld a, e / cp T / jr nz` ... `call GetUserAbility_IgnoreMoldBreaker / cp n / jr nz / ld a, 2`
    if o.op == 0x7B and d[i + 1] and d[i + 1].op == 0xFE and d[i + 2] and d[i + 2].op == 0x20 then
      for k = i + 3, math.min(#d, i + 10) do
        local q = d[k]
        if q.op == 0xCD and q.w == gab.address and d[k + 1] and d[k + 1].op == 0xFE and d[k + 3] and d[k + 3].op == 0x3E then
          local ok, n = pcall(x.gen2TypeName, x, d[i + 1].b1)
          return { ability = d[k + 1].b1, type = d[i + 1].b1, typeName = ok and n or nil }
        end
      end
    end
  end
  return nil
end

-- -------------------------------------------------------------- steadfast
local function steadfast(x)
  local c, dsu = sym(x, "CheckPlayerTurn"), sym(x, "DoSpeedUpCommandWithStatUpMessage")
  if not (c and dsu) then return nil end
  local d = decode(x, c.bank, c.address, 120, true)
  for i, o in ipairs(d) do
    if o.op == 0xFE and d[i + 1] and d[i + 1].op == 0x20 and d[i + 2] and d[i + 2].op == 0xEA
       and d[i + 3] and d[i + 3].op == 0xCD and d[i + 3].w == dsu.address then
      -- DoSpeedUpCommand...: `call BattleCommand_SpeedUp` whose `ld b, n`
      local up = decode(x, dsu.bank, dsu.address, 1, true)[1]
      local b = up and up.op == 0xCD and decode(x, dsu.bank, up.w, 1, true)[1]
      if b and b.op == 0x06 then
        return { ability = o.b1, stat = b.b1 % 16, stages = math.floor(b.b1 / 16) + 1 }
      end
    end
  end
  return nil
end

-- -------------------------------------------------------------- leafGuard
local function leafGuard(x)
  local l, gw = sym(x, "LeafGuardActive"), sym(x, "GetWeatherAfterAbilities")
  if not (l and gw) then return nil end
  local d = decode(x, l.bank, l.address, 6, true)
  if not (d[2] and d[2].op == 0xFE and d[4] and d[4].op == 0xCD and d[4].w == gw.address and d[5] and d[5].op == 0xFE) then
    return nil
  end
  local out = { ability = d[2].b1, weather = d[5].b1, statuses = {} }
  -- who calls it: the status commands, by the label they sit in
  local KIND = { { "Burn", "BRN" }, { "Paraly", "PAR" }, { "Poison", "PSN" }, { "Sleep", "SLP" }, { "Freez", "FRZ" } }
  -- the banks that hold battle commands
  local banks = {}
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and name:find("^BattleCommand_") and tonumber(loc[1]) then banks[tonumber(loc[1])] = true end
  end
  for b in pairs(banks) do
    for a = 0x4000, 0x7FFC do
      local op = byte(x, b, a)
      local hit = false
      if op == 0xCD and b == l.bank and word(x, b, a + 1) == l.address then hit = true end
      if op == 0xCF and x.version == "prism" and (byte(x, b, a + 1) or 0) % 128 == l.bank and word(x, b, a + 2) == l.address then hit = true end
      if hit then
        local best, bestA
        for name, loc in pairs(x.symbols or {}) do
          if type(loc) == "table" and tonumber(loc[1]) == b and tonumber(loc[2]) and tonumber(loc[2]) <= a
             and (not bestA or tonumber(loc[2]) > bestA) and not name:find("%.") then
            best, bestA = name, tonumber(loc[2])
          end
        end
        for _, k in ipairs(KIND) do
          if best and best:find(k[1]) then out.statuses[k[2]] = true end
        end
      end
    end
  end
  return out
end

-- ------------------------------------------------------------------ power
local function power(x)
  local ab, ff, pad = sym(x, "AbilityBasePowerBoosts"), sym(x, "FlashFireBuff"), sym(x, "PlayerAttackDamage")
  local cog, gbv, mv = sym(x, "CheckOppositeGender"), sym(x, "GetBattleVarAddr"), sym(x, "Moves")
  if not (ab and pad and cog and gbv and mv) then return nil end
  -- PlayerAttackDamage: `ld hl, wPlayerMoveStruct power / ld a, [hl+] / and a / jp z` and
  -- `ld hl, num / ld [hl], 0 / inc hl / ld [hl+], a / ld [hl], 1` (power numerator, divisor)
  local out = { bank = ab.bank, entry = ab.address }
  local d = decode(x, pad.bank, pad.address, 20, true)
  for i, o in ipairs(d) do
    if o.op == 0x21 and d[i + 1] and d[i + 1].op == 0x2A and d[i + 2] and d[i + 2].op == 0xA7 and not out.movePower then
      out.movePower = o.w
    end
    if o.op == 0x21 and d[i + 1] and d[i + 1].op == 0x36 and d[i + 2] and d[i + 2].op == 0x23
       and d[i + 3] and d[i + 3].op == 0x22 and d[i + 4] and d[i + 4].op == 0x36 and d[i + 4].b1 == 1 then
      out.num = o.w
      out.den = o.w + 2
    end
    if o.op == 0xCD and o.w == ab.address then out.abilityFrom = d[i - 1] and d[i - 1].op == 0xFA and d[i - 1].w or nil end
  end
  if not (out.movePower and out.num) then return nil end
  out.flashFire = ff and ff.address or nil
  out.gender = cog.address
  -- Divide16 (bank 0) reaches the predef divider through tables; given
  -- natively at run time (bc / de: quotient in de, remainder in bc)
  local dv = sym(x, "Divide16")
  out.divide16 = dv and dv.address or nil
  out.turn = nil
  -- GetBattleVarAddr: `ldh a, [hBattleTurn]`
  local g = decode(x, gbv.bank, gbv.address, 3, true)
  if g[2] and g[2].op == 0xF0 then out.turn = 0xFF00 + g[2].b1 end
  -- every routine reached, plus GetBattleVarAddr's two tables (`add a, lo /
  -- ld l, a / adc a, hi`), plus the handler rows after the table
  local entries = { { ab.bank, ab.address }, { 0, gbv.address } }
  if ff then entries[#entries + 1] = { ff.bank, ff.address } end
  -- the handlers the table's local pointers name (reached by `jp hl`)
  local t0 = decode(x, ab.bank, ab.address, 1, true)[1]
  if t0 and t0.op == 0x21 then
    for r = 0, 12 do
      local a = byte(x, ab.bank, t0.w + r * 3)
      if not a or a == 0xFF then break end
      local p = word(x, ab.bank, t0.w + r * 3 + 1)
      if p and p >= 0x4000 and p < 0x8000 then entries[#entries + 1] = { ab.bank, p } end
    end
  end
  local code = H.reachCode(x, entries)
  local extra = {}
  local gi = decode(x, gbv.bank, gbv.address, 16, true)
  for i, o in ipairs(gi) do
    if o.op == 0xC6 and gi[i + 1] and gi[i + 1].op == 0x6F and gi[i + 2] and gi[i + 2].op == 0xCE then
      extra[#extra + 1] = { 0, gi[i + 2].b1 * 256 + o.b1, 0x80 }
    end
  end
  -- the handler region: from the table to the last handler's end (the rows
  -- and the IsInSingularArray lists sit inside it)
  local t = decode(x, ab.bank, ab.address, 1, true)[1]
  if t and t.op == 0x21 then
    local lo, hi = t.w, t.w
    for r = 0, 12 do
      local a = byte(x, ab.bank, t.w + r * 3)
      if not a or a == 0xFF then hi = math.max(hi, t.w + r * 3) break end
      local p = word(x, ab.bank, t.w + r * 3 + 1)
      if p and p > hi and p < 0x8000 then hi = math.min(p + 0x60, 0x7FFF) end
    end
    extra[#extra + 1] = { ab.bank, lo, hi - lo + 1 }
  end
  for _, e in ipairs(extra) do
    local hex = {}
    for p = e[2], e[2] + e[3] - 1 do hex[#hex + 1] = string.format("%02x", byte(x, e[1], p) or 0) end
    code[#code + 1] = { bank = e[1], start = e[2], hex = table.concat(hex) }
  end
  out.code = code
  -- each move's Moves row, as hex (what LoadMoveStruct copies into the struct)
  local n = 7
  local okL, L = pcall(x.layout, x, "moveEntryBytes", 7)
  if okL and tonumber(L) then n = tonumber(L) end
  out.rowBytes = n
  out.rows = {}
  for i = 1, 254 do
    local hex = {}
    for k = 0, n - 1 do
      local v = byte(x, mv.bank, mv.address + (i - 1) * n + k)
      if not v then hex = nil break end
      hex[#hex + 1] = string.format("%02x", v)
    end
    if not hex then break end
    out.rows[i] = table.concat(hex)
  end
  -- the move's own power is the row's third byte: the struct starts two before
  out.moveStruct = out.movePower - 2
  return out
end

local function prismAbilities134(x)
  if x.version ~= "prism" then return nil end
  local out = {}
  local function put(k, f)
    local ok, v = pcall(f, x)
    if ok and v ~= nil then out[k] = v end
  end
  put("residual", residual)
  put("weather", weather)
  put("moody", moody)
  put("stats", stats)
  put("noGuard", noGuard)
  put("crit", crit)
  put("stab", stab)
  put("scrappy", scrappy)
  put("steadfast", steadfast)
  put("leafGuard", leafGuard)
  put("power", power)
  return next(out) and out or nil
end

-- POLISHED: PerformAbilityGFX's sound -- `ld de, n / call WaitPlaySFX` ahead
-- of the slide (the SFX table's row; audio.sfxIndex names it)
local function polishedBanner134(x)
  if x.version ~= "polishedcrystal" then return nil end
  local p, w = sym(x, "PerformAbilityGFX"), sym(x, "WaitPlaySFX", "PlaySFX")
  if not (p and w) then return nil end
  local d = decode(x, p.bank, p.address, 40, true)
  for i, o in ipairs(d) do
    if o.op == 0x11 and d[i + 1] and d[i + 1].op == 0xCD and d[i + 1].w == w.address then
      return { sfx = o.w }
    end
  end
  return nil
end

function M.register(T)
  T.readers.prismAbilities134 = prismAbilities134
  T.readers.polishedBanner134 = polishedBanner134
end
M._polishedBanner134 = polishedBanner134

M._prismAbilities134 = prismAbilities134
M._parts = { residual = residual, weather = weather, moody = moody, stats = stats, noGuard = noGuard, crit = crit,
  stab = stab, scrappy = scrappy, steadfast = steadfast, leafGuard = leafGuard, power = power }
return M
