-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 119: two more readers for field.gen2RomTables (registered
-- into src/import/Gen2RomTables.lua's `readers`), each walking the routine
-- that does the work.  A cartridge laid out another way contributes nothing
-- and the runtime keeps its old behaviour.  Nothing here holds cartridge
-- data.
--
--   jumpRoam   JumpRoamMon's pick: `call Random / and m` and, where the
--              table is shorter than the mask, `cp n / jr nc` (the retry) --
--              the number of RoamMaps rows a jump draws from.  `continue` is
--              set when Continue far-calls JumpRoamMons or the Continue map
--              setup script runs its MapSetupCommands row; `setups` names the
--              other MapSetupScript_* that run it (Fly, Teleport).
--   roamLoad   LoadEnemyMon's roaming arm: the roamer's stored HP checked
--              (`ld a, [hl] / and a` -- one byte -- or `ld a, [hl+] / or
--              [hl]` -- two) and then ONLY its low byte copied into the
--              enemy's HP (`jr z / ld a, [hl] / ld [wEnemyMonHP + 1], a`), the
--              high byte being the freshly computed maximum's.  `dvs` when the
--              same arm keeps the DVs it rolled on the first meeting (`push
--              af` straight after that check).
local M = {}

local function byte(x, bank, a)
  local ok, v = pcall(function() return x.rom:byte(bank, a) end)
  return ok and v or nil
end
local function word(x, bank, a)
  local lo, hi = byte(x, bank, a), byte(x, bank, a + 1)
  return lo and hi and lo + hi * 256 or nil
end

local function jumpRoam(x)
  local one, all = x:symbol("JumpRoamMon"), x:symbol("JumpRoamMons")
  if not (one and all) then return nil end
  local out
  for i = 0, 12 do
    if byte(x, one.bank, one.address + i) == 0xE6 then
      local m = byte(x, one.bank, one.address + i + 1)
      out = { count = m + 1 }
      if byte(x, one.bank, one.address + i + 2) == 0xFE and byte(x, one.bank, one.address + i + 4) == 0x30 then
        out.count = byte(x, one.bank, one.address + i + 3)
      end
      break
    end
  end
  if not (out and out.count and out.count > 0 and out.count <= 64) then return nil end
  -- Continue: `farcall JumpRoamMons` among its first instructions
  local c = x:symbol("Continue")
  if c then
    local lo, hi = all.address % 256, math.floor(all.address / 256)
    for i = 0, 0xC0 do
      if byte(x, c.bank, c.address + i) == lo and byte(x, c.bank, c.address + i + 1) == hi then
        out.continue = true
        break
      end
    end
  end
  -- the map setup scripts that run the command
  local cmds = x:symbol("MapSetupCommands")
  if cmds then
    local setups = {}
    for name, loc in pairs(x.symbols or {}) do
      local kind = type(name) == "string" and name:match("^MapSetupScript_(%a+)$")
      if kind and type(loc) == "table" and tonumber(loc[1]) == cmds.bank then
        local p = tonumber(loc[2])
        for _ = 1, 64 do
          local op = byte(x, cmds.bank, p)
          if not op or op == 0xFF then break end
          local e = cmds.address + op * 3
          local eb, ea = byte(x, cmds.bank, e), word(x, cmds.bank, e + 1)
          if not (eb and ea) then break end
          if eb % 0x80 == all.bank and ea == all.address then setups[kind:lower()] = true end
          p = p + (eb >= 0x80 and 2 or 1)
        end
      end
    end
    if setups.continue then out.continue = true end
    setups.continue = nil
    if next(setups) then out.setups = setups end
  end
  return out
end

local function roamLoad(x)
  local s = x:symbol("LoadEnemyMon")
  if not s then return nil end
  local dvs = false
  for i = 0, 0x300 do
    local a = s.address + i
    local b0, b1, b2 = byte(x, s.bank, a), byte(x, s.bank, a + 1), byte(x, s.bank, a + 2)
    if not b0 then return nil end
    -- the DV arm: the HP check kept on the stack (`push af`)
    if ((b0 == 0x7E and b1 == 0xA7) or (b0 == 0x2A and b1 == 0xB6)) and b2 == 0xF5 then dvs = true end
    local width = (b0 == 0x7E and b1 == 0xA7 and 1) or (b0 == 0x2A and b1 == 0xB6 and 2) or nil
    if width and b2 == 0x28 and byte(x, s.bank, a + 4) == 0x7E and byte(x, s.bank, a + 5) == 0xEA then
      return { width = width, lowByte = true, dvs = dvs or nil }
    end
  end
  return nil
end

-- MonMenuOptions: `db category, item, value` to $FF; category 0 rows are the
-- field moves the party menu may offer (value = the move's number)
local function fieldMoves(x)
  local s = x:symbol("MonMenuOptions")
  if not s then return nil end
  local out = {}
  for i = 0, 47 do
    local cat = byte(x, s.bank, s.address + i * 3)
    if not cat or cat == 0xFF then break end
    if cat == 0 then out[#out + 1] = byte(x, s.bank, s.address + i * 3 + 2) end
  end
  return #out > 0 and out or nil
end

function M.register(T)
  T.readers.jumpRoam = jumpRoam
  T.readers.roamLoad = roamLoad
  T.readers.fieldMoves = fieldMoves
end

return M
