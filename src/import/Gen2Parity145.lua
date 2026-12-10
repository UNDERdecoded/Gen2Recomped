-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 145, read off the player's ROM (field.gen2RomTables).
--
-- martDesc145 (Gold / Silver / Crystal / Prism)
--   MenuHeader_Buy's scrolling-menu data: when its flags enable the third
--   function and that function is UpdateItemDescription (Prism:
--   Mart_UpdateItemDescription, which prints the "Pack x" count first) the
--   buy list repaints the highlighted item's description in the box along
--   the bottom on every move, and a blank box on the CANCEL row.  `cancel`
--   is the string ScrollingMenu_UpdateDisplay places on the list's last row
--   (`ld de, <string> / jp PlaceString` after its `bit 0` test): Crystal's
--   "CANCEL", Prism's "Cancel".
-- partyText145 (all five)
--   PartyMenuStrings: the line PrintPartyMenuText puts in the party menu's
--   box, one per wPartyMenuActionText value.  Gold / Crystal / Polished keep
--   PlaceString strings; Prism keeps text scripts (PlaceText), some of them
--   jumping into a shared " which PKMN?" tail, one ("To") running straight
--   on into it.
-- saveInfo145 (all five)
--   The box DisplayNormalContinueData draws when START -> SAVE asks: its
--   MenuHeader (Continue_LoadMenuHeader: one with the Pokedex row, one
--   without), the offset the save path hands _OffsetMenuHeader (`ld de`),
--   the labels PlaceVerticalMenuItems prints, and the cells and digit counts
--   of the badge count, the Pokedex count, the player's name and the play
--   time (Continue_DisplayBadgesDexPlayerName / Continue_PrintGameTime).
-- yesNo145 (all five)
--   YesNoBox's two labels (YesNoMenuHeader / Polished's YesNoMenuDataHeader).
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set; menu header / menu data shapes are pret's.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function isPrism(x)
  local ok, v = pcall(x.layout, x, "prismCharmap", 0)
  return ok and v ~= 0
end

local function charmapOf(x)
  local m = x.manifest and x.manifest.charmap
  if type(m) == "table" and next(m) then return m end
  local ok, t = pcall(x.readSourceTable, x, "charmap")
  return ok and t or nil
end

-- a PlaceString string: the bytes up to the text end, glyphed
local function plain(x, bank, a, cap)
  if not a then return nil end
  local okT, T = pcall(x.textTables, x)
  local ends = okT and type(T) == "table" and T.ends or { [0x50] = true }
  local raw = {}
  for i = 0, (cap or 40) - 1 do
    local b = byte(x, bank, a + i)
    if not b then return nil end
    if b == 0x50 or ends[b] then break end
    raw[#raw + 1] = b
  end
  local ok, s = pcall(x.gen2GlyphBytes, x, raw, charmapOf(x))
  return ok and type(s) == "string" and s or nil
end
M._plain = plain

-- a Prism text script (PlaceText), following a run that ends on "@" straight
-- into the literal bytes after it (PlaceText goes back to command level and
-- a byte >= $60 there is the next run)
local function prismScript(x, bank, a)
  local parts = {}
  for _ = 1, 3 do
    local ok, s, used = pcall(x.gen2PrismDecodeTextAt, x, bank, a, charmapOf(x))
    if not (ok and type(s) == "string") then break end
    parts[#parts + 1] = s
    used = tonumber(used) or 0
    local lastB, nextB = byte(x, bank, a + used - 1), byte(x, bank, a + used)
    if used > 0 and lastB == 0x50 and nextB and nextB >= 0x60 and nextB ~= 0x50 then
      a = a + used
    else
      break
    end
  end
  local s = table.concat(parts):gsub("%s+$", "")
  return s ~= "" and s or nil
end
M._prismScript = prismScript

-- ------------------------------------------------------------ martDesc145
local function martDesc(x)
  local ok0, v0 = pcall(function() return x.version end)
  if ok0 and v0 == "polishedcrystal" then return nil end -- its own screen (r137)
  local mh = sym(x, "MenuHeader_Buy")
  if not mh then return nil end
  local d = word(x, mh.bank, mh.address + 5)
  if not d then return nil end
  local flags = byte(x, mh.bank, d)
  if not flags then return nil end
  local out = { desc = false }
  -- dba function3: bank, address
  local fb, fa = byte(x, mh.bank, d + 13), word(x, mh.bank, d + 14)
  if flags % 0x40 >= 0x20 and fb and fa then
    local name = H.labelOf(x, fb, fa)
    out.fn3 = name
    out.desc = name == "UpdateItemDescription" or name == "Mart_UpdateItemDescription"
    out.packCount = name == "Mart_UpdateItemDescription"
  end
  -- the CANCEL row's string
  local ud = sym(x, "ScrollingMenu_UpdateDisplay")
  local ps = sym(x, "PlaceString")
  if ud and ps then
    for p = ud.address, ud.address + 0xC0 do
      if byte(x, ud.bank, p) == 0xCB and byte(x, ud.bank, p + 1) == 0x47 then
        for q = p + 2, p + 8 do
          local op = byte(x, ud.bank, q + 3)
          if byte(x, ud.bank, q) == 0x11 and (op == 0xC3 or op == 0xCD) and word(x, ud.bank, q + 4) == ps.address then
            out.cancel = plain(x, ud.bank, word(x, ud.bank, q + 1), 16)
            break
          end
        end
      end
      if out.cancel then break end
    end
  end
  if not out.desc then return nil end
  return out
end
M._martDesc = martDesc

-- ------------------------------------------------------------ partyText145
local function partyText(x)
  local t = sym(x, "PartyMenuStrings")
  if not t then return nil end
  local ptrs, low = {}, nil
  for i = 0, 15 do
    local at = t.address + i * 2
    if low and at >= low then break end
    local p = word(x, t.bank, at)
    if not p or p < 0x4000 or p >= 0x8000 then break end
    ptrs[#ptrs + 1] = p
    if not low or p < low then low = p end
  end
  if #ptrs == 0 then return nil end
  local out = { lines = {} }
  for i, p in ipairs(ptrs) do
    local s
    if isPrism(x) then s = prismScript(x, t.bank, p) else s = plain(x, t.bank, p, 40) end
    out.lines[i - 1] = s
  end
  if not out.lines[0] then return nil end
  out.count = #ptrs
  return out
end
M._partyText = partyText

-- ------------------------------------------------------------ saveInfo145
-- MenuHeader: db flags, y1, x1, y2, x2; dw MenuData; db default.
-- MenuData: db flags, db count, the labels.
local function header(x, bank, a)
  local h = { flags = byte(x, bank, a), y1 = byte(x, bank, a + 1), x1 = byte(x, bank, a + 2),
    y2 = byte(x, bank, a + 3), x2 = byte(x, bank, a + 4) }
  local d = word(x, bank, a + 5)
  if not (h.y1 and h.x2 and d) or h.x2 > 19 or h.y2 > 17 then return nil end
  h.dataFlags = byte(x, bank, d)
  local n = byte(x, bank, d + 1) or 0
  if n < 1 or n > 8 then return nil end
  h.rows = {}
  local p = d + 2
  for i = 1, n do
    local okT, T = pcall(x.textTables, x)
    local ends = okT and type(T) == "table" and T.ends or { [0x50] = true }
    local raw, k = {}, 0
    while k < 24 do
      local b = byte(x, bank, p + k)
      if not b then return nil end
      k = k + 1
      if b == 0x50 or ends[b] then break end
      raw[#raw + 1] = b
    end
    local ok, s = pcall(x.gen2GlyphBytes, x, raw, charmapOf(x))
    h.rows[i] = ok and type(s) == "string" and s or ""
    p = p + k
  end
  return h
end

-- the PrintNum digit count a routine sets up (`ld bc, <bytes><digits>`)
local function digitsIn(x, bank, a, cap)
  local pn = sym(x, "PrintNum")
  for p = a, a + (cap or 24) do
    if byte(x, bank, p) == 0x01 then
      local op = byte(x, bank, p + 3)
      if (op == 0xCD or op == 0xC3) and (not pn or word(x, bank, p + 4) == pn.address) then
        local c, b = byte(x, bank, p + 1), byte(x, bank, p + 2)
        return c % 0x20, math.floor(b % 0x10), b, p + 6
      end
    end
  end
  return nil
end

local function cell(off) return { dx = off % 20, dy = math.floor(off / 20) } end

local function saveInfo(x)
  local lh = sym(x, "Continue_LoadMenuHeader")
  local dn = sym(x, "DisplayNormalContinueData")
  if not (lh and dn) then return nil end
  local out = {}
  -- the two headers (`ld hl, <dex>` ... `ld hl, <no dex>`)
  local hs = {}
  for p = lh.address, lh.address + 24 do
    if byte(x, lh.bank, p) == 0x21 then
      local a = word(x, lh.bank, p + 1)
      if a and a >= 0x4000 then hs[#hs + 1] = header(x, lh.bank, a) end
    end
    if #hs == 2 then break end
  end
  out.dex, out.noDex = hs[1], hs[2]
  if not out.dex then return nil end
  -- the save path's offset (`ld de, <d><e>`): DisplaySaveInfoOnSave's first
  -- op, else the one SaveMenu loads before it farcalls the routine (Gold)
  local so = sym(x, "DisplaySaveInfoOnSave")
  if so and byte(x, so.bank, so.address) == 0x11 then
    local de = word(x, so.bank, so.address + 1)
    out.offset = { x = math.floor(de / 256), y = de % 256 }
  else
    local sm = sym(x, "SaveMenu")
    for p = sm and sm.address or 0, sm and sm.address + 16 or -1 do
      if byte(x, sm.bank, p) == 0x11 then
        local de = word(x, sm.bank, p + 1)
        out.offset = { x = math.floor(de / 256), y = de % 256 }
        break
      end
    end
  end
  if not out.offset then return nil end
  -- DisplayNormalContinueData: call header / call values / call time
  local calls = {}
  for p = dn.address, dn.address + 16 do
    if byte(x, dn.bank, p) == 0xCD then calls[#calls + 1] = word(x, dn.bank, p + 1) end
  end
  local vals = calls[2]
  local time = calls[3]
  local ps = sym(x, "PlaceString")
  -- each `ld de, <offset> / add hl, de` then `call <routine>` or
  -- `ld de, <string> / call PlaceString`
  if vals and vals >= 0x4000 then
    local p, stop = vals, vals + 48
    while p < stop do
      local op = byte(x, dn.bank, p)
      if op == 0x11 and byte(x, dn.bank, p + 3) == 0x19 then
        local off = word(x, dn.bank, p + 1)
        local n1 = byte(x, dn.bank, p + 4)
        if n1 == 0xCD then
          local r = word(x, dn.bank, p + 5)
          local isDex = false
          for q = r, r + 6 do if byte(x, dn.bank, q) == 0xCB and byte(x, dn.bank, q + 1) == 0x47 then isDex = true end end
          local dg = digitsIn(x, dn.bank, r, 24)
          local c = cell(off)
          c.digits = dg
          if isDex then out.dexCount = c else out.badges = c end
          p = p + 8
        elseif n1 == 0x11 and ps and word(x, dn.bank, p + 8) == ps.address then
          out.name = cell(off)
          p = p + 10
        elseif n1 == 0x11 and byte(x, dn.bank, p + 7) == 0xF7 and ps and ps.address == 0x0030 then
          -- Polished: PlaceString is `rst $30`
          out.name = cell(off)
          p = p + 8
        else
          p = p + 4
        end
      elseif op == 0xC9 then
        break
      else
        p = p + 1
      end
    end
  end
  if time and time >= 0x4000 and byte(x, dn.bank, time) == 0x11 and byte(x, dn.bank, time + 3) == 0x19 then
    local off = word(x, dn.bank, time + 1)
    local c = cell(off)
    local r = word(x, dn.bank, time + 5)
    -- `jr <routine>` (Polished) rather than call / jp
    if byte(x, dn.bank, time + 4) == 0x18 then
      local d = byte(x, dn.bank, time + 5) or 0
      r = time + 6 + (d >= 0x80 and d - 0x100 or d)
    end
    if r then
      local d1, _, _, after = digitsIn(x, dn.bank, r, 12)
      c.digits = d1
      -- the separator: `ld [hl], n` or `ld a, n / ld [hl+], a`
      if after then
        local sep
        if byte(x, dn.bank, after) == 0x36 then sep = byte(x, dn.bank, after + 1)
        elseif byte(x, dn.bank, after) == 0x3E then sep = byte(x, dn.bank, after + 1) end
        if sep then
          local okG, g = pcall(x.textGlyph, x, charmapOf(x), sep)
          -- Crystal's $6D is charmap.asm's <COLON> (a colon with smaller
          -- dots), which no font sequence names: the colon
          c.sep = okG and type(g) == "string" and not g:find("{", 1, true) and g or ":"
        end
        local d2 = digitsIn(x, dn.bank, after, 12)
        c.minDigits = d2
      end
    end
    out.time = c
  end
  if not (out.badges and out.time) then return nil end
  return out
end
M._saveInfo = saveInfo

-- ------------------------------------------------------------ yesNo145
-- YesNoBox's MenuHeader (Polished: YesNoMenuDataHeader): its two labels,
-- "YES" / "NO" on Gold and Crystal, "Yes" / "No" on both hacks
local function yesNo(x)
  local s = sym(x, "YesNoMenuHeader", "YesNoMenuDataHeader")
  if not s then return nil end
  local h = header(x, s.bank, s.address)
  if not (h and h.rows and h.rows[1] and h.rows[2]) then return nil end
  if h.rows[1] == "" or h.rows[2] == "" then return nil end
  return { yes = h.rows[1], no = h.rows[2] }
end
M._yesNo = yesNo

function M.register(T)
  T.readers.yesNo145 = yesNo
  T.readers.martDesc145 = martDesc
  T.readers.partyText145 = partyText
  T.readers.saveInfo145 = saveInfo
end

return M
