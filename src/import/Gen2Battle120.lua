-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 120: the catch, the wild flee, the roamers' timing and Prism's
-- START menu clock, read off the player's ROM for field.gen2RomTables
-- (registered into src/import/Gen2RomTables.lua's `readers`).  Each reader
-- walks the routine that does the work and checks its instruction shape; a
-- cartridge laid out another way contributes nothing and the runtime keeps
-- its older behaviour.  Nothing here holds cartridge data.
--
--   catch120   kind "gsc"      PokeBallEffect: the Master Ball / tutorial
--                              exits, BallMultiplierFunctionTable (item ->
--                              routine, each routine's shape and numbers),
--                              the Level Ball's skipped HP step, the status
--                              add (and the `and a` that never sees BRN /
--                              PSN / PAR), the held-item step that looks the
--                              CATCH VALUE up as an item number, the
--                              wobble table GetPokeBallWobble walks, the four
--                              texts and the Friend Ball's happiness
--              kind "polished" GetModifiedCaptureRate / CheckCriticalCapture
--                              / GetPokeBallWobble (MultiplyAndDivide nibbles,
--                              the critical capture's dex thresholds and
--                              Catch Charm, the shake table)
--              kind "prism"    ItemBall / CalculateModifiedCatchRate /
--                              IsCriticalCapture / GetPokeBallWobble (16-bit
--                              shake table), the park tail
--   flee120    TryEnemyFlee's always / often / sometimes lists and its two
--              Random gates (Gold / Silver / Crystal), Prism's extra
--              SubStatus gate
--   roam120    which MapSetupScript_* run UpdateRoamMons / JumpRoamMons, the
--              setup each field move's `newloadmap` asks for, and
--              BattleEnd_HandleRoamMons (the roaming battle type, the 1-in-16
--              mask, the status a Polished roamer keeps)
--   startBox120  Prism's StartMenu clock box (ClearBox, PlaceWeekday,
--              MainMenu_PrintDate, PrintHoursMins, the seconds)
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end
local function sym(x, name)
  local ok, v = pcall(x.symbol, x, name)
  return ok and v or nil
end
local function at(x, name) local s = sym(x, name) return s and s.address or nil end

-- every label at bank:address (aliases share an address)
local function namesAt(x, bank, address)
  if not x._g2b120Names then
    local by = {}
    for name, loc in pairs(x.symbols or {}) do
      if type(loc) == "table" then
        local b, a = tonumber(loc[1]), tonumber(loc[2])
        if b and a then
          local k = b * 65536 + a
          by[k] = by[k] or {}
          by[k][#by[k] + 1] = name
        end
      end
    end
    x._g2b120Names = by
  end
  local k = (address < 0x4000 and 0 or bank) * 65536 + address
  return x._g2b120Names[k] or {}
end
local function hasName(names, pattern)
  for _, n in ipairs(names) do if n:find(pattern) then return n end end
  return nil
end

-- do the bytes at bank:a match `want` (nil = any byte)?
local function code(x, bank, a, want)
  for i, v in ipairs(want) do
    if v ~= false and byte(x, bank, a + i - 1) ~= v then return false end
  end
  return true
end
-- first offset in [from, from + span) where `want` matches
local function find(x, bank, from, span, want)
  for i = 0, span - 1 do
    if code(x, bank, from + i, want) then return from + i end
  end
  return nil
end
local ANY = false

local function lo(v) return v % 256 end
local function hi(v) return math.floor(v / 256) % 256 end

local function charmap(x)
  if x._g2b120Charmap == nil then
    local ok, c = pcall(x.readSourceTable, x, "charmap")
    x._g2b120Charmap = ok and c or false
  end
  return x._g2b120Charmap or nil
end
local function text(x, bank, address)
  local ok, s = pcall(x.decodeGen2TextAt, x, bank, address, charmap(x), true)
  if ok and type(s) == "string" then
    s = s:gsub("%s+$", "")
    if s ~= "" then return s end
  end
  return nil
end

-- the four texts after the toss: `ld hl, <text> / jp z, <say it>` chained
-- four times (GSC compare the count with `cp n`, the hacks `dec a` it)
local function missTexts(x, bank, from, span)
  for i = 0, span - 1 do
    local p = from + i
    local out = {}
    local q = p
    for _ = 1, 4 do
      local k = find(x, bank, q, 8, { 0x21, ANY, ANY, 0xCA })
      if not k then break end
      out[#out + 1] = text(x, bank, word(x, bank, k + 1))
      q = k + 6
    end
    if #out == 4 then
      local found = find(x, bank, p, 8, { 0x21, ANY, ANY, 0xCA })
      if found then return out end
    end
  end
  return nil
end

-- the ball item a `ld a, [wCurItem] / cp n / jr nz` gate tests, and whether
-- the next few bytes write a value into a party / box happiness slot
local function happinessBalls(x, bank, from, span, curItem)
  local cur = at(x, "wCurItem") or curItem
  if not cur then return nil end
  local out
  for i = 0, span - 1 do
    local p = from + i
    -- `cp n / jr nz, .skip` with `ld a, [wCurItem]` just before it
    local gated = false
    if code(x, bank, p, { 0xFE, ANY, 0x20 }) then
      for back = 3, 12 do
        if code(x, bank, p - back, { 0xFA, lo(cur), hi(cur) }) then gated = true break end
      end
    end
    if gated then
      local item = byte(x, bank, p + 1)
      for j = 3, 24 do
        local q = p + j
        local op = byte(x, bank, q)
        local v
        if op == 0x36 then v = byte(x, bank, q + 1)                      -- ld [hl], n
        elseif op == 0x3E and (byte(x, bank, q + 2) == 0x77 or byte(x, bank, q + 2) == 0xEA) then
          v = byte(x, bank, q + 1)                                       -- ld a, n / ld [..], a
        end
        if v then
          -- the slot written is a happiness one: a `wPartyMon1Happiness`-
          -- style label on the `ld hl` / `ld [nn], a`, or (a build without
          -- WRAM labels) `ld hl, n / ld bc, $30` -- a party struct row
          local okSlot = false
          for k = p + 3, q + 3 do
            if byte(x, bank, k) == 0x21 or byte(x, bank, k) == 0xEA then
              local w = word(x, bank, k + 1)
              if w and w >= 0xC000 and hasName(namesAt(x, 0, w), "Happiness") then okSlot = true end
              if byte(x, bank, k) == 0x21 and code(x, bank, k + 3, { 0x01, 0x30, 0x00 }) then okSlot = true end
            end
          end
          if okSlot then
            out = out or {}
            out[item] = out[item] or v
          end
          break
        end
        if op == 0xC9 or (op == 0xCD and word(x, bank, q + 1) == at(x, "PrintText")) then break end
      end
    end
  end
  return out
end

-- ---------------------------------------------------------------- GSC catch
local function gscBalls(x, tbl)
  local balls = {}
  local p = tbl.address
  for _ = 1, 32 do
    local item = byte(x, tbl.bank, p)
    if not item or item == 0xFF then break end
    local r = word(x, tbl.bank, p + 1)
    local b = tbl.bank
    local names = namesAt(x, b, r)
    local rec
    if code(x, b, r, { 0xCB, 0x20, 0xD0, 0x06, 0xFF, 0xC9 }) then
      rec = { kind = "double" }
    elseif code(x, b, r, { 0x78, 0xCB, 0x3F, 0x80, 0x47, 0xD0, 0x06, 0xFF, 0xC9 }) then
      rec = { kind = "half" }
    elseif hasName(names, "^HeavyBall") then
      rec = M.gscHeavy(x, b, r)
    elseif hasName(names, "^LureBall") then
      -- `ld a, [wBattleType] / cp n / ret nz`, then a x3 (add a, a / add b)
      if code(x, b, r, { 0xFA, ANY, ANY, 0xFE, ANY, 0xC0, 0x78, 0x87, 0x38, ANY, 0x80 }) then
        rec = { kind = "lure", battleType = byte(x, b, r + 4), num = 3 }
      end
    elseif hasName(names, "^MoonBall") then
      rec = M.gscMoon(x, b, r)
    elseif hasName(names, "^LoveBall") then
      -- the two genders compared, `cp d / pop bc / ret nz`: the x8 is for
      -- the SAME gender (and the same species: `cp c / ret nz` first)
      local k = find(x, b, r, 80, { 0xBA, 0xC1, 0xC0, 0xCB, 0x20 })
      local same = find(x, b, r, 12, { 0xB9, 0xC0 })
      if k and same then rec = { kind = "love", sameSpecies = true, sameGender = true, num = 8 } end
    elseif hasName(names, "^FastBall") then
      -- `ld hl, <list> / ld d, n` then GetFarByte(bank) over n BYTES
      if code(x, b, r, { 0xFA, ANY, ANY, 0x4F, 0x21, ANY, ANY, 0x16, ANY, 0x3E, ANY }) then
        local list, lb, n = word(x, b, r + 5), byte(x, b, r + 10), byte(x, b, r + 8)
        local species = {}
        for i = 0, n - 1 do
          local s = byte(x, lb, list + i)
          if s and s ~= 0xFF then species[#species + 1] = s end
        end
        rec = { kind = "fast", species = species, num = 4 }
      end
    elseif hasName(names, "^LevelBall") then
      if find(x, b, r, 12, { 0xB9, 0xD0, 0xCB, 0x20 }) then rec = { kind = "level" } end
    end
    if rec then
      rec.label = names[1]
      balls[item] = rec
    end
    p = p + 3
  end
  return balls
end

-- HeavyBallMultiplier: the weight off the Pokedex entry (with the bank its
-- own HeavyBall_GetDexEntryBank picks: species >> 6, not (species - 1) >> 6),
-- scaled by the routine's shifts into the byte the WeightsTable is walked with
function M.gscHeavy(x, b, r)
  -- Crystal: `ld hl, <pointers> / dec a / ... / ld a, BANK / call GetFarWord`,
  -- the entry's bank from HeavyBall_GetDexEntryBank (species >> 6 into a
  -- four-byte table).  Gold / Silver: `dec a / ld hl, <pointers> / ... /
  -- rlca / rlca / and 3 / add base` -- (species - 1) >> 6, the right bank
  local ptrs, pbank, bankOf
  local t = find(x, b, r, 8, { 0x21, ANY, ANY, 0x3D, 0x5F, 0x16, 0x00, 0x19, 0x19, 0x3E, ANY, 0xCD })
  local gb = sym(x, "HeavyBall_GetDexEntryBank")
  if t and gb then
    ptrs, pbank = word(x, b, t + 1), byte(x, b, t + 10)
    local bt = find(x, gb.bank, gb.address, 16, { 0x21, ANY, ANY, 0x16, 0x00, 0x5F, 0x19 })
    if not bt then return nil end
    local banksAt = word(x, gb.bank, bt + 1)
    local banks = {}
    for i = 0, 3 do banks[i] = byte(x, gb.bank, banksAt + i) end
    bankOf = function(s) return banks[math.floor(s / 64) % 4] end
  else
    local g = find(x, b, r, 8, { 0x3D, 0x21, ANY, ANY, 0x5F, 0x16, 0x00, 0x19, 0x19, 0x07, 0x07, 0xE6, 0x03,
                                 0xC6, ANY, 0x57, 0x3E, ANY, 0xCD })
    if not g then return nil end
    ptrs, pbank = word(x, b, g + 2), byte(x, b, g + 17)
    local base = byte(x, b, g + 14)
    bankOf = function(s) return base + math.floor((s - 1) / 64) % 4 end
  end
  -- the scaling the routine does (verified, then emulated)
  local shifts = find(x, b, r, 48, { 0xCB, 0x3C, 0xCB, 0x1D, 0x44, 0x4D, 0xCB, 0x38, 0xCB, 0x19, 0xCB, 0x38,
    0xCB, 0x19, 0xCB, 0x38, 0xCB, 0x19, 0xCB, 0x38, 0xCB, 0x19, 0xCD, ANY, ANY, 0xCB, 0x38, 0xCB, 0x19, 0xCD,
    ANY, ANY, 0x7C })
  local cmp = find(x, b, r, 96, { 0x4F, 0xFE, ANY, 0x38, ANY, 0x21, ANY, ANY })
  if not (shifts and cmp) then return nil end
  local light = byte(x, b, cmp + 2)
  local rowsAt = word(x, b, cmp + 6)
  local rows = {}
  for i = 0, 15 do
    local th, add = byte(x, b, rowsAt + i * 2), byte(x, b, rowsAt + i * 2 + 1)
    if not th then break end
    rows[#rows + 1] = { th, add }
    if th == 0xFF then break end
  end
  local lm = find(x, b, cmp, 48, { 0x78, 0xD6, ANY, 0x47, 0xD0, 0x06, ANY, 0xC9 })
  if not lm or #rows == 0 then return nil end
  local weight = {}
  for s = 1, 251 do
    local p = word(x, pbank, ptrs + (s - 1) * 2)
    local bank = bankOf(s)
    if p and bank then
      local q = p
      for _ = 1, 0x400 do
        local c = byte(x, bank, q)
        q = q + 1
        if c == nil or c == 0x50 then break end
      end
      local w = word(x, bank, q + 2)
      if w then
        local hl = math.floor(w / 2)
        local bc = math.floor(hl / 16)
        hl = (hl - bc) % 65536
        bc = math.floor(bc / 2)
        hl = (hl - bc) % 65536
        weight[s] = math.floor(hl / 256)
      end
    end
  end
  return { kind = "heavy", light = light, lightSub = byte(x, b, lm + 2), floor = byte(x, b, lm + 6),
           rows = rows, above = true, weight = weight }
end

-- MoonBallMultiplier: the evolution entry's type byte, then the byte the
-- routine's `inc hl`s land on, against its constant
function M.gscMoon(x, b, r)
  local t = find(x, b, r, 12, { 0x21, ANY, ANY, 0x09, 0x09, 0x3E, ANY, 0xCD })
  local c1 = find(x, b, r, 40, { 0x3E, ANY, 0xCD, ANY, ANY, 0xFE, ANY, 0xC1, 0xC0 })
  if not (t and c1) then return nil end
  local ptrs, eb = word(x, b, t + 1), byte(x, b, t + 6)
  local q, incs = c1 + 9, 0
  while byte(x, b, q) == 0x23 and incs < 8 do incs = incs + 1 q = q + 1 end
  local c2 = find(x, b, q, 8, { 0x3E, ANY, 0xCD, ANY, ANY, 0xFE, ANY })
  if not c2 then return nil end
  local evoType, item = byte(x, b, c1 + 6), byte(x, b, c2 + 6)
  local species = {}
  for s = 1, 251 do
    local p = word(x, eb, ptrs + (s - 1) * 2)
    if p and byte(x, eb, p) == evoType and byte(x, eb, p + incs) == item then species[#species + 1] = s end
  end
  return { kind = "moon", species = species, num = 4 }
end

local function gscCatch(x)
  local pbe, tbl = sym(x, "PokeBallEffect"), sym(x, "BallMultiplierFunctionTable")
  local wob = sym(x, "WobbleProbabilities")
  if not (pbe and tbl and wob and sym(x, "PokeBallEffect.get_multiplier_loop")) then return nil end
  local b, a = pbe.bank, pbe.address
  local cur, btype = at(x, "wCurItem"), at(x, "wBattleType")
  local out = { kind = "gsc" }
  -- the two straight-to-caught exits
  local cwf = at(x, "PokeBallEffect.catch_without_fail")
  for i = 0, 0x60 do
    local p = a + i
    if byte(x, b, p) == 0xFA and byte(x, b, p + 3) == 0xFE and byte(x, b, p + 5) == 0xCA
       and word(x, b, p + 6) == cwf then
      local w = word(x, b, p + 1)
      if w == cur then out.master = byte(x, b, p + 4)
      elseif w == btype then out.tutorial = byte(x, b, p + 4) end
    end
  end
  -- the Level Ball's `cp n / ld a, b / jp z, .skip_hp_calc`
  local skip = at(x, "PokeBallEffect.skip_hp_calc") or at(x, "PokeBallEffect.max_2")
  local k = find(x, b, a, 0x100, { 0xFA, lo(cur or 0), hi(cur or 0), 0xFE, ANY, 0x78, 0xCA, lo(skip or 0), hi(skip or 0) })
  if k then out.skipHP = byte(x, b, k + 4) end
  -- .statuscheck: `and m / ld c, v / jr nz / and a / ld c, w / jr nz` -- the
  -- second test is on the same masked byte, so w is never added
  local st = find(x, b, a, 0x140, { 0xE6, ANY, 0x0E, ANY, 0x20, ANY, 0xA7, 0x0E, ANY, 0x20 })
  if not st then return nil end
  out.statusMask, out.statusAdd = byte(x, b, st + 1), byte(x, b, st + 3)
  out.otherAdd = 0
  -- the held step: `ld a, [wBattleMonItem]` lost under the farcall, b (the
  -- value so far) taken as the item, `cp HELD_CATCH_CHANCE`
  local h = find(x, b, st, 0x30, { 0x78, 0xFE, ANY, 0xD1, 0x7A, 0x20 })
  if h then out.held = { effect = byte(x, b, h + 2), byValue = true } end
  -- `call Random / cp b / ld a, 0 / jr z, caught / jr nc, fail`: caught on <=
  if not find(x, b, a, 0x140, { 0xB8, 0x3E, 0x00, 0x28, ANY, 0x30 }) then return nil end
  out.balls = gscBalls(x, tbl)
  -- the wobble table: rows of (catch value ceiling, chance) to the 255 row
  local rows = {}
  for i = 0, 31 do
    local th, pr = byte(x, wob.bank, wob.address + i * 2), byte(x, wob.bank, wob.address + i * 2 + 1)
    if not th then break end
    rows[#rows + 1] = { th, pr }
    if th == 0xFF then break end
  end
  out.wobble = rows
  out.texts = missTexts(x, b, at(x, "PokeBallEffect.fail_to_catch") or a, 0x80)
  out.happiness = happinessBalls(x, b, a, 0x340)
  return out
end

-- ----------------------------------------------------------- Polished catch
local function nibbles(v) return math.floor(v / 16), v % 16 end

local function polishedCatch(x)
  local gm, cc = sym(x, "GetModifiedCaptureRate"), sym(x, "CheckCriticalCapture")
  local tbl, wob = sym(x, "BallMultiplierFunctionTable"), sym(x, "GetPokeBallWobble.WobbleProbabilities")
  local mad = at(x, "MultiplyAndDivide")
  if not (gm and cc and tbl and wob and mad) then return nil end
  local b, a = gm.bank, gm.address
  local out = { kind = "polished" }
  -- the two `$FF` exits: `ld a, [n] / cp v / ld a, $FF / ret z`
  local cur, btype = at(x, "wCurItem"), at(x, "wBattleType")
  for i = 0, 0x14 do
    local p = a + i
    if code(x, b, p, { 0xFA, ANY, ANY, 0xFE, ANY, 0x3E, 0xFF, 0xC8 }) then
      local w = word(x, b, p + 1)
      if w == cur then out.master = byte(x, b, p + 4) elseif w == btype then out.tutorial = byte(x, b, p + 4) end
    end
  end
  -- the status steps: `bit n, a / jr nz` arms landing on `ld a, nm / jr` or
  -- `ld a, nm` before `call MultiplyAndDivide`, and the sleep counter mask
  local fz = sym(x, "GetModifiedCaptureRate.frozen")
  local pb = sym(x, "GetModifiedCaptureRate.psn_brn_par")
  local done = sym(x, "GetModifiedCaptureRate.status_done")
  if not (fz and pb and done) then return nil end
  local fr = code(x, b, fz.address, { 0x3E }) and byte(x, b, fz.address + 1)
  local pr = code(x, b, pb.address, { 0x3E }) and byte(x, b, pb.address + 1)
  local fin = code(x, b, done.address, { 0x3E, ANY, 0xCD, lo(mad), hi(mad) }) and byte(x, b, done.address + 1)
  if not (fr and pr and fin) then return nil end
  out.status = { frz = { nibbles(fr) }, slp = { nibbles(fr) }, other = { nibbles(pr) } }
  out.final = { nibbles(fin) }
  -- the halving loop on the max HP (`srl h / rr l` + MultiplyAndDivide $12)
  local lp = sym(x, "GetModifiedCaptureRate.loop")
  if not (lp and find(x, b, lp.address, 12, { 0xCB, 0x3C, 0xCB, 0x1D, 0x3E, 0x12 })) then return nil end
  -- balls: BattleJumptable rows (item, routine) to $FF
  local balls = {}
  local p = tbl.address
  for _ = 1, 40 do
    local item = byte(x, tbl.bank, p)
    if not item or item == 0xFF then break end
    local r = word(x, tbl.bank, p + 1)
    local names = namesAt(x, tbl.bank, r)
    local rb = tbl.bank
    local rec
    -- a plain `ld a, nm / jp MultiplyAndDivide`
    if code(x, rb, r, { 0x3E, ANY, 0xC3, lo(mad), hi(mad) }) then
      local n, d = nibbles(byte(x, rb, r + 1))
      rec = { kind = "mad", num = n, den = d }
    elseif hasName(names, "^HeavyBall") then
      local cmp = find(x, rb, r, 24, { 0xFE, ANY, 0x38, ANY, 0x11, ANY, ANY })
      local lm = sym(x, "HeavyBallMultiplier.lightmon")
      local gw = sym(x, "GetSpeciesWeight")
      if cmp and lm and gw then
        local tb = find(x, gw.bank, gw.address, 12, { 0x21, ANY, ANY, 0x09, 0x09, 0x09, 0x09, 0x3E, ANY })
        local rowsAt = word(x, rb, cmp + 5)
        local rows = {}
        for i = 0, 15 do
          local th, add = byte(x, rb, rowsAt + i * 2), byte(x, rb, rowsAt + i * 2 + 1)
          if not th then break end
          rows[#rows + 1] = { th, add }
          if th == 0xFF then break end
        end
        local weight = {}
        if tb then
          local wt, wb = word(x, gw.bank, tb + 1), byte(x, gw.bank, tb + 8)
          local first = require("src.import.Gen2PolishedForms").firstIndex(x) or 0
          for s = 1, math.max(0, first - 1) do
            local w = word(x, wb, wt + (s - 1) * 4)
            if w then weight[s] = math.floor(w / 256) end
          end
        end
        if code(x, rb, lm.address, { 0x7E, 0xD6, ANY, 0x77, 0xD0, 0x36, ANY }) then
          rec = { kind = "heavy", light = byte(x, rb, cmp + 1), lightSub = byte(x, rb, lm.address + 2),
                  floor = byte(x, rb, lm.address + 6), rows = rows, atLeast = true, weight = weight }
        end
      end
    elseif hasName(names, "^LureBall") then
      if code(x, rb, r, { 0xFA, ANY, ANY, 0xFE, ANY, 0xC0, 0x3E, ANY, 0xC3 }) then
        local n, d = nibbles(byte(x, rb, r + 7))
        rec = { kind = "lure", battleType = byte(x, rb, r + 4), num = n, den = d }
      end
    elseif hasName(names, "^MoonBall") then
      -- the type byte, then `inc hl` x n, against the constant (the same
      -- reads on the same table as the cartridge)
      local c1 = find(x, rb, r, 24, { 0x3E, ANY, 0xCD, ANY, ANY, 0xFE, ANY, 0xC1, 0xC0 })
      local evo = sym(x, "EvosAttacksPointers")
      if c1 and evo then
        local q, incs = c1 + 9, 0
        while byte(x, rb, q) == 0x23 and incs < 8 do incs = incs + 1 q = q + 1 end
        local c2 = find(x, rb, q, 8, { 0x3E, ANY, 0xCD, ANY, ANY, 0xFE, ANY, 0xC1, 0xC0, 0x3E, ANY })
        if c2 then
          local eb, ty, it = byte(x, rb, c1 + 1), byte(x, rb, c1 + 6), byte(x, rb, c2 + 6)
          local species = {}
          local first = require("src.import.Gen2PolishedForms").firstIndex(x) or 0
          for s = 1, math.max(0, first - 1) do
            local pp = word(x, evo.bank, evo.address + (s - 1) * 2)
            if pp and byte(x, eb, pp) == ty and byte(x, eb, pp + incs) == it then species[#species + 1] = s end
          end
          local n, d = nibbles(byte(x, rb, c2 + 10))
          rec = { kind = "moon", species = species, num = n, den = d }
        end
      end
    elseif hasName(names, "^LoveBall") then
      local k = find(x, rb, r, 48, { 0xD8, 0xC8, 0x3E, ANY, 0xC3 })
      if k then
        local n, d = nibbles(byte(x, rb, k + 3))
        rec = { kind = "love", sameSpecies = true, opposite = true, num = n, den = d }
      end
    elseif hasName(names, "^FastBall") then
      local k = find(x, rb, r, 32, { 0xFE, ANY, 0xD8, 0x3E, ANY, 0xC3 })
      if k then
        local n, d = nibbles(byte(x, rb, k + 4))
        rec = { kind = "fast", baseSpeed = byte(x, rb, k + 1), num = n, den = d }
      end
    elseif hasName(names, "^LevelBall") then
      local dl = sym(x, "DoLevelBallMultiplier")
      if dl and code(x, rb, dl.address, { 0xB9, 0xD0, 0xF5, 0x3E, ANY }) then
        local n, d = nibbles(byte(x, rb, dl.address + 4))
        rec = { kind = "level", num = n, den = d }
      end
    elseif hasName(names, "^RepeatBall") then
      local k = find(x, rb, r, 16, { 0xC8, 0x3E, ANY, 0xC3 })
      if k then local n, d = nibbles(byte(x, rb, k + 2)) rec = { kind = "repeat", num = n, den = d } end
    elseif hasName(names, "^TimerBall") then
      -- `ld a, [turns] / dec a / ld b, a / add a, a / add b / add n / cp cap`,
      -- Multiply, then MultiplyAndDivide nm
      if code(x, rb, r, { 0xFA, ANY, ANY, 0x3D, 0x47, 0x87, 0x80, 0xC6, ANY, 0xFE, ANY }) then
        local k = find(x, rb, r, 32, { 0x3E, ANY, 0xC3, lo(mad), hi(mad) })
        if k then
          local n, d = nibbles(byte(x, rb, k + 1))
          rec = { kind = "timer", step = 3, add = byte(x, rb, r + 8), cap = byte(x, rb, r + 10), num = n, den = d }
        end
      end
    elseif hasName(names, "^NestBall") then
      if code(x, rb, r, { 0xFA, ANY, ANY, 0xFE, ANY, 0xD0, 0x2F, 0xC6, ANY }) then
        local k = find(x, rb, r, 24, { 0x3E, ANY, 0xC3, lo(mad), hi(mad) })
        if k then
          local n, d = nibbles(byte(x, rb, k + 1))
          -- cpl / add n: (255 - level) + n, low byte = n - 1 - level
          rec = { kind = "nest", below = byte(x, rb, r + 4), base = (byte(x, rb, r + 8) - 1) % 256, num = n, den = d }
        end
      end
    elseif hasName(names, "^NetBall") then
      local types = {}
      for i = 0, 18 do
        if byte(x, rb, r + i) == 0xFE and (byte(x, rb, r + i + 2) == 0x28 or byte(x, rb, r + i + 2) == 0xC0) then
          types[byte(x, rb, r + i + 1)] = true
        end
      end
      local k = find(x, rb, r, 32, { 0x3E, ANY, 0xC3, lo(mad), hi(mad) })
      if k and next(types) then
        local n, d = nibbles(byte(x, rb, k + 1))
        rec = { kind = "net", types = types, num = n, den = d }
      end
    elseif hasName(names, "^DiveBall") then
      local states = {}
      for i = 0, 10 do
        if byte(x, rb, r + i) == 0xFE and byte(x, rb, r + i + 2) == 0x28 then states[byte(x, rb, r + i + 1)] = true end
      end
      local bt = find(x, rb, r, 20, { 0xFA, lo(btype or 0), hi(btype or 0), 0xFE, ANY, 0xC0 })
      local k = find(x, rb, r, 32, { 0x3E, ANY, 0xC3, lo(mad), hi(mad) })
      if k and bt then
        local n, d = nibbles(byte(x, rb, k + 1))
        rec = { kind = "dive", surf = true, battleType = byte(x, rb, bt + 4), num = n, den = d }
      end
    elseif hasName(names, "^QuickBall") then
      if code(x, rb, r, { 0xFA, ANY, ANY, 0x3D, 0xC0, 0x3E, ANY, 0xC3 }) then
        local n, d = nibbles(byte(x, rb, r + 6))
        rec = { kind = "quick", turn = 1, num = n, den = d }
      end
    elseif hasName(names, "^DuskBall") then
      local env = code(x, rb, r, { 0xFA, ANY, ANY, 0xFE, ANY, 0x28 }) and byte(x, rb, r + 4)
      local times = {}
      for i = 6, 18 do
        if byte(x, rb, r + i) == 0xFE and (byte(x, rb, r + i + 2) == 0x28 or byte(x, rb, r + i + 2) == 0xC0) then
          times[byte(x, rb, r + i + 1)] = true
        end
      end
      local k = find(x, rb, r, 32, { 0x3E, ANY, 0xC3, lo(mad), hi(mad) })
      if env and k then
        local n, d = nibbles(byte(x, rb, k + 1))
        rec = { kind = "dusk", environment = env, timeBits = times, num = n, den = d }
      end
    elseif hasName(names, "^DreamBall") then
      if code(x, rb, r, { 0xFA, ANY, ANY, 0xE6, ANY, 0xC8, 0x3E, ANY, 0xC3 }) then
        local n, d = nibbles(byte(x, rb, r + 7))
        rec = { kind = "dream", num = n, den = d }
      end
    end
    if rec then rec.label = names[1] balls[item] = rec end
    p = p + 3
  end
  out.balls = balls
  -- CheckCriticalCapture: the owned-count thresholds (big-endian words to
  -- $FFFF) and the divisor, halved with the Catch Charm key item
  local mul = sym(x, "CheckCriticalCapture.multipliers")
  local cm = find(x, cc.bank, cc.address, 0x40, { 0x3E, ANY, 0xEA, ANY, ANY, 0xCD, ANY, ANY, 0x3E, ANY, 0x38, 0x01, 0x87 })
  if mul and cm then
    local th = {}
    for i = 0, 15 do
      local h1, l1 = byte(x, cc.bank, mul.address + i * 2), byte(x, cc.bank, mul.address + i * 2 + 1)
      if not h1 or (h1 == 0xFF and l1 == 0xFF) then break end
      th[#th + 1] = h1 * 256 + l1
    end
    out.critical = { thresholds = th, charmKeyItem = byte(x, cc.bank, cm + 1),
                     charmDiv = byte(x, cc.bank, cm + 9), div = byte(x, cc.bank, cm + 9) * 2 }
  end
  -- the shake table: rows (value, chance) walked to the first value >= the
  -- catch value, the previous row's chance when it passes it
  local rows = {}
  for i = 0, 255 do
    local v, c = byte(x, wob.bank, wob.address + i * 2), byte(x, wob.bank, wob.address + i * 2 + 1)
    if not v then break end
    rows[#rows + 1] = { v, c }
    if v == 0xFF or (i > 0 and v < rows[#rows - 1][1]) then
      if v ~= 0xFF then rows[#rows] = nil end
      break
    end
  end
  out.wobble = rows
  out.checks = 4
  out.texts = missTexts(x, sym(x, "PokeBallEffect").bank, sym(x, "PokeBallEffect").address, 0xD0)
  out.happiness = happinessBalls(x, sym(x, "PokeBallEffect").bank, sym(x, "PokeBallEffect").address, 0x2C0)
  -- the Heal Ball: `cp n / jr nz / ... / call HealPartyMon`
  local heal = at(x, "HealPartyMon")
  if heal then
    local pb2 = sym(x, "PokeBallEffect")
    for i = 0, 0x2C0 do
      local q = pb2.address + i
      if byte(x, pb2.bank, q) == 0xFE and byte(x, pb2.bank, q + 2) == 0x20 then
        local e = find(x, pb2.bank, q + 4, 10, { 0xCD, lo(heal), hi(heal) })
        if e then out.heal = byte(x, pb2.bank, q + 1) break end
      end
    end
  end
  return out
end

-- -------------------------------------------------------------- Prism catch
local function prismCatch(x)
  local ib, cm = sym(x, "ItemBall"), sym(x, "CalculateModifiedCatchRate")
  local tbl, crit = sym(x, "BallMultiplierFunctionTable"), sym(x, "IsCriticalCapture")
  local mult = sym(x, "MultiplyCatchRate")
  local great = sym(x, "GreatBallMultiplier")
  if not (ib and cm and tbl and crit and mult and great) then return nil end
  local b = cm.bank
  local out = { kind = "prism" }
  -- ItemBall: `ld a, [wCurItem] / cp n / jr z, caught` before the call
  local k = find(x, ib.bank, ib.address, 0x40, { 0xFE, ANY, 0x28, ANY, 0xCD, lo(cm.address), hi(cm.address) })
  if not k then return nil end
  out.master = byte(x, ib.bank, k + 1)
  -- the status steps after the divide: `and m / call nz, <x2>`, `and m /
  -- call nz, <x1.5>`, and the park tail `bit n, a / ret z` into the x1.5
  local dbl = sym(x, "DoubleCatchRate")
  local s1 = find(x, b, cm.address, 0x60, { 0xE6, ANY, 0xC4, lo(dbl and dbl.address or 0), hi(dbl and dbl.address or 0) })
  local s2 = find(x, b, cm.address, 0x60, { 0xE6, ANY, 0xC4, lo(great.address), hi(great.address) })
  if not (s1 and s2) then return nil end
  out.status = { double = byte(x, b, s1 + 1), half = byte(x, b, s2 + 1) }
  if byte(x, b, great.address - 1) == 0xC8 and byte(x, b, great.address - 3) == 0xCB then
    out.parkTail = true
  end
  -- balls: IsInArray rows (item, routine), 3 bytes, to $FF
  local balls = {}
  local p = tbl.address
  for _ = 1, 32 do
    local item = byte(x, b, p)
    if not item or item == 0xFF then break end
    local r = word(x, b, p + 1)
    local names = namesAt(x, b, r)
    local rec
    if r == great.address then rec = { kind = "half" }
    elseif dbl and r == dbl.address then rec = { kind = "mul", num = 2 }
    elseif hasName(names, "^RepeatBall") then
      if code(x, b, r, { 0xFA, ANY, ANY, 0x3D, 0xCD, ANY, ANY, 0xC8, 0x3E, ANY, 0x18 }) then
        rec = { kind = "repeat", num = byte(x, b, r + 9) }
      end
    elseif hasName(names, "^DuskBall") then
      local envs, timeAt = {}, nil
      for i = 0, 10 do
        if byte(x, b, r + i) == 0xFE and byte(x, b, r + i + 2) == 0x28 then envs[byte(x, b, r + i + 1)] = true end
      end
      local t = find(x, b, r, 16, { 0xFE, ANY, 0xD8 })
      local m1 = find(x, b, r, 24, { 0x3E, ANY, 0xCD, lo(mult.address), hi(mult.address), 0x3E, ANY })
      if t and m1 then
        rec = { kind = "dusk", environments = envs, nightFrom = byte(x, b, t + 1),
                num = byte(x, b, m1 + 1), den = byte(x, b, m1 + 6) }
      end
    elseif hasName(names, "^TimerBall") then
      if code(x, b, r, { 0xFA, ANY, ANY, 0xFE, ANY, 0x30, ANY, 0xC6, ANY, 0xCD, lo(mult.address), hi(mult.address), 0x3E, ANY }) then
        rec = { kind = "timer", cap = byte(x, b, r + 4), add = byte(x, b, r + 8), den = byte(x, b, r + 13), max = 4 }
      end
    elseif hasName(names, "^FastBall") then
      if code(x, b, r, { 0xFA, ANY, ANY, 0xFE, ANY, 0xD8 }) then rec = { kind = "fast", baseSpeed = byte(x, b, r + 4), num = 4 } end
    elseif hasName(names, "^QuickBall") then
      if code(x, b, r, { 0xFA, ANY, ANY, 0xA7, 0xC0, 0x3E, ANY }) then rec = { kind = "quick", turn = 0, num = byte(x, b, r + 6) } end
    elseif hasName(names, "^DiveBall") then
      local bt = code(x, b, r, { 0xFA, ANY, ANY, 0xFE, ANY, 0x28 }) and byte(x, b, r + 4)
      local m1 = find(x, b, r, 20, { 0x3E, ANY, 0x18 })
      if bt and m1 then rec = { kind = "dive", battleType = bt, surf = true, num = byte(x, b, m1 + 1) } end
    end
    if rec then rec.label = names[1] balls[item] = rec end
    p = p + 3
  end
  out.balls = balls
  -- IsCriticalCapture: caught-flag count, the thresholds after `ld hl, n`
  -- (to $FF), the all-caught multiplier, `ld a, n / ldh [hDivisor]`
  local th = find(x, crit.bank, crit.address, 0x18, { 0x06, 0x00, 0x21, ANY, ANY, 0xBE })
  local all = find(x, crit.bank, crit.address, 0x18, { 0xFE, 0xFF, 0x28, ANY })
  local dv = find(x, crit.bank, crit.address, 0x30, { 0x3E, ANY, 0xE0, ANY, 0x06, 0x04 })
  if th and all and dv then
    local list, at2 = {}, word(x, crit.bank, th + 3)
    for i = 0, 15 do
      local v = byte(x, crit.bank, at2 + i)
      if not v or v == 0xFF then break end
      list[#list + 1] = v
    end
    -- `jr z, .all` lands on `ld a, n`
    local allTo = byte(x, crit.bank, all + 3)
    local dest = all + 4 + (allTo >= 128 and allTo - 256 or allTo)
    local am = byte(x, crit.bank, dest) == 0x3E and byte(x, crit.bank, dest + 1) or nil
    out.critical = { thresholds = list, all = am, div = byte(x, crit.bank, dv + 1), bits = 256 }
  end
  -- GetPokeBallWobble: `ld b, 2 / jr nz / ld b, 4` (checks after a critical
  -- / a normal throw) and the 16-bit table it indexes with value - 1
  local wb
  for name, loc in pairs(x.symbols or {}) do
    if name == "PokeballWobbleProbabilities" and type(loc) == "table" then
      wb = { bank = tonumber(loc[1]), address = tonumber(loc[2]) }
    end
  end
  if wb then
    local g = find(x, wb.bank, wb.address - 0x90, 0x90, { 0x06, ANY, 0x20, 0x02, 0x06, ANY, 0xB8 })
    local rows = {}
    for i = 0, 255 do rows[i + 1] = word(x, wb.bank, wb.address + i * 2) end
    if g and #rows == 256 then
      out.wobble16 = rows
      out.critChecks, out.checks = byte(x, wb.bank, g + 1), byte(x, wb.bank, g + 5)
    end
  end
  out.texts = missTexts(x, ib.bank, ib.address, 0xC0)
  -- (a build without WRAM labels: wCurItem is what the Master Ball test reads)
  out.happiness = happinessBalls(x, ib.bank, ib.address, 0x300, word(x, ib.bank, k - 2))
  if not (out.wobble16 and out.critical) then return nil end
  return out
end

local function catch120(x)
  if sym(x, "GetModifiedCaptureRate") then return polishedCatch(x) end
  if sym(x, "CalculateModifiedCatchRate") and sym(x, "ItemBall") then return prismCatch(x) end
  return gscCatch(x)
end

-- ------------------------------------------------------------- TryEnemyFlee
local function flee120(x)
  local s = sym(x, "TryEnemyFlee")
  if not s then return nil end
  local b, a = s.bank, s.address
  local out = {}
  -- every `ld hl, <list> / call IsInArray` (de = 1: one-byte rows), in order,
  -- with the `cp n / jr nc, .Stay` gate before it (nil for the first)
  local lists, gate = {}, nil
  for i = 0, 0x58 do
    local p = a + i
    if code(x, b, p, { 0xFE, ANY, 0x30 }) then gate = byte(x, b, p + 1) end
    if code(x, b, p, { 0x11, 0x01, 0x00, 0x21, ANY, ANY, 0xCD }) then
      local at2, sp = word(x, b, p + 4), {}
      for k = 0, 31 do
        local v = byte(x, b, at2 + k)
        if not v or v == 0xFF then break end
        sp[#sp + 1] = v
      end
      lists[#lists + 1] = { gate = gate, species = sp }
    end
  end
  if #lists == 3 and lists[1].gate == nil and lists[2].gate and lists[3].gate then
    out.always = lists[1].species
    out.often = { below = lists[2].gate, species = lists[2].species }
    out.sometimes = { below = lists[3].gate, species = lists[3].species }
  end
  -- Prism's extra stay gate: `ld a, [n] / bit b, a / ret nz` on the foe's
  -- SubStatus2 (wEnemySubStatus2 in Crystal's layout)
  for i = 0, 0x20 do
    local p = a + i
    if code(x, b, p, { 0xFA, ANY, ANY, 0xCB, ANY, 0xC0 }) then
      local w = word(x, b, p + 1)
      out.gates = out.gates or {}
      out.gates[#out.gates + 1] = { address = w, bit = math.floor((byte(x, b, p + 4) - 0x40) / 8) }
    end
  end
  return (out.always or out.gates) and out or nil
end

-- ------------------------------------------------------------------ roamers
local SETUPS = { "warp", "continue", "reloadmap", "teleport", "door", "fall", "connection",
                 "linkreturn", "train", "submenu", "badwarp", "fly", "battletower" }

local function roam120(x)
  local cmds, upd, jmp = sym(x, "MapSetupCommands"), sym(x, "UpdateRoamMons"), sym(x, "JumpRoamMons")
  if not (cmds and upd and jmp) then return nil end
  local out = { setups = {} }
  -- each MapSetupScript_*: the roam command its rows run
  local scripts = {}
  for name, loc in pairs(x.symbols or {}) do
    local kind = type(name) == "string" and name:match("^MapSetupScript_(%a+)$")
    if kind and type(loc) == "table" and tonumber(loc[1]) == cmds.bank then
      scripts[tonumber(loc[2])] = kind:lower()
      local p = tonumber(loc[2])
      local act = "none"
      for _ = 1, 64 do
        local op = byte(x, cmds.bank, p)
        if not op or op == 0xFF then break end
        local e = cmds.address + op * 3
        local eb, ea = byte(x, cmds.bank, e), word(x, cmds.bank, e + 1)
        if not (eb and ea) then break end
        if eb % 0x80 == upd.bank and ea == upd.address then act = "update" end
        if eb % 0x80 == jmp.bank and ea == jmp.address then act = "jump" end
        p = p + (eb >= 0x80 and 2 or 1)
      end
      out.setups[kind:lower()] = act
    end
  end
  if not next(out.setups) then return nil end
  -- MapSetupScripts: hMapEntryMethod - $F1 indexes it
  local list = sym(x, "MapSetupScripts")
  local byMethod = {}
  if list then
    for i = 0, 15 do
      local w = word(x, list.bank, list.address + i * 2)
      local kind = w and scripts[w]
      if not kind then break end
      byMethod[0xF1 + i] = kind
    end
  end
  -- the field moves: `newloadmap <method>` in their scripts (the command's
  -- number found in ScriptCommandTable)
  local sct, nlm = sym(x, "ScriptCommandTable"), sym(x, "Script_newloadmap")
  local op
  if sct and nlm then
    for i = 0, 0xC0 do
      if word(x, sct.bank, sct.address + i * 2) == nlm.address then op = i break end
    end
  end
  out.moves = {}
  local function moveSetup(label)
    local s = sym(x, label)
    if not (s and op) then return nil end
    for i = 0, 0x40 do
      if byte(x, s.bank, s.address + i) == op then
        local m = byte(x, s.bank, s.address + i + 1)
        if m and byMethod[m] then return byMethod[m] end
      end
    end
    return nil
  end
  out.moves.fly = moveSetup("FlyFunction.FlyScript")
  out.moves.teleport = moveSetup("TeleportFunction.TeleportScript")
  out.moves.dig = moveSetup("EscapeRopeOrDig.UsedDigOrEscapeRopeScript")
  -- a build without those labels (Prism): Fly arrives through its own setup
  -- when the table has one, else Teleport's -- the names say which
  if not out.moves.fly and out.setups.fly then out.moves.fly = "fly" end
  if not out.moves.teleport and out.setups.teleport then out.moves.teleport = "teleport" end
  if not out.moves.dig and out.setups.door then out.moves.dig = "door" end
  -- BattleEnd_HandleRoamMons: `ld a, [wBattleType] / cp n / jr nz`, the
  -- `and m / ret nz` roll after any other battle, the status a slot keeps
  local be = sym(x, "BattleEnd_HandleRoamMons")
  if be then
    local t = code(x, be.bank, be.address, { 0xFA, ANY, ANY, 0xFE, ANY, 0x20 }) and byte(x, be.bank, be.address + 4)
    local r = find(x, be.bank, be.address, 0x50, { 0xCD, ANY, ANY, 0xE6, ANY, 0xC0 })
    if t and r then
      out.battle = { roaming = t, mask = byte(x, be.bank, r + 4) }
      local gs = sym(x, "GetRoamMonStatus")
      if gs then
        local k = find(x, be.bank, be.address, 0x30, { 0xCD, lo(gs.address), hi(gs.address), 0xFA, ANY, ANY, 0xCB })
        if k then out.battle.status = true out.battle.statusClear = math.floor((byte(x, be.bank, k + 7) - 0x80) / 8) end
      end
    end
  end
  -- Polished's slot: personality, form, status beside the DVs
  if sym(x, "wRoamMon1Personality") and sym(x, "wRoamMon1Form") then out.extra = { personality = true, form = true } end
  return out
end

-- ------------------------------------------------------ Prism START clock
local function startBox120(x)
  local sm, wd, pd, ph = sym(x, "StartMenu"), sym(x, "PlaceWeekday"), sym(x, "MainMenu_PrintDate"), sym(x, "PrintHoursMins")
  if not (sm and wd and pd and ph) then return nil end
  local base
  local ctm = sym(x, "ClearTileMapNoDelay") or sym(x, "ClearTileMap") or sym(x, "ClearTilemap")
  if ctm and byte(x, ctm.bank, ctm.address) == 0x21 then base = word(x, ctm.bank, ctm.address + 1) end
  local cb = sym(x, "ClearBox")
  if not (base and cb) then return nil end
  local function tile(v)
    local o = v and v - base
    if not o or o < 0 or o >= 360 then return nil end
    return { o % 20, math.floor(o / 20) }
  end
  -- the farcall pattern this build uses: `rst $08 / db bank / dw address`
  local function farcallTo(s, from, span)
    return find(x, sm.bank, from, span, { 0xCF, s.bank, lo(s.address), hi(s.address) })
  end
  local w = farcallTo(wd, 0x4000, 0x3FF0)
  if not w then return nil end
  local out = {}
  -- `ld de, <tile> / call UpdateTime / call GetWeekday / ld c, a / ld de, <tile>`
  local de = find(x, sm.bank, w - 6, 6, { 0x11, ANY, ANY })
  out.weekday = de and tile(word(x, sm.bank, de + 1))
  -- `ld b, n / ld hl, <tile> / farcall MainMenu_PrintDate`
  local d = farcallTo(pd, w, 24)
  if d and byte(x, sm.bank, d - 3) == 0x21 then
    out.date = tile(word(x, sm.bank, d - 2))
    out.dateYear = byte(x, sm.bank, d - 4) ~= 0 and byte(x, sm.bank, d - 5) == 0x06 or false
  end
  -- `ld bc, <tile> / ldh a, [hHours] / ld d, a / ldh a, [hMinutes] / ld e, a / farcall PrintHoursMins`
  local h = farcallTo(ph, w, 40)
  if h then
    local bc = find(x, sm.bank, h - 9, 6, { 0x01, ANY, ANY })
    out.time = bc and tile(word(x, sm.bank, bc + 1))
    -- the seconds, when the clock option asks for 24 hours: `ld a, [n] /
    -- and m / jr nz` then `ld a, ":" / ld [hl+], a` and two digits
    local s = find(x, sm.bank, h + 4, 12, { 0xFA, ANY, ANY, 0xE6, ANY, 0x20, ANY, 0x3E, ANY, 0x22 })
    if s then out.seconds = { option = word(x, sm.bank, s + 1), mask = byte(x, sm.bank, s + 4), colon = byte(x, sm.bank, s + 8) } end
  end
  -- PrintHoursMins: `ld a, [n] / and m / jr z, .24h` (the same option bit)
  local o = find(x, ph.bank, ph.address, 8, { 0xFA, ANY, ANY, 0xE6, ANY, 0x28 })
  if o then out.twelveHour = { option = word(x, ph.bank, o + 1), mask = byte(x, ph.bank, o + 4) } end
  -- the box cleared under it: `ld hl, <tile> / ld bc, <h w> / call ClearBox`
  for q = w - 0x40, w + 0x80 do
    if code(x, sm.bank, q, { 0x21, ANY, ANY, 0x01, ANY, ANY, 0xCD, lo(cb.address), hi(cb.address) }) then
      local t = tile(word(x, sm.bank, q + 1))
      if t then
        out.clear = { t[1], t[2], byte(x, sm.bank, q + 4), byte(x, sm.bank, q + 5) }
        break
      end
    end
  end
  -- the three-letter names PlaceWeekday / PlaceMonthName copy (`ld hl, n /
  -- add hl, bc x3 / ld bc, 3`)
  local function names3(s, count)
    local k = find(x, s.bank, s.address, 8, { 0x21, ANY, ANY, 0x09, 0x09, 0x09, 0x01, 0x03, 0x00 })
    if not k then return nil end
    local list, from = {}, word(x, s.bank, k + 1)
    local cmap = charmap(x)
    for i = 0, count - 1 do
      local bytes = {}
      for j = 0, 2 do bytes[#bytes + 1] = byte(x, s.bank, from + i * 3 + j) end
      local ok, str = pcall(x.gen2GlyphBytes, x, bytes, cmap)
      list[#list + 1] = ok and type(str) == "string" and str or nil
    end
    return #list == count and list or nil
  end
  out.weekdays = names3(wd, 7)
  local pm = sym(x, "PlaceMonthName")
  out.months = pm and names3(pm, 12) or nil
  -- the AM / PM letters: `ld c, n` twice in PrintHoursMins, and the "M"
  local am = find(x, ph.bank, ph.address, 16, { 0x0E, ANY, 0x7A, 0xFE, ANY, 0x38, ANY, 0xD6, ANY, 0x0E, ANY })
  local mm = find(x, ph.bank, ph.address, 0x60, { 0x36, 0x7F, 0x23, 0x22, 0x3E, ANY, 0x22 })
  if am and mm then
    local cmap = charmap(x)
    local function glyph(v)
      local ok, s = pcall(x.gen2GlyphBytes, x, { v }, cmap)
      return ok and s or nil
    end
    out.am, out.pm = glyph(byte(x, ph.bank, am + 1)), glyph(byte(x, ph.bank, am + 10))
    out.meridiem = glyph(byte(x, ph.bank, mm + 5))
    out.noon = byte(x, ph.bank, am + 4)
  end
  -- the menu's own box: `ld hl, <header> / call LoadMenuHeader` at the top
  -- of StartMenu (flags, y1, x1, y2, x2)
  local lmh = sym(x, "LoadMenuHeader")
  if lmh then
    local k = find(x, sm.bank, sm.address, 0x20, { 0x21, ANY, ANY, 0xCD, lo(lmh.address), hi(lmh.address) })
    if k then
      local hdr = word(x, sm.bank, k + 1)
      local y1, x1, y2, x2 = byte(x, sm.bank, hdr + 1), byte(x, sm.bank, hdr + 2), byte(x, sm.bank, hdr + 3), byte(x, sm.bank, hdr + 4)
      if x1 and x2 and x2 > x1 and x2 < 20 then out.menu = { x1, y1, x2, y2 } end
    end
  end
  if out.weekday and out.date and out.time and out.clear and out.weekdays and out.months then return out end
  return nil
end

function M.register(T)
  T.readers.catch120 = catch120
  T.readers.flee120 = flee120
  T.readers.roam120 = roam120
  T.readers.startBox120 = startBox120
end

-- exposed for the scan tools
M._catch120, M._flee120, M._roam120, M._startBox120 = catch120, flee120, roam120, startBox120

return M
