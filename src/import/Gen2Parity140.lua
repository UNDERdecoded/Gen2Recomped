-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 140: THE BATTLE HUD, read off the player's ROM
-- (field.gen2RomTables.hud140).
--
-- EVERY GAME
--   gender     PrintPlayerHUD / DrawEnemyHUD's GetGender arm
--              (`ld a, $7F / jr c / ld a, male / jr nz / ld a, female` or
--              Polished's `inc a`), then `ld hl, coord / ld [hl], a`
--   level      the tilemap `ld hl` the routine hands PrintLevel, and whether
--              a genderless mon moves it one tile left (`cp $7F / jr nz /
--              dec hl`)
--   status     where the status string goes (the `ld hl` before the level's
--              one when that is not the gender cell, else the level cell)
-- POLISHED (hud140.polished) -- its HUD is its own design:
--   sheet      _LoadFontsBattleExtra's `ld hl, gfx / ld de, vram / ld bc,
--              bank:count / call DecompressRequest2bpp`, kept as 2bpp with
--              its shades (the fill is shade 2; the old ink-only cut drew the
--              whole bar in black)
--   bar        DrawBattleHPBar's label pair, empty / full / partial base /
--              end tiles; DrawPlayerHP's tile count, number offset
--              (`ld bc, n / add hl, bc`), PrintNum digits and the slash glyph
--              written between the two numbers
--   exp        PlaceExpBar's tile count, full / partial / empty tiles (filled
--              left to right, `ld [hl+], a`)
--   cells      name, level, gender, shiny, status icon, HP bar, exp bar and
--              the fixed tiles DrawPlayerHUD writes (the XP label, its end)
--   icons      StatusIconGFX / EnemyStatusIconGFX (two tiles per index), the
--              index order off GetStatusConditionIndex's labels, the colours
--              off StatusIconPals and the shade each side's palette write
--              lands on (wBGPals1 offset)
--   borders    the party-icon HUD borders (four tiles, start, step) and
--              PlaceHUDBorderTiles' run length
-- Nothing here holds cartridge data; opcode values are the SM83 ISA.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym
local find = require("src.import.Gen2Parity137")._find

local M = {}

local function w(c, i) return c[i] + c[i + 1] * 256 end
local function lohi(v) return v % 256, math.floor(v / 256) end

local function hex(list, from, n)
  local out = {}
  for i = from, from + n - 1 do out[#out + 1] = string.format("%02x", list[i] or 0) end
  return table.concat(out)
end

local function rgb(c)
  local r, g, b = c % 32, math.floor(c / 32) % 32, math.floor(c / 1024) % 32
  return { math.floor(r * 255 / 31 + 0.5), math.floor(g * 255 / 31 + 0.5), math.floor(b * 255 / 31 + 0.5) }
end

-- wTilemap (Prism does not name it: ClearTileMapNoDelay's `ld hl, map /
-- ld bc, 360`, as round 139 reads it)
local function tileMapBase(x)
  if x._tm140 ~= nil then return x._tm140 or nil end
  x._tm140 = false
  local tm = sym(x, "wTilemap", "wTileMap")
  if tm then x._tm140 = tm.address return tm.address end
  local c = sym(x, "ClearTileMapNoDelay", "ClearTilemapNoDelay", "ClearTileMap", "ClearTilemap")
  if not c then return nil end
  -- `ld hl, map / [ld a, " "] / ld bc, 360`
  local p, cc = find(x, c.bank, c.address, 12, { 0x21, false, false, 0x01, 0x68, 0x01 })
  if not p then p, cc = find(x, c.bank, c.address, 12, { 0x21, false, false, 0x3E, false, 0x01, 0x68, 0x01 }) end
  if p then x._tm140 = w(cc, 1) end
  return x._tm140 or nil
end

local function cellOf(x, addr)
  local base = tileMapBase(x)
  if not (base and addr) then return nil end
  local d = addr - base
  if d < 0 or d >= 360 then return nil end
  return { x = d % 20, y = math.floor(d / 20) }
end

-- every `ld hl, <tilemap>` in [a, a + span): { pc, cell }
local function tilemapLoads(x, bank, a, span)
  local out = {}
  for p = a, a + span - 1 do
    if byte(x, bank, p) == 0x21 then
      local v = word(x, bank, p + 1)
      local c = v and cellOf(x, v)
      if c then out[#out + 1] = { pc = p, cell = c } end
    end
  end
  return out
end

-- the routine's end: its first `ret` / `jp` / `jr` at depth 0 is not reliable
-- (they branch inside), so the span is to the next label of the same family
local function spanOf(x, s, cap)
  return cap or 0xA0
end

-- the gender arm: male / female codes and the cell
local function genderArm(x, bank, a, span)
  for p = a, a + span - 1 do
    if byte(x, bank, p) == 0x3E and byte(x, bank, p + 1) == 0x7F and byte(x, bank, p + 2) == 0x38
       and byte(x, bank, p + 4) == 0x3E and byte(x, bank, p + 6) == 0x20 then
      local male = byte(x, bank, p + 5)
      local q = p + 8
      local female
      if byte(x, bank, q) == 0x3E then female = byte(x, bank, q + 1) q = q + 2
      elseif byte(x, bank, q) == 0x3C then female = (male + 1) % 256 q = q + 1 end
      if female then
        for r = q, q + 4 do
          if byte(x, bank, r) == 0x21 and byte(x, bank, r + 3) == 0x77 then
            local c = cellOf(x, word(x, bank, r + 1))
            if c then return { male = male, female = female, blank = 0x7F, cell = c, pc = r } end
          end
        end
      end
    end
  end
  return nil
end

-- the PrintLevel the routine reaches (call or jp), the tilemap `ld hl` it is
-- handed, the genderless shift and the status cell
local function levelArm(x, bank, a, span, gender)
  local pl = sym(x, "PrintLevel")
  if not pl then return nil end
  local lo, hi = lohi(pl.address)
  local at
  for p = a, a + span - 1 do
    local op = byte(x, bank, p)
    if (op == 0xCD or op == 0xC3) and byte(x, bank, p + 1) == lo and byte(x, bank, p + 2) == hi then at = p break end
  end
  if not at then return nil end
  local loads = tilemapLoads(x, bank, a, at - a)
  if #loads == 0 then return nil end
  local lv = loads[#loads]
  local out = { cell = lv.cell }
  -- `cp $7F / jr nz, +1 / dec hl` between the load and the call
  if find(x, bank, lv.pc, at - lv.pc, { 0xFE, 0x7F, 0x20, 0x01, 0x2B }) then out.genderlessShift = -1 end
  local before = loads[#loads - 1]
  if before and not (gender and before.pc == gender.pc) and before.pc > (gender and gender.pc or 0) then
    out.status = before.cell
  else
    out.status = lv.cell
  end
  return out
end

-- the name: a tilemap `ld hl` whose PlaceString (call or Polished's rst $30)
-- follows within a few bytes
local function nameArm(x, bank, a, span)
  local ps = sym(x, "PlaceString")
  local lo, hi = 0, 0
  if ps then lo, hi = lohi(ps.address) end
  for _, l in ipairs(tilemapLoads(x, bank, a, span)) do
    for p = l.pc + 3, l.pc + 12 do
      local op = byte(x, bank, p)
      if (op == 0xCD and byte(x, bank, p + 1) == lo and byte(x, bank, p + 2) == hi)
         or (op == 0xF7 and x.version == "polishedcrystal") then
        -- Polished: `ld a, [nick + 9] / cp "@" / jr z, +1 / dec hl` -- a
        -- ten-letter name starts one tile left
        local long = find(x, bank, l.pc + 3, p - l.pc - 3, { 0xFE, 0x53, 0x28, 0x01, 0x2B }) and -1 or nil
        return l.cell, long
      end
    end
  end
  return nil
end

-- the HP bar the routine draws: `ld hl, coord / [ld b, n] / call|jp
-- DrawBattleHPBar`, and whether the bar routine puts a bracket tile in front
-- of the "HP" label (Prism: `ld a, $70 / add b / add b / ld [hl+], a`)
local function barArm(x, bank, a, span)
  local db = sym(x, "DrawBattleHPBar")
  if not db then return nil end
  local lo, hi = lohi(db.address)
  for _, l in ipairs(tilemapLoads(x, bank, a, span)) do
    local p = l.pc + 3
    if byte(x, bank, p) == 0x06 then p = p + 2 end
    local op = byte(x, bank, p)
    if (op == 0xCD or op == 0xC3) and byte(x, bank, p + 1) == lo and byte(x, bank, p + 2) == hi then
      local lead = 0
      local r = sym(x, "_DrawBattleHPBar") or db
      if find(x, r.bank, r.address, 12, { 0x3E, false, 0x80, 0x80, 0x22 }) then lead = 1 end
      return l.cell, lead
    end
  end
  return nil
end

local function side(x, wantBar, ...)
  local s = sym(x, ...)
  if not s then return nil end
  local span = 0xA0
  local out = { gender = genderArm(x, s.bank, s.address, span) }
  local lv = levelArm(x, s.bank, s.address, span, out.gender)
  if lv then out.level, out.status, out.genderlessShift = lv.cell, lv.status, lv.genderlessShift end
  out.name, out.longNameShift = nameArm(x, s.bank, s.address, span)
  -- the foe's bar only: PrintPlayerHUD hands its bar to DrawPlayerHP, and a
  -- long scan from it runs on into DrawEnemyHUD
  if wantBar then out.bar, out.barLead = barArm(x, s.bank, s.address, 0x120) end
  if out.gender then out.gender.pc = nil end
  return next(out) and out or nil
end

-- ------------------------------------------------------------ Polished
local function sheet(x)
  local s, dr = sym(x, "_LoadFontsBattleExtra"), sym(x, "DecompressRequest2bpp")
  if not (s and dr) then return nil end
  local dl, dh = lohi(dr.address)
  local p, c = find(x, s.bank, s.address, 8, { 0x21, false, false, 0x11, false, false, 0x01, false, false, 0xCD, dl, dh })
  if not p then return nil end
  local src, vram, count, bank = w(c, 1), w(c, 3), c[5], c[6]
  if vram < 0x9000 or count < 1 or count > 64 then return nil end
  local ok, raw = pcall(x.gen2LzAt, x, bank, src)
  if not (ok and type(raw) == "table" and #raw >= count * 16) then return nil end
  return { base = math.floor((vram - 0x9000) / 16), count = count, gfx = hex(raw, 1, count * 16) }
end

local function hpBar(x)
  local b, dp = sym(x, "DrawBattleHPBar"), sym(x, "DrawPlayerHP")
  if not (b and dp) then return nil end
  local out = {}
  local p, c = find(x, b.bank, b.address, 8, { 0x3E, false, 0x22, 0x3C, 0x22, 0xE5, 0x3C })
  if not p then return nil end
  out.label = { c[1], c[1] + 1 }
  out.empty = c[1] + 2
  local p2, c2 = find(x, b.bank, p, 0x20, { 0x36, false, 0xE1 })
  local p3, c3 = find(x, b.bank, p, 0x30, { 0xD6, 0x08, 0x38, false, 0x5F, 0x3E, false })
  local p4, c4 = find(x, b.bank, p, 0x40, { 0x3E, false, 0x83, 0x77 })
  if not (p2 and p3 and p4) then return nil end
  out.endTile, out.full, out.partial = c2[1], c3[2], c4[1]
  local p5, c5 = find(x, dp.bank, dp.address, 0x30, { 0x3E, false, 0x57 })
  out.tiles = p5 and c5[1] or nil
  local p6, c6 = find(x, dp.bank, dp.address, 0x50, { 0x01, false, false, 0x09 })
  if p6 then out.numOffset = w(c6, 1) end
  local pn = sym(x, "PrintNum")
  if pn then
    local nl, nh = lohi(pn.address)
    local p7, c7 = find(x, dp.bank, dp.address, 0x70, { 0x01, false, false, 0xCD, nl, nh, 0x3E, false, 0x22 })
    if p7 then out.digits, out.numBytes, out.slash = c7[1], c7[2], c7[3] end
  end
  if not (out.tiles and out.numOffset and out.slash) then return nil end
  return out
end

local function expBar(x)
  local s = sym(x, "PlaceExpBar")
  if not s then return nil end
  local p1, c1 = find(x, s.bank, s.address, 4, { 0x0E, false })
  local p2, c2 = find(x, s.bank, s.address, 0x20, { 0xD6, 0x08, 0x38, false, 0x47, 0x3E, false, 0x22 })
  local p3, c3 = find(x, s.bank, s.address, 0x30, { 0xC6, 0x08, 0x28, false, 0xC6, false })
  local p4, c4 = find(x, s.bank, s.address, 0x30, { 0x3E, false, 0x22, 0x3E, false, 0x0D })
  if not (p1 and p2 and p3 and p4) then return nil end
  return { tiles = c1[1], full = c2[2], partial = c3[2], empty = c4[1], leftToRight = true }
end

-- DrawPlayerHUD's own writes
local function playerCells(x)
  local s = sym(x, "DrawPlayerHUD")
  local fe = sym(x, "FillInExpBar")
  if not (s and fe) then return nil end
  local out = { fixed = {} }
  local el, eh = lohi(fe.address)
  for _, l in ipairs(tilemapLoads(x, s.bank, s.address, 0x60)) do
    local p = l.pc + 3
    local op = byte(x, s.bank, p)
    if op == 0x36 then
      out.fixed[#out.fixed + 1] = { x = l.cell.x, y = l.cell.y, code = byte(x, s.bank, p + 1) }
    elseif op == 0x3E and byte(x, s.bank, p + 2) == 0x22 and byte(x, s.bank, p + 3) == 0x36 then
      local a1, a2 = byte(x, s.bank, p + 1), byte(x, s.bank, p + 4)
      -- the pair after the status-icon load is the icon's two tiles
      local prev = byte(x, s.bank, l.pc - 4)
      if prev == 0xD7 then
        out.statusIcon = { x = l.cell.x, y = l.cell.y, tiles = { a1, a2 } }
      else
        out.fixed[#out.fixed + 1] = { x = l.cell.x, y = l.cell.y, code = a1 }
        out.fixed[#out.fixed + 1] = { x = l.cell.x + 1, y = l.cell.y, code = a2 }
      end
    elseif op == 0xAF or op == 0x06 then
      -- `ld hl, bar / xor a / ld [wMonType], a / predef DrawPlayerHP`
      if not out.bar then out.bar = l.cell end
    end
    for q = l.pc + 3, l.pc + 12 do
      if byte(x, s.bank, q) == 0xCD and byte(x, s.bank, q + 1) == el and byte(x, s.bank, q + 2) == eh then
        out.exp = l.cell
        break
      end
    end
  end
  -- ClearPlayerHUD's blanked cells are not HUD tiles; DrawPlayerHUD writes
  -- every fixed tile itself
  return (out.bar and out.exp) and out or nil
end

local function enemyCells(x)
  local s, db = sym(x, "DrawEnemyHUD"), sym(x, "DrawBattleHPBar")
  if not (s and db) then return nil end
  local out = {}
  local bl, bh = lohi(db.address)
  for _, l in ipairs(tilemapLoads(x, s.bank, s.address, 0x100)) do
    local p = l.pc + 3
    if byte(x, s.bank, p) == 0xCD and byte(x, s.bank, p + 1) == bl and byte(x, s.bank, p + 2) == bh then
      out.bar = l.cell
    elseif byte(x, s.bank, p) == 0x3E and byte(x, s.bank, p + 2) == 0x22 and byte(x, s.bank, p + 3) == 0x36
       and byte(x, s.bank, l.pc - 4) == 0xD7 then
      out.statusIcon = { x = l.cell.x, y = l.cell.y, tiles = { byte(x, s.bank, p + 1), byte(x, s.bank, p + 4) } }
    end
  end
  return out.bar and out or nil
end

-- `ld a, code / ld hl, coord / ld [hl], a` after CheckShininess
local function shinyCell(x, name)
  local s = sym(x, name)
  if not s then return nil end
  local p, c = find(x, s.bank, s.address, 0x80, { 0x3E, false, 0x21, false, false, 0x77 })
  if not p then return nil end
  local cell = cellOf(x, w(c, 2))
  return cell and { x = cell.x, y = cell.y, code = c[1] } or nil
end

local function caughtCell(x)
  local s = sym(x, "DrawEnemyHUDBorder")
  if not s then return nil end
  local p, c = find(x, s.bank, s.address, 0x30, { 0x21, false, false, 0x36, false, 0xC9 })
  if not p then return nil end
  local cell = cellOf(x, w(c, 1))
  return cell and { x = cell.x, y = cell.y, code = c[3] } or nil
end

local function lvGlyph(x)
  local s = sym(x, "PrintLevel")
  if not s then return nil end
  local op = byte(x, s.bank, s.address)
  if op == 0x3E and byte(x, s.bank, s.address + 2) == 0x22 then return byte(x, s.bank, s.address + 1) end
  return nil
end

-- StatusIconGFX / EnemyStatusIconGFX through their loaders
local function icons(x)
  local lp, le = sym(x, "LoadPlayerStatusIcon"), sym(x, "LoadEnemyStatusIcon")
  local pp, pe = sym(x, "LoadPlayerStatusIconPalette"), sym(x, "LoadEnemyStatusIconPalette")
  local bg = sym(x, "wBGPals1", "wBGPals")
  if not (lp and le and pp and pe and bg) then return nil end
  local function gfx(s)
    local p, c = find(x, s.bank, s.address, 0x20, { 0x21, false, false, 0x01, 0x20, 0x00 })
    if not p then return nil end
    return s.bank, w(c, 1)
  end
  local function pal(s)
    local p, c = find(x, s.bank, s.address, 0x20, { 0x21, false, false, 0x4F, 0x06, 0x00, 0x09, 0x09, 0x11, false, false })
    if not p then return nil end
    local dest = w(c, 3)
    local off = dest - bg.address
    if off < 0 or off >= 64 then return nil end
    return w(c, 1), math.floor((off % 8) / 2), s.bank
  end
  -- the index order: each GetStatusConditionIndex.<x> label is a run of
  -- `inc a` up to the `ret`
  local gi = sym(x, "GetStatusConditionIndex")
  if not gi then return nil end
  local order = {}
  local max = 0
  for _, k in ipairs({ "psn", "par", "slp", "brn", "frz", "fnt", "tox" }) do
    local l = sym(x, "GetStatusConditionIndex." .. k)
    if l then
      local n = 0
      for p = l.address, l.address + 10 do
        local op = byte(x, l.bank, p)
        if op == 0x3C then n = n + 1 elseif op == 0xC9 then break else n = -1 break end
      end
      if n > 0 then order[k] = n max = math.max(max, n) end
    end
  end
  if max == 0 then return nil end
  local out = { order = order, count = max + 1 }
  local b1, a1 = gfx(lp)
  local b2, a2 = gfx(le)
  if not (a1 and a2) then return nil end
  local function bytes(bank, a, n)
    local t = {}
    for i = 0, n - 1 do t[#t + 1] = byte(x, bank, a + i) or 0 end
    return t
  end
  out.player = hex(bytes(b1, a1, out.count * 32), 1, out.count * 32)
  out.enemy = hex(bytes(b2, a2, out.count * 32), 1, out.count * 32)
  local t1, s1, pb = pal(pp)
  local t2, s2 = pal(pe)
  if not (t1 and t2) then return nil end
  out.playerShade, out.enemyShade = s1, s2
  out.colors = {}
  for i = 0, out.count - 1 do
    local v = word(x, pb, t1 + i * 2)
    out.colors[i] = v and rgb(v) or nil
  end
  return out
end

local function borders(x)
  local pl = sym(x, "PlaceHUDBorderTiles")
  if not pl then return nil end
  local p0, c0 = find(x, pl.bank, pl.address, 8, { 0x06, false })
  local run = p0 and c0[1] or nil
  local out = { run = run }
  local ok = false
  for key, name in pairs({ player = "DrawPlayerPartyIconHUDBorder", enemy = "DrawEnemyPartyIconHUDBorder" }) do
    local s = sym(x, name)
    if s then
      local p, c = find(x, s.bank, s.address, 8, { 0x21, false, false, 0x11, false, false, 0x01, 0x04, 0x00, 0xE7, 0x21, false, false, 0x11, false, false })
      if p then
        local t = w(c, 1)
        local start = cellOf(x, w(c, 5))
        local step = w(c, 7)
        if step >= 0x8000 then step = step - 0x10000 end
        if start then
          out[key] = { x = start.x, y = start.y, step = step,
            tiles = { byte(x, s.bank, t), byte(x, s.bank, t + 1), byte(x, s.bank, t + 2), byte(x, s.bank, t + 3) } }
          ok = true
        end
      end
    end
  end
  return (ok and run) and out or nil
end

local function polished(x)
  local out = {}
  out.sheet = sheet(x)
  out.bar = hpBar(x)
  out.exp = expBar(x)
  out.player = playerCells(x)
  out.enemy = enemyCells(x)
  if not (out.sheet and out.bar and out.exp and out.player and out.enemy) then return nil end
  out.playerShiny = shinyCell(x, "PrintPlayerHUD")
  out.enemyShiny = shinyCell(x, "DrawEnemyHUD")
  out.caught = caughtCell(x)
  out.lv = lvGlyph(x)
  out.icons = icons(x)
  out.borders = borders(x)
  return out
end

-- ------------------------------------------------------------ Polished BTMart
-- (field.gen2RomTables.polishedBT140) mart type 11, BTMart: `call
-- FarReadBTMart / call LoadStandardMenuHeader / ld hl, intro / call
-- MartTextbox / call BTBuyMenu / ld hl, bye / jp MartTextbox`.  Its table is
-- the Marts row the script names, read as `db count / (db item, db points)
-- x count / db -1` (FarReadBTMart's GetFarByte pair); the points are Battle
-- Points (wBattlePoints, BTMartCompareBP / SubtractFunds).  The dialog group
-- row gives how-many / total / short / bag-full / thanks; BTMenuDataHeader_
-- Buy.PrintPointCosts' `ld bc, n / add hl, bc` and PrintNum format place the
-- cost; PlaceBattlePointsTopRight's Textbox and PrintNum place the balance;
-- the two " BP" strings are decoded.
local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

local function text(x, bank, address)
  if not address or address < 0x4000 or address >= 0x8000 then return nil end
  local ok, v = pcall(x.decodeGen2TextAt, x, bank, address, charmap(x), true)
  if ok and type(v) == "string" then
    v = v:gsub("%s+$", "")
    if v ~= "" then return v end
  end
  return nil
end

-- a "@"-terminated string at (bank, address) through the text decoder
local function str(x, bank, address)
  local out = {}
  for i = 0, 20 do
    local c = byte(x, bank, address + i)
    if not c or c == 0x50 or c == 0x53 then break end
    local ok, g = pcall(x.textGlyph, x, charmap(x), c)
    if not (ok and type(g) == "string") or g:find("^{BYTE") then return nil end
    out[#out + 1] = g
  end
  return table.concat(out)
end

local function btMart(x)
  if x.version ~= "polishedcrystal" then return nil end
  local d = sym(x, "OpenMartDialog.dialogs")
  local mtb, marts = sym(x, "MartTextbox"), sym(x, "Marts")
  local fr = sym(x, "FarReadBTMart")
  if not (d and mtb and marts and fr) then return nil end
  -- which dialog is BTMart: the one whose code calls FarReadBTMart first
  local fl, fh = lohi(fr.address)
  local ml, mh = lohi(mtb.address)
  local out
  for t = 0, 20 do
    local p = word(x, d.bank, d.address + t * 2)
    if not p or p < 0x4000 or p >= 0x8000 then break end
    if byte(x, d.bank, p) == 0xCD and byte(x, d.bank, p + 1) == fl and byte(x, d.bank, p + 2) == fh then
      local texts = {}
      for q = p, p + 0x20 do
        if byte(x, d.bank, q) == 0x21 and (byte(x, d.bank, q + 3) == 0xCD or byte(x, d.bank, q + 3) == 0xC3)
           and byte(x, d.bank, q + 4) == ml and byte(x, d.bank, q + 5) == mh then
          texts[#texts + 1] = word(x, d.bank, q + 1)
        end
      end
      if #texts >= 2 then
        out = { type = t, kind = "bp", quantity = "qty", intro = text(x, d.bank, texts[1]),
          comeAgain = text(x, d.bank, texts[#texts]) }
      end
      break
    end
  end
  if not (out and out.intro and out.comeAgain) then return nil end
  local G = require("src.import.Gen2Marts130")
  local ptrs, gkind, gb = G.group(x, out.type)
  if ptrs then
    out.lines = { howMany = text(x, gb, ptrs[1]), final = text(x, gb, ptrs[2]), noMoney = text(x, gb, ptrs[3]),
      packFull = text(x, gb, ptrs[4]), thanks = text(x, gb, ptrs[5]) }
    out.groupKind = gkind
  end
  -- every Marts row that reads as pairs: count, 2 x count bytes, then -1
  out.byIndex = {}
  for i = 0, 80 do
    local p = word(x, marts.bank, marts.address + i * 2)
    if not p or p < 0x4000 or p >= 0x8000 then break end
    local n = byte(x, marts.bank, p)
    if not n or n == 0 or n > 40 then break end
    if byte(x, marts.bank, p + 1 + 2 * n) == 0xFF and byte(x, marts.bank, p + 1 + n) ~= 0xFF then
      local rows = {}
      for k = 0, n - 1 do
        rows[#rows + 1] = { index = byte(x, marts.bank, p + 1 + k * 2), price = byte(x, marts.bank, p + 2 + k * 2) }
      end
      out.byIndex[i] = rows
    end
  end
  if not next(out.byIndex) then return nil end
  -- the cost column and the balance box
  local pc = sym(x, "BTMenuDataHeader_Buy.PrintPointCosts")
  if pc then
    local p, c = find(x, pc.bank, pc.address, 12, { 0x01, false, false, 0x09, 0x01, false, false })
    if p then out.costOffset, out.costDigits = w(c, 1), c[3] % 16 end
    local p2, c2 = find(x, pc.bank, pc.address, 20, { 0x11, false, false, 0xF7 })
    if p2 then out.costSuffix = str(x, pc.bank, w(c2, 1)) end
  end
  local tr = sym(x, "PlaceBattlePointsTopRight")
  if tr then
    local p, c = find(x, tr.bank, tr.address, 4, { 0x21, false, false, 0x01, false, false })
    local p2, c2 = find(x, tr.bank, tr.address, 20, { 0x21, false, false, 0x11, false, false, 0x01, false, false })
    local p3, c3 = find(x, tr.bank, tr.address, 30, { 0x11, false, false, 0xF7 })
    if p and p2 then
      local box, num = cellOf(x, w(c, 1)), cellOf(x, w(c2, 1))
      if box and num then
        -- Textbox: b rows, c columns inside the frame
        out.balance = { box = { x = box.x, y = box.y, rows = c[4], cols = c[3] }, at = num, digits = c2[5] % 16,
          suffix = p3 and str(x, tr.bank, w(c3, 1)) or nil }
      end
    end
  end
  -- CalculateMaximumBTQuantity's ceiling (`cp n` / `ld a, n` 99 class)
  return out
end

local function hud140(x)
  local out = {
    player = side(x, false, "PrintPlayerHUD"),
    enemy = side(x, true, "DrawEnemyHUD"),
  }
  if x.version == "polishedcrystal" then out.polished = polished(x) end
  if not (out.player or out.enemy) then return nil end
  return out
end

function M.register(T)
  T.readers.hud140 = hud140
  T.readers.polishedBT140 = btMart
end

M._hud140, M._cellOf, M._btMart = hud140, cellOf, btMart
return M
