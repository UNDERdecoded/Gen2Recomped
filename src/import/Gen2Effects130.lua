-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 130: THE HACKS' OWN MOVE-EFFECT SCRIPTS, READ OFF THE ROM.
--
-- Every move names an effect; the effect is a script of battle commands
-- (MoveEffectsPointers -> bytes, each byte a row of BattleCommandPointers),
-- ending at $FF.  Polished Crystal spells its multi-stat moves IN the script
-- (`forceraisestat $00, forceraisestat $01` is Bulk Up; the operand is
-- `(stages - 1) << 4 | stat`), Prism gives each one its own command whose
-- routine is `ld bc, <c b> / jr DoubleUp` (the same stat byte twice), and
-- Prism's Laughing Gas calls BattleCommand_AttackDown and _SpecialAttackDown.
--
-- This reader walks those scripts and routines and writes
--   field.gen2RomTables.effects130 = {
--     byIndex = { [effect byte] = { label, cmds = {names}, rows = {
--         { stat = n, stages = +/-k, self = bool, after = bool, chance = bool } },
--         weather = { id = n, rows = {...} } (Prism Growth in the sun) } },
--     moves = { [move index] = effect byte },
--     changeType = { [label] = { type = name, target = bool, texts = {...} } },
--   }
-- which src/battle/Gen2HackEffects130.lua runs.  Only cartridges whose
-- symbols name MoveEffectsPointers AND BattleCommandPointers are read (the
-- two hacks); nothing here holds cartridge data.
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

local function sym(x, name)
  local ok, s = pcall(x.symbol, x, name)
  return ok and s or nil
end

-- bank*65536+addr -> the BattleCommand label there
local function commandNames(x)
  local out = { byAddr = {}, bankOf = {} }
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and not name:find(".", 1, true) and name:find("^BattleCommand") then
      local b, a = tonumber(loc[1]), tonumber(loc[2])
      if b and a then
        local k = b * 65536 + a
        if out[k] == nil or name < out[k] then out[k] = name end
        if out.byAddr[a] == nil or name < out.byAddr[a] then out.byAddr[a] = name out.bankOf[name] = b end
      end
    end
  end
  return out
end

local function norm(label)
  return (tostring(label):gsub("^BattleCommand_?", ""):lower())
end

-- command id -> { name, bank, address }; 2-byte rows (one bank) or 3-byte
-- `dba` rows, told apart by which layout resolves the first ten commands
local function commandTable(x)
  local p = sym(x, "BattleCommandPointers")
  if not p then return nil end
  local names = commandNames(x)
  local function try(size)
    local out, hits = {}, 0
    for i = 1, 255 do
      local q = p.address + (i - 1) * size
      local bank, addr
      if size == 2 then bank, addr = p.bank, word(x, p.bank, q)
      else bank, addr = byte(x, p.bank, q), word(x, p.bank, q + 1) end
      if not (bank and addr) then break end
      if addr < 0x4000 then bank = 0 end
      local name = names[bank * 65536 + addr]
      -- Polished keeps its pointer table in another bank than the routines
      -- (2-byte rows): the address alone names the command
      if not name and size == 2 then name = names.byAddr[addr] bank = name and names.bankOf[name] or bank end
      if name and i <= 10 then hits = hits + 1 end
      -- a routine with no BattleCommand label still runs: keep its slot
      out[i] = { name = name and norm(name) or string.format("?%02x", i), bank = bank, address = addr }
    end
    return out, hits
  end
  local two, h2 = try(2)
  local three, h3 = try(3)
  if math.max(h2, h3) < 8 then return nil end
  return h3 > h2 and three or two
end

-- Crystal's stat order (ATTACK .. EVASION), which both hacks keep
M.STATS = { "attack", "defense", "speed", "spatk", "spdef", "accuracy", "evasion" }

local function statRow(b, sign, self, after)
  local stat = M.STATS[(b % 16) + 1]
  if not stat then return nil end
  return { stat = stat, stages = sign * (math.floor(b / 16) + 1), self = self, after = after }
end

-- Polished: the commands whose operand is a stat byte, and whose stat
local POL_STAT = {
  forceraisestat = { 1, true }, raisestat = { 1, true }, forcelowerstat = { -1, true },
  lowerstat = { -1, true }, raisestathit = { 1, true }, loweroppstathit = { -1, false },
}
local ONE_OPERAND = { knockoff = true, bugbite = true }

-- Prism: a command routine `ld bc, nn / jr|fall DoubleUp`; returns the two
-- stat bytes and, for Growth, `call <weather> / cp n / jr nz / ld bc, nn`
local function prismDouble(x, c)
  local b, a = c.bank, c.address
  if byte(x, b, a) ~= 0x01 then return nil end
  local lo, hi = byte(x, b, a + 1), byte(x, b, a + 2)
  local rows = { statRow(hi, 1, true, false), statRow(lo, 1, true, false) }
  if not (rows[1] and rows[2]) then return nil end
  local weather
  if byte(x, b, a + 3) == 0xCD and byte(x, b, a + 6) == 0xFE and byte(x, b, a + 8) == 0x20
     and byte(x, b, a + 10) == 0x01 then
    local wl, wh = byte(x, b, a + 11), byte(x, b, a + 12)
    weather = { id = byte(x, b, a + 7), rows = { statRow(wh, 1, true, false), statRow(wl, 1, true, false) } }
  end
  -- the target must be DoubleUp: jr to it, or (Growth) straight into it
  return rows, weather
end

-- a routine that calls the single-stat commands (Laughing Gas)
local STAT_CMD = {
  attack = "attack", defense = "defense", speed = "speed", specialattack = "spatk",
  specialdefense = "spdef", accuracy = "accuracy", evasion = "evasion",
}
local function callsStatCommands(x, c, names)
  local rows = {}
  local pc = c.address
  for _ = 1, 40 do
    local op = byte(x, c.bank, pc)
    if not op then break end
    if op == 0xCD or op == 0xC3 then
      local t = word(x, c.bank, pc + 1)
      local n = t and names[(t < 0x4000 and 0 or c.bank) * 65536 + t]
      local s, dir, two = n and norm(n):match("^(%a-)(up)(2?)$")
      if not s and n then s, dir, two = norm(n):match("^(%a-)(down)(2?)$") end
      if s and STAT_CMD[s] then
        rows[#rows + 1] = { stat = STAT_CMD[s], stages = (dir == "up" and 1 or -1) * (two == "2" and 2 or 1),
          self = dir == "up", after = true }
      end
      if op == 0xC3 then break end
      pc = pc + 3
    elseif op == 0xC9 then break
    elseif op == 0xFA or op == 0xEA or op == 0x01 or op == 0x11 or op == 0x21 then pc = pc + 3
    elseif op == 0xCB or op == 0x3E or op == 0x06 or op == 0x0E or op == 0x16 or op == 0x1E
      or op == 0x18 or op == 0x20 or op == 0x28 or op == 0x30 or op == 0x38 or op == 0xE0 or op == 0xF0
      or op == 0xFE or op == 0xE6 then pc = pc + 2
    else pc = pc + 1 end
  end
  return #rows > 0 and rows or nil
end

-- Prism: Metallurgy / Vaporize -> `ld bc, <who type>` into ChangeType, whose
-- tail picks one of four battle texts from a `dw` table
local function changeType(x, c, names)
  local b, a = c.bank, c.address
  if byte(x, b, a) ~= 0x01 then return nil end
  local who, typ = byte(x, b, a + 1), byte(x, b, a + 2)
  local ct = sym(x, "BattleCommand_ChangeType")
  local out = { type = x:gen2TypeName(typ), typeId = typ, target = who == 1 }
  if not out.type then return nil end
  -- the text table: `ld hl, nn / add hl, de / ld b, 0 / add hl, bc / add hl, bc`
  if ct and ct.bank == b then
    local bt = sym(x, "BattleText")
    for pc = ct.address, ct.address + 80 do
      if byte(x, b, pc) == 0x21 and byte(x, b, pc + 3) == 0x19 and byte(x, b, pc + 4) == 0x06
         and byte(x, b, pc + 6) == 0x09 and byte(x, b, pc + 7) == 0x09 then
        local tbl = word(x, b, pc + 1)
        if tbl and bt then
          local okC, cm = pcall(x.readSourceTable, x, "charmap")
          out.texts = {}
          for i = 0, 3 do
            local t = word(x, b, tbl + i * 2)
            local okT, s = pcall(x.decodeGen2TextAt, x, bt.bank, t, okC and cm or nil, true)
            out.texts[i + 1] = okT and type(s) == "string" and s:gsub("%s+$", "") or nil
          end
        end
        break
      end
    end
  end
  return out
end

local function effects130(x)
  local tbl, endT = sym(x, "MoveEffectsPointers"), sym(x, "MoveEffects")
  if not (tbl and endT) or tbl.bank ~= endT.bank or endT.address <= tbl.address then return nil end
  local cmds = commandTable(x)
  if not cmds then return nil end
  local names = commandNames(x)
  local byIndex, changes = {}, {}
  for i = 0, (endT.address - tbl.address) / 2 - 1 do
    local p = word(x, tbl.bank, tbl.address + i * 2)
    if not p then break end
    -- Prism's unused rows point into home-bank code: no script there
    if p < 0x4000 then goto nextEffect end
    do
    local e = { cmds = {}, rows = {} }
    local okL, lab = pcall(x.gen2AsmName, x, tbl.bank, p)
    e.label = okL and lab or nil
    local q, damaged, chance = p, false, false
    for _ = 1, 64 do
      local c = byte(x, tbl.bank, q)
      if not c or c == 0xFF then break end
      local cmd = cmds[c] or { name = string.format("?%02x", c), bank = 0, address = 0 }
      local n = cmd.name
      e.cmds[#e.cmds + 1] = n
      q = q + 1
      if n == "applydamage" then damaged = true end
      if n == "effectchance" or n == "selfeffectchance" then chance = true end
      local st = POL_STAT[n]
      if st then
        local arg = byte(x, tbl.bank, q)
        q = q + 1
        local r = arg and statRow(arg, st[1], st[2], damaged)
        if r then r.chance = chance or nil e.rows[#e.rows + 1] = r end
      elseif ONE_OPERAND[n] then
        q = q + 1
      else
        local rows, weather = prismDouble(x, cmd)
        if rows and (n == "bulkup" or n == "calmmind" or n == "cosmicpower" or n == "dragondance" or n == "growth") then
          for _, r in ipairs(rows) do e.rows[#e.rows + 1] = r end
          e.weather = weather
        elseif n == "laughinggas" then
          for _, r in ipairs(callsStatCommands(x, cmd, names) or {}) do r.self = false e.rows[#e.rows + 1] = r end
        elseif n == "metallurgy" or n == "vaporize" then
          local ct = changeType(x, cmd, names)
          if ct then e.changeType = ct changes[n] = ct end
        end
      end
    end
    if #e.rows == 0 then e.rows = nil end
    byIndex[i] = e
    end
    ::nextEffect::
  end
  -- every move's effect byte (the row's second byte)
  local moves = {}
  local mv = sym(x, "Moves")
  local okE, size = pcall(x.layout, x, "moveEntryBytes", 7)
  size = okE and tonumber(size) or 7
  if mv then
    for idx = 1, 0x1FF do
      local a = mv.address + (idx - 1) * size
      if a + size > 0x8000 then break end
      local eb = byte(x, mv.bank, a + 1)
      if not eb then break end
      moves[idx] = eb
    end
  end
  return { byIndex = byIndex, moves = moves, changeType = next(changes) and changes or nil }
end

function M.register(T)
  T.readers.effects130 = effects130
end

M._effects130 = effects130
M._statRow = statRow
return M
