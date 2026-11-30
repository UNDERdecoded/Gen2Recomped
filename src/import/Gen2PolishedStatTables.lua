-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S STAT TABLES, read off the cartridge at import.
--
-- Registered into Gen2PolishedObjects.extenders (so it only runs for version
-- 'polishedcrystal') as field.polished.stats110; src/pokemon/Gen2PolishedStats
-- runs the hack's stat model on them.  Every value is located by the ROM's own
-- symbols and, where it is an instruction's operand, checked byte for byte; a
-- table this build does not lay out the expected way is left out, and the
-- runtime then keeps the classic Gen 2 model.
--
--   options      DefaultOptions' wInitialOptions / wInitialOptions2 bytes
--   evYield      per species index: the six 2-bit yields of wBaseEVYield1/2
--   legendary    LegendaryMons' species (ApplyLegendaryDVs)
--   trainerClass TrainerClassDVsAndPersonality rows (EV, DV, DV, DV, extra)
--   evItems      GiveBattleEVs' held-effect tests (Macho Brace, power items)
--   statNames    StatStrings (GetStatString), HP .. Sp.Def
--   hyper        Special_HyperTrain's menu (box, rows, columns, labels),
--                its level gate and its texts
local M = {}

local function byteAt(x, sym, offset)
  local ok, b = pcall(function() return x.rom:byte(sym.bank, sym.address + offset) end)
  return ok and b or nil
end

-- the address of the next label after `sym` in its bank (a table's end)
local function nextAddress(x, sym)
  local best
  for _, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" then
      local b, a = tonumber(loc[1]), tonumber(loc[2])
      if b == sym.bank and a and a > sym.address and (not best or a < best) then best = a end
    end
  end
  return best
end
M.nextAddress = nextAddress

local function glyphs(x, bank, at, len, charmap)
  local bytes = {}
  for i = 0, len - 1 do
    local b = x.rom:byte(bank, at + i)
    if b == 0x53 or b == 0x50 then break end
    bytes[#bytes + 1] = b
  end
  local ok, s = pcall(x.gen2GlyphBytes, x, bytes, charmap)
  return ok and type(s) == "string" and s or nil
end

local function options(x)
  local def, opt1, init1 = x:symbol("DefaultOptions"), x:symbol("wOptions1") or x:symbol("wOptions"), x:symbol("wInitialOptions")
  local init2 = x:symbol("wInitialOptions2")
  if not (def and opt1 and init1 and init2) then return nil end
  local o1, o2 = init1.address - opt1.address, init2.address - opt1.address
  if o1 < 0 or o2 < 0 or o2 > 16 then return nil end
  return { initial = byteAt(x, def, o1), initial2 = byteAt(x, def, o2) }
end

-- GiveBattleEVs .loop: `rlc b / rlc b` -- two bits a stat, top first, HP Atk
-- Def Spe from the first byte, SAt SDf from the second
local function evYields(x)
  local base = x:symbol("BaseData")
  local cur, stop = x:symbol("wCurBaseData") or x:symbol("wBaseStats"), x:symbol("wCurBaseDataEnd")
  local y1 = x:symbol("wBaseEVYield1")
  if not (base and cur and stop and y1) then return nil end
  local size, at = stop.address - cur.address, y1.address - cur.address
  if size < 8 or size > 64 or at < 0 or at + 1 >= size then return nil end
  local order = ((x:constants() or {}).speciesOrder) or {}
  local n = #order
  if n == 0 then return nil end
  local out = {}
  for i = 1, n do
    local ok, b = pcall(function()
      return x.rom:bytes(base.bank, base.address + (i - 1) * size + at, 2)
    end)
    if not (ok and type(b) == "table" and #b == 2) then break end
    local one, two = b[1], b[2]
    out[i] = {
      math.floor(one / 64) % 4, math.floor(one / 16) % 4, math.floor(one / 4) % 4, one % 4,
      math.floor(two / 64) % 4, math.floor(two / 16) % 4,
    }
  end
  return out
end

-- LegendaryMons: (species, form) byte pairs to a 0 species
local function legendary(x)
  local s = x:symbol("LegendaryMons")
  if not s then return nil end
  local out = {}
  for i = 0, 63 do
    local sp = x.rom:byte(s.bank, s.address + i * 2)
    if sp == 0 then break end
    out[sp] = true
  end
  return next(out) and out or nil
end

-- GetTrainerEVsDVsAndPersonality: `dec a / ld c, a / ... add hl, bc` five
-- times -- a five-byte row per class, class 1 first
local function trainerClasses(x)
  local s = x:symbol("TrainerClassDVsAndPersonality")
  local get = x:symbol("GetTrainerEVsDVsAndPersonality")
  if not (s and get) then return nil end
  local stop = nextAddress(x, s)
  if not stop then return nil end
  local n = math.floor((stop - s.address) / 5)
  if n < 1 or n > 255 then return nil end
  local out = {}
  for i = 0, n - 1 do out[i + 1] = x.rom:bytes(s.bank, s.address + i * 5, 5) end
  return out
end

-- GiveBattleEVs.check_item: `cp HELD_x / call z, .item_y` six times over
local function evItems(x)
  local s = x:symbol("GiveBattleEVs.check_item")
  local loop = x:symbol("GiveBattleEVs.loop")
  if not (s and loop) then return nil end
  local targets = {}
  for _, k in ipairs({ "double", "hp_up", "atk_up", "def_up", "spe_up", "sat_up", "sdf_up" }) do
    local t = x:symbol("GiveBattleEVs.item_" .. k)
    if t then targets[t.address] = k end
  end
  local stat = { hp_up = 1, atk_up = 2, def_up = 3, spe_up = 4, sat_up = 5, sdf_up = 6 }
  local out = { power = {} }
  for at = s.address, loop.address - 5 do
    if x.rom:byte(s.bank, at) == 0xFE and x.rom:byte(s.bank, at + 2) == 0xCC then
      local k = targets[x.rom:word(s.bank, at + 3)]
      local effect = x.rom:byte(s.bank, at + 1)
      if k == "double" then out.double = effect
      elseif k and stat[k] then out.power[effect] = stat[k] end
    end
  end
  if not out.double and not next(out.power) then return nil end
  return out
end

local function statNames(x, charmap)
  local out = {}
  for i, k in ipairs({ "health", "attack", "defense", "speed", "sp_atk", "sp_def" }) do
    local s = x:symbol("StatStrings." .. k)
    if not s then return nil end
    out[i] = glyphs(x, s.bank, s.address, 16, charmap)
    if not out[i] then return nil end
  end
  return out
end

local function hyper(x, charmap)
  local h = {}
  local loop = x:symbol("Special_HyperTrain.loop")
  local notModern = x:symbol("Special_HyperTrain.not_modern_evs")
  if not (loop and notModern) then return nil end
  -- MODERN: `ld a, MON_LEVEL / call GetPartyParamLocationAndValue / cp n /
  -- jr nc, .allow_hyper_training`
  for at = loop.address, notModern.address - 3 do
    if x.rom:byte(loop.bank, at) == 0xFE and x.rom:byte(loop.bank, at + 2) == 0x30 then
      h.minLevel = x.rom:byte(loop.bank, at + 1)
    end
  end
  if not h.minLevel then return nil end
  -- the 2D menu: MenuHeader (flags, y1, x1, y2, x2, dw MenuData), MenuData
  -- (flags, dn rows/cols, spacing, dba strings)
  local hdr = x:symbol("Special_HyperTrain.MenuHeader")
  local strs = x:symbol("Special_HyperTrain.Strings")
  if hdr and strs then
    local b = x.rom:bytes(hdr.bank, hdr.address, 7)
    local dataAt = b[6] + b[7] * 256
    local md = x.rom:bytes(hdr.bank, dataAt, 6)
    local rows, cols = math.floor(md[2] / 16), md[2] % 16
    if rows >= 1 and cols >= 1 and rows * cols <= 12
       and md[4] == strs.bank and md[5] + md[6] * 256 == strs.address then
      local labels, at = {}, strs.address
      for i = 1, rows * cols do
        local t = {}
        for _ = 1, 12 do
          local c = x.rom:byte(strs.bank, at)
          at = at + 1
          if c == 0x53 or c == 0x50 then break end
          t[#t + 1] = c
        end
        local ok, s = pcall(x.gen2GlyphBytes, x, t, charmap)
        labels[i] = ok and s or nil
      end
      h.menu = { y1 = b[2], x1 = b[3], y2 = b[4], x2 = b[5], rows = rows, cols = cols,
                 spacing = md[3], labels = labels }
    end
  end
  h.texts = {}
  for key, name in pairs({ which = "TrainWhichStat", egg = "TextCantTrainEgg", levels = "TextNotEnoughLevels",
                           effort = "TextNotMaxEffort", already = "TextAlreadyHypedUp" }) do
    local s = x:symbol("Special_HyperTrain." .. name)
    if s then
      local ok, t = pcall(x.decodeGen2TextAt, x, s.bank, s.address, charmap, true)
      if ok and type(t) == "string" and t ~= "" then h.texts[key] = t end
    end
  end
  return h
end

function M.extend(x)
  local out = {}
  local charmap
  pcall(function() charmap = x:readSourceTable("charmap") end)
  local ok, v = pcall(options, x)
  if not (ok and v and v.initial and v.initial2) then return nil end
  out.options = v
  ok, v = pcall(evYields, x)
  if not (ok and v) then return nil end
  out.evYield = v
  ok, v = pcall(legendary, x)
  if ok and v then out.legendary = v end
  ok, v = pcall(trainerClasses, x)
  if ok and v then out.trainerClass = v end
  ok, v = pcall(evItems, x)
  if ok and v then out.evItems = v end
  ok, v = pcall(statNames, x, charmap)
  if ok and v then out.statNames = v end
  ok, v = pcall(hyper, x, charmap)
  if ok and v then out.hyper = v end
  return out
end

function M.register(objects)
  objects.extenders[#objects.extenders + 1] = function(x)
    local out = M.extend(x)
    return "stats110", out
  end
end

-- ReadTrainerParty's per-mon overrides: WriteTrainerDVs copies DVSpreads row
-- n (three bytes), WriteTrainerEVs EVSpreads row n (six bytes); the
-- personality byte is taken as written.  Answers the rows, or nil.
function M.dvSpread(x, index)
  local s = x:symbol("DVSpreads")
  if not s then return nil end
  local ok, b = pcall(function() return x.rom:bytes(s.bank, s.address + index * 3, 3) end)
  return ok and type(b) == "table" and #b == 3 and b or nil
end

function M.evSpread(x, index)
  local s = x:symbol("EVSpreads")
  if not s then return nil end
  local ok, b = pcall(function() return x.rom:bytes(s.bank, s.address + index * 6, 6) end)
  return ok and type(b) == "table" and #b == 6 and b or nil
end

return M
