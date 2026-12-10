-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 109: THE DEATH COUNTERS AND THE CREDITS' QUEST HISTORY.
--
-- The cartridge keeps 16 halfwords in the save file at 0x020023CE (traced
-- with the r109 kit py109): 0..13 one per dungeon (cur_palace_index_x2 / 2),
-- 14 the running counter (0x020023EA, death_var4), 15 the total (0x020023EC,
-- 0xFFFF until the game is beaten).
--
--   * A DEATH (the game-over module's save / continue step, 0x080B1388): when
--     the total is still 0xFFFF the counter goes up by one, capped at 999
--     (`ldr r1, =0x03E60000` / `ldr r3, =0x3E7`); a fairy's revival never
--     gets there.
--   * SaveDeathCount (0x08075AB4): entry[cur_palace_index_x2 / 2] = the
--     counter (an assignment), then the counter is cleared unless the palace
--     is 8 (`cmp r2, #8`: Agahnim's tower keeps it). Called by
--     PrepDungeonExit (the pendant's receipt, the crystal maiden, Agahnim,
--     RoomTag_Agahnim) and by Zelda (0x080F4312 when she follows from her
--     cell, 0x080F43B4 in the sanctuary).
--   * THE ENDING (0x080B8B08): entry 4 = 0, entry 13 += the counter, the
--     total = entry 13 + entries 12 .. 0, capped at 999 after each add.
--   * THE QUEST HISTORY (Credits_AddNextAttribution 0x080BB340, the English
--     case): a counter +0x2C36 starts at 0; when it is odd, or when the next
--     line's pointer is kRows[i / 2] (`ldr r1, =0x08197940`), three digit
--     words go after the line at column 0x19 (`movs r3, #0x19`): hundreds,
--     tens, ones of entry kTab[i / 2] / 2 (`ldr r1, =0x081717A4`), from
--     kEnding_Digits (`ldr r2, =0x08197978`) + 10 for the odd (lower) row.
--
-- Every number is read at import ({} -> no counters / digits, as before).
-- The counters live in progress.deaths109 (saved with the file).
-- OURS: SaveDeathCount at Agahnim / RoomTag_Agahnim is not called (entry 4
-- is cleared at the ending, and entry 13's assignment before the ending's add
-- gives the same sum); the port's continue is automatic, so every game over
-- is a death (the cartridge's save-and-quit without a death is not counted
-- either way).

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "deaths109" }

M.CODE = {
  linesLit = 0x080BB424, rowsLit = 0x080BB436, digitsLit = 0x080BB43A, countLit = 0x080BB440,
  col = 0x080BB444,                       -- movs r3, #0x19 (the digits' column)
  tabLit = 0x080BB678, baseLit = 0x080BB688,
  half = 0x080BB698, hundred = 0x080BB6A0, ten = 0x080BB6BA,   -- movs r7, #0xa; movs r1, #0x64; movs r1, #0xa
  dTotal = 0x080B1388, dFrozen = 0x080B138C, dCur = 0x080B1392, dCap = 0x080B139C, dCapV = 0x080B13A2,
  sBase = 0x08075AC2, sCur = 0x08075AC6, sKeep = 0x08075ACC,  -- cmp r2, #8
  eZero = 0x080B8B08, eLast = 0x080B8B0C, eCur = 0x080B8B0E, eTotal = 0x080B8B18,
  eLoop = 0x080B8B20, eCap = 0x080B8B22, eCapV = 0x080B8B26,  -- movs r2, #0xc; ldr =0x3E6; ldr =0x3E7
}

local function off(a) return a - 0x08000000 end
local function ldrLit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
-- an 8-bit immediate of the instruction at a whose high byte (opcode + register) is op
local function imm(rom, a, op)
  local h = rom:u16(off(a))
  if band(h, 0xFF00) ~= op then return nil end
  return band(h, 0xFF)
end
local function isPtr(v) return v and v >= 0x08000000 and v < 0x0A000000 end

-- the lines that carry digits: { [R] = { k, half } } by the GBA's counter
function M.digitLines(lines, rows, count)
  local out, i = {}, 0
  for R = 0, count - 1 do
    if band(i, 1) == 1 then
      out[R] = { rshift(i, 1), 1 }; i = i + 1
    else
      local r = rows[rshift(i, 1)]
      if r and lines[R + 1] == r then out[R] = { rshift(i, 1), 0 }; i = i + 1 end
    end
  end
  return out, i
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = {}
  local L = ldrLit(rom, C.linesLit)
  local rowsA, digA, cntA = ldrLit(rom, C.rowsLit), ldrLit(rom, C.digitsLit), ldrLit(rom, C.countLit)
  local tabA, base = ldrLit(rom, C.tabLit), ldrLit(rom, C.baseLit)
  t.col, t.half = imm(rom, C.col, 0x2300), imm(rom, C.half, 0x2700)   -- movs r3 / movs r7
  local h100, h10 = imm(rom, C.hundred, 0x2100), imm(rom, C.ten, 0x2100)
  local total, cur = ldrLit(rom, C.dTotal), ldrLit(rom, C.dCur)
  t.frozen = ldrLit(rom, C.dFrozen)
  local cap, capV = ldrLit(rom, C.dCap), ldrLit(rom, C.dCapV)
  local keep = imm(rom, C.sKeep, 0x2A00)
  local zero, last = ldrLit(rom, C.eZero), ldrLit(rom, C.eLast)
  local loop, eCap, eCapV = imm(rom, C.eLoop, 0x2200), ldrLit(rom, C.eCap), ldrLit(rom, C.eCapV)
  local ok = isPtr(L) and isPtr(rowsA) and isPtr(digA) and isPtr(cntA) and isPtr(tabA) and base and t.col and t.half
             and h100 == 100 and h10 == 10 and total and cur and t.frozen and cap and capV and keep and zero and last and loop
             and eCap and eCapV
             and ldrLit(rom, C.sBase) == base and ldrLit(rom, C.sCur) == cur
             and ldrLit(rom, C.eCur) == cur and ldrLit(rom, C.eTotal) == total
             and capV == rshift(cap, 16) + 1 and eCapV == capV and eCap == capV - 1
             and total > cur and cur > base and band(total - base, 1) == 0
  if ok then
    t.n = (total - base) / 2 + 1
    t.cur, t.total = (cur - base) / 2, (total - base) / 2
    t.zero, t.last, t.loop = (zero - base) / 2, (last - base) / 2, loop
    t.cap, t.keep = capV, keep
    ok = t.n <= 32 and t.zero >= 0 and t.last == loop + 1 and t.last < t.cur and t.zero < t.last
  end
  if ok then
    t.lineCount = rom:u32(off(cntA))
    ok = t.lineCount > 0 and t.lineCount < 1024
  end
  if ok then
    local lines = {}
    for i = 0, t.lineCount do lines[i] = rom:u32(off(L) + i * 4) end
    local known = {}
    for i = 0, t.lineCount - 1 do known[lines[i]] = true end
    local rows = {}
    for k = 0, 31 do
      local v = rom:u32(off(rowsA) + k * 4)
      if not known[v] then break end
      rows[k] = v
    end
    t.rows = #rows + (rows[0] and 1 or 0)
    t.tab = {}
    for k = 0, t.rows - 1 do t.tab[k] = rom:u8(off(tabA) + k) end
    t.digits = {}
    for d = 0, 19 do t.digits[d] = rom:u16(off(digA) + d * 2) end
    local dl, i = M.digitLines(lines, rows, t.lineCount)
    t.lines = dl
    ok = t.rows > 0 and i == t.rows * 2
    for k = 0, t.rows - 1 do ok = ok and band(t.tab[k], 1) == 0 and rshift(t.tab[k], 1) < t.n end
  end
  check(ok and true or false, "deaths109: the death counters (death, SaveDeathCount, the ending's sum) and the quest history's digits")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.lines and t
end
M.T = T

-- the 16 halfwords (1-based), made on first use: zeros, the total frozen
function M.state(game, t)
  t = t or T(game)
  if not t or not game.progress then return nil end
  local s = game.progress.deaths109
  if type(s) ~= "table" or #s ~= t.n then
    s = {}
    for i = 1, t.n do s[i] = 0 end
    s[t.total + 1] = t.frozen
    game.progress.deaths109 = s
  end
  return s
end

-- a death (not revived)
function M.died(game)
  local t = T(game)
  local s = t and M.state(game, t)
  if not s or s[t.total + 1] ~= t.frozen then return false end
  local v = band(s[t.cur + 1] + 1, 0xFFFF)
  if v > t.cap - 1 then v = t.cap end
  s[t.cur + 1] = v
  game.deaths109 = (game.deaths109 or 0) + 1
  return true
end

-- SaveDeathCount for cur_palace_index_x2 = palace (0xFF: outside a palace, nothing)
function M.saveCount(game, palace)
  local t = T(game)
  local s = t and M.state(game, t)
  if not s or not palace or palace == 0xFF then return false end
  local e = rshift(palace, 1)
  if e >= t.n then return false end
  s[e + 1] = s[t.cur + 1]
  if palace ~= t.keep then s[t.cur + 1] = 0 end
  game.deathSaves109 = (game.deathSaves109 or 0) + 1
  return true
end

-- the ending's sum
function M.ending(game)
  local t = T(game)
  local s = t and M.state(game, t)
  if not s then return false end
  s[t.zero + 1] = 0
  s[t.last + 1] = band(s[t.last + 1] + s[t.cur + 1], 0xFFFF)
  local tot = s[t.last + 1]
  for i = t.loop, 0, -1 do
    tot = band(tot + s[i + 1], 0xFFFF)
    if tot > t.cap - 1 then tot = t.cap end
  end
  s[t.total + 1] = tot
  game.deathSums109 = (game.deathSums109 or 0) + 1
  return true
end

-- the three digit words of a history line R (nil: none)
function M.words(game, R)
  local t = T(game)
  local d = t and t.lines[R]
  if not d then return nil end
  local s = M.state(game, t)
  local e = rshift(t.tab[d[1]] or 0, 1)
  local v = s and s[e + 1] or 0
  local h = d[2] == 1 and t.half or 0
  local a, b, c = t.digits[math.floor(v / 100) + h], t.digits[math.floor(v / 10) % 10 + h], t.digits[v % 10 + h]
  if not (a and b and c) then return nil end
  return { a, b, c }, v
end

local function palaceOf(game)
  local ent = game.interior and game.interior.entrance
  return ent and ent.palace or 0xFF
end
M.palaceOf = palaceOf

local function prizeCount(p)
  local n = 0
  for _ in pairs(p and p.prizes or {}) do n = n + 1 end
  return n
end

function M.drawDigits(game, e)
  local t = T(game)
  local R8 = require("src.zelda.alttp.Roll108")
  local E104 = require("src.zelda.alttp.Ending104")
  local t8, t4 = R8.T(game), E104.T(game)
  if not (t and t8 and t4) then return end
  for _, q in ipairs(R8.lines(t8, e.scroll or 0, t4.creditCount or 0)) do
    local w, v = M.words(game, q[1])
    if w then
      local im = E104.rowImage(t4, "d109_" .. q[1] .. "_" .. v, w)
      if im then love.graphics.draw(im, t.col * 8, q[2]) end
      game.digitDraws109 = (game.digitDraws109 or 0) + 1
    end
  end
end

function M.install(G)
  if G.deaths109Installed then return end
  G.deaths109Installed = true
  local go0 = G.updateGameOver
  if go0 then
    function G:updateGameOver(...)
      local go = self.gameOver
      local last = go and (go.t or 0) + 1 >= (G.GAMEOVER_FRAMES or 96)
      local r = go0(self, ...)
      if last and not self.gameOver and not M.disabled then M.died(self) end
      return r
    end
  end
  local up0 = G.update
  function G:update(dt)
    local p = self.progress
    local z0, n0 = p and p.zelda or 0, prizeCount(p)
    local pal = palaceOf(self)
    local p0 = p
    local r = up0(self, dt)
    p = self.progress
    if p and p == p0 and not M.disabled and T(self) then
      local z1, n1 = p.zelda or 0, prizeCount(p)
      -- Zelda follows from her cell (0x080F4312) / reaches the sanctuary (0x080F43B4)
      if z1 ~= z0 and (z1 == 1 or z1 == 2) then M.saveCount(self, pal) end
      -- PrepDungeonExit: a pendant's receipt / a crystal
      if n1 > n0 then M.saveCount(self, pal) end
    end
    return r
  end
  local E27 = require("src.zelda.alttp.Ending27")
  local st0 = E27.startTriforce
  if st0 then
    function E27.startTriforce(game, ...)
      if not M.disabled then pcall(M.ending, game) end
      return st0(game, ...)
    end
  end
  local R8 = require("src.zelda.alttp.Roll108")
  local dr0 = R8.drawRoll
  R8.drawRoll = function(game, e)
    local r = dr0(game, e)
    if r and not M.disabled and T(game) then pcall(M.drawDigits, game, e) end
    return r
  end
end

return M
