-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 147, read off the player's ROM (field.gen2RomTables).
--
-- yesNo147 (all five)
--   Where each YES/NO box sits.  `box` is YesNoBox's own `ld bc` (Polished:
--   GetYesNoBoxPosition's, one call in) with the two `add a, n` of the box
--   routine for width / height -- the spot Script_yesorno, the mart, the
--   nurse, the PC item toss, LearnMove, the nickname offer ... all use.
--   `callers` holds every routine that hands PlaceYesNoBox its own
--   `ld bc, <column><row>` instead, by its global pret label
--   (AskUseNextPokemon / OfferSwitch 1,7; Slots_AskPlayAgain 14,12; the Bill's
--   PC releases 14,11; SaveTheGame_yesorno 0,7 ...), found by scanning the ROM
--   for `ld bc, nn / call PlaceYesNoBox`.
-- buyList147 (Gold / Silver / Crystal / Prism)
--   Where MenuHeader_Buy's scrolling menu puts its rows: the header's
--   corners, rows shown, the first row's offset from the corner and the step
--   between rows (ScrollingMenu_UpdateDisplay's `ld bc, n / add hl, bc`), the
--   cursor's offset (ScrollingMenu_InitFlags), the price's cell (the menu
--   data's column count plus the price routine's own `ld bc, SCREEN_WIDTH /
--   add hl, bc`), its width (PrintBCDNumber's flags byte) and the scroll
--   arrows' tiles -- and, when the up arrow is one of the extra tiles below
--   the font ($61 on Gold / Silver / Crystal), that tile's eight pixel rows
--   as the font loader (_LoadFontsExtra / _LoadFontsExtra2) copies it in,
--   since the port's extra-font page holds something else there.  Polished
--   draws its own buy screen (round 137).
-- saveSpeed147 (where the cartridge has it: Gold / Silver / Crystal)
--   The save lines printed with the text speed forced: `ld a, [wOptions] /
--   push af / ld a, n / ld [wOptions], a / ld hl, <line> / call PrintText`
--   in the save routines -- each line's text and its letter delay `n`.
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set; the routine names are pret's.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function addrOf(x, ...)
  local s = sym(x, ...)
  return s and s.address or nil
end

local function rawRom(x)
  local r = x.rom
  return r and type(r.data) == "string" and r.data or nil
end

-- the two `add a, n` of the YES/NO box routine (width, height)
local function boxSize(x)
  for _, n in ipairs({ "_YesNoBox", "HandleYesNoMenu", "PlaceYesNoBox" }) do
    local s = sym(x, n)
    if s then
      local adds = {}
      for p = s.address, s.address + 40 do
        local op = byte(x, s.bank, p)
        if op == 0xC9 then break end
        if op == 0xC6 then adds[#adds + 1] = byte(x, s.bank, p + 1) end
        if #adds == 2 then return adds[1] + 1, adds[2] + 1 end
      end
    end
  end
  return nil
end

-- the first `ld bc, nn` of a routine, following the calls it starts with
-- one level (Polished's YesNoBox -> GetYesNoBoxPosition)
local function firstBC(x, bank, a, depth)
  local p = a
  for _ = 1, 8 do
    local op = byte(x, bank, p)
    if not op then break end
    if op == 0x01 then return byte(x, bank, p + 2), byte(x, bank, p + 1) end
    if op == 0xCD and (depth or 0) < 1 then
      local t = word(x, bank, p + 1)
      if t then
        local bx, by = firstBC(x, bank, t, (depth or 0) + 1)
        if bx then return bx, by end
      end
    end
    if op == 0xC9 or op == 0x18 or op == 0xC3 then break end
    p = p + H.len(x, op)
  end
  return nil
end

-- global labels (no '.') sorted per bank, for "which routine is this in"
local function globals(x)
  if x._globals147 then return x._globals147 end
  local t = {}
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and type(name) == "string" and not name:find("%.") then
      local b, a = tonumber(loc[1]), tonumber(loc[2])
      if b and a and a < 0x8000 then
        if a < 0x4000 then b = 0 end
        t[b] = t[b] or {}
        t[b][#t[b] + 1] = { a = a, name = name }
      end
    end
  end
  for _, list in pairs(t) do table.sort(list, function(p, q) return p.a < q.a end) end
  x._globals147 = t
  return t
end

local function routineAt(x, bank, a)
  if a < 0x4000 then bank = 0 end
  local list = globals(x)[bank]
  if not list then return nil end
  local best
  for _, e in ipairs(list) do
    if e.a <= a then best = e.name else break end
  end
  return best
end

local function yesNo(x)
  local ynb = sym(x, "YesNoBox")
  local pyn = sym(x, "PlaceYesNoBox")
  if not (ynb and pyn) then return nil end
  local out = { callers = {} }
  local bx, by = firstBC(x, ynb.bank, ynb.address, 0)
  local w, h = boxSize(x)
  if not (bx and by and w and h) then return nil end
  out.box = { x = bx, y = by, w = w, h = h }
  local data = rawRom(x)
  if data and pyn.address < 0x4000 then
    local pat = string.char(0xCD, pyn.address % 256, math.floor(pyn.address / 256))
    local i = data:find(pat, 4, true)
    local n = 0
    while i and n < 400 do
      n = n + 1
      local off = i - 1
      if data:byte(i - 3) == 0x01 then
        local bank = math.floor(off / 0x4000)
        local a = bank == 0 and off or (off % 0x4000 + 0x4000)
        local name = routineAt(x, bank, a)
        if name and not out.callers[name] then
          out.callers[name] = { x = data:byte(i - 1), y = data:byte(i - 2) }
        end
      end
      i = data:find(pat, i + 1, true)
    end
  end
  return out
end
M._yesNo = yesNo

-- the `ld a, [nn]` ... `ld [mm], a` pairs of a routine, in order, with what
-- was added between (`add a, n` / `inc a`)
local function loadAdds(x, bank, a, cap)
  local out, cur = {}, nil
  for _, o in ipairs(H.decode(x, bank, a, cap or 40)) do
    if o.op == 0xFA then cur = { add = 0 }
    elseif cur and o.op == 0xC6 then cur.add = cur.add + (o.b1 or 0)
    elseif cur and o.op == 0x3C then cur.add = cur.add + 1
    elseif cur and o.op == 0xEA then out[#out + 1] = cur.add cur = nil
    elseif cur and o.op ~= 0x20 and o.op ~= 0x28 then cur = nil end
  end
  return out
end

-- the 8 pixel rows (bit 7 = left) of VRAM tile `code` ($9000 + code * 16) as
-- the font loaders fill it: `ld de, src / ld hl, vram / ld b(c) / call
-- Get1bpp|Get2bpp` (Crystal: ld b, bank / ld c, count; Gold: ld bc, nn)
local function arrowRows(x, code)
  local want = 0x9000 + code * 16
  for _, n in ipairs({ "_LoadFontsExtra2", "_LoadFontsExtra", "_LoadFontsExtra1", "LoadFontsExtra" }) do
    local s = sym(x, n)
    if s then
      local de, hl, count, srcBank
      for _, o in ipairs(H.decode(x, s.bank, s.address, 40)) do
        if o.op == 0x11 then de = o.w
        elseif o.op == 0x21 then hl = o.w
        elseif o.op == 0x01 and o.w then srcBank, count = math.floor(o.w / 256), o.w % 256
        elseif o.op == 0x06 then srcBank = o.b1
        elseif o.op == 0x0E then count = o.b1
        elseif o.op == 0xCD and de and hl and count then
          local target = o.w
          local name
          for _, cand in ipairs({ "Get1bpp", "Get1bppViaHDMA", "Get2bpp", "Get2bppViaHDMA" }) do
            local c = sym(x, cand)
            if c and c.address == target then name = cand end
          end
          if name and want >= hl and want < hl + count * 16 then
            local k = (want - hl) / 16
            local one = name:find("1bpp") ~= nil
            local bank = srcBank or s.bank
            local base = de + k * (one and 8 or 16)
            local rows = {}
            for r = 0, 7 do
              local v
              if one then v = byte(x, bank, base + r)
              else
                local lo, hi = byte(x, bank, base + r * 2), byte(x, bank, base + r * 2 + 1)
                v = lo and hi and require("bit").bor(lo, hi) or nil
              end
              if not v then return nil end
              rows[#rows + 1] = v
            end
            return rows
          end
          de, hl, count, srcBank = nil, nil, nil, nil
        elseif o.op == 0xC9 or o.op == 0x18 or o.op == 0xC3 then
          break
        end
      end
    end
  end
  return nil
end

local function buyList(x)
  if x.version == "polishedcrystal" then return nil end
  local mh = sym(x, "MenuHeader_Buy")
  local upd = sym(x, "ScrollingMenu_UpdateDisplay")
  local flags = sym(x, "ScrollingMenu_InitFlags")
  if not (mh and upd and flags) then return nil end
  local b, a = mh.bank, mh.address
  local top, left, bottom, right = byte(x, b, a + 1), byte(x, b, a + 2), byte(x, b, a + 3), byte(x, b, a + 4)
  local md = word(x, b, a + 5)
  if not (top and left and bottom and right and md) then return nil end
  local out = { top = top, left = left, bottom = bottom, right = right }
  out.menuFlags = byte(x, b, md)
  out.rows = byte(x, b, md + 1)
  local cols = byte(x, b, md + 2)
  local f2bank, f2 = byte(x, b, md + 10), word(x, b, md + 11)
  if not (out.rows and cols and f2bank and f2) then return nil end
  -- the price routine: a row down (`ld bc, SCREEN_WIDTH / add hl, bc`)? and
  -- PrintBCDNumber's flags (`ld c, n` / `ld a, n` with the money bit)
  local down, flagsByte = 0, nil
  local ops = H.decode(x, f2bank, f2, 30)
  for i, o in ipairs(ops) do
    local nx = ops[i + 1]
    if o.op == 0x01 and o.w and o.w > 0 and nx and nx.op == 0x09 then down = down + o.w end
    if (o.op == 0x0E or o.op == 0x3E) and o.b1 and o.b1 >= 0x20 and not flagsByte then flagsByte = o.b1 end
  end
  if not flagsByte then return nil end
  local digits = (flagsByte % 0x20) * 2
  local money = math.floor(flagsByte / 0x20) % 2 == 1
  out.price = { offset = cols + down, width = digits + (money and 1 or 0),
    leftAlign = math.floor(flagsByte / 0x40) % 2 == 1 }
  -- ScrollingMenu_UpdateDisplay: the first row's offset and the step, and
  -- the arrow tiles (`ld [hl], n` after a Coord2Tile)
  local adds, tiles = {}, {}
  local uops = H.decode(x, upd.bank, upd.address, 90, true)
  for i, o in ipairs(uops) do
    if o.op == 0x01 and o.w and o.w >= 0x14 and o.w < 0x100 then
      for k = i + 1, math.min(#uops, i + 3) do
        if uops[k].op == 0x09 then adds[#adds + 1] = o.w break end
      end
    end
    if o.op == 0x36 and o.b1 then tiles[#tiles + 1] = o.b1 end
    if o.op == 0xC9 and #tiles >= 2 then break end
  end
  if #adds < 2 then return nil end
  out.first = { dx = adds[1] % 20, dy = math.floor(adds[1] / 20) }
  out.step = math.floor(adds[2] / 20)
  out.upArrow, out.downArrow = tiles[1], tiles[2]
  -- a tile below the font ($60-$7F: the "extra" tiles) is whatever the font
  -- loaders put there -- LoadFontsExtra writes the up arrow over $61, which
  -- the port's extra-font page holds as something else.  Its eight rows.
  if out.upArrow and out.upArrow < 0x80 then out.upArrowRows = arrowRows(x, out.upArrow) end
  -- ScrollingMenu_InitFlags: the cursor's spot from the corner
  local la = loadAdds(x, flags.bank, flags.address, 30)
  if #la < 2 then return nil end
  out.cursor = { dy = la[1], dx = la[2] }
  return out
end
M._buyList = buyList

local function saveSpeed(x)
  local wOptions = addrOf(x, "wOptions")
  local printText = addrOf(x, "PrintText")
  local T146 = require("src.import.Gen2Parity146")
  if not (wOptions and printText and T146._text) then return nil end
  local out = { lines = {} }
  for _, n in ipairs({ "SavingDontTurnOffThePower", "SavedTheGame", "PrintSavedGameText", "SaveTheGame" }) do
    local s = sym(x, n)
    if s then
      local ops = H.decode(x, s.bank, s.address, 40)
      for i = 1, #ops - 5 do
        local o1, o2, o3, o4 = ops[i], ops[i + 1], ops[i + 2], ops[i + 3]
        if o1.op == 0xFA and o1.w == wOptions and o2.op == 0xF5 and o3.op == 0x3E
           and o4.op == 0xEA and o4.w == wOptions then
          for k = i + 4, math.min(#ops - 1, i + 7) do
            if ops[k].op == 0x21 and ops[k + 1].op == 0xCD and ops[k + 1].w == printText then
              local line = T146._text(x, s.bank, ops[k].w)
              if line then out.lines[#out.lines + 1] = { text = line, delay = o3.b1 % 8 } end
              break
            end
          end
        end
      end
    end
  end
  return #out.lines > 0 and out or nil
end
M._saveSpeed = saveSpeed

function M.register(T)
  T.readers.yesNo147 = yesNo
  T.readers.buyList147 = buyList
  T.readers.saveSpeed147 = saveSpeed
end

return M
