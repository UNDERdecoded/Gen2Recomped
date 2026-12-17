-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 148, read off the player's ROM (field.gen2RomTables).
--
-- enemy148 (all five)
--   How PlaceEnemysName spells <ENEMY> in a battle line, and the lines that
--   use it.  The routine prints wOTClassName, a space string, then the
--   trainer's own name (Battle_GetTrainerName) -- except for the classes it
--   compares wTrainerClass against first (`cp n / jr z, .rival`: RIVAL1 and
--   RIVAL2 on Gold / Silver / Crystal, RIVAL1 only on Prism), which print
--   wRivalName alone.  Polished Crystal compares no class (its rival's party
--   name is the <RIVAL> code) and puts a <CONT> instead of the space when
--   wTextboxFlags bit 4 is up -- which _StdBattleTextbox raises only for the
--   texts in its EnemyLinebreakTable, when class + name (each counted with
--   its "@") reach the `cp n` there.  Polished's CheckPluralTrainer lists the
--   classes that take "want to battle" / "were defeated" / "are about to".
--   `byte` is the text code PlaceNextChar hands to PlaceEnemysName ($3F on
--   Gold / Silver / Crystal, $49 on Prism, $5C on Polished); the texts keep
--   it as {ENEMY} (Data's clean-up drops it at load).
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set; the routine and text names are pret's.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

-- the text code PlaceNextChar dispatches to PlaceEnemysName: a `cp n /
-- jp z, PlaceEnemysName` (Gold / Silver / Crystal) or the `sub base` +
-- `ld hl, table` jump table holding its address (Prism, Polished)
local function enemyByte(x, target)
  local pnc = sym(x, "PlaceNextChar")
  if not pnc then return nil end
  for p = pnc.address, pnc.address + 0x140 do
    local op = byte(x, 0, p)
    if not op then break end
    if op == 0xFE and byte(x, 0, p + 2) == 0xCA and word(x, 0, p + 3) == target then
      return byte(x, 0, p + 1)
    end
    if op == 0xD6 then
      local base = byte(x, 0, p + 1)
      for q = p + 2, p + 10 do
        local tbl = byte(x, 0, q) == 0x21 and word(x, 0, q + 1) or nil
        if tbl and tbl < 0x4000 then
          for i = 0, 40 do
            if word(x, 0, tbl + i * 2) == target then return base + i, base, tbl end
          end
        end
      end
    end
  end
  return nil
end

-- the `cp n / jr z` (or `jr nz` .. `cp n / jr z`) class list of a routine
local function cpList(x, bank, a, cap)
  local out = {}
  for _, o in ipairs(H.decode(x, bank, a, cap or 24)) do
    if o.op == 0xFE and byte(x, bank, o.pc + 2) == 0x28 then out[#out + 1] = o.b1 end
  end
  return out
end

-- the buffer each Prism dispatch handler prints, by the handler's pret name
M.PRISM_FILLS = {
  PlaceEnemyMonNick = "{RAM:wEnemyMonNickname}", PlaceBattleMonNick = "{RAM:wBattleMonNickname}",
  PlaceMonOrItemNameBuffer = "{RAM:wMonOrItemNameBuffer}",
}

-- the text at (bank, address) with the <ENEMY> code kept as {ENEMY} (Prism:
-- and the mon / item codes as the buffers their dispatch handlers print)
local function enemyText(x, bank, addr, code, disp)
  local text
  if x.version == "prism" and x.gen2PrismDecodeTextAt then
    local G = require("src.import.RomExtractorGen2").PRISM_GLYPHS
    local swap = { [code] = "{ENEMY}" }
    if disp then
      for i = 0, 0x1B do
        local w = word(x, 0, disp.tbl + i * 2)
        local name = w and H.labelOf(x, 0, w, "^Place")
        if name and M.PRISM_FILLS[name] then swap[disp.base + i] = M.PRISM_FILLS[name] end
      end
    end
    local old = {}
    for c, v in pairs(swap) do old[c] = G[c] G[c] = v end
    local ok, v = pcall(x.gen2PrismDecodeTextAt, x, bank, addr, charmap(x))
    for c in pairs(swap) do G[c] = old[c] end
    if ok and type(v) == "string" then text = v end
  else
    local ok, v = pcall(x.decodeGen2TextAt, x, bank, addr, charmap(x), true)
    if ok and type(v) == "string" then text = v end
  end
  if not text then return nil end
  text = text:gsub(("{BYTE:%02X}"):format(code), "{ENEMY}"):gsub("%s+$", "")
  return text ~= "" and text or nil
end

-- line name -> the labels the five cartridges give it
M.LINES = {
  wants = { "WantsToBattleText" },
  wantsPlural = { "WantToBattleText" },
  sentOut = { "BattleText_EnemySentOut" },
  defeated = { "BattleText_EnemyWasDefeated" },
  defeatedPlural = { "BattleText_EnemyWereDefeated" },
  withdrew = { "BattleText_EnemyWithdrew", "_EnemyWithdrewText", "Text_EnemyWithdrew", "EnemyWithdrewText" },
  usedOn = { "_EnemyUsedOnText", "Text_EnemyUsedOn", "EnemyUsedOnText" },
  used = { "Text_EnemyUsed" },
  aboutPlural = { "BattleText_EnemyAreAboutToUseWillPlayerSwitchPkmn" },
  lost = { "LostAgainstText" },
  tied = { "TiedAgainstText" },
}

local function enemy148(x)
  local pe = sym(x, "PlaceEnemysName")
  if not pe then return nil end
  local code, dbase, dtbl = enemyByte(x, pe.address)
  if not code then return nil end
  local disp = dbase and dtbl and { base = dbase, tbl = dtbl } or nil
  local out = { byte = code, rivals = {}, texts = {}, sep = " " }
  out.rivals = cpList(x, 0, pe.address, 20)
  -- Polished: the <CONT> PlaceEnemysName puts between class and name when
  -- wTextboxFlags bit 4 is up (`bit 4, a / ld de, space / jr z / ld de, cont`)
  local ops = H.decode(x, 0, pe.address, 20, true)
  for i, o in ipairs(ops) do
    if o.op == 0xCB and o.b1 == 0x67 and ops[i + 1] and ops[i + 1].op == 0x11 and ops[i + 2]
       and ops[i + 2].op == 0x28 and ops[i + 3] and ops[i + 3].op == 0x11 then
      local c = byte(x, 0, ops[i + 3].w)
      local sp = x.manifest and x.manifest.textSpecials
      local role = type(sp) == "table" and (sp[tostring(c)] or sp[c]) or nil
      if role == "ContText" then out.wrapSep = "\v" elseif role then out.wrapSep = "\n" end
    end
  end
  -- _StdBattleTextbox's EnemyLinebreakTable and its `cp n`
  local sbt = sym(x, "_StdBattleTextbox")
  local iwa = sym(x, "IsInWordArray")
  if out.wrapSep and sbt and iwa then
    local tbl, limit, seenCount
    for _, o in ipairs(H.decode(x, sbt.bank, sbt.address, 50, true)) do
      if o.op == 0x21 and not tbl and o.w ~= 0xCFF4 and o.w >= 0x4000 then tbl = o.w end
      if o.op == 0xCD and o.w == iwa.address and not tbl then break end
      if o.op == 0xCD and tbl and o.w ~= iwa.address then seenCount = (seenCount or 0) + 1 end
      if o.op == 0xFE and seenCount and seenCount >= 2 and not limit then limit = o.b1 end
      if o.op == 0xC3 then break end
    end
    if tbl and limit then
      local labels = {}
      for i = 0, 15 do
        local w = word(x, sbt.bank, tbl + i * 2)
        if not w or w == 0xFFFF then break end
        local name = H.labelOf(x, sbt.bank, w, "Text") or H.labelOf(x, sbt.bank, w)
        if name then labels[#labels + 1] = name end
      end
      if #labels > 0 then out.linebreak = { labels = labels, count = limit } end
    end
  end
  local cpt = sym(x, "CheckPluralTrainer")
  if cpt then
    local pl = cpList(x, cpt.bank, cpt.address, 20)
    if #pl > 0 then out.plural = pl end
  end
  for key, labels in pairs(M.LINES) do
    for _, label in ipairs(labels) do
      local s = sym(x, label)
      if s then
        local t = enemyText(x, s.bank, s.address, code, disp)
        if t and t:find("{ENEMY}", 1, true) then out.texts[key] = t out.texts[key .. "Label"] = label break end
      end
    end
  end
  if not out.texts.sentOut then return nil end
  return out
end
M._enemy148 = enemy148

-- ---------------------------------------------------------------- billsPC148
-- GOLD / SILVER / CRYSTAL: Bill's PC as the cartridge lays it out.
--   top      _BillsPC's MenuHeader (corners), its strings, the "What?" line
--   msg      BillsPC_PlaceString: the one-line box and where its text goes
--   boxName  BillsPC_BoxName: the name box over the list, PARTY PKMN string
--   list     BillsPC_RefreshTextboxes: the list box, its two corner tiles,
--            the first name's cell and the rows between names; CANCEL
--   shown    the names on screen (_DepositPKMN.Init's `ld a, n`)
--   info     PCMonInfo: the pic's cell (7x7), level / gender / item cells,
--            the gender and item / mail tile codes, the species name cell
--   cursor   BillsPC_UpdateSelectionCursor's OAM rows (y, x, tile, attr;
--            `swap a` = 16 px per row) and PCSelectLZ's first tile
--   deposit / withdraw  the per-mon submenus (corners, strings)
--   strings  the PCString_* lines
--   change   _ChangeBox: the title box (CURRENT + the box's name), the box
--            list's frame and menu corners / rows, the count box (#MON,
--            n/20), its submenu, the bottom line and its strings
-- Nothing here holds cartridge data; the opcode values are the SM83
-- instruction set and the labels pret's.
local function tilemapBase(x)
  local s = sym(x, "wTilemap", "wTileMap")
  return s and s.address or nil
end

-- the walk of one routine: hlcoord / lb bc / ld de / ld [hl], n / calls
local function walk(x, bank, a, cap, through)
  local tm = tilemapBase(x)
  local out = {}
  for _, o in ipairs(H.decode(x, bank, a, cap or 40, through)) do
    if o.op == 0x21 and tm and o.w and o.w >= tm and o.w < tm + 360 then
      out[#out + 1] = { k = "hl", x = (o.w - tm) % 20, y = math.floor((o.w - tm) / 20), pc = o.pc }
    elseif o.op == 0x01 and o.w then
      out[#out + 1] = { k = "bc", b = math.floor(o.w / 256), c = o.w % 256, pc = o.pc }
    elseif o.op == 0x06 then out[#out + 1] = { k = "b", v = o.b1, pc = o.pc }
    elseif o.op == 0x0E then out[#out + 1] = { k = "c", v = o.b1, pc = o.pc }
    elseif o.op == 0x11 and o.w then out[#out + 1] = { k = "de", w = o.w, pc = o.pc }
    elseif o.op == 0x36 then out[#out + 1] = { k = "put", v = o.b1, pc = o.pc }
    elseif o.op == 0x3E then out[#out + 1] = { k = "a", v = o.b1, pc = o.pc }
    elseif o.op == 0xCD and o.w then out[#out + 1] = { k = "call", w = o.w, pc = o.pc }
    end
  end
  return out
end

local function isCall(x, e, ...)
  if not (e and e.k == "call") then return false end
  for _, n in ipairs({ ... }) do
    local s = sym(x, n)
    if s and s.address == e.w then return true end
  end
  return false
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

-- a MENU_BACKUP_TILES header: corners, then MenuData's flags / count and,
-- for a static menu with its strings inline, those strings
local function menuHeader(x, bank, a)
  local y1, x1, y2, x2 = byte(x, bank, a + 1), byte(x, bank, a + 2), byte(x, bank, a + 3), byte(x, bank, a + 4)
  local md = word(x, bank, a + 5)
  if not (y1 and x1 and y2 and x2 and md) then return nil end
  local out = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, default = byte(x, bank, a + 7) }
  local flags, n = byte(x, bank, md), byte(x, bank, md + 1)
  out.flags, out.count = flags, n
  if n and n > 0 and n < 10 then
    local items, p = {}, md + 2
    for i = 1, n do
      local str, nxt = atString(x, bank, p)
      if not str then return out end
      items[i] = str
      p = nxt
    end
    out.items = items
  end
  return out
end

-- Textbox(hl = corner, b = rows, c = columns) as {x, y, w, h} with the frame
local function textboxAt(seq, i)
  local hl, bc = seq[i], seq[i + 1]
  if hl and hl.k == "hl" and bc and bc.k == "bc" then
    return { x = hl.x, y = hl.y, w = bc.c + 2, h = bc.b + 2 }
  end
  return nil
end

local function firstHl(seq, from)
  for i = from or 1, #seq do if seq[i].k == "hl" then return seq[i], i end end
end

local function billsPC148(x)
  -- r149: Prism's Bill's PC is read through a label map (src/import/Gen2Parity149.lua)
  if x.version ~= "gold" and x.version ~= "silver" and x.version ~= "crystal" and not x.prismPC149 then return nil end
  local out = { strings = {} }
  -- the top menu
  local mh = sym(x, "_BillsPC.MenuHeader")
  local strs = sym(x, "_BillsPC.strings")
  if not (mh and strs) then return nil end
  out.top = menuHeader(x, mh.bank, mh.address)
  if not out.top then return nil end
  out.top.items = {}
  local p = strs.address
  for i = 1, 8 do
    local str, nxt = atString(x, strs.bank, p)
    if not str or str == "" then break end
    out.top.items[i] = str
    p = nxt
    local idx = sym(x, "_BillsPC.Jumptable")
    if idx and p >= idx.address then break end
  end
  local wt = sym(x, "_BillsPC.PCWhatText")
  if wt then
    local ok, v = pcall(x.decodeGen2TextAt, x, wt.bank, wt.address, charmap(x), true)
    if ok and type(v) == "string" then out.top.what = v:gsub("%s+$", "") end
  end
  -- the bottom line box
  local ps = sym(x, "BillsPC_PlaceString")
  if ps then
    local w = walk(x, ps.bank, ps.address, 10)
    local at = { firstHl(w, 3) }
    out.msg = { box = textboxAt(w, 1), at = at[1] and { x = at[1].x, y = at[1].y } or nil }
  end
  -- the box name over the list
  local bn = sym(x, "BillsPC_BoxName")
  local pp = sym(x, "BillsPC_BoxName.PartyPKMN")
  if bn then
    local w = walk(x, bn.bank, bn.address, 30, true)
    local at
    for i = 3, #w do if w[i].k == "hl" then at = w[i] end end
    out.boxName = { box = textboxAt(w, 1), at = at and { x = at.x, y = at.y } or nil,
      party = pp and atString(x, pp.bank, pp.address) or nil }
  end
  -- the list
  local rt = sym(x, "BillsPC_RefreshTextboxes")
  if rt then
    local w = walk(x, rt.bank, rt.address, 30, true)
    local list = { box = textboxAt(w, 1), corners = {} }
    for i, e in ipairs(w) do
      if e.k == "hl" and w[i + 1] and w[i + 1].k == "put" then
        list.corners[#list.corners + 1] = { x = e.x, y = e.y, code = w[i + 1].v }
      end
    end
    for i, e in ipairs(w) do
      if e.k == "hl" and i > 3 and not (w[i + 1] and w[i + 1].k == "put") then list.first = { x = e.x, y = e.y } end
    end
    -- the step: `ld de, n / add hl, de` inside .loop
    for _, o in ipairs(H.decode(x, rt.bank, rt.address, 40, true)) do
      if o.op == 0x11 and o.w and o.w > 0 and o.w % 20 == 0 and o.w <= 80 then list.step = o.w / 20 end
    end
    local cs = sym(x, "BillsPC_RefreshTextboxes.CancelString")
    list.cancel = cs and atString(x, cs.bank, cs.address) or nil
    out.list = list
  end
  local di = sym(x, "_DepositPKMN.Init")
  if di then
    for _, e in ipairs(walk(x, di.bank, di.address, 20)) do
      if e.k == "a" and e.v > 1 and e.v < 10 then out.shown = e.v break end
    end
  end
  -- the mon on the left
  local mi = sym(x, "PCMonInfo")
  if mi then
    local w = walk(x, mi.bank, mi.address, 90, true)
    local info = {}
    local hls = {}
    for _, e in ipairs(w) do if e.k == "hl" then hls[#hls + 1] = e end end
    -- clear 1, clear 2, the pic, the name, the level, the gender, the item
    local function cellAfter(name)
      local s = sym(x, name)
      if not s then return nil end
      for i, e in ipairs(w) do
        if isCall(x, e, name) then
          for j = i - 1, 1, -1 do if w[j].k == "hl" then return { x = w[j].x, y = w[j].y } end end
        end
      end
    end
    info.name = cellAfter("PlaceString")
    info.level = cellAfter("PrintLevel")
    for i, e in ipairs(w) do
      if e.k == "hl" and w[i + 1] and w[i + 1].k == "b" and w[i + 2] and w[i + 2].k == "c" then
        info.pic = { x = e.x, y = e.y, w = w[i + 2].v, h = w[i + 1].v }
      end
    end
    -- `ld a, male / jr nz / ld a, female / hlcoord / ld [hl], a` and the item pair
    local codes = {}
    for _, o in ipairs(H.decode(x, mi.bank, mi.address, 120, true)) do
      if o.op == 0x3E then codes[#codes + 1] = { v = o.b1, pc = o.pc } end
      -- a farcall's bank (`ld a, bank / ld hl, addr / rst $08`) is not a tile
      if o.op == 0xCF and info.gender then codes.mark = #codes + 1 end
      if o.op == 0x77 then
        local cell
        for j = #w, 1, -1 do if w[j].k == "hl" and w[j].pc < o.pc then cell = w[j] break end end
        if cell and #codes >= 2 then
          if not info.gender then
            info.gender = { x = cell.x, y = cell.y, male = codes[#codes - 1].v, female = codes[#codes].v }
          else
            -- the item tile, then (after the mail flag's `ld a, 1`) the mail tile
            local item
            for k = codes.mark or 1, #codes do if codes[k].v > 1 then item = codes[k].v break end end
            info.item = { x = cell.x, y = cell.y, item = item, mail = codes[#codes].v }
          end
          codes.mark = #codes + 1
        end
      end
    end
    out.info = info
  end
  -- the selection cursor
  local oam = sym(x, "BillsPC_UpdateSelectionCursor.OAM")
  if oam then
    local rows = {}
    for i = 0, 40 do
      local y = byte(x, oam.bank, oam.address + i * 4)
      if not y or y == 0xFF then break end
      rows[#rows + 1] = { y = y, x = byte(x, oam.bank, oam.address + i * 4 + 1),
        tile = byte(x, oam.bank, oam.address + i * 4 + 2), attr = byte(x, oam.bank, oam.address + i * 4 + 3) }
    end
    out.cursor = { oam = rows }
    local lz = sym(x, "PCSelectLZ")
    if lz and x.gen2LzAt then
      local okL, bytes = pcall(x.gen2LzAt, x, lz.bank, lz.address)
      if okL and type(bytes) == "table" and #bytes >= 16 then
        -- every tile the OAM rows name, 16 bytes (2bpp) each
        local tiles = {}
        for _, r in ipairs(rows) do
          local t = r.tile
          if not tiles[t + 1] and #bytes >= (t + 1) * 16 then
            local one = {}
            for i = 1, 16 do one[i] = bytes[t * 16 + i] end
            tiles[t + 1] = one
          end
        end
        out.cursor.tiles = tiles
      end
    end
  end
  -- the tiles BillsPC_InitGFX copies into vTiles2 (`ld hl, src / ld de,
  -- $9000 + code * 16 / ld bc, len / call CopyBytes`): the mail / item marks
  -- and the box arrows, 16 bytes (2bpp) per code
  local ig = sym(x, "BillsPC_InitGFX")
  local cpb = sym(x, "CopyBytes")
  if ig and cpb then
    local src, dst, len
    for _, o in ipairs(H.decode(x, ig.bank, ig.address, 30)) do
      if o.op == 0x21 then src = o.w elseif o.op == 0x11 then dst = o.w elseif o.op == 0x01 then len = o.w
      -- (r149: Prism's CopyBytes is `rst $30`)
      elseif ((o.op == 0xCD and o.w == cpb.address) or (o.op == 0xF7 and cpb.address == 0x30))
             and src and dst and len and dst >= 0x9000 and dst < 0x9800 then
        local tiles = {}
        for k = 0, math.floor(len / 16) - 1 do
          local one = {}
          for i = 0, 15 do one[i + 1] = byte(x, ig.bank, src + k * 16 + i) or 0 end
          tiles[tostring(math.floor((dst - 0x9000) / 16) + k)] = one
        end
        out.tiles = tiles
      end
    end
  end
  -- the submenus
  local dh = sym(x, "BillsPCDepositMenuHeader")
  if dh then out.deposit = menuHeader(x, dh.bank, dh.address) end
  local wh = sym(x, "BillsPC_Withdraw.MenuHeader")
  if wh then out.withdraw = menuHeader(x, wh.bank, wh.address) end
  -- the lines
  for _, n in ipairs({ "ChooseaPKMN", "WhatsUp", "ReleasePKMN", "MoveToWhere", "ItsYourLastPKMN", "TheresNoRoom",
      "NoMoreUsablePKMN", "RemoveMail", "ReleasedPKMN", "Bye", "Stored", "Got", "Non", "BoxFull", "PartyFull",
      "NoReleasingEGGS" }) do
    local s = sym(x, "PCString_" .. n)
    if s then out.strings[n] = atString(x, s.bank, s.address) end
  end
  -- CHANGE BOX
  local ch = {}
  local pbn = sym(x, "BillsPC_PrintBoxName")
  if pbn then
    local w = walk(x, pbn.bank, pbn.address, 20)
    local hl = {}
    for _, e in ipairs(w) do if e.k == "hl" then hl[#hl + 1] = e end end
    local b, c
    for _, e in ipairs(w) do if e.k == "b" and not b then b = e.v elseif e.k == "c" and not c then c = e.v end end
    local cur = sym(x, "BillsPC_PrintBoxName.Current")
    if hl[1] and b and c then ch.title = { x = hl[1].x, y = hl[1].y, w = c + 2, h = b + 2 } end
    ch.current = hl[2] and { x = hl[2].x, y = hl[2].y, text = cur and atString(x, cur.bank, cur.address) or nil } or nil
    ch.name = hl[3] and { x = hl[3].x, y = hl[3].y } or nil
  end
  local cb = sym(x, "_ChangeBox")
  local cmh = sym(x, "_ChangeBox_MenuHeader")
  if cb and cmh then
    local w = walk(x, cb.bank, cb.address, 30)
    for i, e in ipairs(w) do
      if e.k == "hl" and w[i + 1] and w[i + 1].k == "bc" then ch.frame = textboxAt(w, i) end
    end
    local m = menuHeader(x, cmh.bank, cmh.address)
    if m then ch.menu = { x1 = m.x1, y1 = m.y1, x2 = m.x2, y2 = m.y2, rows = m.count } end
  end
  local bcc = sym(x, "BillsPC_PrintBoxCountAndCapacity")
  if bcc then
    local w = walk(x, bcc.bank, bcc.address, 30)
    local hl = {}
    for _, e in ipairs(w) do if e.k == "hl" then hl[#hl + 1] = e end end
    local cnt = {}
    if hl[1] and w[2] and w[2].k == "bc" then cnt.box = { x = hl[1].x, y = hl[1].y, w = w[2].c + 2, h = w[2].b + 2 } end
    local lab = sym(x, "BillsPC_PrintBoxCountAndCapacity.Pokemon")
    local of = sym(x, "BillsPC_PrintBoxCountAndCapacity.OutOf20")
    if hl[2] then cnt.label = { x = hl[2].x, y = hl[2].y, text = lab and atString(x, lab.bank, lab.address) or nil } end
    if hl[3] then
      local digits
      for i, e in ipairs(w) do if e.pc > hl[3].pc and e.k == "bc" then digits = e.c break end end
      cnt.num = { x = hl[3].x, y = hl[3].y, digits = digits }
    end
    cnt.outOf = of and atString(x, of.bank, of.address) or nil
    ch.count = cnt
  end
  local sh = sym(x, "BillsPC_ChangeBoxSubmenu.MenuHeader")
  if sh then ch.sub = menuHeader(x, sh.bank, sh.address) end
  local pcs = sym(x, "BillsPC_PlaceChangeBoxString")
  if pcs then
    local w = walk(x, pcs.bank, pcs.address, 12)
    local at = { firstHl(w, 3) }
    ch.msg = { box = textboxAt(w, 1), at = at[1] and { x = at[1].x, y = at[1].y } or nil }
  end
  ch.strings = {}
  for key, n in pairs({ choose = "BillsPC_PlaceChooseABoxString.ChooseABox", whatsUp = "BillsPC_PlaceWhatsUpString.WhatsUp",
      noMon = "BillsPC_PlaceEmptyBoxString_SFX.NoMonString" }) do
    local s = sym(x, n)
    if s then ch.strings[key] = atString(x, s.bank, s.address) end
  end
  out.change = ch
  if not (out.msg and out.boxName and out.list and out.info and out.deposit and out.withdraw) then return nil end
  return out
end
M._billsPC148 = billsPC148

-- ---------------------------------------------------------------- yesNo148
-- Polished Crystal: GetYesNoBoxPosition moves the YES/NO one column left
-- while the Pokegear is up (`ld a, [wInPokegear] / and a / ld bc, nn /
-- ret z / dec b`).  `pokegearDx` is that step; nil where the routine has none.
local function yesNo148(x)
  local g = sym(x, "GetYesNoBoxPosition")
  local w = sym(x, "wInPokegear")
  if not (g and w) then return nil end
  local seen, dx = false, nil
  for _, o in ipairs(H.decode(x, g.bank, g.address, 12, true)) do
    if o.op == 0xFA and o.w == w.address then seen = true end
    if seen and o.op == 0xC8 then dx = 0 end
    if dx then
      if o.op == 0x05 then dx = dx - 1 elseif o.op == 0x04 then dx = dx + 1 end
      if o.op == 0xC9 then break end
    end
  end
  if not dx or dx == 0 then return nil end
  return { pokegearDx = dx }
end
M._yesNo148 = yesNo148

-- ---------------------------------------------------------------- overwrite148
-- AskOverwriteSaveFile, after `call CompareLoadedAndSavedPlayerID`: the line
-- asked when the save on the cartridge is this player's (`jr z` target's
-- `ld hl, text` -- Gold / Silver / Crystal ask AlreadyASaveFileText; Prism
-- and Polished go straight on) and the one asked when it is someone else's
-- (AnotherSaveFileText), and how it is asked: SaveTheGame_yesorno's spot, or
-- Polished's NoYesBox (cursor on NO).
local function overwrite148(x)
  local a = sym(x, "AskOverwriteSaveFile")
  local cmp = sym(x, "CompareLoadedAndSavedPlayerID")
  if not (a and cmp) then return nil end
  local ops = H.decode(x, a.bank, a.address, 40, true)
  local out = {}
  local function textAtHl(i)
    for j = i, math.min(#ops, i + 6) do
      local o = ops[j]
      if o.op == 0x21 and o.w then
        local name = H.labelOf(x, a.bank, o.w, "[Tt]ext$") or ("%02X:%04X"):format(a.bank, o.w)
        return name, j, o.w
      end
      if o.op == 0xC9 then return nil end
    end
  end
  local function asker(j)
    for k = j, math.min(#ops, j + 8) do
      local o = ops[k]
      if o.op == 0xCD then
        local n = H.labelOf(x, 0, o.w) or H.labelOf(x, a.bank, o.w)
        if n and (n:find("yesorno") or n:find("YesNo") or n:find("NoYes")) then return n end
      end
    end
  end
  for i, o in ipairs(ops) do
    if o.op == 0xCD and o.w == cmp.address then
      local nx = ops[i + 1]
      if nx and nx.op == 0x28 then
        local target = nx.pc + 2 + (nx.b1 >= 128 and nx.b1 - 256 or nx.b1)
        for k, q in ipairs(ops) do
          if q.pc == target then
            local name, j = textAtHl(k)
            if name and q.op == 0x21 then out.same = name out.sameAsk = asker(j) end
          end
        end
      end
      local name, j = textAtHl(i + 2)
      if name then out.other = name out.otherAsk = asker(j) end
      break
    end
  end
  if not out.other then return nil end
  -- the lines themselves (Prism's are compressed and local-labelled)
  for _, key in ipairs({ "same", "other" }) do
    local s0 = out[key] and sym(x, out[key])
    if not s0 and out[key] then
      local b, ad = out[key]:match("^(%x%x):(%x%x%x%x)$")
      if b then s0 = { bank = tonumber(b, 16), address = tonumber(ad, 16) } end
    end
    if s0 then
      local t
      if x.version == "prism" then t = H.prismText(x, s0.bank, s0.address)
      else
        local ok, v = pcall(x.decodeGen2TextAt, x, s0.bank, s0.address, charmap(x), true)
        if ok and type(v) == "string" then t = v:gsub("%s+$", "") end
      end
      out[key .. "Text"] = t
    end
  end
  out.noYes = (out.otherAsk and out.otherAsk:find("NoYes")) and true or nil
  return out
end
M._overwrite148 = overwrite148

function M.register(T)
  T.readers.overwrite148 = overwrite148
  T.readers.yesNo148 = yesNo148
  T.readers.enemy148 = enemy148
  T.readers.billsPC148 = billsPC148
end

return M
