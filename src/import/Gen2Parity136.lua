-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 136, read off the player's ROM.
--
-- PRISM (field.gen2RomTables.prismDamage136)
--   damage     _GetCurrentDamage KEPT AS CODE with every routine it reaches
--              (Multiply16 / AddNTimes16 and their bank-$35 bodies, the big
--              number helpers, ByteFill) plus ResetDamage, so
--              src/core/Sm83Lite133.lua runs the cartridge's own single
--              division.  The state bytes are found from the routine's own
--              operands: `ld hl, flags` at its head, `ld a, [lvl] / add a, k`,
--              `ld hl, atk / ld a, [hl+] / ld b, a / ld c, [hl] / ld hl, pnum`,
--              `ld a, [pct] / ld e, a / ld a, 7`, `ld hl, def / ... / ld de, K`,
--              `ld a, [pden] / ld e, a / ld a, 4`, `ld hl, modN / ld b, 0`,
--              `ld hl, modD / ld a, [hl+] / ld d, a / ld e, [hl] / ld a, 8`,
--              `ld a, [rnd] / and a / jr z / cpl / sub k`, `ld a, [exp] / and a
--              / ld hl`, `ld hl, result / ld a, b / ld [hl+], a / ld [hl], c`
--   variation  BattleCommand_DamageVariation: `call BattleRandom / and n /
--              ld [rnd], a`
--   items      BattleCommand_TypeMatchup's `call GetUserItem / ld a, b / cp E
--              / jr nz / ld a, c / add a, k / ld [pct], a` (the held effect that
--              sets the percentage on a super-effective hit); LightBallBoost's
--              and DittoMetalPowder's `cp S / ret nz / call Get..Item / ld a,
--              [hl] / cp I / ret nz`; CheckEviolite's `ld a, [hl-] / cp I / ret
--              nz`; RockBoostInSand's weather and type (`cp W / ret nz` ...
--              `ld a, [hl+] / cp T / jr z / ld a, [hl] / cp T / ret nz`)
--   speed      GetSpeed: the battle-var bit that doubles (`ld a, v / call
--              GetBattleVar / bit k, a / jr z / sla b / rl c`), the held item
--              that halves (`ld a, [de] / cp I / jr nz / srl b / rr c`), and the
--              ability rows (`ld hl, t / ld e, 3 / ... / call IsInArray`) with
--              what each handler does: `ld h, W` then GetWeatherAfterAbilities
--              `cp h / ret nz / sla b / rl c` (doubles in that weather), or
--              `ld a, v / call GetBattleVar / and a / ret z / ld h, b / ld l, c /
--              srl b / rr c / add hl, bc` (half again with a status)
-- POLISHED (field.gen2RomTables.polished136)
--   speed      GetSpeed's item arm `ld a, b / cp E / jr z, .quick_powder`, that
--              arm's farcall (UserValidBattleItem) and `ld a, mod`;
--              UserValidBattleItem's rows (item, species); SpeedAbilities'
--              rows (ability, handler) and what each handler multiplies by
--              (`ld a, v / call GetBattleVar / bit k, a / ret z / ld a, mod` for
--              Unburden, `ld a, v / call GetBattleVar / and a / ret z / ld a,
--              mod` for Quick Feet, `ld b, W / ... ld c, mod` for the weather
--              ones)
--   blueCard   BlueCardMenuDataHeader_Buy: the box's left coord, the menu
--              data's spacing byte and PrintPointCosts' `ld bc, n / add hl, bc`
--              -- where the cost lands (one row below the name, at a column)
-- Nothing here holds cartridge data; opcode values are the SM83 ISA, and the
-- Prism `rst $08` / `rst $10` and Polished `rst $10` shapes are the hacks'
-- own call conventions.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function lohi(w) return w % 256, math.floor(w / 256) end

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
M._find = find

local function w(c, i) return c[i] + c[i + 1] * 256 end

-- every instruction reachable from the entries, as hex segments.  Prism's
-- `rst $08` (db bank / dw addr) is followed; `rst $10` carries one inline
-- byte (GenericBankswitch's argument) and it, `rst $30` (CopyBytes) and `rst
-- $08` are given natively by the runner, so their vectors are not followed.
local NATIVE = { [0x08] = true, [0x10] = true, [0x30] = true }
local function reach(x, entries)
  local ranges, seen, queue = {}, {}, {}
  local function add(b, a)
    if not a or a >= 0x8000 then return end
    if a < 0x4000 then b = 0 end
    local k = b * 65536 + a
    if not seen[k] then seen[k] = true queue[#queue + 1] = { b, a } end
  end
  for _, e in ipairs(entries) do add(e[1], e[2]) end
  local guard = 0
  while #queue > 0 and guard < 400 do
    guard = guard + 1
    local e = table.remove(queue, 1)
    local b, a = e[1], e[2]
    for _ = 1, 400 do
      local op = byte(x, b, a)
      if not op then break end
      local n = H.len(x, op)
      if op == 0xD7 then n = 2 end
      local bb = a < 0x4000 and 0 or b
      ranges[bb] = ranges[bb] or {}
      table.insert(ranges[bb], { a, a + n - 1 })
      if op == 0xCD or op == 0xC3 or op == 0xC4 or op == 0xCC or op == 0xD4 or op == 0xDC
         or op == 0xC2 or op == 0xCA or op == 0xD2 or op == 0xDA then
        add(b, word(x, b, a + 1))
      elseif op == 0x18 or op == 0x20 or op == 0x28 or op == 0x30 or op == 0x38 then
        local d = byte(x, b, a + 1)
        add(b, a + 2 + (d > 127 and d - 256 or d))
      elseif op == 0xCF then
        add(byte(x, b, a + 1) % 128, word(x, b, a + 2))
      elseif op >= 0xC7 and op % 8 == 7 and op ~= 0xFF and not NATIVE[op - 0xC7] then
        add(0, op - 0xC7)
      end
      a = a + n
      if op == 0xC9 or op == 0xC3 or op == 0x18 or op == 0xE9 or op == 0xD9 then break end
      if op == 0xCF and byte(x, b, a - 3) >= 0x80 then break end
    end
  end
  local out = {}
  for b, list in pairs(ranges) do
    table.sort(list, function(p, q) return p[1] < q[1] end)
    local merged = {}
    for _, r in ipairs(list) do
      local last = merged[#merged]
      if last and r[1] <= last[2] + 16 then last[2] = math.max(last[2], r[2])
      else merged[#merged + 1] = { r[1], r[2] } end
    end
    for _, r in ipairs(merged) do
      local hex = {}
      for p = r[1], r[2] do hex[#hex + 1] = string.format("%02x", byte(x, b, p) or 0) end
      out[#out + 1] = { bank = b, start = r[1], hex = table.concat(hex) }
    end
  end
  table.sort(out, function(p, q) return p.bank * 65536 + p.start < q.bank * 65536 + q.start end)
  return out
end
M._reach = reach

-- ------------------------------------------------------------ Prism damage
local function prismState(x, g)
  local b, a, span = g.bank, g.address, 0x190
  local s = {}
  local p, c = find(x, b, a, 4, { 0x21, false, false })
  if not p then return nil end
  s.flags = w(c, 1)
  p, c = find(x, b, a, span, { 0xFA, false, false, 0xC6, false, 0x5F })
  if not p then return nil end
  s.level, s.levelAdd = w(c, 1), c[3]
  p, c = find(x, b, a, span, { 0x21, false, false, 0x2A, 0x47, 0x4E, 0x21, false, false, 0x2A, 0x57, 0x5E, 0xCD })
  if not p then return nil end
  s.atk, s.pnum = w(c, 1), w(c, 3)
  p, c = find(x, b, a, span, { 0xFA, false, false, 0x5F, 0x3E, 0x07, 0x21 })
  if not p then return nil end
  s.pct = w(c, 1)
  p, c = find(x, b, a, span, { 0x21, false, false, 0x2A, 0x47, 0x4E, 0x11, false, false })
  if not p then return nil end
  s.def, s.denConst = w(c, 1), w(c, 3)
  p, c = find(x, b, a, span, { 0xFA, false, false, 0x5F, 0x3E, 0x04, 0x21 })
  if not p then return nil end
  s.pden = w(c, 1)
  p, c = find(x, b, a, span, { 0x21, false, false, 0x06, 0x00, 0x2A, 0x4F })
  if not p then return nil end
  s.modN = w(c, 1)
  p, c = find(x, b, a, span, { 0x21, false, false, 0x2A, 0x57, 0x5E, 0x3E, 0x08 })
  if not p then return nil end
  s.modD = w(c, 1)
  p, c = find(x, b, a, span, { 0xFA, false, false, 0xA7, 0x28, false, 0x2F, 0xD6, false })
  if not p then return nil end
  s.rnd, s.rndSub = w(c, 1), c[4]
  p, c = find(x, b, a, span, { 0xFA, false, false, 0xA7, 0x21 })
  if not p then return nil end
  s.exp = w(c, 1)
  p, c = find(x, b, a, span, { 0x21, false, false, 0x78, 0x22, 0x71 })
  if not p then return nil end
  s.result = w(c, 1)
  return s
end

local function prismDamage136(x)
  if x.version ~= "prism" then return nil end
  local g, rd = sym(x, "_GetCurrentDamage"), sym(x, "ResetDamage")
  if not (g and rd) then return nil end
  local s = prismState(x, g)
  if not s then return nil end
  local out = { bank = g.bank, entry = g.address, reset = rd.address, state = s }
  out.code = reach(x, { { g.bank, g.address }, { 0, rd.address } })
  -- the random variation's mask
  local dv = sym(x, "BattleCommand_DamageVariation")
  if dv then
    local rl, rh = lohi(s.rnd)
    local p, c = find(x, dv.bank, dv.address, 16, { 0xCD, false, false, 0xE6, false, 0xEA, rl, rh })
    if p then out.randMask = c[3] end
  end
  -- the held effect that sets the percentage on a super-effective hit
  local tm, gui = sym(x, "BattleCommand_TypeMatchup"), sym(x, "GetUserItem")
  if tm and gui then
    local ul, uh = lohi(gui.address)
    local pl, ph = lohi(s.pct)
    local p, c = find(x, tm.bank, tm.address, 0x180, { 0xCD, ul, uh, 0x78, 0xFE, false, 0x20, false, 0x79, 0xC6, false, 0xEA, pl, ph })
    if p then out.superEffect, out.superAdd = c[1], c[3] end
  end
  -- the species items on the two stats
  local function speciesItem(label)
    local l = sym(x, label)
    if not l then return nil end
    local p, c = find(x, l.bank, l.address, 40, { 0xFE, false, 0xC0, 0xCD, false, false, 0x7E, 0xFE, false, 0xC0 })
    if p then return { species = c[1], item = c[4] } end
    return nil
  end
  out.lightBall = speciesItem("LightBallBoost")
  out.metalPowder = speciesItem("DittoMetalPowder")
  local ev = sym(x, "CheckEviolite")
  if ev then
    local p, c = find(x, ev.bank, ev.address, 20, { 0x3A, 0xFE, false, 0xC0 })
    if p then out.eviolite = c[1] end
  end
  local rs = sym(x, "RockBoostInSand")
  if rs then
    local p1, c1 = find(x, rs.bank, rs.address, 8, { 0xCD, false, false, 0xFE, false, 0xC0 })
    local p2, c2 = find(x, rs.bank, rs.address, 30, { 0x2A, 0xFE, false, 0x28, false, 0x7E, 0xFE, false, 0xC0 })
    if p1 and p2 and c2[1] == c2[3] then
      local ok, n = pcall(x.gen2TypeName, x, c2[1])
      out.sandRock = { weather = c1[3], type = c2[1], typeName = ok and n or nil }
    end
  end
  return out
end

-- ------------------------------------------------------------- Prism speed
local function prismSpeed136(x)
  if x.version ~= "prism" then return nil end
  local gs, gbv, isa = sym(x, "GetSpeed"), sym(x, "GetBattleVar"), sym(x, "IsInArray")
  local gw = sym(x, "GetWeatherAfterAbilities")
  if not (gs and gbv and isa and gw) then return nil end
  local b, a = gs.bank, gs.address
  local out = { ops = {} }
  local vl, vh = lohi(gbv.address)
  -- `ld a, v / call GetBattleVar / bit k, a / jr z, +4 / sla b / rl c`
  local p, c = find(x, b, a, 40, { 0x3E, false, 0xCD, vl, vh, 0xCB, false, 0x28, 0x04, 0xCB, 0x20, 0xCB, 0x11 })
  if p and c[2] >= 0x40 and c[2] < 0x80 then
    out.ops[#out.ops + 1] = { kind = "varBit", var = c[1], bit = math.floor((c[2] - 0x47) / 8), op = "dbl", at = p }
  end
  -- `ld a, [de] / cp I / jr nz, +4 / srl b / rr c`
  local p2, c2 = find(x, b, a, 48, { 0x1A, 0xFE, false, 0x20, 0x04, 0xCB, 0x38, 0xCB, 0x19 })
  if p2 then out.ops[#out.ops + 1] = { kind = "item", item = c2[1], op = "half", at = p2 } end
  table.sort(out.ops, function(p1, q1) return p1.at < q1.at end)
  -- the ability rows
  local il, ih = lohi(isa.address)
  local p3, c3 = find(x, b, a, 64, { 0x21, false, false, 0x1E, 0x03, 0xC5, 0xCD, il, ih })
  if not p3 then return nil end
  local t = w(c3, 1)
  local wl, wh = lohi(gw.address)
  out.abilities = {}
  for r = 0, 12 do
    local ab = byte(x, b, t + r * 3)
    if not ab or ab == 0xFF then break end
    local h = word(x, b, t + r * 3 + 1)
    local row
    -- `ld h, W` then (after an optional jr) `call GetWeatherAfterAbilities / cp h / ret nz / sla b / rl c`
    if byte(x, b, h) == 0x26 then
      local wid = byte(x, b, h + 1)
      local q = h + 2
      if byte(x, b, q) == 0x18 then
        local d = byte(x, b, q + 1)
        q = q + 2 + (d > 127 and d - 256 or d)
      end
      if find(x, b, q, 1, { 0xCD, wl, wh, 0xBC, 0xC0, 0xCB, 0x20, 0xCB, 0x11 }) then
        row = { ability = ab, kind = "weather", weather = wid, op = "dbl" }
      end
    elseif find(x, b, h, 1, { 0x3E, false, 0xCD, vl, vh, 0xA7, 0xC8, 0x60, 0x69, 0xCB, 0x38, 0xCB, 0x19, 0x09 }) then
      row = { ability = ab, kind = "status", var = byte(x, b, h + 1), op = "halfAdd" }
    end
    if row then out.abilities[#out.abilities + 1] = row end
  end
  return out
end

-- ----------------------------------------------------------- Polished
local function polishedSpeed(x)
  local gs, mad, gbv = sym(x, "GetSpeed"), sym(x, "MultiplyAndDivide"), sym(x, "GetBattleVar")
  local uvb, sa = sym(x, "UserValidBattleItem"), sym(x, "SpeedAbilities")
  if not (gs and mad and gbv) then return nil end
  local out = {}
  local b, a = gs.bank, gs.address
  -- `ld a, b / cp E / jr z, .quick_powder` ... `.quick_powder: farcall UserValidBattleItem / jr nz / ld a, mod`
  local p, c = find(x, b, a, 0x70, { 0x78, 0xFE, false, 0x28, false })
  if p and uvb then
    local q = p + 5 + (c[2] > 127 and c[2] - 256 or c[2])
    local ul, uh = lohi(uvb.address)
    local p2, c2 = find(x, b, q, 1, { 0xD7, ul, uh, uvb.bank, 0x20, false, 0x3E, false })
    if p2 then out.validItem = { effect = c[1], mod = c2[2] } end
  end
  -- UserValidBattleItem's rows: `ld hl, rows` then (item, species, form) until $FF
  if out.validItem and uvb then
    local p3, c3 = find(x, uvb.bank, uvb.address, 40, { 0x21, false, false, 0x2A, 0x3C, 0x28 })
    if p3 then
      local t = w(c3, 1)
      out.validItem.rows = {}
      for r = 0, 30 do
        local it = byte(x, uvb.bank, t + r * 3)
        if not it or it == 0xFF then break end
        out.validItem.rows[#out.validItem.rows + 1] = { item = it, species = byte(x, uvb.bank, t + r * 3 + 1) }
      end
    end
  end
  -- SpeedAbilities: rows (ability, handler) up to $FF
  if sa then
    local vl, vh = lohi(gbv.address)
    local ml, mh = lohi(mad.address)
    out.abilities = {}
    for r = 0, 12 do
      local ab = byte(x, sa.bank, sa.address + r * 3)
      if not ab or ab == 0xFF then break end
      local h = word(x, sa.bank, sa.address + r * 3 + 1)
      local row
      local pu, cu = find(x, sa.bank, h, 1, { 0x3E, false, 0xCD, vl, vh, 0xCB, false, 0xC8, 0x3E, false, 0xC3, ml, mh })
      local pq, cq = find(x, sa.bank, h, 1, { 0x3E, false, 0xCD, vl, vh, 0xA7, 0xC8, 0x3E, false, 0xC3, ml, mh })
      if pu and cu[2] >= 0x40 and cu[2] < 0x80 then
        row = { ability = ab, kind = "varBit", var = cu[1], bit = math.floor((cu[2] - 0x47) / 8), mod = cu[3] }
      elseif pq then
        row = { ability = ab, kind = "status", var = cq[1], mod = cq[2] }
      elseif byte(x, sa.bank, h) == 0x06 then
        -- `ld b, W / (jr) / ld c, mod / jr WeatherBoostAbility`
        local wid = byte(x, sa.bank, h + 1)
        local q = h + 2
        for _ = 1, 4 do
          local op = byte(x, sa.bank, q)
          if op == 0x18 then
            local d = byte(x, sa.bank, q + 1)
            q = q + 2 + (d > 127 and d - 256 or d)
          elseif op == 0x0E then
            row = { ability = ab, kind = "weather", weather = wid, mod = byte(x, sa.bank, q + 1) }
            break
          else
            break
          end
        end
      end
      if row then out.abilities[#out.abilities + 1] = row end
    end
  end
  return next(out) and out or nil
end

local function blueCard(x)
  local h, pc = sym(x, "BlueCardMenuDataHeader_Buy"), sym(x, "BlueCardMenuDataHeader_Buy.PrintPointCosts")
  if not (h and pc) then return nil end
  local left = byte(x, h.bank, h.address + 2)
  local md = word(x, h.bank, h.address + 5)
  local spacing = md and byte(x, h.bank, md + 2)
  local p, c = find(x, pc.bank, pc.address, 8, { 0x01, false, false, 0x09 })
  if not (left and spacing and p) then return nil end
  -- the name sits at left + 1 (the cursor column first); the cost pointer is
  -- that plus the spacing, plus the routine's own step
  local at = left + 1 + spacing + w(c, 1)
  return { col = at % 20, below = math.floor(at / 20), nameCol = left + 1 }
end

local function polished136(x)
  if x.version ~= "polishedcrystal" then return nil end
  local out = {}
  local ok, v = pcall(polishedSpeed, x)
  if ok and v then out.speed = v end
  ok, v = pcall(blueCard, x)
  if ok and v then out.blueCard = v end
  return next(out) and out or nil
end

local function prism136(x)
  if x.version ~= "prism" then return nil end
  local out = {}
  local ok, v = pcall(prismDamage136, x)
  if ok and v then out.damage = v end
  ok, v = pcall(prismSpeed136, x)
  if ok and v then out.speed = v end
  return next(out) and out or nil
end

function M.register(T)
  T.readers.prism136 = prism136
  T.readers.polished136 = polished136
end
M._prism136 = prism136
M._polished136 = polished136
return M
