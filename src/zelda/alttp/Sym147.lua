-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 147: THE MESSAGES' SYMBOLS AS THE CARTRIDGE'S MESSAGE COPY WRITES
-- THEM (the tiles, the two-tile symbols' speed pair).
--
-- Traced (the cartridge's message init 0x08127334 run in a scratch FrontRun
-- on SNES messages 38 / 62 / 71 / 173 / 176 / 185 / 347, the English buffer
-- 0x02005480 dumped): a BMG symbol command (0x1A, kind 1) is read as one
-- 16-bit code, its byte 3 << 8 | byte 4 (the arrows' byte 3 is 1). The copy
-- 0x081277F8 looks the code up in one of two u16 tables: up to the literal
-- of 0x081277F8 (0x143) the literal of 0x08127814 at code - `subs #n`
-- 0x08127818, above it the literal of 0x081277FE at code + the literal of
-- 0x08127800. A word with a high byte is a two-tile symbol: the copy writes a
-- speed command with argument `movs r1, #0` 0x08127864, the low tile, the
-- high tile, and the speed command with `movs r1, #0xff` 0x0812789A (the
-- restore); else one tile (the font's tile = the word's low byte, the same
-- tile numbers as the port's glyphs: R = 0x0B, B = 0x0C, L = 0x0D, A = 0x0E).
-- The choice arrow (`cmp r4, #n` 0x08127820) gets a speed-0 command before it
-- (Text146).
-- Found: the port took byte 4 alone as the glyph's tile, so every symbol but
-- the four buttons and the arrow drew a letter of the font: the signposts'
-- arrows (0x14D..0x150) were "M N O P", the heart pieces' pictures (0x52 /
-- 0x54 / 0x55 / 0x57) and the WANTED poster's face (0x4A) single wrong
-- glyphs, the Ether / Bombos tablets' notes (0x47..0x49) blocks; the arrow
-- was tile 0x00 (the cartridge's is its own tile), and the two-tile symbols
-- had no speed pair (the pair prints both tiles in one frame).
-- Now: a symbol takes the cartridge's tile(s) from the imported table words;
-- a two-tile symbol is the speed-0 command, its two tiles and the restore
-- (Text145 runs them); the buttons keep Controls' A / R swap (Text.BUTTON)
-- and Fix144's sleep-message glyphs; the arrow's tile goes into Text.BUTTON
-- so that Text146 / the cursor messages find it.

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "sym147" }

M.SITES = {
  hiLit = 0x081277F8, bLit = 0x081277FE, bAdj = 0x08127800, aLit = 0x08127814, aSub = 0x08127818,
  arrowCmp = 0x08127820, speedOp = 0x0812785A, speed0 = 0x08127864, tilePre = 0x0812786E, restore = 0x0812789A,
  otherOp = 0x081276AA,   -- the other language's copy: the same speed command with the BMG's code
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit
local function off(a) return a - 0x08000000 end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local Text = require("src.zelda.alttp.Text")
  local hi = lit(rom, S.hiLit)
  local tb, adj, ta = lit(rom, S.bLit), lit(rom, S.bAdj), lit(rom, S.aLit)
  local sub = imm8(rom, S.aSub, 0xFF00, 0x3800)          -- subs r0, #n
  local arrow = imm8(rom, S.arrowCmp, 0xFF00, 0x2C00)    -- cmp r4, #n
  local sp0 = imm8(rom, S.speed0, 0xFF00, 0x2100)        -- movs r1, #n
  local rest = imm8(rom, S.restore, 0xFF00, 0x2100)
  local other = imm8(rom, S.otherOp, 0xFF00, 0x2300)     -- movs r3, #n (the BMG-coded copy)
  local ok = hi ~= nil and tb ~= nil and adj ~= nil and ta ~= nil and sub ~= nil and arrow == sub
    and imm8(rom, S.speedOp, 0xFF00, 0x2300) ~= nil and imm8(rom, S.tilePre, 0xFF00, 0x2100) ~= nil
    and sp0 == 0 and rest == 0xFF and other == Text.CMD.speed
    and hi < 0x400 and band(ta, 0xFF000000) == 0x08000000 and band(tb, 0xFF000000) == 0x08000000
  local t = { ok = false }
  if ok then
    local nadj = adj >= 0x80000000 and adj - 0x100000000 or adj
    t.hi, t.sub, t.badj, t.arrow, t.sp0, t.restore = hi, sub, nadj, arrow, sp0, rest
    t.words = {}
    -- the codes a symbol command can carry: byte 3 0 / 1 / 2 (the tables' reach)
    for code = sub, 0x2FF do
      local a = (code <= hi) and (ta + (code - sub) * 2) or (tb + (code + nadj) * 2)
      local o = off(a)
      if o >= 0 and o + 1 < #rom.data then t.words[code] = rom:u16(o) end
    end
    local w = t.words[arrow]
    ok = w ~= nil and w < 0x100
  end
  if check then check(ok == true, "sym147: the message copy's symbol tables (both literals / the split / the base, the speed-0 / restore pair, the arrow's compare checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(data)
  local t = data and data.t and data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the tokens of one symbol code (byte 3 << 8 | byte 4); nil = not in the tables (the port's old rule)
function M.symbolTokens(t, code, BUTTON, CMD)
  local w = t.words[code]
  if w == nil or w == 0xFFFF then return nil end
  if w >= 0x100 then
    return { { k = "cmd", code = CMD.speed, arg = t.sp0, sym147 = true },
             { k = "ch", c = band(w, 0xFF) }, { k = "ch", c = rshift(w, 8) },
             { k = "cmd", code = CMD.speed, arg = t.restore, sym147 = true } }
  end
  local c = band(w, 0xFF)
  if code == t.arrow then
    BUTTON[code] = c   -- Text146 / the cursor messages look the arrow up here
  elseif code < 0x100 and BUTTON[code] ~= nil then
    c = BUTTON[code]   -- Controls' A / R swap, Fix144's sleep glyphs
  end
  return { { k = "ch", c = c } }
end

function M.install(G)
  if G.sym147Installed then return end
  G.sym147Installed = true
  local Text = require("src.zelda.alttp.Text")
  if Text.sym147 then return end
  Text.sym147 = true
  local parse0 = Text.parse
  local CMD, BUTTON = Text.CMD, Text.BUTTON
  -- Text.parse with the cartridge's symbols (the rest as Text.lua's)
  function Text.parse(data, n, ...)
    local t = not M.disabled and T(data)
    local t5 = data and data.t and data.t.text145
    if not (t and t5 and t5.ok) then return parse0(data, n, ...) end
    local ui = data.ui
    local o0 = ui.textOffsets[n + 1]
    assert(o0, "no message " .. tostring(n))
    local s = data.text
    local p = o0 + 1
    local out = {}
    for _ = 1, 4000 do
      local c = s:byte(p)
      if not c or c == 0 then break end
      if c == 0x1A then
        local len = s:byte(p + 1)
        local kind, code = s:byte(p + 2), s:byte(p + 4)
        local args = {}
        for k = p + 5, p + len - 1 do args[#args + 1] = s:byte(k) end
        if kind == 1 then
          local tk = M.symbolTokens(t, (s:byte(p + 3) or 0) * 256 + (code or 0), BUTTON, CMD)
          if tk then
            for _, x in ipairs(tk) do out[#out + 1] = x end
            M.symbols = (M.symbols or 0) + 1
          else
            out[#out + 1] = { k = "ch", c = BUTTON[code] or code }
          end
        else
          out[#out + 1] = { k = "cmd", code = code, arg = args[1] or 0 }
        end
        p = p + math.max(len, 2)
      elseif c == 0x0A then
        out[#out + 1] = { k = "nl" }
        p = p + 1
      else
        out[#out + 1] = { k = "ch", c = (c <= 0x7F) and (c + 0x100) or c }
        p = p + 1
      end
    end
    return out
  end
end

return M
