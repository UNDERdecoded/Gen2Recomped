-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 123, read off the player's ROM for field.gen2RomTables
-- (registered into src/import/Gen2RomTables.lua's `readers`).  Each reader
-- checks the routine's instruction shape first; a cartridge laid out another
-- way contributes nothing and the runtime keeps its previous path.
--
--   train123   the Magnet Train ride's picture: MagnetTrain (Polished:
--              Special_MagnetTrain, Prism: MagnetTrainAnimation) -- where
--              the direction comes from, the two `ld a, dir / ld bc / ld de`
--              start sets, DrawMagnetTrain's alternating row pairs and its
--              train lines, SetMagnetTrainPals' attribute fills, the LY
--              override bands, the jumptable's waits and steps, the player
--              sprite's height, the music and the arrival sound, and the
--              environment FirstRunThrough loads the colours for (with that
--              environment's palettes, as the tileset import reads them)
--   items123   _DoItemEffect's jump table: which items run the HP restore,
--              the bitter herbs (and the happiness reason each raises), and
--              GetHealingItemAmount's amounts (GSC's word table, Prism's
--              byte table with its max-HP shifts, Polished's item param)
--   money123   MaxMoney, Mom's digit box (DigitQuantities' row count) and
--              Prism's Spurge Bank ceiling (its `ld a, n / sub|sbc [hl]`)
-- Nothing here holds cartridge data.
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
local function symAny(x, names)
  for _, n in ipairs(names) do
    local s = sym(x, n)
    if s then return s, n end
  end
  return nil
end
local ANY = false
local function code(x, bank, a, want)
  for i, v in ipairs(want) do
    if v ~= false and byte(x, bank, a + i - 1) ~= v then return false end
  end
  return true
end
local function find(x, bank, from, span, want)
  for i = 0, span - 1 do
    if code(x, bank, from + i, want) then return from + i end
  end
  return nil
end
local function findAll(x, bank, from, span, want)
  local out = {}
  for i = 0, span - 1 do
    if code(x, bank, from + i, want) then out[#out + 1] = from + i end
  end
  return out
end
local function lo(v) return v % 256 end
local function hi(v) return math.floor(v / 256) % 256 end

-- ------------------------------------------------------------ the train
local function trainStarts(x, s)
  -- `ld a, dir / ld bc, hold:init / ld de, playerX:final`, forward then back
  local sets = findAll(x, s.bank, s.address, 0x30, { 0x3E, ANY, 0x01, ANY, ANY, 0x11, ANY, ANY })
  if #sets < 2 then return nil end
  local function at(k)
    return {
      dir = byte(x, s.bank, k + 1),
      init = byte(x, s.bank, k + 3), hold = byte(x, s.bank, k + 4),
      final = byte(x, s.bank, k + 6), playerX = byte(x, s.bank, k + 7),
    }
  end
  -- the stores: h -> direction, c -> init, b -> hold, e -> final, d -> x
  local st = find(x, s.bank, sets[2], 0x30, { 0x79, 0xEA, ANY, ANY, 0x78, 0xEA,
    ANY, ANY, 0x7B, 0xEA, ANY, ANY, 0x7A, 0xEA })
  if not st then return nil end
  return at(sets[1]), at(sets[2])
end

local function trainDirection(x, s)
  local op = byte(x, s.bank, s.address)
  local addr
  if op == 0xFA then addr = word(x, s.bank, s.address + 1)
  elseif op == 0xF0 then addr = 0xFF00 + (byte(x, s.bank, s.address + 1) or 0) end
  if not addr then return nil end
  for _, n in ipairs({ "wScriptVar", "hScriptVar" }) do
    local v = sym(x, n)
    if v and v.address == addr then return { script = true } end
  end
  return { wram = addr }
end

local function trainDraw(x)
  local d = sym(x, "DrawMagnetTrain")
  local g = symAny(x, { "GetMagnetTrainBGTiles", "DrawMagnetTrain.GetBGTiles" })
  if not (d and g) then return nil end
  local k = find(x, g.bank, g.address, 0x10, { 0x21, ANY, ANY, 0x19, 0x19 })
  if not k then return nil end
  local pairsAt = word(x, g.bank, k + 1)
  local loop = find(x, d.bank, d.address, 0x20, { 0x3C, 0xFE, ANY, 0x38 })
  local widthAt = find(x, d.bank, d.address, 0x10, { 0x06, ANY })
  if not (loop and widthAt) then return nil end
  local rows = byte(x, d.bank, loop + 2)
  local half = byte(x, d.bank, widthAt + 1)
  if not (rows and rows <= 32 and half and half <= 16) then return nil end
  local out = { rows = rows, width = half * 2, pairs = {}, lines = {} }
  for r = 0, rows - 1 do
    out.pairs[r + 1] = { byte(x, g.bank, pairsAt + r * 2), byte(x, g.bank, pairsAt + r * 2 + 1) }
  end
  -- `ld hl, bgcoord / ld de, tiles / ld c, n`, then the copy
  for _, p in ipairs(findAll(x, d.bank, loop, 0x60, { 0x21, ANY, ANY, 0x11, ANY, ANY, 0x0E, ANY })) do
    local dest, src, n = word(x, d.bank, p + 1), word(x, d.bank, p + 4), byte(x, d.bank, p + 7)
    if dest >= 0x9800 and dest < 0x9C00 and n and n <= 32 then
      local off = dest - 0x9800
      local tiles = {}
      for i = 0, n - 1 do tiles[i + 1] = byte(x, d.bank, src + i) end
      out.lines[#out.lines + 1] = { row = math.floor(off / 32), col = off % 32, tiles = tiles }
    end
  end
  if #out.lines == 0 then return nil end
  return out
end

local function trainPals(x)
  local s = sym(x, "SetMagnetTrainPals")
  if not s then return nil end
  local out = {}
  local p = s.address
  local stop = s.address + 0x40
  while p < stop do
    if code(x, s.bank, p, { 0x21, ANY, ANY, 0x01, ANY, ANY }) then
      local dest, n = word(x, s.bank, p + 1), word(x, s.bank, p + 4)
      local op = byte(x, s.bank, p + 6)
      local pal
      if op == 0x3E then pal = byte(x, s.bank, p + 7) elseif op == 0xAF then pal = 0 end
      if pal and dest >= 0x9800 and dest < 0x9C00 then
        out[#out + 1] = { from = dest - 0x9800, count = n, pal = pal }
      end
      p = p + 6
    else
      p = p + 1
    end
  end
  return #out > 0 and out or nil
end

local function trainBands(x)
  local s = sym(x, "MagnetTrain_UpdateLYOverrides")
  if not s then return nil end
  -- the advance: `ld hl, offset / ld a, [hl] / add a, d (x n) / ld [hl], a`
  local adv = find(x, s.bank, s.address, 0x40, { 0x21, ANY, ANY, 0x7E, 0x82 })
  if not adv then return nil end
  local offsetVar = word(x, s.bank, adv + 1)
  local step = 0
  while byte(x, s.bank, adv + 4 + step) == 0x82 do step = step + 1 end
  local bands = {}
  for _, p in ipairs(findAll(x, s.bank, s.address, adv - s.address, { 0x0E, ANY, 0xFA, ANY, ANY })) do
    local var = word(x, s.bank, p + 3)
    bands[#bands + 1] = {
      lines = byte(x, s.bank, p + 1),
      src = var == offsetVar and "offset" or "position",
      double = byte(x, s.bank, p + 5) == 0x87 or nil,
    }
  end
  if #bands == 0 then return nil end
  return bands, step
end

local function trainScene(x)
  local j = sym(x, "MagnetTrain_Jumptable")
  if not j then return nil end
  local span = 0xA0
  local out = {}
  -- WaitScene's counter, and every `ld a, n / ld [counter], a`
  local w = find(x, j.bank, j.address, span, { 0x21, ANY, ANY, 0x7E, 0xA7, 0x28 })
  if not w then return nil end
  local counter = word(x, j.bank, w + 1)
  local ws = findAll(x, j.bank, j.address, span, { 0x3E, ANY, 0xEA, lo(counter), hi(counter) })
  if #ws == 0 then return nil end
  out.wait = byte(x, j.bank, ws[1] + 1)
  -- the two moves: `cp [hl] / jr z` against hold, then final; the step is
  -- one `add a, e` (one) or `add a, d / add a, d` (two)
  local moves = findAll(x, j.bank, j.address, span, { 0x21, ANY, ANY, 0xFA, ANY, ANY, 0xBE, 0x28 })
  if #moves < 2 then return nil end
  out.steps = {}
  for i = 1, 2 do
    local p = moves[i]
    local one = find(x, j.bank, p, 0x14, { 0x3C, 0x83, 0xEA })
    local two = find(x, j.bank, p, 0x14, { 0x82, 0x82, 0xEA })
    out.steps[i] = (one and (not two or one < two)) and 1 or (two and 2) or nil
    if not out.steps[i] then return nil end
  end
  -- the sprite: `ld d, y / ld a, [x] / ld e, a`
  local sp = find(x, j.bank, j.address, span, { 0x16, ANY, 0xFA, ANY, ANY, 0x5F })
  if sp then out.spriteY = byte(x, j.bank, sp + 1) end
  local sfx = sym(x, "PlaySFX")
  if sfx then
    local k = find(x, j.bank, j.address, span + 0x20, { 0x11, ANY, ANY, ANY, lo(sfx.address), hi(sfx.address) })
    if k and (byte(x, j.bank, k + 3) == 0xCD or byte(x, j.bank, k + 3) == 0xC3) then
      out.arrivedSfx = word(x, j.bank, k + 1)
    end
  end
  return out
end

local function trainMusic(x)
  local s = symAny(x, { "MagnetTrain_LoadGFX_PlayMusic", "MagntTrain_LoadGFX_PlayMusic" })
  local pm = sym(x, "PlayMusic2")
  if not (s and pm) then return nil end
  for i = 0, 0xA0 do
    local a = s.address + i
    local op = byte(x, s.bank, a)
    if op == 0x11 and (byte(x, s.bank, a + 3) == 0xCD or byte(x, s.bank, a + 3) == 0xC3)
       and word(x, s.bank, a + 4) == pm.address then
      return word(x, s.bank, a + 1)
    end
    if op == 0x1E and (byte(x, s.bank, a + 2) == 0xCD or byte(x, s.bank, a + 2) == 0xC3)
       and word(x, s.bank, a + 3) == pm.address then
      return byte(x, s.bank, a + 1)
    end
  end
  return nil
end

-- FirstRunThrough: `and 3 / ld [tod], a / ld a, env / ld [wEnvironment], a`
-- (Gold / Silver do it in MagnetTrain_LoadGFX_PlayMusic)
local function trainEnvironment(x)
  for _, label in ipairs({ "MagnetTrain_Jumptable_FirstRunThrough", "MagnetTrain_LoadGFX_PlayMusic",
      "MagntTrain_LoadGFX_PlayMusic" }) do
    local s = sym(x, label)
    local k = s and find(x, s.bank, s.address, 0x80, { 0xE6, 0x03, 0xEA, ANY, ANY, 0x3E, ANY, 0xEA })
    if k then return byte(x, s.bank, k + 6) end
  end
  return nil
end

local function train123(x)
  local s = symAny(x, { "MagnetTrain", "Special_MagnetTrain", "MagnetTrainAnimation" })
  if not s then return nil end
  local fwd, back = trainStarts(x, s)
  local dir = trainDirection(x, s)
  local draw = trainDraw(x)
  local pals = trainPals(x)
  local bands, advance = trainBands(x)
  local scene = trainScene(x)
  if not (fwd and dir and draw and pals and bands and scene) then return nil end
  local out = {
    forward = fwd, backward = back, direction = dir,
    rows = draw.rows, width = draw.width, pairs = draw.pairs, lines = draw.lines,
    attrs = pals, bands = bands, advance = advance,
    wait = scene.wait, steps = scene.steps, spriteY = scene.spriteY,
    arrivedSfx = scene.arrivedSfx, music = trainMusic(x),
  }
  local env = trainEnvironment(x)
  if env and x.gen2EnvPalettes then
    local ok, all = pcall(x.gen2EnvPalettes, x)
    local rows = ok and type(all) == "table" and all[env] or nil
    if rows then
      out.environment = env
      out.palettes = { MORN = rows.MORN, DAY = rows.DAY, NITE = rows.NITE, DARK = rows.DARK }
    end
  end
  return out
end

-- --------------------------------------------------------------- items
local KINDS = {
  RestoreHPEffect = { kind = "hp" }, RecoverHPItem = { kind = "hp" },
  EnergypowderEffect = { kind = "herbHP", reason = "ENERGYPOWDER" },
  EnergyPowder = { kind = "herbHP", reason = "ENERGYPOWDER" },
  EnergyRootEffect = { kind = "herbHP", reason = "ENERGYROOT" },
  EnergyRoot = { kind = "herbHP", reason = "ENERGYROOT" },
  HerbelMedicine_HealHP = { kind = "herbHP", reason = "ENERGYROOT" },
  HealPowderEffect = { kind = "herbStatus", reason = "BITTERPOWDER" },
  HealPowder = { kind = "herbStatus", reason = "BITTERPOWDER" },
  RevivalHerbEffect = { kind = "herbRevive", reason = "REVIVALHERB" },
  RevivalHerb = { kind = "herbRevive", reason = "REVIVALHERB" },
}

local function effectTable(x)
  local s = sym(x, "_DoItemEffect")
  if not s then return nil end
  -- `dec a / ld hl, table / rst $28`
  local k = find(x, s.bank, s.address, 0x20, { 0x3D, 0x21, ANY, ANY, 0xEF })
  if k then return s.bank, word(x, s.bank, k + 2), 1 end
  -- Prism: `dec a / rst $28` with the table inline
  k = find(x, s.bank, s.address, 0x20, { 0xFA, ANY, ANY, 0x3D, 0xEF })
  if k then return s.bank, k + 5, 1 end
  -- Polished: `call StackJumpTable`, the table after it, indexed from 0
  local sj = sym(x, "StackJumpTable")
  if sj then
    k = find(x, s.bank, s.address, 0x20, { 0xCD, lo(sj.address), hi(sj.address) })
    if k then return s.bank, k + 3, 0 end
  end
  return nil
end

local function healAmounts(x)
  local g = sym(x, "GetHealingItemAmount")
  if not g then return nil end
  -- GSC: `ld hl, table / ld d, a / .next ld a, [hl+] / cp -1`: item, dw amount
  local k = find(x, g.bank, g.address, 0x10, { 0x21, ANY, ANY, 0x57, 0x2A, 0xFE, 0xFF })
  if k then
    local t, out = word(x, g.bank, k + 1), {}
    for i = 0, 63 do
      local item = byte(x, g.bank, t + i * 3)
      if item == nil or item == 0xFF then break end
      out[item] = word(x, g.bank, t + i * 3 + 1)
    end
    return { mode = "table", amounts = out }
  end
  -- Prism: `ld hl, table / ld d, a / inc hl / ld a, [hl+] / cp d`: item, db
  -- amount (an amount under the `cp n` is a max-HP shift, 0 = all of it)
  k = find(x, g.bank, g.address, 0x10, { 0x21, ANY, ANY, 0x57, 0x23, 0x2A, 0xBA })
  if k then
    local t, out = word(x, g.bank, k + 1) + 1, {}
    for i = 0, 63 do
      local item = byte(x, g.bank, t + i * 2)
      if item == nil or item == 0xFF then break end
      out[item] = byte(x, g.bank, t + i * 2 + 1)
    end
    local c = find(x, g.bank, g.address, 0x30, { 0x7B, 0xFE, ANY, 0x30 })
    return { mode = "table", amounts = out, shiftBelow = c and byte(x, g.bank, c + 2) or nil }
  end
  -- Polished: the item's own param (CheckItemParam), $FF for `ld de, n`
  local cp = sym(x, "CheckItemParam")
  if cp then
    k = find(x, g.bank, g.address, 0x20, { 0xCD, lo(cp.address), hi(cp.address) })
    local full = find(x, g.bank, g.address, 0x20, { 0xFE, 0xFF, 0xC0, 0x11 })
    if k then
      local out = { mode = "param", full = full and word(x, g.bank, full + 4) or nil, special = {} }
      -- `cp item / jr z, .label` before it: the berries that heal a share
      local sit, fig = sym(x, "GetHealingItemAmount.sitrus_berry"), sym(x, "GetHealingItemAmount.figy_berry")
      for _, p in ipairs(findAll(x, g.bank, g.address, k - g.address, { 0xFE, ANY, 0x28, ANY })) do
        local rel = byte(x, g.bank, p + 3)
        local target = p + 4 + (rel >= 128 and rel - 256 or rel)
        if sit and target == sit.address then out.special[byte(x, g.bank, p + 1)] = { divide = 4 } end
        if fig and target == fig.address then out.special[byte(x, g.bank, p + 1)] = { divide = 3 } end
      end
      return out
    end
  end
  return nil
end

-- a text PrintText is handed, decoded the way the extractor decodes this
-- cartridge's texts
local function textAt(x, bank, a)
  if x._g2p123Charmap == nil then
    local ok, c = pcall(x.readSourceTable, x, "charmap")
    x._g2p123Charmap = ok and c or false
  end
  local cm = x._g2p123Charmap or nil
  local ok, s
  if x.version == "prism" and x.gen2PrismDecodeTextAt then
    ok, s = pcall(x.gen2PrismDecodeTextAt, x, bank, a, cm)
  elseif x.decodeGen2TextAt then
    ok, s = pcall(x.decodeGen2TextAt, x, bank, a, cm, true)
  end
  if ok and type(s) == "string" and s ~= "" then return s end
  return nil
end

-- LooksBitterMessage: `ld hl, text / jp PrintText`
local function bitterText(x)
  local s = sym(x, "LooksBitterMessage")
  if not (s and byte(x, s.bank, s.address) == 0x21) then return nil end
  return textAt(x, s.bank, word(x, s.bank, s.address + 1))
end

local function items123(x)
  local bank, t, base = effectTable(x)
  if not t then return nil end
  local targets = {}
  for label, info in pairs(KINDS) do
    local s = sym(x, label)
    if s and s.bank == bank then targets[s.address] = { label = label, info = info } end
  end
  local effects = {}
  for item = 1, 255 do
    local p = word(x, bank, t + (item - base) * 2)
    if p == nil or p < 0x4000 or p >= 0x8000 then break end
    local hit = targets[p]
    if hit then
      local e = { kind = hit.info.kind, reason = hit.info.reason }
      effects[item] = e
    end
  end
  -- Prism's shared herb: `ld a, [wCurItem] / cp item / ld c, a / jr z / ld
  -- c, b` -- the compared item raises the first reason
  local hm = sym(x, "HerbelMedicine_HealHP")
  if hm then
    local k = find(x, hm.bank, hm.address, 0x20, { 0xFE, ANY, 0x0E, ANY, 0x28, 0x02, 0x0E })
    if k then
      local first = byte(x, hm.bank, k + 1)
      if effects[first] and effects[first].kind == "herbHP" then effects[first].reason = "ENERGYPOWDER" end
    end
  end
  if not next(effects) then return nil end
  return { effects = effects, heal = healAmounts(x), bitterText = bitterText(x) }
end

-- --------------------------------------------------------------- money
local function money123(x)
  local m = sym(x, "MaxMoney")
  if not m then return nil end
  local a, b, c = byte(x, m.bank, m.address), byte(x, m.bank, m.address + 1), byte(x, m.bank, m.address + 2)
  if not (a and b and c) then return nil end
  local out = { max = a * 65536 + b * 256 + c }
  local d = sym(x, "Mom_WithdrawDepositMenuJoypad.DigitQuantities")
  if d then
    for i = 0, 9 do
      local v = (byte(x, d.bank, d.address + i * 3) or 0) * 65536 + (byte(x, d.bank, d.address + i * 3 + 1) or 0) * 256
        + (byte(x, d.bank, d.address + i * 3 + 2) or 0)
      if v == 1 then out.momDigits = i + 1 break end
    end
  end
  -- Prism's ATM: `ld a, n0 / sub [hl] ... ld a, n1 / sbc [hl] ... ld a, n2 / sbc [hl]`
  local s = sym(x, "SpurgeBank_Compare999999MinusHLAndBC")
  if s then
    local k0 = find(x, s.bank, s.address, 0x10, { 0x3E, ANY, 0x96 })
    local k1 = k0 and find(x, s.bank, k0, 0x10, { 0x3E, ANY, 0x9E })
    local k2 = k1 and find(x, s.bank, k1 + 3, 0x10, { 0x3E, ANY, 0x9E })
    if k2 then
      local cap = byte(x, s.bank, k2 + 1) * 65536 + byte(x, s.bank, k1 + 1) * 256 + byte(x, s.bank, k0 + 1)
      out.bank = { max = cap, digits = #tostring(cap) }
    end
  end
  return out
end

-- ------------------------------------------------------------ readvar
-- _GetVarAction's table, row by row, named off the cartridge's own symbols
-- (a function row by its label, a memory row by the label at its address),
-- and each name given the port's readvar number for that same value.  The
-- names are the engine's labels, the numbers the port's own readvar cases
-- (src/script/Gen2Commands.lua g2_readvar) -- not cartridge data.
local PORT_VAR = {
  wStringBuffer2 = 0, wPartyCount = 1, BattleResult = 2, wBattleType = 3, wTimeOfDay = 4,
  CountCaughtMons = 5, CountSeenMons = 6, CountBadges = 7, wPlayerState = 8, PlayerFacing = 9,
  hHours = 10, DayOfWeek = 11, wMapGroup = 12, wMapNumber = 13, UnownCaught = 14, wEnvironment = 15,
  BoxFreeSpace = 16, wBugContestMinsRemaining = 17, wXCoord = 18, wYCoord = 19,
  wSpecialPhoneCallID = 20, wNrOfBeatenBattleTowerTrainers = 21, wKurtApricornQuantity = 22,
  wCurCaller = 23, wBlueCardBalance = 24, wBuenasPassword = 25, wKenjiBreakTimer = 26,
}
local function reverseNames(x)
  if x._g2p123Names then return x._g2p123Names end
  local out = {}
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" then
      local b, a = tonumber(loc[1]), tonumber(loc[2])
      if b and a then
        local short = name:match("%.([%w_]+)$") or name
        short = short:gsub("^Var_", "")
        if PORT_VAR[short] then out[a] = out[a] or short end
      end
    end
  end
  x._g2p123Names = out
  return out
end

local function var123(x)
  local g = sym(x, "_GetVarAction")
  if not g then return nil end
  local k3 = find(x, g.bank, g.address, 0x20, { 0x21, ANY, ANY, 0x09, 0x09, 0x09 })
  local k2 = not k3 and find(x, g.bank, g.address, 0x20, { 0x21, ANY, ANY, 0x09, 0x09, 0x2A })
  local k = k3 or k2
  if not k then
    -- Crystal: `ld hl, .VarActionTable` sits after a `call`; the table label
    local t = sym(x, "_GetVarAction.VarActionTable")
    if not t then return nil end
    k, k3 = nil, true
    g = { bank = t.bank, address = t.address, table = t.address }
  end
  local tableAt = g.table or word(x, g.bank, k + 1)
  local width = k3 and 3 or 2
  -- how many rows: the `cp n` bound, or up to the routine (Polished's table
  -- sits right before it), or to the NULL row
  local count = 40
  local cp = find(x, g.bank, sym(x, "_GetVarAction").address, 0x08, { 0xFE, ANY, 0x38 })
  if cp then count = byte(x, g.bank, cp + 1) end
  local ga = sym(x, "_GetVarAction").address
  if width == 2 and tableAt < ga then count = math.min(count, math.floor((ga - tableAt) / 2)) end
  local names = reverseNames(x)
  local map, rows = {}, 0
  for i = 0, count - 1 do
    local w = word(x, g.bank, tableAt + i * width)
    if w == nil or w == 0 then break end
    rows = rows + 1
    local addr
    if width == 3 then
      addr = w
    else
      local hiB = math.floor(w / 256)
      if hiB < 0x80 then addr = w
      elseif hiB % 0x80 >= 0x40 then addr = w
      else addr = w + 0x4000 end
    end
    local name = names[addr]
    if name and PORT_VAR[name] then map[i] = PORT_VAR[name] end
  end
  if rows == 0 or not next(map) then return nil end
  return { map = map, rows = rows }
end

function M.register(T)
  T.readers.var123 = var123
  T.readers.train123 = train123
  T.readers.items123 = items123
  T.readers.money123 = money123
end

M._train123, M._items123, M._money123, M._var123 = train123, items123, money123, var123

return M
