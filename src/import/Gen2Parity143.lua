-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 143, read off the player's ROM (field.gen2RomTables).
--
-- party143 (all five)
--   The party menu as WritePartyMenuTilemap lays it out: each Place* routine
--   its jumptable names starts with `ld hl, <tilemap cell>`, so the cell is
--   read off that operand (minus wTilemap, or the address ClearTileMap fills
--   from when the manifest has no wTilemap); the slash PlacePartyMenuHPDigits
--   writes between the two numbers (`ld a, <tile> / ld [hl+], a`), the level
--   tile PlacePartyMonLevel writes, the gender tiles PlacePartyMonGender picks
--   (Polished), the quality lists PartyMenuQualityPointers keeps (Default /
--   BTLTower), PlacePartyMenuText's box and string cells, and the Battle
--   Tower state strings PlacePartyMonBattleTower prints (Polished).
-- polishedBT143 (Polished Crystal)
--   BT_PartySelect's menus (Enter / Summary / Cancel, the banned two),
--   BT_ConfirmPartySelection's Yes / No and its line, BT_SwapRentals' line
--   and its "between teams" error -- each MenuHeader's cells and labels.
-- glyphs143 (Polished Crystal)
--   The codes its charmap leaves unnamed that the ROM's own code names: the
--   battle menu's two-tile party button (gen2BattleMenuMon) is "PK" "MN",
--   the party menu's HP slash is "/".  Text decoding and the font use them.
-- Nothing here holds cartridge data.  The ld / ld [hl+] / jr opcode values
-- below are the SM83 instruction set; the jumptable order (names, HP bar, HP
-- digits, level, status) is pret's, the same on every Gen 2 build.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

-- the bytes up to (not including) the next text end, decoded
local function label(x, bank, a)
  local ends = (x.textTables and x:textTables().ends) or { [0x50] = true }
  local raw = {}
  for i = 0, 40 do
    local b = byte(x, bank, a + i)
    if not b then return nil, a end
    if ends[b] then
      local ok, s = pcall(x.gen2GlyphBytes, x, raw, charmap(x))
      return ok and type(s) == "string" and s or nil, a + i + 1
    end
    raw[#raw + 1] = b
  end
  return nil, a
end
M._label = label

local function text(x, bank, a)
  if not (bank and a) then return nil end
  local ok, v = pcall(x.decodeGen2TextAt, x, bank, a, charmap(x))
  if ok and type(v) == "string" and v ~= "" then return (v:gsub("%s+$", "")) end
  local okT, chars = pcall(x.gen2PolishedText, x, bank, a, 0)
  if okT and type(chars) == "table" then
    local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
    if okG and type(s) == "string" then return (s:gsub("%s+$", "")) end
  end
  return nil
end

local function tilemapBase(x)
  local s = sym(x, "wTilemap", "wTileMap")
  if s then return s.address end
  -- ClearTileMap(NoDelay): `ld hl, wTilemap / ld bc, SCREEN_WIDTH * SCREEN_HEIGHT`
  for _, n in ipairs({ "ClearTileMapNoDelay", "ClearTilemapNoDelay", "ClearTileMap", "ClearTilemap" }) do
    local c = sym(x, n)
    for p = c and c.address or 0, c and c.address + 12 or -1 do
      if byte(x, c.bank, p) == 0x21 then
        for q = p + 3, p + 6 do
          if byte(x, c.bank, q) == 0x01 and word(x, c.bank, q + 1) == 360 then return word(x, c.bank, p + 1) end
        end
      end
    end
  end
  return nil
end

-- walk one routine: the tilemap cells it loads into hl, the tiles it writes
-- with `ld a, n / ld [hl+], a`, in order
local function scan(x, bank, a, base, cap)
  local out = { cells = {}, writes = {}, bc = {}, d = {} }
  local p = a
  for _ = 1, cap or 40 do
    local op = byte(x, bank, p)
    if not op then break end
    if op == 0x21 then
      local v = word(x, bank, p + 1)
      if v and base and v >= base and v < base + 360 then
        out.cells[#out.cells + 1] = { col = (v - base) % 20, row = math.floor((v - base) / 20) }
      end
    elseif op == 0x01 then
      out.bc[#out.bc + 1] = word(x, bank, p + 1)
    elseif op == 0x16 then
      out.d[#out.d + 1] = byte(x, bank, p + 1)
    elseif op == 0x3E and byte(x, bank, p + 2) == 0x22 then
      out.writes[#out.writes + 1] = byte(x, bank, p + 1)
    end
    p = p + H.len(x, op)
    if op == 0xC9 then break end
  end
  return out
end

local PARTS = { [0] = "names", "hpbar", "hpdigits", "level", "status" }
-- Polished's and Crystal's labels for the rest of the jumptable
local NAMED = {
  PlacePartyMonTMHMCompatibility = "tmhm", PlacePartyMonEvoStoneCompatibility = "evo",
  PlacePartyMonGender = "gender", PlacePartyMonBattleTower = "bt", PlacePartyMonRemindable = "remind",
}

local function party(x)
  local base = tilemapBase(x)
  if not base then return nil end
  local w = sym(x, "WritePartyMenuTilemap")
  local jt = sym(x, "WritePartyMenuTilemap.Jumptable")
  if not jt and w then
    -- the first `ld hl, <ROMX>` in WritePartyMenuTilemap is the jumptable
    local p = w.address
    for _ = 1, 30 do
      local op = byte(x, w.bank, p)
      if not op then break end
      if op == 0x21 then
        local v = word(x, w.bank, p + 1)
        if v and v >= 0x4000 and v < 0x8000 then jt = { bank = w.bank, address = v } break end
      end
      p = p + H.len(x, op)
    end
  end
  if not jt then
    -- (Prism) the table that lists PlacePartyNicknames then PlacePartyHPBar
    local n, b = sym(x, "PlacePartyNicknames"), sym(x, "PlacePartyHPBar")
    if n and b and n.bank == b.bank then
      for p = 0x4000, 0x7FFC do
        if word(x, n.bank, p) == n.address and word(x, n.bank, p + 2) == b.address then
          jt = { bank = n.bank, address = p }
          break
        end
      end
    end
  end
  if not jt then return nil end
  local targets = {}
  local first
  for i = 0, 15 do
    local a = jt.address + i * 2
    if first and a >= first then break end
    local t = word(x, jt.bank, a)
    if not t or t < 0x4000 or t >= 0x8000 then break end
    targets[i] = t
    first = first and math.min(first, t) or t
  end
  -- symbol name of each target, where the manifest has one
  local names = {}
  for name, loc in pairs(x.symbols or {}) do
    if type(loc) == "table" and tonumber(loc[1]) == jt.bank and not name:find("%.") then
      names[tonumber(loc[2])] = name
    end
  end
  local out = { cells = {}, ids = {} }
  for i, t in pairs(targets) do
    local key = PARTS[i] or NAMED[names[t] or ""]
    if key then
      out.ids[key] = i
      local s = scan(x, jt.bank, t, base, key == "bt" and 12 or 40)
      out.cells[key] = s.cells[1]
      if key == "hpdigits" then out.slash = s.writes[1] end
      -- DrawBattleHPBar's `ld d, <bar tiles>`
      if key == "hpbar" then out.barTiles = s.d[1] end
      if key == "level" then out.lvTile = s.writes[1] end
      if key == "gender" then
        -- `ld a, " " / jr c / ld a, <male> / jr nz / inc a` (Polished)
        for p = t, t + 60 do
          if byte(x, jt.bank, p) == 0x3E and byte(x, jt.bank, p + 2) == 0x38 and byte(x, jt.bank, p + 4) == 0x3E
             and byte(x, jt.bank, p + 6) == 0x20 and byte(x, jt.bank, p + 8) == 0x3C then
            out.male = byte(x, jt.bank, p + 5)
            out.female = out.male and out.male + 1
            break
          end
        end
      end
    end
  end
  if not (out.cells.names and out.cells.hpbar and out.cells.hpdigits) then return nil end
  -- the quality lists
  local function list(name)
    local s = sym(x, name)
    if not s then return nil end
    local l = {}
    for i = 0, 12 do
      local b = byte(x, s.bank, s.address + i)
      if not b or b == 0xFF then break end
      l[#l + 1] = b
    end
    return #l > 0 and l or nil
  end
  out.default = list("PartyMenuQualityPointers.Default")
  out.btList = list("PartyMenuQualityPointers.BTLTower")
  out.tmhmList = list("PartyMenuQualityPointers.TMHM")
  -- the message box and the line in it
  local pt = sym(x, "PlacePartyMenuText")
  if not pt then
    -- (Prism) unlabelled: `ld hl, <row 12+ cell> / ld bc, $02nn / call Textbox`
    for p = 0x4000, 0x7FF8 do
      if byte(x, jt.bank, p) == 0x21 and byte(x, jt.bank, p + 3) == 0x01 and byte(x, jt.bank, p + 5) == 0x02
         and byte(x, jt.bank, p + 6) == 0xCD then
        local v = word(x, jt.bank, p + 1)
        if v and v >= base + 240 and v < base + 360 then pt = { bank = jt.bank, address = p } break end
      end
    end
  end
  if pt then
    local s = scan(x, pt.bank, pt.address, base, 40)
    if s.cells[1] and s.bc[1] then
      out.box = { col = s.cells[1].col, row = s.cells[1].row,
                  rows = math.floor(s.bc[1] / 256), cols = s.bc[1] % 256 }
      out.line = s.cells[#s.cells] ~= s.cells[1] and s.cells[#s.cells] or nil
    end
  end
  -- PlacePartyMonBattleTower's strings
  if out.cells.bt then
    out.btStrings = {}
    for _, k in ipairs({ "Banned", "Able", "First", "Second", "Third", "LastFoe" }) do
      local s = sym(x, "PlacePartyMonBattleTower." .. k)
      if s then out.btStrings[k] = label(x, s.bank, s.address) end
    end
  end
  return out
end

-- a MenuHeader: db flags, y1, x1, y2, x2, dw MenuData, db default; MenuData:
-- db flags, db count, the labels
local function menu(x, bank, a)
  if not a then return nil end
  local m = { y1 = byte(x, bank, a + 1), x1 = byte(x, bank, a + 2), y2 = byte(x, bank, a + 3),
              x2 = byte(x, bank, a + 4), default = byte(x, bank, a + 7), items = {} }
  local d = word(x, bank, a + 5)
  if not (d and m.y1 and m.x1) then return nil end
  m.flags = byte(x, bank, d)
  local n = byte(x, bank, d + 1) or 0
  local p = d + 2
  for i = 1, math.min(n, 8) do
    local s
    s, p = label(x, bank, p)
    m.items[i] = s or "?"
  end
  return #m.items > 0 and m or nil
end

local function polishedBT(x)
  if x.version ~= "polishedcrystal" then return nil end
  local out = {}
  local function at(name) local s = sym(x, name) return s and s.bank, s and s.address end
  local b, a = at("BT_PartySelect.MenuHeader")
  out.menu = b and menu(x, b, a)
  b, a = at("BT_PartySelect.BannedMenuHeader")
  out.banned = b and menu(x, b, a)
  b, a = at("BT_ConfirmPartySelection.YesNoMenuHeader")
  out.yesNo = b and menu(x, b, a)
  b, a = at("BTText_EnterBattle")
  out.enterBattle = b and label(x, b, a)
  b, a = at("BT_SwapRentals.TradeWhichPKMN")
  out.tradeWhich = b and label(x, b, a)
  b, a = at("BT_SwapRentals.MustSwapBetweenTeams")
  out.mustSwap = b and text(x, b, a)
  return (out.menu and out.yesNo) and out or nil
end

-- the codes Polished's charmap leaves unnamed that its own code names
function M.glyphs(x)
  if type(x) ~= "table" then return nil end
  if x._glyphs143 ~= nil then return x._glyphs143 or nil end
  x._glyphs143 = false
  if x.version ~= "polishedcrystal" then return nil end
  local out = {}
  local okM, pair = pcall(x.gen2BattleMenuMon, x)
  if okM and type(pair) == "table" and #pair == 2 then
    out[pair[1]] = "PK"
    out[pair[2]] = "MN"
  end
  local okP, p = pcall(party, x)
  if okP and type(p) == "table" and p.slash then out[p.slash] = "/" end
  -- only codes the version's charmap really leaves unnamed
  local cm = charmap(x) or {}
  for code in pairs(out) do
    local g = cm[tostring(code)]
    if type(g) == "string" and not g:match("^{BYTE:") then out[code] = nil end
  end
  if next(out) then x._glyphs143 = out end
  return x._glyphs143 or nil
end

-- textGlyph asks here for a code the charmap leaves unnamed
function M.glyph(x, value)
  local g = M.glyphs(x)
  return g and g[value] or nil
end

local function glyphs(x)
  local g = M.glyphs(x)
  if not g then return nil end
  local out = {}
  for code, s in pairs(g) do out[#out + 1] = { code = code, seq = s } end
  table.sort(out, function(p, q) return p.code < q.code end)
  return out
end

-- prismArcadeMart143 (Prism): `pokemart 6` -- BattleArcadeExchangeCorner
--   GetMart's type-6 branch names the table (BattleArcadePrizesAndCosts:
--   count, then item / price-in-tickets pairs, $FF); a price of 0 is the
--   fixed cost BattleArcadeMart_CheckArcadeTickets loads (`ld a, hi / ldh
--   [hMoney+1], a / ld a, lo / ldh [hMoney+2], a`); the once-only prize
--   BattleArcadeBuyMenuLoop tests (`cp <item> / jr nz / ld hl, <flags> /
--   bit n, [hl]`); the mart type's dialog group (GetMartDialogGroup: dw
--   lines, db quantity routine); the intro and come-again lines, the
--   "Tickets" suffix and the top-right box's label.
local function prismArcadeMart(x)
  if x.version ~= "prism" then return nil end
  local data = sym(x, "BattleArcadePrizesAndCosts")
  local gm = sym(x, "GetMart")
  if not (data and gm) then return nil end
  local out = { kind = "tickets" }
  for p = gm.address, gm.address + 40 do
    if byte(x, gm.bank, p) == 0xFE and byte(x, gm.bank, p + 2) == 0x28 then
      local d = byte(x, gm.bank, p + 3) or 0
      local t = p + 4 + (d > 127 and d - 256 or d)
      if byte(x, gm.bank, t) == 0x11 and word(x, gm.bank, t + 1) == data.address then
        out.type = byte(x, gm.bank, p + 1)
        break
      end
    end
  end
  if not out.type then return nil end
  local n = byte(x, data.bank, data.address) or 0
  out.rows = {}
  for i = 0, math.min(n, 30) - 1 do
    local item = byte(x, data.bank, data.address + 1 + i * 2)
    if not item or item == 0xFF then break end
    out.rows[#out.rows + 1] = { index = item, price = byte(x, data.bank, data.address + 2 + i * 2) or 0 }
  end
  local ck = sym(x, "BattleArcadeMart_CheckArcadeTickets")
  if ck then
    for p = ck.address, ck.address + 20 do
      if byte(x, ck.bank, p) == 0x3E and byte(x, ck.bank, p + 2) == 0xE0 and byte(x, ck.bank, p + 4) == 0x3E
         and byte(x, ck.bank, p + 6) == 0xE0 then
        out.zeroPrice = (byte(x, ck.bank, p + 1) or 0) * 256 + (byte(x, ck.bank, p + 5) or 0)
        break
      end
    end
    -- the tickets' WRAM (the StringCmp's `ld de, <tickets>`)
    for p = ck.address, ck.address + 30 do
      if byte(x, ck.bank, p) == 0x11 then out.ticketsAt = word(x, ck.bank, p + 1) break end
    end
  end
  local loop = sym(x, "BattleArcadeBuyMenuLoop")
  if loop then
    for p = loop.address, loop.address + 40 do
      if byte(x, loop.bank, p) == 0xFE and byte(x, loop.bank, p + 2) == 0x20 and byte(x, loop.bank, p + 4) == 0x21
         and byte(x, loop.bank, p + 7) == 0xCB then
        local bit = byte(x, loop.bank, p + 8) or 0
        out.once = { item = byte(x, loop.bank, p + 1), flag = word(x, loop.bank, p + 5),
                     bit = math.floor((bit - 0x46) / 8) % 8 }
        break
      end
    end
  end
  -- the dialog group: GetMartDialogGroup's `ld hl, <table>`, three bytes a type
  local dg = sym(x, "GetMartDialogGroup")
  if dg then
    for p = dg.address, dg.address + 12 do
      if byte(x, dg.bank, p) == 0x21 then
        local row = word(x, dg.bank, p + 1) + out.type * 3
        local lines = word(x, dg.bank, row)
        local keys = { "howMany", "final", "noMoney", "packFull", "thanks", "alreadyBought" }
        out.lines = {}
        for i, k in ipairs(keys) do
          local a = lines and word(x, dg.bank, lines + (i - 1) * 2)
          if a and a >= 0x4000 and a < 0x8000 then out.lines[k] = H.prismText(x, dg.bank, a) end
        end
        break
      end
    end
  end
  local intro = sym(x, "Text_BattleArcadeExchange_Intro")
  out.intro = intro and H.prismText(x, intro.bank, intro.address)
  local outro = sym(x, "BattleTowerArcade_PrintOutroText")
  if outro and byte(x, outro.bank, outro.address) == 0x21 then
    out.comeAgain = H.prismText(x, outro.bank, word(x, outro.bank, outro.address + 1))
  end
  local ts = sym(x, "TicketsString")
  out.suffix = ts and H.prismText(x, ts.bank, ts.address)
  local box = sym(x, "PlaceArcadeTicketsTopRight")
  if box then
    local base = tilemapBase(x)
    for p = box.address, box.address + 40 do
      local op = byte(x, box.bank, p)
      if op == 0x11 and not out.boxLabel then
        out.boxLabel = H.prismText(x, box.bank, word(x, box.bank, p + 1))
      elseif op == 0x21 and base then
        local v = word(x, box.bank, p + 1)
        if v and v >= base and v < base + 360 then out.numberAt = { col = (v - base) % 20, row = math.floor((v - base) / 20) } end
      elseif op == 0x3E and byte(x, box.bank, p + 2) == 0xE0 then
        out.digits = byte(x, box.bank, p + 1)
      end
    end
  end
  -- the box: InitBattleTowerArcadeGoldTokenTopRightBox's MenuHeader (flags,
  -- y1, x1, y2, x2)
  local mh = sym(x, "MenuHeader_TopRightBox_SixDigits")
  if mh then
    out.box = { y1 = byte(x, mh.bank, mh.address + 1), x1 = byte(x, mh.bank, mh.address + 2),
                y2 = byte(x, mh.bank, mh.address + 3), x2 = byte(x, mh.bank, mh.address + 4) }
  end
  return (#out.rows > 0 and out.intro) and out or nil
end

-- lossRule143 (all five): when LostBattle prints the trainer's loss line
-- (winlosstext's second pointer).  Gold / Silver / Crystal / Prism:
-- `ld a, [wBattleType] / cp BATTLETYPE_CANLOSE / jr nz, .not_canlose` before
-- the slide-in and PrintWinLossText -- only a can-lose battle says it.
-- Polished: `ld hl, wLossTextPointer / ld a, [hl+] / ld h, [hl] / and h /
-- jr z, .no_loss_text` first -- any trainer battle with a loss line says it,
-- and the can-lose compare comes after.  The value compared is the ROM's.
local function lossRule(x)
  local lb = sym(x, "LostBattle")
  if not lb then return nil end
  local out = {}
  for p = lb.address, lb.address + 80 do
    local op = byte(x, lb.bank, p)
    if op == 0x2A and byte(x, lb.bank, p + 1) == 0x66 and byte(x, lb.bank, p + 2) == 0xA4
       and byte(x, lb.bank, p + 3) == 0x28 and out.canLose == nil then
      out.always = true
    -- r144: Polished spells the compare `cp BATTLETYPE_CANLOSE / ret z` (C8)
    -- after PrintWinLossText; the others `jr nz, .not_canlose` (20)
    elseif op == 0xFA and byte(x, lb.bank, p + 3) == 0xFE
       and (byte(x, lb.bank, p + 5) == 0x20 or byte(x, lb.bank, p + 5) == 0xC8) then
      local wbt = sym(x, "wBattleType")
      local at = word(x, lb.bank, p + 1)
      if (not wbt or wbt.address == at) and out.canLose == nil then
        out.canLose = byte(x, lb.bank, p + 4)
        out.battleTypeAt = at
      end
    end
  end
  return out.canLose and out or nil
end

function M.register(T)
  T.readers.party143 = party
  T.readers.polishedBT143 = polishedBT
  T.readers.glyphs143 = glyphs
  T.readers.prismArcadeMart143 = prismArcadeMart
  T.readers.lossRule143 = lossRule
end

M._party, M._polishedBT, M._prismArcadeMart = party, polishedBT, prismArcadeMart
return M
