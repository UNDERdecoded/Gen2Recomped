-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 153, read off the player's ROM (field.gen2RomTables).
--
-- monSubmenu153 (all five): the party menu's option rows as the cartridge
--   builds them.  GetMonSubmenuItems is RUN (src/core/Sm83Lite133.lua) for a
--   mon with no field moves, once holding an ordinary item and once holding
--   mail (ItemIsMail given natively: carry = mail); AddMonMenuItem is given
--   natively and records each MONMENUITEM_* it is handed.  MonMenuOptions'
--   `db category, item, value` rows name each item's MONMENUVALUE_*, and
--   MonMenuOptionStrings' value-th "@"-ended string is its label.
--     rows      { plain = { {item, value, label}, ... }, mail = {...} }
--     cap       NUM_MONMENUITEMS (`ld a, [count] / cp n` before CANCEL)
--   Gold / Silver / Crystal / Prism: STATS SWITCH MOVE ITEM|MAIL CANCEL;
--   Polished: STATS SWITCH ITEM|MAIL CANCEL (no MOVE).
--
-- mailItems153 (Gold / Silver / Crystal / Polished): ItemIsMail RUN for every
--   item index 1-255: the indexes that set carry.
--
-- moveScreen153 (Gold / Silver / Crystal / Prism): the party menu's MOVE
--   screen (engine/pokemon/mon_menu.asm ManagePokemonMoves / MoveScreenLoop).
--   The import runs the cartridge's own SetUpMoveScreenBG, SetUpMoveList,
--   PrepareToPlaceMoveData and PlaceMoveData (and the font loaders first, so
--   the type box's letters are in VRAM) for two invented mons; cells that
--   differ between the runs are the mon's (name, level, moves, PP) and are
--   left to the app, the rest is the screen's chrome:
--     tm / at   20 x 18 tile ids and CGB attributes (palette, bank, flips)
--     tiles     tile id (+256 for VRAM bank 1) -> pool index; pool = 2bpp hex
--     pals      the BG palettes GetSGBLayout's move-list layout set
--     moves     move index -> rows `rowFrom`..17 as PlaceMoveData leaves them
--               for that move (type box, power, accuracy on Prism, the
--               description) -- run once per move of the cartridge's table
--     where     the same rows while a move is being moved ("Where?")
--     name / list / pp / spacing   where the nickname, ListMoves and
--               ListMovePP print (`ld hl, coord` before each), the line step
--     menu      the 2D menu data (cursor y, x, flags, offsets, keys)
--     arrows    { left = {cell, code}, right = {cell, code} }: the arrow
--               routine run on a blank map with a mon on each side
--     hollow    PlaceHollowCursor's glyph, read off the code
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set; the party_struct offsets (species 0, item 1, moves 2,
-- PP $17, level $1F, HP $22) and MONMENUVALUE_* order are pret's constants.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function hex(bytes)
  local out = {}
  for i = 1, #bytes do out[i] = string.format("%02x", bytes[i] % 256) end
  return table.concat(out)
end

local function charmap(x)
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

-- an "@"-ended string and the address after it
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

-- a RAM label: the symbol table, else the manifest's ramSymbols (Prism's
-- build lists its WRAM there, without banks)
local function ramSym(x, ...)
  local s = sym(x, ...)
  if s then return s end
  local r = x.manifest and x.manifest.ramSymbols
  if type(r) ~= "table" then return nil end
  for _, n in ipairs({ ... }) do
    local v = tonumber(r[n])
    if v then return { bank = 0, address = v } end
  end
  return nil
end

-- ------------------------------------------------------------ the machine
-- the routines given natively: hardware waits, sound, sprites
local WAITS = { "DelayFrame", "DelayFrames", "WaitBGMap", "WaitBGMap2", "ApplyTilemap", "ApplyTilemapInVBlank",
  "DisableLCD", "EnableLCD", "ClearBGPalettes", "ClearPalettes", "SetPalettes", "SetDefaultBGPAndOBP", "ClearSprites",
  "HideSprites", "UpdateSprites", "SafeUpdateSprites", "PlayClickSFX", "PlaySFX", "WaitSFX", "WaitPlaySFX",
  "LoadStandardMenuHeader", "SetHPPal", "UpdateTimePals" }
local BANKED_WAITS = { "ApplyAttrmap", "ApplyAttrMap", "ApplyPals", "ApplyAttrMapAndPals", "_CGB_FinishLayout",
  "LoadMenuMonIcon", "LoadPokemonIconMoveMenu", "ClearSpriteAnims2", "InitSpriteAnimStruct" }
local COPIES2 = { "Request2bpp", "Get2bpp", "Copy2bpp" }
local COPIES1 = { "Request1bpp", "Get1bpp", "Copy1bpp" }

-- the stack's top: wStackTop, else Init's `ld sp, n` (WRAM0 on Crystal and
-- Prism, which bank $D000-$DFFF while the stack is in use)
local function stackTop(x)
  if x._stack153 then return x._stack153 end
  local s = ramSym(x, "wStackTop")
  local top = s and s.address
  if not top then
    local init = sym(x, "Init")
    if init then
      for _, o in ipairs(H.decode(x, 0, init.address, 40, true)) do
        if o.op == 0x31 then top = o.w break end
      end
    end
  end
  x._stack153 = top or 0xDFF0
  return x._stack153
end

local function machine(x, ram)
  local Sm83 = require("src.core.Sm83Lite133")
  local cpu = Sm83.new({ rom = function(b, a) return byte(x, b, a) end, ram = ram })
  cpu.sp = stackTop(x)
  cpu.top153 = cpu.sp
  local vram1, wbank = {}, {}
  cpu.vram1 = vram1
  -- VRAM bank 1 (rVBK bit 0) and the WRAM banks (rSVBK, $D000-$DFFF) kept apart
  local plainWrite, plainRead = cpu.write, cpu.read
  local function wb(self)
    local b = (self.ram[0xFF70] or 0) % 8
    if b <= 1 then return nil end
    wbank[b] = wbank[b] or {}
    return wbank[b]
  end
  cpu.write = function(self, addr, v)
    addr = addr % 65536
    if addr >= 0x8000 and addr < 0xA000 and (self.ram[0xFF4F] or 0) % 2 == 1 then
      vram1[addr] = v % 256
      return
    end
    if addr >= 0xD000 and addr < 0xE000 then
      local t = wb(self)
      if t then t[addr] = v % 256 return end
    end
    return plainWrite(self, addr, v)
  end
  cpu.read = function(self, addr)
    addr = addr % 65536
    if addr >= 0xD000 and addr < 0xE000 then
      local t = wb(self)
      if t then return t[addr] or 0 end
    end
    return plainRead(self, addr)
  end
  cpu.wramBank = function(b) return b <= 1 and ram or (wbank[b] or {}) end
  local function ret(c) c.pc = c:pop() end
  local hooks, bankHooks = {}, {}
  for _, n in ipairs(WAITS) do
    local s = sym(x, n)
    if s and s.address < 0x4000 then hooks[s.address] = ret end
  end
  for _, n in ipairs(BANKED_WAITS) do
    local s = sym(x, n)
    if s and s.address >= 0x4000 then bankHooks[s.bank * 65536 + s.address] = ret
    elseif s then hooks[s.address] = ret end
  end
  local function src(c, s, bank)
    if s < 0x8000 then return byte(x, s < 0x4000 and 0 or bank, s) or 0 end
    return c:read(s)
  end
  -- b:de -> hl, c tiles (2bpp and 1bpp alike on every Gen 2 cartridge)
  local function copy2bpp(c)
    local s0, dst, n, bank = c.d * 256 + c.e, c.h * 256 + c.l, c.c, c.b
    if n == 0 then n = 256 end
    for i = 0, n * 16 - 1 do c:write(dst + i, src(c, s0 + i, bank)) end
    ret(c)
  end
  local function copy1bpp(c)
    local s0, dst, n, bank = c.d * 256 + c.e, c.h * 256 + c.l, c.c, c.b
    if n == 0 then n = 256 end
    for i = 0, n * 8 - 1 do
      local v = src(c, s0 + i, bank)
      c:write(dst + i * 2, v)
      c:write(dst + i * 2 + 1, v)
    end
    ret(c)
  end
  for _, n in ipairs(COPIES2) do
    local s = sym(x, n)
    if s and s.address < 0x4000 then hooks[s.address] = copy2bpp end
  end
  for _, n in ipairs(COPIES1) do
    local s = sym(x, n)
    if s and s.address < 0x4000 then hooks[s.address] = copy1bpp end
  end
  -- Prism's `rst $08` runs as the cartridge's own StackFarCall: its jump
  -- form (bank bit 7) still restores the caller's bank on the way out
  cpu.hooks, cpu.bankHooks = hooks, bankHooks
  local hb = ramSym(x, "hROMBank")
  local hbAddr = hb and hb.address
  if not hbAddr then
    local bs = sym(x, "Bankswitch")
    for _, o in ipairs(H.decode(x, 0, bs and bs.address or 0x0010, 4, true)) do
      if o.op == 0xE0 then hbAddr = 0xFF00 + o.b1 break end
    end
  end
  local plainCall = cpu.call
  cpu.call = function(self, bank, addr, cap)
    if hbAddr then self.ram[hbAddr] = bank end
    return plainCall(self, bank, addr, cap)
  end
  return cpu
end
M._machine = machine

local function ret(c) c.pc = c:pop() end

-- ------------------------------------------------------------ monSubmenu153
local function monSubmenu153(x)
  local g = sym(x, "GetMonSubmenuItems")
  local add = sym(x, "AddMonMenuItem")
  local opts, strs = sym(x, "MonMenuOptions"), sym(x, "MonMenuOptionStrings")
  if not (g and add and opts and strs) then return nil end
  -- MONMENUVALUE_* -> label (1-based, strings in order)
  local labels, a = {}, strs.address
  for v = 1, 12 do
    local s, after = nextString(x, strs.bank, a)
    if not (s and after) then break end
    labels[v] = s
    a = after
    if strs.bank == opts.bank and a >= opts.address then break end
  end
  -- MonMenuOptions: `db category, item, value`, -1 ends; category 1 = an option
  local valueOf = {}
  for i = 0, 60 do
    local c = byte(x, opts.bank, opts.address + i * 3)
    if not c or c == 0xFF then break end
    if c == 1 then valueOf[byte(x, opts.bank, opts.address + i * 3 + 1)] = byte(x, opts.bank, opts.address + i * 3 + 2) end
  end
  -- the cap: the `cp n` after the last `ld a, [nn]` of the routine
  local cap
  for _, o in ipairs(H.decode(x, g.bank, g.address, 80, true)) do
    if o.op == 0xFE and o.b1 >= 4 and o.b1 <= 12 then cap = o.b1 end
  end
  local mail = sym(x, "ItemIsMail")
  local function run(isMail)
    local mem = {}
    local cpu = machine(x, mem)
    local list = {}
    local function rec(c) list[#list + 1] = c.a ret(c) end
    if add.address < 0x4000 then cpu.hooks[add.address] = rec else cpu.bankHooks[add.bank * 65536 + add.address] = rec end
    if mail then
      local function m(c) c.fc = isMail c.fz = false ret(c) end
      if mail.address < 0x4000 then cpu.hooks[mail.address] = m else cpu.bankHooks[mail.bank * 65536 + mail.address] = m end
    end
    local ok, why = cpu:call(g.bank, g.address, 50000)
    if not ok then return nil, why end
    local rows = {}
    for _, item in ipairs(list) do
      local v = valueOf[item]
      rows[#rows + 1] = { item = item, value = v, label = v and labels[v] or nil }
    end
    return rows
  end
  local plain, why = run(false)
  if not plain then return { error = "GetMonSubmenuItems " .. tostring(why) } end
  local withMail = mail and run(true) or nil
  -- the egg rows: the routine's first `ld a, [wCurPartySpecies] / cp EGG`
  local egg
  do
    local ops = H.decode(x, g.bank, g.address, 8, true)
    for i, o in ipairs(ops) do
      if o.op == 0xFA and ops[i + 1] and ops[i + 1].op == 0xFE then
        local at, v = o.w, ops[i + 1].b1
        local mem = { [at] = v }
        local cpu = machine(x, mem)
        local list = {}
        local function rec(c) list[#list + 1] = c.a ret(c) end
        if add.address < 0x4000 then cpu.hooks[add.address] = rec else cpu.bankHooks[add.bank * 65536 + add.address] = rec end
        if cpu:call(g.bank, g.address, 50000) then
          egg = {}
          for _, item in ipairs(list) do
            local vv = valueOf[item]
            egg[#egg + 1] = { item = item, value = vv, label = vv and labels[vv] or nil }
          end
        end
        break
      end
    end
  end
  -- MonMailAction's READ / TAKE / QUIT menu: menu_coords (top, left,
  -- bottom, right in the header) and its MenuData strings
  local mailMenu
  do
    local hdr = sym(x, "MonMailAction.MenuHeader", "MonMailAction.MenuDataHeader")
    if hdr then
      local top, left = byte(x, hdr.bank, hdr.address + 1), byte(x, hdr.bank, hdr.address + 2)
      local bottom, right = byte(x, hdr.bank, hdr.address + 3), byte(x, hdr.bank, hdr.address + 4)
      local md = word(x, hdr.bank, hdr.address + 5)
      if top and left and bottom and right and md and md >= 0x4000 then
        local n = byte(x, hdr.bank, md + 1) or 0
        mailMenu = { box = { left, top, right, bottom } }
        local a2 = md + 2
        for k = 1, math.min(n, 4) do
          local str, after = nextString(x, hdr.bank, a2)
          if not (str and after) then break end
          mailMenu[k] = str
          a2 = after
        end
      end
    end
  end
  -- each row's role: MONMENUVALUE 1-4 are STATS / SWITCH / ITEM / CANCEL on
  -- every cartridge (MonMenuOptionStrings' first four); past them, the item
  -- only the mail holder's run adds is MAIL, any other is MOVE
  local inPlain = {}
  for _, r in ipairs(plain) do inPlain[r.item] = true end
  local FIXED = { "stats", "switch", "item", "cancel" }
  for _, list in ipairs({ plain, withMail or {}, egg or {} }) do
    for _, r in ipairs(list) do
      if r.value and FIXED[r.value] then r.role = FIXED[r.value]
      elseif list == withMail and not inPlain[r.item] then r.role = "mail"
      else r.role = "move" end
    end
  end
  return { rows = { plain = plain, mail = withMail, egg = egg }, cap = cap, labels = labels, mailMenu = mailMenu }
end
M._monSubmenu153 = monSubmenu153

-- ------------------------------------------------------------ mailItems153
local function mailItems153(x)
  local mail = sym(x, "ItemIsMail")
  if not mail then return nil end
  local out = {}
  for i = 1, 255 do
    local cpu = machine(x, {})
    cpu.a, cpu.d = i, i
    local ok = cpu:call(mail.address < 0x4000 and 1 or mail.bank, mail.address, 4000)
    if not ok then return nil end
    if cpu.fc then out[#out + 1] = i end
  end
  return #out > 0 and out or nil
end
M._mailItems153 = mailItems153

-- ------------------------------------------------------------ moveScreen153
local function tileBytes(cpu, id, bank1)
  local base = id < 0x80 and (0x9000 + id * 16) or (0x8800 + (id - 0x80) * 16)
  local out, any = {}, false
  for i = 0, 15 do
    local v = bank1 and cpu.vram1[base + i] or cpu.ram[base + i]
    out[i + 1] = v or 0
    if v and v ~= 0 then any = true end
  end
  return out, any
end

-- the first `ld hl, n` inside the tile map before a call to `target`
local function coordBefore(ops, tmBase, targets)
  local last
  for _, o in ipairs(ops) do
    if o.op == 0x21 and o.w >= tmBase and o.w < tmBase + 360 then last = o.w - tmBase
    elseif (o.op == 0xCD or o.op == 0xC3) and targets[o.w] then return last
    elseif o.op == 0xE7 and targets["predef" .. tostring(o.b1)] then return last end
  end
  return nil
end

local function moveScreen153(x)
  local loop = sym(x, "MoveScreenLoop")
  local bg, list = sym(x, "SetUpMoveScreenBG"), sym(x, "SetUpMoveList")
  local prep, place = sym(x, "PrepareToPlaceMoveData"), sym(x, "PlaceMoveData")
  local movesT = sym(x, "Moves")
  if not (loop and bg and list and prep and place and movesT) then return nil end
  local b = bg.bank
  local tmBase
  do local s = ramSym(x, "wTilemap", "wTileMap") tmBase = s and s.address end
  if not tmBase then return nil end
  local atBase
  do local s = ramSym(x, "wAttrmap", "wAttrMap") atBase = s and s.address end
  if not atBase and x.version == "prism" then atBase = tmBase + 0x939 end
  if not atBase then return nil end
  -- the party's RAM, read off the routines: SetUpMoveScreenBG's first
  -- `ld a, [wCurPartyMon]` and the `ld hl, wPartySpecies` after it;
  -- PrepareToPlaceMoveData's `ld hl, wPartyMon1Moves` / `ld bc, PARTYMON_STRUCT_LENGTH`
  local curAt, speciesAt, nickAt
  local bops = H.decode(x, b, bg.address, 80, true)
  for i, o in ipairs(bops) do
    if o.op == 0xFA and not curAt then curAt = o.w
    elseif o.op == 0x21 and curAt and not speciesAt and o.w >= 0xC000 and o.w < 0xE000 and o.w ~= tmBase then speciesAt = o.w
    elseif o.op == 0x21 and speciesAt and not nickAt and o.w >= 0xC000 and (o.w < tmBase or o.w >= tmBase + 360)
       and bops[i + 1] and bops[i + 1].op == 0xFA and bops[i + 1].w == curAt then nickAt = o.w end
    if o.op == 0xC9 or o.op == 0xC3 then break end
  end
  local movesAt, structLen, speciesVar
  for _, o in ipairs(H.decode(x, prep.bank, prep.address, 16, true)) do
    if o.op == 0x21 and not movesAt then movesAt = o.w
    elseif o.op == 0x01 and movesAt and not structLen then structLen = o.w
    elseif o.op == 0xEA and not speciesVar then speciesVar = o.w end
    if o.op == 0xC3 or o.op == 0xC9 then break end
  end
  local cursorAt
  for _, o in ipairs(H.decode(x, prep.bank, prep.address, 16, true)) do
    if o.op == 0xFA and o.w ~= curAt then cursorAt = o.w break end
  end
  if not (curAt and speciesAt and nickAt and movesAt and structLen and speciesVar and cursorAt) then
    return { error = "party RAM" }
  end
  local mon1, countAt = movesAt - 2, speciesAt - 1
  -- the move table's length: up to the next label in its bank
  local nMoves
  do
    local best
    for _, loc in pairs(x.symbols or {}) do
      if type(loc) == "table" then
        local bk, ad = tonumber(loc[1]), tonumber(loc[2])
        if bk == movesT.bank and ad and ad > movesT.address and (not best or ad < best) then best = ad end
      end
    end
    nMoves = best and math.floor((best - movesT.address) / 7) or 251
    if nMoves < 100 or nMoves > 255 then nMoves = 251 end
  end
  -- MoveScreenLoop: the arrow routine (the call after SetUpMoveScreenBG),
  -- the 2D menu data (`ld de, n` + call), the "moving" block (after
  -- PlaceMoveData's jump back) and the hollow cursor's routine
  local lops = H.decode(x, loop.bank, loop.address, 260, true)
  local arrowsAt, menuData, movingAt, joyBack
  for i, o in ipairs(lops) do
    if o.op == 0xCD and o.w == bg.address and lops[i + 1] and lops[i + 1].op == 0xCD then arrowsAt = lops[i + 1].w end
    if o.op == 0x11 and not menuData and lops[i + 1] and lops[i + 1].op == 0xCD then menuData = o.w end
    if o.op == 0xCD and o.w == place.address and not movingAt and lops[i + 1] then
      local j = lops[i + 1]
      if j.op == 0x18 then joyBack = j.pc + 2 + (j.b1 >= 0x80 and j.b1 - 256 or j.b1)
      elseif j.op == 0xC3 then joyBack = j.w end
      movingAt = lops[i + 2] and lops[i + 2].pc
    end
  end
  local menu
  if menuData then
    menu = {}
    for k = 0, 7 do menu[k + 1] = byte(x, loop.bank, menuData + k) end
  end
  local hollow, cursor
  do
    local pc = sym(x, "Place2DMenuCursor")
    if pc then
      for _, o in ipairs(H.decode(x, pc.bank, pc.address, 60, true)) do
        if o.op == 0x36 then cursor = o.b1 break end
      end
    end
  end
  do
    local hc = sym(x, "PlaceHollowCursor")
    if hc then
      for _, o in ipairs(H.decode(x, 0, hc.address, 16, true)) do
        if o.op == 0x36 then hollow = o.b1 break end
      end
    end
  end
  -- the font loaders (so PlaceMoveData's letters are in VRAM)
  local fonts = {}
  for _, n in ipairs({ "LoadStandardFont", "LoadFontsExtra", "LoadFontsBattleExtra" }) do
    local s = sym(x, n)
    if s then fonts[#fonts + 1] = s end
  end
  local cgb = ramSym(x, "hCGB")

  local function setMon(mem, slot, species, nick, moves, pps, level)
    mem[countAt] = math.max(mem[countAt] or 0, slot + 1)
    mem[speciesAt + slot] = species
    mem[speciesAt + slot + 1] = mem[speciesAt + slot + 1] or 0xFF
    local base = mon1 + slot * structLen
    mem[base] = species
    mem[base + 1] = 0
    for k = 1, 4 do
      mem[base + 1 + k] = moves[k] or 0
      mem[base + 0x16 + k] = pps[k] or 0
    end
    mem[base + 0x1F] = level
    mem[base + 0x22], mem[base + 0x23] = 0, 20
    mem[base + 0x24], mem[base + 0x25] = 0, 20
    for k = 0, 10 do mem[nickAt + slot * 11 + k] = nick[k + 1] or 0x50 end
  end

  local function boot(mem)
    if cgb then mem[cgb.address] = 1 end
    mem[0xFF40] = 0 -- LCD off: the copies go straight to VRAM
    local cpu = machine(x, mem)
    for _, s in ipairs(fonts) do
      cpu.sp = cpu.top153
      cpu:call(s.address < 0x4000 and 1 or s.bank, s.address, 200000)
    end
    return cpu
  end

  local function setup(mon)
    local mem = {}
    setMon(mem, 0, mon.species, mon.nick, mon.moves, mon.pps, mon.level)
    mem[curAt] = 0
    mem[cursorAt] = 1
    local cpu = boot(mem)
    local steps = {
      { b, bg.address, "SetUpMoveScreenBG" }, { list.bank, list.address, "SetUpMoveList" },
      { prep.bank, prep.address, "PrepareToPlaceMoveData" }, { place.bank, place.address, "PlaceMoveData" },
    }
    for _, st in ipairs(steps) do
      cpu.sp = cpu.top153
      mem[cursorAt] = 1
      local ok, why = cpu:call(st[1], st[2], 600000)
      if not ok then return nil, st[3] .. " " .. tostring(why) end
    end
    return cpu, mem
  end

  local A = { species = 1, nick = { 0x80, 0x80, 0x80 }, moves = { 1, 2, 3, 4 }, pps = { 35, 25, 10, 15 }, level = 5 }
  local B = { species = 2, nick = { 0x81, 0x82, 0x83, 0x84, 0x85, 0x86, 0x87, 0x88, 0x89, 0x8A },
    moves = { 33 }, pps = { 35 }, level = 100 }
  local cpuA, memA = setup(A)
  if not cpuA then return { error = memA } end
  local cpuB, memB = setup(B)
  if not cpuB then return { error = memB } end

  -- the rows PlaceMoveData and the "moving" block write: the lowest row
  -- either touches (logged on a run of each)
  local rowFrom = 18
  do
    local plainWrite = cpuB.write
    cpuB.write = function(self, addr, v)
      local i = (addr % 65536) - tmBase
      if i >= 0 and i < 360 then rowFrom = math.min(rowFrom, math.floor(i / 20)) end
      return plainWrite(self, addr, v)
    end
    cpuB.sp = cpuB.top153
    memB[cursorAt] = 1
    cpuB:call(place.bank, place.address, 400000)
    if movingAt and joyBack then
      local hk = loop.bank * 65536 + joyBack
      cpuB.bankHooks[hk] = function(c) c.pc = c:pop() end
      cpuB.sp = cpuB.top153
      cpuB:call(loop.bank, movingAt, 400000)
      cpuB.bankHooks[hk] = nil
    end
    cpuB.write = plainWrite
  end
  if rowFrom > 17 then rowFrom = 10 end

  local pool, poolIdx, tiles = {}, {}, {}
  local function keep(cpu, t, a)
    local key = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
    if tiles[key] ~= nil then return end
    local bb, any = tileBytes(cpu, t, key >= 256)
    if any then
      local h = hex(bb)
      if not poolIdx[h] then pool[#pool + 1] = h poolIdx[h] = #pool end
      tiles[key] = poolIdx[h]
    else
      tiles[key] = false
    end
  end
  -- where the app's text goes
  local function targets(names)
    local t = {}
    for _, n in ipairs(names) do local s = sym(x, n) if s then t[s.address] = true end end
    return t
  end
  local name = coordBefore(bops, tmBase, targets({ "PlaceString" }))
  local lops2 = H.decode(x, list.bank, list.address, 40, true)
  local listCell, ppCell, spacing
  for _, o in ipairs(lops2) do
    if o.op == 0x21 and o.w >= tmBase and o.w < tmBase + 360 then
      if not listCell then listCell = o.w - tmBase elseif not ppCell then ppCell = o.w - tmBase end
    end
  end
  for i, o in ipairs(lops2) do
    if o.op == 0x3E and lops2[i + 1] and lops2[i + 1].op == 0xEA and o.b1 >= 20 and o.b1 <= 60 then spacing = o.b1 break end
  end
  -- the mon's cells, left to the app: what ListMoves (a move name, up to
  -- 13 cells) and ListMovePP (9) print in each of the four rows, and the
  -- cells above the list where the two runs differ (nickname, level) --
  -- those show what lies under them, the cell after the run (the box's top
  -- line)
  local mask = {}
  if listCell and ppCell and spacing then
    for k = 0, 3 do
      for j = 0, 12 do mask[listCell + k * spacing + j] = 0x7F end
      for j = 0, 8 do mask[ppCell + k * spacing + j] = 0x7F end
    end
  end
  local listRow = listCell and math.floor(listCell / 20) or rowFrom
  for r = 0, listRow - 1 do
    local run = {}
    for c = 0, 19 do
      local i = r * 20 + c
      if (memA[tmBase + i] or 0) ~= (memB[tmBase + i] or 0) then run[#run + 1] = i
      elseif #run > 0 then
        local under = memA[tmBase + i] or 0x7F
        for _, k in ipairs(run) do mask[k] = under end
        run = {}
      end
    end
    for _, k in ipairs(run) do mask[k] = 0x7F end
  end
  local tm, at, full = {}, {}, {}
  for i = 0, 359 do
    local t, a = memA[tmBase + i] or 0, memA[atBase + i] or 0
    full[i + 1] = t
    if x.ref153 then keep(cpuA, t, a) end
    if mask[i] then t = mask[i] end
    tm[i + 1], at[i + 1] = t, a
    keep(cpuA, t, a)
  end
  -- every move's rows
  local moves = {}
  local cpu, mem = cpuA, memA
  for m = 1, nMoves do
    mem[movesAt] = m
    mem[cursorAt] = 1
    cpu.sp = cpu.top153
    local ok1 = cpu:call(prep.bank, prep.address, 50000)
    cpu.sp = cpu.top153
    local ok2 = ok1 and cpu:call(place.bank, place.address, 400000)
    if not ok2 then break end
    local row = {}
    for i = rowFrom * 20, 359 do
      local t = mem[tmBase + i] or 0
      if mask[i] then t = mask[i] end
      row[#row + 1] = t
      keep(cpu, t, mem[atBase + i] or 0)
    end
    moves[m] = hex(row)
  end
  -- the "moving" rows
  local where
  if movingAt and joyBack then
    local hk = loop.bank * 65536 + joyBack
    local had = cpu.bankHooks[hk]
    cpu.bankHooks[hk] = function(c) c.pc = c:pop() end
    cpu.sp = cpu.top153
    local ok = cpu:call(loop.bank, movingAt, 400000)
    cpu.bankHooks[hk] = had
    if ok then
      local row = {}
      for i = rowFrom * 20, 359 do
        local t = mem[tmBase + i] or 0
        if mask[i] then t = mask[i] end
        row[#row + 1] = t
        keep(cpu, t, mem[atBase + i] or 0)
      end
      where = hex(row)
    end
  end
  -- the arrows: run on a blank map with mons on both sides of slot 1
  local arrows
  if arrowsAt then
    local m2 = {}
    setMon(m2, 0, 1, { 0x80 }, { 1 }, { 1 }, 5)
    setMon(m2, 1, 1, { 0x80 }, { 1 }, { 1 }, 5)
    setMon(m2, 2, 1, { 0x80 }, { 1 }, { 1 }, 5)
    m2[speciesAt + 3] = 0xFF
    m2[curAt] = 1
    local c2 = machine(x, m2)
    for i = 0, 359 do m2[tmBase + i] = 0x7F end
    if c2:call(loop.bank, arrowsAt, 20000) then
      arrows = {}
      for i = 0, 359 do
        local t = m2[tmBase + i]
        if t ~= 0x7F then
          local side = (arrows.left and "right") or "left"
          arrows[side] = { cell = i, code = t }
          keep(cpuA, t, memA[atBase + i] or 0)
        end
      end
    end
  end
  -- every tile in VRAM bank 0 (the font, the PP / <LV> glyphs, the cursors)
  for t = 0, 255 do keep(cpuA, t, 0) end
  for k, v in pairs(tiles) do if v == false then tiles[k] = nil end end
  -- the palettes the layout wrote: wBGPals1 (WRAM bank 5 on Crystal, bank 1
  -- on Gold / Silver), else the start of bank 5 (Prism's ResetPals and
  -- layouts write $D000 there; its wBGPals label is the faded copy)
  local pals
  do
    local cands = {}
    local s1 = ramSym(x, "wBGPals1")
    if s1 then cands[#cands + 1] = { cpuA.wramBank(5), s1.address } cands[#cands + 1] = { memA, s1.address } end
    cands[#cands + 1] = { cpuA.wramBank(5), 0xD000 }
    local s2 = ramSym(x, "wBGPals")
    if s2 then cands[#cands + 1] = { cpuA.wramBank(5), s2.address } cands[#cands + 1] = { memA, s2.address } end
    for _, c in ipairs(cands) do
      local src, at0 = c[1], c[2]
      local any = false
      for i = 0, 63 do if (src[at0 + i] or 0) ~= 0 then any = true break end end
      if any then
        pals = {}
        for i = 0, 31 do
          local lo, hi = src[at0 + i * 2] or 0, src[at0 + i * 2 + 1] or 0
          local v = lo + hi * 256
          pals[#pals + 1] = { math.floor((v % 32) * 255 / 31), math.floor((math.floor(v / 32) % 32) * 255 / 31),
            math.floor((math.floor(v / 1024) % 32) * 255 / 31) }
        end
        break
      end
    end
  end
  -- ListMovePP's head glyphs and number column (the first mon's first row),
  -- ListMoves' / ListMovePP's empty-slot glyph (the second mon's second row)
  local ppHead, ppNum, ppEmpty, emptyName
  if ppCell and spacing then
    ppHead = {}
    for j = 0, 4 do
      local t = memA[tmBase + ppCell + j]
      if not t or t == 0x7F then
        for k = j + 1, 8 do
          local u = memA[tmBase + ppCell + k]
          if u and u ~= 0x7F then ppNum = k break end
        end
        break
      end
      ppHead[#ppHead + 1] = t
    end
    ppEmpty = memB[tmBase + ppCell + spacing]
    if listCell then emptyName = memB[tmBase + listCell + spacing] end
  end
  -- PrintLevel's <LV> glyph (`ld [hl], n`)
  local lvCode
  do
    local pl = sym(x, "PrintLevel")
    if pl then
      for _, o in ipairs(H.decode(x, 0, pl.address, 8, true)) do
        if o.op == 0x36 then lvCode = o.b1 break end
      end
    end
  end
  -- the icon's sprite position: MoveList_InitAnimatedMonIcon's `ld d, y / ld e, x`
  local icon
  do
    local ir = sym(x, "MoveList_InitAnimatedMonIcon", "LoadPokemonIconMoveMenu")
    if ir then
      local d, e
      for _, o in ipairs(H.decode(x, ir.bank, ir.address, 24, true)) do
        if o.op == 0x16 then d = o.b1 elseif o.op == 0x1E and d then e = o.b1 break
        elseif o.op == 0x11 then d, e = o.b2, o.b1 break end
      end
      if d and e then icon = { e, d } end
    end
  end
  return {
    ppHead = ppHead, ppNum = ppNum, ppEmpty = ppEmpty, emptyName = emptyName, lvCode = lvCode, icon = icon,
    tm = hex(tm), at = hex(at), tiles = tiles, pool = pool, pals = pals, moves = moves, where = where,
    rowFrom = rowFrom, name = name, list = listCell, pp = ppCell, spacing = spacing, menu = menu,
    arrows = arrows, hollow = hollow, cursor = cursor, nMoves = nMoves,
    -- (test kits only) the first invented mon's whole map
    refTm = x.ref153 and hex(full) or nil,
    refB5 = x.ref153 and (function() local w, o = cpuA.wramBank(5), {} for i = 0, 255 do o[i + 1] = w[0xD000 + i] or 0 end return hex(o) end)() or nil,
  }
end
M._moveScreen153 = moveScreen153

-- ------------------------------------------------------------ hpBar153
-- hpBar153 (Polished / Prism): how their battle HP bar animates, read off
-- the code, in the shape src/battle/Gen2HPBar152.lua prices (field.
-- gen2RomTables.hpBar152 is Gold / Silver / Crystal's) --
--   units    ComputeHPBarPixels' multiplier (`ld a, n` before the divide),
--            doubled when _AnimateHPBar's pixel helper shifts the HP left
--            first (`sla c / rl b`: Polished's 96 half-pixels; Prism's 112)
--   min      that helper's `cp 1 / ret nz / inc a` floor (Polished: 2)
--   perStep  the DelayFrame jumps on HPBarAnim_BGMapUpdate's battle path
--   wait     AnimateHPBar's ApplyTilemapInVBlank calls x its Delay frames
local function hpBar153(x)
  if x.version ~= "polishedcrystal" and x.version ~= "prism" then return nil end
  local chp = sym(x, "ComputeHPBarPixels")
  local anim, bgu = sym(x, "AnimateHPBar"), sym(x, "HPBarAnim_BGMapUpdate")
  local delay, atv = sym(x, "DelayFrame"), sym(x, "ApplyTilemapInVBlank")
  if not (chp and anim and bgu and delay and atv) then return nil end
  local out = {}
  for _, o in ipairs(H.decode(x, chp.bank, chp.address, 16, true)) do
    if o.op == 0x3E and o.b1 >= 16 and o.b1 <= 160 then out.units = o.b1 break end
  end
  -- _AnimateHPBar's helper: the first `call ComputeHPBarPixels` in the
  -- routine's reach, and what surrounds it
  local helper = sym(x, "_AnimateHPBar.ComputeBarPixels")
  if helper then
    local ops = H.decode(x, helper.bank, helper.address, 10, true)
    for i, o in ipairs(ops) do
      if o.op == 0xCB and o.b1 == 0x21 then out.units = (out.units or 0) * 2 end
      if o.op == 0xFE and o.b1 == 1 and ops[i + 1] and ops[i + 1].op == 0xC0 and ops[i + 2] and ops[i + 2].op == 0x3C then out.min = 2 end
      if o.op == 0xC9 then break end
    end
  end
  -- the battle path: the routine's first `jr z` target, through `jr`s, to its jump
  local ops = H.decode(x, bgu.bank, bgu.address, 8, true)
  local target
  for _, o in ipairs(ops) do
    if o.op == 0x28 then target = o.pc + 2 + (o.b1 >= 0x80 and o.b1 - 256 or o.b1) break end
  end
  local n = 0
  local a = target
  for _ = 1, 4 do
    if not a then break end
    local nextA
    for _, o in ipairs(H.decode(x, bgu.bank, a, 60, true)) do
      if (o.op == 0xCD or o.op == 0xC3) and o.w == delay.address then n = n + 1 end
      if o.op == 0x18 then nextA = o.pc + 2 + (o.b1 >= 0x80 and o.b1 - 256 or o.b1) break end
      if o.op == 0xC3 or o.op == 0xC9 then break end
    end
    a = nextA
  end
  out.perStep = n
  local per
  for _, o in ipairs(H.decode(x, 0, atv.address, 6, true)) do
    if o.op == 0x0E then per = o.b1 break end
  end
  local calls = 0
  for _, o in ipairs(H.decode(x, anim.bank, anim.address, 6, true)) do
    if (o.op == 0xCD or o.op == 0xC3) and o.w == atv.address then calls = calls + 1 end
    if o.op == 0xC3 or o.op == 0xC9 then break end
  end
  out.wait = per and calls * per or nil
  if not (out.units and out.perStep > 0 and out.wait) then return nil end
  return out
end
M._hpBar153 = hpBar153

function M.register(T)
  T.readers.hpBar153 = hpBar153
  T.readers.monSubmenu153 = monSubmenu153
  T.readers.mailItems153 = mailItems153
  T.readers.moveScreen153 = moveScreen153
end

return M
