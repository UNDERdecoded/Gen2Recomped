-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 133: PRISM'S ABILITIES, PRISM'S TRAINER NOTES PAGE, POLISHED'S
-- ABILITY BANNER -- read off the player's ROM.
--
--   prismAbilities133 (Prism)
--     names      AbilityNames: GetName list 3, `db length, chars` rows (the
--                length counts its own byte)
--     species    GetMonAbilities' `ld hl, table / ld bc, stride` rows,
--                indexed by species: the two base abilities
--     calc       CalcMonAbility: `ld b, n / call CountSetBits / rra / jr nc`
--                -- the parity of the set DV bits picks the slot (odd = 2)
--     trainer    CalcTrainerMonAbility and StableRandom kept as code
--                (src/core/Sm83Lite133.lua runs them), with the WRAM bytes
--                they read named off the symbol file
--     contact    ContactAbilityEffect: the (ability, handler) rows, the
--                `call BattleRandomPercentage / cp k` odds, the ability that
--                skips the roll, Effect Spore's `cp n / jp c` cut points
--     immune     GetAbilityDamageModifier's (ability, type, modifier) rows
--                and the sound check's ability / move / type
--     entrance   CheckAbilityOnMonEntrance's (ability, handler) rows, both
--                lists, and the weather handlers' `ld b, weather / ld hl,
--                text`; ApplyWeather's turn counts and rock items
--     endTurn    EndTurn_Abilities' (ability, far handler) rows
--     pinch      InAPinchBoost's (ability, type) rows and the HP fraction
--     texts      the ability lines StdBattleTextBox prints
--   prismNotes133 (Prism)  the stats screen's fourth page (TrainerNotes_):
--     the page count, the square / arrow cells, the page palettes, every
--     string's cell, the "unknown" lines and the characteristic table.
--   polishedBanner133 (Polished)  PerformAbilityGFX: the 11 x 2 overlay's
--     cells per side, the slide length, the "'s" glyph, AbilityVWF's centring
--     numbers, the VWF widths and glyphs, the text palette's colours.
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

-- every label (locals too) at (bank, address)
local function labelsAt(x)
  if x._labels133 then return x._labels133 end
  local t = {}
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" then
      local b, a = tonumber(loc[1]), tonumber(loc[2])
      if b and a then
        if a < 0x4000 then b = 0 end
        local k = b * 65536 + a
        t[k] = t[k] or {}
        t[k][#t[k] + 1] = name
      end
    end
  end
  x._labels133 = t
  return t
end

local function labelOf(x, bank, a, pat)
  if a < 0x4000 then bank = 0 end
  local list = labelsAt(x)[bank * 65536 + a]
  if not list then return nil end
  table.sort(list)
  for _, n in ipairs(list) do if not pat or n:find(pat) then return n end end
  return nil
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

local function decode(x, bank, a, cap, through)
  local out = {}
  for _ = 1, cap or 40 do
    local op = byte(x, bank, a)
    if not op then break end
    local n = len(x, op)
    local o = { op = op, pc = a, b1 = byte(x, bank, a + 1), b2 = byte(x, bank, a + 2),
      w = n == 3 and word(x, bank, a + 1) or nil, n = n }
    -- Prism's rst $08: db bank (bit 7 = jump), dw address
    if n == 4 and op == 0xCF then o.farBank, o.farAddr = o.b1, word(x, bank, a + 2) end
    if n == 4 and op == 0xD7 then o.farAddr, o.farBank = word(x, bank, a + 1), byte(x, bank, a + 3) end
    out[#out + 1] = o
    a = a + n
    if not through and (op == 0xC9 or op == 0xC3 or op == 0x18) then break end
  end
  return out
end

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

local function prismText(x, bank, addr)
  if not (bank and addr) then return nil end
  local ok, v = pcall(x.gen2PrismDecodeTextAt, x, bank, addr, charmap(x))
  if ok and type(v) == "string" then
    v = v:gsub("%s+$", "")
    if v ~= "" then return v end
  end
  return nil
end

local function battleText(x, addr)
  local bt = sym(x, "BattleText")
  if not bt then return nil end
  return prismText(x, bt.bank, addr)
end

local function glyph(x, cm, c)
  local ok, g = pcall(x.textGlyph, x, cm, c)
  return ok and g or nil
end

-- an "@"-ended PlaceString string (Prism: plain charmap)
local function plainString(x, bank, a, cap)
  local cm = charmap(x)
  local out = {}
  for i = 0, (cap or 24) - 1 do
    local c = byte(x, bank, a + i)
    if not c or c == 0x50 then break end
    out[#out + 1] = glyph(x, cm, c) or "?"
  end
  return table.concat(out)
end

-- (x, y) of a wTileMap address
local function tileMapBase(x, mapName)
  local tm = sym(x, mapName or "wTileMap", "wTilemap")
  if tm then return tm.address end
  -- ClearTileMapNoDelay: `ld hl, wTileMap / ld bc, SCREEN_WIDTH * SCREEN_HEIGHT`
  local c = sym(x, "ClearTileMapNoDelay", "ClearTilemapNoDelay")
  if not c then return nil end
  local d = decode(x, c.bank, c.address, 6, true)
  for i, o in ipairs(d) do
    if o.op == 0x21 then
      for k = 1, 2 do
        if d[i + k] and d[i + k].op == 0x01 and d[i + k].w == 360 then return o.w end
      end
    end
  end
  return nil
end

local function cell(x, addr, mapName)
  local base = tileMapBase(x, mapName)
  if not (base and addr) then return nil end
  local off = addr - base
  if off < 0 or off >= 360 then return nil end
  return { x = off % 20, y = math.floor(off / 20) }
end

-- ------------------------------------------------------- prismAbilities133
local function names(x)
  local n = sym(x, "AbilityNames")
  if not n then return nil end
  local cm = charmap(x)
  local out, p = {}, n.address
  for i = 1, 255 do
    local l = byte(x, n.bank, p)
    if not l or l < 2 or l > 20 then break end
    local s = {}
    for j = 1, l - 1 do s[#s + 1] = glyph(x, cm, byte(x, n.bank, p + j)) or "?" end
    out[i] = table.concat(s)
    p = p + l
  end
  return #out > 0 and out or nil
end

-- GetMonAbilities: `ld hl, table / ld bc, stride / ld a, [wCurSpecies] /
-- rst AddNTimes / ld a, [hl+] / ... / ld a, [hl]`
local function abilityTable(x)
  local g = sym(x, "GetMonAbilities")
  if not g then return nil end
  local ins = decode(x, g.bank, g.address, 12)
  local base, stride
  for _, o in ipairs(ins) do
    if o.op == 0x21 and not base then base = o.w end
    if o.op == 0x01 and not stride then stride = o.w end
  end
  if not (base and stride and stride > 1) then return nil end
  return { bank = g.bank, base = base, stride = stride }
end

local function species(x, t)
  local out = {}
  for s = 1, 254 do
    local a = t.base + t.stride * s
    if a + 1 >= 0x8000 then break end
    local a1, a2 = byte(x, t.bank, a), byte(x, t.bank, a + 1)
    if a1 == nil then break end
    out[s] = { a1, a2 }
  end
  return out
end

-- CalcMonAbility: `ld b, n / call CountSetBits` then CalcMonAbility_Done's
-- `rra / ld hl, wBaseAbility1 / jr nc / inc hl`
local function calc(x)
  local c, csb, done = sym(x, "CalcMonAbility"), sym(x, "CountSetBits"), sym(x, "CalcMonAbility_Done")
  if not (c and csb and done) then return nil end
  local ins = decode(x, c.bank, c.address, 10, true)
  local bytes
  for i, o in ipairs(ins) do
    if o.op == 0x06 and ins[i + 1] and ins[i + 1].op == 0xCD and ins[i + 1].w == csb.address then bytes = o.b1 end
  end
  local d = decode(x, done.bank, done.address, 4, true)
  local oddSecond = d[1] and d[1].op == 0x1F and d[2] and d[2].op == 0x21 and d[3] and d[3].op == 0x30 or false
  if not bytes then return nil end
  return { dvBytes = bytes, oddSecond = oddSecond }
end

-- the code a trainer mon's ability runs through: CalcTrainerMonAbility and
-- everything it reaches (calls, jumps, rst vectors, Prism's far calls).  Each
-- routine's instructions are kept; runs a few bytes apart are merged, so a
-- table sitting between two routines comes along
local function reachCode(x, entries)
  local ranges, seen, queue = {}, {}, {}
  for _, e in ipairs(entries) do queue[#queue + 1] = e end
  local function add(b, a)
    if not a or a >= 0x8000 then return end
    if a < 0x4000 then b = 0 end
    local k = b * 65536 + a
    if not seen[k] then seen[k] = true queue[#queue + 1] = { b, a } end
  end
  local guard = 0
  while #queue > 0 and guard < 4000 do
    guard = guard + 1
    local e = table.remove(queue, 1)
    local b, a = e[1], e[2]
    for _ = 1, 400 do
      local op = byte(x, b, a)
      if not op then break end
      local n = len(x, op)
      local bb = a < 0x4000 and 0 or b
      ranges[bb] = ranges[bb] or {}
      table.insert(ranges[bb], { a, a + n - 1 })
      if op == 0xCD or op == 0xC3 or op == 0xC4 or op == 0xCC or op == 0xD4 or op == 0xDC
         or op == 0xC2 or op == 0xCA or op == 0xD2 or op == 0xDA then
        add(b, word(x, b, a + 1))
      elseif op == 0x18 or op == 0x20 or op == 0x28 or op == 0x30 or op == 0x38 then
        local d = byte(x, b, a + 1)
        add(b, a + 2 + (d > 127 and d - 256 or d))
      elseif op == 0xCF and x.version == "prism" then
        add(byte(x, b, a + 1) % 128, word(x, b, a + 2))
      elseif op >= 0xC7 and op % 8 == 7 and op ~= 0xFF then
        add(0, op - 0xC7)
      end
      a = a + n
      if op == 0xC9 or op == 0xC3 or op == 0x18 or op == 0xE9 or op == 0xD9 then break end
      if op == 0xCF and x.version == "prism" and byte(x, b, a - 3) >= 0x80 then break end
    end
  end
  local out = {}
  for b, list in pairs(ranges) do
    table.sort(list, function(p, q) return p[1] < q[1] end)
    local merged = {}
    for _, r in ipairs(list) do
      local last = merged[#merged]
      if last and r[1] <= last[2] + 64 then last[2] = math.max(last[2], r[2])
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

-- CalcEnemyAbility: `ld a, [wEnemyMonSpecies] / ld [wCurSpecies], a / ld hl,
-- wEnemyMonDVs / ld a, [wBattleMode] / cp n / jr z, .calctrainer`; then
-- CalcTrainerMonAbility's own reads, in the order its code makes them (the
-- symbol file names no WRAM): first move, current OT mon, OT party count,
-- trainer class, trainer id, level, species -- each checked against the
-- enemy mon's own layout where it can be
local TRAINER_ROLES = { "firstMove", "curOTMon", "otPartyCount", "trainerClass", "trainerId", "level", "species" }
local function trainer(x, tbl)
  local t, ce = sym(x, "CalcTrainerMonAbility"), sym(x, "CalcEnemyAbility")
  if not (t and ce and tbl) then return nil end
  local w = {}
  local ceIns = decode(x, ce.bank, ce.address, 16, true)
  local farcall = false
  for i, o in ipairs(ceIns) do
    if o.op == 0xFA and not w.enemySpecies then w.enemySpecies = o.w end
    if o.op == 0xEA and not w.curSpecies then w.curSpecies = o.w end
    if o.op == 0x21 and not w.dvs then w.dvs = o.w end
    if o.op == 0xFA and w.dvs and not w.battleMode and o.w ~= w.enemySpecies then
      w.battleMode = o.w
      if ceIns[i + 1] and ceIns[i + 1].op == 0xFE then w.trainerMode = ceIns[i + 1].b1 end
    end
    if o.op == 0xCF and o.farAddr == t.address and o.farBank == t.bank then farcall = true end
  end
  local reads = {}
  for _, o in ipairs(decode(x, t.bank, t.address, 40, true)) do
    if o.op == 0xFA then reads[#reads + 1] = o.w end
    if o.op == 0x18 then break end
  end
  if #reads ~= #TRAINER_ROLES or not (w.curSpecies and w.dvs and w.enemySpecies) then return nil end
  for i, role in ipairs(TRAINER_ROLES) do w[role] = reads[i] end
  -- the enemy mon's own struct: species +0, moves +2, DVs +6
  if w.species ~= w.enemySpecies or w.firstMove ~= w.enemySpecies + 2 or w.dvs ~= w.enemySpecies + 6 then return nil end
  local code = reachCode(x, { { t.bank, t.address } })
  return { bank = t.bank, entry = t.address, wram = w, code = code, prismFarcall = farcall }
end

-- ContactAbilityEffect
local KIND_BY_LABEL = {
  BattleCommand_ParalyzeTarget_IgnoreSub = "PAR", BattleCommand_BurnTarget_IgnoreSub = "BRN",
  BattleCommand_PoisonTarget_IgnoreSub = "PSN", BattleCommand_SleepTarget_IgnoreSub = "SLP",
  BattleCommand_Attract = "infatuate", ["ContactAbilityEffect.EffectSpore"] = "spore",
  ["ContactAbilityEffect.Aftermath"] = "aftermath",
}
local function contact(x)
  local c = sym(x, "ContactAbilityEffect")
  local brp, iia = sym(x, "BattleRandomPercentage"), sym(x, "IsInArray")
  if not (c and brp and iia) then return nil end
  local ins = decode(x, c.bank, c.address, 40, true)
  local out = { rows = {} }
  local tbl
  for i, o in ipairs(ins) do
    if o.op == 0x21 and ins[i + 1] and ins[i + 1].op == 0x11 and ins[i + 2] and ins[i + 2].op == 0xCD
       and ins[i + 2].w == iia.address then tbl, out.rowSize = o.w, ins[i + 1].w end
    if o.op == 0xCD and o.w == brp.address and ins[i + 1] and ins[i + 1].op == 0xFE then out.pct = ins[i + 1].b1 end
    -- `cp n / jr z` ahead of the roll: that ability never rolls
    if o.op == 0xFE and ins[i + 1] and ins[i + 1].op == 0x28 and ins[i + 2] and ins[i + 2].op == 0xCD
       and ins[i + 2].w == brp.address then out.noRoll = o.b1 end
    if o.op == 0xC9 and i > 10 then break end
  end
  if not (tbl and out.rowSize == 3 and out.pct) then return nil end
  for r = 0, 20 do
    local a = tbl + r * 3
    local ab = byte(x, c.bank, a)
    if not ab or ab == 0xFF then break end
    local ptr = word(x, c.bank, a + 1)
    local label = labelOf(x, c.bank, ptr)
    local row = { ability = ab, kind = label and KIND_BY_LABEL[label] or nil, label = label, ptr = ptr }
    -- the two local handlers, told apart by their code: Effect Spore picks
    -- a status (`cp n / jp c`), Aftermath takes a fraction of max HP
    if not row.kind then
      for _, o in ipairs(decode(x, c.bank, ptr, 16, true)) do
        if o.op == 0xFE and not row.kind then
          local nx = byte(x, c.bank, o.pc + 2)
          if nx == 0xDA then row.kind = "spore" end
        end
        if o.farAddr and (labelOf(x, o.farBank % 128, o.farAddr) or ""):match("MaxHP$") then row.kind = "aftermath" end
        if o.op == 0xC9 or o.op == 0xC3 then break end
      end
    end
    out.rows[#out.rows + 1] = row
  end
  local es, am
  for _, r in ipairs(out.rows) do
    if r.kind == "spore" then es = { bank = c.bank, address = r.ptr } end
    if r.kind == "aftermath" then am = { bank = c.bank, address = r.ptr } end
  end
  -- Effect Spore: `cp n / jp c Poison / cp m / jp c Paralyze / jp Sleep`
  if es then
    local cuts = {}
    local d = decode(x, es.bank, es.address, 16, true)
    for i, o in ipairs(d) do
      if o.op == 0xFE and d[i + 1] and d[i + 1].op == 0xDA then
        cuts[#cuts + 1] = { below = o.b1, kind = KIND_BY_LABEL[labelOf(x, es.bank, d[i + 1].w) or ""] }
      end
      if o.op == 0xC3 then cuts.rest = KIND_BY_LABEL[labelOf(x, es.bank, o.w) or ""] break end
    end
    out.spore = cuts
  end
  -- Aftermath: farcall Get<n>MaxHP, the line after
  -- UsedContactMove: `ld a, MOVE / call GetBattleVar / ld hl, list / jp
  -- IsInSingularArray` -- the moves that touch
  local uc = sym(x, "UsedContactMove")
  if uc then
    for _, o in ipairs(decode(x, uc.bank, uc.address, 6)) do
      if o.op == 0x21 then
        out.moves = {}
        for k = 0, 255 do
          local m = byte(x, uc.bank, o.w + k)
          if not m or m == 0xFF then break end
          out.moves[#out.moves + 1] = m
        end
      end
    end
  end
  local std = sym(x, "StdBattleTextBox", "StdBattleTextbox")
  if am then
    for _, o in ipairs(decode(x, am.bank, am.address, 24, true)) do
      if o.farAddr then
        local l = labelOf(x, o.farBank % 128, o.farAddr) or ""
        local n = l:match("^Get(%a+)MaxHP$")
        local D = { Quarter = 4, Half = 2, Third = 3, Eighth = 8, Sixteenth = 16, Sixth = 6 }
        if n and D[n] then out.aftermathDiv = D[n] end
      end
      if o.op == 0x21 and o.w >= 0x4000 and o.w < 0x8000 then out.aftermathText = battleText(x, o.w) end
      if o.op == 0xC3 or (o.op == 0xCD and std and o.w == std.address) then if out.aftermathText then break end end
    end
  end
  return out
end

-- GetAbilityDamageModifier: `ld hl, table - 2` then 3-byte rows; the sound
-- check (`cp n / jr nz / call IsSoundBasedMove`) and IsSoundBasedMove's
-- `sub move / jr z` and `and $3f / sub type`
local function immune(x)
  local g = sym(x, "GetAbilityDamageModifier")
  if not g then return nil end
  local ins = decode(x, g.bank, g.address, 20, true)
  local base, sound
  local isb = sym(x, "IsSoundBasedMove")
  for i, o in ipairs(ins) do
    if o.op == 0x21 and not base then base = o.w end
    if o.op == 0xFE and ins[i + 1] and ins[i + 1].op == 0x20 and ins[i + 2] and ins[i + 2].op == 0xCD
       and isb and ins[i + 2].w == isb.address then sound = o.b1 end
  end
  if not base then return nil end
  -- the loop's two `inc hl` come before its first read
  local rows = {}
  local a = base + 2
  for _ = 1, 40 do
    local ab = byte(x, g.bank, a)
    if not ab or ab == 0xFF then break end
    rows[#rows + 1] = { ability = ab, type = byte(x, g.bank, a + 1), mod = byte(x, g.bank, a + 2) }
    a = a + 3
  end
  local out = { rows = rows, sound = sound }
  if isb then
    local d = decode(x, isb.bank, isb.address, 12, true)
    for i, o in ipairs(d) do
      if o.op == 0xD6 and d[i + 1] and d[i + 1].op == 0x28 and not out.soundMove then out.soundMove = o.b1 end
      if o.op == 0xE6 and d[i + 1] and d[i + 1].op == 0xD6 then out.soundType = d[i + 1].b1 end
    end
  end
  for _, r in ipairs(rows) do
    local ok, n = pcall(x.gen2TypeName, x, r.type)
    r.typeName = ok and n or nil
  end
  if out.soundType then
    local ok, n = pcall(x.gen2TypeName, x, out.soundType)
    out.soundTypeName = ok and n or nil
  end
  return out
end

-- the IsInArray tables of 3-byte (ability, local pointer) rows from `ld hl, t`
local function localRows(x, bank, t)
  local rows = {}
  for r = 0, 40 do
    local ab = byte(x, bank, t + r * 3)
    if not ab or ab == 0xFF then break end
    rows[#rows + 1] = { ability = ab }
  end
  return rows
end

local WEATHER_ID = { [1] = "RAIN", [2] = "SUN", [3] = "SANDSTORM", [4] = "HAIL" }

-- what an entrance handler does, told by its code
local function entranceKind(x, bank, a)
  local d = decode(x, bank, a, 24, true)
  local function far(o) return o.farAddr and labelOf(x, o.farBank % 128, o.farAddr) or "" end
  local function call(o) return (o.op == 0xCD or o.op == 0xCC or o.op == 0xC4) and labelOf(x, bank, o.w) or "" end
  local kind, text
  for i, o in ipairs(d) do
    local f, c = far(o), call(o)
    if i == 1 and o.op == 0xCF and o.farBank >= 0x80 then
      local body = decode(x, o.farBank % 128, o.farAddr, 4, true)
      for _, b in ipairs(body) do
        if b.op == 0x06 and WEATHER_ID[b.b1] then kind = "weather" end
      end
      if kind then return kind, nil, { bank = o.farBank % 128, address = o.farAddr } end
    end
    if f == "BattleCommand_AttackDown" then kind = "intimidate" end
    if f == "BattleCommand_SpecialAttackUp" or f == "BattleCommand_AttackUp" then kind = "download" end
    if c:match("^CalcTargetAbility") then kind = "trace" end
    if c == "GetOpponentItem" or (o.op == 0xCD and labelOf(x, 0, o.w) == "GetOpponentItem") then kind = "frisk" end
    if o.op == 0xC3 and labelOf(x, 0, o.w) == "UpdateUserInParty" and not kind then kind = "cureStatus" end
    if o.op == 0x21 and o.w >= 0x4000 and o.w < 0x8000 and d[i + 1]
       and (d[i + 1].op == 0x18 or d[i + 1].op == 0xCD or d[i + 1].op == 0xC3) and not text then
      text = battleText(x, o.w)
    end
    if o.op == 0xC9 or o.op == 0xC3 or o.op == 0x18 or (o.op == 0xCF and (o.farBank or 0) >= 0x80) then break end
  end
  return kind or (text and "text" or nil), text
end

local function entrance(x)
  local c = sym(x, "CheckAbilityOnMonEntrance")
  local iia = sym(x, "IsInArray")
  if not (c and iia) then return nil end
  local d = decode(x, c.bank, c.address, 40, true)
  local all, fainted
  for i, o in ipairs(d) do
    if o.op == 0x21 and d[i + 1] and d[i + 1].op == 0x20 and d[i + 2] and d[i + 2].op == 0x21 then
      all, fainted = o.w, d[i + 2].w
    end
  end
  if not (all and fainted) then return nil end
  -- the first list runs on into the second: rows before it need a foe
  local rows = localRows(x, c.bank, all)
  local onlyLive = math.floor((fainted - all) / 3)
  local weather, texts = {}, {}
  for i, r in ipairs(rows) do
    r.needsFoe = i <= onlyLive
    local ptr = word(x, c.bank, all + (i - 1) * 3 + 1)
    local kind, text, fn = entranceKind(x, c.bank, ptr)
    r.kind, r.handler = kind, nil
    if text then texts[r.ability] = text end
    if kind == "weather" and fn then
      local w, txt
      for _, o in ipairs(decode(x, fn.bank, fn.address, 4, true)) do
        if o.op == 0x06 then w = WEATHER_ID[o.b1] end
        if o.op == 0x21 then txt = battleText(x, o.w) end
      end
      weather[r.ability] = { weather = w, text = txt }
    end
  end
  -- ApplyWeather: `ld a, 5 / jr nz / ld a, 8`, the rock items by weather
  local aw = sym(x, "ApplyWeather")
  local turns
  if aw then
    local ad = decode(x, aw.bank, aw.address, 30, true)
    local rocks
    for i, o in ipairs(ad) do
      if o.op == 0x21 and ad[i + 1] and ad[i + 1].op == 0x09 then rocks = o.w end
      if o.op == 0x3E and ad[i + 1] and ad[i + 1].op == 0x20 and ad[i + 2] and ad[i + 2].op == 0x3E then
        turns = { normal = o.b1, rock = ad[i + 2].b1 }
      end
    end
    if turns and rocks then
      turns.rocks = {}
      for k = 1, 4 do turns.rocks[WEATHER_ID[k]] = byte(x, aw.bank, rocks + k - 1) end
    end
  end
  return { rows = rows, weather = weather, turns = turns, texts = texts }
end

local function endTurn(x)
  local e, iia = sym(x, "EndTurn_Abilities"), sym(x, "IsInArray")
  if not (e and iia) then return nil end
  local t
  local d = decode(x, e.bank, e.address, 20, true)
  for i, o in ipairs(d) do
    if o.op == 0x21 and d[i + 1] and d[i + 1].op == 0x1E and d[i + 1].b1 == 4 then t = o.w end
  end
  if not t then return nil end
  local rows = {}
  for r = 0, 20 do
    local ab = byte(x, e.bank, t + r * 4)
    if not ab or ab == 0xFF then break end
    local fb, fa = byte(x, e.bank, t + r * 4 + 1), word(x, e.bank, t + r * 4 + 2)
    rows[#rows + 1] = { ability = ab, handler = labelOf(x, fb, fa) }
  end
  return rows
end

local function pinch(x)
  local p = sym(x, "InAPinchBoost")
  if not p then return nil end
  local ins = decode(x, p.bank, p.address, 24, true)
  local base, div
  for _, o in ipairs(ins) do
    if o.op == 0x21 and not base then base = o.w + 1 end
    if o.farAddr then
      local l = labelOf(x, o.farBank % 128, o.farAddr) or ""
      local D = { Quarter = 4, Half = 2, Third = 3 }
      local n = l:match("^Get(%a+)MaxHP$")
      if n then div = D[n] end
    end
  end
  if not base then return nil end
  local rows = {}
  for r = 0, 10 do
    local ab = byte(x, p.bank, base + r * 2)
    if not ab or ab == 0xFF then break end
    local ty = byte(x, p.bank, base + r * 2 + 1)
    local ok, n = pcall(x.gen2TypeName, x, ty)
    rows[#rows + 1] = { ability = ab, type = ty, typeName = ok and n or nil }
  end
  return { rows = rows, div = div }
end

local TEXT_LABELS = { "AbilitySleepText", "AbilityPoisonText", "AbilityBurnedText", "PrzAbilityText",
  "AbilityPreventsStatDownsText", "AbilityStatDropText", "AbilityStatUpText", "AbilityCantSleepText",
  "AbilityHurtText", "AbilityRestoreHPText", "AbilityMakesMovesMissText" }

local function absorbTexts(x, out)
  -- BattleCommand_FailureText.CheckAbilityImmunities: Flash Fire's line,
  -- the ground-type holder's line
  local c = sym(x, "BattleCommand_FailureText")
  if not c then return end
  local std = sym(x, "StdBattleTextBox", "StdBattleTextbox")
  for i, o in ipairs(decode(x, c.bank, c.address, 200, true)) do
    if o.op == 0x21 and std and o.w >= 0x4000 and o.w < 0x8000 then
      local s = battleText(x, o.w)
      if s and s:find("Fire", 1, true) then out.flashFire = out.flashFire or s end
    end
    local _ = i
  end
end


-- GetStatName's `ld hl, names` list ("@"-ended, stat order)
local function statNames(x)
  local g = sym(x, "GetStatName")
  if not g then return nil end
  local d = decode(x, g.bank, g.address, 2, true)
  if not (d[1] and d[1].op == 0x21) then return nil end
  local out, a = {}, d[1].w
  for i = 1, 8 do
    local s = plainString(x, g.bank, a, 16)
    if s == "" then break end
    out[i] = s
    -- past this string's terminator
    for k = 0, 16 do if byte(x, g.bank, a + k) == 0x50 then a = a + k + 1 break end end
  end
  return out
end

-- AbilityBasePowerBoosts: `ld hl, rows / ld e, 3 / call IsInArray`; each
-- handler's IsInSingularArray move list and its `cp n` threshold
local function basePower(x)
  local b = sym(x, "AbilityBasePowerBoosts")
  local isa = sym(x, "IsInSingularArray")
  if not b then return nil end
  local d = decode(x, b.bank, b.address, 6, true)
  local t = d[1] and d[1].op == 0x21 and d[1].w
  if not t then return nil end
  local rows = {}
  for r = 0, 12 do
    local ab = byte(x, b.bank, t + r * 3)
    if not ab or ab == 0xFF then break end
    local ptr = word(x, b.bank, t + r * 3 + 1)
    local row = { ability = ab }
    local h = decode(x, b.bank, ptr, 24, true)
    for i, o in ipairs(h) do
      if o.op == 0x21 and h[i + 1] and h[i + 1].op == 0xCD and isa and h[i + 1].w == isa.address then
        row.moves = {}
        for k = 0, 40 do
          local m = byte(x, b.bank, o.w + k)
          if not m or m == 0xFF then break end
          row.moves[#row.moves + 1] = m
        end
      end
      if o.op == 0xFE and h[i + 1] and h[i + 1].op == 0x38 and not row.threshold then row.threshold = o.b1 end
      if o.op == 0xC9 or o.op == 0xC3 then break end
    end
    rows[#rows + 1] = row
  end
  return rows
end

local function prismAbilities133(x)
  if x.version ~= "prism" then return nil end
  local out = { names = names(x) }
  if not out.names then return nil end
  local t = abilityTable(x)
  if not t then return nil end
  out.table = t
  out.species = species(x, t)
  out.calc = calc(x)
  out.trainer = trainer(x, t)
  out.contact = contact(x)
  out.immune = immune(x)
  out.entrance = entrance(x)
  out.endTurn = endTurn(x)
  out.pinch = pinch(x)
  out.statNames = statNames(x)
  out.basePower = basePower(x)
  out.texts = {}
  for _, l in ipairs(TEXT_LABELS) do
    local s = sym(x, l)
    if s then out.texts[l] = prismText(x, s.bank, s.address) end
  end
  absorbTexts(x, out.texts)
  return out
end

-- ----------------------------------------------------------- prismNotes133
local function prismNotes133(x)
  if x.version ~= "prism" then return nil end
  local out = {}
  -- the page count: StatsScreen_JoypadAction.d_right's `ld a, n / cp c`
  -- StatsScreen_JoypadAction's right arm: `inc c / ld a, pages / cp c`
  local ja = sym(x, "StatsScreen_JoypadAction")
  if ja then
    local d = decode(x, ja.bank, ja.address, 90, true)
    for i, o in ipairs(d) do
      if o.op == 0x0C and d[i + 1] and d[i + 1].op == 0x3E and d[i + 2] and d[i + 2].op == 0xB9 then
        out.pages = d[i + 1].b1 break
      end
    end
  end
  -- the squares and arrows
  local li = sym(x, "StatsScreen_LoadPageIndicators")
  if li then
    out.squares = {}
    for _, o in ipairs(decode(x, li.bank, li.address, 14, true)) do
      if o.op == 0x21 and #out.squares < (out.pages or 4) then
        local c = cell(x, o.w)
        if c then out.squares[#out.squares + 1] = c end
      end
    end
  end
  local ar = sym(x, "StatsScreen_PlacePageSwitchArrows")
  if ar then
    out.arrows = {}
    for _, o in ipairs(decode(x, ar.bank, ar.address, 6)) do
      if o.op == 0x21 then out.arrows[#out.arrows + 1] = cell(x, o.w) end
    end
  end
  -- the page palettes: _CGB_StatsScreenHPPals' `ld hl, pals / ld de, ... /
  -- ld bc, 4 * 8`
  local hp = sym(x, "_CGB_StatsScreenHPPals")
  if hp then
    local d = decode(x, hp.bank, hp.address, 30, true)
    for i, o in ipairs(d) do
      if o.op == 0x21 and d[i + 1] and d[i + 1].op == 0x11 and d[i + 2] and d[i + 2].op == 0x01
         and d[i + 2].w and d[i + 2].w % 8 == 0 and d[i + 2].w >= 16 then
        out.pals = {}
        for p = 0, d[i + 2].w / 8 - 1 do
          local pal = {}
          for k = 0, 3 do
            local c = word(x, hp.bank, o.w + p * 8 + k * 2) or 0
            local r, g, b = c % 32, math.floor(c / 32) % 32, math.floor(c / 1024) % 32
            pal[k + 1] = { math.floor(r * 255 / 31 + 0.5), math.floor(g * 255 / 31 + 0.5), math.floor(b * 255 / 31 + 0.5) }
          end
          out.pals[#out.pals + 1] = pal
        end
        break
      end
    end
  end
  -- TrainerNotes_: each TN_ routine's cells and strings
  local function strAt(b, a)
    -- PlaceString: plain; PlaceText: Prism's text engine
    local s = prismText(x, b, a)
    return s
  end
  local tod = sym(x, "TN_PrintToD")
  if tod then
    local d = decode(x, tod.bank, tod.address, 20, true)
    out.tod = {}
    for i, o in ipairs(d) do
      if o.op == 0x11 and d[i + 1] and d[i + 1].op == 0x21 and not out.tod.label then
        out.tod.label = plainString(x, tod.bank, o.w)
        out.tod.labelCell = cell(x, d[i + 1].w)
      end
      if o.op == 0x11 and d[i + 1] and d[i + 1].op == 0x28 and not out.tod.unknown then
        out.tod.unknown = strAt(tod.bank, o.w)
      end
      if o.op == 0x21 and d[i + 1] and d[i + 1].op == 0xC3 then out.tod.cell = cell(x, o.w) end
    end
  end
  local loc = sym(x, "TN_PrintLocation")
  if loc then
    local d = decode(x, loc.bank, loc.address, 14, true)
    out.location = { unknown = d[1] and d[1].op == 0x11 and strAt(loc.bank, d[1].w) or nil }
    for _, o in ipairs(d) do if o.op == 0x21 then out.location.cell = cell(x, o.w) end end
  end
  local lv = sym(x, "TN_PrintLV")
  if lv then
    local d = decode(x, lv.bank, lv.address, 24, true)
    out.level = {}
    for i, o in ipairs(d) do
      if o.op == 0x21 and not out.level.cell then out.level.cell = cell(x, o.w) end
      if o.op == 0x11 and d[i + 1] and d[i + 1].op == 0xC3 and o.pc > lv.address + 0x20 and not out.level.unknown then
        local s = strAt(lv.bank, o.w)
        -- `.unknown` is the `and $3f / jr z` (level 0) arm: the third PlaceText
        out.level.texts = out.level.texts or {}
        out.level.texts[#out.level.texts + 1] = s
      end
    end
    if out.level.texts then out.level.unknown = out.level.texts[2] end
  end
  local ch = sym(x, "TN_PrintCharacteristics")
  local tbl = sym(x, "Characteristics")
  if ch and tbl then
    local d = decode(x, ch.bank, ch.address, 90, true)
    local stride
    for i, o in ipairs(d) do
      if o.op == 0x01 and d[i + 2] and d[i + 2].op == 0xDF then stride = o.w end
      if o.op == 0x0E and d[i + 1] and d[i + 1].op == 0xCD then out.charDiv = o.b1 end
      -- the routine's own `ld hl, cell / jp PlaceText` (the first; TN_PrintAbility follows)
      if o.op == 0x21 and d[i + 1] and d[i + 1].op == 0xC3 and not out.charCell then out.charCell = cell(x, o.w) end
    end
    if stride and out.charDiv then
      out.characteristics = {}
      for s = 0, 5 do
        local row = {}
        for k = 0, out.charDiv - 1 do
          local p = word(x, tbl.bank, tbl.address + s * stride + k * 2)
          row[k + 1] = p and strAt(tbl.bank, p) or nil
        end
        out.characteristics[s + 1] = row
      end
    end
  end
  local ab = sym(x, "TN_PrintAbility")
  if ab then
    for _, o in ipairs(decode(x, ab.bank, ab.address, 8)) do
      if o.op == 0x21 and o.pc > ab.address then out.abilityCell = cell(x, o.w) end
    end
  end
  return out.pages and out.abilityCell and out or nil
end

-- ------------------------------------------------------- polishedBanner133
local function rgb(c)
  local r, g, b = c % 32, math.floor(c / 32) % 32, math.floor(c / 1024) % 32
  return { math.floor(r * 255 / 31 + 0.5), math.floor(g * 255 / 31 + 0.5), math.floor(b * 255 / 31 + 0.5) }
end

local function polishedBanner133(x)
  if x.version ~= "polishedcrystal" then return nil end
  local out = {}
  -- WriteTilemap: player `ld hl, cell / ld b, tile`, then the enemy's
  local wt = sym(x, "PerformAbilityGFX.WriteTilemap")
  if not wt then return nil end
  local cells = {}
  for _, o in ipairs(decode(x, wt.bank, wt.address, 12, true)) do
    if o.op == 0x21 and #cells < 2 then cells[#cells + 1] = cell(x, o.w, "wTilemap") end
  end
  if #cells < 2 then return nil end
  out.player, out.enemy = cells[1], cells[2]
  -- SetAbilityTilemap: `ld c, width` per row
  local st = sym(x, "SetAbilityTilemap.do_tilemap_loop")
  if st then
    local d = decode(x, st.bank, st.address, 2, true)
    if d[1] and d[1].op == 0x0E then out.width = d[1].b1 end
  end
  out.height = 2
  -- OverlaySlideout: `ld d, frames`
  local os_ = sym(x, "PerformAbilityGFX.OverlaySlideout")
  if os_ then
    for _, o in ipairs(decode(x, os_.bank, os_.address, 12, true)) do
      if o.op == 0x16 then out.slideFrames = o.b1 break end
    end
  end
  -- the name's suffix glyph: `ld [hl-], a / ld [hl], c` after the name loop
  local nl = sym(x, "PerformAbilityGFX.name_loop")
  if nl then
    for _, o in ipairs(decode(x, nl.bank, nl.address, 8, true)) do
      if o.op == 0x36 then out.suffix = o.b1 break end
    end
  end
  -- SetUserAbilityOverlayAttributes: `ld b, palette` before the call
  local pg = sym(x, "PerformAbilityGFX")
  if pg then
    local d = decode(x, pg.bank, pg.address, 40, true)
    local sua = sym(x, "SetUserAbilityOverlayAttributes")
    for i, o in ipairs(d) do
      if o.op == 0x06 and d[i + 1] and d[i + 1].op == 0xCD and sua and d[i + 1].w == sua.address then out.palette = o.b1 end
    end
  end
  -- AbilityVWF: `sub n / cp m / ... ld bc, m / ... ld a, half / add c / ld a, m`
  -- and the extra offsets `ld a, p / jr z / ld a, e`
  local av = sym(x, "AbilityVWF")
  if av then
    local d = decode(x, av.bank, av.address, 40, true)
    for i, o in ipairs(d) do
      if o.op == 0xD6 and d[i + 1] and d[i + 1].op == 0xFE then out.lenAdjust, out.maxWidth = o.b1, d[i + 1].b1 end
      if o.op == 0x3E and d[i + 1] and d[i + 1].op == 0x81 and not out.half then out.half = o.b1 end
      if o.op == 0x3E and d[i + 1] and d[i + 1].op == 0x28 and d[i + 2] and d[i + 2].op == 0x3E then
        out.offsetPlayer, out.offsetEnemy = o.b1, d[i + 2].b1
      end
    end
  end
  -- the VWF font: _PlaceNextVWFChar's `sub first / ... ld hl, widths / ...
  -- ld de, glyphs`
  local pc = sym(x, "_PlaceNextVWFChar")
  local wd, gx = sym(x, "VWFWidths"), sym(x, "VWFCharacterGFX")
  if pc and wd and gx then
    for _, o in ipairs(decode(x, pc.bank, pc.address, 10, true)) do
      if o.op == 0xD6 then out.firstChar = o.b1 break end
    end
    local count = gx.address - wd.address
    if out.firstChar and count > 0 and count < 256 then
      out.widths, out.glyphs = {}, {}
      for i = 0, count - 1 do
        out.widths[i] = byte(x, wd.bank, wd.address + i)
        local rows = {}
        for r = 0, 7 do rows[r + 1] = byte(x, gx.bank, gx.address + i * 8 + r) or 0 end
        out.glyphs[i] = rows
      end
    end
  end
  -- the text palette: SetBattlePal_Text's `ld hl, colours` for col 1 / 2
  local tp = sym(x, "SetBattlePal_Text")
  if tp then
    local d = decode(x, tp.bank, tp.address, 2, true)
    if d[1] and d[1].op == 0x21 then
      out.colors = { rgb(word(x, tp.bank, d[1].w) or 0x7FFF), rgb(word(x, tp.bank, d[1].w + 2) or 0x7FFF) }
    end
  end
  if not (out.width and out.slideFrames and out.widths) then return nil end
  return out
end


-- ------------------------------------------------------------- hazards133
-- Prism: SpikesDamage_GotUserAbility's `cp n / ret z` (that ability skips
-- every hazard) and BattleCommand_Spikes' full arm (`jp z, X`; X's `ld hl,
-- text / jp StdBattleTextBox`).  Polished: SpikesDamage_GotAbility.Spikes'
-- `ld a, b / cp n / ret z` (that ability skips Spikes' damage alone).
local function hazards133(x)
  if x.version == "prism" then
    local out = {}
    local s = sym(x, "SpikesDamage_GotUserAbility")
    if s then
      local d = decode(x, s.bank, s.address, 2, true)
      if d[1] and d[1].op == 0xFE and d[2] and d[2].op == 0xC8 then out.skipAll = d[1].b1 end
    end
    local c = sym(x, "BattleCommand_Spikes")
    local std = sym(x, "StdBattleTextBox", "StdBattleTextbox")
    if c and std then
      for _, o in ipairs(decode(x, c.bank, c.address, 12)) do
        if o.op == 0xCA and o.w then
          -- the fail arm: a few instructions to its `ld hl, text / jp Std`
          local f = decode(x, c.bank, o.w, 6, true)
          for i, q in ipairs(f) do
            if q.op == 0x21 and f[i + 1] and f[i + 1].op == 0xC3 and f[i + 1].w == std.address then
              out.failText = battleText(x, q.w)
              break
            end
          end
          break
        end
      end
    end
    return next(out) and out or nil
  end
  if x.version == "polishedcrystal" then
    local s = sym(x, "SpikesDamage_GotAbility.Spikes")
    if not s then return nil end
    local d = decode(x, s.bank, s.address, 3, true)
    if d[1] and d[1].op == 0x78 and d[2] and d[2].op == 0xFE and d[3] and d[3].op == 0xC8 then
      return { spikesSkip = d[2].b1 }
    end
  end
  return nil
end

function M.register(T)
  T.readers.prismAbilities133 = prismAbilities133
  T.readers.prismNotes133 = prismNotes133
  T.readers.polishedBanner133 = polishedBanner133
  T.readers.hazards133 = hazards133
end

M._prismAbilities133 = prismAbilities133
M._prismNotes133 = prismNotes133
M._polishedBanner133 = polishedBanner133
M._hazards133 = hazards133
-- round 134 reads more of the same code with these (src/import/Gen2Parity134.lua)
M._h = { byte = byte, word = word, sym = sym, decode = decode, labelOf = labelOf, len = len,
  battleText = battleText, prismText = prismText, reachCode = reachCode }
return M
