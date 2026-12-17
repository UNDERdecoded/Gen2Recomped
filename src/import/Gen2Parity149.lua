-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 149, read off the player's ROM (field.gen2RomTables).
--
-- billsPC149 (Gold / Silver / Crystal)
--   pal    _CGB_BillsPC: the screen's palette (`ld a, n / call GetPredefPal`
--          -> PredefPals + n * 8), the palette the pic well wears while
--          wCurPartySpecies is $FF (BillsPCOrangePalette, `ld hl, nn / call
--          LoadHLPaletteIntoDE`) and the well itself (`ld hl, wAttrmap + n /
--          lb bc / ld a, 1 / call FillBoxCGB`)
--   move   MOVE PKMN W/O MAIL (_MovePKMNWithoutMail): its MOVE / STATS /
--          CANCEL MenuHeader, the box arrows BillsPC_MoveMonWOMail_BoxNameAndArrows
--          puts beside the box name (`hlcoord / ld [hl], n`), the insert
--          cursor's OAM rows and tiles (BillsPC_UpdateInsertCursor.OAM,
--          PCSelectLZ), the "Saving... Leave ON!" box, its string and its
--          delay (MovePKMNWithoutMail_InsertMon), the room check's limits
--          and sound (BillsPC_CheckSpaceInDestination: `ld e, n` for a box
--          and for the party, counts that include CANCEL; `ld de, sfx /
--          call WaitPlaySFX / ld c, n / call DelayFrames`), the last box
--          the arrows reach (BillsPC_PressLeft's wrap `ld [hl], n`)
-- glyphs149 (Polished Crystal)
--   The font codes its charmap leaves unnamed that its trainer / item /
--   dialogue text uses: "&" in the twin trainers' names ("Amy & Mimi"), the
--   curly quotes and apostrophe, the music note, the heart, ... .  Which
--   character a code is comes from Polished's charmap.asm (TEXT ENCODING --
--   code constants, the same kind as Gen 2's GEN2_CHARMAP in the extractor);
--   the ROM decides which of them are real: a code is named only while the
--   cartridge's own charmap leaves it unnamed AND its FontNormal tile is drawn.
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set and the labels pret's.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

local function tilemapBase(x)
  local s = sym(x, "wTilemap", "wTileMap")
  return s and s.address or nil
end

-- BGR555 -> {r, g, b} 0..255 (the Game Boy Color's colour format)
local function rgb(w)
  return { math.floor(w % 32 * 255 / 31), math.floor(math.floor(w / 32) % 32 * 255 / 31),
    math.floor(math.floor(w / 1024) % 32 * 255 / 31) }
end

local function palAt(x, bank, a)
  local out = {}
  for c = 0, 3 do
    local w = word(x, bank, a + c * 2)
    if not w then return nil end
    out[c + 1] = rgb(w)
  end
  return out
end

-- an "@"-ended string at (bank, a) through the charmap
local function atString(x, bank, a, cap)
  local cm = charmap(x)
  local out = {}
  for i = 0, (cap or 30) - 1 do
    local c = byte(x, bank, a + i)
    if not c or c == 0x50 then return table.concat(out), a + i + 1 end
    local ok, g = pcall(x.textGlyph, x, cm, c)
    out[#out + 1] = ok and g or "?"
  end
  return nil
end
M._atString = atString

-- a MENU_BACKUP_TILES header with a static MenuData and its strings
local function menuHeader(x, bank, a)
  local y1, x1, y2, x2 = byte(x, bank, a + 1), byte(x, bank, a + 2), byte(x, bank, a + 3), byte(x, bank, a + 4)
  local md = word(x, bank, a + 5)
  if not (y1 and x1 and y2 and x2 and md) then return nil end
  local out = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, default = byte(x, bank, a + 7) }
  local n = byte(x, bank, md + 1)
  out.flags, out.count = byte(x, bank, md), n
  if n and n > 0 and n < 10 then
    local items, p = {}, md + 2
    for i = 1, n do
      local s, nxt = atString(x, bank, p)
      if not s then return out end
      items[i] = s
      p = nxt
    end
    out.items = items
  end
  return out
end
M._menuHeader = menuHeader

-- the OAM rows (y, x, tile, attr) up to $FF
local function oamRows(x, bank, a)
  local rows = {}
  for i = 0, 40 do
    local y = byte(x, bank, a + i * 4)
    if not y or y == 0xFF then break end
    rows[#rows + 1] = { y = y, x = byte(x, bank, a + i * 4 + 1), tile = byte(x, bank, a + i * 4 + 2),
      attr = byte(x, bank, a + i * 4 + 3) }
  end
  return rows
end

-- every tile the rows name, 16 bytes (2bpp) each, out of PCSelectLZ
local function selectTiles(x, rows)
  local lz = sym(x, "PCSelectLZ")
  if not (lz and x.gen2LzAt) then return nil end
  local ok, bytes = pcall(x.gen2LzAt, x, lz.bank, lz.address)
  if not (ok and type(bytes) == "table") then return nil end
  local tiles = {}
  for _, r in ipairs(rows) do
    local t = r.tile
    if not tiles[t + 1] and #bytes >= (t + 1) * 16 then
      local one = {}
      for i = 1, 16 do one[i] = bytes[t * 16 + i] end
      tiles[t + 1] = one
    end
  end
  return tiles
end

-- ---------------------------------------------------------------- billsPC149
local function cgbPal(x)
  local cg = sym(x, "_CGB_BillsPC")
  local gp, ld = sym(x, "GetPredefPal"), sym(x, "LoadHLPaletteIntoDE")
  local pp, fb = sym(x, "PredefPals"), sym(x, "FillBoxCGB", "FillBoxWithByte")
  local am = sym(x, "wAttrmap", "wAttrMap")
  if not (cg and gp and ld and pp and fb and am) then return nil end
  local ops = H.decode(x, cg.bank, cg.address, 40, true)
  local out = {}
  for i, o in ipairs(ops) do
    local nx = ops[i + 1]
    if o.op == 0x3E and nx and nx.op == 0xCD and nx.w == gp.address and not out.screen then
      out.screenId = o.b1
      out.screen = palAt(x, pp.bank, pp.address + o.b1 * 8)
    elseif o.op == 0x21 and nx and nx.op == 0xCD and nx.w == ld.address and o.w >= 0x4000 and not out.empty then
      out.empty = palAt(x, cg.bank, o.w)
    elseif o.op == 0x21 and o.w and o.w >= am.address and o.w < am.address + 360 and nx and nx.op == 0x01 then
      local z = o.w - am.address
      local bx, by = z % 20, math.floor(z / 20)
      local h, w = math.floor(nx.w / 256), nx.w % 256
      out.well = { x1 = bx, y1 = by, x2 = bx + w - 1, y2 = by + h - 1 }
    end
    if o.op == 0xC9 then break end
  end
  if not (out.screen and out.well) then return nil end
  return out
end
M._cgbPal = cgbPal

-- the line a save question asks: `ld hl, text / call MenuTextbox` in the
-- routine (Prism's text through its own decoder)
local function menuTextQuestion(x, ...)
  local r = sym(x, ...)
  local mt = sym(x, "MenuTextbox", "MenuTextBox")
  if not (r and mt) then return nil end
  local ops = H.decode(x, r.bank, r.address, 12, true)
  for i, o in ipairs(ops) do
    if o.op == 0x21 and ops[i + 1] and ops[i + 1].op == 0xCD and ops[i + 1].w == mt.address then
      if x.version == "prism" then return H.prismText(x, r.bank, o.w) end
      local ok, v = pcall(x.decodeGen2TextAt, x, r.bank, o.w, charmap(x), true)
      return ok and type(v) == "string" and (v:gsub("%s+$", "")) or nil
    end
  end
  return nil
end
M._menuTextQuestion = menuTextQuestion

local function movePC(x)
  local mh = sym(x, "_MovePKMNWithoutMail.MenuHeader")
  if not mh then return nil end
  local out = { strings = {} }
  out.sub = menuHeader(x, mh.bank, mh.address)
  if not (out.sub and out.sub.items) then return nil end
  -- the arrows beside the box name
  local ba = sym(x, "BillsPC_MoveMonWOMail_BoxNameAndArrows")
  local tm = tilemapBase(x)
  if ba and tm then
    local arrows, cell = {}, nil
    for _, o in ipairs(H.decode(x, ba.bank, ba.address, 12)) do
      if o.op == 0x21 and o.w and o.w >= tm and o.w < tm + 360 then cell = { x = (o.w - tm) % 20, y = math.floor((o.w - tm) / 20) }
      elseif o.op == 0x36 and cell then arrows[#arrows + 1] = { x = cell.x, y = cell.y, code = o.b1 } cell = nil end
    end
    if #arrows > 0 then out.arrows = arrows end
  end
  -- the insert cursor
  local ic = sym(x, "BillsPC_UpdateInsertCursor.OAM")
  if ic then
    local rows = oamRows(x, ic.bank, ic.address)
    if #rows > 0 then out.insert = { oam = rows, tiles = selectTiles(x, rows) } end
  end
  -- "Saving... Leave ON!"
  local im = sym(x, "MovePKMNWithoutMail_InsertMon")
  local lo = sym(x, "MovePKMNWithoutMail_InsertMon.Saving_LeaveOn")
  if im and tm then
    local box, at, delay
    local ops = H.decode(x, im.bank, im.address, 20, true)
    for i, o in ipairs(ops) do
      if o.op == 0x21 and o.w and o.w >= tm and o.w < tm + 360 then
        local c = { x = (o.w - tm) % 20, y = math.floor((o.w - tm) / 20) }
        local nx = ops[i + 1]
        if nx and nx.op == 0x01 and not box then
          box = { x = c.x, y = c.y, w = nx.w % 256 + 2, h = math.floor(nx.w / 256) + 2 }
        elseif not at then at = c end
      elseif o.op == 0x0E and box and at and not delay and ops[i + 1] and ops[i + 1].op == 0xCD then delay = o.b1 end
    end
    out.saving = { box = box, at = at, delay = delay, text = lo and atString(x, lo.bank, lo.address) or nil }
  end
  -- the room check
  local cs = sym(x, "BillsPC_CheckSpaceInDestination")
  local wps = sym(x, "WaitPlaySFX")
  if cs then
    local es = {}
    local ops = H.decode(x, cs.bank, cs.address, 30, true)
    for i, o in ipairs(ops) do
      if o.op == 0x1E then es[#es + 1] = o.b1 end
      if o.op == 0x11 and ops[i + 1] and wps and ops[i + 1].op == 0xCD and ops[i + 1].w == wps.address then out.noRoomSfx = o.w end
      if o.op == 0x0E and not out.noRoomDelay then out.noRoomDelay = o.b1 end
      if o.op == 0xC9 and i > 4 and #es >= 2 and out.noRoomDelay then break end
    end
    -- `ld e, box / jr` then `.party: ld e, party`
    if #es >= 2 then out.boxRows, out.partyRows = es[1], es[2] end
  end
  -- the save question, and whether the party's MAIL is checked first
  out.question = menuTextQuestion(x, "StartMoveMonWOMail_SaveGame", "StartMovePkmnWOMail_SaveGame")
  out.mailCheck = sym(x, "IsAnyMonHoldingMail") ~= nil
  local pl = sym(x, "BillsPC_PressLeft")
  if pl then
    for _, o in ipairs(H.decode(x, pl.bank, pl.address, 10, true)) do
      if o.op == 0x36 then out.lastBox = o.b1 break end
    end
  end
  return out
end
M._movePC = movePC

local function billsPC149(x)
  if x.version ~= "gold" and x.version ~= "silver" and x.version ~= "crystal" then return nil end
  local out = { pal = cgbPal(x), move = movePC(x) }
  if not (out.pal or out.move) then return nil end
  return out
end
M._billsPC149 = billsPC149

-- ---------------------------------------------------------------- glyphs149
-- Polished Crystal's charmap.asm: the characters at the codes its font
-- draws and the manifest charmap leaves unnamed (TEXT ENCODING constants,
-- not cartridge data).
M.POLISHED_NAMES = {
  [0xBA] = "\226\128\156", -- left double quote
  [0xBB] = "\226\128\157", -- right double quote
  [0xC0] = "\226\128\153", -- apostrophe (the curly one)
  [0xCC] = "\195\173",     -- i acute
  [0xD7] = "P",            -- the PP mark's P ("10PP")
  [0xD8] = "&",
  [0xD9] = "\226\153\170", -- music note
  [0xDA] = "\226\153\165", -- heart
  [0xDB] = "\195\151",     -- multiplication sign
  [0xDD] = "%",
  [0xDF] = "#",
}

-- the FontNormal tile at `code` has ink (1bpp, 8 bytes a tile from $80)
local function inked(x, font, code)
  if not font then return true end
  for i = 0, 7 do
    local b = byte(x, font.bank, font.address + (code - 0x80) * 8 + i)
    if b and b ~= 0 then return true end
  end
  return false
end

function M.glyphs(x)
  if type(x) ~= "table" then return nil end
  if x._glyphs149 ~= nil then return x._glyphs149 or nil end
  x._glyphs149 = false
  if x.version ~= "polishedcrystal" then return nil end
  local cm = charmap(x) or {}
  local font = sym(x, "FontNormal", "FontTiles")
  local out = {}
  for code, s in pairs(M.POLISHED_NAMES) do
    local g = cm[tostring(code)]
    local unnamed = type(g) ~= "string" or g:match("^{BYTE:") ~= nil
    if unnamed and inked(x, font, code) then out[code] = s end
  end
  if next(out) then x._glyphs149 = out end
  return x._glyphs149 or nil
end

-- textGlyph asks here for a code the charmap leaves unnamed
function M.glyph(x, value)
  local g = M.glyphs(x)
  return g and g[value] or nil
end

local function glyphs149(x)
  local g = M.glyphs(x)
  if not g then return nil end
  local out = {}
  for code, s in pairs(g) do out[#out + 1] = { code = code, seq = s } end
  table.sort(out, function(p, q) return p.code < q.code end)
  return out
end
M._glyphs149 = glyphs149

-- ---------------------------------------------------------------- prismPC149
-- PRISM: Bill's PC is Crystal's engine (bills_pc.asm) with mixed-case,
-- partly compressed strings and few local labels.  The labels the round 148
-- / 149 readers walk are found in Prism's own code, then both readers run
-- over a view of the extractor that answers them; every string is decoded
-- again through Prism's text decoder (PlaceText ends on its own codes).
--   _BillsPC.MenuHeader      `ld hl, nn / call LoadMenuHeader` in _BillsPC
--   _BillsPC.strings / .Jumptable  the MenuData's strings, the item count
--   _BillsPC.PCWhatText      `ld hl, nn / call PrintText` in _BillsPC
--   *.PartyPKMN, *.CancelString, *.Current, ...  the routine's `ld de, nn`
--   _DepositPKMN.Init        the first entry of the table after its `ret`
--   *.MenuHeader / *.OAM     the routine's `ld hl, nn` (nn >= $4000)
--   wTilemap                 ClearTilemap's `ld hl, nn / ld bc, 360`
local function firstOp(x, s, op, cap, pred)
  if not s then return nil end
  for _, o in ipairs(H.decode(x, s.bank, s.address, cap or 40, true)) do
    if o.op == op and o.w and (not pred or pred(o)) then return o end
    if o.op == 0xC9 or o.op == 0xC3 then break end
  end
  return nil
end

local function prismLabels(x)
  local L = {}
  local function at(bank, a) return a and { bank = bank, address = a } or nil end
  local function de(name, n)
    local s = sym(x, name)
    if not s then return nil end
    local k = 0
    for _, o in ipairs(H.decode(x, s.bank, s.address, 60, true)) do
      if o.op == 0x11 and o.w and o.w >= 0x4000 and o.w < 0x8000 then
        k = k + 1
        if k == (n or 1) then return at(s.bank, o.w) end
      end
      if o.op == 0xC9 then break end
    end
    return nil
  end
  local function hlHigh(name, cap)
    local s = sym(x, name)
    local o = firstOp(x, s, 0x21, cap, function(o) return o.w >= 0x4000 end)
    return o and at(s.bank, o.w) or nil
  end
  -- wTilemap: BillsPC_PlaceText's own `hlcoord 0, 15` = wTilemap + 300
  do
    local o = firstOp(x, sym(x, "BillsPC_PlaceText", "BillsPC_PlaceString"), 0x21)
    if o and o.w >= 0xC000 + 300 then L.wTilemap = at(0, o.w - 300) end
  end
  for _, n in ipairs({ "ClearTilemap", "ClearTileMap", "ClearTilemapNoDelay", "ClearTileMapNoDelay", "ClearBGMap" }) do
    local c = sym(x, n)
    if c and not L.wTilemap then
      local d = H.decode(x, c.bank, c.address, 8, true)
      for i, o in ipairs(d) do
        if o.op == 0x21 and d[i + 1] and d[i + 1].op == 0x01 and d[i + 1].w == 360 then L.wTilemap = at(0, o.w) break end
      end
    end
  end
  -- _BillsPC: the menu, its strings, the "What?" line
  local bp = sym(x, "_BillsPC")
  local lmh, pt = sym(x, "LoadMenuHeader"), sym(x, "PrintText")
  if bp and lmh then
    local ops = H.decode(x, bp.bank, bp.address, 90, true)
    for i, o in ipairs(ops) do
      local nx = ops[i + 1]
      if o.op == 0x21 and nx and nx.op == 0xCD and nx.w == lmh.address and not L["_BillsPC.MenuHeader"] then
        L["_BillsPC.MenuHeader"] = at(bp.bank, o.w)
      elseif o.op == 0x21 and nx and pt and nx.op == 0xCD and nx.w == pt.address and not L["_BillsPC.PCWhatText"] then
        L["_BillsPC.PCWhatText"] = at(bp.bank, o.w)
      end
    end
  end
  local mh = L["_BillsPC.MenuHeader"]
  if mh then
    local md = word(x, mh.bank, mh.address + 5)
    local items, strs = md and word(x, mh.bank, md + 2), md and word(x, mh.bank, md + 6)
    local n = items and byte(x, mh.bank, items)
    if strs and n and n > 0 and n < 10 then
      L["_BillsPC.strings"] = at(mh.bank, strs)
      local p = strs
      for _ = 1, n do
        for k = 0, 30 do if byte(x, mh.bank, p + k) == 0x50 then p = p + k + 1 break end end
      end
      L["_BillsPC.Jumptable"] = at(mh.bank, p)
    end
  end
  L.BillsPC_PlaceString = sym(x, "BillsPC_PlaceString", "BillsPC_PlaceText")
  L["BillsPC_BoxName.PartyPKMN"] = de("BillsPC_BoxName")
  -- RefreshTextboxes' row printer: the CANCEL string is its `ld de, nn`
  local rt = sym(x, "BillsPC_RefreshTextboxes")
  if rt then
    for _, o in ipairs(H.decode(x, rt.bank, rt.address, 40, true)) do
      if o.op == 0xCD and o.w and o.w >= 0x4000 then
        local c = firstOp(x, { bank = rt.bank, address = o.w }, 0x11, 12, function(q) return q.w >= 0x4000 end)
        if c then L["BillsPC_RefreshTextboxes.CancelString"] = at(rt.bank, c.w) break end
      end
      if o.op == 0xC9 then break end
    end
  end
  -- _DepositPKMN's jumptable
  local dp = sym(x, "_DepositPKMN")
  if dp then
    for _, o in ipairs(H.decode(x, dp.bank, dp.address, 60, true)) do
      if o.op == 0xC9 then
        local w = word(x, dp.bank, o.pc + 1)
        if w and w >= 0x4000 then L["_DepositPKMN.Init"] = at(dp.bank, w) end
        break
      end
    end
  end
  L["BillsPC_UpdateSelectionCursor.OAM"] = hlHigh("BillsPC_UpdateSelectionCursor")
  L["BillsPC_UpdateInsertCursor.OAM"] = hlHigh("BillsPC_UpdateInsertCursor")
  L["BillsPC_Withdraw.MenuHeader"] = hlHigh("BillsPC_Withdraw")
  L["BillsPC_ChangeBoxSubmenu.MenuHeader"] = hlHigh("BillsPC_ChangeBoxSubmenu")
  L["_ChangeBox_MenuHeader"] = sym(x, "_ChangeBox_MenuHeader", "_ChangeBox_menudataheader")
  L["BillsPC_PrintBoxName.Current"] = de("BillsPC_PrintBoxName")
  L["BillsPC_PrintBoxCountAndCapacity.Pokemon"] = de("BillsPC_PrintBoxCountAndCapacity", 1)
  L["BillsPC_PrintBoxCountAndCapacity.OutOf20"] = de("BillsPC_PrintBoxCountAndCapacity", 2)
  L["BillsPC_PlaceChooseABoxString.ChooseABox"] = de("BillsPC_PlaceChooseABoxString")
  L["BillsPC_PlaceWhatsUpString.WhatsUp"] = de("BillsPC_PlaceWhatsUpString")
  L["BillsPC_PlaceEmptyBoxString_SFX.NoMonString"] = de("BillsPC_PlaceEmptyBoxString_SFX")
  -- the mover
  local mv = sym(x, "_MovePKMNWithoutMail")
  local cmh = sym(x, "CopyMenuHeader")
  if mv and cmh then
    local ops = H.decode(x, mv.bank, mv.address, 400, true)
    for i, o in ipairs(ops) do
      local nx = ops[i + 1]
      if o.op == 0x21 and nx and nx.op == 0xCD and nx.w == cmh.address then
        L["_MovePKMNWithoutMail.MenuHeader"] = at(mv.bank, o.w) break
      end
    end
  end
  L.MovePKMNWithoutMail_InsertMon = sym(x, "MovePKMNWithoutMail_InsertMon", "MovePKMNWitoutMail_InsertMon")
  L["MovePKMNWithoutMail_InsertMon.Saving_LeaveOn"] = de(L.MovePKMNWithoutMail_InsertMon and "MovePKMNWitoutMail_InsertMon" or "")
  L.WaitPlaySFX = sym(x, "WaitPlaySFX")
  -- _CGB_BillsPC: the layout id _DepositPKMN.Init hands BillsPC_ApplyPalettes
  -- (`ld a, n / call`), GetSGBLayout's `rst $28` table entry n; PredefPals
  -- from GetPredefPal's `ld bc, nn`; wAttrmap from WipeAttrMap's `ld hl, nn`
  local init, ap, gsl = L["_DepositPKMN.Init"], sym(x, "BillsPC_ApplyPalettes"), sym(x, "GetSGBLayout")
  if init and ap and gsl then
    local id
    local ops = H.decode(x, init.bank, init.address, 40, true)
    for i, o in ipairs(ops) do
      if o.op == 0x3E and ops[i + 1] and ops[i + 1].op == 0xCD and ops[i + 1].w == ap.address then id = o.b1 break end
    end
    for _, o in ipairs(H.decode(x, gsl.bank, gsl.address, 20, true)) do
      if o.op == 0xEF and id then
        local w = word(x, gsl.bank, o.pc + 1 + id * 2)
        if w then L._CGB_BillsPC = at(gsl.bank, w) end
        break
      end
    end
  end
  local gpp = sym(x, "GetPredefPal")
  local o = firstOp(x, gpp, 0x01)
  if o and gpp then L.PredefPals = at(gpp.bank, o.w) end
  local wam = sym(x, "WipeAttrMap", "WipeAttrmap")
  o = firstOp(x, wam, 0x21)
  if o then L.wAttrmap = at(0, o.w) end
  return L
end
M._prismLabels = prismLabels

-- a view of the extractor whose symbol() also answers the labels above
local function prismView(x, L)
  local v = setmetatable({ prismPC149 = true }, { __index = x })
  function v.symbol(self, name)
    local l = L[name]
    if l then return { bank = l.bank, address = l.address, name = name } end
    return x.symbol(x, name)
  end
  return v
end

-- Prism text at (bank, a): a compressed run (it opens with $03) through
-- Prism's decoder, otherwise plain charmap bytes up to "@" ($50) or the
-- text end PlaceText stops on ($57); trailing spaces are kept ("Stored ")
local function ptext(x, l)
  if not l then return nil end
  if byte(x, l.bank, l.address) == 0x03 then
    local ok, t = pcall(x.gen2PrismDecodeTextAt, x, l.bank, l.address, charmap(x))
    if not (ok and type(t) == "string") then return nil end
    return (t:gsub("[\n\f\v]+$", ""))
  end
  local cm = charmap(x)
  local out = {}
  for i = 0, 40 do
    local c = byte(x, l.bank, l.address + i)
    if not c or c == 0x50 or c == 0x57 then return table.concat(out) end
    local ok, g = pcall(x.textGlyph, x, cm, c)
    out[#out + 1] = ok and g or "?"
  end
  return nil
end
M._ptext = ptext

local function prismPC149(x)
  if x.version ~= "prism" then return nil end
  local L = prismLabels(x)
  local v = prismView(x, L)
  local okP, pc = pcall(require("src.import.Gen2Parity148")._billsPC148, v)
  if not (okP and type(pc) == "table") then return nil end
  -- the box name's cell: the last `hlcoord` before BillsPC_BoxName's
  -- `jp PlaceString` (the 148 walk reads on into PCMonInfo)
  local bn, tm = sym(x, "BillsPC_BoxName"), L.wTilemap
  if bn and tm then
    for _, o in ipairs(H.decode(x, bn.bank, bn.address, 30, true)) do
      if o.op == 0x21 and o.w and o.w >= tm.address and o.w < tm.address + 360 and o.pc > bn.address then
        pc.boxName.at = { x = (o.w - tm.address) % 20, y = math.floor((o.w - tm.address) / 20) }
      end
      if o.op == 0xC3 or o.op == 0xC9 then break end
    end
  end
  -- every string again through Prism's decoder
  pc.top.what = ptext(x, L["_BillsPC.PCWhatText"]) or pc.top.what
  pc.list.cancel = ptext(x, L["BillsPC_RefreshTextboxes.CancelString"]) or pc.list.cancel
  pc.boxName.party = ptext(x, L["BillsPC_BoxName.PartyPKMN"]) or pc.boxName.party
  for _, n in ipairs({ "ChooseaPKMN", "WhatsUp", "ReleasePKMN", "MoveToWhere", "ItsYourLastPKMN", "TheresNoRoom",
      "NoMoreUsablePKMN", "RemoveMail", "ReleasedPKMN", "Bye", "Stored", "Got", "Non", "BoxFull", "PartyFull",
      "NoReleasingEGGS" }) do
    local s = sym(x, "PCString_" .. n)
    pc.strings[n] = (s and ptext(x, s)) or pc.strings[n]
  end
  -- DepositPokemon prints the name at PlaceText's next cell, which leaves
  -- one blank after the line (a compressed run's last space decodes away)
  if pc.strings.Stored and not pc.strings.Stored:find("%s$") then pc.strings.Stored = pc.strings.Stored .. " " end
  for _, n in ipairs({ "CantDepositThis", "CantReleaseThis", "CantMoveThisPKMN" }) do
    local s = sym(x, "PCString_" .. n)
    if s then pc.strings[n] = ptext(x, s) end
  end
  local ch = pc.change or {}
  if ch.current then ch.current.text = ptext(x, L["BillsPC_PrintBoxName.Current"]) or ch.current.text end
  if ch.count then
    if ch.count.label then ch.count.label.text = ptext(x, L["BillsPC_PrintBoxCountAndCapacity.Pokemon"]) or ch.count.label.text end
    ch.count.outOf = ptext(x, L["BillsPC_PrintBoxCountAndCapacity.OutOf20"]) or ch.count.outOf
  end
  ch.question = menuTextQuestion(x, "ChangeBoxSaveGame")
  ch.strings = ch.strings or {}
  ch.strings.choose = ptext(x, L["BillsPC_PlaceChooseABoxString.ChooseABox"]) or ch.strings.choose
  ch.strings.whatsUp = ptext(x, L["BillsPC_PlaceWhatsUpString.WhatsUp"]) or ch.strings.whatsUp
  ch.strings.noMon = ptext(x, L["BillsPC_PlaceEmptyBoxString_SFX.NoMonString"]) or ch.strings.noMon
  local out = { pc = pc, pal = cgbPal(v) }
  local okM, mv = pcall(movePC, v)
  if okM and type(mv) == "table" then
    if mv.saving then mv.saving.text = ptext(x, L["MovePKMNWithoutMail_InsertMon.Saving_LeaveOn"]) or mv.saving.text end
    out.move = mv
  end
  return out
end
M._prismPC149 = prismPC149

-- ---------------------------------------------------------------- polishedPC149
-- POLISHED CRYSTAL: Bill's PC is its own storage system (engine/pc/
-- bills_pc.asm): a 4 x 5 box grid and a 2 x 3 party column of mon icons,
-- the cursor mon's pic / name / level at the top, the box name between
-- arrows, and per-mon menus.  Read here:
--   frames   UseBillsPC's `hlcoord / lb bc / ld de, tiles / call .Box`
--            (CreateBoxBorders: the inside b rows x c columns)
--   rows     its `.SpecialRow` calls (the box's title rule, the party's)
--   grids    `.WriteIconTilemap`'s origin and rows x columns (party, box)
--   start    the cursor's first spot (`ld a, n / ld [wBillsPC_CursorPos], a`;
--            high nibble the row, low the column; row 0 is the box name)
--   info     _GetCursorMon: the pic's cell (PlaceFrontpicAtHL), the
--            nickname, species and level cells
--   boxName  BillsPC_PrintBoxName: its cell and width (names centred)
--   arrows   BillsPC_SetBoxArrows' `hlcoord / ld [hl], n` pair
--   menus    ManageBoxes' StorageMonMenu / PartyMonMenu / BoxMenu headers,
--            their item ids and BillsPC_MenuStrings
local function polishedString(x, bank, a)
  local raw = {}
  for i = 0, 30 do
    local b = byte(x, bank, a + i)
    if not b then return nil end
    if b == 0x53 or b == 0x50 then
      local ok, s = pcall(x.gen2GlyphBytes, x, raw, charmap(x))
      return ok and s or nil, a + i + 1
    end
    raw[#raw + 1] = b
  end
  return nil
end

local function polishedPC149(x)
  if x.version ~= "polishedcrystal" then return nil end
  local ub = sym(x, "UseBillsPC")
  local tm = tilemapBase(x)
  if not (ub and tm) then return nil end
  local box, sr, wit = sym(x, "UseBillsPC.Box"), sym(x, "UseBillsPC.SpecialRow"), sym(x, "UseBillsPC.WriteIconTilemap")
  local cp = sym(x, "wBillsPC_CursorPos")
  local out = { frames = {}, rows = {}, grids = {} }
  local hl, bc
  for _, o in ipairs(H.decode(x, ub.bank, ub.address, 120, true)) do
    if o.op == 0x21 and o.w and o.w >= tm and o.w < tm + 360 then hl = { x = (o.w - tm) % 20, y = math.floor((o.w - tm) / 20) }
    elseif o.op == 0x01 and o.w then bc = { b = math.floor(o.w / 256), c = o.w % 256 }
    elseif o.op == 0x3E and cp then out._a = o.b1
    elseif o.op == 0xEA and cp and o.w == cp.address and out._a then out.start = out._a
    elseif o.op == 0xCD and hl and bc then
      if box and o.w == box.address then out.frames[#out.frames + 1] = { x = hl.x, y = hl.y, w = bc.c + 2, h = bc.b + 2 }
      elseif sr and o.w == sr.address then out.rows[#out.rows + 1] = { x = hl.x, y = hl.y, w = bc.c + 2 }
      elseif wit and o.w == wit.address then out.grids[#out.grids + 1] = { x = hl.x, y = hl.y, rows = bc.b, cols = bc.c } end
    end
    if o.op == 0xC3 then break end
  end
  out._a = nil
  if #out.frames < 2 or #out.grids < 2 then return nil end
  -- the party grid is the narrower one
  table.sort(out.grids, function(p, q) return p.cols < q.cols end)
  out.party, out.box = out.grids[1], out.grids[2]
  out.grids = nil
  -- the cursor mon's cells
  local gc = sym(x, "_GetCursorMon")
  local pf, gn, pl = sym(x, "PlaceFrontpicAtHL"), sym(x, "GetPokemonName"), sym(x, "PrintLevel")
  if gc then
    local info, cells = {}, {}
    for _, o in ipairs(H.decode(x, gc.bank, gc.address, 400, true)) do
      if o.op == 0x21 and o.w and o.w >= tm and o.w < tm + 360 then cells[#cells + 1] = { x = (o.w - tm) % 20, y = math.floor((o.w - tm) / 20), pc = o.pc } end
      local last = cells[#cells]
      if o.op == 0xCD and last then
        if pf and o.w == pf.address then info.pic = { x = last.x, y = last.y, w = 7, h = 7 } end
        if gn and o.w == gn.address then info.species = { x = last.x, y = last.y } end
        if pl and o.w == pl.address then info.level = { x = last.x, y = last.y } break end
      end
    end
    -- the nickname: the cell after the pic's, before the species'
    for i, c in ipairs(cells) do
      if info.pic and info.species and c.pc > 0 and c.y < info.species.y and c.x == info.species.x and not info.nick then info.nick = { x = c.x, y = c.y } end
    end
    out.info = info
  end
  local pbn = sym(x, "BillsPC_PrintBoxName")
  if pbn then
    local cell, w
    for _, o in ipairs(H.decode(x, pbn.bank, pbn.address, 12, true)) do
      if o.op == 0x21 and o.w and o.w >= tm and o.w < tm + 360 and not cell then cell = { x = (o.w - tm) % 20, y = math.floor((o.w - tm) / 20) } end
      if o.op == 0x01 and o.w and not w then w = o.w % 256 end
    end
    out.boxName = cell and { x = cell.x, y = cell.y, w = w or 9 } or nil
  end
  local sa = sym(x, "BillsPC_SetBoxArrows.box_cursors")
  if sa then
    local arrows, cell = {}, nil
    for _, o in ipairs(H.decode(x, sa.bank, sa.address, 8)) do
      if o.op == 0x21 and o.w and o.w >= tm and o.w < tm + 360 then cell = { x = (o.w - tm) % 20, y = math.floor((o.w - tm) / 20) }
      elseif o.op == 0x36 and cell then arrows[#arrows + 1] = { x = cell.x, y = cell.y, code = o.b1 } cell = nil end
    end
    out.arrows = arrows
  end
  -- the menus
  local ms = sym(x, "BillsPC_MenuStrings")
  local names = {}
  if ms then
    local p = ms.address
    for i = 0, 31 do
      local s, nxt = polishedString(x, ms.bank, p)
      if not s then break end
      names[i] = s
      p = nxt
      local mj = sym(x, "BillsPC_MenuJumptable")
      if mj and p >= mj.address then break end
    end
  end
  out.menus = {}
  for key, label in pairs({ storage = "ManageBoxes.StorageMonMenu", party = "ManageBoxes.PartyMonMenu", box = "ManageBoxes.BoxMenu" }) do
    local s = sym(x, label)
    if s then
      local y1, x1, y2, x2 = byte(x, s.bank, s.address + 1), byte(x, s.bank, s.address + 2), byte(x, s.bank, s.address + 3), byte(x, s.bank, s.address + 4)
      local md = word(x, s.bank, s.address + 5)
      local list = md and word(x, s.bank, md + 2)
      local n = list and byte(x, s.bank, list)
      if y1 and n and n > 0 and n < 10 then
        local ids, items = {}, {}
        for i = 1, n do
          ids[i] = byte(x, s.bank, list + i)
          items[i] = names[ids[i]] or "?"
        end
        out.menus[key] = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, ids = ids, items = items }
      end
    end
  end
  -- which string id is which action (BillsPC_MenuJumptable's order is the
  -- strings' order: the words are the cartridge's, the roles pret's)
  out.names = names
  return out
end
M._polishedPC149 = polishedPC149

function M.register(T)
  T.readers.polishedPC149 = polishedPC149
  T.readers.prismPC149 = prismPC149
  T.readers.billsPC149 = billsPC149
  T.readers.glyphs149 = glyphs149
end

return M
