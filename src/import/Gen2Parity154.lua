-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 154 READERS (field.gen2RomTables.*, registered in
-- src/import/Gen2RomTables.lua).  Nothing here holds cartridge data: every
-- value is read off the ROM at import.
--
-- monMenuBox154  MonSubmenu's box.  Its MenuHeader is `db flags` then
--                menu_coords (top, left, bottom, right); MonSubmenu.
--                GetTopCoord moves the top to bottom - 2 * (rows + 1) + 1,
--                and PopulateMonMenu starts the labels at MenuBoxCoord2Tile
--                + `ld bc, n` (two rows down, two columns in).  The port drew
--                the box from column 9 on all five cartridges; every one says
--                column 6, so a label up to 11 letters fits.
-- playersPC154   PlayersPCMenuData: the box (menu_coords), the rows' labels
--                (.PlayersPCMenuPointers: `dw routine, string` x7) and the
--                index sets (.WhichPC: `db count, index..., -1`; set 0 = the
--                Pokemon Center's, set 1 = the bedroom's; both stored
--                1-based, row indexes as the cartridge's 0-based values).  Prism keeps its
--                own KrissPCMenuData and is not read.
-- mailboxPC154   MailboxPC: the list's box (TopMenuHeader), the submenu's
--                box and labels (SubMenuHeader -> SubMenuData: `db flags,
--                count`, then the strings).
-- prismAltItem154  Prism's GetMonSubmenuItems swaps ITEM for another row
--                (`ld a, [nn] / bit b, a / ld a, item`) while that status
--                bit is set -- EngineFlags' row for (nn, 1 << b) names the
--                flag the scripts set.  The row runs PokemonActionSubmenu's
--                handler for that item: a SWAP / TOSS menu (its MenuHeader's
--                coords and strings) whose TOSS asks a question and says a
--                line (the `ld hl, nn` texts before MenuTextBox / YesNoBox
--                and MenuTextBoxBackup).
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

-- an "@"-ended string and the address after it (as Gen2Parity153 reads them)
local function nextString(x, bank, a)
  if x.version == "polishedcrystal" and x.gen2PolishedText then
    local okT, chars, after = pcall(x.gen2PolishedText, x, bank, a, 0)
    if not (okT and type(chars) == "table" and type(after) == "number") then return nil end
    local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
    return okG and s or nil, after + 1
  end
  local cm = charmap(x)
  local out = {}
  local p = a
  for _ = 1, 24 do
    local c = byte(x, bank, p)
    if not c then return nil end
    if c == 0x50 then break end
    local okC, g = pcall(x.textGlyph, x, cm, c)
    out[#out + 1] = okC and g or "?"
    p = p + 1
  end
  return table.concat(out), p + 1
end

-- menu_coords after a header's flags byte: { left, top, right, bottom }
local function coords(x, bank, a)
  local top, left = byte(x, bank, a + 1), byte(x, bank, a + 2)
  local bottom, right = byte(x, bank, a + 3), byte(x, bank, a + 4)
  if not (top and left and bottom and right) or right > 19 or bottom > 17 or left > right or top > bottom then return nil end
  return { left, top, right, bottom }
end

local function monMenuBox154(x)
  local hdr = sym(x, "MonSubmenu.MenuHeader", "MonSubmenu.MenuDataHeader")
  if not hdr then
    -- Prism names neither: MonSubmenu's own `ld hl, nn` before LoadMenuHeader
    local ms = sym(x, "MonSubmenu")
    if not ms then return nil end
    local ops = H.decode(x, ms.bank, ms.address, 12, true)
    for i, o in ipairs(ops) do
      if o.op == 0x21 and ops[i + 1] and ops[i + 1].op == 0xCD then hdr = { bank = ms.bank, address = o.w } break end
    end
    if not hdr then return nil end
  end
  local top, left = byte(x, hdr.bank, hdr.address + 1), byte(x, hdr.bank, hdr.address + 2)
  local bottom, right = byte(x, hdr.bank, hdr.address + 3), byte(x, hdr.bank, hdr.address + 4)
  if not (top and left and bottom and right) or left > 19 or right > 19 or bottom > 17 or left >= right then return nil end
  -- PopulateMonMenu: `ld bc, n` after MenuBoxCoord2Tile; the row step is the
  -- loop's second `ld bc, n`
  local labelDx, labelDy, step = 2, 2, 2
  local pm = sym(x, "PopulateMonMenu")
  if pm then
    local seen = 0
    for _, o in ipairs(H.decode(x, pm.bank, pm.address, 16, true)) do
      if o.op == 0x01 then
        seen = seen + 1
        if seen == 1 then labelDy, labelDx = math.floor(o.w / 20), o.w % 20
        elseif seen == 2 then step = math.floor(o.w / 20) break end
      end
    end
  end
  return { left = left, right = right, bottom = bottom, labelDx = labelDx, labelDy = labelDy, step = step }
end
M._monMenuBox154 = monMenuBox154

local function playersPC154(x)
  local hdr = sym(x, "PlayersPCMenuData")
  local ptrs = sym(x, "PlayersPCMenuData.PlayersPCMenuPointers")
  if not (hdr and ptrs) then return nil end
  local box = coords(x, hdr.bank, hdr.address)
  if not box then return nil end
  local labels = {}
  for i = 0, 6 do
    local sa = word(x, ptrs.bank, ptrs.address + i * 4 + 2)
    if not sa or sa < 0x4000 or sa >= 0x8000 then break end
    labels[i + 1] = nextString(x, ptrs.bank, sa) -- (1-based: index i + 1)
  end
  local sets = {}
  local wp = sym(x, "PlayersPCMenuData.WhichPC", "PlayersPCMenuData.PlayersPCMenuList1")
  if wp then
    local a = wp.address
    for set = 0, 3 do
      local n = byte(x, wp.bank, a)
      if not n or n < 1 or n > 7 then break end
      local list = {}
      for k = 1, n do list[k] = byte(x, wp.bank, a + k) end
      if byte(x, wp.bank, a + n + 1) ~= 0xFF then break end
      sets[set + 1] = list -- (1-based: set + 1)
      a = a + n + 2
    end
  end
  if next(labels) == nil then return nil end
  return { box = box, labels = labels, sets = sets }
end
M._playersPC154 = playersPC154

local function mailboxPC154(x)
  local top = sym(x, "MailboxPC.TopMenuHeader", "MailboxPC.TopMenuDataHeader")
  local sub = sym(x, "MailboxPC.SubMenuHeader", "MailboxPC.SubMenuDataHeader")
  if not (top and sub) then return nil end
  local tbox, sbox = coords(x, top.bank, top.address), coords(x, sub.bank, sub.address)
  local md = word(x, sub.bank, sub.address + 5)
  if not (tbox and sbox and md and md >= 0x4000 and md < 0x8000) then return nil end
  local n = byte(x, sub.bank, md + 1) or 0
  local labels, a = {}, md + 2
  for k = 1, math.min(n, 6) do
    local s, after = nextString(x, sub.bank, a)
    if not (s and after) then break end
    labels[k] = s
    a = after
  end
  -- the list's rows: the scrolling menu data's `db rows` (TopMenuData + 2)
  local tmd = word(x, top.bank, top.address + 5)
  local rows = tmd and byte(x, top.bank, tmd + 1)
  return { list = tbox, sub = sbox, labels = labels, rows = rows }
end
M._mailboxPC154 = mailboxPC154

local function prismAltItem154(x)
  if x.version ~= "prism" then return nil end
  local g = sym(x, "GetMonSubmenuItems")
  local opts = sym(x, "MonMenuOptions")
  local act = sym(x, "PokemonActionSubmenu")
  local ef = sym(x, "EngineFlags")
  if not (g and opts and act and ef) then return nil end
  local ops = H.decode(x, g.bank, g.address, 80, true)
  local addr, bit, item
  for i, o in ipairs(ops) do
    local b2, b3 = ops[i + 1], ops[i + 2]
    if o.op == 0xFA and b2 and b2.op == 0xCB and b3 and b3.op == 0x3E then
      local cb = b2.b1 or byte(x, g.bank, (b2.at or 0) + 1)
      if cb and cb >= 0x47 and cb <= 0x7F and cb % 8 == 7 then
        addr, bit, item = o.w, math.floor((cb - 0x40) / 8), b3.b1
        break
      end
    end
  end
  if not (addr and item) then return nil end
  local value
  for i = 0, 60 do
    local c = byte(x, opts.bank, opts.address + i * 3)
    if not c or c == 0xFF then break end
    if c == 1 and byte(x, opts.bank, opts.address + i * 3 + 1) == item then value = byte(x, opts.bank, opts.address + i * 3 + 2) end
  end
  local flag
  for i = 0, 255 do
    local w, m = word(x, ef.bank, ef.address + i * 3), byte(x, ef.bank, ef.address + i * 3 + 2)
    if not w then break end
    if w == addr and m == 2 ^ bit then flag = i break end
  end
  -- PokemonActionSubmenu's IsInArray table: `ld hl, nn` then `db item, dw handler` rows
  local tbl
  for _, o in ipairs(H.decode(x, act.bank, act.address, 12, true)) do
    if o.op == 0x21 and o.w >= 0x4000 then tbl = o.w end
  end
  local handler
  if tbl then
    for i = 0, 40 do
      local it = byte(x, act.bank, tbl + i * 3)
      if not it or it == 0xFF then break end
      if it == item then handler = word(x, act.bank, tbl + i * 3 + 1) break end
    end
  end
  local out = { item = item, value = value, flag = flag, statusAddr = addr, bit = bit }
  if not handler then return out end
  -- decoded straight through its jumps, up to the first byte an `ld hl`
  -- points at past the handler (the texts sit inline after the code)
  local hops = H.decode(x, act.bank, handler, 80, true)
  local cm = (function() local ok, c = pcall(x.readSourceTable, x, "charmap") return ok and c or nil end)()
  local function textAt(a)
    local ok, t = pcall(x.gen2PrismDecodeTextAt, x, act.bank, a, cm)
    if ok and type(t) == "string" then t = t:gsub("%s+$", "") end
    return ok and type(t) == "string" and t ~= "" and t or nil
  end
  local hlList, dataAt = {}, 0x8000
  for _, o in ipairs(hops) do
    if o.pc >= dataAt then break end
    if o.op == 0x21 and o.w and o.w >= 0x4000 and o.w < 0x8000 then
      hlList[#hlList + 1] = o.w
      if o.w > handler and o.w < dataAt then dataAt = o.w end
    end
  end
  -- the first `ld hl` is the menu header
  local hdr = hlList[1]
  if hdr then
    out.box = coords(x, act.bank, hdr)
    local md = word(x, act.bank, hdr + 5)
    if md and md >= 0x4000 and md < 0x8000 then
      local n = byte(x, act.bank, md + 1) or 0
      local labels, a = {}, md + 2
      for k = 1, math.min(n, 4) do
        local str, after = nextString(x, act.bank, a)
        if not (str and after) then break end
        labels[k] = str
        a = after
      end
      out.labels = labels
    end
  end
  -- the texts the handler prints, in order (nothing held / toss? / tossed)
  local texts = {}
  for k = 2, #hlList do
    local t = textAt(hlList[k])
    if t then texts[#texts + 1] = t end
  end
  out.texts = texts
  return out
end
M._prismAltItem154 = prismAltItem154

function M.register(T)
  T.readers.prismAltItem154 = prismAltItem154
  T.readers.monMenuBox154 = monMenuBox154
  T.readers.playersPC154 = playersPC154
  T.readers.mailboxPC154 = mailboxPC154
end

return M
