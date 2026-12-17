-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 151, read off the player's ROM (field.gen2RomTables).
--
-- startMenu151 (Gold, Silver, Crystal, Polished Crystal): the START menu
-- (engine/menus/start_menu.asm) as the cartridge builds it --
--   labels   StartMenu.Items' string pointers, one per STARTMENUITEM_*
--            (Gold / Silver / Crystal: `dw function, string, description`,
--            Polished: `dw function, string`; the stride is the distance from
--            .Items to the first string over the item count)
--   descs    the MENU ACCOUNT lines (the third pointer), "next" as a newline
--   order    .SetUpMenuItems' `ld a, STARTMENUITEM_x` / `xor a` + `call
--            .AppendMenuList` in code order (the SAVE / QUIT pair is the `ld`
--            right before the call)
--   account  ._DrawMenuAccount's ClearBox (`ld hl, coord / ld bc, rows cols`)
--            and .PrintMenuAccount's `ld de, coord` for the lines, as cells
--            (wTilemap is the cartridge's own symbol)
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set, the labels pret's.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

-- an "@"-ended string; $4E ("next") becomes a newline
local function placeString(x, bank, a)
  if not (bank and a) then return nil end
  if x.version == "polishedcrystal" and x.gen2PolishedText then
    local okT, chars = pcall(x.gen2PolishedText, x, bank, a, 0)
    if okT and type(chars) == "table" then
      local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
      if okG and type(s) == "string" then return s end
    end
    return nil
  end
  local cm = charmap(x)
  local out = {}
  for i = 0, 40 do
    local c = byte(x, bank, a + i)
    if not c or c == 0x50 then break end
    if c == 0x4E or c == 0x4F then out[#out + 1] = "\n"
    else
      local okC, g = pcall(x.textGlyph, x, cm, c)
      out[#out + 1] = okC and g or "?"
    end
  end
  return table.concat(out)
end

local function cell(x, addr)
  local tm = sym(x, "wTilemap")
  if not (tm and addr) then return nil end
  local off = addr - tm.address
  if off < 0 or off >= 20 * 18 then return nil end
  return { off % 20, math.floor(off / 20) }
end

local function startMenu151(x)
  local items = sym(x, "StartMenu.Items")
  local first = sym(x, "StartMenu.PokedexString")
  if not (items and first and first.address > items.address) then return nil end
  local span = first.address - items.address
  local stride
  for _, s in ipairs({ 6, 4 }) do
    if span % s == 0 and span / s >= 7 and span / s <= 12 then stride = s break end
  end
  if not stride then return nil end
  local count = span / stride
  local labels, descs = {}, {}
  for i = 0, count - 1 do
    local p = items.address + i * stride
    labels[i] = placeString(x, items.bank, word(x, items.bank, p + 2))
    if stride == 6 then descs[i] = placeString(x, items.bank, word(x, items.bank, p + 4)) end
  end
  -- .SetUpMenuItems: the append order
  local order = {}
  local setup, append = sym(x, "StartMenu.SetUpMenuItems"), sym(x, "StartMenu.AppendMenuList")
  if setup and append then
    local last
    for _, o in ipairs(H.decode(x, setup.bank, setup.address, 80, true)) do
      if o.op == 0x3E then last = o.b1
      elseif o.op == 0xAF then last = 0
      elseif o.op == 0xCD and o.w == append.address and last then order[#order + 1] = last
      elseif o.op == 0xC9 then break end
    end
  end
  local out = { labels = labels, descs = (stride == 6) and descs or nil, order = order, count = count }
  -- MENU ACCOUNT: where the lines go
  local draw, print_ = sym(x, "StartMenu._DrawMenuAccount"), sym(x, "StartMenu.PrintMenuAccount")
  if out.descs and draw and print_ then
    local box, rows, cols
    for _, o in ipairs(H.decode(x, draw.bank, draw.address, 8, true)) do
      if o.op == 0x21 and not box then box = cell(x, o.w) end
      if o.op == 0x01 and not rows then rows, cols = o.b2, o.b1 end
    end
    local at
    for _, o in ipairs(H.decode(x, print_.bank, print_.address, 6, true)) do
      if o.op == 0x11 then at = cell(x, o.w) break end
    end
    if box and rows and at then out.account = { box = { box[1], box[2], cols, rows }, at = at } end
  end
  -- the menu header's columns (menu_coords: db top, left, bottom, right)
  local hdr = sym(x, "StartMenu.MenuHeader", "StartMenu.MenuDataHeader")
  if hdr then
    local l, r = byte(x, hdr.bank, hdr.address + 2), byte(x, hdr.bank, hdr.address + 4)
    if l and r and r > l and r < 20 then out.columns = { l, r } end
  end
  return out
end
M._startMenu151 = startMenu151

-- monMenu151 (all five): the party menu's own option names --
-- MonMenuOptionStrings' first four "@"-ended strings, which every cartridge
-- keeps as MONMENUVALUE_STATS / SWITCH / ITEM / CANCEL (Crystal "STATS ...
-- CANCEL", Prism "Stats ... Cancel", Polished "Summary ... Cancel")
local function nextString(x, bank, a)
  if x.version == "polishedcrystal" and x.gen2PolishedText then
    local okT, chars, after = pcall(x.gen2PolishedText, x, bank, a, 0)
    if not (okT and type(chars) == "table" and type(after) == "number") then return nil end
    local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
    return okG and s or nil, after + 1
  end
  local p = a
  for _ = 1, 24 do
    local c = byte(x, bank, p)
    if not c then return nil end
    if c == 0x50 then break end
    p = p + 1
  end
  return placeString(x, bank, a), p + 1
end

local function monMenu151(x)
  local s = sym(x, "MonMenuOptionStrings")
  if not s then return nil end
  local out, a = {}, s.address
  for _, key in ipairs({ "stats", "switch", "item", "cancel" }) do
    local v, after = nextString(x, s.bank, a)
    if not (v and after) then return nil end
    out[key] = v
    a = after
  end
  return out
end
M._monMenu151 = monMenu151

-- trainerCard151 (all five): how the trainer card's pages answer the
-- joypad -- each TrainerCard_PageN_Joypad read as rules: `ld a, [hl] / and
-- mask` then `jr nz, L` or `ret z` decides which hJoyLast bits lead where;
-- the branch sets wJumptableIndex (`ld a, n` / `xor a`), maybe behind a
-- `ld a, [wram] / and a / ret z | jr z` test (the Kanto badge check).  The
-- states become pages through TrainerCard.Jumptable's entries
-- (TrainerCard_PageN_LoadGFX / _Joypad, TrainerCard_Quit).
local function cardBranch(x, bank, a, depth)
  if depth > 4 then return nil end
  local out = {}
  for _, o in ipairs(H.decode(x, bank, a, 12, true)) do
    if o.op == 0xFA then out.cond = true
    elseif o.op == 0xC8 and out.cond then -- ret z: nothing happens without it
    elseif o.op == 0x28 and out.cond then
      local t = o.pc + 2 + (o.b1 >= 0x80 and o.b1 - 256 or o.b1)
      out.otherwise = cardBranch(x, bank, t, depth + 1)
    elseif o.op == 0x3E then out.state = o.b1
    elseif o.op == 0xAF then out.state = 0
    elseif o.op == 0xEA then return out.state and out or nil
    elseif o.op == 0x18 then
      local t = o.pc + 2 + (o.b1 >= 0x80 and o.b1 - 256 or o.b1)
      local r = cardBranch(x, bank, t, depth + 1)
      if r and out.cond then r.cond = true end
      return r
    elseif o.op == 0xC9 then return nil end
  end
  return nil
end

local function cardRules(x, s)
  local rules, mask = {}, nil
  for _, o in ipairs(H.decode(x, s.bank, s.address, 24, true)) do
    if o.op == 0xE6 then mask = o.b1
    elseif o.op == 0x20 and mask then
      local t = o.pc + 2 + (o.b1 >= 0x80 and o.b1 - 256 or o.b1)
      local r = cardBranch(x, s.bank, t, 0)
      if r then r.mask = mask rules[#rules + 1] = r end
      mask = nil
    elseif o.op == 0xC8 and mask then
      local r = cardBranch(x, s.bank, o.pc + 1, 0)
      if r then r.mask = mask rules[#rules + 1] = r end
      break
    elseif o.op == 0xC9 then break end
  end
  return rules
end

local function trainerCard151(x)
  local jt = sym(x, "TrainerCard.Jumptable")
  if not jt then return nil end
  local names = { TrainerCard_Page1_LoadGFX = 0, TrainerCard_Page1_Joypad = 0, TrainerCard_Page2_LoadGFX = 1,
    TrainerCard_Page2_Joypad = 1, TrainerCard_Page3_LoadGFX = 2, TrainerCard_Page3_Joypad = 2, TrainerCard_Quit = "quit" }
  local byAddr = {}
  for n, v in pairs(names) do local s = sym(x, n) if s then byAddr[s.address] = v end end
  local states = {}
  for i = 0, 9 do
    local w = word(x, jt.bank, jt.address + i * 2)
    if not (w and byAddr[w] ~= nil) then break end
    states[i] = byAddr[w]
  end
  if states[0] == nil then return nil end
  local function page(r)
    if not r then return nil end
    local out = { mask = r.mask, to = states[r.state], needsKanto = r.cond or nil }
    if r.otherwise then out.otherwise = states[r.otherwise.state] end
    return out
  end
  local pages = {}
  for n = 1, 3 do
    local s = sym(x, "TrainerCard_Page" .. n .. "_Joypad")
    if s then
      local list = {}
      for _, r in ipairs(cardRules(x, s)) do list[#list + 1] = page(r) end
      pages[n - 1] = list
    end
  end
  if not pages[0] then return nil end
  return { pages = pages }
end
M._trainerCard151 = trainerCard151

-- moveDesc151 (all five): every move's MoveDescriptions line, by move index
-- -- what TMHM_ShowTMMoveDescription prints for the hovered machine.  Gold /
-- Silver / Crystal's real TM items carry ItemDescriptions' "?" there, so the
-- pack showed "?" where the cartridge shows the move (src/import/
-- Gen2MoveDescriptions.lua reads the table)
local function moveDesc151(x)
  local D = require("src.import.Gen2MoveDescriptions")
  local out, n = {}, 0
  for i = 1, 255 do
    local okD, d = pcall(D.get, x, i)
    if okD and type(d) == "string" then out[i] = d n = n + 1 end
  end
  return n > 0 and out or nil
end
M._moveDesc151 = moveDesc151

-- battleMenu151 (all five): the battle menu's four strings
-- (BattleMenuHeader / Polished's BattleMenuDataHeader: `dw .MenuData`, whose
-- `dba .Text` leads to "FIGHT", "<PKMN>", "PACK", "RUN" -- Prism "Fight" ...
-- "Pack" "Run").  The app printed ITEM where every cartridge says PACK.
local function battleMenu151(x)
  local hdr = sym(x, "BattleMenuHeader", "BattleMenuDataHeader")
  if not hdr then return nil end
  local md = word(x, hdr.bank, hdr.address + 5)
  if not (md and md >= 0x4000 and md < 0x8000) then return nil end
  local tb, ta = byte(x, hdr.bank, md + 3), word(x, hdr.bank, md + 4)
  if not (tb and ta and ta >= 0x4000 and ta < 0x8000) then return nil end
  local out, a = {}, ta
  for _, key in ipairs({ "fight", "pkmn", "pack", "run" }) do
    local v, after = nextString(x, tb, a)
    if not (v and after) then return nil end
    out[key] = v
    a = after
  end
  out.spacing = byte(x, hdr.bank, md + 2)
  return out
end
M._battleMenu151 = battleMenu151

-- packArt151 (Crystal, Prism): the PACK picture per player gender and pocket
-- (DrawPackGFX), 15 raw 2bpp tiles each, kept as hex --
--   Crystal  .female's farcall leads to DrawKrisPackGFX and PackFGFXPointers
--            (Kris's pack; the boy's is the importer's ui/pack_N.png)
--   Prism    no pointer table: DrawPackGFX indexes a byte table by pocket
--            (`ld hl, table / add hl, de / ld d, [hl]`), multiplies by the
--            image size (`ld bc, n / rst AddNTimes`) from PackGFX in the bank
--            `ld e, n` names, or the female set's `ld hl / ld e` pair
local function tilesHex(x, bank, a, n)
  local out = {}
  for i = 0, n - 1 do
    local b = byte(x, bank, a + i)
    if not b then return nil end
    out[#out + 1] = string.format("%02x", b)
  end
  return table.concat(out)
end

local function packArt151(x)
  local SIZE = 15 * 16
  local fp = sym(x, "PackFGFXPointers")
  if fp then
    local female = {}
    for i = 0, 3 do
      local w = word(x, fp.bank, fp.address + i * 2)
      female[i] = w and tilesHex(x, fp.bank, w, SIZE) or nil
    end
    if female[0] then return { girl = female } end
    return nil
  end
  local draw = sym(x, "DrawPackGFX")
  if not draw or sym(x, "PackGFXPointers") then return nil end
  local hls, es, stride = {}, {}, nil
  for _, o in ipairs(H.decode(x, draw.bank, draw.address, 24, true)) do
    if o.op == 0x21 then hls[#hls + 1] = o.w
    elseif o.op == 0x1E then es[#es + 1] = o.b1
    elseif o.op == 0x01 and not stride then stride = o.w
    elseif o.op == 0xC3 or o.op == 0xC9 then break end
  end
  if not (#hls >= 3 and #es >= 2 and stride == SIZE) then return nil end
  local tableAt, sets = hls[1], { boy = { hls[2], es[1] }, girl = { hls[3], es[2] } }
  local out = {}
  for g, set in pairs(sets) do
    local imgs = {}
    for i = 0, 3 do
      local k = byte(x, draw.bank, tableAt + i)
      imgs[i] = k and tilesHex(x, set[2], set[1] + k * SIZE, SIZE) or nil
    end
    if imgs[0] then out[g] = imgs end
  end
  return next(out) and out or nil
end
M._packArt151 = packArt151

function M.register(T)
  T.readers.startMenu151 = startMenu151
  T.readers.monMenu151 = monMenu151
  T.readers.trainerCard151 = trainerCard151
  T.readers.moveDesc151 = moveDesc151
  T.readers.battleMenu151 = battleMenu151
  T.readers.packArt151 = packArt151
end

return M
