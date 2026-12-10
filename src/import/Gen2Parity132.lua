-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 132: SPIKES LAYERS, TRICK ROOM'S END, THE BLUE CARD BOX, THE
-- CANDY JAR -- read off the player's ROM.
--
--   spikes132 (all five)  BattleCommand_Spikes: one layer (`bit n, [hl] / jr
--       nz / set n, [hl]`, Gold / Silver / Crystal) or a counted field (`or K
--       / inc a / jp z` with `ld a, step / add [hl]` or `inc [hl]`, the
--       hacks): the layer limit and the set line.  The switch-in damage:
--       GSC calls GetEighthMaxHP; Polished picks Get<n>MaxHP by layer
--       (`ld hl, routine / sub step / jr z` rows); Prism divides max HP by
--       `N - 1 - 2 * layers` (`add a, a / cpl / add a, N`).  The hurt line
--       and whether it prints before or after the damage; on the hacks the
--       order of the other hazard (Polished Toxic Spikes after, Prism's Lava
--       Pool before).
--   trickRoomEnd132 (Polished)  HandleTrickRoom's `dec [hl] / ret nz / ld hl,
--       text`: the end-of-turn line.
--   blueCardBox132 (Polished)   PlaceBlueCardPointsTopRight: the box
--       (Textbox hl / bc), the number (PrintNum hl / bc) and its suffix.
--   candyJar132 (Polished)      CandyJar_MonSelected / CalcCandies: the
--       level that refuses, the per-use cap, every candy's Exp. word, the
--       candy names / amounts / menu box, the rounding chain and the lines.
-- Nothing here holds cartridge data; opcode values are the SM83 ISA.
local M = {}

local function byte(x, bank, a)
  if a < 0x4000 then bank = 0 end
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end

local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and (lo + hi * 256) or nil
end

local function sym(x, ...)
  for _, name in ipairs({ ... }) do
    local ok, s = pcall(x.symbol, x, name)
    if ok and s then return s end
  end
  return nil
end

local function at(s, a)
  -- is (bank-less) address `a` symbol s?
  return s ~= nil and s.address == a
end

local LEN2 = { [0x06]=1,[0x0E]=1,[0x16]=1,[0x1E]=1,[0x26]=1,[0x2E]=1,[0x36]=1,[0x3E]=1,
  [0x18]=1,[0x20]=1,[0x28]=1,[0x30]=1,[0x38]=1,[0xC6]=1,[0xCE]=1,[0xD6]=1,[0xDE]=1,
  [0xE6]=1,[0xEE]=1,[0xF6]=1,[0xFE]=1,[0xE0]=1,[0xF0]=1,[0xCB]=1,[0xE8]=1,[0xF8]=1 }
local LEN3 = { [0x01]=1,[0x11]=1,[0x21]=1,[0x31]=1,[0xC2]=1,[0xC3]=1,[0xCA]=1,[0xD2]=1,[0xDA]=1,
  [0xC4]=1,[0xCC]=1,[0xCD]=1,[0xD4]=1,[0xDC]=1,[0xEA]=1,[0xFA]=1,[0x08]=1 }
local function len(x, op)
  if op == 0xD7 and x.version == "polishedcrystal" then return 4 end
  if op == 0xCF and x.version == "prism" then return 4 end
  return LEN3[op] and 3 or (LEN2[op] and 2 or 1)
end

-- the instructions from (bank, a) to the first ret / jp / jr (or `cap`)
local function decode(x, bank, a, cap, through)
  local out = {}
  for _ = 1, cap or 40 do
    local op = byte(x, bank, a)
    if not op then break end
    local n = len(x, op)
    out[#out + 1] = { op = op, pc = a, b1 = byte(x, bank, a + 1), b2 = byte(x, bank, a + 2),
      w = n == 3 and word(x, bank, a + 1) or nil, n = n }
    a = a + n
    if not through and (op == 0xC9 or op == 0xC3 or op == 0x18) then break end
  end
  return out
end

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

local function textAt(x, bank, addr)
  if not (bank and addr) or addr < 0x4000 or addr >= 0x8000 then return nil end
  local ok, s = pcall(x.decodeGen2TextAt, x, bank, addr, charmap(x), true)
  if ok and type(s) == "string" then
    s = s:gsub("%s+$", "")
    if s ~= "" then return s end
  end
  return nil
end

-- a StdBattleTextbox `ld hl, nn` text: BattleText's bank
local function battleText(x, addr)
  local bt = sym(x, "BattleText")
  return bt and textAt(x, bt.bank, addr) or nil
end

-- an "@"-ended PlaceString string at (bank, a): text, address after the "@"
local function rawString(x, bank, a)
  if x.version == "polishedcrystal" and x.gen2PolishedText then
    local okT, chars, after = pcall(x.gen2PolishedText, x, bank, a, 0)
    if okT and type(after) == "number" then
      local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
      if okG and type(s) == "string" then return s, after + 1 end
    end
    return nil
  end
  local cm = charmap(x)
  local out, p = {}, a
  for _ = 1, 40 do
    local c = byte(x, bank, p)
    if not c or c == 0x50 then break end
    local okC, g = pcall(x.textGlyph, x, cm, c)
    out[#out + 1] = okC and g or "?"
    p = p + 1
  end
  return table.concat(out), p + 1
end

local function stdText(x)
  return sym(x, "StdBattleTextbox", "StdBattleTextBox")
end

-- ------------------------------------------------------------- spikes132
local MAXHP = { GetEighthMaxHP = 8, GetSixthMaxHP = 6, GetQuarterMaxHP = 4, GetThirdMaxHP = 3,
  GetHalfMaxHP = 2, GetSixteenthMaxHP = 16 }
local function maxHpRoutine(x, a)
  for name, d in pairs(MAXHP) do
    if at(sym(x, name), a) then return d end
  end
  return nil
end

local function spikes132(x)
  local c = sym(x, "BattleCommand_Spikes", "BattleCommand_spikes")
  if not c then return nil end
  local std = stdText(x)
  local out = {}
  local ins = decode(x, c.bank, c.address, 40)
  for i, o in ipairs(ins) do
    -- one layer: `bit n, [hl] / jr nz` then `set n, [hl]`
    if o.op == 0xCB and o.b1 and o.b1 >= 0x46 and o.b1 <= 0x7E and (o.b1 - 0x46) % 8 == 0
       and ins[i + 1] and ins[i + 1].op == 0x20 then
      out.bit = (o.b1 - 0x46) / 8
      out.maxLayers = 1
    end
    -- counted: `or K / inc a / jp z`
    if o.op == 0xF6 and ins[i + 1] and ins[i + 1].op == 0x3C then
      out.mask = 255 - o.b1
    end
    if out.mask and o.op == 0x3E and ins[i + 1] and ins[i + 1].op == 0x86 then out.step = o.b1 end
    if out.mask and o.op == 0x34 then out.step = 1 end
    if o.op == 0x21 and ins[i + 1] and ins[i + 1].op == 0xC3 and std and ins[i + 1].w == std.address then
      out.setText = battleText(x, o.w)
    end
  end
  if out.mask and out.step then out.maxLayers = math.floor(out.mask / out.step) end
  if not out.maxLayers then return nil end
  -- the damage
  local d = sym(x, "SpikesDamage_GotAbility.Spikes") or sym(x, "SpikesDamage")
  if not d then return nil end
  local body = decode(x, d.bank, d.address, 80, true)
  local sawDamage, textPc
  local divisors = {}
  for i, o in ipairs(body) do
    if o.op == 0xC9 or (o.op == 0xC3 and i > 3) then
      -- Polished's `jp StdBattleTextbox` ends .Spikes
      if o.op == 0xC3 and std and o.w == std.address and body[i - 1] and body[i - 1].op == 0x21 then
        out.hurtText = battleText(x, body[i - 1].w) textPc = body[i - 1].pc
      end
      break
    end
    -- GSC: `call GetEighthMaxHP`
    if o.op == 0xCD and maxHpRoutine(x, o.w) and not out.formula then
      divisors[1] = maxHpRoutine(x, o.w) sawDamage = sawDamage or o.pc
    end
    -- Polished: `ld hl, Get<n>MaxHP` rows
    if o.op == 0x21 and maxHpRoutine(x, o.w) then
      divisors[#divisors + 1] = maxHpRoutine(x, o.w) sawDamage = sawDamage or o.pc
      out.byLayer = true
    end
    -- Prism: `add a, a / cpl / add a, N`
    if o.op == 0x87 and body[i + 1] and body[i + 1].op == 0x2F and body[i + 2] and body[i + 2].op == 0xC6 then
      out.formula = { base = body[i + 2].b1 - 1, perLayer = 2 }
      sawDamage = sawDamage or o.pc
    end
    -- the hurt line: `ld hl, text / call|jp StdBattleTextbox`
    if o.op == 0x21 and body[i + 1] and (body[i + 1].op == 0xCD or body[i + 1].op == 0xC3)
       and std and body[i + 1].w == std.address and not out.hurtText then
      local s = battleText(x, o.w)
      -- Prism's hazard routine prints the Lava Pool line first (bit 5); the
      -- spikes line is the one after the `and mask` test
      if not (out.lavaFirst and not out.spikesMask) then out.hurtText = s textPc = o.pc end
    end
    if o.op == 0xCB and o.b1 and o.b1 >= 0x46 and o.b1 <= 0x7E and not out.spikesMask and not out.lavaFirst
       and (o.b1 - 0x46) % 8 == 0 and (o.b1 - 0x46) / 8 ~= (out.bit or 0) and out.mask then
      out.lavaFirst = true
    end
    if o.op == 0xE6 and out.mask and o.b1 == out.mask then out.spikesMask = true end
  end
  if #divisors > 0 and not out.formula then out.divisors = divisors end
  if not (out.divisors or out.formula) then return nil end
  out.textFirst = (textPc ~= nil and sawDamage ~= nil and textPc < sawDamage) or nil
  -- Polished's SpikesDamage_GotAbility calls .Spikes before .ToxicSpikes
  local ga, sp, ts = sym(x, "SpikesDamage_GotAbility"), sym(x, "SpikesDamage_GotAbility.Spikes"), sym(x, "SpikesDamage_GotAbility.ToxicSpikes")
  if ga and sp and ts then
    local ps, pt
    for _, o in ipairs(decode(x, ga.bank, ga.address, 40, true)) do
      if o.op == 0xCD and o.w == sp.address then ps = ps or o.pc end
      if o.op == 0xCD and o.w == ts.address then pt = pt or o.pc end
      if o.op == 0xC3 or o.op == 0xC9 then break end
    end
    if ps and pt then out.otherAfter = ps < pt end
  end
  if out.lavaFirst then out.otherAfter = false end
  out.bit, out.spikesMask = nil, nil
  return out
end

-- ------------------------------------------------------ trickRoomEnd132
local function trickRoomEnd132(x)
  local h = sym(x, "HandleTrickRoom")
  if not h then return nil end
  local ins = decode(x, h.bank, h.address, 16)
  for i, o in ipairs(ins) do
    -- `dec [hl] / ret nz / ld hl, text`
    if o.op == 0x35 and ins[i + 1] and ins[i + 1].op == 0xC0 and ins[i + 2] and ins[i + 2].op == 0x21 then
      local s = battleText(x, ins[i + 2].w)
      return s and { text = s } or nil
    end
  end
  return nil
end

-- ------------------------------------------------------ blueCardBox132
local function tile(x, a)
  local tm = sym(x, "wTilemap")
  if not (tm and a) then return nil end
  local off = a - tm.address
  if off < 0 or off >= 360 then return nil end
  return off % 20, math.floor(off / 20)
end

local function blueCardBox132(x)
  local p = sym(x, "PlaceBlueCardPointsTopRight")
  local tb, pn = sym(x, "Textbox"), sym(x, "PrintNum")
  if not (p and tb and pn) then return nil end
  local out = {}
  local hl, bc, de
  for _, o in ipairs(decode(x, p.bank, p.address, 16)) do
    if o.op == 0x21 then hl = o.w end
    if o.op == 0x01 then bc = o.w end
    if o.op == 0x11 then de = o.w end
    if o.op == 0xCD and o.w == tb.address and hl and bc then
      local bx, by = tile(x, hl)
      -- Textbox: b = inner rows, c = inner columns
      out.box = { x = bx, y = by, w = (bc % 256) + 2, h = math.floor(bc / 256) + 2 }
    end
    if o.op == 0xCD and o.w == pn.address and hl and bc then
      local nx, ny = tile(x, hl)
      out.num = { x = nx, y = ny, digits = bc % 256, bytes = math.floor(bc / 256) % 32 }
    end
    -- `ld de, string / rst PlaceString` (Polished's rst $30)
    local ps = sym(x, "PlaceString")
    if (o.op == 0xF7 or (o.op == 0xCD and ps and o.w == ps.address)) and de and out.num and not out.suffix then
      out.suffix = rawString(x, p.bank, de)
    end
  end
  if not (out.box and out.num and out.box.x) then return nil end
  -- the buy list's cost column: `ld bc, n / call PrintNum / ld de, s / rst PlaceString`
  local pc = sym(x, "BlueCardMenuDataHeader_Buy.PrintPointCosts")
  if pc then
    local bc2, de2
    for _, o in ipairs(decode(x, pc.bank, pc.address, 12)) do
      if o.op == 0x01 then bc2 = o.w end
      if o.op == 0x11 then de2 = o.w end
      if o.op == 0xF7 and de2 and bc2 then
        out.row = { digits = bc2 % 256, suffix = rawString(x, pc.bank, de2) }
      end
    end
  end
  return out
end

-- -------------------------------------------------------- candyJar132
local function candyJar132(x)
  local s = sym(x, "CandyJar_MonSelected")
  local ea = sym(x, "CandyJar_MonSelected.CandyExpAmounts")
  local cc, da = sym(x, "CalcCandies"), sym(x, "CalcCandies.CandyDivisionAmounts")
  local items = sym(x, "CandyJar_MonSelected.MenuItems")
  if not (s and ea and cc and da and items) then return nil end
  local b = s.bank
  local out = { exp = {}, names = {} }
  -- MenuItems: count, then the row ids
  local n = byte(x, items.bank, items.address)
  if not n or n == 0 or n > 16 then return nil end
  out.count = n
  -- `ld a, MON_LEVEL / call GetPartyParamLocationAndValue / cp n / jp z, .no_effect`
  local ins = decode(x, b, s.address, 8, true)
  for i, o in ipairs(ins) do
    if o.op == 0xFE and ins[i + 1] and ins[i + 1].op == 0xCA then out.maxLevel = o.b1 break end
  end
  -- .have_candy: `cp n / jr c / ld a, n - 1`: the most one use takes
  local hc = sym(x, "CandyJar_MonSelected.have_candy")
  if hc then
    local h = decode(x, b, hc.address, 4, true)
    if h[1] and h[1].op == 0xFE and h[3] and h[3].op == 0x3E then out.useCap = h[3].b1 end
  end
  -- each candy's Exp.: big-endian words (`ld a, [hl+] / ld l, [hl] / ld h, a`)
  for i = 0, n - 1 do
    local hi, lo = byte(x, ea.bank, ea.address + i * 2), byte(x, ea.bank, ea.address + i * 2 + 1)
    if not (hi and lo) then return nil end
    out.exp[i + 1] = hi * 256 + lo
  end
  -- CalcCandies: `cp special / jr nz` and the `ld a, n / ldh [hDivisor]` divisors
  local calc = decode(x, cc.bank, cc.address, 70, true)
  local divs = {}
  for i, o in ipairs(calc) do
    if o.op == 0xFE and calc[i + 1] and calc[i + 1].op == 0x20 and not out.special then out.special = o.b1 end
    if o.op == 0x3E and calc[i + 1] and calc[i + 1].op == 0xE0 then divs[#divs + 1] = o.b1 end
    if o.op == 0xC9 then break end
  end
  -- two `ld a, n` loads: the special pre-divide and .divide_100
  if not (out.special and #divs >= 2) then return nil end
  out.preDivide, out.base = divs[1], divs[#divs]
  out.division = {}
  for i = 0, n - 2 do out.division[i + 1] = byte(x, da.bank, da.address + i) end
  -- the names: DisplayNthString's list
  local nm = sym(x, "CandyJar_MonSelected.CandyNames")
  if nm then
    local p = nm.address
    for i = 1, n do
      local str, after = rawString(x, nm.bank, p)
      if not str then break end
      out.names[i] = str
      p = after
    end
  end
  -- the menu box (MenuHeader: flags, y1, x1, y2, x2)
  local mh = sym(x, "CandyJar_MonSelected.CandyMenu")
  if mh then
    local y1, x1, y2, x2 = byte(x, mh.bank, mh.address + 1), byte(x, mh.bank, mh.address + 2),
      byte(x, mh.bank, mh.address + 3), byte(x, mh.bank, mh.address + 4)
    if y1 and x1 and y2 and x2 then out.box = { x1 = x1, y1 = y1, x2 = x2, y2 = y2 } end
  end
  -- the lines
  local function str(name)
    local t = sym(x, name)
    return t and (rawString(x, t.bank, t.address)) or nil
  end
  out.lines = {
    none = str("CandyJar_MonSelected.YouDontHaveAny"),
    howMany = str("CandyJar_MonSelected.UseHowManyText"),
    cancel = str("CandyJar_MonSelected.CancelStr"),
  }
  -- the item(s) _DoItemEffect sends to CandyJar (`call StackJumpTable`, the
  -- table after it, indexed from 0)
  -- (and the key items DoKeyItemEffect sends there: `dec a / call
  -- StackJumpTable`, key item n at row n - 1)
  local jar, sj = sym(x, "CandyJar"), sym(x, "StackJumpTable")
  for _, which in ipairs({ { "_DoItemEffect", "items" }, { "DoKeyItemEffect", "keyItems" } }) do
    local die = sym(x, which[1])
    if jar and die and sj then
      for p = die.address, die.address + 0x20 do
        if byte(x, die.bank, p) == 0xCD and word(x, die.bank, p + 1) == sj.address then
          local bias = (byte(x, die.bank, p - 1) == 0x3D) and 1 or 0
          local hits = {}
          for item = bias, 255 do
            local w = word(x, die.bank, p + 3 + (item - bias) * 2)
            if not w or w < 0x4000 or w >= 0x8000 then break end
            if w == jar.address and jar.bank == die.bank then hits[item] = true end
          end
          if next(hits) then out[which[2]] = hits end
          break
        end
      end
    end
  end
  local ge = sym(x, "CandyJar_MonSelected.GivesExp")
  if ge then out.lines.gives = textAt(x, ge.bank, ge.address) end
  for key, name in pairs({ applied = "XWillBeAppliedText", onlyApplied = "OnlyXWillBeAppliedText" }) do
    local t = sym(x, name)
    if t then out.lines[key] = textAt(x, t.bank, t.address) end
  end
  return out
end

-- ------------------------------------------------------------ contact132
-- Polished's contact abilities: `ld a, n / call BattleRandomRange / cp k /
-- ret nc` -- k in n (AfflictStatusAbility: Static / Poison Point / Flame
-- Body; CuteCharmAbility)
local function odds(x, name)
  local s = sym(x, name)
  local br = sym(x, "BattleRandomRange")
  if not (s and br) then return nil end
  local ins = decode(x, s.bank, s.address, 24, true)
  for i, o in ipairs(ins) do
    if o.op == 0x3E and ins[i + 1] and ins[i + 1].op == 0xCD and ins[i + 1].w == br.address
       and ins[i + 2] and ins[i + 2].op == 0xFE and ins[i + 3] and ins[i + 3].op == 0xD0 then
      return { k = ins[i + 2].b1, n = o.b1 }
    end
    if o.op == 0xC9 or o.op == 0xC3 then break end
  end
  return nil
end

local function contact132(x)
  if x.version ~= "polishedcrystal" then return nil end
  local out = { status = odds(x, "_AfflictStatusAbility"), cuteCharm = odds(x, "CuteCharmAbility") }
  return (out.status or out.cuteCharm) and out or nil
end

-- ---------------------------------------------------------- statusText132
-- the status lines BattleCommand / the residual code print, by their ROM
-- labels, tokens kept (data.text drops {USER} / {TARGET} at load)
M.STATUS_LABELS = { "WokeUpText", "FastAsleepText", "FellAsleepText", "WasDefrostedText", "FrozenSolidText",
  "WasFrozenText", "BadlyPoisonedText", "WasPoisonedText", "WasBurnedText", "FullyParalyzedText", "ParalyzedText",
  "FlinchedText", "DisabledNoMoreText", "ConfusedNoMoreText", "IsConfusedText", "LeechSeedSapsText",
  "HurtByPoisonText", "HurtByBurnText" }
local function statusText132(x)
  local out = {}
  for _, label in ipairs(M.STATUS_LABELS) do
    local s = sym(x, label)
    if s then
      local text
      if x.version == "prism" and x.gen2PrismDecodeTextAt then
        local ok, v = pcall(x.gen2PrismDecodeTextAt, x, s.bank, s.address, charmap(x))
        if ok and type(v) == "string" and v ~= "" then text = v:gsub("%s+$", "") end
      end
      text = text or textAt(x, s.bank, s.address)
      if text and (text:find("{USER}", 1, true) or text:find("{TARGET}", 1, true)) then out[label] = text end
    end
  end
  return next(out) and out or nil
end

function M.register(T)
  T.readers.statusText132 = statusText132
  T.readers.contact132 = contact132
  T.readers.spikes132 = spikes132
  T.readers.trickRoomEnd132 = trickRoomEnd132
  T.readers.blueCardBox132 = blueCardBox132
  T.readers.candyJar132 = candyJar132
end

M._statusText132 = statusText132
M._contact132 = contact132
M._spikes132 = spikes132
M._trickRoomEnd132 = trickRoomEnd132
M._blueCardBox132 = blueCardBox132
M._candyJar132 = candyJar132
return M
